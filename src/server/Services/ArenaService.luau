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
local ZoneEvents = require(ReplicatedStorage.Shared.Data.ZoneEvents)
local ZoneProps = require(script.Parent.Parent.ZoneProps)

local WOOD_BROWN = Color3.fromRGB(120, 85, 50)

local ArenaService = {}

local FLOOR_TOP = 0.1
local WALL_HEIGHT = 10

local DARK = Color3.fromRGB(105, 105, 112)
local LIGHT = Color3.fromRGB(185, 185, 190)
-- Ciudadela: piedra blanca, dorado en los puntos de interés y azul en techos
-- y agua (PLAN.md, "Ambiente por zona").
local CITY_STONE = Color3.fromRGB(225, 222, 212)
local CITY_TRIM = Color3.fromRGB(190, 185, 172)
local CITY_GOLD = Color3.fromRGB(230, 185, 70)
local CITY_ROOF = Color3.fromRGB(70, 110, 190)
local CITY_WATER = Color3.fromRGB(80, 150, 220)
local PLAZA_RADIUS = 28
local CITY_FLOOR = Color3.fromRGB(200, 188, 164)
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
local FIREFLY = Color3.fromRGB(240, 230, 120)
-- Mapa abierto: prado del Claro, roca de los bordes, caminos y trigo.
local FIELD = Color3.fromRGB(105, 135, 70)
local ROCK = Color3.fromRGB(110, 108, 100)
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
local SAND_PATH = Color3.fromRGB(222, 186, 140)

-- Claro del Ogro (jefe de la historia 2 y del Ogro de la Prueba, BossTrial),
-- cerrado por un anillo de roca del Terrain (World.Shadowwood).
ArenaService.BossCenter = World.Shadowwood.OgreClearing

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

-- Fogatas de la subárea (World.Campfires): la principal y las de más. Llevan
-- la etiqueta "Campfire" y su Id en el atributo "Campfire" (el cliente les pone
-- el botón de viajar, TravelController).
local function buildCampfires(subarea: World.SubareaDef)
	for _, campfire in World.ZoneCampfires[subarea.Zone] do
		if campfire.Subarea == subarea.Id then
			local spawn = spawnPoint("Campfire", campfire.Position, Color3.fromRGB(90, 70, 55), subarea.Zone)
			spawn:SetAttribute("Subarea", subarea.Id)
			spawn:SetAttribute("Campfire", campfire.Id)
			spawn:AddTag("Campfire")
			ArenaService.Campfires[campfire.Id] = spawn
			campfireLogs(campfire.Position + Vector3.new(3, 0, -3))
		end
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
	-- Llega entero al cliente o no llega: con el streaming normal, un NPC lejos
	-- de donde se aparece (el Claro) llegaba sin cabeza y NpcController no le
	-- ponía cartel, marcador ni "Hablar".
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CollectionService:AddTag(model, "Npc")
	model.Parent = folder
end

-- Modelo de ServerStorage.ClaroProps apoyado en el suelo en (x, z), o nil si
-- el place no lo tiene (entonces va la versión en bloques).
local function prop(name: string, x: number, z: number, yaw: number?): Model?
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
	model:PivotTo(CFrame.new(x, floorY(x, z) + lift, z) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	model.Parent = folder
	return model
end

-- Objeto de ZoneProps apoyado en el suelo en (x, z) del mundo, girado `yaw`
-- grados; `scale` lo agranda o achica. Nil si el place no lo tiene.
local function place(name: string, x: number, z: number, yaw: number?, scale: number?): Model?
	return ZoneProps.Place(
		name,
		CFrame.new(x, floorY(x, z), z) * CFrame.Angles(0, math.rad(yaw or (x * 7 + z * 3) % 360), 0),
		folder,
		scale
	)
end

-- Igual, pero con `height` studs de alto (para lo que se pisa o se salta).
local function placeTall(name: string, x: number, z: number, yaw: number, height: number): Model?
	local size = ZoneProps.Size(name)
	return if size then place(name, x, z, yaw, height / size.Y) else nil
end

-- Árbol: el pino o el árbol redondo de los props, o tronco y copa en bloques.
local function tree(x: number, z: number, kind: string?)
	local name = kind or (if math.floor(x + z) % 3 == 0 then "TreeRound" else "Pine")
	if prop(name, x, z, (x * 37 + z * 11) % 360) then
		return
	end
	onFloor("Trunk", Vector3.new(2.5, 16, 2.5), x, z, TRUNK)
	local crown =
		block("Canopy", Vector3.new(10, 10, 10), CFrame.new(x, floorY(x, z) + 18, z), CANOPY, Enum.PartType.Ball)
	crown.CanCollide = false
end

local function boulder(x: number, z: number, yaw: number?)
	if not prop("Boulder", x, z, yaw) then
		onFloor("Boulder", Vector3.new(6, 4, 5), x, z, DARK, yaw)
	end
end

-- Banda plana de `from` a `to` (avenidas de la ciudad), sin colisión.
local function strip(name: string, from: Vector3, to: Vector3, width: number, color: Color3, height: number)
	local a = from + Vector3.new(0, FLOOR_TOP + height / 2, 0)
	local b = to + Vector3.new(0, FLOOR_TOP + height / 2, 0)
	local part = block(name, Vector3.new(width, height, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color)
	part.Material = Enum.Material.Cobblestone
	part.CanCollide = false
end

-- Cantero redondo: borde de piedra, césped, un árbol y matas con flores.
local function garden(center: Vector3, radius: number, kind: string, seed: number)
	disc("GardenRim", center, radius + 0.8, CITY_TRIM, 0.3)
	disc("Garden", center, radius, FIELD, 0.4).Material = Enum.Material.Grass
	tree(center.X, center.Z, kind)
	local rng = Random.new(seed)
	for i = 1, 6 do
		local angle = (i + rng:NextNumber(-0.3, 0.3)) * math.pi / 3
		local at = center + Vector3.new(math.sin(angle), 0, math.cos(angle)) * (radius - 2)
		local size = rng:NextNumber(1.8, 2.8)
		local bush = block(
			"Bush",
			Vector3.one * size,
			CFrame.new(at + Vector3.new(0, FLOOR_TOP + size * 0.3, 0)),
			CANOPY,
			Enum.PartType.Ball
		)
		bush.Material = Enum.Material.Fabric
		bush.CanCollide = false
		local flower = block(
			"Flower",
			Vector3.one * 0.7,
			CFrame.new(at + Vector3.new(0.4, FLOOR_TOP + size * 0.8, 0.4)),
			if i % 2 == 0 then CITY_GOLD else CITY_STONE,
			Enum.PartType.Ball
		)
		flower.CanCollide = false
	end
end

-- Paisaje de la ciudad, como el de las zonas, en Terrain: el mar, el
-- acantilado bajo la terraza, peñascos y el monte del norte con el castillo
-- (se ve detrás de los portales; no se llega).
local function buildCityLandscape(city: World.CityDef)
	local terrain = workspace.Terrain
	local center = city.Center
	-- El mar queda 2 studs bajo el muelle: quien cae nada y vuelve a subir.
	terrain:FillBlock(CFrame.new(center.X, -16, center.Z), Vector3.new(760, 8, 760), Enum.Material.Water)
	-- Bajo la terraza, roca: el agua llegaba hasta el fondo del suelo y quien
	-- caía cerca del muelle nadaba por debajo de la ciudad sin poder salir.
	terrain:FillCylinder(CFrame.new(center.X, -16, center.Z), 8, city.Radius - 1, Enum.Material.Slate)
	terrain:SetMaterialColor(Enum.Material.Slate, ROCK)
	terrain:SetMaterialColor(Enum.Material.Grass, FIELD)
	local rng = Random.new(31)
	-- Acantilado: rocas al pie de la terraza, menos donde baja la escalinata.
	for i = 0, 47 do
		local angle = i / 48 * 2 * math.pi
		if math.abs(math.atan2(math.sin(angle), math.cos(angle))) > 0.3 then
			local offset = Vector3.new(math.sin(angle), 0, math.cos(angle)) * (city.Radius - 5)
			terrain:FillBall(center + offset + Vector3.new(0, -18, 0), rng:NextNumber(9, 13), Enum.Material.Slate)
		end
	end
	task.wait()
	-- Peñascos mar adentro.
	for _, rock in { { -190, -60, 22 }, { 200, -20, 28 }, { -170, 120, 16 }, { 180, 140, 18 } } do
		local at = center + Vector3.new(rock[1], -14, rock[2])
		terrain:FillBall(at, rock[3], Enum.Material.Slate)
		terrain:FillBall(at + Vector3.new(0, rock[3] * 0.8, 0), rock[3] * 0.55, Enum.Material.Grass)
	end
	task.wait()
	-- Monte del castillo.
	local hill = center + Vector3.new(0, 0, -215)
	terrain:FillCylinder(CFrame.new(hill + Vector3.new(0, -2, 0)), 32, 58, Enum.Material.Slate)
	terrain:FillCylinder(CFrame.new(hill + Vector3.new(0, 14, 0)), 4, 54, Enum.Material.Grass)
	for _, side in { -1, 1 } do
		terrain:FillBall(hill + Vector3.new(side * 62, -8, 8), 30, Enum.Material.Slate)
		terrain:FillBall(hill + Vector3.new(side * 40, -4, -40), 34, Enum.Material.Slate)
	end
	local top = hill + Vector3.new(0, 16, 0)
	-- Torreón: cuerpo, cuatro torres y techos azules en punta.
	local function roof(at: Vector3, width: number, height: number)
		for _, yaw in { 0, 90, 180, 270 } do
			local wedge = Instance.new("WedgePart")
			wedge.Name = "CastleRoof"
			wedge.Size = Vector3.new(width, height, width / 2)
			wedge.CFrame = CFrame.new(at) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, height / 2, -width / 4)
			wedge.Color = CITY_ROOF
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Anchored = true
			wedge.Parent = folder
		end
	end
	local function tower(x: number, z: number, width: number, height: number)
		block("Castle", Vector3.new(width, height, width), CFrame.new(top + Vector3.new(x, height / 2, z)), CITY_STONE)
		block(
			"CastleTrim",
			Vector3.new(width + 2, 2, width + 2),
			CFrame.new(top + Vector3.new(x, height, z)),
			CITY_GOLD
		)
		roof(top + Vector3.new(x, height + 1, z), width + 2, width * 1.2)
	end
	tower(0, -8, 30, 46)
	tower(0, -8, 12, 80)
	for _, x in { -30, 30 } do
		tower(x, 8, 12, 38)
		tower(x, -26, 10, 52)
		block("CastleWall", Vector3.new(18, 18, 4), CFrame.new(top + Vector3.new(x * 0.7, 9, 8)), CITY_TRIM)
		ZoneProps.Place("Banner", CFrame.new(top + Vector3.new(x * 0.4, 0, 10)), folder, 1.8)
	end
	for _, x in { -44, -36, 38, 46 } do
		local pine = prop("Pine", top.X + x, top.Z + 22)
		if pine then
			pine:PivotTo(pine:GetPivot() + Vector3.new(0, top.Y - FLOOR_TOP, 0))
		end
	end
end

local function buildTerrace(city: World.CityDef)
	local center = city.Center
	-- Terraza: cilindro grueso, con el mar abajo para no caer al vacío (se
	-- vuelve a subir por el muelle).
	local floor = block(
		"CityFloor",
		Vector3.new(12, city.Radius * 2, city.Radius * 2),
		CFrame.new(center + Vector3.new(0, FLOOR_TOP - 6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		CITY_FLOOR,
		Enum.PartType.Cylinder
	)
	floor.Material = Enum.Material.Limestone
	-- Paseo junto a la baranda.
	ring("Promenade", center, city.Radius - 6, 0.2, CITY_TRIM, function()
		return false
	end)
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
		Vector3.new(24, 3, dockLength),
		CFrame.new(city.Dock.X, city.Dock.Y + FLOOR_TOP - 1.5, dockStart + dockLength / 2),
		Color3.fromRGB(140, 105, 70)
	)
	-- Rampas a los costados: por ahí sube del agua quien se cae.
	for _, side in { -1, 1 } do
		local ramp = Instance.new("WedgePart")
		ramp.Name = "DockRamp"
		ramp.Size = Vector3.new(8, 6, 12)
		ramp.CFrame = CFrame.new(city.Dock.X + side * 18, city.Dock.Y + FLOOR_TOP - 3, dockStart + 12)
			* CFrame.Angles(0, math.rad(-90 * side), 0)
		ramp.Color = Color3.fromRGB(120, 90, 60)
		ramp.Material = Enum.Material.WoodPlanks
		ramp.Anchored = true
		ramp.Parent = folder
	end

	-- Plaza central despejada: se aparece en el medio, mirando a los portales.
	-- Todo lo que tiene volumen queda en su borde; el sello dorado marca dónde
	-- cura la fogata (World.CampfireRadius).
	disc("PlazaRim", center, PLAZA_RADIUS + 1.5, CITY_GOLD, 0.2)
	disc("PlazaFloor", center, PLAZA_RADIUS, CITY_TRIM, 0.24).Material = Enum.Material.Cobblestone
	disc("RestRing", center, World.CampfireRadius, CITY_GOLD, 0.26)
	disc("RestFloor", center, World.CampfireRadius - 1, CITY_STONE, 0.28)
	for step = 0, 3 do
		local angle = step * math.pi / 2
		local tip = center + Vector3.new(math.sin(angle), 0, math.cos(angle)) * (World.CampfireRadius - 2)
		strip("Compass", center, tip, 1.2, CITY_ROOF, 0.3)
	end
	local spawn = spawnPoint("CitySpawn", city.Spawn, CITY_TRIM, World.City)
	spawn.Transparency = 1
	spawn.CanCollide = false
	ArenaService.CitySpawn = spawn
	ArenaService.Campfires[World.City] = spawn

	-- Avenidas de la plaza a los portales, la escalinata y cada barrio.
	local function avenue(x: number, z: number, width: number)
		local to = center + Vector3.new(x, 0, z)
		local from = center + (to - center).Unit * (PLAZA_RADIUS + 1)
		strip("Avenue", from, to, width, CITY_TRIM, 0.16)
	end
	avenue(0, -44, 16)
	avenue(0, city.Radius - 2, 16)
	for _, side in { -1, 1 } do
		avenue(side * 68, -18, 9)
		avenue(side * 68, 36, 9)
	end

	-- Fuente de Meshy (ZoneProps) en la avenida del muelle; sin ella, la de bloques.
	local fountain = center + Vector3.new(0, 0, 56)
	disc("FountainPlaza", fountain, 14, CITY_TRIM, 0.2).Material = Enum.Material.Cobblestone
	if not ZoneProps.Place("Fountain", CFrame.new(fountain + Vector3.new(0, FLOOR_TOP, 0)), folder) then
		local basin = disc("Fountain", fountain, 7, CITY_TRIM, 2)
		basin.CanCollide = true
		disc("FountainWater", fountain + Vector3.new(0, 2, 0), 6.2, CITY_WATER, 0.2).Material = Enum.Material.Glass
		onFloor("FountainColumn", Vector3.new(2, 7, 2), fountain.X, fountain.Z, CITY_STONE)
	end

	-- Borde de la plaza: faroles y bancos entre avenidas, y el poste de
	-- indicaciones junto a la salida del sur. Al norte no va nada: por ahí
	-- camina Mara en el tutorial y se ven los portales.
	local function onRim(name: string, degrees: number, radius: number)
		local angle = math.rad(degrees)
		local at = center + Vector3.new(math.sin(angle), 0, math.cos(angle)) * radius
		ZoneProps.Place(name, CFrame.lookAt(at, center) * CFrame.new(0, FLOOR_TOP, 0), folder)
	end
	for _, side in { -1, 1 } do
		for _, degrees in { 24, 90 } do
			onRim("LampPost", side * degrees, PLAZA_RADIUS + 3)
		end
		onRim("Bench", side * 40, PLAZA_RADIUS + 3)
		onRim("Bench", side * 116, PLAZA_RADIUS + 3)
	end
	onRim("Signpost", 15, PLAZA_RADIUS + 4)

	-- Canteros en los huecos que dejan avenidas y puestos (x, z, radio, árbol).
	local gardens = {
		{ 40, 56, 12, "TreeRound" },
		{ 50, 88, 11, "Pine" },
		{ 22, 98, 8, "TreeRound" },
		{ 40, -34, 9, "Pine" },
		{ 105, -34, 9, "TreeRound" },
		{ 30, -117, 6, "Pine" },
	}
	for i, spot in gardens do
		for _, side in { -1, 1 } do
			local at = center + Vector3.new(side * (spot[1] :: number), 0, spot[2] :: number)
			garden(at, spot[3] :: number, spot[4] :: string, i * 10 + side)
		end
	end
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
	local depth = 14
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
	buildCityLandscape(city)
	buildTerrace(city)
	buildPortals(city)
	-- Más bajo que los discos de los lugares, para que el del cartel quede encima.
	disc("PracticeYard", city.Practice.Center, city.Practice.Radius, CITY_SAND, 0.12)
	buildPlaces(city)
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
			CFrame.new(mill.X, mill.Y + FLOOR_TOP + 17.5, mill.Z),
			Color3.fromRGB(150, 70, 50)
		)
		for i = 0, 3 do
			block(
				"MillBlade",
				Vector3.new(1.2, 14, 0.4),
				CFrame.new(mill.X - 5.4, mill.Y + FLOOR_TOP + 14, mill.Z) * CFrame.Angles(math.rad(i * 90 + 20), 0, 0),
				Color3.fromRGB(230, 225, 210)
			).CanCollide =
				false
		end
	end
end

-- Mapas abiertos ------------------------------------------------------------
-- Lo común a las zonas abiertas y cerradas (World.Shadowwood, World.RedSands;
-- reglas en PLAN.md, "Mapas abiertos"): el suelo de Terrain con su relieve,
-- sus materiales y su agua, los caminos en curva y lo que no puede tapar el
-- escenario suelto. Los puntos van en coordenadas del plano de la zona (u al
-- este, v al sur, desde su centro; `plan.At` los pasa al mundo).

type Plan = {
	Origin: Vector3,
	At: (u: number, v: number, y: number?) -> Vector3,
	GroundAt: (u: number, v: number) -> number,
	Half: number, -- medio lado de la zona, con los bordes
	Walkable: number, -- medio lado de lo que se camina
	WaterBed: number,
	InWater: (position: Vector3, margin: number?) -> boolean,
	Roads: { { { number } } }, -- caminos que suben o bajan: puntos { u, v, altura }
}

-- Materiales del Terrain de una zona. Terrain tiene un solo color por material
-- para todo el place, así que cada zona usa los suyos.
type Look = {
	Colors: { { any } }, -- { material, color }
	Ground: { [string]: Enum.Material }, -- el suelo de cada subárea
	Path: Enum.Material,
	Cliff: Enum.Material, -- paredes, bordes y lo de abajo
	Bed: Enum.Material, -- el fondo del agua
	-- Material de un lugar especial (campos de sal, la plaza del templo), o nil.
	Paint: ((u: number, v: number) -> Enum.Material?)?,
	-- Agua de más, fuera de plan.InWater (el arroyo que se salta).
	Water: ((u: number, v: number) -> boolean)?,
	Bottom: number, -- de dónde a dónde se escribe (múltiplos de 4)
	Top: number,
}

local VOXEL = 4

-- Esquina (u, v) de la grilla de voxels de una zona: la de Terrain va cada 4
-- studs desde el 0 del mundo, así que se corre hasta caer en ella.
local function gridStart(plan: Plan): (number, number)
	local function snap(origin: number): number
		return math.floor((origin - plan.Half) / VOXEL) * VOXEL - origin
	end
	return snap(plan.Origin.X), snap(plan.Origin.Z)
end

-- Caminos de una zona como líneas en curva (World.Curve), con los que suben o
-- bajan (plan.Roads) al final: se pintan en el suelo y no los tapa nada.
local function curvedPaths(plan: Plan, paths: { { { number } } }): { { Vector2 } }
	local lines = {}
	local all = table.clone(paths)
	for _, road in plan.Roads do
		table.insert(all, road)
	end
	for _, path in all do
		local line = {}
		for _, point in World.Curve(path, 4) do
			table.insert(line, Vector2.new(point[1], point[2]))
		end
		table.insert(lines, line)
	end
	return lines
end

-- Qué columnas de voxels son camino: de 6 a 10 studs de ancho, con el borde irregular.
local function pathMask(plan: Plan, lines: { { Vector2 } }): { [number]: boolean }
	local size = 2 * plan.Half / VOXEL + 1
	local u0, v0 = gridStart(plan)
	local mask = {}
	for _, line in lines do
		for i = 2, #line do
			local a, b = line[i - 1], line[i]
			local min, max = a:Min(b) - Vector2.one * 6, a:Max(b) + Vector2.one * 6
			for ci = math.max(0, math.floor((min.X - u0) / VOXEL)), math.min(size, math.ceil((max.X - u0) / VOXEL)) do
				for ck = math.max(0, math.floor((min.Y - v0) / VOXEL)), math.min(size, math.ceil((max.Y - v0) / VOXEL)) do
					local u, v = u0 + (ci + 0.5) * VOXEL, v0 + (ck + 0.5) * VOXEL
					local p = Vector2.new(u, v)
					local ab = b - a
					local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
					if (p - (a + ab * t)).Magnitude < 4 + 1.6 * math.noise(u / 9, v / 9, 2.8) then
						mask[ci * 10000 + ck] = true
					end
				end
			end
		end
	end
	return mask
end

-- Suelo de una zona en Terrain (voxels de 4 studs) a partir de su relieve
-- (plan.GroundAt): el material de cada columna sale de su subárea (con el
-- borde corrido por ruido, así el cambio entre subáreas no sigue la línea del
-- polígono), de los caminos, de los lugares pintados y de la pendiente (las
-- paredes son roca); el río, el lago y las piletas se llenan de agua. Se
-- escribe por partes de 100 studs.
local function buildTerrain(plan: Plan, look: Look, lines: { { Vector2 } })
	local terrain = workspace.Terrain
	for _, entry in look.Colors do
		terrain:SetMaterialColor(entry[1], entry[2])
	end
	local chunk = 25 -- voxels por lado de cada parte
	local parts = math.ceil((2 * plan.Half / VOXEL + 1) / chunk)
	local u0, v0 = gridStart(plan)
	local size = parts * chunk
	local layers = (look.Top - look.Bottom) / VOXEL
	local mask = pathMask(plan, lines)
	-- Alturas de todas las columnas (y una más por lado, para la pendiente).
	local heights = {}
	for i = -1, size do
		heights[i] = {}
		for k = -1, size do
			heights[i][k] = plan.GroundAt(u0 + (i + 0.5) * VOXEL, v0 + (k + 0.5) * VOXEL)
		end
		if i % 20 == 0 then
			task.wait()
		end
	end
	for cx = 0, parts - 1 do
		for cz = 0, parts - 1 do
			local materials, occupancy = {}, {}
			for i = 1, chunk do
				materials[i], occupancy[i] = {}, {}
				for j = 1, layers do
					materials[i][j], occupancy[i][j] = {}, {}
				end
				local ci = cx * chunk + i - 1
				for k = 1, chunk do
					local ck = cz * chunk + k - 1
					local u, v = u0 + (ci + 0.5) * VOXEL, v0 + (ck + 0.5) * VOXEL
					local h = heights[ci][ck]
					local slope = math.max(
						math.abs(heights[ci + 1][ck] - heights[ci - 1][ck]),
						math.abs(heights[ci][ck + 1] - heights[ci][ck - 1])
					) / (2 * VOXEL)
					local world = plan.Origin + Vector3.new(u, 0, v)
					-- El borde entre subáreas, corrido de 15 a 20 studs por ruido.
					local ju = u + 26 * math.noise(u / 45, v / 45, 11.3) + 8 * math.noise(u / 11, v / 11, 3.3)
					local jv = v + 26 * math.noise(u / 45, v / 45, 17.9) + 8 * math.noise(u / 11, v / 11, 5.1)
					local subarea = World.SubareaAt(plan.Origin + Vector3.new(ju, 0, jv))
					local surface = if slope > 1
						then look.Cliff
						elseif h < -1 then look.Bed
						elseif mask[ci * 10000 + ck] then look.Path
						else (look.Paint and look.Paint(u, v)) or (subarea and look.Ground[subarea.Id]) or look.Cliff
					local water = (h <= plan.WaterBed + 0.5 and plan.InWater(world))
						or (look.Water ~= nil and look.Water(u, v))
					for j = 1, layers do
						local y0 = look.Bottom + (j - 1) * VOXEL
						local fill = math.clamp((h - y0) / VOXEL, 0, 1)
						if fill > 0 then
							materials[i][j][k] = if h - y0 > 8 then look.Cliff else surface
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
			local corner = plan.Origin + Vector3.new(u0 + cx * chunk * VOXEL, look.Bottom, v0 + cz * chunk * VOXEL)
			local region = Region3.new(corner, corner + Vector3.new(chunk, layers, chunk) * VOXEL)
			terrain:WriteVoxels(region:ExpandToGrid(VOXEL), VOXEL, materials, occupancy)
			task.wait()
		end
	end
end

-- Pared invisible de seguridad, por fuera de los bordes de una zona: jugando
-- normal no se toca.
local function buildSafetyWalls(plan: Plan, color: Color3)
	local half = plan.Half
	local height = 400
	for _, side in { -1, 1 } do
		for _, alongU in { true, false } do
			local at = plan.Origin
				+ (if alongU then Vector3.new(0, 0, side * (half + 1)) else Vector3.new(side * (half + 1), 0, 0))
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

-- Lo que no puede tapar el escenario suelto de la zona `zoneId`: fogatas,
-- sitios de mobs, cofres, puntos de encargos, caminos, agua, pendientes y los
-- lugares de `places` (punto y radio). Devuelve si un punto del plano está libre.
local function keepOut(plan: Plan, zoneId: string, places: { { any } }, lines: { { Vector2 } }): (Vector2) -> boolean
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
	-- De donde salen las oleadas del evento: un goblin que nacía dentro de la
	-- caja de un pino no se movía y el evento no terminaba hasta el tiempo.
	for _, event in ZoneEvents.List do
		if event.Zone == zoneId then
			for _, point in event.Spawns do
				keep(point, 12)
			end
		end
	end
	for _, spot in places do
		keep(spot[1], spot[2])
	end
	return function(point: Vector2): boolean
		for _, circle in circles do
			if (point - Vector2.new(circle[1], circle[2])).Magnitude < circle[3] then
				return false
			end
		end
		for _, line in lines do
			for i = 2, #line do
				local a, b = line[i - 1], line[i]
				local along = b - a
				local t = math.clamp((point - a):Dot(along) / along:Dot(along), 0, 1)
				if (point - (a + along * t)).Magnitude < 10 then
					return false
				end
			end
		end
		-- Lo suelto va en lo llano, no en las laderas ni al borde de una pared.
		local here = plan.GroundAt(point.X, point.Y)
		for _, offset in { Vector2.new(10, 0), Vector2.new(-10, 0), Vector2.new(0, 10), Vector2.new(0, -10) } do
			if math.abs(plan.GroundAt(point.X + offset.X, point.Y + offset.Y) - here) > 2.5 then
				return false
			end
		end
		return not plan.InWater(plan.At(point.X, point.Y), 14)
	end
end

-- `count` cosas sueltas (árboles, rocas) en una subárea, separadas al menos
-- `spacing` studs, sin tapar nada de `clear`. Siempre las mismas (semilla
-- fija); `put` arma cada una en un punto del mundo.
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
	Colors = {
		{ Enum.Material.Grass, FIELD },
		{ Enum.Material.LeafyGrass, FOREST_FLOOR },
		{ Enum.Material.Rock, RUINS_FLOOR },
		{ Enum.Material.Ground, PATH },
		{ Enum.Material.Slate, ROCK },
		{ Enum.Material.Cobblestone, TEMPLE },
	},
	Ground = {
		MillClearing = Enum.Material.Grass,
		DeepForest = Enum.Material.LeafyGrass,
		TempleRuins = Enum.Material.Rock,
	},
	Path = Enum.Material.Ground,
	Cliff = Enum.Material.Slate,
	Bed = Enum.Material.Slate,
	-- La plaza empedrada del templo en la cima, y la tierra pisada del claro
	-- del Ogro y de la guarida.
	Paint = function(u: number, v: number): Enum.Material?
		local p = Vector2.new(u, v)
		local ragged = 4 * math.noise(u / 8, v / 8, 7.7)
		local temple = SW.Temple - SW.Origin
		if (p - Vector2.new(temple.X, temple.Z)).Magnitude < 26 + ragged then
			return Enum.Material.Cobblestone
		end
		for _, spot in { { SW.OgreClearing, 22 }, { SW.Den, 14 } } do
			local center = spot[1] - SW.Origin
			if (p - Vector2.new(center.X, center.Z)).Magnitude < spot[2] + ragged then
				return Enum.Material.Ground
			end
		end
		return nil
	end,
	Water = function(u: number, v: number): boolean
		return SW.InStream(u, v)
	end,
	Bottom = -12,
	Top = 104,
}

-- Caminos de tierra (se pueden dejar: todo se camina campo a través). El
-- principal une el pueblo, las fogatas y la puerta de la mazmorra; los que
-- suben la colina y al mirador son World.Shadowwood.Roads.
local SW_PATHS = {
	-- Pueblo → claro de las luciérnagas → boca de la cueva
	{ { 0, 50 }, { -60, 38 }, { -150, 20 }, { -165, -50 }, { -160, -96 } },
	-- → árbol gigante → guarida
	{ { -165, -50 }, { -200, -95 }, { -205, -150 }, { -200, -172 }, { -240, -235 } },
	-- Pueblo → puente → fogata de las Ruinas → pie de la colina
	{ { 0, 50 }, { 40, 5 }, { 100, -30 }, { 120, -46 } },
	{ { 120, -72 }, { 120, -100 }, { 118, -118 } },
	-- Por los rellanos hasta la cima
	{ { 112, -160 }, { 120, -172 }, { 130, -175 } },
	{ { 232, -156 }, { 246, -172 }, { 248, -190 } },
	{ { 205, -232 }, { 190, -236 } },
	-- Fogata de las Ruinas → aserradero
	{ { 120, -100 }, { 200, -110 }, { 290, -140 }, { 290, -235 } },
	-- Pueblo → claro del Ogro, y al mirador
	{ { 0, 50 }, { -80, 140 }, { -120, 170 }, { -170, 205 } },
	{ { -55, 112 }, { -62, 150 }, { -60, 175 } },
	-- Pueblo → campos → campamento goblin
	{ { 0, 50 }, { 90, 115 }, { 172, 186 } },
}

-- Lugares del Bosque que no tapa un árbol (además de sitios, cofres, caminos y laderas).
local function swKeepOut(lines: { { Vector2 } }): (Vector2) -> boolean
	local places: { { any } } = {
		{ SW.Mill, 60 },
		{ SW.OgreClearing, 40 },
		{ SW.Webs, 30 },
		{ SW.SpiderCave, 30 },
		{ SW.Lake, 44 },
		{ SW.GiantTree, 30 },
		{ SW.Den, 30 },
		{ SW.Lookout, 24 },
		{ SW.Temple, 45 },
		{ SW.DungeonDoor, 20 },
		{ SW.RootChamber, 20 },
		{ SW.GoblinCamp, 30 },
		{ SW.GoblinPost, 22 },
		{ SW.Bridge, 24 },
		{ sw(-283, -75), 30 }, -- el arroyo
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
	return keepOut(SW, "Shadowwood", places, lines)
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

-- Objeto de ZoneProps en un punto del plano del Bosque.
local function swProp(name: string, u: number, v: number, yaw: number?, scale: number?): Model?
	local at = sw(u, v)
	return place(name, at.X, at.Z, yaw or (u * 7 + v * 3) % 360, scale)
end

-- Campamento goblin: carpa, cajas, barril, tótem y una empalizada a medias.
-- Se abre hacia `facing` (grados: 0 = sur, +v; 90 = este, +u), por donde
-- llegan los caminos; la carpa y la empalizada quedan atrás.
local function goblinCamp(center: Vector3, facing: number)
	local look = CFrame.new(center.X, 0, center.Z) * CFrame.Angles(0, math.rad(facing), 0)
	local function at(x: number, z: number): Vector3
		return (look * CFrame.new(x, 0, z)).Position
	end
	local tentAt, crateAt, barrelAt, totemAt = at(-8, -10), at(9, -4), at(-9, 6), at(12, -12)
	if not prop("Tent", tentAt.X, tentAt.Z, facing) then
		onFloor("Tent", Vector3.new(6, 5, 6), tentAt.X, tentAt.Z, CANVAS)
	end
	if not prop("Crate", crateAt.X, crateAt.Z) then
		onFloor("Crate", Vector3.new(3, 3, 3), crateAt.X, crateAt.Z, LIGHT)
	end
	if not prop("Barrel", barrelAt.X, barrelAt.Z) then
		onFloor("Barrel", Vector3.new(3, 3.6, 3), barrelAt.X, barrelAt.Z, TRUNK)
	end
	campfireLogs(center + Vector3.new(0, -1, 0))
	place("GoblinTotem", totemAt.X, totemAt.Z, facing)
	for i = 0, 2 do
		local angle = math.rad(facing + 140 + i * 40)
		place("Palisade", center.X + math.sin(angle) * 17, center.Z + math.cos(angle) * 17, math.deg(angle))
	end
end

-- Campo de trigo: matas de trigo (que se atraviesan) en una mancha de borde
-- irregular, con los mobs entre ellas, y dos fardos de paja al costado.
local function wheatField(u: number, v: number, width: number, depth: number)
	if not ZoneProps.Has("WheatPatch") then
		local at = sw(u, v)
		local field = onFloor("Wheat", Vector3.new(width, 1.6, depth), at.X, at.Z, WHEAT)
		field.Material = Enum.Material.Grass
		field.CanCollide = false
		field.CanQuery = false
		return
	end
	local rng = Random.new(u * 31 + v)
	for du = -width / 2, width / 2, 5.5 do
		for dv = -depth / 2, depth / 2, 5.5 do
			local pu, pv = du + rng:NextNumber(-2, 2), dv + rng:NextNumber(-2, 2)
			-- Mancha ovalada con el borde mordido por ruido.
			local reach = (pu / (width / 2)) ^ 2 + (pv / (depth / 2)) ^ 2
			if reach < 0.85 + 0.35 * math.noise((u + pu) / 14, (v + pv) / 14, 5.5) then
				swProp("WheatPatch", u + pu, v + pv, rng:NextNumber(0, 360), rng:NextNumber(0.85, 1.15))
			end
		end
	end
	for i = 0, 1 do
		swProp("HayBale", u + width / 2 + 5, v - depth / 4 + i * depth / 2, i * 70 + 20)
	end
end

-- Claro del Molino: el pueblo con el molino, casas y huerto; campos de trigo,
-- el mirador, el campamento y el puesto goblin y el claro del Ogro (los peñones
-- y el anillo de roca son del Terrain).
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
	-- Estandarte en lo alto del mirador.
	local look = SW.Lookout
	place("Banner", look.X + 4, look.Z - 4, 200)
	goblinCamp(SW.GoblinCamp, 225)
	local post = SW.GoblinPost
	place("Banner", post.X + 10, post.Z, -90)
	for i = 0, 2 do
		place("Palisade", post.X - 12, post.Z - 10 + i * 10, 90)
	end
	if not prop("Crate", post.X + 4, post.Z + 12) then
		onFloor("Crate", Vector3.new(3, 3, 3), post.X + 4, post.Z + 12, LIGHT)
	end
	-- Arboleda del sureste, donde acampan los goblins, y árboles sueltos.
	for _, at in { { 225, 235 }, { 245, 215 }, { 160, 240 }, { 230, 175 }, { 255, 255 }, { 200, 262 } } do
		local point = sw(at[1], at[2])
		tree(point.X, point.Z, "Pine")
	end
	-- Pinos por fuera del anillo de roca del claro del Ogro.
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		local point = SW.OgreClearing + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 46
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

-- Río: el cauce y el agua son del Terrain. Aquí, las rocas donde nace y las de
-- las orillas, y el puente de piedra de orilla a orilla (el cofre queda en el
-- fondo, debajo): el modelo se ve y unas paredes invisibles hacen de tablero y
-- barandas, a ras del suelo de las orillas (el modelo baja BRIDGE_SINK para que
-- su tablero quede a esa altura).
local BRIDGE_SINK = -0.7
local function buildSwRiver()
	local bridge = SW.Bridge
	local u = bridge.X - SW.Origin.X
	-- El tablero cruza el río en perpendicular a su curso en ese punto.
	local slope = SW.RiverV(u + 1) - SW.RiverV(u - 1)
	local base = Vector3.new(bridge.X, FLOOR_TOP, bridge.Z)
	local look = CFrame.lookAt(base, base + Vector3.new(-slope, 0, 2))
	local span = 42
	-- Tres tramos del modelo (largo en su X) seguidos de orilla a orilla.
	local size = ZoneProps.Size("StoneBridge")
	if size then
		for i = -1, 1 do
			local piece = look * CFrame.new(0, BRIDGE_SINK, i * span / 3) * CFrame.Angles(0, math.rad(90), 0)
			ZoneProps.Place("StoneBridge", piece, folder, span / 3 / size.X)
		end
	end
	local deck = block("BridgeDeck", Vector3.new(10, 1, span), look * CFrame.new(0, 0.5, 0), TEMPLE)
	deck.Material = Enum.Material.Cobblestone
	deck.Transparency = if size then 1 else 0
	for _, side in { -1, 1 } do
		local rail = block("BridgeRail", Vector3.new(1, 2.5, span), look * CFrame.new(side * 4.5, 2.25, 0), TEMPLE)
		rail.Material = Enum.Material.Cobblestone
		rail.Transparency = if size then 1 else 0
	end
	-- Rocas donde nace el río y en las orillas.
	for _, at in { { -42, -62 }, { -38, -47 }, { -38, -75 }, { 60, -80 }, { 200, -86 }, { 260, -38 }, { 10, -40 } } do
		local point = sw(at[1], at[2])
		boulder(point.X, point.Z, at[1])
	end
end

-- Bosque Profundo: telarañas (cubren de los escupitajos), la cueva de las
-- arañas, el lago neblinoso, el árbol gigante, el claro de las luciérnagas con
-- la fogata, la guarida de Colmillo Gris y un tronco caído (la cueva, la
-- guarida, el lago y el arroyo escondido son del Terrain).
local function buildSwForest(clear: (Vector2) -> boolean)
	-- Árbol gigante: el hito del bosque, se ve desde el pueblo. El modelo se
	-- atraviesa; su tronco choca.
	local giant = SW.GiantTree
	if place("GiantTree", giant.X, giant.Z, 30) then
		local trunk = block(
			"GiantTrunk",
			Vector3.new(60, 12, 12),
			CFrame.new(giant.X, giant.Y + 30, giant.Z) * CFrame.Angles(0, 0, math.rad(90)),
			TRUNK,
			Enum.PartType.Cylinder
		)
		trunk.Transparency = 1
	else
		block(
			"GiantTrunk",
			Vector3.new(80, 14, 14),
			CFrame.new(giant.X, giant.Y + 40, giant.Z) * CFrame.Angles(0, 0, math.rad(90)),
			TRUNK,
			Enum.PartType.Cylinder
		)
		for i, crown in { Vector3.new(0, 82, 0), Vector3.new(-16, 72, 10), Vector3.new(14, 70, -12) } do
			local ball =
				block("GiantCanopy", Vector3.one * (54 - i * 8), CFrame.new(giant + crown), CANOPY, Enum.PartType.Ball)
			ball.CanCollide = false
			ball.Material = Enum.Material.Grass
		end
	end

	-- Telarañas entre los troncos: paredes finas que cortan la línea del escupitajo.
	for _, web in { { -200, 80, 30 }, { -238, 86, -20 }, { -222, 112, 70 }, { -204, 102, 15 }, { -232, 70, 60 } } do
		local at = sw(web[1], web[2])
		local part = onFloor("Web", Vector3.new(9, 8, 0.3), at.X, at.Z, WEB, web[3])
		part.Transparency = 0.45
		part.Material = Enum.Material.Fabric
		if place("Cobweb", at.X, at.Z, web[3], 0.6) then
			part.Transparency = 1
		end
	end
	-- Cortina de telarañas con el cofre detrás.
	local curtainAt = sw(-252, 114)
	local curtain = onFloor("WebCurtain", Vector3.new(0.3, 9, 16), curtainAt.X, curtainAt.Z, WEB)
	curtain.Transparency = 0.35
	curtain.CanCollide = false
	if place("Cobweb", curtainAt.X, curtainAt.Z, 90, 1) then
		curtain.Transparency = 1
	end

	-- Sacos de huevos en la cueva y en el nido del fondo.
	for _, at in { { -170, -130 }, { -150, -134 }, { -164, -112 }, { -290, -140 }, { -268, -118 } } do
		swProp("EggSacs", at[1], at[2])
	end

	-- Lago neblinoso (hundido con su agua en el Terrain), rocas en la orilla y su niebla.
	local lake = SW.Lake
	for i = 0, 6 do
		local angle = i / 7 * 2 * math.pi + 0.4
		local shore = lake + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 48
		boulder(shore.X, shore.Z, i * 50)
	end
	for i = 0, 4 do
		local angle = i * 1.3
		local mist = block(
			"Mist",
			Vector3.new(26, 6, 26),
			CFrame.new(lake.X + math.sin(angle) * 14, FLOOR_TOP + 3, lake.Z + math.cos(angle) * 14),
			Color3.fromRGB(225, 230, 235),
			Enum.PartType.Ball
		)
		mist.Transparency = 0.85
		mist.CanCollide = false
		mist.CanQuery = false
		mist.CastShadow = false
	end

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

	-- Guarida de Colmillo Gris (el anillo de roca es del Terrain): huesos y raíces negras.
	local den = SW.Den
	for i, at in { { -6, 4 }, { 7, -5 }, { 1, 9 } } do
		place("Bones", den.X + at[1], den.Z + at[2], i * 70)
	end
	for _, at in { { -9, -8 }, { 10, 6 } } do
		place("RootKnot", den.X + at[1], den.Z + at[2])
	end

	-- Tronco caído (el cofre va arriba, a 4 studs: se sube de un salto).
	local trunkAt = World.Chests.FallenTrunk.Position
	if not placeTall("MossyLog", trunkAt.X, trunkAt.Z, 90, 4) then
		block(
			"FallenTrunk",
			Vector3.new(26, 4, 4),
			CFrame.new(trunkAt.X, floorY(trunkAt.X, trunkAt.Z) + 2, trunkAt.Z)
				* CFrame.Angles(0, math.rad(90), 0)
				* CFrame.Angles(math.rad(90), 0, 0),
			TRUNK,
			Enum.PartType.Cylinder
		)
	end

	for _, at in { { -60, -120 }, { -250, 30 }, { -130, -210 }, { -280, -200 }, { -60, -280 } } do
		swProp("DeadTree", at[1], at[2])
	end
	for _, at in { { -120, -20 }, { -190, -60 }, { -230, 160 }, { -40, -200 } } do
		swProp("MossyLog", at[1], at[2])
	end
	for _, at in { { -140, 0 }, { -175, 45 }, { -215, -150 }, { -100, -130 }, { -270, 60 }, { -150, -240 } } do
		swProp("GlowMushrooms", at[1], at[2])
	end
	for _, at in { { -110, -200 }, { -245, -280 }, { -200, -130 } } do
		swProp("RootKnot", at[1], at[2])
	end
	scatterTrees("DeepForest", 170, 15, { "Pine", "Pine", "TreeRound" }, 11, clear)
end

-- Hilera de piezas de muro en ruinas (modelo de ZoneProps, de `height` studs
-- de alto) a lo largo de `length` studs, centrada en `at` y girada `yaw`.
-- Devuelve si el place tiene el modelo.
local function wallRow(name: string, at: Vector3, yaw: number, length: number, height: number): boolean
	local size = ZoneProps.Size(name)
	if not size then
		return false
	end
	local scale = height / size.Y
	local count = math.max(1, math.ceil(length / (size.X * scale) - 0.2))
	local look = CFrame.new(at.X, 0, at.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	for i = 1, count do
		local piece = look * CFrame.new((i - (count + 1) / 2) * length / count, 0, 0)
		place(name, piece.X, piece.Z, yaw + (i % 2) * 180, scale)
	end
	return true
end

-- Muro en ruinas con una pared invisible de `length` × `height` detrás, para
-- que no se salte por su parte más baja (salas de cofres con encargo).
local function ruinWall(name: string, at: Vector3, yaw: number, length: number, height: number)
	local look = CFrame.new(at.X, floorY(at.X, at.Z), at.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	local shown = wallRow(name, at, yaw, length, height)
	local wall = block("RuinWall", Vector3.new(length, height, 2), look * CFrame.new(0, height / 2, 0), DARK)
	wall.Transparency = if shown then 1 else 0
end

-- Ruinas del Templo Verde: el templo en la cima de la colina (columnas, el
-- cristal morado y la puerta de la Guarida de Raíz Negra, DungeonService), los
-- campamentos goblin en los rellanos (el C es el aserradero, al pie) y la sala
-- de raíces. La colina, sus rellanos y su camino son del Terrain.
local function buildSwRuins(clear: (Vector2) -> boolean)
	local temple = SW.Temple
	-- Columnas alrededor de la plaza de la cima, con huecos hacia el camino
	-- (sureste) y hacia la puerta (norte); algunas caídas.
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		local direction = Vector2.new(math.sin(angle), math.cos(angle))
		local toRoad = Vector2.new(0.97, 0.25)
		if direction:Dot(toRoad) < 0.85 and direction.Y > -0.85 then
			local x, z = temple.X + direction.X * 30, temple.Z + direction.Y * 30
			if i % 4 == 1 then
				local column = place("MossColumn", x, z, math.deg(angle))
				if column then
					column:PivotTo(column:GetPivot() * CFrame.new(0, -2, 0) * CFrame.Angles(0, 0, math.rad(80)))
				end
			else
				place("MossColumn", x, z, math.deg(angle))
			end
		end
	end
	-- Cristal morado en el medio de la plaza: el hito de las Ruinas.
	local crystal = place("Crystals", temple.X, temple.Z, 20, 4)
	local glow = Instance.new("PointLight")
	glow.Color = ROOT
	glow.Range = 40
	glow.Brightness = 2
	if crystal then
		glow.Parent = crystal.PrimaryPart or crystal:FindFirstChildWhichIsA("BasePart")
	else
		for i, shard in { { 0, 34, 0 }, { -4, 20, 18 }, { 4, 16, -20 } } do
			local piece = block(
				"Crystal",
				Vector3.new(5 - i, shard[2], 5 - i),
				CFrame.new(temple + Vector3.new(shard[1], FLOOR_TOP + shard[2] / 2, 0))
					* CFrame.Angles(0, math.rad(45), math.rad(shard[3])),
				ROOT
			)
			piece.Material = Enum.Material.Neon
			piece.CanCollide = false
			if i == 1 then
				glow.Parent = piece
			end
		end
	end
	for _, at in { { 160, -222 }, { 204, -250 } } do
		swProp("RuneStone", at[1], at[2])
	end

	-- Arco junto a la fogata, después del puente, y columnas sueltas al pie.
	swProp("RuinArch", 120, -88, 0)
	for _, at in { { 60, -195 }, { 95, -130 }, { 300, -160 }, { 40, -270 }, { 285, -290 }, { 200, -100 } } do
		swProp("MossColumn", at[1], at[2], (at[1] * 13) % 360)
	end
	for _, at in { { 80, -100 }, { 160, -140 }, { 240, -240 }, { 30, -180 } } do
		swProp("RuneStone", at[1], at[2])
	end
	for _, at in { { 90, -240 }, { 300, -100 }, { 150, -290 } } do
		swProp("RootKnot", at[1], at[2])
	end
	-- Columna caída sobre el cofre.
	local fallen = World.Chests.FallenColumn.Position
	local lying = place("MossColumn", fallen.X + 6, fallen.Z, 15)
	if lying then
		lying:PivotTo(lying:GetPivot() * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(76)))
	end

	-- Campamentos goblin en los rellanos; el C, el aserradero, al pie.
	goblinCamp(SW.RuinCamps[1], 45)
	goblinCamp(SW.RuinCamps[2], 225)
	local mill = SW.RuinCamps[3]
	place("LogPile", mill.X - 12, mill.Z + 12, 0)
	place("SawTable", mill.X + 4, mill.Z + 14, 0)
	campfireLogs(mill + Vector3.new(0, -1, 0))
	for i = 0, 3 do
		local stump = sw(270 + (i % 2) * 18, -215 - math.floor(i / 2) * 60)
		place("Stump", stump.X, stump.Z, i * 50)
	end

	-- Puerta de la Guarida de Raíz Negra, al fondo de la plaza de la cima: el
	-- arco de raíces (modelo, se atraviesa) con la puerta en el medio.
	local doorAt = SW.DungeonDoor
	local gate = place("RootGate", doorAt.X, doorAt.Z - 4, 180)
	if not gate then
		for _, dx in { -8, 8 } do
			onFloor("DoorPost", Vector3.new(3, 16, 3), doorAt.X + dx, doorAt.Z, TEMPLE)
		end
		block("DoorLintel", Vector3.new(19, 3, 3), CFrame.new(doorAt.X, doorAt.Y + FLOOR_TOP + 17.5, doorAt.Z), TEMPLE)
	end
	local door = block(
		"DungeonDoor",
		Vector3.new(13, 15, 1),
		CFrame.new(doorAt.X, doorAt.Y + FLOOR_TOP + 7.5, doorAt.Z),
		ROOT_DARK
	)
	door:SetAttribute("Dungeon", "BlackrootDen")
	CollectionService:AddTag(door, "DungeonDoor")
	ArenaService.DungeonDoors.BlackrootDen = door
	for i = 0, 2 do
		local vein = block(
			"DoorRoot",
			Vector3.new(0.6, 13, 0.3),
			CFrame.new(doorAt.X - 4 + i * 4, doorAt.Y + FLOOR_TOP + 7.5, doorAt.Z + 0.7)
				* CFrame.Angles(0, 0, math.rad(-15 + i * 15)),
			ROOT
		)
		vein.Material = Enum.Material.Neon
		vein.CanCollide = false
	end
	-- Cartel de la puerta (CityController: el nombre).
	local marker = block(
		"PlaceMarker",
		Vector3.new(1, 6, 1),
		CFrame.new(doorAt.X - 12, doorAt.Y + FLOOR_TOP + 3, doorAt.Z + 6),
		TEMPLE
	)
	marker.Transparency = 1
	marker.CanCollide = false
	marker:SetAttribute("Place", "BlackrootGate")
	marker:SetAttribute("Open", true)
	CollectionService:AddTag(marker, "CityPlace")

	-- Sala de raíces: tres muros en ruinas y una cortina de raíces al sur que
	-- el cliente abre a quien ya purificó las raíces (etiqueta "RootCurtain",
	-- encargo PurifyRoots).
	local chamber = SW.RootChamber
	ruinWall("StoneWall", chamber + Vector3.new(-10, 0, 0), 90, 20, WALL_HEIGHT)
	ruinWall("StoneWall", chamber + Vector3.new(10, 0, 0), 90, 20, WALL_HEIGHT)
	ruinWall("StoneWall", chamber + Vector3.new(0, 0, -10), 0, 22, WALL_HEIGHT)
	local rootCurtain = onFloor("RootCurtain", Vector3.new(19, WALL_HEIGHT, 1.5), chamber.X, chamber.Z + 10, ROOT_DARK)
	rootCurtain:SetAttribute("Quest", "PurifyRoots")
	CollectionService:AddTag(rootCurtain, "RootCurtain")

	scatterTrees("TempleRuins", 40, 24, { "TreePurple", "TreePurple", "Pine" }, 31, clear)
end

local function buildShadowwood()
	local lines = curvedPaths(SW, SW_PATHS)
	buildTerrain(SW, SW_LOOK, lines)
	buildSafetyWalls(SW, ROCK)
	buildSwRiver()
	local clear = swKeepOut(lines)
	buildSwClearing(clear)
	buildSwForest(clear)
	buildSwRuins(clear)
end

-- Arenas Rojas -------------------------------------------------------------
-- Plano en World.RedSands y en la ficha de la zona: el Oasis de Sal en el
-- medio, las Dunas al oeste y noroeste, la Ciudad Enterrada al noreste y un
-- anillo de mesetas rojas con el cañón de Rashid al sureste.

local rs = RS.At
local RS_SALT = RS.SaltFlats - RS.Origin
local RS_LOOK: Look = {
	Colors = {
		{ Enum.Material.Sand, SAND_FLOOR },
		{ Enum.Material.Limestone, SAND_LIGHT },
		{ Enum.Material.Pavement, SAND_CITY },
		{ Enum.Material.Concrete, SAND_PATH },
		{ Enum.Material.Sandstone, MESA },
		{ Enum.Material.Salt, SALT },
	},
	Ground = {
		SaltOasis = Enum.Material.Sand,
		DuneSea = Enum.Material.Limestone,
		BuriedCity = Enum.Material.Pavement,
	},
	Path = Enum.Material.Concrete,
	Cliff = Enum.Material.Sandstone,
	Bed = Enum.Material.Sand,
	-- Campos de sal al noroeste del pozo, de borde irregular.
	Paint = function(u: number, v: number): Enum.Material?
		local edge = 40 + 8 * math.noise(u / 9, v / 9, 0.4)
		return if (Vector2.new(u, v) - Vector2.new(RS_SALT.X, RS_SALT.Z)).Magnitude < edge
			then Enum.Material.Salt
			else nil
	end,
	Bottom = -44,
	Top = 128,
}

-- Caminos (pintados en el suelo). El principal une el pueblo, las 4 fogatas y
-- la puerta de la Tumba; los otros llevan a los campamentos, al cañón y a la
-- cima de la meseta (los tramos que suben o bajan son World.RedSands.Roads).
local RS_PATHS = {
	-- Pueblo → ruta de caravanas al oeste → oasis chico (fogata 2)
	{ { 0, 48 }, { -40, 52 }, { -115, 62 }, { -178, 42 }, { -205, -30 } },
	-- Oasis chico → pie de la meseta → rellano → cima
	{ { -205, -30 }, { -150, -110 }, { -95, -165 } },
	{ { -150, -245 }, { -160, -215 } },
	{ { -258, -215 }, { -270, -250 } },
	-- Pie de la meseta → fogata 4 del cementerio → bajada al barrio oeste → plaza
	{ { -95, -165 }, { -60, -260 } },
	{ { -60, -260 }, { 40, -212 } },
	{ { 125, -245 }, { 200, -258 } },
	-- Pueblo → fogata 3 en el borde de la hondonada → avenida → puerta de la Tumba
	{ { 0, 48 }, { 32, 30 }, { 90, -40 }, { 210, -80 }, { 230, -105 } },
	{ { 230, -200 }, { 230, -360 } },
	-- Pueblo → campamento bandido → torre de vigía
	{ { 0, 48 }, { 100, 46 }, { 150, 46 } },
	{ { 190, 40 }, { 245, 5 } },
	-- Pueblo → cañón de Rashid
	{ { 20, 60 }, { 150, 150 }, { 225, 225 }, { 290, 290 } },
}

-- Objeto de ZoneProps en un punto del plano de las Arenas.
local function rsProp(name: string, u: number, v: number, yaw: number?, scale: number?): Model?
	local at = rs(u, v)
	return place(name, at.X, at.Z, yaw or (u * 7 + v * 3) % 360, scale)
end

local function palm(x: number, z: number, lean: number?)
	-- Palmera generada (ZoneProps); sin ella, la de bloques.
	if place("OasisPalm", x, z, (lean or 0) * 24) then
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
	-- Carpa generada (ZoneProps); sin ella, la de bloques.
	if place("BanditTent", x, z, yaw) then
		return
	end
	local look = CFrame.new(x, floorY(x, z), z) * CFrame.Angles(0, math.rad(yaw), 0)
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

-- Carreta de la caravana (objetivo del evento): la carreta generada o una caja
-- de madera con sacos.
local function wagon(position: Vector3, yaw: number)
	if place("Wagon", position.X, position.Z, yaw) then
		return
	end
	local look = CFrame.new(position.X, floorY(position.X, position.Z), position.Z) * CFrame.Angles(0, math.rad(yaw), 0)
	block("WagonBed", Vector3.new(5, 1.6, 8), look * CFrame.new(0, 2.2, 0), WOOD_BROWN)
	block("WagonSacks", Vector3.new(4.2, 1.8, 5.5), look * CFrame.new(0, 3.9, 0), CANVAS)
end

-- Columna de arenisca de `height` studs, o caída.
local function column(x: number, z: number, height: number, fallen: boolean?)
	if fallen then
		if not place("FallenColumn", x, z, (x * 7 + z) % 180) then
			block(
				"FallenColumn",
				Vector3.new(height, 3, 3),
				CFrame.new(x, floorY(x, z) + 1.5, z) * CFrame.Angles(0, math.rad((x * 7 + z) % 180), 0),
				SANDSTONE
			)
		end
	elseif not placeTall("SandColumn", x, z, (x * 13) % 360, height) then
		onFloor("Column", Vector3.new(3, height, 3), x, z, SANDSTONE)
		onFloor("ColumnCap", Vector3.new(4, 1, 4), x, z, OLD_GOLD).CFrame += Vector3.new(0, height, 0)
	end
end

-- Obelisco de la avenida (el farol del encargo va junto a él).
local function obelisk(x: number, z: number)
	-- Obelisco generado (ZoneProps, a 1,6 veces su tamaño); sin él, el de bloques.
	if place("Obelisk", x, z, 0, 1.6) then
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
	if place("RedSpire", at.X, at.Z, rng:NextNumber(0, 360), rng:NextNumber(0.7, 1.5)) then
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

-- Cajas de un campamento: las generadas o un bloque.
local function crates(x: number, z: number, yaw: number)
	if not place("LootCrates", x, z, yaw) then
		onFloor("Crate", Vector3.new(3, 3, 3), x, z, WOOD_BROWN, yaw)
	end
end

-- Campamento de bandidos: carpas alrededor de una fogata, cajas y empalizada.
local function banditCamp(center: Vector3, facing: number)
	campfireLogs(center + Vector3.new(0, -1, 0))
	for i = 0, 1 do
		local angle = math.rad(facing + 120 + i * 120)
		tent(center.X + math.sin(angle) * 14, center.Z + math.cos(angle) * 14, facing + i * 120)
	end
	crates(center.X + 10, center.Z - 5, facing)
	for i = 0, 2 do
		local angle = math.rad(facing + 150 + i * 30)
		place("Palisade", center.X + math.sin(angle) * 20, center.Z + math.cos(angle) * 20, math.deg(angle))
	end
end

-- Mojón de la ruta de caravanas.
local function milestone(u: number, v: number)
	local at = rs(u, v)
	if not prop("Waystone", at.X, at.Z, u) then
		onFloor("Milestone", Vector3.new(2, 7, 2), at.X, at.Z, SANDSTONE)
	end
end

-- Los lugares de las Arenas que no tapa una roca o columna suelta.
local function rsKeepOut(lines: { { Vector2 } }): (Vector2) -> boolean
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
		{ RS.Alcove, 24 },
		{ rs(275, -348), 22 }, -- sala sellada
		{ rs(285, -262), 20 }, -- columnas del cofre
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
	return keepOut(RS, "RedSands", places, lines)
end

-- Pueblo del Oasis de Sal: el pozo turquesa, las carpas y carretas de la
-- caravana de Idris, puestos y casas de adobe.
local function buildRsTown()
	pool(RS.Well, 22, 9)
	for _, at in { { -40, -30, 30 }, { 38, -34, -30 }, { -56, 28, 80 } } do
		local point = rs(at[1], at[2])
		tent(point.X, point.Z, at[3])
	end
	for i, cart in RS.Carts do
		wagon(cart, 80 + i * 40)
	end
	rsProp("MarketStall", 52, 62, 200)
	rsProp("MarketStall", -48, 72, 160)
	rsProp("Signpost", 16, 62, 20)
	for _, at in { { -70, 95, 10 }, { 70, 95, -10 }, { -20, 112, 0 } } do
		if not rsProp("AdobeHouse", at[1], at[2], at[3] + 180) then
			local center = rs(at[1], at[2])
			local look = CFrame.new(center.X, floorY(center.X, center.Z), center.Z)
				* CFrame.Angles(0, math.rad(at[3]), 0)
			block("AdobeHouse", Vector3.new(14, 8, 12), look * CFrame.new(0, 4, 0), SANDSTONE).Material =
				Enum.Material.Sandstone
			block("AdobeRoof", Vector3.new(15, 0.8, 13), look * CFrame.new(0, 8.4, 0), SANDSTONE_DARK)
		end
	end
end

-- Oasis de Sal (alrededor del pueblo): rocas con escorpiones, el campamento
-- bandido con su torre de vigía y el escondite del cañón (los campos de sal y
-- las crestas del cañón son del Terrain).
local function buildRsOasis(clear: (Vector2) -> boolean)
	-- Rocas donde anidan los escorpiones.
	local rng = Random.new(5)
	for _, at in { { -110, 150 }, { -60, 250 }, { 60, 250 } } do
		for i = 0, 2 do
			local angle = i / 3 * 2 * math.pi + at[1]
			redRock(rs(at[1] + math.sin(angle) * 16, at[2] + math.cos(angle) * 16), rng)
		end
	end
	banditCamp(RS.BanditCamp, 250)
	-- Torre de vigía bandida (un hito).
	local tower = RS.WatchTower
	if not place("WatchTower", tower.X, tower.Z, 20) then
		for _, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			onFloor("TowerPost", Vector3.new(1.6, 32, 1.6), tower.X + corner[1] * 5, tower.Z + corner[2] * 5, TRUNK)
		end
		block(
			"TowerDeck",
			Vector3.new(13, 1, 13),
			CFrame.new(tower.X, floorY(tower.X, tower.Z) + 28, tower.Z),
			WOOD_BROWN
		)
	end
	-- Escondite de Rashid al fondo del cañón (las crestas son del Terrain).
	local hideout = RS.Hideout
	tent(hideout.X + 12, hideout.Z + 12, 225)
	crates(hideout.X - 8, hideout.Z + 10, 15)
	crates(hideout.X + 10, hideout.Z - 8, 50)
	-- Mojón del fin de la ruta del camello (encargo de la caravana de sal).
	milestone(-186, 36)
	-- Una palmera caída junto al cofre, lejos del pozo.
	local fallen = rs(60, -66)
	if not place("MossyLog", fallen.X, fallen.Z, 60, 0.8) then
		block(
			"FallenPalm",
			Vector3.new(1.6, 1.6, 12),
			CFrame.new(fallen.X, floorY(fallen.X, fallen.Z) + 0.8, fallen.Z) * CFrame.Angles(0, math.rad(60), 0),
			TRUNK
		)
	end
	scatter(RS, "SaltOasis", 36, 34, 41, clear, redRock)
end

-- Mar de Dunas: el oasis chico, los campamentos (dos en el rellano de la
-- meseta), mojones, el esqueleto de camello, el nido del Escorpión Rey en la
-- cima, la cortina de arena del recoveco y el cementerio del borde. Las
-- dunas, la meseta y las paredes del recoveco son del Terrain.
local function buildRsDunes(clear: (Vector2) -> boolean)
	pool(RS.SmallOasis, 17, 6)
	local small = World.Subareas.DuneSea.Campfire
	tent(small.X + 4, small.Z - 18, 190)
	for _, at in { { -350, -5 }, { -50, -195 }, { -320, -140 }, { -160, -330 } } do
		local center = rs(at[1] + 10, at[2] - 6)
		banditCamp(center, at[1] % 360)
	end
	for _, at in { { -330, -88 }, { -88, -160 }, { -330, 15 } } do
		milestone(at[1], at[2])
	end
	-- Esqueleto de camello (huesos, sin calaveras) junto al cofre.
	local bones = rs(-336, 44)
	place("Bones", bones.X, bones.Z, 30, 1.4)
	-- Nido del Escorpión Rey en la cima: anillo de rocas y huesos.
	local nest = RS.Nest
	local rng = Random.new(17)
	for i = 0, 11 do
		local angle = i / 12 * 2 * math.pi
		-- Hueco de entrada hacia el camino (noreste).
		if math.abs(math.atan2(math.sin(angle - 2.6), math.cos(angle - 2.6))) > 0.5 then
			redRock(nest + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 28, rng)
		end
	end
	for i, at in { { -8, -6 }, { 6, 4 }, { -2, 10 } } do
		place("Bones", nest.X + at[1], nest.Z + at[2], i * 80)
	end
	-- Cortina de arena que tapa el recoveco hasta encender las balizas.
	local curtain = rs(-346, -60)
	sandCurtain(curtain.X, curtain.Z, 24, "RouteBeacons", 90)
	-- Cementerio al borde de la ciudad: lápidas, sarcófagos de pie y un muro bajo.
	local yard = RS.Cemetery
	for i = 0, 7 do
		local at = yard + Vector3.new(-18 + (i % 4) * 12, 0, -8 + math.floor(i / 4) * 16)
		if not place("Gravestone", at.X, at.Z, (i * 13) % 30 - 15) then
			onFloor("Tomb", Vector3.new(3, 4, 1), at.X, at.Z, SANDSTONE, (i * 13) % 30)
		end
	end
	place("Sarcophagus", yard.X - 26, yard.Z + 14, 200)
	place("Sarcophagus", yard.X + 26, yard.Z + 16, 160)
	for _, side in { -1, 1 } do
		if not wallRow("SandWall", yard + Vector3.new(side * 34, 0, -6), 90, 36, 3.5) then
			onFloor("YardWall", Vector3.new(1.5, 3, 36), yard.X + side * 34, yard.Z - 6, SANDSTONE_DARK)
		end
	end
	-- Arcos rotos sobre la ruta.
	rsProp("SandArch", -178, -70, 35, 1.2)
	rsProp("SandArch", -10, -238, 80, 1.2)
	scatter(RS, "DuneSea", 40, 30, 53, clear, redRock)
end

-- Ciudad Enterrada, en el fondo de su hondonada: la avenida de columnas, la
-- plaza del obelisco gigante, los 4 obeliscos de la historia, los barrios, las
-- columnas del cofre, la sala sellada y la puerta de la Tumba contra el borde.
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
	-- Obelisco gigante en la plaza (el hito de la zona, se ve desde el pueblo).
	-- El modelo es más rechoncho que una aguja: se estira solo en alto (9 × 64).
	local giant = place("Obelisk", plaza.X, plaza.Z, 0, 1)
	if giant then
		local base = floorY(plaza.X, plaza.Z)
		local _, before = giant:GetBoundingBox()
		local stretch = Vector3.new(9 / before.X, 64 / before.Y, 9 / before.Z)
		for _, part in giant:GetDescendants() do
			if part:IsA("BasePart") then
				part.Size *= stretch
				part.Position = giant:GetPivot().Position + (part.Position - giant:GetPivot().Position) * stretch
			end
		end
		local box, size = giant:GetBoundingBox()
		giant:PivotTo(giant:GetPivot() + Vector3.new(0, base - (box.Position.Y - size.Y / 2), 0))
	else
		onFloor("GiantObelisk", Vector3.new(7, 64, 7), plaza.X, plaza.Z, SANDSTONE)
		local tip = onFloor("GiantObeliskTip", Vector3.new(7, 6, 7), plaza.X, plaza.Z, TURQUOISE)
		tip.CFrame += Vector3.new(0, 64, 0)
		tip.Material = Enum.Material.Neon
	end
	-- Los 4 obeliscos de la historia 3, un poco más afuera que su farol.
	for _, point in Quests.ById.CityUnderTheSand.Objectives[1].Points :: { Vector3 } do
		obelisk(point.X + (if point.X < plaza.X then -4 else 4), point.Z)
	end
	-- Barrios: dos casas en ruinas en cada uno (muros rotos en L y una columna caída).
	for q, quarter in RS.Quarters do
		for h = 0, 1 do
			local yaw = (q * 90 + h * 180) % 360
			local look = CFrame.new(quarter.X, 0, quarter.Z) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 16)
			local back, side = look * CFrame.new(0, 0, 9), look * CFrame.new(-10, 0, 0)
			if not wallRow("SandWall", back.Position, yaw, 20, 6) then
				onFloor("HouseWall", Vector3.new(20, 5, 1.5), back.X, back.Z, SANDSTONE_DARK, yaw)
			end
			wallRow("SandWall", side.Position, yaw + 90, 12, 5)
			local rubble = look * CFrame.new(8, 0, 2)
			column(rubble.X, rubble.Z, 8, true)
		end
	end
	-- Columnas del cofre: tres tocones cada vez más altos que se suben de un
	-- salto hasta la columna de 14 studs con el cofre arriba.
	for i, at in { { 280, -270, 14 }, { 285, -263, 10.5 }, { 290, -256, 7 }, { 295, -249, 3.5 } } do
		local point = rs(at[1], at[2])
		if not placeTall("SandColumn", point.X, point.Z, i * 40, at[3]) then
			onFloor("ChestColumn", Vector3.new(5, at[3], 5), point.X, point.Z, SANDSTONE)
		end
	end
	-- Sala sellada (cofre): tres muros en ruinas y la cortina que se abre al
	-- romper los sellos.
	local hall = rs(275, -348)
	ruinWall("SandWall", hall + Vector3.new(-11, 0, 0), 90, 22, WALL_HEIGHT)
	ruinWall("SandWall", hall + Vector3.new(11, 0, 0), 90, 22, WALL_HEIGHT)
	ruinWall("SandWall", hall + Vector3.new(0, 0, -11), 0, 24, WALL_HEIGHT)
	sandCurtain(hall.X, hall.Z + 11, 22, "BreakSeals")
	-- Puerta de la Tumba del Faraón Olvidado, en la grieta del norte: el
	-- portal generado (se atraviesa) con la puerta en el medio.
	local gate = RS.Gate
	local x, doorZ = gate.X, gate.Z
	local base = floorY(x, doorZ)
	local frame = place("TombGate", x, doorZ - 1, 0)
	if not frame then
		for _, dx in { -9, 9 } do
			block("DoorPost", Vector3.new(3.5, 18, 3.5), CFrame.new(x + dx, base + 9, doorZ), SANDSTONE)
		end
		block("DoorLintel", Vector3.new(22, 3.5, 3.5), CFrame.new(x, base + 19, doorZ), OLD_GOLD)
	end
	local door =
		block("DungeonDoor", Vector3.new(14, 16, 1), CFrame.new(x, base + 8, doorZ), Color3.fromRGB(70, 55, 45))
	door.Transparency = if frame then 1 else 0
	door:SetAttribute("Dungeon", "ForgottenTomb")
	CollectionService:AddTag(door, "DungeonDoor")
	ArenaService.DungeonDoors.ForgottenTomb = door
	for _, side in { -1, 1 } do
		place("JackalStatue", x + side * 16, doorZ + 10, 180 - side * 25)
	end
	local marker = block("PlaceMarker", Vector3.new(1, 6, 1), CFrame.new(x - 14, base + 3, doorZ + 22), SANDSTONE)
	marker.Transparency = 1
	marker.CanCollide = false
	marker:SetAttribute("Place", "ForgottenTombGate")
	marker:SetAttribute("Open", true)
	CollectionService:AddTag(marker, "CityPlace")
	-- Columnas caídas y escombros sueltos por los barrios.
	scatter(RS, "BuriedCity", 26, 26, 61, clear, function(at: Vector3, rand: Random)
		column(at.X, at.Z, rand:NextNumber(5, 10), rand:NextNumber() < 0.6)
	end)
end

local function buildRedSands()
	local lines = curvedPaths(RS, RS_PATHS)
	buildTerrain(RS, RS_LOOK, lines)
	buildSafetyWalls(RS, MESA)
	local clear = rsKeepOut(lines)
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
