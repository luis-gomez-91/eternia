--!strict
-- Mundo en caja gris armado en código (para que viva en Git) a partir de
-- Data/World: la geometría de cada subárea, su fogata (SpawnLocation, punto de
-- reaparición) y su tablón de encargos (etiqueta "QuestBoard"), la Ciudadela (terraza, plaza de portales, lugares, zona de
-- práctica y muelle) y los cuerpos de los NPCs (Data/Npcs).
-- Los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService; los mobs, MobService.
--
-- Bosque Sombrío: mapa abierto de 700 studs por lado al oeste de la ciudad
-- (plano en World.Shadowwood y en la ficha de la zona), con el suelo de cada
-- subárea según su `Region`. Los árboles, rocas y el molino usan los modelos de
-- ServerStorage.ClaroProps si están en el place (si no, bloques).
-- La Ciudadela tiene su centro en z = 300 (ver el
-- plano en la ficha de la Ciudadela; los lugares los dibuja el cliente con
-- su cartel, CityController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Tutorial = require(ReplicatedStorage.Shared.Data.Tutorial)
local World = require(ReplicatedStorage.Shared.Data.World)
local ZoneProps = require(script.Parent.Parent.ZoneProps)

local WOOD_BROWN = Color3.fromRGB(120, 85, 50)

local ArenaService = {}

local FLOOR_TOP = 0.1
local WALL_HEIGHT = 10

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
-- Bosque Sombrío en caja gris: verdes oscuros, musgo, piedra del templo y el
-- morado de las raíces negras (PLAN.md, "Ambiente por zona").
local FOREST_FLOOR = Color3.fromRGB(70, 95, 60)
local RUINS_FLOOR = Color3.fromRGB(95, 105, 85)
local TRUNK = Color3.fromRGB(85, 60, 40)
local CANOPY = Color3.fromRGB(50, 85, 45)
local TEMPLE = Color3.fromRGB(140, 145, 130)
local ROOT = Color3.fromRGB(140, 70, 200)
local ROOT_DARK = Color3.fromRGB(45, 30, 55)
local WEB = Color3.fromRGB(235, 235, 240)
local WATER = Color3.fromRGB(70, 130, 170)
local BONE = Color3.fromRGB(225, 220, 200)
local FIREFLY = Color3.fromRGB(240, 230, 120)
-- Mapa abierto: prado del Claro, roca de los bordes, caminos y trigo.
local FIELD = Color3.fromRGB(105, 135, 70)
local ROCK = Color3.fromRGB(110, 108, 100)
local ROCK_DARK = Color3.fromRGB(82, 80, 76)
local PATH = Color3.fromRGB(160, 135, 95)
local WHEAT = Color3.fromRGB(215, 185, 95)
local SW = World.Shadowwood
local RS = World.RedSands
-- Arenas Rojas en caja gris: arena rojiza y ocre, turquesa en el agua y los
-- detalles de la ciudad, vendas crema y oro viejo (PLAN.md, "Ambiente por zona").
local SAND_FLOOR = Color3.fromRGB(176, 108, 78)
local SAND_LIGHT = Color3.fromRGB(205, 160, 110)
local SAND_CITY = Color3.fromRGB(190, 150, 110)
local SANDSTONE = Color3.fromRGB(198, 168, 122)
local SANDSTONE_DARK = Color3.fromRGB(150, 120, 88)
local TURQUOISE = Color3.fromRGB(60, 190, 180)
local OLD_GOLD = Color3.fromRGB(205, 165, 70)
local PALM = Color3.fromRGB(60, 120, 55)
local SALT = Color3.fromRGB(235, 232, 225)
local CANVAS = Color3.fromRGB(215, 195, 160)

-- Claro del Ogro (jefe de la historia 2 y del Ogro de la Prueba, BossTrial).
local BOSS_RADIUS = 28

ArenaService.BossCenter = World.Shadowwood.OgreClearing
ArenaService.BossRadius = BOSS_RADIUS

-- Fogata de cada subárea, por Id (atributos "Zone" y "Subarea").
ArenaService.Campfires = {} :: { [string]: SpawnLocation }
-- La fogata de la ciudad también está en Campfires, con la clave World.City.
-- Punto de aparición de la ciudad (atributo "Zone" = World.City).
ArenaService.CitySpawn = (nil :: any) :: SpawnLocation
-- Portales de la ciudad: la parte que se toca y su portal en los datos.
ArenaService.Portals = {} :: { [BasePart]: World.PortalDef }
-- Cubierta del barco del tutorial (atributo "Zone" = Tutorial.Zone).
ArenaService.ShipSpawn = (nil :: any) :: SpawnLocation
-- Cofres escondidos por Id (World.Chests): la tapa, donde va el prompt.
ArenaService.Chests = {} :: { [string]: BasePart }
-- Puerta de cada mazmorra (Data/Dungeons), por Id: DungeonService le pone el prompt.
ArenaService.DungeonDoors = {} :: { [string]: BasePart }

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

-- Arena del jefe en `center`: disco y anillo de muros con la entrada mirando
-- hacia `entry` (por donde llega el camino).
local function buildBossArena(center: Vector3, entry: Vector3)
	local floor = block(
		"BossFloor",
		Vector3.new(0.2, BOSS_RADIUS * 2, BOSS_RADIUS * 2),
		CFrame.new(center + Vector3.new(0, FLOOR_TOP + 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		ARENA,
		Enum.PartType.Cylinder
	)
	floor.CanCollide = false

	local toEntry = entry - center
	local entryAngle = math.atan2(toEntry.X, toEntry.Z)
	local segments = 28
	local wallRadius = BOSS_RADIUS + 1
	local segmentLength = 2 * math.pi * wallRadius / segments + 0.3
	for i = 0, segments - 1 do
		local angle = (i + 0.5) / segments * 2 * math.pi
		-- Ángulo 0 = +Z: se dejan 3 segmentos libres para la entrada.
		local fromFront = math.abs(math.atan2(math.sin(angle - entryAngle), math.cos(angle - entryAngle)))
		if fromFront > math.rad(20) then
			local position = center + Vector3.new(math.sin(angle) * wallRadius, 0, math.cos(angle) * wallRadius)
			local cframe = CFrame.lookAt(position, center) * CFrame.new(0, FLOOR_TOP + 4, 0)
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
	-- Fuente de Meshy (ZoneProps); sin ella, la de bloques.
	if not ZoneProps.Place("Fountain", CFrame.new(center.X, FLOOR_TOP, center.Z), folder) then
		local basin = disc("Fountain", center, 7, CITY_TRIM, 2)
		basin.CanCollide = true
		disc("FountainWater", center + Vector3.new(0, 2, 0), 6.2, CITY_WATER, 0.2).Material = Enum.Material.Glass
		onFloor("FountainColumn", Vector3.new(2, 7, 2), center.X, center.Z, CITY_STONE)
	end
	local spawn = spawnPoint("CitySpawn", city.Spawn, CITY_TRIM, World.City)
	ArenaService.CitySpawn = spawn
	ArenaService.Campfires[World.City] = spawn
	campfireLogs(city.Spawn + Vector3.new(6, 0, 0))
	-- Faroles en anillo (menos frente a la escalinata, al sur), bancos junto a la
	-- fuente y el poste de indicaciones junto a la fogata.
	for step = 0, 7 do
		local angle = step * math.pi / 4
		local offset = Vector3.new(math.sin(angle), 0, math.cos(angle))
		if step ~= 0 then
			ZoneProps.Place("LampPost", CFrame.lookAt(center + offset * 23, center), folder)
		end
		if step % 2 == 1 then
			ZoneProps.Place("Bench", CFrame.lookAt(center + offset * 13.5, center), folder)
		end
	end
	ZoneProps.Place(
		"Signpost",
		CFrame.new(city.Spawn + Vector3.new(-6, 0, 4)) * CFrame.Angles(0, math.rad(20), 0),
		folder
	)
	-- Edificios en un anillo cerca de la baranda, de cara a la plaza: casas, la
	-- taberna y las torres de vigía. Los ángulos (0 = sur) dejan libres la
	-- escalinata, la plaza de portales, los puestos y la zona de práctica.
	local ringCenter = city.Center * Vector3.new(1, 0, 1)
	for _, side in { -1, 1 } do
		local layout = if side == 1
			then { { 30, "House" }, { 58, "Tavern" }, { 88, "WatchTower" }, { 118, "House" } }
			else { { 30, "Tavern" }, { 58, "House" }, { 88, "WatchTower" }, { 118, "Tavern" } }
		for _, entry in layout do
			local angle = math.rad(entry[1] :: number) * side
			local at = ringCenter + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 110
			ZoneProps.Place(entry[2] :: string, CFrame.lookAt(at, ringCenter) * CFrame.new(0, FLOOR_TOP, 0), folder)
		end
	end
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
		for _, side in { -1, 1 } do
			ZoneProps.Place("Banner", base * CFrame.new(side * 11, FLOOR_TOP, 0.5), folder)
		end
		-- Arco de Meshy (ZoneProps) con el vano vacío; sin él, el de bloques.
		local arch = ZoneProps.Place("PortalArch", base * CFrame.new(0, FLOOR_TOP, 0), folder)
		local gate: Part
		if arch then
			gate = at(Vector3.new(8, 11, 0.6), Vector3.new(0, FLOOR_TOP + 6.2, 0), "Portal", PORTAL_OFF)
		else
			at(Vector3.new(14, 1, 5), Vector3.new(0, FLOOR_TOP + 0.5, 0), "PortalStep", CITY_TRIM)
			at(Vector3.new(1.5, 13, 1.5), Vector3.new(-5.5, FLOOR_TOP + 7.5, 0), "PortalPost", CITY_STONE)
			at(Vector3.new(1.5, 13, 1.5), Vector3.new(5.5, FLOOR_TOP + 7.5, 0), "PortalPost", CITY_STONE)
			at(Vector3.new(12.5, 1.5, 1.5), Vector3.new(0, FLOOR_TOP + 14.75, 0), "PortalTop", CITY_GOLD).CanCollide =
				false
			gate = at(Vector3.new(9.5, 12, 1), Vector3.new(0, FLOOR_TOP + 7, 0), "Portal", PORTAL_OFF)
		end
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
			-- Puesto de Meshy; sin él, el de bloques.
			if not ZoneProps.Place("MarketStall", facing * CFrame.new(0, FLOOR_TOP, 0), folder) then
				block("Booth", Vector3.new(12, 7, 5), facing * CFrame.new(0, FLOOR_TOP + 3.5, 0), CITY_STONE)
				local roof =
					block("BoothRoof", Vector3.new(13, 1, 6), facing * CFrame.new(0, FLOOR_TOP + 7.5, 0), CITY_ROOF)
				roof.CanCollide = false
			end
			if placeDef.Id == "Blacksmith" then
				local center = city.Center * Vector3.new(1, 0, 1)
				local anvil = position - away.Unit * 6
				ZoneProps.Place(
					"Forge",
					CFrame.lookAt(anvil, center + Vector3.new(0, anvil.Y, 0)) * CFrame.new(0, FLOOR_TOP, 0),
					folder
				)
			end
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

-- Barco de la Capitana Mara (Data/Tutorial): casco con la cubierta a la altura
-- del suelo, proa en punta hacia el muelle, bordas, mástil con vela y unas
-- cajas. Queda mar adentro, al sur del muelle.
local function buildShip()
	local ship = Tutorial.Ship
	local center = ship.Center
	local hull = Color3.fromRGB(95, 65, 40)
	local deck = Color3.fromRGB(150, 110, 70)
	local rail = Color3.fromRGB(120, 85, 55)
	local depth = 10
	local function deckBlock(name: string, size: Vector3, cframe: CFrame)
		local part = block(name, size, cframe, deck)
		part.Material = Enum.Material.WoodPlanks
		return part
	end
	deckBlock(
		"ShipHull",
		Vector3.new(ship.Width, depth, ship.Length),
		CFrame.new(center.X, FLOOR_TOP - depth / 2, center.Z)
	)
	-- Proa: un rombo girado 45°, la mitad saliendo del casco.
	local front = center.Z - ship.Length / 2
	local side = ship.Width / math.sqrt(2)
	deckBlock(
		"ShipBow",
		Vector3.new(side, depth, side),
		CFrame.new(center.X, FLOOR_TOP - depth / 2, front) * CFrame.Angles(0, math.rad(45), 0)
	)
	-- Franja oscura del casco, para que se lea como barco desde el muelle.
	block(
		"ShipHullBand",
		Vector3.new(ship.Width + 0.4, 3, ship.Length - 0.4),
		CFrame.new(center.X, FLOOR_TOP - 7, center.Z),
		hull
	)
	local railHeight = 3.5
	local railY = FLOOR_TOP + railHeight / 2
	for _, sign in { -1, 1 } do
		block(
			"ShipRail",
			Vector3.new(1, railHeight, ship.Length),
			CFrame.new(center.X + sign * (ship.Width / 2 - 0.5), railY, center.Z),
			rail
		)
		-- Bordas de la proa, de cada costado a la punta.
		local from = Vector3.new(center.X + sign * ship.Width / 2, railY, front)
		local tip = Vector3.new(center.X, railY, front - ship.Width / 2)
		local middle = (from + tip) / 2
		block("ShipRail", Vector3.new(1, railHeight, (tip - from).Magnitude), CFrame.lookAt(middle, tip), rail)
	end
	block(
		"ShipRail",
		Vector3.new(ship.Width, railHeight, 1),
		CFrame.new(center.X, railY, center.Z + ship.Length / 2 - 0.5),
		rail
	)
	local mast = center + Vector3.new(0, 0, -4)
	block("ShipMast", Vector3.new(1.5, 32, 1.5), CFrame.new(mast.X, FLOOR_TOP + 16, mast.Z), hull)
	local sail = block(
		"ShipSail",
		Vector3.new(18, 14, 0.4),
		CFrame.new(mast.X, FLOOR_TOP + 19, mast.Z + 1),
		Color3.fromRGB(235, 228, 210)
	)
	sail.Material = Enum.Material.Fabric
	sail.CanCollide = false
	block("ShipFlag", Vector3.new(4, 2.5, 0.2), CFrame.new(mast.X + 2, FLOOR_TOP + 31, mast.Z), CITY_ROOF).CanCollide =
		false
	onFloor("ShipCrate", Vector3.new(3, 3, 3), center.X - 9, center.Z + 8, rail)
	onFloor("ShipCrate", Vector3.new(2.5, 2.5, 2.5), center.X - 9, center.Z + 4.5, rail, 20)
	onFloor("ShipBarrel", Vector3.new(2.5, 3, 2.5), center.X + 9, center.Z - 6, hull)
	ArenaService.ShipSpawn = spawnPoint("ShipSpawn", ship.Spawn, deck, Tutorial.Zone)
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

-- Modelo de ServerStorage.ClaroProps apoyado en el suelo en (x, z), o nil si
-- el place no lo tiene (entonces va la versión en bloques).
local function prop(name: string, x: number, z: number, yaw: number?, base: number?): Model?
	local props = ServerStorage:FindFirstChild("ClaroProps")
	local template = props and props:FindFirstChild(name)
	if not template or not template:IsA("Model") then
		return nil
	end
	local model = template:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	local box, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	model:PivotTo(CFrame.new(x, (base or FLOOR_TOP) + lift, z) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	model.Parent = folder
	return model
end

-- Árbol: el pino o el árbol redondo de los props, o tronco y copa en bloques.
local function tree(x: number, z: number, kind: string?)
	local name = kind or (if math.floor(x + z) % 3 == 0 then "TreeRound" else "Pine")
	if prop(name, x, z, (x * 37 + z * 11) % 360) then
		return
	end
	onFloor("Trunk", Vector3.new(2.5, 16, 2.5), x, z, TRUNK)
	local crown = block("Canopy", Vector3.new(10, 10, 10), CFrame.new(x, FLOOR_TOP + 18, z), CANOPY, Enum.PartType.Ball)
	crown.CanCollide = false
end

local function boulder(x: number, z: number, yaw: number?)
	if not prop("Boulder", x, z, yaw) then
		onFloor("Boulder", Vector3.new(6, 4, 5), x, z, DARK, yaw)
	end
end

-- Cofre escondido (World.Chests): caja con tapa; el prompt, el estado y el
-- botín son de ZoneService.
local function buildChest(chestDef: World.ChestDef)
	local position = chestDef.Position
	local base = position.Y + FLOOR_TOP
	local look = CFrame.new(position.X, base, position.Z) * CFrame.Angles(0, math.rad((position.X * 13) % 360), 0)
	block("ChestBox", Vector3.new(3, 1.6, 2), look * CFrame.new(0, 0.8, 0), Color3.fromRGB(120, 80, 45))
	local lid = block("ChestLid", Vector3.new(3.1, 0.6, 2.1), look * CFrame.new(0, 1.9, 0), CITY_GOLD)
	lid:SetAttribute("Chest", chestDef.Id)
	CollectionService:AddTag(lid, "HiddenChest")
	ArenaService.Chests[chestDef.Id] = lid
end

-- Molino del Claro (molino de los props o una torre con aspas): lo que
-- atacan los goblins del evento de zona (la vida la lleva ZoneService).
local function buildMill()
	local mill = SW.Mill
	if not prop("Windmill", mill.X, mill.Z, 90) then
		onFloor("MillTower", Vector3.new(10, 16, 10), mill.X, mill.Z, Color3.fromRGB(200, 190, 170))
		block(
			"MillRoof",
			Vector3.new(11, 3, 11),
			CFrame.new(mill.X, FLOOR_TOP + 17.5, mill.Z),
			Color3.fromRGB(150, 70, 50)
		)
		for i = 0, 3 do
			block(
				"MillBlade",
				Vector3.new(1.2, 14, 0.4),
				CFrame.new(mill.X - 5.4, FLOOR_TOP + 14, mill.Z) * CFrame.Angles(math.rad(i * 90 + 20), 0, 0),
				Color3.fromRGB(230, 225, 210)
			).CanCollide =
				false
		end
	end
end

-- Bosque Sombrío ------------------------------------------------------------
-- Mapa abierto (World.Shadowwood, plano en la ficha de la zona): el suelo de
-- cada subárea con su color, los bordes naturales, los caminos, el río y lo
-- de cada subárea. Los puntos van en coordenadas del plano (u al este, v al
-- sur, desde el centro de la zona; SW.At los pasa al mundo).

local sw = SW.At
local GROUND_CELL = 20
local GROUND_COLORS = { MillClearing = FIELD, DeepForest = FOREST_FLOOR, TempleRuins = RUINS_FLOOR }

-- Caminos de tierra (se pueden dejar: todo se camina campo a través). El
-- principal une el pueblo, las fogatas y la puerta de la mazmorra.
local SW_PATHS = {
	-- Pueblo → claro de las luciérnagas → cueva → árbol gigante → guarida
	{ { 0, 50 }, { -60, 38 }, { -150, 20 }, { -165, -50 }, { -158, -98 } },
	{ { -175, -140 }, { -205, -180 }, { -248, -238 } },
	-- Pueblo → puente → fogata de las Ruinas → escalinata, y por el este a la puerta
	{ { 0, 50 }, { 40, 5 }, { 100, -36 }, { 120, -44 } },
	{ { 120, -76 }, { 120, -100 }, { 180, -150 }, { 180, -186 } },
	{ { 180, -150 }, { 262, -195 }, { 262, -275 }, { 180, -284 } },
	-- Pueblo → claro del Ogro
	{ { 0, 50 }, { -80, 140 }, { -178, 205 } },
	-- Pueblo → campos → campamento goblin
	{ { 0, 50 }, { 90, 115 }, { 172, 186 } },
}

-- Pedazo de suelo plano y fino (camino, agua, campo) de `a` a `b` en el plano.
local function strip(name: string, a: Vector2, b: Vector2, width: number, color: Color3, lift: number): Part
	local from, to = sw(a.X, a.Y), sw(b.X, b.Y)
	local length = (to - from).Magnitude
	local mid = (from + to) / 2
	local part = block(
		name,
		Vector3.new(width, 0.2, length + width),
		CFrame.lookAt(mid, to) + Vector3.new(0, FLOOR_TOP + lift, 0),
		color
	)
	part.CanCollide = false
	part.CanQuery = false
	return part
end

-- Grosor del suelo: tapa los costados del cauce del río y del lago.
local GROUND_DEPTH = 6

-- Suelo: filas de GROUND_CELL studs que juntan las celdas seguidas de la misma
-- subárea, así el color muestra la forma de cada una. Fuera de las subáreas
-- (los bordes) va roca. Las celdas del río y del lago quedan hundidas hasta
-- SW.WaterBed y se llenan con agua de Terrain, donde se nada.
local function buildSwGround()
	local half = SW.Half
	local bed = SW.WaterBed
	local terrain = workspace.Terrain
	for v = -half, half - GROUND_CELL, GROUND_CELL do
		local runStart, runColor = -half, nil :: Color3?
		local function flush(uEnd: number)
			if not runColor then
				return
			end
			local center = sw((runStart + uEnd) / 2, v + GROUND_CELL / 2)
			local width = uEnd - runStart
			if runColor == WATER then
				local floor = block(
					"WaterBed",
					Vector3.new(width, 2, GROUND_CELL),
					CFrame.new(center.X, bed - 1, center.Z),
					ROCK_DARK
				)
				floor.Material = Enum.Material.Mud
				terrain:FillBlock(
					CFrame.new(center.X, (bed + FLOOR_TOP - 0.6) / 2, center.Z),
					Vector3.new(width, FLOOR_TOP - 0.6 - bed, GROUND_CELL),
					Enum.Material.Water
				)
			else
				local ground = block(
					"Ground",
					Vector3.new(width, GROUND_DEPTH, GROUND_CELL),
					CFrame.new(center.X, FLOOR_TOP - GROUND_DEPTH / 2, center.Z),
					runColor
				)
				ground.Material = if runColor == ROCK then Enum.Material.Slate else Enum.Material.Grass
			end
		end
		for u = -half, half - GROUND_CELL, GROUND_CELL do
			local cell = sw(u + GROUND_CELL / 2, v + GROUND_CELL / 2)
			local subarea = World.SubareaAt(cell)
			local color = if SW.InWater(cell) then WATER elseif subarea then GROUND_COLORS[subarea.Id] else ROCK
			if color ~= runColor then
				flush(u)
				runStart, runColor = u, color
			end
		end
		flush(half)
	end
end

-- Bordes: un anillo continuo de montañas altas (70 a 110 studs, encimadas
-- para que no queden huecos ni se puedan trepar) que cierra la zona por los 4
-- lados, con la grieta de la puerta de la mazmorra al norte. Detrás, una pared
-- invisible por si alguien encuentra cómo subir: jugando normal no se toca.
-- Solo se sale por el portal o volviendo a la ciudad.
local function buildSwBorders()
	local rng = Random.new(7)
	local half = SW.Half
	local function mountain(u: number, v: number)
		local height = rng:NextNumber(70, 110)
		local at = sw(u, v)
		local peak = block(
			"Mountain",
			Vector3.new(rng:NextNumber(38, 46), height, rng:NextNumber(38, 46)),
			CFrame.new(at.X, FLOOR_TOP + height / 2 - 2, at.Z) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0),
			if rng:NextNumber() < 0.5 then ROCK else ROCK_DARK
		)
		peak.Material = Enum.Material.Slate
	end
	local door = SW.DungeonDoor - SW.Origin
	local inset = half - 20
	for i = -half, half, 24 do
		-- Norte, salvo la grieta de la puerta.
		if math.abs(i - door.X) > 24 then
			mountain(i, -inset)
		end
		mountain(i, inset)
		mountain(-inset, i)
		mountain(inset, i)
	end
	-- Grieta de la puerta: paredes a los lados y roca detrás, tan altas como las montañas.
	for _, side in { -1, 1 } do
		local at = sw(door.X + side * 17, door.Z - 16)
		block("CrackWall", Vector3.new(10, 90, 32), CFrame.new(at.X, FLOOR_TOP + 43, at.Z), ROCK_DARK).Material =
			Enum.Material.Slate
	end
	local back = sw(door.X, -half + 15)
	block("CrackBack", Vector3.new(64, 100, 30), CFrame.new(back.X, FLOOR_TOP + 48, back.Z), ROCK).Material =
		Enum.Material.Slate
	-- Pared invisible de seguridad, por fuera de las montañas.
	local height = 400
	for _, side in { -1, 1 } do
		for _, alongU in { true, false } do
			local at = if alongU then sw(0, side * (half + 1)) else sw(side * (half + 1), 0)
			local limit = block(
				"ZoneLimit",
				if alongU then Vector3.new(half * 2 + 4, height, 2) else Vector3.new(2, height, half * 2 + 4),
				CFrame.new(at.X, height / 2 - 10, at.Z),
				ROCK
			)
			limit.Transparency = 1
			limit.CanQuery = false
			limit.CastShadow = false
		end
	end
end

local function buildSwPaths()
	for _, path in SW_PATHS do
		for i = 2, #path do
			local a, b = path[i - 1], path[i]
			strip("Path", Vector2.new(a[1], a[2]), Vector2.new(b[1], b[2]), 9, PATH, 0.02)
		end
	end
end

-- Lo que no puede tapar un árbol: sitios de mobs, cofres, puntos de encargos,
-- fogatas, caminos y los lugares de cada subárea (círculos en el plano).
local function swKeepOut(): (Vector2) -> boolean
	local circles: { { number } } = {}
	local function keep(point: Vector3, radius: number)
		local local3 = point - SW.Origin
		table.insert(circles, { local3.X, local3.Z, radius })
	end
	for _, subarea in World.Zones.Shadowwood.Subareas do
		keep(subarea.Campfire, 28)
		for _, spawnDef in subarea.Spawns do
			keep(spawnDef.Position, 12)
		end
		for _, chestDef in subarea.Chests do
			keep(chestDef.Position, 9)
		end
	end
	for _, def in Quests.List do
		if World.Subareas[def.Subarea].Zone == "Shadowwood" then
			for _, objective in def.Objectives do
				for _, point in objective.Points or {} do
					keep(point, 9)
				end
				for _, point in objective.Route or {} do
					keep(point, 12)
				end
			end
		end
	end
	for _, place in
		{
			{ SW.Mill, 60 },
			{ SW.OgreClearing, 40 },
			{ SW.Webs, 30 },
			{ SW.SpiderCave, 30 },
			{ SW.Lake, SW.LakeRadius + 8 },
			{ SW.GiantTree, 26 },
			{ SW.Den, 30 },
			{ SW.Lookout, 24 },
			{ SW.DungeonDoor, 30 },
			{ SW.RootChamber, 18 },
			{ SW.GoblinCamp, 30 },
			{ SW.GoblinPost, 22 },
			{ SW.Bridge, 22 },
			{ SW.Temple, 85 },
			-- Campos de trigo, huerto y casas del pueblo.
			{ sw(140, 30), 42 },
			{ sw(166, 124), 38 },
			{ sw(22, 145), 32 },
			{ sw(20, 104), 22 },
			{ sw(-10, 100), 14 },
			{ sw(-30, 62), 14 },
		}
	do
		keep(place[1], place[2])
	end
	for _, camp in SW.RuinCamps do
		keep(camp, 26)
	end
	return function(point: Vector2): boolean
		for _, circle in circles do
			if (point - Vector2.new(circle[1], circle[2])).Magnitude < circle[3] then
				return false
			end
		end
		for _, path in SW_PATHS do
			for i = 2, #path do
				local a = Vector2.new(path[i - 1][1], path[i - 1][2])
				local b = Vector2.new(path[i][1], path[i][2])
				local along = b - a
				local t = math.clamp((point - a):Dot(along) / along:Dot(along), 0, 1)
				if (point - (a + along * t)).Magnitude < 10 then
					return false
				end
			end
		end
		-- El río y el lago (las celdas hundidas llegan hasta media celda más allá).
		return not SW.InWater(sw(point.X, point.Y), GROUND_CELL / 2 + 4)
	end
end

-- Árboles sueltos en una subárea, separados al menos `spacing` studs, sin
-- tapar nada de `clear`. Siempre los mismos (semilla fija).
local function scatterTrees(
	subareaId: string,
	count: number,
	spacing: number,
	kinds: { string },
	seed: number,
	clear: (Vector2) -> boolean
)
	local rng = Random.new(seed)
	local placed: { Vector2 } = {}
	local edge = SW.Walkable - 8
	for _ = 1, count * 12 do
		if #placed >= count then
			break
		end
		local point = Vector2.new(rng:NextNumber(-edge, edge), rng:NextNumber(-edge, edge))
		local world = sw(point.X, point.Y)
		local subarea = World.SubareaAt(world)
		if subarea and subarea.Id == subareaId and clear(point) then
			local free = true
			for _, other in placed do
				if (other - point).Magnitude < spacing then
					free = false
					break
				end
			end
			if free then
				table.insert(placed, point)
				tree(world.X, world.Z, kinds[rng:NextInteger(1, #kinds)])
			end
		end
	end
end

-- Objeto de ZoneProps en un punto del plano.
local function swProp(name: string, u: number, v: number, yaw: number?, scale: number?): Model?
	local at = sw(u, v)
	return ZoneProps.Place(
		name,
		CFrame.new(at.X, FLOOR_TOP, at.Z) * CFrame.Angles(0, math.rad(yaw or (u * 7 + v * 3) % 360), 0),
		folder,
		scale
	)
end

-- Campamento goblin: carpa, cajas, barril, tótem y una empalizada a medias.
local function goblinCamp(center: Vector3, facing: number)
	local x, z = center.X, center.Z
	if not prop("Tent", x - 10, z - 8, facing) then
		onFloor("Tent", Vector3.new(6, 5, 6), x - 10, z - 8, CANVAS)
	end
	if not prop("Crate", x + 9, z + 4) then
		onFloor("Crate", Vector3.new(3, 3, 3), x + 9, z + 4, LIGHT)
	end
	if not prop("Barrel", x + 6, z - 9) then
		onFloor("Barrel", Vector3.new(3, 3.6, 3), x + 6, z - 9, TRUNK)
	end
	campfireLogs(center + Vector3.new(0, -1, 0))
	ZoneProps.Place(
		"GoblinTotem",
		CFrame.new(x + 12, FLOOR_TOP, z - 12) * CFrame.Angles(0, math.rad(facing), 0),
		folder
	)
	for i = 0, 2 do
		local angle = math.rad(facing + 140 + i * 40)
		ZoneProps.Place(
			"Palisade",
			CFrame.new(x + math.sin(angle) * 17, FLOOR_TOP, z + math.cos(angle) * 17) * CFrame.Angles(0, angle, 0),
			folder
		)
	end
end

-- Campo de trigo: espigas que se atraviesan, con los mobs entre ellas.
local function wheatField(u: number, v: number, width: number, depth: number)
	local at = sw(u, v)
	local field = onFloor("Wheat", Vector3.new(width, 1.6, depth), at.X, at.Z, WHEAT)
	field.Material = Enum.Material.Grass
	field.CanCollide = false
	field.CanQuery = false
	for i = 0, 1 do
		local stack = sw(u + width / 2 + 4, v - depth / 4 + i * depth / 2)
		block(
			"HayBale",
			Vector3.new(3, 4, 4),
			CFrame.new(stack.X, FLOOR_TOP + 2, stack.Z) * CFrame.Angles(0, 0, math.rad(90)),
			WHEAT,
			Enum.PartType.Cylinder
		)
	end
end

-- Claro del Molino: el pueblo con el molino, casas y huerto; campos de trigo,
-- el mirador, el campamento y el puesto goblin y el claro del Ogro.
local function buildSwClearing(clear: (Vector2) -> boolean)
	buildMill()
	swProp("House", -10, 100, 160)
	swProp("House", -30, 62, 120)
	swProp("Signpost", 12, 36, 20)
	for i = 0, 8 do
		local at = sw(8 + (i % 3) * 12, 92 + math.floor(i / 3) * 12)
		tree(at.X, at.Z, "TreeRound")
	end
	wheatField(140, 30, 64, 46)
	wheatField(166, 124, 56, 44)
	wheatField(22, 145, 46, 38)
	-- Mirador: un peñón con rampas para subir y ver toda la zona.
	local look = SW.Lookout
	onFloor("LookoutRock", Vector3.new(28, 8, 24), look.X, look.Z, ROCK).Material = Enum.Material.Slate
	onFloor("LookoutTop", Vector3.new(16, 16, 14), look.X + 4, look.Z - 2, ROCK_DARK).Material = Enum.Material.Slate
	for _, ramp in
		{
			{ Vector3.new(8, 8, 14), CFrame.new(look.X - 6, FLOOR_TOP + 4, look.Z + 19) },
			-- La segunda sube hacia +X, a lo alto del peñón.
			{
				Vector3.new(6, 8, 10),
				CFrame.new(look.X - 9, FLOOR_TOP + 12, look.Z - 2) * CFrame.Angles(0, math.rad(-90), 0),
			},
		}
	do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "LookoutRamp"
		wedge.Size = ramp[1]
		wedge.CFrame = ramp[2]
		wedge.Color = ROCK
		wedge.Material = Enum.Material.Slate
		wedge.Anchored = true
		wedge.Parent = folder
	end
	block("LookoutFlag", Vector3.new(0.4, 8, 0.4), CFrame.new(look.X + 8, FLOOR_TOP + 20, look.Z - 6), TRUNK)
	block("LookoutBanner", Vector3.new(0.2, 2.5, 4), CFrame.new(look.X + 8, FLOOR_TOP + 22.5, look.Z - 4), CITY_GOLD).CanCollide =
		false
	goblinCamp(SW.GoblinCamp, 220)
	local post = SW.GoblinPost
	ZoneProps.Place("Banner", CFrame.new(post.X + 10, FLOOR_TOP, post.Z) * CFrame.Angles(0, math.rad(-90), 0), folder)
	for i = 0, 2 do
		ZoneProps.Place(
			"Palisade",
			CFrame.new(post.X - 12, FLOOR_TOP, post.Z - 10 + i * 10) * CFrame.Angles(0, math.rad(90), 0),
			folder
		)
	end
	if not prop("Crate", post.X + 4, post.Z + 12) then
		onFloor("Crate", Vector3.new(3, 3, 3), post.X + 4, post.Z + 12, LIGHT)
	end
	-- Arboleda del sureste, donde acampan los goblins, y árboles sueltos.
	for _, at in { { 225, 235 }, { 245, 215 }, { 160, 240 }, { 230, 175 }, { 255, 255 }, { 200, 262 } } do
		local point = sw(at[1], at[2])
		tree(point.X, point.Z, "Pine")
	end
	buildBossArena(SW.OgreClearing, sw(-120, 170))
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		local point = SW.OgreClearing + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 44
		if math.abs(math.atan2(math.sin(angle - 2.2), math.cos(angle - 2.2))) > 0.5 then
			tree(point.X, point.Z, "Pine")
		end
	end
	scatterTrees("MillClearing", 45, 30, { "TreeRound", "Pine" }, 21, clear)
	for _, at in { { 70, -10 }, { -20, 200 }, { 230, -30 }, { 110, 230 }, { -150, 180 } } do
		local point = sw(at[1], at[2])
		boulder(point.X, point.Z, at[1])
	end
	for _, at in { { 95, 0 }, { -90, 230 }, { 270, 150 } } do
		swProp("MossyLog", at[1], at[2])
	end
end

-- Río: el cauce y el agua los arma el suelo (buildSwGround). Aquí, las rocas
-- donde nace y las de las orillas, y el puente de piedra de orilla a orilla:
-- un tablero apenas sobre el suelo con barandas y dos pilares en el agua (el
-- cofre queda en el fondo, debajo del tablero).
local function buildSwRiver()
	local bridge = SW.Bridge
	local span = SW.RiverHalf * 2 + 14
	block("BridgeDeck", Vector3.new(12, 1, span), CFrame.new(bridge.X, FLOOR_TOP + 0.5, bridge.Z), TEMPLE).Material =
		Enum.Material.Cobblestone
	for _, side in { -1, 1 } do
		block(
			"BridgeRail",
			Vector3.new(1, 2.5, span),
			CFrame.new(bridge.X + side * 5.5, FLOOR_TOP + 2.25, bridge.Z),
			TEMPLE
		).Material =
			Enum.Material.Cobblestone
		for _, along in { -1, 1 } do
			onFloor("BridgePost", Vector3.new(1.6, 4, 1.6), bridge.X + side * 5.5, bridge.Z + along * span / 2, TEMPLE)
		end
		local pier = block(
			"BridgePier",
			Vector3.new(12, -SW.WaterBed, 2.5),
			CFrame.new(bridge.X, SW.WaterBed / 2, bridge.Z + side * 5),
			TEMPLE
		)
		pier.Material = Enum.Material.Cobblestone
	end
	-- Rocas donde nace el río y en las orillas.
	for _, at in { { -40, -60 }, { -38, -47 }, { -38, -73 }, { 60, -80 }, { 200, -80 }, { 260, -38 }, { 10, -40 } } do
		local point = sw(at[1], at[2])
		boulder(point.X, point.Z, at[1])
	end
end

-- Bosque Profundo: telarañas (cubren de los escupitajos), la cueva de las
-- arañas, el lago neblinoso, el árbol gigante, el claro de las luciérnagas con
-- la fogata, la guarida de Colmillo Gris, un tronco caído y un arroyo escondido.
local function buildSwForest(clear: (Vector2) -> boolean)
	-- Árbol gigante: el hito del bosque, se ve desde el pueblo.
	local giant = SW.GiantTree
	block(
		"GiantTrunk",
		Vector3.new(80, 14, 14),
		CFrame.new(giant.X, FLOOR_TOP + 40, giant.Z) * CFrame.Angles(0, 0, math.rad(90)),
		TRUNK,
		Enum.PartType.Cylinder
	)
	for i, crown in { Vector3.new(0, 82, 0), Vector3.new(-16, 72, 10), Vector3.new(14, 70, -12) } do
		local ball =
			block("GiantCanopy", Vector3.one * (54 - i * 8), CFrame.new(giant + crown), CANOPY, Enum.PartType.Ball)
		ball.CanCollide = false
		ball.Material = Enum.Material.Grass
	end
	for i = 0, 4 do
		local angle = i * 2 * math.pi / 5
		local root = block(
			"GiantRoot",
			Vector3.new(4, 4, 18),
			CFrame.new(giant + Vector3.new(math.sin(angle) * 10, FLOOR_TOP + 1.5, math.cos(angle) * 10))
				* CFrame.Angles(0, angle, 0)
				* CFrame.Angles(math.rad(-12), 0, 0),
			TRUNK
		)
		root.CanCollide = false
	end

	-- Telarañas entre los troncos: paredes finas que cortan la línea del escupitajo.
	for _, web in { { -200, 80, 30 }, { -238, 86, -20 }, { -222, 112, 70 }, { -204, 102, 15 }, { -232, 70, 60 } } do
		local at = sw(web[1], web[2])
		local part = onFloor("Web", Vector3.new(9, 8, 0.3), at.X, at.Z, WEB, web[3])
		part.Transparency = 0.45
		part.Material = Enum.Material.Fabric
		if
			ZoneProps.Place(
				"Cobweb",
				CFrame.new(at.X, FLOOR_TOP, at.Z) * CFrame.Angles(0, math.rad(web[3]), 0),
				folder,
				0.6
			)
		then
			part.Transparency = 1
		end
	end
	-- Cortina de telarañas con el cofre detrás.
	local curtainAt = sw(-252, 114)
	local curtain = onFloor("WebCurtain", Vector3.new(0.3, 9, 16), curtainAt.X, curtainAt.Z, WEB)
	curtain.Transparency = 0.35
	curtain.CanCollide = false
	if
		ZoneProps.Place(
			"Cobweb",
			CFrame.new(curtainAt.X, FLOOR_TOP, curtainAt.Z) * CFrame.Angles(0, math.rad(90), 0),
			folder,
			1
		)
	then
		curtain.Transparency = 1
	end

	-- Cueva de las arañas: herradura de rocas abierta al sur, con techo atrás.
	local cave = SW.SpiderCave
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		if math.abs(math.atan2(math.sin(angle), math.cos(angle))) > math.rad(40) then
			local at = cave + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 22
			onFloor("CaveRock", Vector3.new(12, 12, 9), at.X, at.Z, ROCK_DARK, math.deg(angle)).Material =
				Enum.Material.Slate
		end
	end
	block("CaveRoof", Vector3.new(40, 3, 24), CFrame.new(cave.X, FLOOR_TOP + 13.5, cave.Z - 10), ROCK_DARK).Material =
		Enum.Material.Slate
	for _, at in { { -176, -130 }, { -146, -136 }, { -290, -140 }, { -268, -118 } } do
		swProp("EggSacs", at[1], at[2])
	end

	-- Lago neblinoso (hundido con su agua en buildSwGround), rocas en la
	-- orilla y su niebla.
	local lake = SW.Lake
	for i = 0, 6 do
		local angle = i / 7 * 2 * math.pi + 0.4
		local shore = lake + Vector3.new(math.sin(angle), 0, math.cos(angle)) * (SW.LakeRadius + 12)
		boulder(shore.X, shore.Z, i * 50)
	end
	for i = 0, 4 do
		local angle = i * 1.3
		local mist = block(
			"Mist",
			Vector3.new(26, 6, 26),
			CFrame.new(lake + Vector3.new(math.sin(angle) * 14, 3, math.cos(angle) * 14)),
			Color3.fromRGB(225, 230, 235),
			Enum.PartType.Ball
		)
		mist.Transparency = 0.85
		mist.CanCollide = false
		mist.CanQuery = false
		mist.CastShadow = false
	end
	-- Arroyo escondido que baja de las montañas al lago (cofre en la orilla).
	-- Agua baja de Terrain sobre el suelo: se vadea.
	local from, to = sw(-305, -100), sw(-262, -50)
	workspace.Terrain:FillBlock(
		CFrame.lookAt((from + to) / 2, to) + Vector3.new(0, FLOOR_TOP + 0.4, 0),
		Vector3.new(6, 1.4, (to - from).Magnitude),
		Enum.Material.Water
	)

	-- Luciérnagas sobre el claro de la fogata.
	local fire = World.Subareas.DeepForest.Campfire
	for i = 1, 12 do
		local angle = i * 2.4
		local bug = block(
			"Firefly",
			Vector3.new(0.4, 0.4, 0.4),
			CFrame.new(fire + Vector3.new(math.sin(angle) * (6 + i), 4 + (i % 4), math.cos(angle) * (6 + i))),
			FIREFLY,
			Enum.PartType.Ball
		)
		bug.Material = Enum.Material.Neon
		bug.CanCollide = false
	end

	-- Guarida de Colmillo Gris: anillo de rocas con la entrada hacia el bosque,
	-- huesos y raíces negras.
	local den = SW.Den
	for i = 0, 9 do
		local angle = i / 10 * 2 * math.pi
		if math.abs(math.atan2(math.sin(angle - math.rad(60)), math.cos(angle - math.rad(60)))) > math.rad(30) then
			boulder(den.X + math.sin(angle) * 19, den.Z + math.cos(angle) * 19, i * 40)
		end
	end
	for i = 1, 6 do
		onFloor("Bone", Vector3.new(0.5, 0.5, 2.2), den.X + (i * 7 % 13) - 6, den.Z + (i * 5 % 11) - 5, BONE, i * 50)
	end
	for _, at in { { -8, 4 }, { 6, -7 }, { 2, 10 } } do
		local root = onFloor("DenRoot", Vector3.new(1, 1, 9), den.X + at[1], den.Z + at[2], ROOT_DARK, at[1] * 20)
		root.CanCollide = false
	end

	-- Tronco caído con rampa (cofre arriba).
	local trunk = World.Chests.FallenTrunk.Position
	block(
		"FallenTrunk",
		Vector3.new(26, 4, 4),
		CFrame.new(trunk.X, FLOOR_TOP + 2, trunk.Z)
			* CFrame.Angles(0, math.rad(90), 0)
			* CFrame.Angles(math.rad(90), 0, 0),
		TRUNK,
		Enum.PartType.Cylinder
	)
	local ramp = Instance.new("WedgePart")
	ramp.Name = "TrunkRamp"
	ramp.Size = Vector3.new(4, 4, 8)
	ramp.CFrame = CFrame.new(trunk.X, FLOOR_TOP + 2, trunk.Z + 17)
	ramp.Color = TRUNK
	ramp.Anchored = true
	ramp.Parent = folder

	for _, at in { { -60, -120 }, { -250, 30 }, { -130, -210 }, { -280, -200 }, { -60, -280 } } do
		swProp("DeadTree", at[1], at[2])
	end
	for _, at in { { -120, -20 }, { -190, -60 }, { -230, 160 }, { -40, -200 } } do
		swProp("MossyLog", at[1], at[2])
	end
	for _, at in { { -140, 0 }, { -175, 45 }, { -215, -150 }, { -100, -130 }, { -270, 60 }, { -150, -240 } } do
		swProp("GlowMushrooms", at[1], at[2])
	end
	for _, at in { { -110, -200 }, { -245, -270 }, { -200, -130 } } do
		swProp("RootKnot", at[1], at[2])
	end
	scatterTrees("DeepForest", 170, 15, { "Pine", "Pine", "TreeRound" }, 11, clear)
end

-- Ruinas del Templo Verde: la colina del templo con la escalinata, las
-- columnas y el cristal morado, 3 campamentos goblin (el C es un aserradero),
-- la sala de raíces y la puerta de la Guarida de Raíz Negra (DungeonService).
local function buildSwRuins(clear: (Vector2) -> boolean)
	local temple = SW.Temple
	local size = SW.TempleSize
	local top = SW.TempleTop
	block(
		"TemplePlatform",
		Vector3.new(size.X, top, size.Y),
		CFrame.new(temple.X, FLOOR_TOP + top / 2, temple.Z),
		TEMPLE
	).Material =
		Enum.Material.Cobblestone
	local front = temple.Z + size.Y / 2
	local stairs = Instance.new("WedgePart")
	stairs.Name = "TempleStairs"
	stairs.Size = Vector3.new(24, top, 10)
	stairs.CFrame = CFrame.new(temple.X, FLOOR_TOP + top / 2, front + 5)
	stairs.Color = TEMPLE
	stairs.Material = Enum.Material.Cobblestone
	stairs.Anchored = true
	stairs.Parent = folder
	-- Columnas al borde de la colina (algunas caídas).
	for i = 0, 9 do
		local along = (i % 5) / 4
		local x = temple.X - size.X / 2 + 4 + along * (size.X - 8)
		local z = if i < 5 then front - 4 else temple.Z - size.Y / 2 + 4
		if i ~= 2 and i ~= 7 then
			block("TempleColumn", Vector3.new(3, 12, 3), CFrame.new(x, FLOOR_TOP + top + 6, z), TEMPLE)
		end
	end
	-- Cristal morado sobre la colina: el hito de las Ruinas.
	local crystalAt = temple + Vector3.new(0, 0, -size.Y / 2 + 12)
	block("CrystalBase", Vector3.new(10, 6, 10), CFrame.new(crystalAt.X, FLOOR_TOP + top + 3, crystalAt.Z), TEMPLE)
	local glow = Instance.new("PointLight")
	glow.Color = ROOT
	glow.Range = 40
	glow.Brightness = 2
	for i, shard in { { 0, 34, 0 }, { -4, 20, 18 }, { 4, 16, -20 } } do
		local crystal = block(
			"Crystal",
			Vector3.new(5 - i, shard[2], 5 - i),
			CFrame.new(crystalAt + Vector3.new(shard[1], FLOOR_TOP + top + 6 + shard[2] / 2, 0))
				* CFrame.Angles(0, math.rad(45), math.rad(shard[3])),
			ROOT
		)
		crystal.Material = Enum.Material.Neon
		crystal.CanCollide = false
		if i == 1 then
			glow.Parent = crystal
		end
	end

	-- Escalinata rota junto a la fogata, después del puente, y el arco.
	local fire = World.Subareas.TempleRuins.Campfire
	for i = 0, 2 do
		onFloor("BrokenStep", Vector3.new(10 - i * 2, 1 + i, 3), fire.X - 16, fire.Z - 6 - i * 3, TEMPLE)
	end
	swProp("RuinArch", 120, -88, 0)
	for _, at in
		{
			{ 60, -195 },
			{ 95, -130 },
			{ 230, -150 },
			{ 300, -160 },
			{ 40, -270 },
			{ 140, -300 },
			{ 285, -290 },
			{ 200, -100 },
		}
	do
		local point = sw(at[1], at[2])
		if
			not ZoneProps.Place(
				"MossColumn",
				CFrame.new(point.X, FLOOR_TOP, point.Z) * CFrame.Angles(0, math.rad((at[1] * 13) % 360), 0),
				folder
			)
		then
			onFloor("Column", Vector3.new(3, 14, 3), point.X, point.Z, TEMPLE)
		end
	end
	for _, at in { { 80, -100 }, { 160, -140 }, { 240, -240 }, { 30, -180 } } do
		swProp("RuneStone", at[1], at[2])
	end
	for _, at in { { 150, -296 }, { 214, -298 }, { 90, -240 }, { 300, -100 } } do
		swProp("RootKnot", at[1], at[2])
	end
	-- Columna caída sobre el cofre.
	local fallen = World.Chests.FallenColumn.Position
	block(
		"FallenColumn",
		Vector3.new(16, 3, 3),
		CFrame.new(fallen.X + 6, FLOOR_TOP + 4.6, fallen.Z) * CFrame.Angles(0, math.rad(15), math.rad(-14)),
		TEMPLE,
		Enum.PartType.Cylinder
	)

	-- Campamentos goblin en las laderas; el C es el aserradero.
	goblinCamp(SW.RuinCamps[1], 60)
	goblinCamp(SW.RuinCamps[2], -60)
	local mill = SW.RuinCamps[3]
	for i = 0, 2 do
		block(
			"SawLog",
			Vector3.new(18, 3, 3),
			CFrame.new(mill.X - 12, FLOOR_TOP + 1.5 + i * 2.6, mill.Z + 12 - i * 1.5)
				* CFrame.Angles(0, math.rad(90), 0),
			TRUNK,
			Enum.PartType.Cylinder
		)
	end
	onFloor("SawTable", Vector3.new(14, 3, 5), mill.X + 4, mill.Z + 14, WOOD_BROWN)
	local saw = block(
		"SawBlade",
		Vector3.new(0.4, 6, 6),
		CFrame.new(mill.X + 4, FLOOR_TOP + 4.5, mill.Z + 14),
		LIGHT,
		Enum.PartType.Cylinder
	)
	saw.CanCollide = false
	campfireLogs(mill + Vector3.new(0, -1, 0))
	for i = 0, 3 do
		local stump = sw(270 + (i % 2) * 18, -215 - math.floor(i / 2) * 60)
		onFloor("Stump", Vector3.new(4, 2, 4), stump.X, stump.Z, TRUNK)
	end

	-- Puerta de la Guarida de Raíz Negra, en la grieta al pie de las montañas.
	local doorAt = SW.DungeonDoor
	for _, dx in { -8, 8 } do
		block("DoorPost", Vector3.new(3, 16, 3), CFrame.new(doorAt.X + dx, FLOOR_TOP + 8, doorAt.Z), TEMPLE)
	end
	block("DoorLintel", Vector3.new(19, 3, 3), CFrame.new(doorAt.X, FLOOR_TOP + 17.5, doorAt.Z), TEMPLE)
	local door =
		block("DungeonDoor", Vector3.new(13, 15, 1), CFrame.new(doorAt.X, FLOOR_TOP + 7.5, doorAt.Z), ROOT_DARK)
	door:SetAttribute("Dungeon", "BlackrootDen")
	CollectionService:AddTag(door, "DungeonDoor")
	ArenaService.DungeonDoors.BlackrootDen = door
	for i = 0, 2 do
		local vein = block(
			"DoorRoot",
			Vector3.new(0.6, 13, 0.3),
			CFrame.new(doorAt.X - 4 + i * 4, FLOOR_TOP + 7.5, doorAt.Z + 0.7)
				* CFrame.Angles(0, 0, math.rad(-15 + i * 15)),
			ROOT
		)
		vein.Material = Enum.Material.Neon
		vein.CanCollide = false
	end
	swProp("RootPillar", 152, -282, 30, 0.6)
	-- Cartel de la puerta (CityController: el nombre).
	local marker =
		block("PlaceMarker", Vector3.new(1, 6, 1), CFrame.new(doorAt.X - 12, FLOOR_TOP + 3, doorAt.Z + 6), TEMPLE)
	marker:SetAttribute("Place", "BlackrootGate")
	marker:SetAttribute("Open", true)
	CollectionService:AddTag(marker, "CityPlace")

	-- Sala de raíces: tres muros y una cortina de raíces al sur que el cliente
	-- abre a quien ya purificó las raíces (etiqueta "RootCurtain", encargo PurifyRoots).
	local chamber = SW.RootChamber
	onFloor("ChamberWall", Vector3.new(2, WALL_HEIGHT, 20), chamber.X - 10, chamber.Z, DARK)
	onFloor("ChamberWall", Vector3.new(2, WALL_HEIGHT, 20), chamber.X + 10, chamber.Z, DARK)
	onFloor("ChamberWall", Vector3.new(22, WALL_HEIGHT, 2), chamber.X, chamber.Z - 10, DARK)
	local rootCurtain = onFloor("RootCurtain", Vector3.new(19, WALL_HEIGHT, 1.5), chamber.X, chamber.Z + 10, ROOT_DARK)
	rootCurtain:SetAttribute("Quest", "PurifyRoots")
	CollectionService:AddTag(rootCurtain, "RootCurtain")

	scatterTrees("TempleRuins", 40, 24, { "TreePurple", "TreePurple", "Pine" }, 31, clear)
end

local function buildShadowwood()
	buildSwGround()
	buildSwBorders()
	buildSwPaths()
	buildSwRiver()
	local clear = swKeepOut()
	buildSwClearing(clear)
	buildSwForest(clear)
	buildSwRuins(clear)
end

-- Arenas Rojas -------------------------------------------------------------

-- Muros bajos de dunas a los lados de una subárea de z = `front` a `back`, con
-- un paso de 20 studs al medio del fondo (sin paso si `gate` es false).
local function desertBounds(prefix: string, front: number, back: number, floor: Color3, gate: boolean)
	local half = RS.HalfWidth
	local length = front - back
	local center = (front + back) / 2
	block(`{prefix}Floor`, Vector3.new(half * 2 - 2, 1, length), CFrame.new(RS.X, FLOOR_TOP - 0.5, center), floor)
	onFloor(`{prefix}WallWest`, Vector3.new(2, WALL_HEIGHT, length), RS.X - half, center, SANDSTONE_DARK)
	onFloor(`{prefix}WallEast`, Vector3.new(2, WALL_HEIGHT, length), RS.X + half, center, SANDSTONE_DARK)
	if gate then
		local gap = 10
		local side = half - gap
		onFloor(
			`{prefix}WallBackWest`,
			Vector3.new(side + 1, WALL_HEIGHT, 2),
			RS.X - gap - side / 2 - 0.5,
			back,
			SANDSTONE_DARK
		)
		onFloor(
			`{prefix}WallBackEast`,
			Vector3.new(side + 1, WALL_HEIGHT, 2),
			RS.X + gap + side / 2 + 0.5,
			back,
			SANDSTONE_DARK
		)
		onFloor(`{prefix}GatePostWest`, Vector3.new(3, WALL_HEIGHT + 4, 3), RS.X - gap - 1, back, SANDSTONE)
		onFloor(`{prefix}GatePostEast`, Vector3.new(3, WALL_HEIGHT + 4, 3), RS.X + gap + 1, back, SANDSTONE)
	else
		onFloor(`{prefix}WallBack`, Vector3.new(half * 2 + 2, WALL_HEIGHT, 2), RS.X, back, SANDSTONE_DARK)
	end
end

-- Duna: capas de 2 studs cada vez más chicas (se sube por escalones y cubre
-- de los virotes). `size` es el lado de la base.
local function dune(x: number, z: number, size: number, height: number)
	local layers = math.max(1, math.floor(height / 2))
	for i = 0, layers - 1 do
		local side = size * (1 - i / (layers + 0.5))
		onFloor("Dune", Vector3.new(side, 2, side * 0.8), x, z, SAND_LIGHT, 17 + i * 5).CFrame += Vector3.new(
			0,
			i * 2,
			0
		)
	end
end

local function palm(x: number, z: number, lean: number?)
	-- Palmera generada (ZoneProps); sin ella, la de bloques.
	if
		ZoneProps.Place(
			"OasisPalm",
			CFrame.new(x, FLOOR_TOP, z) * CFrame.Angles(0, math.rad((lean or 0) * 24), 0),
			folder
		)
	then
		return
	end
	onFloor("PalmTrunk", Vector3.new(1.6, 11, 1.6), x, z, TRUNK, lean)
	for i = 0, 3 do
		local leaf = block(
			"PalmLeaf",
			Vector3.new(0.5, 0.3, 7),
			CFrame.new(x, FLOOR_TOP + 11.5, z) * CFrame.Angles(0, math.rad(i * 90 + 30), 0) * CFrame.new(0, -0.8, -3.2),
			PALM
		)
		leaf.CanCollide = false
	end
end

local function tent(x: number, z: number, yaw: number)
	local look = CFrame.new(x, FLOOR_TOP, z) * CFrame.Angles(0, math.rad(yaw), 0)
	-- Carpa generada (ZoneProps); sin ella, la de bloques.
	if ZoneProps.Place("BanditTent", look, folder) then
		return
	end
	block("TentBase", Vector3.new(9, 0.4, 9), look * CFrame.new(0, 0.2, 0), SAND_CITY)
	for _, side in { -1, 1 } do
		local panel = block(
			"TentPanel",
			Vector3.new(0.4, 6.5, 9),
			look * CFrame.new(side * 2.2, 3.2, 0) * CFrame.Angles(0, 0, side * math.rad(-32)),
			CANVAS
		)
		panel.CanCollide = side == 1
	end
	block("TentBack", Vector3.new(7, 4.5, 0.3), look * CFrame.new(0, 2.5, 4.4), CANVAS).CanCollide = false
end

-- Carreta de la caravana (objetivo del evento): caja de madera con sacos.
local function wagon(position: Vector3, yaw: number)
	local look = CFrame.new(position.X, FLOOR_TOP, position.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	block("WagonBed", Vector3.new(5, 1.6, 8), look * CFrame.new(0, 2.2, 0), WOOD_BROWN)
	block("WagonSacks", Vector3.new(4.2, 1.8, 5.5), look * CFrame.new(0, 3.9, 0), CANVAS)
	for _, x in { -2.8, 2.8 } do
		for _, z in { -2.4, 2.4 } do
			local wheel = block(
				"WagonWheel",
				Vector3.new(0.6, 2.6, 2.6),
				look * CFrame.new(x, 1.3, z),
				TRUNK,
				Enum.PartType.Cylinder
			)
			wheel.CanCollide = false
		end
	end
	block("WagonTongue", Vector3.new(0.5, 0.5, 4), look * CFrame.new(0, 1.4, 6), TRUNK).CanCollide = false
end

local function column(x: number, z: number, height: number, fallen: boolean?)
	if fallen then
		block(
			"FallenColumn",
			Vector3.new(height, 3, 3),
			CFrame.new(x, FLOOR_TOP + 1.5, z) * CFrame.Angles(0, math.rad((x * 7 + z) % 180), 0),
			SANDSTONE
		)
	else
		onFloor("Column", Vector3.new(3, height, 3), x, z, SANDSTONE)
		onFloor("ColumnCap", Vector3.new(4, 1, 4), x, z, OLD_GOLD).CFrame += Vector3.new(0, height, 0)
	end
end

-- Obelisco de la avenida (el farol del encargo va junto a él).
local function obelisk(x: number, z: number)
	-- Obelisco generado (ZoneProps, a 1,6 veces su tamaño); sin él, el de bloques.
	if ZoneProps.Place("Obelisk", CFrame.new(x, FLOOR_TOP, z), folder, 1.6) then
		return
	end
	onFloor("ObeliskBase", Vector3.new(6, 2, 6), x, z, SANDSTONE_DARK)
	onFloor("Obelisk", Vector3.new(3.4, 20, 3.4), x, z, SANDSTONE).CFrame += Vector3.new(0, 2, 0)
	local tip = onFloor("ObeliskTip", Vector3.new(3.4, 2, 3.4), x, z, TURQUOISE)
	tip.CFrame += Vector3.new(0, 22, 0)
	tip.Material = Enum.Material.Neon
end

-- Cortina de arena que cubre un cofre hasta entregar un encargo (el cliente la
-- abre, ZoneController, con la etiqueta "RootCurtain").
local function sandCurtain(x: number, z: number, width: number, quest: string)
	local curtain = onFloor("SandCurtain", Vector3.new(width, WALL_HEIGHT, 1.5), x, z, SAND_LIGHT)
	curtain:SetAttribute("Quest", quest)
	CollectionService:AddTag(curtain, "RootCurtain")
end

local function buildOasis()
	desertBounds("Oasis", -49, RS.DunesStart, SAND_FLOOR, true)
	-- Frente: entrada de 16 studs al medio, igual que el Claro.
	onFloor(
		"OasisFrontWest",
		Vector3.new(RS.HalfWidth - 8, WALL_HEIGHT, 2),
		RS.X - (RS.HalfWidth + 8) / 2,
		-49,
		SANDSTONE_DARK
	)
	onFloor(
		"OasisFrontEast",
		Vector3.new(RS.HalfWidth - 8, WALL_HEIGHT, 2),
		RS.X + (RS.HalfWidth + 8) / 2,
		-49,
		SANDSTONE_DARK
	)
	-- Pozo turquesa con borde de piedra y palmeras.
	local pond = block(
		"Well",
		Vector3.new(0.3, 22, 22),
		CFrame.new(RS.Well.X, FLOOR_TOP + 0.2, RS.Well.Z) * CFrame.Angles(0, 0, math.rad(90)),
		TURQUOISE,
		Enum.PartType.Cylinder
	)
	pond.Material = Enum.Material.Glass
	pond.CanCollide = false
	for i = 0, 9 do
		local angle = i / 10 * 2 * math.pi
		onFloor(
			"WellStone",
			Vector3.new(3.4, 1.4, 3.4),
			RS.Well.X + math.sin(angle) * 11.5,
			RS.Well.Z + math.cos(angle) * 11.5,
			SANDSTONE
		)
	end
	for _, at in { { 400, -75 }, { 432, -80 }, { 396, -112 }, { 438, -108 }, { 405, -66 }, { 340, -60 }, { 462, -62 } } do
		palm(at[1], at[2], (at[1] * 3) % 20)
	end
	-- Carpas de la caravana junto al pozo y carretas (objetivo del evento).
	tent(372, -62, 20)
	tent(352, -84, 75)
	tent(448, -70, -30)
	for i, cart in RS.Carts do
		wagon(cart, 80 + i * 40)
	end
	-- Campos de sal: losas blancas bajas.
	for _, at in { { 360, -200 }, { 385, -240 }, { 340, -250 }, { 372, -280 } } do
		onFloor("SaltFlat", Vector3.new(20, 0.2, 14), at[1], at[2], SALT, at[1] % 40).CanCollide = false
	end
	-- Rocas donde anidan los escorpiones (cubren de las ballestas).
	for _, at in { { 335, -135 }, { 355, -165 }, { 330, -205 }, { 352, -228 } } do
		onFloor("Rock", Vector3.new(7, 5, 6), at[1], at[2], SANDSTONE_DARK, at[2] % 90)
	end
	-- Campamento bandido: carpas oscuras, cajas y una fogata.
	tent(470, -178, -20)
	tent(436, -202, 40)
	tent(470, -250, 10)
	onFloor("Crate", Vector3.new(3, 3, 3), 445, -185, WOOD_BROWN, 20)
	onFloor("Crate", Vector3.new(3, 3, 3), 448, -190, WOOD_BROWN, 55)
	onFloor("Crate", Vector3.new(3, 3, 3), 464, -228, WOOD_BROWN, 5)
	-- Escondite de Rashid: una carpa grande entre dos dunas.
	dune(RS.Hideout.X - 30, RS.Hideout.Z + 6, 26, 8)
	dune(RS.Hideout.X + 30, RS.Hideout.Z + 4, 26, 8)
	tent(RS.Hideout.X, RS.Hideout.Z - 12, 0)
end

local function buildDunes()
	desertBounds("Dunes", RS.DunesStart, RS.CityStart, SAND_FLOOR, true)
	-- Dunas altas (cobertura contra los ballesteros).
	for _, at in
		{
			{ 330, -385, 30, 8 },
			{ 470, -405, 28, 6 },
			{ 455, -470, 34, 8 },
			{ 330, -470, 26, 6 },
			{ 420, -505, 30, 8 },
			{ 340, -540, 28, 6 },
			{ 470, -540, 26, 6 },
			{ 335, -625, 30, 8 },
			{ 420, -585, 26, 6 },
			{ 470, -640, 30, 8 },
		}
	do
		dune(at[1], at[2], at[3], at[4])
	end
	-- Mojones de la ruta de caravanas.
	for _, at in { { 400, -325 }, { 360, -500 }, { 400, -690 } } do
		onFloor("Milestone", Vector3.new(2, 7, 2), at[1], at[2], SANDSTONE)
		onFloor("MilestoneCap", Vector3.new(2.6, 1, 2.6), at[1], at[2], TURQUOISE).CFrame += Vector3.new(0, 7, 0)
	end
	-- Oasis chico con la fogata.
	local pond = block(
		"SmallPond",
		Vector3.new(0.3, 14, 14),
		CFrame.new(RS.X + 22, FLOOR_TOP + 0.2, -382) * CFrame.Angles(0, 0, math.rad(90)),
		TURQUOISE,
		Enum.PartType.Cylinder
	)
	pond.Material = Enum.Material.Glass
	pond.CanCollide = false
	for _, at in { { 418, -372 }, { 426, -392 }, { 380, -360 } } do
		palm(at[1], at[2], at[1] % 15)
	end
	tent(375, -352, 10)
	-- Esqueleto de camello (huesos, sin calaveras) junto al cofre.
	for i = 0, 5 do
		block(
			"CamelBone",
			Vector3.new(0.5, 0.5, 5),
			CFrame.new(340 + i * 0.8, FLOOR_TOP + 0.5, -400 + i * 1.1) * CFrame.Angles(0.2, math.rad(i * 28), 0),
			BONE
		).CanCollide =
			false
	end
	-- Nido del Escorpión Rey: anillo de rocas, hondonada oscura y huesos.
	local nest = block(
		"NestHollow",
		Vector3.new(0.3, 50, 50),
		CFrame.new(RS.Nest.X, FLOOR_TOP + 0.15, RS.Nest.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 70, 55),
		Enum.PartType.Cylinder
	)
	nest.CanCollide = false
	for i = 0, 13 do
		local angle = i / 14 * 2 * math.pi
		onFloor(
			"NestRock",
			Vector3.new(6, 4 + i % 3, 5),
			RS.Nest.X + math.sin(angle) * 27,
			RS.Nest.Z + math.cos(angle) * 27,
			SANDSTONE_DARK,
			i * 25
		)
	end
	for i = 0, 7 do
		block(
			"NestBone",
			Vector3.new(0.6, 0.6, 6),
			CFrame.new(RS.Nest.X - 10 + i * 3, FLOOR_TOP + 0.5, RS.Nest.Z - 8 + (i % 3) * 6)
				* CFrame.Angles(0.25, math.rad(i * 41), 0),
			BONE
		).CanCollide =
			false
	end
	-- Cortina de arena sobre el cofre que se abre al encender las balizas.
	sandCurtain(456, -392, 22, "RouteBeacons")
	-- Cementerio al borde de la ciudad: lápidas de arenisca y sarcófagos abiertos.
	for _, at in { { 440, -670 }, { 455, -664 }, { 470, -676 }, { 448, -690 }, { 466, -692 } } do
		onFloor("Tomb", Vector3.new(3, 4, 1), at[1], at[2], SANDSTONE, at[1] % 30)
	end
	-- Escenario generado (ZoneProps): sarcófagos de pie en el cementerio, rocas
	-- rojas entre las dunas y arcos rotos en la ruta; sin los modelos no se
	-- agrega nada.
	ZoneProps.Place("Sarcophagus", CFrame.new(432, FLOOR_TOP, -682) * CFrame.Angles(0, math.rad(200), 0), folder)
	ZoneProps.Place("Sarcophagus", CFrame.new(478, FLOOR_TOP, -684) * CFrame.Angles(0, math.rad(160), 0), folder)
	for _, at in
		{
			{ 322, -440, 20, 1.4 },
			{ 478, -445, 100, 1.2 },
			{ 322, -575, 60, 1.5 },
			{ 478, -590, 150, 1.3 },
			{ 330, -660, 10, 1.2 },
		}
	do
		ZoneProps.Place(
			"RedSpire",
			CFrame.new(at[1], FLOOR_TOP, at[2]) * CFrame.Angles(0, math.rad(at[3]), 0),
			folder,
			at[4]
		)
	end
	ZoneProps.Place("SandArch", CFrame.new(RS.X + 6, FLOOR_TOP, -440) * CFrame.Angles(0, math.rad(8), 0), folder, 1.2)
	ZoneProps.Place("SandArch", CFrame.new(RS.X - 8, FLOOR_TOP, -620) * CFrame.Angles(0, math.rad(-6), 0), folder, 1.2)
end

local function buildBuriedCity()
	desertBounds("City", RS.CityStart, RS.CityEnd, SAND_CITY, false)
	-- Avenida de columnas: dos hileras, algunas caídas.
	for i = 0, 11 do
		local z = -760 - i * 24
		for _, side in { -1, 1 } do
			local x = RS.X + side * 24
			column(x, z, 14 - (i * side) % 4, (i + (side + 1) / 2) % 5 == 0)
		end
	end
	-- Casas hundidas: muros bajos de arenisca en los 4 barrios.
	for _, at in
		{
			{ 345, -790, 0 },
			{ 455, -810, 90 },
			{ 340, -880, 0 },
			{ 462, -925, 90 },
			{ 350, -985, 0 },
			{ 455, -1000, 90 },
		}
	do
		local x, z, yaw = at[1], at[2], at[3]
		local look = CFrame.new(x, FLOOR_TOP, z) * CFrame.Angles(0, math.rad(yaw), 0)
		block("HouseWallA", Vector3.new(26, 5, 1.5), look * CFrame.new(0, 2.5, -12), SANDSTONE_DARK)
		block("HouseWallB", Vector3.new(1.5, 5, 24), look * CFrame.new(-13, 2.5, 0), SANDSTONE_DARK)
		block("HouseWallC", Vector3.new(1.5, 3, 14), look * CFrame.new(13, 1.5, -5), SANDSTONE_DARK)
		block("HouseFloor", Vector3.new(24, 0.3, 22), look * CFrame.new(0, 0.15, 0), SANDSTONE).CanCollide = false
	end
	-- Arco roto a la entrada de la ciudad y chacales de piedra que flanquean la
	-- puerta de la Tumba (ZoneProps).
	ZoneProps.Place("SandArch", CFrame.new(RS.X, FLOOR_TOP, RS.CityStart - 14), folder, 1.5)
	for _, side in { -1, 1 } do
		ZoneProps.Place(
			"JackalStatue",
			CFrame.new(RS.X + side * 22, FLOOR_TOP + 4, RS.Gate.Z + 12) * CFrame.Angles(0, math.rad(180 - side * 25), 0),
			folder
		)
	end
	-- Los 4 obeliscos de la historia 3.
	for _, point in Quests.ById.CityUnderTheSand.Objectives[1].Points :: { Vector3 } do
		obelisk(point.X + (if point.X < RS.X then -4 else 4), point.Z)
	end
	-- Escalinata y puerta de la Tumba del Faraón Olvidado, al fondo.
	local doorZ = RS.Gate.Z
	block("TombPlatform", Vector3.new(60, 4, 24), CFrame.new(RS.X, FLOOR_TOP + 2, doorZ + 8), SANDSTONE)
	local stairs = Instance.new("WedgePart")
	stairs.Name = "TombStairs"
	stairs.Size = Vector3.new(22, 4, 10)
	stairs.CFrame = CFrame.new(RS.X, FLOOR_TOP + 2, doorZ + 25) * CFrame.Angles(0, math.rad(180), 0)
	stairs.Color = SANDSTONE
	stairs.Anchored = true
	stairs.Parent = folder
	for _, x in { -9, 9 } do
		block("DoorPost", Vector3.new(3.5, 18, 3.5), CFrame.new(RS.X + x, FLOOR_TOP + 13, doorZ), SANDSTONE)
	end
	block("DoorLintel", Vector3.new(22, 3.5, 3.5), CFrame.new(RS.X, FLOOR_TOP + 23, doorZ), OLD_GOLD)
	local door = block(
		"DungeonDoor",
		Vector3.new(14, 16, 1),
		CFrame.new(RS.X, FLOOR_TOP + 12, doorZ),
		Color3.fromRGB(70, 55, 45)
	)
	door:SetAttribute("Dungeon", "ForgottenTomb")
	CollectionService:AddTag(door, "DungeonDoor")
	ArenaService.DungeonDoors.ForgottenTomb = door
	for i = 0, 2 do
		local glyph = block(
			"DoorGlyph",
			Vector3.new(0.6, 12, 0.3),
			CFrame.new(RS.X - 4 + i * 4, FLOOR_TOP + 12, doorZ + 0.7),
			TURQUOISE
		)
		glyph.Material = Enum.Material.Neon
		glyph.CanCollide = false
	end
	local marker =
		block("PlaceMarker", Vector3.new(1, 6, 1), CFrame.new(RS.X - 14, FLOOR_TOP + 7, doorZ + 12), SANDSTONE)
	marker:SetAttribute("Place", "ForgottenTombGate")
	marker:SetAttribute("Open", true)
	CollectionService:AddTag(marker, "CityPlace")
	-- Sala sellada (cofre): tres muros y la cortina que se abre al romper los sellos.
	onFloor("HallWall", Vector3.new(2, WALL_HEIGHT, 22), 478, -1025, SANDSTONE_DARK)
	onFloor("HallWall", Vector3.new(22, WALL_HEIGHT, 2), 467, -1037, SANDSTONE_DARK)
	sandCurtain(467, -1013, 22, "BreakSeals")
end

-- Geometría de cada zona por Id (sin las fogatas, los tablones ni los cofres,
-- que salen de los datos de cada subárea).
local BUILDERS: { [string]: () -> () } = {
	Shadowwood = buildShadowwood,
	RedSands = function()
		buildOasis()
		buildDunes()
		buildBuriedCity()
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
	buildShip()
	for zoneId in World.Zones do
		local build = BUILDERS[zoneId]
		if build then
			build()
		end
	end
	for _, subarea in World.Subareas do
		buildCampfire(subarea)
		buildBoard(subarea)
		for _, chestDef in subarea.Chests do
			buildChest(chestDef)
		end
	end
	folder.Parent = workspace
	-- Armar un R15 espera a Roblox: van aparte para no frenar el arranque.
	for _, def in Npcs.List do
		task.spawn(buildNpc, def)
	end
end

return ArenaService
