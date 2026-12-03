--!strict
-- Mundo en caja gris armado en código (para que viva en Git) a partir de
-- Data/World: la geometría de cada subárea, su fogata (SpawnLocation, punto de
-- reaparición) y su tablón de encargos (etiqueta "QuestBoard"), la Ciudadela (terraza, plaza de portales, lugares, zona de
-- práctica y muelle) y los cuerpos de los NPCs (Data/Npcs).
-- Los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService; los mobs, MobService.
--
-- Bosque Sombrío y Arenas Rojas: mapas abiertos y cerrados lejos de la ciudad
-- (planos en World.Shadowwood y World.RedSands y en la ficha de cada zona),
-- con el suelo de cada subárea según su `Region`. Los árboles, rocas y el
-- molino usan los modelos de ServerStorage.ClaroProps si están en el place, y
-- el escenario del desierto los de ZoneProps (si no, bloques).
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
-- Mapa abierto de las Arenas: mesetas rojas de los bordes, caminos de arena
-- apisonada y la bandera roja de los bandidos.
local MESA = Color3.fromRGB(165, 78, 55)
local MESA_DARK = Color3.fromRGB(128, 60, 44)
local SAND_PATH = Color3.fromRGB(222, 186, 140)
local BANDIT_RED = Color3.fromRGB(170, 40, 35)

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

-- Altura de la cara de arriba del suelo en (x, z): FLOOR_TOP más la altura
-- del plano de la zona en ese lugar (World.GroundHeight; 0 en lo llano).
local function floorY(x: number, z: number): number
	return FLOOR_TOP + World.GroundHeight(Vector3.new(x, 0, z))
end

-- Bloque apoyado en el suelo, con su centro horizontal en (x, z).
local function onFloor(name: string, size: Vector3, x: number, z: number, color: Color3, yaw: number?): Part
	local cframe = CFrame.new(x, floorY(x, z) + size.Y / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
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

-- Fogatas de la subárea: la principal (con la clave de su Id) y las de más
-- (ExtraCampfires, con su número detrás: "DuneSea2").
local function buildCampfires(subarea: World.SubareaDef)
	local points = { subarea.Campfire }
	for _, point in subarea.ExtraCampfires or {} do
		table.insert(points, point)
	end
	for i, point in points do
		local spawn = spawnPoint("Campfire", point, Color3.fromRGB(90, 70, 55), subarea.Zone)
		spawn:SetAttribute("Subarea", subarea.Id)
		ArenaService.Campfires[if i == 1 then subarea.Id else `{subarea.Id}{i}`] = spawn
		campfireLogs(point + Vector3.new(3, 0, -3))
	end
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
	-- A 1,5 studs del suelo que pisa (las zonas tienen partes altas y hundidas).
	local origin = Vector3.new(from.X, ArenaService.GroundBelow(from) + 1.5, from.Z)
	local hit = workspace:Raycast(origin, flat.Unit * maxDistance, params)
	return if hit then math.max(0, hit.Distance - 1) else maxDistance
end

-- Altura del suelo que se pisa bajo `position` (lo primero sólido hacia abajo,
-- desde un poco más arriba, sin contar mobs ni personajes): sirve para las
-- partes altas y hundidas de las zonas y para las mazmorras. Sin suelo, el de
-- siempre (FLOOR_TOP).
function ArenaService.GroundBelow(position: Vector3): number
	local exclude: { Instance } = {}
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(exclude, enemies)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position.Y else FLOOR_TOP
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

-- Mapas abiertos ------------------------------------------------------------
-- Lo común a las zonas abiertas y cerradas (World.Shadowwood, World.RedSands;
-- reglas en PLAN.md, "Mapas abiertos"): el suelo de cada subárea con su color,
-- el agua hundida, el anillo de bordes altos, los caminos y lo que no puede
-- tapar el escenario suelto. Los puntos van en coordenadas del plano de la
-- zona (u al este, v al sur, desde su centro; `plan.At` los pasa al mundo).

type Plan = {
	Origin: Vector3,
	At: (u: number, v: number, y: number?) -> Vector3,
	Half: number, -- medio lado de la zona, con los bordes
	Walkable: number, -- medio lado de lo que se camina
	WaterBed: number,
	InWater: (position: Vector3, margin: number?) -> boolean,
	-- Altura del suelo en (u, v) del plano, si la zona tiene partes altas o hundidas.
	GroundAt: ((u: number, v: number) -> number)?,
}

-- Colores y materiales de una zona: el suelo de cada subárea y la roca de los bordes.
type Look = {
	Ground: { [string]: Color3 },
	GroundMaterial: Enum.Material,
	Rock: Color3,
	RockDark: Color3,
	RockMaterial: Enum.Material,
}

local GROUND_CELL = 20
-- Grosor del suelo bajo lo más hundido de la zona: tapa los costados de los
-- cauces, las piletas y las partes hundidas.
local GROUND_DEPTH = 6

-- Pedazo de suelo plano y fino (camino, agua, campo) de `a` a `b` en el plano.
local function strip(plan: Plan, name: string, a: Vector2, b: Vector2, width: number, color: Color3, lift: number): Part
	local from, to = plan.At(a.X, a.Y), plan.At(b.X, b.Y)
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

-- Suelo: filas de GROUND_CELL studs que juntan las celdas seguidas de la misma
-- subárea y la misma altura, así el color muestra la forma de cada una. Fuera
-- de las subáreas (los bordes) va roca. Las celdas con agua (plan.InWater)
-- quedan hundidas hasta plan.WaterBed y se llenan con agua de Terrain, donde se
-- nada. Las partes altas y hundidas (plan.GroundAt) suben o bajan su celda;
-- todas las celdas llegan hasta el mismo fondo, así sus costados tapan los
-- desniveles.
local function buildGround(plan: Plan, look: Look)
	local half = plan.Half
	local bed = plan.WaterBed
	local terrain = workspace.Terrain
	local water = Color3.new(0, 0, 1) -- marca de celda con agua (no se pinta)
	local lowest = bed
	for u = -half, half - GROUND_CELL, GROUND_CELL do
		for v = -half, half - GROUND_CELL, GROUND_CELL do
			if plan.GroundAt then
				lowest = math.min(lowest, plan.GroundAt(u + GROUND_CELL / 2, v + GROUND_CELL / 2))
			end
		end
	end
	local bottom = FLOOR_TOP + lowest - GROUND_DEPTH
	for v = -half, half - GROUND_CELL, GROUND_CELL do
		local runStart, runColor, runHeight = -half, nil :: Color3?, 0
		local function flush(uEnd: number)
			if not runColor then
				return
			end
			local center = plan.At((runStart + uEnd) / 2, v + GROUND_CELL / 2)
			local width = uEnd - runStart
			if runColor == water then
				local floor = block(
					"WaterBed",
					Vector3.new(width, bed - bottom, GROUND_CELL),
					CFrame.new(center.X, (bed + bottom) / 2, center.Z),
					look.RockDark
				)
				floor.Material = Enum.Material.Mud
				terrain:FillBlock(
					CFrame.new(center.X, (bed + FLOOR_TOP - 0.6) / 2, center.Z),
					Vector3.new(width, FLOOR_TOP - 0.6 - bed, GROUND_CELL),
					Enum.Material.Water
				)
			else
				local top = FLOOR_TOP + runHeight
				local ground = block(
					"Ground",
					Vector3.new(width, top - bottom, GROUND_CELL),
					CFrame.new(center.X, (top + bottom) / 2, center.Z),
					runColor
				)
				ground.Material = if runColor == look.Rock then look.RockMaterial else look.GroundMaterial
			end
		end
		for u = -half, half - GROUND_CELL, GROUND_CELL do
			local cu, cv = u + GROUND_CELL / 2, v + GROUND_CELL / 2
			local cell = plan.At(cu, cv)
			local subarea = World.SubareaAt(cell)
			local color = if plan.InWater(cell) then water elseif subarea then look.Ground[subarea.Id] else look.Rock
			local height = if plan.GroundAt then plan.GroundAt(cu, cv) else 0
			if color ~= runColor or height ~= runHeight then
				flush(u)
				runStart, runColor, runHeight = u, color, height
			end
		end
		flush(half)
	end
end

local buildSafetyWalls: (plan: Plan, color: Color3) -> ()

-- Bordes: un anillo continuo de paredes naturales altas (70 a 110 studs,
-- encimadas para que no queden huecos ni se puedan trepar) que cierra la zona
-- por los 4 lados, con la grieta de la puerta de la mazmorra (`door`, en el
-- borde norte). Detrás, una pared invisible por si alguien encuentra cómo
-- subir: jugando normal no se toca. Solo se sale por el portal o volviendo a
-- la ciudad.
local function buildBorders(plan: Plan, look: Look, seed: number, door: Vector3)
	local rng = Random.new(seed)
	local half = plan.Half
	local function wall(u: number, v: number)
		local height = rng:NextNumber(70, 110)
		local at = plan.At(u, v)
		local peak = block(
			"Mountain",
			Vector3.new(rng:NextNumber(38, 46), height, rng:NextNumber(38, 46)),
			CFrame.new(at.X, FLOOR_TOP + height / 2 - 2, at.Z) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0),
			if rng:NextNumber() < 0.5 then look.Rock else look.RockDark
		)
		peak.Material = look.RockMaterial
	end
	local doorAt = door - plan.Origin
	local inset = half - 20
	for i = -half, half, 24 do
		-- Norte, salvo la grieta de la puerta.
		if math.abs(i - doorAt.X) > 24 then
			wall(i, -inset)
		end
		wall(i, inset)
		wall(-inset, i)
		wall(inset, i)
	end
	-- Grieta de la puerta: paredes a los lados y roca detrás, tan altas como los bordes.
	for _, side in { -1, 1 } do
		local at = plan.At(doorAt.X + side * 17, doorAt.Z - 16)
		block("CrackWall", Vector3.new(10, 90, 32), CFrame.new(at.X, FLOOR_TOP + 43, at.Z), look.RockDark).Material =
			look.RockMaterial
	end
	local back = plan.At(doorAt.X, -half + 15)
	block("CrackBack", Vector3.new(64, 100, 30), CFrame.new(back.X, FLOOR_TOP + 48, back.Z), look.Rock).Material =
		look.RockMaterial
	buildSafetyWalls(plan, look.Rock)
end

-- Pared invisible de seguridad, por fuera de los bordes de una zona: jugando
-- normal no se toca.
function buildSafetyWalls(plan: Plan, color: Color3)
	local half = plan.Half
	local height = 400
	for _, side in { -1, 1 } do
		for _, alongU in { true, false } do
			local at = if alongU then plan.At(0, side * (half + 1)) else plan.At(side * (half + 1), 0)
			local limit = block(
				"ZoneLimit",
				if alongU then Vector3.new(half * 2 + 4, height, 2) else Vector3.new(2, height, half * 2 + 4),
				CFrame.new(at.X, height / 2 - 10, at.Z),
				color
			)
			limit.Transparency = 1
			limit.CanQuery = false
			limit.CastShadow = false
		end
	end
end

-- Caminos (se pueden dejar: todo se camina campo a través), cada uno una
-- lista de puntos del plano.
local function buildPaths(plan: Plan, paths: { { { number } } }, color: Color3)
	for _, path in paths do
		for i = 2, #path do
			local a, b = path[i - 1], path[i]
			strip(plan, "Path", Vector2.new(a[1], a[2]), Vector2.new(b[1], b[2]), 9, color, 0.02)
		end
	end
end

-- Lo que no puede tapar el escenario suelto de la zona `zoneId`: fogatas,
-- sitios de mobs, cofres, puntos de encargos, caminos, agua y los lugares de
-- `places` (punto y radio). Devuelve si un punto del plano está libre.
local function keepOut(plan: Plan, zoneId: string, places: { { any } }, paths: { { { number } } }): (Vector2) -> boolean
	local circles: { { number } } = {}
	local function keep(point: Vector3, radius: number)
		local local3 = point - plan.Origin
		table.insert(circles, { local3.X, local3.Z, radius })
	end
	for _, subarea in World.Zones[zoneId].Subareas do
		keep(subarea.Campfire, 28)
		for _, campfire in subarea.ExtraCampfires or {} do
			keep(campfire, 28)
		end
		for _, spawnDef in subarea.Spawns do
			keep(spawnDef.Position, 12)
		end
		for _, chestDef in subarea.Chests do
			keep(chestDef.Position, 9)
		end
	end
	for _, def in Quests.List do
		if World.Subareas[def.Subarea].Zone == zoneId then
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
	for _, place in places do
		keep(place[1], place[2])
	end
	return function(point: Vector2): boolean
		for _, circle in circles do
			if (point - Vector2.new(circle[1], circle[2])).Magnitude < circle[3] then
				return false
			end
		end
		for _, path in paths do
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
		-- Lo suelto va en lo llano, no en las laderas ni al borde de una pared.
		local groundAt = plan.GroundAt
		if groundAt then
			local here = groundAt(point.X, point.Y)
			for _, offset in { Vector2.new(10, 0), Vector2.new(-10, 0), Vector2.new(0, 10), Vector2.new(0, -10) } do
				if math.abs(groundAt(point.X + offset.X, point.Y + offset.Y) - here) > 2.5 then
					return false
				end
			end
		end
		-- El agua (las celdas hundidas llegan hasta media celda más allá).
		return not plan.InWater(plan.At(point.X, point.Y), GROUND_CELL / 2 + 4)
	end
end

-- `count` cosas sueltas (árboles, dunas, rocas) en una subárea, separadas al
-- menos `spacing` studs, sin tapar nada de `clear`. Siempre las mismas
-- (semilla fija); `put` arma cada una en un punto del mundo.
local function scatter(
	plan: Plan,
	subareaId: string,
	count: number,
	spacing: number,
	seed: number,
	clear: (Vector2) -> boolean,
	put: (Vector3, Random) -> ()
)
	local rng = Random.new(seed)
	local placed: { Vector2 } = {}
	local edge = plan.Walkable - 8
	for _ = 1, count * 12 do
		if #placed >= count then
			break
		end
		local point = Vector2.new(rng:NextNumber(-edge, edge), rng:NextNumber(-edge, edge))
		local world = plan.At(point.X, point.Y)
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
				put(world, rng)
			end
		end
	end
end

-- Bosque Sombrío ------------------------------------------------------------
-- Plano en World.Shadowwood y en la ficha de la zona.

local sw = SW.At
local SW_LOOK: Look = {
	Ground = { MillClearing = FIELD, DeepForest = FOREST_FLOOR, TempleRuins = RUINS_FLOOR },
	GroundMaterial = Enum.Material.Grass,
	Rock = ROCK,
	RockDark = ROCK_DARK,
	RockMaterial = Enum.Material.Slate,
}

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

-- Lugares del Bosque que no tapa un árbol (además de sitios, cofres y caminos).
local function swKeepOut(): (Vector2) -> boolean
	local places: { { any } } = {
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
	for _, camp in SW.RuinCamps do
		table.insert(places, { camp, 26 })
	end
	return keepOut(SW, "Shadowwood", places, SW_PATHS)
end

-- Árboles sueltos en una subárea del Bosque.
local function scatterTrees(
	subareaId: string,
	count: number,
	spacing: number,
	kinds: { string },
	seed: number,
	clear: (Vector2) -> boolean
)
	scatter(SW, subareaId, count, spacing, seed, clear, function(world: Vector3, rng: Random)
		tree(world.X, world.Z, kinds[rng:NextInteger(1, #kinds)])
	end)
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
			-- Las cuñas suben hacia su +Z: esta, girada, sube hacia el norte, al peñón.
			{
				Vector3.new(8, 8, 14),
				CFrame.new(look.X - 6, FLOOR_TOP + 4, look.Z + 19) * CFrame.Angles(0, math.rad(180), 0),
			},
			-- La segunda sube hacia +X, a lo alto del peñón.
			{
				Vector3.new(6, 8, 10),
				CFrame.new(look.X - 9, FLOOR_TOP + 12, look.Z - 2) * CFrame.Angles(0, math.rad(90), 0),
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

-- Río: el cauce y el agua los arma el suelo (buildGround). Aquí, las rocas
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

	-- Lago neblinoso (hundido con su agua en buildGround), rocas en la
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
	-- Las cuñas suben hacia su +Z: girada, sube hacia el norte, a la punta del tronco.
	ramp.CFrame = CFrame.new(trunk.X, FLOOR_TOP + 2, trunk.Z + 17) * CFrame.Angles(0, math.rad(180), 0)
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
	-- Girada para que suba hacia el norte, a la plataforma.
	stairs.CFrame = CFrame.new(temple.X, FLOOR_TOP + top / 2, front + 5) * CFrame.Angles(0, math.rad(180), 0)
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
	buildGround(SW, SW_LOOK)
	buildBorders(SW, SW_LOOK, 7, SW.DungeonDoor)
	buildPaths(SW, SW_PATHS, PATH)
	buildSwRiver()
	local clear = swKeepOut()
	buildSwClearing(clear)
	buildSwForest(clear)
	buildSwRuins(clear)
end

-- Arenas Rojas -------------------------------------------------------------
-- Plano en World.RedSands y en la ficha de la zona: el Oasis de Sal en el
-- medio, las Dunas al oeste y noroeste, la Ciudad Enterrada al noreste y un
-- anillo de mesetas rojas con el cañón de Rashid al sureste.

local rs = RS.At
-- Materiales del Terrain de las Arenas: el suelo de cada subárea, los
-- caminos, las paredes de roca y los campos de sal. Terrain tiene un solo color
-- por material para todo el place: las zonas siguientes usan otros materiales.
local RS_TERRAIN = {
	Ground = {
		SaltOasis = Enum.Material.Sand,
		DuneSea = Enum.Material.Limestone,
		BuriedCity = Enum.Material.Pavement,
	} :: { [string]: Enum.Material },
	Path = Enum.Material.Ground,
	Cliff = Enum.Material.Sandstone,
	Salt = Enum.Material.Salt,
}
local RS_COLORS = {
	{ Enum.Material.Sand, SAND_FLOOR },
	{ Enum.Material.Limestone, SAND_LIGHT },
	{ Enum.Material.Pavement, SAND_CITY },
	{ Enum.Material.Ground, SAND_PATH },
	{ Enum.Material.Sandstone, MESA },
	{ Enum.Material.Salt, SALT },
}

-- Caminos (pintados en el suelo). El principal une el pueblo, las 4 fogatas y
-- la puerta de la Tumba; los otros llevan a los campamentos, al cañón y a la
-- cima de la meseta (los tramos que suben o bajan son World.RedSands.Roads).
local RS_PATHS = {
	-- Pueblo → ruta de caravanas al oeste → oasis chico (fogata 2)
	{ { 0, 48 }, { -40, 52 }, { -115, 62 }, { -178, 42 }, { -205, -30 } },
	-- Oasis chico → pie de la meseta → rellano → cima
	{ { -205, -30 }, { -150, -110 }, { -95, -165 }, { -150, -245 }, { -160, -215 } },
	{ { -160, -215 }, { -205, -170 }, { -250, -190 }, { -258, -215 }, { -270, -250 } },
	-- Pie de la meseta → fogata 4 del cementerio → bajada al barrio oeste → plaza
	{ { -95, -165 }, { -60, -260 } },
	{ { -60, -260 }, { 40, -212 }, { 125, -245 }, { 200, -258 } },
	-- Pueblo → fogata 3 en el borde de la hondonada → avenida → puerta de la Tumba
	{ { 0, 48 }, { 32, 30 }, { 90, -40 }, { 210, -80 }, { 230, -105 }, { 230, -360 } },
	-- Pueblo → campamento bandido → torre de vigía
	{ { 0, 48 }, { 100, 46 }, { 150, 46 } },
	{ { 190, 40 }, { 245, 5 } },
	-- Pueblo → cañón de Rashid
	{ { 20, 60 }, { 150, 150 }, { 225, 225 }, { 290, 290 } },
}

-- Objeto de ZoneProps en un punto del plano de las Arenas.
local function rsProp(name: string, u: number, v: number, yaw: number?, scale: number?): Model?
	local at = rs(u, v)
	return ZoneProps.Place(
		name,
		CFrame.new(at.X, floorY(at.X, at.Z), at.Z) * CFrame.Angles(0, math.rad(yaw or (u * 7 + v * 3) % 360), 0),
		folder,
		scale
	)
end

local function palm(x: number, z: number, lean: number?)
	-- Palmera generada (ZoneProps); sin ella, la de bloques.
	if
		ZoneProps.Place(
			"OasisPalm",
			CFrame.new(x, floorY(x, z), z) * CFrame.Angles(0, math.rad((lean or 0) * 24), 0),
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
			CFrame.new(x, floorY(x, z) + 11.5, z)
				* CFrame.Angles(0, math.rad(i * 90 + 30), 0)
				* CFrame.new(0, -0.8, -3.2),
			PALM
		)
		leaf.CanCollide = false
	end
end

local function tent(x: number, z: number, yaw: number)
	local look = CFrame.new(x, floorY(x, z), z) * CFrame.Angles(0, math.rad(yaw), 0)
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
	local look = CFrame.new(position.X, floorY(position.X, position.Z), position.Z) * CFrame.Angles(0, math.rad(yaw), 0)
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
			CFrame.new(x, floorY(x, z) + 1.5, z) * CFrame.Angles(0, math.rad((x * 7 + z) % 180), 0),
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
	if ZoneProps.Place("Obelisk", CFrame.new(x, floorY(x, z), z), folder, 1.6) then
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
local function sandCurtain(x: number, z: number, width: number, quest: string, yaw: number?)
	local curtain = onFloor("SandCurtain", Vector3.new(width, WALL_HEIGHT, 1.5), x, z, SAND_LIGHT, yaw)
	curtain:SetAttribute("Quest", quest)
	CollectionService:AddTag(curtain, "RootCurtain")
end

-- Roca de arenisca roja suelta (las generadas de ZoneProps o un bloque).
local function redRock(at: Vector3, rng: Random)
	if rng:NextNumber() < 0.5 and ZoneProps.Has("RedSpire") then
		ZoneProps.Place(
			"RedSpire",
			CFrame.new(at.X, floorY(at.X, at.Z), at.Z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 360)), 0),
			folder,
			rng:NextNumber(1, 1.5)
		)
		return
	end
	local size = Vector3.new(rng:NextNumber(5, 10), rng:NextNumber(3, 7), rng:NextNumber(5, 9))
	onFloor("Rock", size, at.X, at.Z, if rng:NextNumber() < 0.5 then MESA else SANDSTONE_DARK, rng:NextNumber(0, 90)).Material =
		Enum.Material.Sandstone
end

-- Palmeras alrededor de una pileta (el agua y la orilla las arma el Terrain).
local function pool(center: Vector3, radius: number, palms: number)
	for i = 0, palms - 1 do
		local angle = (i + 0.3) / palms * 2 * math.pi
		local reach = radius + 9 + (i % 2) * 5
		palm(center.X + math.sin(angle) * reach, center.Z + math.cos(angle) * reach, i * 7)
	end
end

-- Campamento de bandidos: carpas alrededor de una fogata, cajas y empalizada.
local function banditCamp(center: Vector3, facing: number)
	campfireLogs(center + Vector3.new(0, -1, 0))
	for i = 0, 1 do
		local angle = math.rad(facing + 120 + i * 120)
		tent(center.X + math.sin(angle) * 14, center.Z + math.cos(angle) * 14, facing + i * 120)
	end
	onFloor("Crate", Vector3.new(3, 3, 3), center.X + 9, center.Z - 6, WOOD_BROWN, facing)
	onFloor("Crate", Vector3.new(3, 3, 3), center.X + 11, center.Z - 3, WOOD_BROWN, facing + 30)
	for i = 0, 2 do
		local angle = math.rad(facing + 150 + i * 30)
		ZoneProps.Place(
			"Palisade",
			CFrame.new(
				center.X + math.sin(angle) * 20,
				floorY(center.X + math.sin(angle) * 20, center.Z + math.cos(angle) * 20),
				center.Z + math.cos(angle) * 20
			) * CFrame.Angles(0, angle, 0),
			folder
		)
	end
end

-- Mojón de la ruta de caravanas.
local function milestone(u: number, v: number)
	local at = rs(u, v)
	onFloor("Milestone", Vector3.new(2, 7, 2), at.X, at.Z, SANDSTONE)
	onFloor("MilestoneCap", Vector3.new(2.6, 1, 2.6), at.X, at.Z, TURQUOISE).CFrame += Vector3.new(0, 7, 0)
end

local function wedge(name: string, size: Vector3, cframe: CFrame, color: Color3)
	local part = Instance.new("WedgePart")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Sandstone
	part.Anchored = true
	part.Parent = folder
end

-- Rampa de un nivel a otro: empieza abajo en (u, v) del plano, a `low` studs
-- de altura, y sube `rise` en `length` studs hacia `toward` (dirección en el
-- plano), con `width` de ancho.
local function ramp(u: number, v: number, toward: Vector2, width: number, length: number, low: number, rise: number)
	local direction = Vector3.new(toward.X, 0, toward.Y).Unit
	local foot = RS.Origin + Vector3.new(u, FLOOR_TOP + low + rise / 2, v)
	local center = foot + direction * length / 2
	-- Una cuña sube hacia su +Z: se la mira al revés de `toward`.
	wedge("Ramp", Vector3.new(width, rise, length), CFrame.lookAt(center, center - direction), SANDSTONE)
end

-- Los lugares de las Arenas que no tapa una duna, roca o columna suelta.
local function rsKeepOut(): (Vector2) -> boolean
	local places: { { any } } = {
		{ RS.Well, 60 },
		{ RS.SmallOasis, 40 },
		{ RS.SaltFlats, 45 },
		{ RS.BanditCamp, 30 },
		{ RS.WatchTower, 22 },
		{ RS.Nest, 36 },
		{ RS.Cemetery, 45 },
		{ RS.GiantObelisk, 40 },
		{ RS.Gate, 40 },
		{ RS.Hideout, 24 },
		{ rs(-362, -60), 24 }, -- recoveco de la cortina de arena
		{ rs(275, -348), 22 }, -- sala sellada
		{ rs(280, -270), 18 }, -- columna del cofre
		-- Casas del pueblo
		{ rs(-70, 95), 14 },
		{ rs(70, 95), 14 },
		{ rs(-20, 112), 14 },
	}
	for _, quarter in RS.Quarters do
		table.insert(places, { quarter, 34 })
	end
	-- La avenida, del borde a la puerta.
	for v = -110, -350, -30 do
		table.insert(places, { rs(RS.AvenueU, v), 32 })
	end
	local paths = table.clone(RS_PATHS)
	for _, road in RS.Roads do
		local path = {}
		for _, point in road do
			table.insert(path, { point[1], point[2] })
		end
		table.insert(paths, path)
	end
	return keepOut(RS, "RedSands", places, paths)
end

-- Suelo de las Arenas en Terrain (voxels de 4 studs) a partir de su relieve
-- (World.RedSands.GroundAt): el material de cada columna sale de su subárea,
-- de los caminos, de los campos de sal y de la pendiente (las paredes son roca);
-- las piletas se llenan de agua. Se escribe por partes de 120 studs.
local RS_VOXEL = 4
local function buildRsTerrain()
	local terrain = workspace.Terrain
	for _, entry in RS_COLORS do
		terrain:SetMaterialColor(entry[1], entry[2])
	end
	local half = RS.Half
	local bottom, top = -44, 128
	local layers = (top - bottom) / RS_VOXEL
	local chunk = 30 -- voxels por lado de cada parte
	local height = RS.GroundAt
	local function nearPath(u: number, v: number): boolean
		local point = Vector2.new(u, v)
		for _, path in RS_PATHS do
			for i = 2, #path do
				local a = Vector2.new(path[i - 1][1], path[i - 1][2])
				local b = Vector2.new(path[i][1], path[i][2])
				local along = b - a
				local t = math.clamp((point - a):Dot(along) / along:Dot(along), 0, 1)
				if (point - (a + along * t)).Magnitude < 4.5 then
					return true
				end
			end
		end
		return false
	end
	local salt = RS.SaltFlats - RS.Origin
	local parts = 2 * half / (chunk * RS_VOXEL)
	for cx = 0, parts - 1 do
		for cz = 0, parts - 1 do
			local minU, minV = -half + cx * chunk * RS_VOXEL, -half + cz * chunk * RS_VOXEL
			local materials, occupancy = {}, {}
			for i = 1, chunk do
				materials[i], occupancy[i] = {}, {}
				for j = 1, layers do
					materials[i][j], occupancy[i][j] = {}, {}
				end
				for k = 1, chunk do
					local u, v = minU + (i - 0.5) * RS_VOXEL, minV + (k - 0.5) * RS_VOXEL
					local h = height(u, v)
					local slope = math.max(
						math.abs(height(u + 2, v) - height(u - 2, v)),
						math.abs(height(u, v + 2) - height(u, v - 2))
					) / 4
					local world = RS.At(u, v)
					local subarea = World.SubareaAt(world)
					local saltEdge = 40 + 8 * math.noise(u / 9, v / 9, 0.4)
					local surface = if slope > 1
						then RS_TERRAIN.Cliff
						elseif nearPath(u, v) then RS_TERRAIN.Path
						elseif
							(Vector2.new(u, v) - Vector2.new(salt.X, salt.Z)).Magnitude < saltEdge
						then RS_TERRAIN.Salt
						elseif subarea then RS_TERRAIN.Ground[subarea.Id]
						else RS_TERRAIN.Cliff
					local water = h <= RS.WaterBed + 0.5 and RS.InWater(world)
					for j = 1, layers do
						local y0 = bottom + (j - 1) * RS_VOXEL
						local fill = math.clamp((h - y0) / RS_VOXEL, 0, 1)
						if fill > 0 then
							materials[i][j][k] = if h - y0 > 8 then RS_TERRAIN.Cliff else surface
							occupancy[i][j][k] = fill
						elseif water and y0 < FLOOR_TOP - 0.6 then
							materials[i][j][k] = Enum.Material.Water
							occupancy[i][j][k] = 1
						else
							materials[i][j][k] = Enum.Material.Air
							occupancy[i][j][k] = 0
						end
					end
				end
			end
			local corner = RS.Origin + Vector3.new(minU, bottom, minV)
			local region = Region3.new(corner, corner + Vector3.new(chunk, layers, chunk) * RS_VOXEL)
			terrain:WriteVoxels(region:ExpandToGrid(RS_VOXEL), RS_VOXEL, materials, occupancy)
			task.wait()
		end
	end
end

-- Pueblo del Oasis de Sal: el pozo turquesa, las carpas y carretas de la
-- caravana de Idris, puestos y casas de adobe.
local function buildRsTown()
	pool(RS.Well, 22, 9)
	tent(rs(-40, -30).X, rs(-40, -30).Z, 30)
	tent(rs(38, -34).X, rs(38, -34).Z, -30)
	tent(rs(-56, 28).X, rs(-56, 28).Z, 80)
	for i, cart in RS.Carts do
		wagon(cart, 80 + i * 40)
	end
	rsProp("MarketStall", 52, 62, 200)
	rsProp("MarketStall", -48, 72, 160)
	rsProp("Signpost", 16, 62, 20)
	for _, at in { { -70, 95, 10 }, { 70, 95, -10 }, { -20, 112, 0 } } do
		local center = rs(at[1], at[2])
		local look = CFrame.new(center.X, floorY(center.X, center.Z), center.Z) * CFrame.Angles(0, math.rad(at[3]), 0)
		block("AdobeHouse", Vector3.new(14, 8, 12), look * CFrame.new(0, 4, 0), SANDSTONE).Material =
			Enum.Material.Sandstone
		block("AdobeRoof", Vector3.new(15, 0.8, 13), look * CFrame.new(0, 8.4, 0), SANDSTONE_DARK)
		block("AdobeDoor", Vector3.new(3, 5, 0.3), look * CFrame.new(0, 2.5, -6.1), WOOD_BROWN).CanCollide = false
	end
end

-- Oasis de Sal (alrededor del pueblo): rocas con escorpiones, el campamento
-- bandido con su torre de vigía y el escondite del cañón (los campos de sal y
-- las crestas del cañón son del Terrain).
local function buildRsOasis(clear: (Vector2) -> boolean)
	-- Rocas donde anidan los escorpiones.
	for _, at in { { -110, 150 }, { -60, 250 }, { 60, 250 } } do
		for i = 0, 2 do
			local angle = i / 3 * 2 * math.pi + at[1]
			local point = rs(at[1] + math.sin(angle) * 16, at[2] + math.cos(angle) * 16)
			onFloor("ScorpionRock", Vector3.new(8, 5, 7), point.X, point.Z, SANDSTONE_DARK, i * 40).Material =
				Enum.Material.Sandstone
		end
	end
	banditCamp(RS.BanditCamp, 250)
	-- Torre de vigía bandida (un hito): 4 postes, plataforma, baranda y techo.
	local tower = RS.WatchTower
	for _, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		onFloor("TowerPost", Vector3.new(1.6, 32, 1.6), tower.X + corner[1] * 5, tower.Z + corner[2] * 5, TRUNK)
	end
	block("TowerDeck", Vector3.new(13, 1, 13), CFrame.new(tower.X, floorY(tower.X, tower.Z) + 28, tower.Z), WOOD_BROWN)
	block("TowerRoof", Vector3.new(15, 1, 15), CFrame.new(tower.X, floorY(tower.X, tower.Z) + 34, tower.Z), CANVAS)
	for _, side in { -1, 1 } do
		block(
			"TowerRail",
			Vector3.new(13, 2, 0.5),
			CFrame.new(tower.X, floorY(tower.X, tower.Z + side * 6.3) + 29.5, tower.Z + side * 6.3),
			WOOD_BROWN
		)
		block(
			"TowerRail",
			Vector3.new(0.5, 2, 13),
			CFrame.new(tower.X + side * 6.3, floorY(tower.X + side * 6.3, tower.Z) + 29.5, tower.Z),
			WOOD_BROWN
		)
	end
	local flag = block(
		"TowerFlag",
		Vector3.new(0.2, 3, 5),
		CFrame.new(tower.X, floorY(tower.X, tower.Z + 2.5) + 37.5, tower.Z + 2.5),
		BANDIT_RED
	)
	flag.CanCollide = false
	-- Escondite de Rashid al fondo del cañón (las crestas son del Terrain).
	local hideout = RS.Hideout
	tent(hideout.X + 12, hideout.Z + 12, 225)
	onFloor("Crate", Vector3.new(3, 3, 3), hideout.X - 8, hideout.Z + 10, WOOD_BROWN, 15)
	onFloor("Crate", Vector3.new(3, 3, 3), hideout.X + 10, hideout.Z - 8, WOOD_BROWN, 50)
	-- Mojón del fin de la ruta del camello (encargo de la caravana de sal).
	milestone(-186, 36)
	-- Una palmera caída junto al cofre, lejos del pozo.
	block(
		"FallenPalm",
		Vector3.new(1.6, 1.6, 12),
		CFrame.new(rs(60, -66).X, floorY(rs(60, -66).X, rs(60, -66).Z) + 0.8, rs(60, -66).Z)
			* CFrame.Angles(0, math.rad(60), 0),
		TRUNK
	)
	scatter(RS, "SaltOasis", 36, 34, 41, clear, redRock)
end

-- Mar de Dunas: el oasis chico, los campamentos (dos en el rellano de la
-- meseta), mojones, el esqueleto de camello, el nido del Escorpión Rey en la
-- cima, la cortina de arena y el cementerio del borde. Las dunas y la meseta
-- son del Terrain.
local function buildRsDunes(clear: (Vector2) -> boolean)
	pool(RS.SmallOasis, 17, 6)
	local small = World.Subareas.DuneSea.Campfire
	tent(small.X + 4, small.Z - 18, 190)
	for _, at in { { -350, -5 }, { -50, -195 }, { -320, -140 }, { -160, -330 } } do
		banditCamp(rs(at[1] + 10, at[2] - 6), at[1] % 360)
	end
	for _, at in { { -330, -88 }, { -88, -160 }, { -330, 15 } } do
		milestone(at[1], at[2])
	end
	-- Esqueleto de camello (huesos, sin calaveras) junto al cofre.
	local bones = rs(-336, 44)
	for i = 0, 5 do
		block(
			"CamelBone",
			Vector3.new(0.5, 0.5, 5),
			CFrame.new(bones.X + i * 0.8, floorY(bones.X + i * 0.8, bones.Z + i * 1.1) + 0.5, bones.Z + i * 1.1)
				* CFrame.Angles(0.2, math.rad(i * 28), 0),
			BONE
		).CanCollide =
			false
	end
	-- Nido del Escorpión Rey en la cima: hondonada oscura, anillo de rocas y huesos.
	local nest = RS.Nest
	local hollow = block(
		"NestHollow",
		Vector3.new(0.3, 50, 50),
		CFrame.new(nest.X, floorY(nest.X, nest.Z) + 0.15, nest.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 70, 55),
		Enum.PartType.Cylinder
	)
	hollow.CanCollide = false
	local rng = Random.new(17)
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		-- Hueco de entrada hacia el camino (noreste).
		if math.abs(math.atan2(math.sin(angle - 2.6), math.cos(angle - 2.6))) > 0.5 then
			redRock(nest + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 28, rng)
		end
	end
	for i = 0, 7 do
		block(
			"NestBone",
			Vector3.new(0.6, 0.6, 6),
			CFrame.new(
				nest.X - 10 + i * 3,
				floorY(nest.X - 10 + i * 3, nest.Z - 8 + (i % 3) * 6) + 0.5,
				nest.Z - 8 + (i % 3) * 6
			) * CFrame.Angles(0.25, math.rad(i * 41), 0),
			BONE
		).CanCollide =
			false
	end
	-- Recoveco contra las mesetas del oeste con el cofre tras la cortina de
	-- arena, que se abre al encender las balizas.
	for _, side in { -1, 1 } do
		local wall = rs(-362, -60 + side * 12)
		onFloor("AlcoveRock", Vector3.new(30, WALL_HEIGHT + 4, 3), wall.X, wall.Z, MESA_DARK).Material =
			Enum.Material.Sandstone
	end
	local curtain = rs(-348, -60)
	sandCurtain(curtain.X, curtain.Z, 22, "RouteBeacons", 90)
	-- Cementerio al borde de la ciudad: lápidas, sarcófagos de pie y un muro bajo.
	local yard = RS.Cemetery
	for i = 0, 7 do
		local at = yard + Vector3.new(-18 + (i % 4) * 12, 0, -8 + math.floor(i / 4) * 16)
		onFloor("Tomb", Vector3.new(3, 4, 1), at.X, at.Z, SANDSTONE, (i * 13) % 30)
	end
	ZoneProps.Place(
		"Sarcophagus",
		CFrame.new(yard.X - 26, floorY(yard.X - 26, yard.Z + 14), yard.Z + 14) * CFrame.Angles(0, math.rad(200), 0),
		folder
	)
	ZoneProps.Place(
		"Sarcophagus",
		CFrame.new(yard.X + 26, floorY(yard.X + 26, yard.Z + 16), yard.Z + 16) * CFrame.Angles(0, math.rad(160), 0),
		folder
	)
	for _, side in { -1, 1 } do
		onFloor("YardWall", Vector3.new(1.5, 3, 40), yard.X + side * 34, yard.Z - 6, SANDSTONE_DARK)
	end
	-- Arcos rotos sobre la ruta.
	rsProp("SandArch", -178, -70, 35, 1.2)
	rsProp("SandArch", -10, -238, 80, 1.2)
	scatter(RS, "DuneSea", 40, 30, 53, clear, redRock)
end

-- Ciudad Enterrada, en el fondo de su hondonada: la avenida de columnas, la
-- plaza del obelisco gigante, los 4 obeliscos de la historia, los barrios, la
-- columna del cofre, la sala sellada y la puerta de la Tumba contra el borde.
local function buildRsCity(clear: (Vector2) -> boolean)
	local u = RS.AvenueU
	local plaza = RS.GiantObelisk
	-- Avenida de columnas en el fondo: dos hileras, algunas caídas, con la plaza
	-- al medio; la bajada desde el borde es del Terrain.
	for i = 0, 6 do
		local v = -205 - i * 24
		if math.abs(v - (plaza.Z - RS.Origin.Z)) > 34 then
			for _, side in { -1, 1 } do
				local at = rs(u + side * 24, v)
				column(at.X, at.Z, 14 - (i * side) % 4, (i + (side + 1) / 2) % 5 == 0)
			end
		end
	end
	rsProp("SandArch", u, -112, 0, 1.5)
	-- Plaza con el obelisco gigante (el hito de la zona, se ve desde el pueblo).
	disc("Plaza", plaza, 30, SANDSTONE)
	onFloor("GiantObeliskBase", Vector3.new(14, 4, 14), plaza.X, plaza.Z, SANDSTONE_DARK)
	onFloor("GiantObelisk", Vector3.new(7, 64, 7), plaza.X, plaza.Z, SANDSTONE).CFrame += Vector3.new(0, 4, 0)
	local tip = onFloor("GiantObeliskTip", Vector3.new(7, 6, 7), plaza.X, plaza.Z, TURQUOISE)
	tip.CFrame += Vector3.new(0, 68, 0)
	tip.Material = Enum.Material.Neon
	-- Los 4 obeliscos de la historia 3, un poco más afuera que su farol.
	for _, point in Quests.ById.CityUnderTheSand.Objectives[1].Points :: { Vector3 } do
		obelisk(point.X + (if point.X < plaza.X then -4 else 4), point.Z)
	end
	-- Barrios: dos casas de muros bajos de arenisca en cada uno.
	for q, quarter in RS.Quarters do
		for h = 0, 1 do
			local yaw = (q * 90 + h * 180) % 360
			local look = CFrame.new(quarter.X, floorY(quarter.X, quarter.Z), quarter.Z)
				* CFrame.Angles(0, math.rad(yaw), 0)
				* CFrame.new(0, 0, 16)
			block("HouseWallA", Vector3.new(20, 5, 1.5), look * CFrame.new(0, 2.5, 9), SANDSTONE_DARK)
			block("HouseWallB", Vector3.new(1.5, 5, 18), look * CFrame.new(-10, 2.5, 0), SANDSTONE_DARK)
			block("HouseWallC", Vector3.new(1.5, 3, 10), look * CFrame.new(10, 1.5, 4), SANDSTONE_DARK)
			block("HouseFloor", Vector3.new(20, 0.3, 18), look * CFrame.new(0, 0.15, 0), SANDSTONE).CanCollide = false
		end
	end
	-- Columna del cofre (14 studs) con otra caída apoyada que sirve de rampa.
	local tall = rs(280, -270)
	onFloor("ChestColumn", Vector3.new(5, 14, 5), tall.X, tall.Z, SANDSTONE)
	onFloor("ChestColumnCap", Vector3.new(6, 0.1, 6), tall.X, tall.Z, OLD_GOLD).CFrame += Vector3.new(0, 14, 0)
	wedge(
		"LeaningColumn",
		Vector3.new(3, 14, 22),
		CFrame.new(tall.X, floorY(tall.X, tall.Z + 13.5) + 7, tall.Z + 13.5) * CFrame.Angles(0, math.rad(180), 0),
		SANDSTONE
	)
	-- Sala sellada (cofre): tres muros y la cortina que se abre al romper los sellos.
	local hall = rs(275, -348)
	onFloor("HallWall", Vector3.new(2, WALL_HEIGHT, 22), hall.X - 11, hall.Z, SANDSTONE_DARK)
	onFloor("HallWall", Vector3.new(2, WALL_HEIGHT, 22), hall.X + 11, hall.Z, SANDSTONE_DARK)
	onFloor("HallWall", Vector3.new(24, WALL_HEIGHT, 2), hall.X, hall.Z - 11, SANDSTONE_DARK)
	sandCurtain(hall.X, hall.Z + 11, 22, "BreakSeals")
	-- Escalinata y puerta de la Tumba del Faraón Olvidado, en la grieta del norte.
	local gate = RS.Gate
	local x, doorZ = gate.X, gate.Z
	block("TombPlatform", Vector3.new(30, 4, 20), CFrame.new(x, floorY(x, doorZ + 6) + 2, doorZ + 6), SANDSTONE)
	-- Escalones de la avenida a la plataforma de la puerta.
	ramp(x - RS.Origin.X, doorZ - RS.Origin.Z + 26, Vector2.new(0, -1), 22, 10, World.GroundHeight(gate), 4)
	for _, dx in { -9, 9 } do
		block("DoorPost", Vector3.new(3.5, 18, 3.5), CFrame.new(x + dx, floorY(x + dx, doorZ) + 13, doorZ), SANDSTONE)
	end
	block("DoorLintel", Vector3.new(22, 3.5, 3.5), CFrame.new(x, floorY(x, doorZ) + 23, doorZ), OLD_GOLD)
	local door = block(
		"DungeonDoor",
		Vector3.new(14, 16, 1),
		CFrame.new(x, floorY(x, doorZ) + 12, doorZ),
		Color3.fromRGB(70, 55, 45)
	)
	door:SetAttribute("Dungeon", "ForgottenTomb")
	CollectionService:AddTag(door, "DungeonDoor")
	ArenaService.DungeonDoors.ForgottenTomb = door
	for i = 0, 2 do
		local glyph = block(
			"DoorGlyph",
			Vector3.new(0.6, 12, 0.3),
			CFrame.new(x - 4 + i * 4, floorY(x - 4 + i * 4, doorZ + 0.7) + 12, doorZ + 0.7),
			TURQUOISE
		)
		glyph.Material = Enum.Material.Neon
		glyph.CanCollide = false
	end
	for _, side in { -1, 1 } do
		ZoneProps.Place(
			"JackalStatue",
			CFrame.new(x + side * 14, floorY(x + side * 14, doorZ + 10) + 4, doorZ + 10)
				* CFrame.Angles(0, math.rad(180 - side * 25), 0),
			folder
		)
	end
	local marker = block(
		"PlaceMarker",
		Vector3.new(1, 6, 1),
		CFrame.new(x - 14, floorY(x - 14, doorZ + 22) + 7, doorZ + 22),
		SANDSTONE
	)
	marker:SetAttribute("Place", "ForgottenTombGate")
	marker:SetAttribute("Open", true)
	CollectionService:AddTag(marker, "CityPlace")
	-- Columnas caídas y escombros sueltos por los barrios.
	scatter(RS, "BuriedCity", 26, 26, 61, clear, function(at: Vector3, rand: Random)
		if rand:NextNumber() < 0.6 then
			column(at.X, at.Z, rand:NextNumber(8, 14), true)
		else
			column(at.X, at.Z, rand:NextNumber(5, 10))
		end
	end)
end

local function buildRedSands()
	buildRsTerrain()
	buildSafetyWalls(RS, MESA)
	local clear = rsKeepOut()
	buildRsTown()
	buildRsOasis(clear)
	buildRsDunes(clear)
	buildRsCity(clear)
end

-- Geometría de cada zona por Id (sin las fogatas, los tablones ni los cofres,
-- que salen de los datos de cada subárea).
local BUILDERS: { [string]: () -> () } = {
	Shadowwood = buildShadowwood,
	RedSands = buildRedSands,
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
		buildCampfires(subarea)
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
