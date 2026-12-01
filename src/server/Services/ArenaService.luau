--!strict
-- Mundo en caja gris armado en código (para que viva en Git) a partir de
-- Data/World: la geometría de cada subárea, su fogata (SpawnLocation, punto de
-- reaparición) y su tablón de encargos (etiqueta "QuestBoard"), la Ciudadela (terraza, plaza de portales, lugares, zona de
-- práctica y muelle) y los cuerpos de los NPCs (Data/Npcs).
-- Los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService; los mobs, MobService.
--
-- Claro del Molino (la subárea de prueba de la Fase 0). Plano (vista de
-- arriba, -Z es hacia el fondo):
--   z = -8      fogata
--   z = -50     entrada a la subárea
--   z = -90     campamento de goblins (izquierda, cajas)
--   z = -125    campamento de arañas (derecha, pilares para cubrirse)
--   z = -170    manada de lobos (izquierda, campo abierto)
--   z = -235    arena del jefe (círculo con entrada al frente)
-- La Ciudadela queda detrás de la fogata, con su centro en z = 300 (ver el
-- plano en la ficha de la Ciudadela; los lugares los dibuja el cliente con
-- su cartel, CityController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local World = require(ReplicatedStorage.Shared.Data.World)

local ArenaService = {}

local FLOOR_TOP = 0.1
local WALL_HEIGHT = 10

local GREY = Color3.fromRGB(150, 150, 155)
local DARK = Color3.fromRGB(105, 105, 112)
local LIGHT = Color3.fromRGB(185, 185, 190)
local ARENA = Color3.fromRGB(120, 100, 95)
-- Ciudadela: piedra blanca, dorado en los puntos de interés y azul en techos
-- y agua (PLAN.md, "Ambiente por zona").
local CITY_STONE = Color3.fromRGB(225, 222, 212)
local CITY_TRIM = Color3.fromRGB(190, 185, 172)
local CITY_GOLD = Color3.fromRGB(230, 185, 70)
local CITY_ROOF = Color3.fromRGB(70, 110, 190)
local CITY_WATER = Color3.fromRGB(80, 150, 220)
local SEA = Color3.fromRGB(45, 95, 150)
-- Arena de la zona de práctica: se ve dónde se puede pelear en la ciudad.
local CITY_SAND = Color3.fromRGB(205, 180, 135)
-- Portal apagado (el cliente lo pinta con el acento de la zona al encenderse).
local PORTAL_OFF = Color3.fromRGB(120, 120, 128)

local BOSS_CENTER = Vector3.new(0, 0, -235)
local BOSS_RADIUS = 28

ArenaService.BossCenter = BOSS_CENTER
ArenaService.BossRadius = BOSS_RADIUS

-- Fogata de cada subárea, por Id (atributos "Zone" y "Subarea").
ArenaService.Campfires = {} :: { [string]: SpawnLocation }
-- La fogata de la ciudad también está en Campfires, con la clave World.City.
-- Punto de aparición de la ciudad (atributo "Zone" = World.City).
ArenaService.CitySpawn = (nil :: any) :: SpawnLocation
-- Portales de la ciudad: la parte que se toca y su portal en los datos.
ArenaService.Portals = {} :: { [BasePart]: World.PortalDef }

local folder: Folder

local function block(name: string, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

-- Bloque apoyado en el suelo, con su centro horizontal en (x, z).
local function onFloor(name: string, size: Vector3, x: number, z: number, color: Color3, yaw: number?): Part
	local cframe = CFrame.new(x, FLOOR_TOP + size.Y / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	return block(name, size, cframe, color)
end

local function spawnPoint(name: string, position: Vector3, color: Color3, zone: string): SpawnLocation
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = name
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- sin campo de fuerza
	spawn.Color = color
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn:SetAttribute("Zone", zone)
	spawn.Parent = folder
	for _, decal in spawn:GetChildren() do
		decal:Destroy() -- sin el logo de aparición
	end
	return spawn
end

-- Leños y llama junto a un punto de aparición.
local function campfireLogs(center: Vector3)
	local flame = block(
		"Flame",
		Vector3.new(1.2, 1.6, 1.2),
		CFrame.new(center + Vector3.new(0, 1.8, 0)),
		Color3.fromRGB(255, 140, 50)
	)
	flame.Material = Enum.Material.Neon
	flame.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 80)
	light.Range = 14
	light.Parent = flame
	for i = 0, 3 do
		local angle = i * math.pi / 2
		block(
			"Log",
			Vector3.new(0.6, 0.6, 2.2),
			CFrame.new(center + Vector3.new(0, 1.3, 0))
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, 0.9)
				* CFrame.Angles(math.rad(25), 0, 0),
			Color3.fromRGB(100, 70, 40)
		).CanCollide =
			false
	end
end

local function buildCampfire(subarea: World.SubareaDef)
	local spawn = spawnPoint("Campfire", subarea.Campfire, Color3.fromRGB(90, 70, 55), subarea.Zone)
	spawn:SetAttribute("Subarea", subarea.Id)
	ArenaService.Campfires[subarea.Id] = spawn
	campfireLogs(subarea.Campfire + Vector3.new(3, 0, -3))
end

-- Tablón de encargos: dos postes y una tabla mirando a la fogata. El cartel,
-- el marcador y el panel son del cliente (QuestController).
local function buildBoard(subarea: World.SubareaDef)
	local look = CFrame.lookAt(subarea.Board, Vector3.new(subarea.Campfire.X, subarea.Board.Y, subarea.Campfire.Z))
	local wood = Color3.fromRGB(120, 85, 50)
	for _, x in { -2.2, 2.2 } do
		block("BoardPost", Vector3.new(0.5, 6, 0.5), look * CFrame.new(x, FLOOR_TOP + 3, 0), wood)
	end
	local plank = block("QuestBoard", Vector3.new(5.4, 3.2, 0.4), look * CFrame.new(0, FLOOR_TOP + 4.2, 0), wood)
	plank.Material = Enum.Material.Wood
	for i, offset in { Vector3.new(-1.2, 0.5, -0.25), Vector3.new(1, 0.3, -0.25), Vector3.new(0, -0.7, -0.25) } do
		local paper = block(`Notice{i}`, Vector3.new(1.4, 1.2, 0.05), plank.CFrame * CFrame.new(offset), LIGHT)
		paper.CanCollide = false
	end
	plank:SetAttribute("Subarea", subarea.Id)
	CollectionService:AddTag(plank, "QuestBoard")
end

local function buildBounds()
	-- Suelo de la subárea, apenas sobre la base.
	block("Floor", Vector3.new(140, 1, 222), CFrame.new(0, FLOOR_TOP - 0.5, -160), GREY)
	local w = 2
	onFloor("WallWest", Vector3.new(w, WALL_HEIGHT, 222), -71, -160, DARK)
	onFloor("WallEast", Vector3.new(w, WALL_HEIGHT, 222), 71, -160, DARK)
	onFloor("WallBack", Vector3.new(144, WALL_HEIGHT, w), 0, -271, DARK)
	-- Frente con entrada de 16 studs al medio.
	onFloor("WallFrontLeft", Vector3.new(63, WALL_HEIGHT, w), -39.5, -49, DARK)
	onFloor("WallFrontRight", Vector3.new(63, WALL_HEIGHT, w), 39.5, -49, DARK)
	onFloor("GatePostLeft", Vector3.new(3, WALL_HEIGHT + 3, 3), -8, -49, LIGHT)
	onFloor("GatePostRight", Vector3.new(3, WALL_HEIGHT + 3, 3), 8, -49, LIGHT)
end

local function buildCamps()
	-- Goblins: cajas y una carpa.
	onFloor("Crate", Vector3.new(4, 4, 4), -40, -84, LIGHT, 15)
	onFloor("Crate", Vector3.new(4, 4, 4), -20, -100, LIGHT, -20)
	onFloor("Crate", Vector3.new(3, 3, 3), -41, -88, LIGHT, 40)
	local tent = Instance.new("WedgePart")
	tent.Name = "Tent"
	tent.Size = Vector3.new(8, 5, 5)
	tent.CFrame = CFrame.new(-45, FLOOR_TOP + 2.5, -100) * CFrame.Angles(0, math.rad(90), 0)
	tent.Color = Color3.fromRGB(140, 110, 80)
	tent.Material = Enum.Material.SmoothPlastic
	tent.Anchored = true
	tent.Parent = folder

	-- Arañas: pilares para cortar la línea de los escupitajos.
	onFloor("Pillar", Vector3.new(3, 12, 3), 27, -117, LIGHT)
	onFloor("Pillar", Vector3.new(3, 12, 3), 42, -134, LIGHT)
	onFloor("Pillar", Vector3.new(3, 12, 3), 22, -136, LIGHT)
	onFloor("Pillar", Vector3.new(3, 12, 3), 46, -112, LIGHT)

	-- Plataforma alta con rampa, para probar alturas.
	onFloor("Platform", Vector3.new(16, 4, 16), 55, -165, LIGHT)
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Ramp"
	ramp.Size = Vector3.new(8, 4, 10)
	ramp.CFrame = CFrame.new(55, FLOOR_TOP + 2, -152) * CFrame.Angles(0, math.rad(180), 0)
	ramp.Color = LIGHT
	ramp.Material = Enum.Material.SmoothPlastic
	ramp.Anchored = true
	ramp.Parent = folder

	-- Lobos: unas rocas sueltas en campo abierto.
	onFloor("Rock", Vector3.new(6, 3, 5), -45, -162, DARK, 20)
	onFloor("Rock", Vector3.new(5, 2.5, 6), -15, -185, DARK, -35)
end

local function buildBossArena()
	local floor = block(
		"BossFloor",
		Vector3.new(0.2, BOSS_RADIUS * 2, BOSS_RADIUS * 2),
		CFrame.new(BOSS_CENTER + Vector3.new(0, FLOOR_TOP + 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		ARENA,
		Enum.PartType.Cylinder
	)
	floor.CanCollide = false

	-- Anillo de muros con una entrada mirando hacia la fogata (+Z).
	local segments = 28
	local wallRadius = BOSS_RADIUS + 1
	local segmentLength = 2 * math.pi * wallRadius / segments + 0.3
	for i = 0, segments - 1 do
		local angle = (i + 0.5) / segments * 2 * math.pi
		-- Ángulo 0 = +Z: se dejan 3 segmentos libres para la entrada.
		local fromFront = math.abs(math.atan2(math.sin(angle), math.cos(angle)))
		if fromFront > math.rad(20) then
			local position = BOSS_CENTER + Vector3.new(math.sin(angle) * wallRadius, 0, math.cos(angle) * wallRadius)
			local cframe = CFrame.lookAt(position, BOSS_CENTER) * CFrame.new(0, FLOOR_TOP + 4, 0)
			block("ArenaWall", Vector3.new(segmentLength, 8, 2), cframe, DARK)
		end
	end
end

-- Distancia libre desde `from` en la dirección `direction` (horizontal) hasta
-- chocar con el escenario, como mucho `maxDistance`.
function ArenaService.FreeDistance(from: Vector3, direction: Vector3, maxDistance: number): number
	local flat = direction * Vector3.new(1, 0, 1)
	if flat.Magnitude < 1e-3 then
		return 0
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local origin = Vector3.new(from.X, FLOOR_TOP + 1.5, from.Z)
	local hit = workspace:Raycast(origin, flat.Unit * maxDistance, params)
	return if hit then math.max(0, hit.Distance - 1) else maxDistance
end

-- Disco fino sobre el suelo (plazas y lugares), sin colisión.
local function disc(name: string, center: Vector3, radius: number, color: Color3, height: number?): Part
	local part = block(
		name,
		Vector3.new(height or 0.2, radius * 2, radius * 2),
		CFrame.new(center + Vector3.new(0, FLOOR_TOP + (height or 0.2) / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		Enum.PartType.Cylinder
	)
	part.CanCollide = false
	return part
end

-- Anillo de bloques de `height` alrededor de `center`, dejando libres los
-- ángulos (0 = +Z) que `gap` devuelva como verdaderos.
local function ring(
	name: string,
	center: Vector3,
	radius: number,
	height: number,
	color: Color3,
	gap: (number) -> boolean
)
	local segments = math.ceil(2 * math.pi * radius / 8)
	local length = 2 * math.pi * radius / segments + 0.3
	for i = 0, segments - 1 do
		local angle = (i + 0.5) / segments * 2 * math.pi
		if not gap(angle) then
			local position = center + Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius)
			local cframe = CFrame.lookAt(position, center) * CFrame.new(0, FLOOR_TOP + height / 2, 0)
			block(name, Vector3.new(length, height, 1.5), cframe, color)
		end
	end
end

local function buildTerrace(city: World.CityDef)
	local center = city.Center
	-- Terraza: cilindro grueso, con el mar abajo para no caer al vacío (se
	-- vuelve a subir por el muelle).
	block(
		"CityFloor",
		Vector3.new(12, city.Radius * 2, city.Radius * 2),
		CFrame.new(center + Vector3.new(0, FLOOR_TOP - 6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		CITY_STONE,
		Enum.PartType.Cylinder
	)
	local seaTop = city.Dock.Y + FLOOR_TOP - 0.5
	block("Sea", Vector3.new(700, 1, 700), CFrame.new(center.X, seaTop - 0.5, center.Z), SEA)
	-- Baranda con la salida de la escalinata al sur (+Z).
	local opening = math.asin(9 / city.Radius)
	ring("Railing", center, city.Radius - 1, 3, CITY_TRIM, function(angle)
		return math.abs(math.atan2(math.sin(angle), math.cos(angle))) < opening
	end)

	-- Escalinata y muelle.
	local drop = center.Y - city.Dock.Y
	local stairs = Instance.new("WedgePart")
	stairs.Name = "Stairs"
	stairs.Size = Vector3.new(16, drop, drop * 2)
	stairs.CFrame = CFrame.new(center.X, FLOOR_TOP - drop / 2, center.Z + city.Radius - 1 + drop)
		* CFrame.Angles(0, math.rad(180), 0)
	stairs.Color = CITY_TRIM
	stairs.Material = Enum.Material.SmoothPlastic
	stairs.Anchored = true
	stairs.Parent = folder
	local dockStart = center.Z + city.Radius - 1 + drop * 2
	local dockLength = city.Dock.Z - dockStart + 20
	block(
		"Dock",
		Vector3.new(24, 1, dockLength),
		CFrame.new(city.Dock.X, city.Dock.Y + FLOOR_TOP - 0.5, dockStart + dockLength / 2),
		Color3.fromRGB(140, 105, 70)
	)

	-- Plaza central: fuente y fogata de la ciudad.
	disc("PlazaFloor", center, 26, CITY_TRIM)
	local basin = disc("Fountain", center, 7, CITY_TRIM, 2)
	basin.CanCollide = true
	disc("FountainWater", center + Vector3.new(0, 2, 0), 6.2, CITY_WATER, 0.2).Material = Enum.Material.Glass
	onFloor("FountainColumn", Vector3.new(2, 7, 2), center.X, center.Z, CITY_STONE)
	local spawn = spawnPoint("CitySpawn", city.Spawn, CITY_TRIM, World.City)
	ArenaService.CitySpawn = spawn
	ArenaService.Campfires[World.City] = spawn
	campfireLogs(city.Spawn + Vector3.new(6, 0, 0))
end

-- Plaza de portales: cada portal mira al centro de la plaza; el cliente lo
-- enciende según el nivel del jugador (etiqueta "CityPortal").
local function buildPortals(city: World.CityDef)
	disc("PortalPlazaFloor", city.PortalPlaza, 36, CITY_TRIM)
	disc("PortalPlazaInlay", city.PortalPlaza, 6, CITY_GOLD, 0.4)
	for _, portalDef in city.Portals do
		local base = CFrame.lookAt(
			portalDef.Position,
			city.PortalPlaza * Vector3.new(1, 0, 1) + Vector3.new(0, portalDef.Position.Y, 0)
		)
		local function at(size: Vector3, offset: Vector3, name: string, color: Color3): Part
			return block(name, size, base * CFrame.new(offset), color)
		end
		at(Vector3.new(14, 1, 5), Vector3.new(0, FLOOR_TOP + 0.5, 0), "PortalStep", CITY_TRIM)
		at(Vector3.new(1.5, 13, 1.5), Vector3.new(-5.5, FLOOR_TOP + 7.5, 0), "PortalPost", CITY_STONE)
		at(Vector3.new(1.5, 13, 1.5), Vector3.new(5.5, FLOOR_TOP + 7.5, 0), "PortalPost", CITY_STONE)
		at(Vector3.new(12.5, 1.5, 1.5), Vector3.new(0, FLOOR_TOP + 14.75, 0), "PortalTop", CITY_GOLD).CanCollide = false
		local gate = at(Vector3.new(9.5, 12, 1), Vector3.new(0, FLOOR_TOP + 7, 0), "Portal", PORTAL_OFF)
		gate.Material = Enum.Material.Glass
		gate.Transparency = 0.4
		gate.CanCollide = false
		gate:SetAttribute("Zone", portalDef.Zone)
		gate:SetAttribute("Level", portalDef.Level)
		gate:SetAttribute("Accent", portalDef.Accent)
		CollectionService:AddTag(gate, "CityPortal")
		ArenaService.Portals[gate] = portalDef
	end
end

-- Lugares como puntos: un disco, un puesto de espaldas al centro de la ciudad
-- y un poste con remate dorado (gris si está cerrado), que lleva el cartel
-- (etiqueta "CityPlace", atributos "Place" y "Open").
local function buildPlaces(city: World.CityDef)
	for _, placeDef in city.Places do
		local position = placeDef.Position
		local accent = if placeDef.Open then CITY_GOLD else PORTAL_OFF
		disc("PlaceFloor", position, 9, if placeDef.Open then CITY_TRIM else CITY_STONE)
		local away = (position - city.Center) * Vector3.new(1, 0, 1)
		if placeDef.Id ~= "Dock" and placeDef.Id ~= "Practice" and away.Magnitude > 1 then
			local back = position + away.Unit * 8
			local facing = CFrame.lookAt(back, position * Vector3.new(1, 0, 1) + Vector3.new(0, back.Y, 0))
			block("Booth", Vector3.new(12, 7, 5), facing * CFrame.new(0, FLOOR_TOP + 3.5, 0), CITY_STONE)
			local roof =
				block("BoothRoof", Vector3.new(13, 1, 6), facing * CFrame.new(0, FLOOR_TOP + 7.5, 0), CITY_ROOF)
			roof.CanCollide = false
		end
		local post = block(
			"PlaceMarker",
			Vector3.new(1, 6, 1),
			CFrame.new(position + Vector3.new(0, FLOOR_TOP + 3, 0)),
			CITY_TRIM
		)
		local top = block(
			"PlaceMarkerTop",
			Vector3.new(1.8, 1.8, 1.8),
			CFrame.new(position + Vector3.new(0, FLOOR_TOP + 6.9, 0)),
			accent
		)
		if placeDef.Open then
			top.Material = Enum.Material.Neon
		end
		post:SetAttribute("Place", placeDef.Id)
		post:SetAttribute("Open", placeDef.Open)
		CollectionService:AddTag(post, "CityPlace")
	end
end

local function buildCity()
	local city = World.CityDef
	buildTerrace(city)
	buildPortals(city)
	-- Más bajo que los discos de los lugares, para que el del cartel quede encima.
	disc("PracticeYard", city.Practice.Center, city.Practice.Radius, CITY_SAND, 0.12)
	buildPlaces(city)
end

-- NPC en caja gris: un R15 de Roblox con los colores de su ficha, anclado y
-- sin el nombre de Roblox (el cartel, el marcador y el diálogo son del
-- cliente, NpcController). Etiqueta "Npc" y atributo "Npc" con su Id.
local function buildNpc(def: Npcs.NpcDef)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = def.Colors.Skin
	description.LeftArmColor = def.Colors.Skin
	description.RightArmColor = def.Colors.Skin
	description.TorsoColor = def.Colors.Torso
	description.LeftLegColor = def.Colors.Legs
	description.RightLegColor = def.Colors.Legs
	local ok, result = pcall(Players.CreateHumanoidModelFromDescription, Players, description, Enum.HumanoidRigType.R15)
	if not ok then
		warn(`[ArenaService] No se pudo armar el NPC {def.Id}: {result}`)
		return
	end
	local model = result :: Model
	model.Name = def.Id
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	root.Anchored = true
	local position = def.Position + Vector3.new(0, FLOOR_TOP + humanoid.HipHeight + root.Size.Y / 2, 0)
	model:PivotTo(CFrame.lookAt(position, Vector3.new(def.LookAt.X, position.Y, def.LookAt.Z)))
	model:SetAttribute("Npc", def.Id)
	CollectionService:AddTag(model, "Npc")
	model.Parent = folder
end

-- Geometría de cada subárea por Id (sin la fogata, que sale de los datos).
local BUILDERS: { [string]: () -> () } = {
	MillClearing = function()
		buildBounds()
		buildCamps()
		buildBossArena()
	end,
}

function ArenaService:Init()
	local old = workspace:FindFirstChild("TestArea")
	if old then
		old:Destroy()
	end
	-- El SpawnLocation que pueda traer el place no se usa: se aparece en la
	-- ciudad o en la última fogata (WorldService).
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child.Enabled = false
		end
	end
	folder = Instance.new("Folder")
	folder.Name = "TestArea"
	buildCity()
	for _, subarea in World.Subareas do
		buildCampfire(subarea)
		buildBoard(subarea)
		local build = BUILDERS[subarea.Id]
		if build then
			build()
		end
	end
	folder.Parent = workspace
	-- Armar un R15 espera a Roblox: van aparte para no frenar el arranque.
	for _, def in Npcs.List do
		task.spawn(buildNpc, def)
	end
end

return ArenaService
