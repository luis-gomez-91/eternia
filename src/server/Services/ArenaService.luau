--!strict
-- Mundo en caja gris armado en código (para que viva en Git) a partir de
-- Data/World: la geometría de cada subárea, su fogata (SpawnLocation, punto de
-- reaparición) y la ciudad provisoria con un portal por zona. Los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService; los mobs, MobService.
--
-- Claro del Molino (la subárea de prueba de la Fase 0). Plano (vista de
-- arriba, -Z es hacia el fondo):
--   z = -8      fogata y muñecos de práctica
--   z = -50     entrada a la subárea
--   z = -90     campamento de goblins (izquierda, cajas)
--   z = -125    campamento de arañas (derecha, pilares para cubrirse)
--   z = -170    manada de lobos (izquierda, campo abierto)
--   z = -235    arena del jefe (círculo con entrada al frente)
-- La ciudad provisoria queda detrás de la fogata, en z = 100.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Shared.Data.World)

local ArenaService = {}

local FLOOR_TOP = 0.1
local WALL_HEIGHT = 10

local GREY = Color3.fromRGB(150, 150, 155)
local DARK = Color3.fromRGB(105, 105, 112)
local LIGHT = Color3.fromRGB(185, 185, 190)
local ARENA = Color3.fromRGB(120, 100, 95)
local CITY = Color3.fromRGB(200, 190, 170)
-- Acento del Bosque Sombrío en los puntos de interés (GUIA-VISUAL.md, "Luz").
local SHADOWWOOD_ACCENT = Color3.fromRGB(140, 70, 200)

local BOSS_CENTER = Vector3.new(0, 0, -235)
local BOSS_RADIUS = 28

ArenaService.BossCenter = BOSS_CENTER
ArenaService.BossRadius = BOSS_RADIUS

-- Fogata de cada subárea, por Id (atributos "Zone" y "Subarea").
ArenaService.Campfires = {} :: { [string]: SpawnLocation }
-- Punto de aparición de la ciudad (atributo "Zone" = World.City).
ArenaService.CitySpawn = (nil :: any) :: SpawnLocation
-- Portales de la ciudad: la parte que se toca y la zona a la que lleva.
ArenaService.Portals = {} :: { [BasePart]: string }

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

local function buildCampfire(subarea: World.SubareaDef)
	local spawn = spawnPoint("Campfire", subarea.Campfire, Color3.fromRGB(90, 70, 55), subarea.Zone)
	spawn:SetAttribute("Subarea", subarea.Id)
	ArenaService.Campfires[subarea.Id] = spawn

	local center = subarea.Campfire + Vector3.new(3, 0, -3)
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

-- Ciudad provisoria (hasta la Ciudadela en caja gris, tarea 4): plaza, punto
-- de aparición y un portal por zona, un marco con el acento de la zona.
local function buildCity()
	local city = World.CityDef
	block("CityFloor", city.Size, CFrame.new(city.Center + Vector3.new(0, FLOOR_TOP - city.Size.Y / 2, 0)), CITY)
	ArenaService.CitySpawn = spawnPoint("CitySpawn", city.Spawn, LIGHT, World.City)
	for _, portal in city.Portals do
		local x, z = portal.Position.X, portal.Position.Z
		onFloor("PortalPost", Vector3.new(1.5, 12, 1.5), x - 5, z, DARK)
		onFloor("PortalPost", Vector3.new(1.5, 12, 1.5), x + 5, z, DARK)
		local top = block("PortalTop", Vector3.new(11.5, 1.5, 1.5), CFrame.new(x, FLOOR_TOP + 12.75, z), DARK)
		top.CanCollide = false
		local gate = block("Portal", Vector3.new(8.5, 11, 1), CFrame.new(x, FLOOR_TOP + 6, z), SHADOWWOOD_ACCENT)
		gate.Material = Enum.Material.Glass
		gate.Transparency = 0.4
		gate.CanCollide = false
		gate:SetAttribute("Zone", portal.Zone)
		ArenaService.Portals[gate] = portal.Zone
	end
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
		local build = BUILDERS[subarea.Id]
		if build then
			build()
		end
	end
	folder.Parent = workspace
end

return ArenaService
