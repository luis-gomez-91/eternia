--!strict
-- Geometría de una partida de mazmorra (Data/Dungeons), armada desde su origen:
-- la cueva escrita en Terrain con el relieve de Dungeons.Column, sus puertas,
-- los puntos de control (apagados hasta que DungeonService los prende) y el
-- decorado. El cofre personal y el portal de salida aparecen al final
-- (Build.Finale). Cada tema tiene su aspecto (fichas de las mazmorras,
-- "Ambiente"):
--   * Roots (Guarida de Raíz Negra): roca Slate, tierra y barro, raíces negras
--     con vetas moradas (el color del Bosque), puertas de raíces y braseros.
--   * Sand (Tumba del Faraón Olvidado): muros y techo de ladrillo de arenisca
--     (Brick), suelo de losas (Pavement, el de la Ciudad Enterrada) con arena
--     junto a las paredes, mármol (Asphalt claro) en el santuario y la cámara del sol,
--     escalones tallados, puertas de losa y acentos turquesa (el de las Arenas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local ZoneProps = require(script.Parent.Parent.ZoneProps)

local STONE = Color3.fromRGB(110, 108, 100)
local ROOT_DARK = Color3.fromRGB(45, 30, 55)
local ROOT = Color3.fromRGB(140, 70, 200)
local SANDSTONE = Color3.fromRGB(196, 158, 108)
local SANDSTONE_DARK = Color3.fromRGB(150, 112, 76)
local TURQUOISE = Color3.fromRGB(60, 190, 180)
local TORCH = Color3.fromRGB(255, 150, 60)
local EMBER = Color3.fromRGB(120, 110, 100) -- punto de control apagado
local FIRE = Color3.fromRGB(255, 170, 70) -- punto de control prendido
local GOLD = Color3.fromRGB(230, 185, 70)
local PORTAL = Color3.fromRGB(200, 150, 255)
local SUN = Color3.fromRGB(255, 214, 120)

export type Door = {
	model: Model,
	collider: BasePart,
	parts: { BasePart }, -- lo que sube al cerrarse (raíces o la losa)
	frame: CFrame, -- centro de la puerta sobre el suelo, -Z hacia adentro
	width: number,
	open: boolean,
}

export type Built = {
	folder: Folder,
	-- Puertas por Id, cofres de las salas con Chest (por índice) y el bloque de
	-- Terrain que se borra al terminar.
	doors: { [string]: Door },
	sideChests: { [number]: Vector3 },
	region: Region3,
	entrance: SpawnLocation,
	-- Punto de control de cada sala que lo prende, por índice de sala.
	checkpoints: { [number]: SpawnLocation },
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

type Ground = (point: Vector3) -> number -- altura del suelo bajo un punto (desde el origen)

-- Pone un objeto de ZoneProps en (x, z) del marco de la sala, apoyado en el suelo.
local function putter(folder: Folder, origin: Vector3, frame: CFrame, ground: Ground)
	return function(name: string, x: number, z: number, yaw: number?, scale: number?): Model?
		local point = frame:PointToWorldSpace(Vector3.new(x, 0, z))
		local rotation = (frame - frame.Position) * CFrame.Angles(0, math.rad(yaw or 0), 0)
		local cframe = CFrame.new(origin + Vector3.new(point.X, ground(point), point.Z)) * rotation
		return ZoneProps.Place(name, cframe, folder, scale)
	end
end

-- Decorado de la Guarida de Raíz Negra (Meshy, ZoneProps): empalizada y botín
-- goblin en la primera sala, braseros que marcan el camino, cristales y pilares
-- de raíz, sacos de huevos en el nido y tótems. Sin los modelos en el place, no
-- se agrega nada.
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

-- Terrain -----------------------------------------------------------------------

local VOXEL = 4
local SHELL = 12 -- grosor de la roca alrededor de la cueva
local CAVE_ROCK = Enum.Material.Slate -- paredes y techo (la roca de los riscos del Bosque)
local CAVE_FLOOR = Enum.Material.Ground -- tierra (los caminos del Bosque)
local CAVE_MUD = Enum.Material.Mud
local CAVE_STONE = Enum.Material.Rock -- piso del templo (galería y trono)
local MUD = Color3.fromRGB(58, 44, 52) -- barro oscuro, con el morado de la zona
local CRYSTAL = Color3.fromRGB(170, 90, 255)
local ROOTS_TEMPLE: { [string]: boolean } = { StatueGallery = true, Throne = true }
-- La Tumba: Brick y Asphalt no los usa nadie más (Terrain tiene un color por
-- material para todo el place; Asphalt, liso, hace de mármol, que Terrain no
-- tiene); Pavement y Sand son los de la Ciudad Enterrada.
local TOMB_WALL = Enum.Material.Brick
local TOMB_FLOOR = Enum.Material.Pavement
local TOMB_SAND = Enum.Material.Sand
local TOMB_MARBLE = Enum.Material.Asphalt
local TOMB_MARBLE_ROOMS: { [string]: boolean } = { AnkhSanctum = true, EternalSunChamber = true }
local BRICK = Color3.fromRGB(178, 134, 92)
local MARBLE = Color3.fromRGB(226, 214, 190)
local STEP_SINK = 3.5 -- el Terrain bajo los escalones queda más abajo (si no, el voxel asoma)

local function rockMaterial(def: Dungeons.DungeonDef): Enum.Material
	return if def.Theme == "Sand" then TOMB_WALL else CAVE_ROCK
end

-- Material del suelo en (u, v). Guarida: tierra con manchas de barro, piedra
-- del templo en la galería y el trono, y barro en el fondo del foso. Tumba:
-- losas, arena donde se amontona y mármol en el santuario y la cámara del sol.
local function floorMaterial(def: Dungeons.DungeonDef, column: Dungeons.Column, u: number, v: number): Enum.Material
	local room = column.Room and def.Rooms[column.Room]
	if def.Theme == "Sand" then
		if column.Drift > 0.4 then
			return TOMB_SAND
		end
		return if room and TOMB_MARBLE_ROOMS[room.Id] then TOMB_MARBLE else TOMB_FLOOR
	end
	if column.Pit then
		return CAVE_MUD
	end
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
	if def.Theme == "Sand" then
		terrain:SetMaterialColor(TOMB_WALL, BRICK)
		terrain:SetMaterialColor(TOMB_MARBLE, MARBLE)
	else
		terrain:SetMaterialColor(CAVE_MUD, MUD)
	end
	local rock = rockMaterial(def)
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
					local floor = if column.Stair then column.Floor - STEP_SINK else column.Floor
					for j = 1, layers do
						local bottom = y0 + (j - 1) * VOXEL
						local material, fill = Enum.Material.Air, 0
						if column.Inside then
							-- Lo sólido del voxel: lo que queda bajo el suelo y sobre el techo.
							local solid = math.clamp(floor - bottom, 0, VOXEL)
								+ math.clamp(bottom + VOXEL - column.Ceiling, 0, VOXEL)
							if solid > 0 then
								fill = math.min(1, solid / VOXEL)
								material = if bottom + VOXEL > floor - VOXEL and bottom < floor then floorMat else rock
							end
						elseif column.Distance < SHELL and bottom + VOXEL > column.Floor - SHELL then
							-- Pared, hasta arriba del bloque (si termina junto al techo, quedan
							-- agujeros al cielo): más llena cuanto más lejos de la cueva, o
							-- llena del todo en la tumba (muros rectos, no en declive).
							material = rock
							fill = if def.Theme == "Sand" then 1 else math.clamp(0.5 + column.Distance / VOXEL, 0.35, 1)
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

-- Escalones tallados de los túneles de la tumba (Dungeons.Steps).
local function buildSteps(folder: Folder, origin: Vector3, def: Dungeons.DungeonDef)
	for _, step in Dungeons.Steps(def) do
		local height = math.abs(step.Rise) + 2
		local center = origin + step.At - Vector3.new(0, height / 2, 0)
		local part = block(
			folder,
			"Step",
			Vector3.new(step.Width + 2, height, step.Run + 0.05),
			CFrame.lookAt(center, center + step.Direction),
			SANDSTONE
		)
		part.Material = Enum.Material.Sandstone
	end
end

-- Puertas ---------------------------------------------------------------------

-- Puerta de raíces de lado a lado de un túnel: raíces que suben del suelo.
local function rootDoor(model: Model, frame: CFrame, span: number): { BasePart }
	local parts: { BasePart } = {}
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
		table.insert(parts, part)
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
			table.insert(parts, vein)
		end
	end
	return parts
end

-- Losa de arenisca que sube del suelo, con un ankh turquesa tallado.
local function slabDoor(model: Model, frame: CFrame, span: number): { BasePart }
	local slab = block(model, "DoorSlab", Vector3.new(span, 20, 2.4), frame * CFrame.new(0, 9, 0), SANDSTONE_DARK)
	slab.Material = Enum.Material.Sandstone
	slab.CanCollide = false
	slab.CanQuery = false
	local parts: { BasePart } = { slab }
	for _, shape in
		{
			{ Vector3.new(0.5, 6, 0.3), Vector3.new(0, 7, 0) },
			{ Vector3.new(4, 0.5, 0.3), Vector3.new(0, 9.5, 0) },
			{ Vector3.new(2.6, 2.6, 0.3), Vector3.new(0, 11.8, 0) },
		}
	do
		local glyph =
			neon(block(model, "DoorGlyph", shape[1], frame * CFrame.new(shape[2] + Vector3.new(0, 0, 1.3)), TURQUOISE))
		if shape[1].X == shape[1].Y then
			glyph.Shape = Enum.PartType.Cylinder
			glyph.Size = Vector3.new(0.3, 2.6, 2.6)
			glyph.CFrame = glyph.CFrame * CFrame.Angles(0, math.rad(90), 0)
		end
		table.insert(parts, glyph)
	end
	return parts
end

-- Puerta de lado a lado de un túnel: una caja invisible que tapa el paso y lo
-- que se ve (raíces o losa, según el tema), que se hunde al abrirse.
local function buildDoor(parent: Instance, def: Dungeons.DungeonDef, frame: CFrame, width: number): Door
	local model = Instance.new("Model")
	model.Name = if def.Theme == "Sand" then "SlabDoor" else "RootDoor"
	local span = width + 10 -- entra en la pared a los dos lados
	local collider = block(model, "Collider", Vector3.new(span, 22, 3), frame * CFrame.new(0, 11, 0), ROOT_DARK)
	collider.Transparency = 1
	collider.CanCollide = false
	local parts = if def.Theme == "Sand" then slabDoor(model, frame, span) else rootDoor(model, frame, span)
	model.Parent = parent
	local door: Door = { model = model, collider = collider, parts = parts, frame = frame, width = width, open = true }
	for _, part in parts do
		part:SetAttribute("Up", part.CFrame)
		part.CFrame = part.CFrame - Vector3.new(0, 24, 0)
		part.Transparency = 1
	end
	return door
end

-- Abre o cierra una puerta de la cueva: lo que la tapa sube o se hunde.
function Build.SetDoor(door: Door, open: boolean)
	if door.open == open then
		return
	end
	door.open = open
	door.collider.CanCollide = not open
	for _, part in door.parts do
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

-- Decorado -------------------------------------------------------------------

-- Decorado de los túneles: en la Guarida, arcos de raíz cada tanto y braseros
-- con luz; en la Tumba, braseros a un lado y al otro.
local function dressTunnel(
	folder: Folder,
	origin: Vector3,
	def: Dungeons.DungeonDef,
	tunnel: Dungeons.TunnelDef,
	ground: Ground,
	index: number
)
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
			local side = if (walked + d) // 28 % 4 < 2 then 1 else -1
			if def.Theme == "Sand" then
				if tunnel.Width >= 12 then
					addLight(put("Brazier", side * (tunnel.Width / 2 - 1.5), 0, 0, 0.7), TORCH, 20, 1.1)
				end
			elseif (walked + d) // 28 % 2 == index % 2 or tunnel.Width < 12 then
				put("RootGate", 0, 0, 0, tunnel.Width / 20)
			else
				addLight(put("Brazier", side * (tunnel.Width / 2 - 1.5), 0, 0, 0.8), TORCH, 20, 1.1)
			end
			d += 28
		end
		walked += length
	end
end

-- Decorado de la Tumba del Faraón Olvidado (ZoneProps, generados en Studio):
-- braseros a la entrada de cada sala (y al fondo de las recámaras), pilares con luz turquesa a los lados
-- (solo en salas de 40 o más de ancho, para no estrechar la pelea), chacales de
-- piedra en las entradas de las salas de los jefes, sarcófagos de pie en la
-- galería, canopes en la cámara del escriba, obeliscos en el santuario y la
-- cámara del sol, y el haz del Sol eterno sobre el trono. Sin los modelos en el
-- place, no se agrega nada.
local function dressTomb(folder: Folder, origin: Vector3, placed: Dungeons.PlacedRoom, ground: Ground)
	local room = placed.Room
	local half = room.Width / 2
	local put = putter(folder, origin, placed.Frame, ground)
	local id = room.Id
	if not room.Round then
		for _, side in { -1, 1 } do
			addLight(put("Brazier", side * (half - 3), room.Length / 2 - 4, 0, 0.8), TORCH, 24, 1.2)
		end
	end
	if room.Width >= 40 then
		for _, side in { -1, 1 } do
			for _, z in { room.Length / 5, -room.Length / 5 } do
				addLight(put("TombPillar", side * (half - 5), z, 0, 0.75), TURQUOISE, 12, 0.45)
			end
		end
	end
	if room.Boss then
		-- Más luz al fondo de las recámaras, junto a las paredes.
		for _, side in { -1, 1 } do
			addLight(put("Brazier", side * (half - 3), -room.Length / 3, 0, 0.8), TORCH, 30, 1.3)
		end
	end
	if id == "SandVestibule" or room.Boss then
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
	elseif id == "CanopeChamber" then
		put("Obelisk", 0, -room.Length / 2 + 5, 0, 0.9)
	elseif id == "ScribeChamber" then
		put("CanopicJar", -9, -9, 30)
		put("CanopicJar", 9, -9, -30)
		addLight(put("Brazier", 0, -half + 4, 0, 0.8), TORCH, 22, 1.2)
	elseif id == "AnkhSanctum" or id == "EternalSunChamber" then
		for _, side in { -1, 1 } do
			put("Obelisk", side * (half - 10), -room.Length / 3, 0, 0.9)
		end
	end
	if id == "EternalSunChamber" then
		-- El Sol eterno: un haz de luz que baja del techo al centro de la sala.
		local height = room.Ceiling or 40
		local at = origin + placed.Frame.Position
		local beam = neon(
			block(
				folder,
				"SunBeam",
				Vector3.new(height, 12, 12),
				CFrame.new(at + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				SUN
			)
		)
		beam.Shape = Enum.PartType.Cylinder
		beam.Transparency = 0.88
		beam.CastShadow = false
		local glow = Instance.new("PointLight")
		glow.Color = SUN
		glow.Range = 40
		glow.Brightness = 1.6
		glow.Shadows = false
		glow.Parent = beam
	end
end

-- Decorado del salón central: en la Guarida, el pilar de raíz, braseros,
-- cristales y raíces en el techo; en la Tumba, un obelisco al centro, chacales
-- mirándolo y braseros.
local function dressHall(
	folder: Folder,
	origin: Vector3,
	def: Dungeons.DungeonDef,
	hall: Dungeons.HallDef,
	ground: Ground
)
	local put = putter(folder, origin, CFrame.new(hall.At), ground)
	if def.Theme == "Sand" then
		put("Obelisk", 0, -6, 0, 1.1)
		for i = 0, 3 do
			local angle = math.rad(i * 90 + 45)
			local r = hall.Width / 2 - 7
			addLight(put("Brazier", math.sin(angle) * r, math.cos(angle) * r, 0), TORCH, 26, 1.3)
			local jackal = math.rad(i * 90 + 90)
			local rj = hall.Width / 2 - 6
			-- Mirando al centro (su frente es -Z).
			put("JackalStatue", math.sin(jackal) * rj, math.cos(jackal) * rj, i * 90 + 90)
		end
		return
	end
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

-- Arma la partida en `origin`, dentro de una carpeta nueva bajo `parent`.
function Build.Run(def: Dungeons.DungeonDef, origin: Vector3, parent: Instance): Built
	local cave = def.Cave
	local folder = Instance.new("Folder")
	folder.Name = `Dungeon_{def.Id}`
	local region = writeCave(def, origin)
	buildSteps(folder, origin, def)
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
		if def.Theme == "Sand" then
			dressTomb(folder, origin, placed, ground)
			continue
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
		dressTunnel(folder, origin, def, tunnel, ground, index)
	end
	for _, hall in cave.Halls do
		dressHall(folder, origin, def, hall, ground)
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
		doors[doorDef.Id] = buildDoor(folder, def, frame, doorDef.Width)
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
		finale = onGround(final.Frame.Position),
	}
end

-- Borra la partida: su carpeta y su Terrain.
function Build.Destroy(built: Built)
	built.folder:Destroy()
	workspace.Terrain:FillBlock(built.region.CFrame, built.region.Size, Enum.Material.Air)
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
