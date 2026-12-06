--!strict
-- Tutorial de la primera sesión en el servidor (reglas en Data/Tutorial):
--   * Un perfil nuevo (`Tutorial` = false en DataService) aparece en el barco
--     de Mara (ArenaService.ShipSpawn, zona Tutorial.Zone: se pelea y se
--     reaparece ahí). Quien cae al mar vuelve a la popa.
--   * Avanza con lo que el servidor ve: elegir clase (remoto TutorialAction
--     "ChooseClass", después de SelectClass; Mara le da el arma inicial,
--     InventoryService.GiveStarterWeapon), moverse, matar sus goblins de
--     abordaje (mobs sueltos de MobService, solo los suyos, que esperan quietos
--     en la otra punta del barco hasta que el jugador se acerca), esquivar con carga
--     (DodgeService.OnDodge) y usar una activa y la definitiva
--     (CombatService.OnActiveUsed; al llegar a ese paso la barra se llena).
--   * Con los 3 goblins, a los pocos segundos baja al muelle de la Ciudadela y
--     Mara lo guía (el cliente la mueve, TutorialController); cada parada
--     cuenta al llegar el jugador cerca. Al cruzar el portal del Bosque da la
--     XP del tutorial y queda anotado en el perfil (quien sale después ya no
--     vuelve al barco: la misión sigue en su lista, con la flecha).
--   * En el Claro sigue con la primera misión (Tutorial.Quest): aceptarla,
--     cumplirla y entregarla, según su estado en el perfil. Al entregarla
--     termina.
--   * "Skip" lo termina en cualquier paso, sin XP si todavía no cruzó el
--     portal, y del barco lo lleva a la plaza central.
-- Atributos del jugador: "TutorialStep" (el paso; "Done" al terminarlo, nada
-- si nunca lo hizo o lo saltó) y "TutorialKills".
--
-- Solo en Studio: ServerStorage.Tutorial:Invoke("Start", player) lo empieza de
-- nuevo (los perfiles de prueba de Studio lo traen hecho), "Report" devuelve
-- el paso y los segundos que lleva y "Jump" (player, paso) salta a un paso del
-- recorrido o del Claro (lo deja en el muelle si estaba en el barco).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Tutorial = require(ReplicatedStorage.Shared.Data.Tutorial)
local World = require(ReplicatedStorage.Shared.Data.World)
local ArenaService = require(script.Parent.ArenaService)
local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local DodgeService = require(script.Parent.DodgeService)
local InventoryService = require(script.Parent.InventoryService)
local MobService = require(script.Parent.MobService)
local UltimateService = require(script.Parent.UltimateService)
local WorldService = require(script.Parent.WorldService)

local TICK = 0.2
local FLAT = Vector3.new(1, 0, 1)
-- Por debajo de esta altura cayó del barco (la cubierta está en y = 0).
local FALL_HEIGHT = -4

type Session = {
	progress: Tutorial.Progress,
	mobs: { Model },
	moveFrom: Vector3?, -- dónde empezó el paso de moverse
	docked: boolean, -- ya bajó al muelle
	startedAt: number,
}

local TutorialService = {}

local sessions: { [Player]: Session } = {}

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function publish(player: Player, session: Session)
	player:SetAttribute("TutorialStep", session.progress.Step)
	player:SetAttribute("TutorialKills", session.progress.Kills)
end

local function clearMobs(session: Session)
	for _, model in session.mobs do
		MobService.Remove(model)
	end
	table.clear(session.mobs)
end

local function toShip(player: Player)
	local ship = Tutorial.Ship
	WorldService.Travel(player, ArenaService.ShipSpawn, ship.Center - Vector3.zAxis * ship.Length)
end

local function finish(player: Player, completed: boolean)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	clearMobs(session)
	local data = DataService.Get(player)
	if data then
		data.Tutorial = true
	end
	-- Quien lo salta antes de elegir clase también se va con su arma.
	InventoryService.GiveStarterWeapon(player)
	if not completed and player:GetAttribute("Zone") == Tutorial.Zone then
		WorldService.Travel(player, ArenaService.CitySpawn, World.CityDef.PortalPlaza)
	end
	player:SetAttribute("TutorialStep", if completed then "Done" else nil)
	player:SetAttribute("TutorialKills", nil)
	if RunService:IsStudio() then
		local verb = if completed then "terminó" else "saltó"
		print(`[Tutorial] {player.Name} lo {verb} en {math.round(os.clock() - session.startedAt)} s`)
	end
end

-- Lo que pasa al entrar a un paso.
local function onStep(player: Player, session: Session)
	local step = session.progress.Step
	if step == "Move" then
		local root = aliveRoot(player)
		session.moveFrom = root and root.Position
	elseif step == "Abilities" then
		UltimateService.Fill(player)
	elseif step == "Smith" then
		-- Mara dice "Nada mal" y el barco llega al muelle.
		task.delay(Tutorial.DockDelay, function()
			if sessions[player] ~= session then
				return
			end
			clearMobs(session)
			session.docked = true
			WorldService.Travel(
				player,
				ArenaService.CitySpawn,
				Tutorial.DockArrival - Vector3.zAxis * 20,
				Tutorial.DockArrival
			)
		end)
	elseif step == "Accept" then
		-- Cruzó el portal: barco y ciudad hechos.
		local data = DataService.Get(player)
		if data and not data.Tutorial then
			data.Tutorial = true
			DataService.AddXP(player, Tutorial.XP)
		end
	elseif step == "Done" then
		finish(player, true)
	end
end

local function apply(player: Player, event: Tutorial.Event)
	local session = sessions[player]
	if not session then
		return
	end
	local kills = session.progress.Kills
	local advanced = Tutorial.Apply(session.progress, event)
	if advanced or session.progress.Kills ~= kills then
		publish(player, session)
	end
	if advanced then
		onStep(player, session)
	end
end

local function start(player: Player)
	local data = DataService.Get(player)
	if not data or sessions[player] then
		return
	end
	data.Tutorial = false
	local session: Session = {
		progress = Tutorial.New(),
		mobs = {},
		docked = false,
		startedAt = os.clock(),
	}
	sessions[player] = session
	publish(player, session)
	toShip(player)
end

-- Sus goblins: los que murieron cuentan; aparecen los que falten por la proa.
local function updateMobs(player: Player, session: Session)
	for index = #session.mobs, 1, -1 do
		if not MobService.IsAlive(session.mobs[index]) then
			table.remove(session.mobs, index)
			apply(player, { Kind = "Kill" })
			if sessions[player] ~= session then
				return
			end
		end
	end
	local wanted = Tutorial.MobsWanted(session.progress)
	if #session.mobs >= wanted then
		return
	end
	-- Aparecen quietos en la otra punta del barco: el jugador va a buscarlos.
	local root = aliveRoot(player)
	local spawns = Tutorial.SpawnsFor(if root then root.Position else Tutorial.Ship.Spawn)
	local index = 0
	while #session.mobs < wanted do
		index += 1
		local position = spawns[(index - 1) % #spawns + 1]
		table.insert(session.mobs, MobService.SpawnLoose(Tutorial.Mob, Tutorial.MobLevel, position))
	end
end

local function update(player: Player, session: Session)
	local root = aliveRoot(player)
	local step = session.progress.Step
	if Tutorial.OnShip[step] then
		if root then
			local offset = root.Position - Tutorial.Ship.Center
			if (offset * FLAT).Magnitude > Tutorial.Ship.Bounds or offset.Y < FALL_HEIGHT then
				toShip(player)
				return
			end
		end
		if step == "Move" and root then
			if not session.moveFrom then
				session.moveFrom = root.Position
			end
			local moveFrom = session.moveFrom :: Vector3
			apply(player, { Kind = "Moved", Distance = ((root.Position - moveFrom) * FLAT).Magnitude })
		end
		updateMobs(player, session)
	elseif step == "Travel" then
		local zone = player:GetAttribute("Zone")
		apply(player, { Kind = "Zone", Zone = if typeof(zone) == "string" then zone else "" })
	elseif Tutorial.InClearing[step] then
		-- Según el estado de la misión (puede saltar varios pasos de una vez).
		local data = DataService.Get(player)
		local def = Quests.ById[Tutorial.Quest]
		while data and sessions[player] == session and Tutorial.InClearing[session.progress.Step] do
			local before = session.progress.Step
			apply(player, { Kind = "Quest", Status = Quests.StatusOf(def, data.Quests, data.Level) })
			if session.progress.Step == before then
				break
			end
		end
	elseif session.docked and root then
		local stop = Tutorial.StopOf[step]
		if stop and ((root.Position - stop.Position) * FLAT).Magnitude <= Tutorial.ArriveRadius then
			apply(player, { Kind = "Arrive", Stop = step })
		end
	end
end

local function onAction(player: Player, action: unknown)
	if action == "ChooseClass" then
		if sessions[player] and sessions[player].progress.Step == "Class" then
			-- Mara le da un arma Común de nivel 1 de su clase (SelectClass llega antes).
			InventoryService.GiveStarterWeapon(player)
		end
		apply(player, { Kind = "ChooseClass" })
	elseif action == "Skip" then
		finish(player, false)
	end
end

local function createDevTools()
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "Tutorial"
	bindable.OnInvoke = function(action: string, player: Player, ...: any): any
		if action == "Start" then
			if sessions[player] then
				finish(player, false)
			end
			start(player)
			return sessions[player] ~= nil
		elseif action == "Jump" then
			local session = sessions[player]
			local step = ...
			if not session or not table.find(Tutorial.Steps, step) or Tutorial.OnShip[step] then
				return false
			end
			clearMobs(session)
			session.docked = true
			if player:GetAttribute("Zone") == Tutorial.Zone then
				WorldService.Travel(player, ArenaService.CitySpawn, Tutorial.DockArrival)
			end
			session.progress.Step = step
			publish(player, session)
			onStep(player, session)
			return true
		elseif action == "Report" then
			local session = sessions[player]
			return session and { Step = session.progress.Step, Seconds = os.clock() - session.startedAt }
		end
		return nil
	end
	bindable.Parent = ServerStorage
end

function TutorialService:Start()
	if RunService:IsStudio() then
		createDevTools()
	end
	Remotes.OnServerEvent("TutorialAction", onAction)
	DodgeService.OnDodge(function(player)
		apply(player, { Kind = "Dodge" })
	end)
	CombatService.OnActiveUsed(function(player, _abilityId, isUltimate)
		apply(player, { Kind = if isUltimate then "Ultimate" else "Active" })
	end)
	DataService.OnLoaded(function(player, data)
		if not data.Tutorial then
			start(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		sessions[player] = nil
		if session then
			clearMobs(session)
		end
	end)

	while true do
		task.wait(TICK)
		for player, session in sessions do
			if player.Parent then
				update(player, session)
			end
		end
	end
end

return TutorialService
