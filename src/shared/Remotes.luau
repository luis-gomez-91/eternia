--!strict
-- Definición única de todos los remotos. El servidor los crea y el cliente los espera.
-- Para agregar uno: sumarlo a EVENTS o FUNCTIONS con su límite; nada más.
--
-- Límite: `rate` llamadas por segundo sostenidas y `burst` seguidas como máximo.
-- En el servidor, escuchar siempre con Remotes.OnServerEvent / Remotes.OnServerInvoke:
-- descartan las llamadas que pasan el límite antes de llegar al handler.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require(script.Parent.RateLimiter)

local FOLDER_NAME = "Remotes"

export type Limit = { rate: number, burst: number }

-- Intenciones del cliente y avisos del servidor. El servidor siempre valida.
-- Los remotos servidor -> cliente no llevan límite (limit = false).
local EVENTS: { [string]: Limit | false } = {
	UseAbility = { rate = 10, burst = 15 }, -- cliente -> servidor: quiere usar una habilidad
	Dodge = { rate = 3, burst = 4 }, -- cliente -> servidor: quiere esquivar
	StartCast = { rate = 5, burst = 6 }, -- cliente -> servidor: empieza a cargar un hechizo
	CancelCast = { rate = 5, burst = 6 }, -- cliente -> servidor: canceló la carga
	SelectClass = { rate = 2, burst = 3 }, -- cliente -> servidor: cambia de clase (selector provisorio)
	SelectSpec = { rate = 2, burst = 3 }, -- cliente -> servidor: elige o cambia de especialización
	RaiseRank = { rate = 5, burst = 8 }, -- cliente -> servidor: gasta un punto en una habilidad
	ResetRanks = { rate = 1, burst = 2 }, -- cliente -> servidor: devuelve todos los puntos
	EquipItem = { rate = 5, burst = 8 }, -- cliente -> servidor: equipa un ítem del inventario
	UnequipItem = { rate = 5, burst = 8 }, -- cliente -> servidor: devuelve al inventario lo de una ranura
	RequestInventory = { rate = 1, burst = 3 }, -- cliente -> servidor: pide el inventario (al arrancar)
	RequestSettings = { rate = 1, burst = 3 }, -- cliente -> servidor: pide sus opciones (al arrancar)
	SaveSettings = { rate = 1, burst = 3 }, -- cliente -> servidor: guarda sus opciones (el cliente espera 1 s entre cambios)
	ReturnToCity = { rate = 2, burst = 4 }, -- cliente -> servidor: empieza (true) o corta (false) la vuelta a la ciudad
	CampfireTravel = { rate = 1, burst = 2 }, -- cliente -> servidor: viaja a una fogata descubierta de su zona (Id)
	RequestQuests = { rate = 1, burst = 3 }, -- cliente -> servidor: pide sus encargos (al arrancar)
	TutorialAction = { rate = 2, burst = 4 }, -- cliente -> servidor: eligió clase en el tutorial ("ChooseClass") o lo salta ("Skip")
	CombatFeedback = false, -- servidor -> clientes: daño aplicado, para números y efectos
	WeaponProc = false, -- servidor -> cliente: actuó el efecto de su arma única (Id y acumulaciones)
	CombatCue = false, -- servidor -> clientes: un jugador hizo un ataque (animación, efectos, sonido)
	InventorySync = false, -- servidor -> cliente: inventario y equipo completos tras cada cambio
	LootReceived = false, -- servidor -> cliente: ítem nuevo (o que no entró por inventario lleno)
	LootExtras = false, -- servidor -> cliente: oro y materiales de un mob
	LootDrop = false, -- servidor -> cliente: botín que cae al suelo (Id, ítem, desde, punto, UserId del dueño)
	LootDropEnd = false, -- servidor -> cliente: el botín del suelo se recogió (true) o se perdió (false)
	MaterialsSync = false, -- servidor -> cliente: todos sus materiales ({ [Id]: cantidad })
	SettingsSync = false, -- servidor -> cliente: opciones guardadas del jugador
	MobCue = false, -- servidor -> clientes: un mob detecta, avisa un ataque, lo suelta, cambia de fase o muere
	QuestSync = false, -- servidor -> cliente: estado completo de sus encargos tras cada cambio
	QuestNotice = false, -- servidor -> cliente: aviso de encargo que no sale del estado (escolta cortada)
	PartySync = false, -- servidor -> cliente: su grupo ({ Leader, Members } por UserId, o nil) tras cada cambio
	PartyNotice = false, -- servidor -> cliente: invitación, rechazo, expulsión o el líder cruzó un portal
	Knockback = false, -- servidor -> cliente: empuje de un ataque de mob (velocidad que aplica el cliente)
	ZoneNotice = false, -- servidor -> clientes de la zona: élite, evento (aviso, comienzo, final y recompensa) y cofres
	ChestSync = false, -- servidor -> cliente: cofres escondidos ya abiertos ({ [Id]: true })
	CampfireSync = false, -- servidor -> cliente: fogatas descubiertas ({ [Id]: true })
	DungeonSync = false, -- servidor -> cliente: su partida de mazmorra (jefes, tiempo, cofre) o nil al salir
	FinderSync = false, -- servidor -> cliente: su lugar en la cola del buscador de grupo (rol, espera, cuántos hay por rol)
}

local FUNCTIONS: { [string]: Limit | false } = {
	QuestAction = { rate = 3, burst = 5 }, -- cliente -> servidor: acepta o entrega un encargo; devuelve si se pudo
	PartyAction = { rate = 3, burst = 6 }, -- cliente -> servidor: invita, acepta, sale, expulsa, sigue al líder...; devuelve si se pudo y el motivo
	SellItems = { rate = 3, burst = 6 }, -- cliente -> servidor: vende o desmonta ítems junto al NPC; devuelve el oro
	ItemAction = { rate = 4, burst = 8 }, -- cliente -> servidor: tira un ítem de la mochila ("Discard", Id) o le pone o quita el candado ("Lock", Id, bool); devuelve si se pudo
	BuyUnique = { rate = 2, burst = 4 }, -- cliente -> servidor: compra con Insignias un único de jefe junto al NPC; devuelve si se pudo y el motivo
	FinderAction = { rate = 2, burst = 4 }, -- cliente -> servidor: entra o sale de la cola del buscador ("Join", mazmorra, modo; "Leave"; "Status"); devuelve si se pudo y el motivo o el estado
	DungeonAction = { rate = 1, burst = 3 }, -- cliente -> servidor: entra a la mazmorra de la puerta ("Start", modo); devuelve si salió y el motivo
}

-- Avisos de abuso: como mucho uno por jugador y remoto cada este número de segundos.
local WARN_INTERVAL = 10

local Remotes = {}

local function getFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		return folder :: Folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local function getOrCreate(folder: Folder, name: string, className: string): Instance
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing
		end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name)
end

-- Crea el filtro de límite de un remoto. Devuelve true si la llamada pasa.
local function makeGate(name: string, limit: Limit | false): (player: Player) -> boolean
	assert(limit, `{name} es servidor -> cliente; no se escucha en el servidor`)
	local limiter = RateLimiter.new(limit.rate, limit.burst)
	local lastWarn: { [Player]: number } = {}

	Players.PlayerRemoving:Connect(function(player)
		limiter:Remove(player)
		lastWarn[player] = nil
	end)

	return function(player: Player): boolean
		if limiter:Allow(player) then
			return true
		end
		local t = os.clock()
		if t - (lastWarn[player] or -math.huge) >= WARN_INTERVAL then
			lastWarn[player] = t
			warn(`[Remotes] {player.Name} pasó el límite de {name} ({limit.rate}/s); llamadas descartadas`)
		end
		return false
	end
end

function Remotes.Event(name: string): RemoteEvent
	assert(EVENTS[name] ~= nil, `Remoto desconocido: {name}`)
	return getOrCreate(getFolder(), name, "RemoteEvent") :: RemoteEvent
end

function Remotes.Function(name: string): RemoteFunction
	assert(FUNCTIONS[name] ~= nil, `Remoto desconocido: {name}`)
	return getOrCreate(getFolder(), name, "RemoteFunction") :: RemoteFunction
end

-- Solo servidor: escucha un RemoteEvent con su límite por jugador aplicado.
function Remotes.OnServerEvent(name: string, handler: (player: Player, ...unknown) -> ()): RBXScriptConnection
	assert(RunService:IsServer(), "Remotes.OnServerEvent solo en el servidor")
	local remote = Remotes.Event(name)
	local allow = makeGate(name, EVENTS[name])
	return remote.OnServerEvent:Connect(function(player: Player, ...: unknown)
		if allow(player) then
			handler(player, ...)
		end
	end)
end

-- Solo servidor: responde un RemoteFunction con su límite por jugador.
-- Si pasa el límite, el cliente recibe nil.
function Remotes.OnServerInvoke(name: string, handler: (player: Player, ...unknown) -> ...unknown)
	assert(RunService:IsServer(), "Remotes.OnServerInvoke solo en el servidor")
	local remote = Remotes.Function(name)
	local allow = makeGate(name, FUNCTIONS[name])
	remote.OnServerInvoke = function(player: Player, ...: unknown): ...unknown
		if not allow(player) then
			return nil
		end
		return handler(player, ...)
	end
end

-- Solo servidor: crea todos los remotos al arrancar.
function Remotes.CreateAll()
	assert(RunService:IsServer(), "Remotes.CreateAll solo en el servidor")
	for name in EVENTS do
		Remotes.Event(name)
	end
	for name in FUNCTIONS do
		Remotes.Function(name)
	end
end

return Remotes
