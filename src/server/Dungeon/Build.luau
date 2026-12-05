--!strict
-- Geometría en caja gris de una partida de mazmorra (Data/Dungeons), armada
-- desde su origen: el pasillo de la entrada y las salas en línea hacia -Z,
-- cada una con su piso y sus paredes, un muro con hueco entre sala y sala, la
-- reja del hueco (las salas con Gate) y el punto de control de su salida (las
-- salas con Checkpoint), apagado hasta que DungeonService lo prende. El cofre
-- personal y el portal de salida aparecen al final (Build.Finale).
--
-- Colores de la Guarida de Raíz Negra en caja gris: tierra y piedra del
-- templo, raíces negras con vetas moradas (el color de la zona) y antorchas
-- naranjas que marcan el camino (ficha de la mazmorra, "Ambiente").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

export type Built = {
	folder: Folder,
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
local function dress(folder: Folder, origin: Vector3, placed: Dungeons.PlacedRoom)
	local room = placed.Room
	local half = room.Width / 2
	local function put(name: string, x: number, z: number, yaw: number?, scale: number?)
		local cframe = CFrame.new(origin + Vector3.new(x, FLOOR_TOP, placed.Center + z))
			* CFrame.Angles(0, math.rad(yaw or 0), 0)
		ZoneProps.Place(name, cframe, folder, scale)
	end
	-- Braseros a los lados de la entrada de cada sala y cristales en las paredes.
	for _, side in { -1, 1 } do
		put("Brazier", side * (half - 3), room.Length / 2 - 6, 0)
		put("Crystals", side * (half - 2.5), -room.Length / 6, side * 90)
	end
	local id = room.Id
	if id == "Palisade" then
		for _, side in { -1, 1 } do
			put("Palisade", side * (half - 5), 14, side * 90, 1.3)
			put("Palisade", side * (half - 5), -14, side * 90, 1.3)
			put("LootCrates", side * (half - 4), -room.Length / 2 + 6, side * 30)
		end
		put("GoblinTotem", 0, -room.Length / 2 + 5, 0)
	elseif id == "RootTunnel" or id == "StatueGallery" then
		-- Arco de raíces en la salida de la sala.
		put("RootGate", 0, -room.Length / 2 + 1, 0, 0.7)
	elseif id == "HuntingGround" then
		put("GoblinTotem", -half + 5, 12, 90)
		put("GoblinTotem", half - 5, -12, -90)
		put("RootPillar", 0, 6, 0, 0.55)
	elseif id == "NestBridge" or id == "NestChamber" then
		for _, side in { -1, 1 } do
			put("EggSacs", side * (half - 5), 10, side * 40)
			put("EggSacs", side * (half - 6), -10, side * 80)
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
	local function put(name: string, x: number, z: number, yaw: number?, scale: number?)
		local cframe = CFrame.new(origin + Vector3.new(x, FLOOR_TOP, placed.Center + z))
			* CFrame.Angles(0, math.rad(yaw or 0), 0)
		ZoneProps.Place(name, cframe, folder, scale)
	end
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

function Build.Run(def: Dungeons.DungeonDef, origin: Vector3, parent: Instance): Built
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
		section(folder, origin, placed.Start, room.Length, room.Width, palette)
		-- Raíces negras con vetas moradas cruzando el techo de la sala.
		local root = block(
			folder,
			"Root",
			Vector3.new(room.Width, 1.5, 1.5),
			CFrame.new(origin + Vector3.new(0, FLOOR_TOP + WALL_HEIGHT - 1, placed.Center)),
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
			dress(folder, origin, placed)
		elseif def.Theme == "Sand" then
			dressTomb(folder, origin, placed)
		end
		local last = placed.Index == #layout
		-- Muro de la salida: con hueco hacia la sala siguiente, o cerrado al final.
		local nextWidth = if last then room.Width else math.max(room.Width, def.Rooms[placed.Index + 1].Width)
		crossWall(folder, origin, placed.End, nextWidth, palette, if last then nil else DOORWAY)
		if room.Gate and not last then
			local gate = block(
				folder,
				"Gate",
				Vector3.new(DOORWAY, WALL_HEIGHT, 1),
				CFrame.new(origin + Vector3.new(0, FLOOR_TOP + WALL_HEIGHT / 2, placed.End)),
				palette.Beam
			)
			gate.Transparency = 0.15
			gates[placed.Index] = gate
		end
		if room.Checkpoint and not last then
			local spawn = spawnPoint(folder, "Checkpoint", origin + Vector3.new(0, 0, placed.End - 8), EMBER)
			checkpoints[placed.Index] = spawn
		end
	end
	folder.Parent = parent
	local final = layout[#layout]
	return {
		folder = folder,
		entrance = entrance,
		checkpoints = checkpoints,
		gates = gates,
		finale = origin + Vector3.new(0, FLOOR_TOP, final.Center),
	}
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
