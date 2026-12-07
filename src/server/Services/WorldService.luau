--!strict
-- Los jugadores en el mundo por zonas (Data/World, PLAN.md "Reglas de los
-- portales" y "Reglas de dificultad"):
--   * Al entrar aparecen en la Ciudadela. El portal de una zona lleva a su
--     primera fogata, en el mismo servidor, si el jugador llegó a su nivel
--     (World.PortalOpen; el cliente lo muestra encendido o apagado).
--   * Fogatas (y la de la plaza central de la ciudad): al acercarse a una, pasa
--     a ser su punto de reaparición (Player.RespawnLocation) y fuera de combate
--     recupera vida. Las de las zonas quedan descubiertas en el perfil
--     (`Campfires`, con el aviso "Campfire.Discovered" y CampfireSync), y desde
--     una se viaja a las otras descubiertas de la misma zona, fuera de combate
--     (remoto CampfireTravel; la lista es del cliente, TravelController).
--   * Morir no quita nada: se reaparece en la última fogata a los 10 s
--     (Players.RespawnTime).
--   * Volver a la ciudad: 5 s de canalización (remoto ReturnToCity) que se cortan
--     al recibir daño o al moverse. En un servidor de mazmorra la vuelta la hace
--     DungeonService (WorldService.OnReturn), con TeleportService. El cliente muestra la barra con el atributo
--     "ReturnEndsAt" (hora del servidor en que termina).
-- Atributos del jugador: "Zone" (World.City o el Id de la zona) y "Subarea"
-- (la de la última fogata, nil en la ciudad).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Tutorial = require(ReplicatedStorage.Shared.Data.Tutorial)
local World = require(ReplicatedStorage.Shared.Data.World)
local ArenaService = require(script.Parent.ArenaService)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local SpecService = require(script.Parent.SpecService)

local TICK = 0.2
local FLAT = Vector3.new(1, 0, 1)
-- Diferencia de altura máxima para contar como junto a la fogata.
local CAMPFIRE_HEIGHT = 8
-- Altura sobre el punto de llegada al viajar (para no aparecer dentro del suelo).
local ARRIVE_HEIGHT = 3

type Channel = { start: Vector3, endsAt: number }

local WorldService = {}

local channels: { [Player]: Channel } = {}
-- Portal de cada zona (para saber el nivel que pide) y quienes escuchan los cruces.
local portalOfZone: { [string]: World.PortalDef } = {}
local portalListeners: { (Player, string) -> () } = {}
-- Quien se hace cargo de la vuelta a la ciudad en vez de viajar en este
-- servidor (DungeonService, en un servidor de mazmorra). Devuelve si lo hizo.
local returnHandler: ((Player) -> boolean)? = nil

local function aliveRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

-- Deja `spawn` como punto de reaparición y anota la zona y la subárea.
local function setRestPoint(player: Player, spawn: SpawnLocation)
	player.RespawnLocation = spawn
	player:SetAttribute("Zone", spawn:GetAttribute("Zone"))
	player:SetAttribute("Subarea", spawn:GetAttribute("Subarea"))
end

local function cancelChannel(player: Player)
	if channels[player] then
		channels[player] = nil
		player:SetAttribute("ReturnEndsAt", nil)
	end
end

-- Lleva al personaje junto a `spawn` (o a `at`, si se da; mirando hacia
-- `lookAt`) y deja `spawn` como punto de reaparición.
local function travel(player: Player, spawn: SpawnLocation, lookAt: Vector3?, at: Vector3?)
	-- Primero la zona: el cliente distingue así una vuelta terminada de una cortada.
	setRestPoint(player, spawn)
	cancelChannel(player)
	local character = player.Character
	if character then
		local position = (at or spawn.Position) + Vector3.new(0, ARRIVE_HEIGHT, 0)
		local facing = if lookAt then Vector3.new(lookAt.X, position.Y, lookAt.Z) else position - Vector3.zAxis
		character:PivotTo(CFrame.lookAt(position, facing))
	end
end

-- Se llega a la plaza central mirando hacia la plaza de portales.
local function travelToCity(player: Player)
	travel(player, ArenaService.CitySpawn, World.CityDef.PortalPlaza)
end

local function onReturnToCity(player: Player, start: unknown)
	if start == false then
		cancelChannel(player)
		return
	end
	-- Del barco del tutorial se sale terminándolo o saltándolo.
	local zone = player:GetAttribute("Zone")
	if start ~= true or channels[player] or zone == World.City or zone == Tutorial.Zone then
		return
	end
	local root = aliveRoot(player)
	if not root then
		return
	end
	local endsAt = workspace:GetServerTimeNow() + World.ReturnChannel
	channels[player] = { start = root.Position, endsAt = endsAt }
	player:SetAttribute("ReturnEndsAt", endsAt)
end

-- Canalización en curso: se corta si murió o se movió; si llegó al final, viaja.
local function updateChannel(player: Player, channel: Channel, now: number)
	local root = aliveRoot(player)
	if not root or ((root.Position - channel.start) * FLAT).Magnitude > World.ReturnMoveTolerance then
		cancelChannel(player)
	elseif now >= channel.endsAt then
		cancelChannel(player)
		if not (returnHandler and returnHandler(player)) then
			travelToCity(player)
		end
	end
end

-- Fogata a cuyo alcance está `root` (también la de la ciudad), o nil.
local function campfireAt(root: BasePart): SpawnLocation?
	for _, campfire in ArenaService.Campfires do
		local offset = root.Position - campfire.Position
		if (offset * FLAT).Magnitude <= World.CampfireRadius and math.abs(offset.Y) <= CAMPFIRE_HEIGHT then
			return campfire
		end
	end
	return nil
end

local function syncCampfires(player: Player)
	local data = DataService.Get(player)
	if data then
		Remotes.Event("CampfireSync"):FireClient(player, data.Campfires)
	end
end

-- Anota la fogata `id` de una zona como descubierta (una vez por cuenta).
local function discover(player: Player, id: string)
	local data = DataService.Get(player)
	if not data or data.Campfires[id] then
		return
	end
	data.Campfires[id] = true
	syncCampfires(player)
	Remotes.Event("ZoneNotice"):FireClient(player, "Campfire.Discovered", {}, { name = `Campfire.{id}` })
end

-- Fogatas: la que tiene a su alcance pasa a ser el punto de reaparición (y
-- queda descubierta) y, fuera de combate, cura una parte de la vida máxima por segundo.
local function updateCampfires(player: Player, dt: number)
	local root, humanoid = aliveRoot(player)
	local campfire = root and campfireAt(root)
	if not campfire or not humanoid then
		return
	end
	if player.RespawnLocation ~= campfire then
		setRestPoint(player, campfire)
	end
	local id = campfire:GetAttribute("Campfire")
	if typeof(id) == "string" then
		discover(player, id)
	end
	if humanoid.Health < humanoid.MaxHealth and not SpecService.InCombat(player) then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * World.CampfireHeal * dt)
	end
end

-- Viaje entre fogatas: desde una fogata de una zona a otra descubierta de la
-- misma zona, vivo y fuera de combate.
local function onCampfireTravel(player: Player, id: unknown)
	local destination = if typeof(id) == "string" then World.Campfires[id] else nil
	local target = destination and ArenaService.Campfires[destination.Id]
	local data = DataService.Get(player)
	local root = aliveRoot(player)
	local here = root and campfireAt(root)
	if
		not destination
		or not target
		or not data
		or not data.Campfires[destination.Id]
		or not here
		or here == target
		or here:GetAttribute("Zone") ~= destination.Zone
		or SpecService.InCombat(player)
	then
		return
	end
	travel(player, target)
end

-- Seguro por si alguien sale del mapa: quien cae por debajo de
-- World.FallLimit vuelve a su punto de reaparición (la última fogata o la ciudad).
local function catchFall(player: Player)
	local root = aliveRoot(player)
	local spawn = player.RespawnLocation
	local character = player.Character
	if root and spawn and character and root.Position.Y < World.FallLimit then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(CFrame.new(spawn.Position + Vector3.new(0, ARRIVE_HEIGHT, 0)))
	end
end

local function onCharacterAdded(player: Player, character: Model)
	cancelChannel(player)
	local spawn = player.RespawnLocation
	if not spawn then
		return
	end
	setRestPoint(player, spawn)
	-- Si el personaje llegó antes de que hubiera punto de reaparición, aparece
	-- donde Roblox eligió: se lo lleva al suyo.
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and root:IsA("BasePart") and (root.Position - spawn.Position).Magnitude > 10 then
		character:PivotTo(CFrame.new(spawn.Position + Vector3.new(0, ARRIVE_HEIGHT, 0)))
	end
end

local function onPlayerAdded(player: Player)
	player.RespawnLocation = ArenaService.CitySpawn
	player:SetAttribute("Zone", World.City)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

-- Lleva a `player` a la primera fogata de `zoneId` como si cruzara su portal:
-- vivo y con el nivel que pide. Devuelve si viajó.
function WorldService.EnterZone(player: Player, zoneId: string): boolean
	local portalDef = portalOfZone[zoneId]
	local entry = World.Entry(zoneId)
	local campfire = entry and ArenaService.Campfires[entry.Id]
	local level = player:GetAttribute("Level")
	if
		not portalDef
		or not campfire
		or typeof(level) ~= "number"
		or not World.PortalOpen(portalDef, level)
		or not aliveRoot(player)
	then
		return false
	end
	travel(player, campfire, campfire.Position - Vector3.zAxis)
	return true
end

-- Lleva a `player` a `spawn` (su nuevo punto de reaparición, con su zona), o a
-- `at` si se da, mirando hacia `lookAt`. Lo usa el tutorial: al barco, al
-- muelle y a la plaza al saltarlo.
function WorldService.Travel(player: Player, spawn: SpawnLocation, lookAt: Vector3?, at: Vector3?)
	travel(player, spawn, lookAt, at)
end

-- Lleva a `player` a la plaza central de la ciudad (salir de una mazmorra
-- jugada en este mismo servidor, en Studio).
function WorldService.ToCity(player: Player)
	travelToCity(player)
end

-- `handler` decide qué hacer al terminar la vuelta a la ciudad; si devuelve
-- false, se viaja como siempre. Uno solo (DungeonService).
function WorldService.OnReturn(handler: (Player) -> boolean)
	returnHandler = handler
end

-- Avisa cada vez que un jugador cruza un portal de la ciudad, con la zona.
function WorldService.OnPortal(listener: (Player, string) -> ())
	table.insert(portalListeners, listener)
end

function WorldService:Init()
	Players.RespawnTime = World.RespawnTime
end

function WorldService:Start()
	Remotes.OnServerEvent("ReturnToCity", onReturnToCity)
	Remotes.OnServerEvent("CampfireTravel", onCampfireTravel)
	DataService.OnLoaded(syncCampfires)
	DamageService.OnPlayerHurt(function(character)
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			cancelChannel(player)
		end
	end)

	-- Portales de la ciudad: tocarlos lleva a la primera fogata de su zona si el
	-- jugador tiene el nivel (el nivel lo publica DataService).
	for gate, portalDef in ArenaService.Portals do
		portalOfZone[portalDef.Zone] = portalDef
		gate.Touched:Connect(function(hit)
			local character = hit.Parent
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and WorldService.EnterZone(player, portalDef.Zone) then
				for _, listener in portalListeners do
					task.spawn(listener, player, portalDef.Zone)
				end
			end
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		channels[player] = nil
	end)

	while true do
		local dt = task.wait(TICK)
		local now = workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			local channel = channels[player]
			if channel then
				updateChannel(player, channel, now)
			end
			catchFall(player)
			updateCampfires(player, dt)
		end
	end
end

return WorldService
