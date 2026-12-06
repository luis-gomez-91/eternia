--!strict
-- Geometría de una partida de mazmorra (Data/Dungeons), armada desde su origen.
-- Una cueva (la Guarida) se escribe en Terrain con el relieve de
-- Dungeons.Column, con puertas de raíces, puntos de control y decorado
-- (Build.Cave). En fila (caja gris, la Tumba): el pasillo de la entrada y las salas en línea hacia -Z,
-- cada una con su piso y sus paredes, un muro con hueco entre sala y sala, la
-- reja del hueco (las salas con Gate) y el punto de control de su salida (las
-- salas con Checkpoint), apagado hasta que DungeonService lo prende. El cofre
-- personal y el portal de salida aparecen al final (Build.Finale).
--
-- Colores de la Guarida de Raíz Negra en caja gris: tierra y piedra del
-- templo, raíces negras con vetas moradas (el color de la zona) y antorchas
-- naranjas que marcan el camino (ficha de la mazmorra, "Ambiente").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local ZoneProps = require(script.Parent.Parent.ZoneProps)

local FLOOR_TOP = 0.1
local FLOOR_THICKNESS = 2
local WALL_HEIGHT = 14
local WALL_THICKNESS = 2
local DOORWAY = 14

local EARTH = Color3.fromRGB(85, 70, 60)
local STONE = Color3.fromRGB(110, 108, 100)
local ROOT_DARK = Color3.fromRGB(45, 30, 55)
local ROOT = Color3.fromRGB(140, 70, 200)
-- Tumba del Faraón: arenisca con vetas turquesa (el acento de las Arenas Rojas).
local SANDSTONE_FLOOR = Color3.fromRGB(176, 140, 96)
local SANDSTONE_WALL = Color3.fromRGB(150, 118, 84)
local SAND_DARK = Color3.fromRGB(96, 72, 52)
local TURQUOISE = Color3.fromRGB(60, 190, 180)

type Palette = { Floor: Color3, Wall: Color3, Beam: Color3, Vein: Color3 }
local PALETTES: { [string]: Palette } = {
	Roots = { Floor = EARTH, Wall = STONE, Beam = ROOT_DARK, Vein = ROOT },
	Sand = { Floor = SANDSTONE_FLOOR, Wall = SANDSTONE_WALL, Beam = SAND_DARK, Vein = TURQUOISE },
}
local TORCH = Color3.fromRGB(255, 150, 60)
local EMBER = Color3.fromRGB(120, 110, 100) -- punto de control apagado
local FIRE = Color3.fromRGB(255, 170, 70) -- punto de control prendido
local GOLD = Color3.fromRGB(230, 185, 70)
local PORTAL = Color3.fromRGB(200, 150, 255)

export type Door = {
	model: Model,
	collider: BasePart,
	roots: { BasePart },
	frame: CFrame, -- centro de la puerta sobre el suelo, -Z hacia adentro
	width: number,
	open: boolean,
}

export type Built = {
	folder: Folder,
	-- Cueva: puertas por Id, cofres de las salas con Chest (por índice) y el
	-- bloque de Terrain que se borra al terminar.
	doors: { [string]: Door },
	sideChests: { [number]: Vector3 },
	region: Region3?,
	entrance: SpawnLocation,
	-- Punto de control a la salida de cada sala que lo tiene, por índice de sala.
	checkpoints: { [number]: SpawnLocation },
	-- Reja de la salida de cada sala que la tiene, por índice de sala.
	gates: { [number]: BasePart },
	-- Centro de la última sala (cofre y portal de salida), sobre el suelo.
	finale: Vector3,
}

local Build = {}

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function neon(part: Part): Part
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- Tramo rectangular (pasillo o sala): piso y paredes de los costados, con
-- antorchas en las paredes cada 20 studs.
local function section(
	parent: Instance,
	origin: Vector3,
	startZ: number,
	length: number,
	width: number,
	palette: Palette
)
	local centerZ = startZ - length / 2
	block(
		parent,
		"Floor",
		Vector3.new(width, FLOOR_THICKNESS, length),
		CFrame.new(origin + Vector3.new(0, FLOOR_TOP - FLOOR_THICKNESS / 2, centerZ)),
		palette.Floor
	)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 + WALL_THICKNESS / 2)
		block(
			parent,
			"Wall",
			Vector3.new(WALL_THICKNESS, WALL_HEIGHT, length + WALL_THICKNESS * 2),
			CFrame.new(origin + Vector3.new(x, FLOOR_TOP + WALL_HEIGHT / 2, centerZ)),
			palette.Wall
		)
		for z = startZ - 10, startZ - length + 1, -20 do
			neon(
				block(
					parent,
					"Torch",
					Vector3.new(0.6, 1.2, 0.6),
					CFrame.new(origin + Vector3.new(x - side * 1.4, FLOOR_TOP + 7, z)),
					TORCH
				)
			)
		end
	end
end

-- Muro de lado a lado en `z`, con un hueco al centro (o cerrado, sin hueco).
local function crossWall(
	parent: Instance,
	origin: Vector3,
	z: number,
	width: number,
	palette: Palette,
	doorway: number?
)
	local gap = doorway or 0
	local side = (width - gap) / 2 + WALL_THICKNESS
	for _, sign in { -1, 1 } do
		local x = sign * (gap / 2 + side / 2)
		block(
			parent,
			"CrossWall",
			Vector3.new(side, WALL_HEIGHT, WALL_THICKNESS),
			CFrame.new(origin + Vector3.new(x, FLOOR_TOP + WALL_HEIGHT / 2, z)),
			palette.Wall
		)
	end
end

local function spawnPoint(parent: Instance, name: string, position: Vector3, color: Color3): SpawnLocation
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = name
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
	spawn.Anchored = true
	spawn.Neutral = false -- solo por RespawnLocation, no para el que entra al juego
	spawn.Duration = 0
	spawn.Color = color
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn:SetAttribute("Zone", Dungeons.Zone)
	spawn.Parent = parent
	for _, decal in spawn:GetChildren() do
		decal:Destroy()
	end
	return spawn
end

-- Arma la partida en `origin`, dentro de una carpeta nueva bajo `parent`.
-- Decorado de la Guarida de Raíz Negra (Meshy, ZoneProps): empalizada y botín
-- goblin en la primera sala, braseros que marcan el camino, cristales y pilares
-- de raíz, sacos de huevos en el nido y tótems. Sin los modelos en el place, no
-- se agrega nada (las salas siguen en caja gris).
type Ground = (point: Vector3) -> number -- altura del suelo bajo un punto (desde el origen)

local function flatGround(_point: Vector3): number
	return FLOOR_TOP
end

-- Pone un objeto de ZoneProps en (x, z) del marco de la sala, apoyado en el suelo.
local function putter(folder: Folder, origin: Vector3, frame: CFrame, ground: Ground)
	return function(name: string, x: number, z: number, yaw: number?, scale: number?): Model?
		local point = frame:PointToWorldSpace(Vector3.new(x, 0, z))
		local rotation = (frame - frame.Position) * CFrame.Angles(0, math.rad(yaw or 0), 0)
		local cframe = CFrame.new(origin + Vector3.new(point.X, ground(point), point.Z)) * rotation
		return ZoneProps.Place(name, cframe, folder, scale)
	end
end

local function dress(folder: Folder, origin: Vector3, placed: Dungeons.PlacedRoom, ground: Ground)
	local room = placed.Room
	local half = room.Width / 2
	local put = putter(folder, origin, placed.Frame, ground)
	-- Braseros a los lados de la entrada de cada sala y cristales en las paredes
	-- (en el puente, al borde de la franja: a los lados está el foso).
	local edge = if room.Bridge then room.Bridge / 2 - 1.5 else half - 3
	for _, side in { -1, 1 } do
		put("Brazier", side * edge, room.Length / 2 - 6, 0)
		if not room.Bridge then
			put("Crystals", side * (half - 2.5), -room.Length / 6, side * 90)
		end
	end
	local id = room.Id
	if id == "Palisade" then
		for _, side in { -1, 1 } do
			put("Palisade", side * (half - 5), 14, side * 90, 1.3)
			put("Palisade", side * (half - 5), -14, side * 90, 1.3)
			put("LootCrates", side * (half - 4), -room.Length / 2 + 6, side * 30)
		end
		-- A un costado de la salida (al centro tapaba el paso).
		put("GoblinTotem", -14, -room.Length / 2 + 5, 0)
	elseif id == "RootTunnel" or id == "StatueGallery" then
		-- Arco de raíces en la salida de la sala.
		put("RootGate", 0, -room.Length / 2 + 1, 0, 0.7)
	elseif id == "HuntingGround" then
		put("GoblinTotem", -half + 5, 12, 90)
		put("GoblinTotem", half - 5, -12, -90)
		put("RootPillar", 0, 6, 0, 0.55)
	elseif id == "Kennel" then
		put("GoblinTotem", -half + 4, room.Length / 2 - 10, 90)
		put("LootCrates", half - 4, -room.Length / 2 + 6, -60)
		put("Palisade", -half + 4, -8, 90, 1.1)
	elseif id == "Hoard" then
		put("LootCrates", -8, -8, 20, 1.2)
		put("LootCrates", 9, -6, -35)
		put("GoblinTotem", 0, -half + 5, 0)
		put("Palisade", -half + 5, 4, 70, 1.1)
	elseif id == "NestBridge" or id == "NestChamber" then
		local nest = if room.Bridge then room.Bridge / 2 + 4 else half - 5
		for _, side in { -1, 1 } do
			put("EggSacs", side * nest, 10, side * 40)
			put("EggSacs", side * (nest - 1), -10, side * 80)
			-- Telarañas colgando de las paredes del nido.
			put("Cobweb", side * (half - 1.5), 0, -side * 90, 1.2)
			put("Cobweb", side * (half - 1.5), room.Length / 4, -side * 90, 1)
		end
		if id == "NestChamber" then
			put("RootPillar", -12, 0, 0, 0.55)
			put("RootPillar", 12, 0, 0, 0.55)
		end
	elseif id == "Throne" then
		for _, side in { -1, 1 } do
			put("GoblinTotem", side * (half - 6), room.Length / 2 - 10, side * 90)
			-- En las esquinas del fondo: donde salen las Raíces vivas de Krag (a
			-- 24 studs a los lados) no puede haber nada, o aparecen encima.
			put("RootPillar", side * (half - 5), -room.Length / 2 + 6, 0, 0.55)
		end
	end
end

-- Decorado de la Tumba del Faraón Olvidado (ZoneProps, generados en Studio):
-- pilares a los lados de cada sala, chacales de piedra en las entradas de las
-- salas de los jefes, sarcófagos de pie en la galería y obeliscos en el santuario.
-- Sin los modelos en el place, no se agrega nada.
local function dressTomb(folder: Folder, origin: Vector3, placed: Dungeons.PlacedRoom)
	local room = placed.Room
	local half = room.Width / 2
	local put = putter(folder, origin, placed.Frame, flatGround)
	-- Pilares de 6 studs de base: solo en salas de 40 o más de ancho, para no
	-- estrechar la pelea (el Salón de arena movediza mide 30).
	if room.Width >= 40 then
		for _, side in { -1, 1 } do
			put("TombPillar", side * (half - 5), room.Length / 5, 0, 0.75)
			put("TombPillar", side * (half - 5), -room.Length / 5, 0, 0.75)
		end
	end
	local id = room.Id
	if id == "SandVestibule" or id == "GuardianHall" or id == "AnkhSanctum" or id == "EternalSunChamber" then
		-- Chacales a la entrada de la sala, mirando hacia quien entra (+Z).
		for _, side in { -1, 1 } do
			put("JackalStatue", side * (half - 9), room.Length / 2 - 7, 180 - side * 20)
		end
	end
	if id == "SarcophagusGallery" then
		for _, side in { -1, 1 } do
			for _, z in { -14, 0, 14 } do
				put("Sarcophagus", side * (half - 3), z, side * -90 + 180)
			end
		end
	end
	if id == "CanopeChamber" then
		put("Obelisk", 0, -room.Length / 2 + 5, 0, 0.9)
	end
	if id == "AnkhSanctum" or id == "EternalSunChamber" then
		for _, side in { -1, 1 } do
			put("Obelisk", side * (half - 10), -room.Length / 3, 0, 0.9)
		end
	end
end

local buildCave: (def: Dungeons.DungeonDef, origin: Vector3, parent: Instance) -> Built

function Build.Run(def: Dungeons.DungeonDef, origin: Vector3, parent: Instance): Built
	if def.Cave then
		return buildCave(def, origin, parent)
	end
	local folder = Instance.new("Folder")
	folder.Name = `Dungeon_{def.Id}`
	local palette = PALETTES[def.Theme]
	local firstWidth = def.Rooms[1].Width
	section(folder, origin, 0, def.EntranceLength, firstWidth, palette)
	crossWall(folder, origin, WALL_THICKNESS / 2, firstWidth, palette) -- fondo de la entrada
	local entrance = spawnPoint(folder, "Entrance", origin + Vector3.new(0, 0, -8), STONE)

	local checkpoints: { [number]: SpawnLocation } = {}
	local gates: { [number]: BasePart } = {}
	local layout = Dungeons.Layout(def)
	for _, placed in layout do
		local room = placed.Room
		local center = placed.Frame.Position.Z
		local startZ, endZ = center + room.Length / 2, center - room.Length / 2
		section(folder, origin, startZ, room.Length, room.Width, palette)
		-- Raíces negras con vetas moradas cruzando el techo de la sala.
		local root = block(
			folder,
			"Root",
			Vector3.new(room.Width, 1.5, 1.5),
			CFrame.new(origin + Vector3.new(0, FLOOR_TOP + WALL_HEIGHT - 1, center)),
			palette.Beam
		)
		root.CanCollide = false
		neon(
			block(
				folder,
				"RootVein",
				Vector3.new(room.Width * 0.6, 0.3, 0.3),
				root.CFrame * CFrame.new(0, -0.8, 0),
				palette.Vein
			)
		)
		if def.Theme == "Roots" then
			dress(folder, origin, placed, flatGround)
		elseif def.Theme == "Sand" then
			dressTomb(folder, origin, placed)
		end
		local last = placed.Index == #layout
		-- Muro de la salida: con hueco hacia la sala siguiente, o cerrado al final.
		local nextWidth = if last then room.Width else math.max(room.Width, def.Rooms[placed.Index + 1].Width)
		crossWall(folder, origin, endZ, nextWidth, palette, if last then nil else DOORWAY)
		if room.Gate and not last then
			local gate = block(
				folder,
				"Gate",
				Vector3.new(DOORWAY, WALL_HEIGHT, 1),
				CFrame.new(origin + Vector3.new(0, FLOOR_TOP + WALL_HEIGHT / 2, endZ)),
				palette.Beam
			)
			gate.Transparency = 0.15
			gates[placed.Index] = gate
		end
		if room.Checkpoint and not last then
			local spawn = spawnPoint(folder, "Checkpoint", origin + Vector3.new(0, 0, endZ - 8), EMBER)
			checkpoints[placed.Index] = spawn
		end
	end
	folder.Parent = parent
	local final = layout[#layout]
	return {
		folder = folder,
		doors = {},
		sideChests = {},
		region = nil,
		entrance = entrance,
		checkpoints = checkpoints,
		gates = gates,
		finale = origin + Vector3.new(0, FLOOR_TOP, final.Frame.Position.Z),
	}
end

-- Cueva (la Guarida) ----------------------------------------------------------------

local VOXEL = 4
local SHELL = 12 -- grosor de la roca alrededor de la cueva
local CAVE_ROCK = Enum.Material.Slate -- paredes y techo (la roca de los riscos del Bosque)
local CAVE_FLOOR = Enum.Material.Ground -- tierra (los caminos del Bosque)
local CAVE_MUD = Enum.Material.Mud
local CAVE_STONE = Enum.Material.Rock -- piso del templo (galería y trono)
local MUD = Color3.fromRGB(58, 44, 52) -- barro oscuro, con el morado de la zona
local CRYSTAL = Color3.fromRGB(170, 90, 255)
local ROOTS_TEMPLE: { [string]: boolean } = { StatueGallery = true, Throne = true }

-- Material del suelo en (u, v): tierra con manchas de barro, piedra del templo
-- en la galería y el trono, y barro en el fondo del foso.
local function floorMaterial(def: Dungeons.DungeonDef, column: Dungeons.Column, u: number, v: number): Enum.Material
	if column.Pit then
		return CAVE_MUD
	end
	local room = column.Room and def.Rooms[column.Room]
	if room and ROOTS_TEMPLE[room.Id] then
		return CAVE_STONE
	end
	return if math.noise(u / 22, v / 22, 4.4) > 0.22 then CAVE_MUD else CAVE_FLOOR
end

-- Escribe la cueva en Terrain: roca alrededor (SHELL studs), suelo y techo
-- de cada columna según Dungeons.Column, por partes. Devuelve el bloque
-- escrito (para borrarlo al terminar la partida).
local function writeCave(def: Dungeons.DungeonDef, origin: Vector3): Region3
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(CAVE_MUD, MUD)
	local min, max, low, high = Dungeons.Bounds(def, SHELL)
	local u0 = math.floor(min.X / VOXEL) * VOXEL
	local v0 = math.floor(min.Y / VOXEL) * VOXEL
	local y0 = math.floor((low - SHELL) / VOXEL) * VOXEL
	local columns = math.ceil((max.X - u0) / VOXEL)
	local rows = math.ceil((max.Y - v0) / VOXEL)
	local layers = math.ceil((high + SHELL - y0) / VOXEL)
	local chunk = 32
	for cx = 0, columns - 1, chunk do
		for cz = 0, rows - 1, chunk do
			local nx, nz = math.min(chunk, columns - cx), math.min(chunk, rows - cz)
			local materials, occupancy = {}, {}
			for i = 1, nx do
				materials[i], occupancy[i] = {}, {}
				for j = 1, layers do
					materials[i][j], occupancy[i][j] = {}, {}
				end
				local u = u0 + (cx + i - 0.5) * VOXEL
				for k = 1, nz do
					local v = v0 + (cz + k - 0.5) * VOXEL
					local column = Dungeons.Column(def, u, v)
					local floorMat = floorMaterial(def, column, u, v)
					for j = 1, layers do
						local bottom = y0 + (j - 1) * VOXEL
						local material, fill = Enum.Material.Air, 0
						if column.Inside then
							-- Lo sólido del voxel: lo que queda bajo el suelo y sobre el techo.
							local solid = math.clamp(column.Floor - bottom, 0, VOXEL)
								+ math.clamp(bottom + VOXEL - column.Ceiling, 0, VOXEL)
							if solid > 0 then
								fill = math.min(1, solid / VOXEL)
								material = if bottom + VOXEL > column.Floor - VOXEL and bottom < column.Floor
									then floorMat
									else CAVE_ROCK
							end
						elseif column.Distance < SHELL and bottom + VOXEL > column.Floor - SHELL then
							-- Pared, hasta arriba del bloque (si termina junto al techo, quedan
							-- agujeros al cielo): más llena cuanto más lejos de la cueva.
							material = CAVE_ROCK
							fill = math.clamp(0.5 + column.Distance / VOXEL, 0.35, 1)
						end
						materials[i][j][k] = material
						occupancy[i][j][k] = fill
					end
				end
			end
			local corner = origin + Vector3.new(u0 + cx * VOXEL, y0, v0 + cz * VOXEL)
			local region = Region3.new(corner, corner + Vector3.new(nx, layers, nz) * VOXEL)
			terrain:WriteVoxels(region, VOXEL, materials, occupancy)
			task.wait()
		end
	end
	local corner = origin + Vector3.new(u0, y0, v0)
	return Region3.new(corner, corner + Vector3.new(columns, layers, rows) * VOXEL)
end

local function addLight(model: Model?, color: Color3, range: number, brightness: number)
	if not model then
		return
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if part and not part:FindFirstChildWhichIsA("Light") then
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = range
		glow.Brightness = brightness
		glow.Shadows = false
		glow.Parent = part
	end
end

-- Raíz que cruza: un cilindro oscuro de `a` a `b` con una veta morada.
local function rootBeam(parent: Instance, a: Vector3, b: Vector3, thickness: number)
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	local root = block(parent, "Root", Vector3.new(length, thickness, thickness), frame, ROOT_DARK)
	root.Shape = Enum.PartType.Cylinder
	root.Material = Enum.Material.Wood
	root.CanCollide = false
	root.CanQuery = false
	root.CastShadow = false
	local vein = neon(
		block(
			parent,
			"RootVein",
			Vector3.new(length * 0.7, 0.25, 0.25),
			frame * CFrame.new(0, thickness * 0.45, 0),
			ROOT
		)
	)
	vein.Transparency = 0.2
end

-- Puerta de raíces de lado a lado de un túnel: una caja invisible que tapa
-- el paso y raíces que suben del suelo (se hunden al abrirse).
local function buildDoor(parent: Instance, frame: CFrame, width: number): Door
	local model = Instance.new("Model")
	model.Name = "RootDoor"
	local span = width + 10 -- entra en la roca a los dos lados
	local collider = block(model, "Collider", Vector3.new(span, 22, 3), frame * CFrame.new(0, 11, 0), ROOT_DARK)
	collider.Transparency = 1
	collider.CanCollide = false
	local roots: { BasePart } = {}
	local count = math.ceil(span / 2.6)
	for i = 0, count - 1 do
		local x = -span / 2 + (i + 0.5) * span / count
		local lean = math.rad(((i % 3) - 1) * 6)
		local height = 15 + (i % 2) * 4
		local part = block(
			model,
			"DoorRoot",
			Vector3.new(height, 2.4, 2.4),
			frame * CFrame.new(x, height / 2 - 1, (i % 2) * 0.8 - 0.4) * CFrame.Angles(0, 0, math.rad(90) + lean),
			ROOT_DARK
		)
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Wood
		part.CanCollide = false
		part.CanQuery = false
		table.insert(roots, part)
		if i % 2 == 0 then
			local vein = neon(
				block(
					model,
					"DoorVein",
					Vector3.new(0.3, height * 0.7, 0.3),
					part.CFrame * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.new(0, 0, -1.2),
					ROOT
				)
			)
			table.insert(roots, vein)
		end
	end
	model.Parent = parent
	local door: Door = { model = model, collider = collider, roots = roots, frame = frame, width = width, open = true }
	for _, part in roots do
		part:SetAttribute("Up", part.CFrame)
		part.CFrame = part.CFrame - Vector3.new(0, 24, 0)
		part.Transparency = 1
	end
	return door
end

-- Abre o cierra una puerta de la cueva: las raíces suben o se hunden.
function Build.SetDoor(door: Door, open: boolean)
	if door.open == open then
		return
	end
	door.open = open
	door.collider.CanCollide = not open
	for _, part in door.roots do
		local up = part:GetAttribute("Up") :: CFrame
		local goal = if open then up - Vector3.new(0, 24, 0) else up
		if not open then
			part.Transparency = if part.Material == Enum.Material.Neon then 0.2 else 0
		end
		local tween = TweenService:Create(part, TweenInfo.new(if open then 1.6 else 0.6), { CFrame = goal })
		tween:Play()
		if open then
			tween.Completed:Once(function()
				if door.open then
					part.Transparency = 1
				end
			end)
		end
	end
end

-- Decorado de los túneles: arcos de raíz cada tanto y braseros con luz.
local function dressTunnel(folder: Folder, origin: Vector3, tunnel: Dungeons.TunnelDef, ground: Ground, index: number)
	local walked = 0
	for i = 2, #tunnel.Points do
		local a, b = tunnel.Points[i - 1], tunnel.Points[i]
		local flatA, flatB = Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z)
		local length = (flatB - flatA).Magnitude
		local direction = (flatB - flatA).Unit
		local d = 14 - walked % 28
		while d < length do
			local point = flatA + direction * d
			local frame = CFrame.lookAt(point, point + direction)
			local put = putter(folder, origin, frame, ground)
			if (walked + d) // 28 % 2 == index % 2 or tunnel.Width < 12 then
				put("RootGate", 0, 0, 0, tunnel.Width / 20)
			else
				local side = if (walked + d) // 28 % 4 < 2 then 1 else -1
				addLight(put("Brazier", side * (tunnel.Width / 2 - 1.5), 0, 0, 0.8), TORCH, 20, 1.1)
			end
			d += 28
		end
		walked += length
	end
end

-- Raíces que cruzan el techo de una sala de pared a pared.
local function ceilingRoots(folder: Folder, origin: Vector3, placed: Dungeons.PlacedRoom, def: Dungeons.DungeonDef)
	local room = placed.Room
	local cave = def.Cave :: Dungeons.CaveDef
	local height = (room.Ceiling or cave.Ceiling) - 5
	local count = if room.Length > 60 then 3 else 2
	for i = 1, count do
		local z = room.Length * (i / (count + 1) - 0.5)
		local skew = (i % 2 * 2 - 1) * room.Length * 0.12
		local a = placed.Frame:PointToWorldSpace(Vector3.new(-room.Width / 2 - 2, height * 0.55, z - skew))
		local mid = placed.Frame:PointToWorldSpace(Vector3.new(0, height, z))
		local b = placed.Frame:PointToWorldSpace(Vector3.new(room.Width / 2 + 2, height * 0.65, z + skew))
		rootBeam(folder, origin + a, origin + mid, 2.6)
		rootBeam(folder, origin + mid, origin + b, 2.2)
	end
end

buildCave = function(def: Dungeons.DungeonDef, origin: Vector3, parent: Instance): Built
	local cave = def.Cave :: Dungeons.CaveDef
	local folder = Instance.new("Folder")
	folder.Name = `Dungeon_{def.Id}`
	local region = writeCave(def, origin)
	local function ground(point: Vector3): number
		return Dungeons.Column(def, point.X, point.Z).Floor
	end
	local function onGround(point: Vector3): Vector3
		return origin + Vector3.new(point.X, ground(point), point.Z)
	end

	local entrance = spawnPoint(folder, "Entrance", onGround(cave.Entrance), STONE)
	local checkpoints: { [number]: SpawnLocation } = {}
	local sideChests: { [number]: Vector3 } = {}
	for index, placed in Dungeons.Layout(def) do
		local room = placed.Room
		local spot = cave.Checkpoints[room.Id]
		if room.Checkpoint and spot then
			checkpoints[index] = spawnPoint(folder, "Checkpoint", onGround(spot), EMBER)
		end
		if room.Chest then
			sideChests[index] = onGround(placed.Frame.Position)
		end
		dress(folder, origin, placed, ground)
		if room.Boss then
			-- Más luz en las recámaras: cristales (se atraviesan) junto a las paredes.
			local put = putter(folder, origin, placed.Frame, ground)
			for _, side in { -1, 1 } do
				for _, z in { room.Length / 4, -room.Length / 3 } do
					addLight(put("Crystals", side * (room.Width / 2 - 2), z, side * 90, 1.3), CRYSTAL, 28, 1.3)
				end
			end
		else
			ceilingRoots(folder, origin, placed, def)
		end
	end
	for index, tunnel in cave.Tunnels do
		dressTunnel(folder, origin, tunnel, ground, index)
	end
	for _, hall in cave.Halls do
		local put = putter(folder, origin, CFrame.new(hall.At), ground)
		put("RootPillar", 0, -6, 0, 0.9)
		for i = 0, 3 do
			local angle = math.rad(i * 90 + 45)
			local r = hall.Width / 2 - 9
			addLight(put("Brazier", math.sin(angle) * r, math.cos(angle) * r, 0), TORCH, 26, 1.3)
		end
		for i = 0, 5 do
			local angle = math.rad(i * 60 + 30)
			local r = hall.Width / 2 - 4
			addLight(put("Crystals", math.sin(angle) * r, math.cos(angle) * r, i * 60 + 30), CRYSTAL, 16, 0.9)
		end
		ceilingRoots(
			folder,
			origin,
			{
				Room = { Id = hall.Id, Width = hall.Width, Length = hall.Width, Spawns = {}, Ceiling = hall.Ceiling },
				Index = 0,
				Frame = CFrame.new(hall.At),
			} :: any,
			def
		)
	end
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			if model.Name == "Brazier" then
				addLight(model, TORCH, 26, 1.3)
			elseif model.Name == "Crystals" then
				addLight(model, CRYSTAL, 14, 0.8)
			end
		end
	end

	local doors: { [string]: Door } = {}
	for _, doorDef in cave.Doors do
		local point = Vector3.new(doorDef.At.X, 0, doorDef.At.Z)
		local frame = CFrame.new(onGround(point)) * CFrame.Angles(0, math.rad(doorDef.Yaw), 0)
		doors[doorDef.Id] = buildDoor(folder, frame, doorDef.Width)
	end
	folder.Parent = parent
	local final = Dungeons.Layout(def)[#def.Rooms]
	return {
		folder = folder,
		doors = doors,
		sideChests = sideChests,
		region = region,
		entrance = entrance,
		checkpoints = checkpoints,
		gates = {},
		finale = onGround(final.Frame.Position),
	}
end

-- Borra la partida: su carpeta y, en una cueva, su Terrain.
function Build.Destroy(built: Built)
	built.folder:Destroy()
	local region = built.region
	if region then
		workspace.Terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
	end
end

-- Cofre de una sala opcional en `at` (sobre el suelo): devuelve la tapa.
function Build.SideChest(built: Built, at: Vector3): BasePart
	local chest = block(
		built.folder,
		"SideChestBase",
		Vector3.new(3.4, 2, 2.2),
		CFrame.new(at + Vector3.new(0, 1, 0)),
		Color3.fromRGB(110, 75, 45)
	)
	return block(built.folder, "SideChestLid", Vector3.new(3.6, 0.7, 2.4), chest.CFrame * CFrame.new(0, 1.35, 0), GOLD)
end

-- Prende un punto de control: la fogata de raíz donde se reaparece.
function Build.Light(spawn: SpawnLocation)
	spawn.Color = FIRE
	-- Al costado: el que reaparece queda en el centro.
	local at = CFrame.new(spawn.Position + Vector3.new(5.5, 1.7, 0))
	local flame = neon(block(spawn, "Flame", Vector3.new(1.6, 2.4, 1.6), at, FIRE))
	local light = Instance.new("PointLight")
	light.Color = FIRE
	light.Range = 16
	light.Brightness = 1.5
	light.Parent = flame
end

-- Abre una reja (la sala quedó limpia).
function Build.Open(gate: BasePart)
	gate.CanCollide = false
	gate.Transparency = 1
end

-- Cofre personal y portal de salida en el centro de la última sala. Devuelve
-- la tapa del cofre (donde va el prompt) y la parte del portal que se toca.
function Build.Finale(built: Built): (BasePart, BasePart)
	local at = built.finale
	local chest = block(
		built.folder,
		"ChestBase",
		Vector3.new(4, 2.4, 2.6),
		CFrame.new(at + Vector3.new(-6, 1.2, 0)),
		Color3.fromRGB(110, 75, 45)
	)
	local lid = block(built.folder, "ChestLid", Vector3.new(4.2, 0.8, 2.8), chest.CFrame * CFrame.new(0, 1.6, 0), GOLD)
	local portal =
		block(built.folder, "ExitPortal", Vector3.new(8, 10, 1), CFrame.new(at + Vector3.new(8, 5.1, -6)), PORTAL)
	portal.Material = Enum.Material.Neon
	portal.Transparency = 0.3
	portal.CanCollide = false
	return lid, portal
end

return Build
