--!strict
-- Datos guardados de cada jugador con ProfileStore (PLAN.md, "Datos del jugador"):
-- bloqueo de sesión para que dos servidores no carguen el mismo perfil (sin
-- ítems duplicados), guardado automático y al salir, y un campo de versión para
-- migrar los datos cuando cambie su forma.
--
-- Nivel, XP y oro se publican como atributos del jugador (Level, XP, XPToNext,
-- Gold) para que el cliente los muestre. Si el perfil no carga, el jugador sale del juego:
-- jugar sin datos haría perder lo que gane.
--
-- En Studio, sin acceso a las API de Roblox, ProfileStore usa un almacén de
-- prueba en memoria que se borra al cerrar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Settings = require(ReplicatedStorage.Shared.Data.Settings)
local TestShortcut = require(ReplicatedStorage.Shared.Data.TestShortcut)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local ProfileStore = require(ServerScriptService:WaitForChild("ServerPackages"):WaitForChild("ProfileStore")) :: any

local STORE_NAME = "PlayerData"
local DATA_VERSION = 2

export type PlayerData = {
	Version: number,
	Level: number,
	XP: number, -- XP dentro del nivel actual
	Class: string, -- última clase elegida
	Inventory: { Items.Item }, -- mochila (hasta Items.InventorySize)
	Equipped: { [string]: Items.Item }, -- por ranura (Items.Slot)
	Settings: Settings.PlayerSettings, -- menú de opciones (Data/Settings)
	Specs: { [string]: string }, -- especialización elegida en cada clase (Data/Specs)
	Ranks: { [string]: { [string]: number } }, -- rangos subidos por especialización (Loadout)
	Gold: number, -- moneda (encargos, cofres, eventos, vender y desmontar)
	Insignias: number, -- moneda de las mazmorras (cofre final), para comprar únicos de jefes
	Quests: Quests.State, -- encargos e historia aceptados y entregados (QuestService)
	Chests: { [string]: boolean }, -- cofres escondidos ya abiertos, por Id (World.Chests)
	Campfires: { [string]: boolean }, -- fogatas descubiertas, por Id (World.Campfires; WorldService)
	Daily: { [string]: number }, -- último día (os.time() / 86400) del botín diario de cada élite
	Materials: { [string]: number }, -- materiales del herrero, por Id (Data/MobLoot); no ocupan la mochila
	Kills: { [string]: { [string]: number } }, -- muertes por mob y rango (Normal, Rare, Epic, Legendary)
	Tutorial: boolean, -- ya lo terminó o lo saltó (TutorialService)
	FinderBan: number, -- hora (os.time) hasta la que no puede entrar a la cola del buscador de grupo
}

local TEMPLATE: PlayerData = {
	Version = DATA_VERSION,
	Level = 1,
	XP = 0,
	Class = "Warrior",
	Inventory = {},
	Equipped = {},
	Settings = Settings.Default(),
	Specs = {},
	Ranks = {},
	Gold = 0,
	Insignias = 0,
	Quests = Quests.NewState(),
	Chests = {},
	Campfires = {},
	Daily = {},
	Materials = {},
	Kills = {},
	Tutorial = false,
	FinderBan = 0,
}

-- Pasos para llevar datos viejos a la versión actual: MIGRATIONS[n] pasa de n a n + 1.
local MIGRATIONS: { [number]: (data: any) -> () } = {
	-- 1 -> 2: el tutorial es para los nuevos; los que ya jugaban no lo ven.
	[1] = function(data)
		data.Tutorial = true
	end,
}

local DataService = {}

local store: any
local profiles: { [Player]: any } = {}

type LoadedListener = (player: Player, data: PlayerData) -> ()
local loadedListeners: { LoadedListener } = {}

local function migrate(data: any)
	while data.Version < DATA_VERSION do
		local step = MIGRATIONS[data.Version]
		if step then
			step(data)
		end
		data.Version += 1
	end
end

local function publish(player: Player, data: PlayerData)
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("XP", data.XP)
	player:SetAttribute("XPToNext", Progression.XpToNext(data.Level))
	player:SetAttribute("Gold", data.Gold)
	player:SetAttribute("Insignias", data.Insignias)
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if profile == nil then
		player:Kick(Locale.ForPlayer(player, "Kick.LoadFailed"))
		return
	end
	profile:AddUserId(player.UserId) -- pedidos de borrado de datos (GDPR)
	profile:Reconcile() -- campos nuevos del molde
	-- Equipo guardado con las reglas viejas (6 ranuras): el arma pasa a la mano
	-- principal, en la mochila y puesta.
	local saved = profile.Data :: PlayerData
	for index, item in saved.Inventory do
		saved.Inventory[index] = Gear.Migrate(item :: any) :: any
	end
	local weapon = saved.Equipped.Weapon
	if weapon then
		saved.Equipped.MainHand = Gear.Migrate(weapon :: any) :: any
		saved.Equipped.Weapon = nil
	end
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick(Locale.ForPlayer(player, "Kick.SessionTaken"))
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	local data = profile.Data :: PlayerData
	migrate(data)
	-- En Studio con el almacén de prueba nada se guarda: se empieza más alto
	-- para poder probar todas las activas sin subir de nivel cada vez.
	local mock = RunService:IsStudio() and ProfileStore.DataStoreState ~= "Access"
	-- Tampoco se ve el tutorial (ServerStorage.Tutorial:Invoke("Start", player) lo empieza).
	if mock and data.Level < Progression.StudioStartLevel and data.XP == 0 then
		data.Level = Progression.StudioStartLevel
		data.Tutorial = true
	end
	if not Classes[data.Class] then
		data.Class = TEMPLATE.Class
	end
	if TestShortcut.Applies(game.PlaceId, player.UserId) then
		-- Solo sube: si el perfil ya está más adelante, no se toca.
		if data.Level < TestShortcut.Level then
			data.Level = TestShortcut.Level
			data.XP = 0
		end
		data.Tutorial = true
		for _, id in TestShortcut.Done do
			if Quests.ById[id] then
				data.Quests.Active[id] = nil
				data.Quests.Done[id] = true
			end
		end
	end
	Quests.Clean(data.Quests)
	profiles[player] = profile
	publish(player, data)
	for _, listener in loadedListeners do
		task.spawn(listener, player, data)
	end
end

-- Datos del jugador, o nil si todavía no cargaron (o no van a cargar).
function DataService.Get(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data :: PlayerData else nil
end

-- Avisa cuando cargan los datos de un jugador (también a los que ya estaban).
function DataService.OnLoaded(listener: LoadedListener)
	table.insert(loadedListeners, listener)
	for player, profile in profiles do
		task.spawn(listener, player, profile.Data :: PlayerData)
	end
end

-- Suma XP y sube los niveles que alcance. Devuelve cuántos niveles subió.
function DataService.AddXP(player: Player, amount: number): number
	local data = DataService.Get(player)
	if not data or amount <= 0 or data.Level >= Progression.MaxLevel then
		return 0
	end
	local gained = 0
	data.XP += math.floor(amount)
	while data.Level < Progression.MaxLevel and data.XP >= Progression.XpToNext(data.Level) do
		data.XP -= Progression.XpToNext(data.Level)
		data.Level += 1
		gained += 1
	end
	if data.Level >= Progression.MaxLevel then
		data.XP = 0
	end
	publish(player, data)
	return gained
end

-- Suma (o resta, con `amount` negativo) oro. No deja el oro en negativo:
-- devuelve false sin cambiar nada si no alcanza.
function DataService.AddGold(player: Player, amount: number): boolean
	local data = DataService.Get(player)
	amount = math.floor(amount)
	if not data or data.Gold + amount < 0 then
		return false
	end
	data.Gold += amount
	publish(player, data)
	return true
end

-- Suma (o resta) Insignias, hasta su tope. Devuelve cuántas cambiaron; si no
-- alcanzan para restar, no cambia nada y devuelve 0.
function DataService.AddInsignias(player: Player, amount: number): number
	local data = DataService.Get(player)
	if not data or data.Insignias + amount < 0 then
		return 0
	end
	local before = data.Insignias
	data.Insignias = math.min(before + math.floor(amount), math.max(before, Uniques.MaxInsignias))
	publish(player, data)
	return data.Insignias - before
end

-- Cuenta una muerte de `mobId` con ese rango ("Normal" sin rango), para la
-- enciclopedia de mobs (PLAN.md).
function DataService.CountKill(player: Player, mobId: string, rank: string)
	local data = DataService.Get(player)
	if data then
		local kills = data.Kills[mobId] or {}
		kills[rank] = (kills[rank] or 0) + 1
		data.Kills[mobId] = kills
	end
end

-- Guarda la clase elegida para la próxima vez que entre.
function DataService.SetClass(player: Player, classId: string)
	local data = DataService.Get(player)
	if data and Classes[classId] then
		data.Class = classId
	end
end

function DataService:Init()
	store = ProfileStore.New(STORE_NAME, TEMPLATE)
end

-- Solo en Studio: herramienta de desarrollo para probar cualquier nivel.
-- ServerStorage.DevData:Invoke("SetLevel", player, nivel) (como el registro del
-- inventario, va por una BindableFunction: un `require` desde la barra de
-- comandos tendría otra copia del módulo sin los perfiles cargados). También
-- "ResetQuests" (encargos, cofres, botín diario y oro a cero) y
-- "CompleteQuest", player, id, y "SetInsignias", player, cantidad. Con acceso a las API se guarda en el perfil real:
-- "Snapshot", player copia el perfil entero y "Restore", player, copia lo
-- devuelve (el cliente ve la mochila al volver a entrar).
local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, field in value do
		copy[key] = deepCopy(field)
	end
	return copy
end

local function createDevTools()
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "DevData"
	bindable.OnInvoke = function(action: string, player: Player, value: any): any
		local data = DataService.Get(player)
		if not data then
			return nil
		end
		if action == "SetLevel" and typeof(value) == "number" then
			data.Level = math.clamp(math.floor(value), 1, Progression.MaxLevel)
			data.XP = 0
			publish(player, data)
			return data.Level
		elseif action == "SetInsignias" and typeof(value) == "number" then
			data.Insignias = math.clamp(math.floor(value), 0, Uniques.MaxInsignias)
			publish(player, data)
			return data.Insignias
		elseif action == "ResetQuests" then
			-- Encargos, cofres, fogatas descubiertas, botín diario, oro y espera del buscador a
			-- cero (el cliente lo ve al volver a entrar).
			data.Quests = Quests.NewState()
			data.Chests = {}
			data.Campfires = {}
			data.Daily = {}
			data.Gold = 0
			data.Insignias = 0
			data.FinderBan = 0
			publish(player, data)
			return true
		elseif action == "Snapshot" then
			-- Copia del perfil entero, para devolverlo con "Restore" al terminar una prueba.
			return deepCopy(data)
		elseif action == "Restore" and typeof(value) == "table" and value.Version == data.Version then
			for key in data :: any do
				(data :: any)[key] = nil
			end
			for key, field in deepCopy(value) do
				(data :: any)[key] = field
			end
			publish(player, data)
			return true
		elseif action == "CompleteQuest" and typeof(value) == "string" and Quests.ById[value] then
			-- Da por entregado un encargo o historia, sin recompensa (para probar
			-- los que piden uno anterior). El cliente lo ve al pedir sus encargos.
			data.Quests.Active[value] = nil
			data.Quests.Done[value] = true
			return true
		end
		return nil
	end
	bindable.Parent = ServerStorage
end

function DataService:Start()
	if RunService:IsStudio() then
		createDevTools()
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then
			profile:EndSession()
		end
	end)
end

return DataService
