--!strict
-- Mapa de la zona (imágenes y puntos en Data/Maps), con el norte hacia arriba:
--   * Minimapa (solo PC): círculo arriba a la derecha con lo que hay cerca y el
--     nombre de la subárea; tocarlo abre el mapa grande. En táctil no está,
--     porque la pantalla ya lleva muchos botones.
--   * Mapa grande: tecla M o su botón de menú; la zona entera con su leyenda.
-- Marca al jugador, su grupo, fogatas, puerta de la mazmorra, portales y lugares
-- de la ciudad, NPCs y tablones ("!" algo nuevo, "?" algo para entregar) y el
-- objetivo más cercano de cada encargo. Los enemigos no se marcan. En una
-- mazmorra de cueva el mapa se dibuja con sus datos: salas, túneles, puertas
-- cerradas, atajos abiertos, salas limpias, jefes vivos y puntos de control.
-- Donde no hay mapa (mazmorras en fila, barco del tutorial) no se ve nada.
-- El atributo MinimapHeight del jugador dice cuánto ocupa, para la lista de
-- encargos que va debajo (QuestController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Maps = require(ReplicatedStorage.Shared.Data.Maps)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local World = require(ReplicatedStorage.Shared.Data.World)
local DungeonController = require(script.Parent.DungeonController)
local FeedbackController = require(script.Parent.FeedbackController)
local PartyController = require(script.Parent.PartyController)
local QuestController = require(script.Parent.QuestController)
local SettingsController = require(script.Parent.SettingsController)
local MenuIcon = require(script.Parent.Parent.Util.MenuIcon)

local TOUCH = UserInputService.TouchEnabled
local PANEL = Color3.fromRGB(38, 34, 32)
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local GOLD = Color3.fromRGB(255, 215, 110)

local MINI_SIZE = 150
local MINI_TOP = 70 -- debajo de los botones de menú
local MINI_LABEL = 20
local MINI_RANGE = 260 -- studs de lado que muestra
local EDGE = 0.46 -- hasta dónde llegan las marcas, del centro al borde
local LEGEND_WIDTH = 170
local BIG_MAX = 640
local UPDATE = 1 / 15
local PANEL_NAME = "Map"

type Kind = "You" | "Party" | "Tracked" | "Quest" | "Npc" | "Boss" | "Optional" | "Cleared" | "Door" | Maps.PointKind

-- `Square`: rombo en vez de círculo. El orden es el de la leyenda.
local KINDS: { [Kind]: { Color: Color3, Size: number, Square: boolean? } } = {
	Party = { Color = Color3.fromRGB(90, 190, 255), Size = 10 },
	-- La misión seguida (QuestController.Tracked), más grande y clara.
	Tracked = { Color = Color3.fromRGB(255, 240, 150), Size = 14, Square = true },
	Quest = { Color = Color3.fromRGB(255, 205, 60), Size = 10, Square = true },
	Campfire = { Color = Color3.fromRGB(255, 130, 50), Size = 9 },
	Dungeon = { Color = Color3.fromRGB(190, 60, 70), Size = 12, Square = true },
	Portal = { Color = Color3.fromRGB(170, 100, 240), Size = 12 },
	Place = { Color = Color3.fromRGB(245, 240, 230), Size = 8 },
	Npc = { Color = Color3.fromRGB(150, 225, 130), Size = 8 },
	-- Solo en el mapa de una mazmorra.
	Boss = { Color = Color3.fromRGB(190, 60, 70), Size = 12, Square = true },
	Optional = { Color = Color3.fromRGB(230, 185, 70), Size = 9 },
	Cleared = { Color = Color3.fromRGB(110, 170, 110), Size = 9 },
	Door = { Color = Color3.fromRGB(235, 90, 80), Size = 8, Square = true },
}
local LEGEND: { Kind } = { "Tracked", "Quest", "Party", "Campfire", "Npc", "Dungeon", "Portal", "Place" }
local CAVE_LEGEND: { Kind } = { "Party", "Campfire", "Boss", "Optional", "Cleared", "Door" }
-- Colores del dibujo de la cueva.
local CAVE_TUNNEL = Color3.fromRGB(78, 64, 74)
local CAVE_ROOM = Color3.fromRGB(104, 88, 100)
local CAVE_HALL = Color3.fromRGB(118, 96, 132)
local CAVE_CLEARED = Color3.fromRGB(84, 112, 88)

type Marker = {
	Kind: Kind,
	At: () -> Vector3?, -- nil: no se ve ahora
	Name: string?, -- etiqueta en el mapa grande
	Sign: string?, -- "!" o "?" en vez del punto
	Edge: boolean?, -- si queda lejos, se ve en el borde del minimapa
}
type View = { holder: Frame, items: { { marker: Marker, gui: GuiObject } }, arrow: TextLabel, big: boolean }

local player = Players.LocalPlayer

local MapController = {}

local function currentMap(): (Maps.MapDef?, string)
	local zone = player:GetAttribute("Zone")
	if typeof(zone) ~= "string" then
		return nil, ""
	end
	if zone == Dungeons.Zone then
		local id = DungeonController.CurrentDungeon()
		local def = id and Dungeons.ById[id]
		local origin = DungeonController.Origin()
		if def and origin then
			return Maps.Cave(def, origin), zone
		end
		return nil, zone
	end
	return Maps.Zones[zone], zone
end

local function rootOf(who: Player): BasePart?
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Marcas ---------------------------------------------------------------------

-- Marcas de una mazmorra de cueva: jefes vivos y puntos de control prendidos.
local function caveMarkers(map: Maps.MapDef, markers: { Marker })
	local def = map.Cave :: Dungeons.DungeonDef
	local cave = def.Cave
	local origin = map.Origin :: Vector3
	local cleared = DungeonController.Cleared()
	for _, placed in Dungeons.Layout(def) do
		local room = placed.Room
		local point = origin + placed.Frame.Position
		if room.Boss and not cleared[room.Id] then
			local boss = origin + placed.Frame:PointToWorldSpace(room.Spawns[1].Offset)
			table.insert(markers, {
				Kind = "Boss",
				At = function()
					return boss
				end,
			})
		end
		local spot = cave.Checkpoints[room.Id]
		if spot and cleared[room.Id] then
			local at = origin + spot
			table.insert(markers, {
				Kind = "Campfire",
				At = function()
					return at
				end,
			})
		end
		if room.Optional and not cleared[room.Id] then
			table.insert(markers, {
				Kind = "Optional",
				At = function()
					return point
				end,
			})
		end
	end
end

local function collect(zone: string, map: Maps.MapDef): { Marker }
	local markers: { Marker } = {}
	if map.Cave then
		caveMarkers(map, markers)
	end
	local function onMap(position: Vector3): boolean
		local at = Maps.ToImage(map, position)
		return at.X > 0 and at.X < 1 and at.Y > 0 and at.Y < 1
	end
	local function fixed(kind: Kind, position: Vector3, name: string?, sign: string?)
		table.insert(markers, {
			Kind = kind,
			At = function()
				return position
			end,
			Name = name,
			Sign = sign,
		})
	end
	for _, point in Maps.Points(zone) do
		local name = if point.Name then Locale.T(point.Name) else nil
		if point.Kind == "Dungeon" then
			for id, def in Dungeons.ById do
				if def.Zone == zone then
					name = Locale.T(`Dungeon.{id}`)
				end
			end
		end
		fixed(point.Kind, point.Position, name)
	end
	local state = QuestController.State()
	local level = Progression.LevelOf(player)
	local spec = player:GetAttribute("Spec")
	local context = { Level = level, Spec = if typeof(spec) == "string" then spec else nil, Quests = state }
	for _, def in Npcs.ById do
		if onMap(def.Position) then
			local mark = Npcs.Marker(def, context)
			fixed("Npc", def.Position, nil, if mark == "Ready" then "?" elseif mark then "!" else nil)
		end
	end
	local zoneDef = World.Zones[zone]
	for _, subarea in if zoneDef then zoneDef.Subareas else {} do
		local _, status = Quests.PendingForBoard(subarea.Id, state, level)
		local mark = Quests.MarkerOf(status)
		if mark then
			fixed("Npc", subarea.Board, nil, if mark == "Ready" then "?" else "!")
		end
	end
	local tracked = QuestController.Tracked()
	for id, progress in state.Active do
		local def = Quests.ById[id]
		local targets: { Vector3 } = {}
		for _, target in if def then Maps.QuestTargets(def, progress) else {} do
			if onMap(target) then
				table.insert(targets, target)
			end
		end
		if #targets > 0 then
			table.insert(markers, {
				Kind = if id == tracked then "Tracked" else "Quest",
				Edge = true,
				-- El más cercano al jugador.
				At = function()
					local root = rootOf(player)
					local best, distance = targets[1], math.huge
					for _, target in targets do
						local away = if root then (target - root.Position).Magnitude else 0
						if away < distance then
							best, distance = target, away
						end
					end
					return best
				end,
			})
		end
	end
	for _, mate in PartyController.Mates() do
		table.insert(markers, {
			Kind = "Party",
			Edge = true,
			Name = mate.DisplayName,
			At = function()
				local root = rootOf(mate)
				return if root and mate:GetAttribute("Zone") == zone then root.Position else nil
			end,
		})
	end
	return markers
end

local function outlined(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.2
	l.Text = text
	l.Parent = parent
	return l
end

local function dot(parent: Instance, kind: Kind): Frame
	local look = KINDS[kind]
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(look.Size, look.Size)
	frame.BackgroundColor3 = look.Color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	if look.Square then
		frame.Rotation = 45
	else
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = 1.5
	stroke.Parent = frame
	return frame
end

local function newView(holder: Frame, big: boolean): View
	local arrow = outlined(holder, "▲", if big then 34 else 24, Color3.new(1, 1, 1))
	arrow.Name = "You"
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(34, 34)
	arrow.TextStrokeTransparency = 0
	arrow.ZIndex = 5
	return { holder = holder, items = {}, arrow = arrow, big = big }
end

local function fill(view: View, markers: { Marker })
	for _, item in view.items do
		item.gui:Destroy()
	end
	table.clear(view.items)
	for _, marker in markers do
		local gui: GuiObject
		if marker.Sign then
			gui = outlined(view.holder, marker.Sign, if view.big then 22 else 18, GOLD)
			gui.AnchorPoint = Vector2.new(0.5, 0.5)
			gui.Size = UDim2.fromOffset(16, 20)
			gui.ZIndex = 4
		else
			gui = dot(view.holder, marker.Kind)
			gui.ZIndex = if marker.Edge then 4 else 2
		end
		if view.big and marker.Name then
			-- Colgado de un marco sin girar, para que el rombo no incline el texto.
			local anchor = Instance.new("Frame")
			anchor.BackgroundTransparency = 1
			anchor.Size = UDim2.fromOffset(0, 0)
			anchor.ZIndex = 3
			anchor.Parent = view.holder
			gui.Position = UDim2.new()
			gui.Parent = anchor
			local name = outlined(anchor, marker.Name, if TOUCH then 10 else 12, TEXT)
			name.AnchorPoint = Vector2.new(0.5, 0)
			name.Position = UDim2.fromOffset(0, 7)
			-- En dos líneas si no cabe: "Tumba del Faraón Olvidado" se salía del mapa.
			name.Size = UDim2.fromOffset(140, 28)
			name.TextWrapped = true
			name.TextYAlignment = Enum.TextYAlignment.Top
			gui = anchor
		end
		table.insert(view.items, { marker = marker, gui = gui })
	end
end

-- Pone cada marca en su lugar. `center` y `span`: qué parte de la imagen se ve.
local function layout(view: View, map: Maps.MapDef, center: Vector2, span: number)
	local function place(gui: GuiObject, position: Vector3?, edge: boolean)
		local offset = if position then (Maps.ToImage(map, position) - center) / span else nil
		if offset and not view.big and offset.Magnitude > EDGE then
			offset = if edge then offset.Unit * EDGE else nil
		end
		gui.Visible = offset ~= nil
		if offset then
			gui.Position = UDim2.fromScale(0.5 + offset.X, 0.5 + offset.Y)
		end
	end
	for _, item in view.items do
		place(item.gui, item.marker.At(), item.marker.Edge == true)
	end
	local root = rootOf(player)
	place(view.arrow, root and root.Position, true)
	if root then
		local look = root.CFrame.LookVector
		view.arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))
	end
end

-- Dibujo de la cueva ----------------------------------------------------------

-- Rectángulo girado de `size` studs (ancho, largo) con centro en `center` (del
-- mundo) y su eje X girado `rotation` grados en pantalla (horario).
local function caveShape(
	parent: Instance,
	map: Maps.MapDef,
	center: Vector3,
	size: Vector2,
	rotation: number,
	color: Color3,
	round: number?
): Frame
	local at = Maps.ToImage(map, center)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(at.X, at.Y)
	frame.Size = UDim2.fromScale(size.X / map.Size, size.Y / map.Size)
	frame.Rotation = rotation
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Instance.new("UICorner", frame).CornerRadius = UDim.new(round or 0.15, 0)
	return frame
end

-- Dibuja la cueva en `holder` (que cubre la imagen entera): túneles (los
-- atajos, solo abiertos), salón, salas (limpias en verde; jefes con borde rojo
-- y la opcional dorado), puertas cerradas y, con `labels`, el nombre de cada sala.
local function drawCave(holder: Frame, map: Maps.MapDef, labels: boolean)
	holder:ClearAllChildren()
	local def = map.Cave :: Dungeons.DungeonDef
	local cave = def.Cave
	local origin = map.Origin :: Vector3
	local cleared = DungeonController.Cleared()
	local doorsById: { [string]: Dungeons.DoorDef } = {}
	for _, door in cave.Doors do
		doorsById[door.Id] = door
	end
	for _, tunnel in cave.Tunnels do
		-- El atajo se ve cuando se abre su puerta (al morir su jefe).
		local door = tunnel.Shortcut and doorsById[tunnel.Shortcut]
		if door and not Dungeons.DoorOpen(door, cleared, {}) then
			continue
		end
		for i = 2, #tunnel.Points do
			local a, b = tunnel.Points[i - 1], tunnel.Points[i]
			local flat = Vector2.new(b.X - a.X, b.Z - a.Z)
			caveShape(
				holder,
				map,
				origin + (a + b) / 2,
				Vector2.new(flat.Magnitude + tunnel.Width, tunnel.Width),
				math.deg(math.atan2(flat.Y, flat.X)),
				CAVE_TUNNEL,
				0.5
			)
		end
	end
	for _, hall in cave.Halls do
		caveShape(holder, map, origin + hall.At, Vector2.one * hall.Width, 0, CAVE_HALL, 0.5)
		if labels then
			local at = Maps.ToImage(map, origin + hall.At)
			local name = outlined(holder, Locale.T(`DungeonRoom.{hall.Id}`), if TOUCH then 10 else 12, TEXT)
			name.AnchorPoint = Vector2.new(0.5, 0.5)
			name.Position = UDim2.fromScale(at.X, at.Y)
			name.Size = UDim2.fromOffset(110, 28)
			name.TextWrapped = true
			name.ZIndex = 2
		end
	end
	for _, placed in Dungeons.Layout(def) do
		local room = placed.Room
		local done = cleared[room.Id] == true
		local frame = caveShape(
			holder,
			map,
			origin + placed.Frame.Position,
			Vector2.new(room.Width, room.Length),
			-(room.Yaw or 0),
			if done then CAVE_CLEARED else CAVE_ROOM,
			if room.Round then 0.5 else 0.15
		)
		if room.Boss or room.Optional then
			local stroke = Instance.new("UIStroke")
			stroke.Color = if room.Boss then KINDS.Boss.Color else KINDS.Optional.Color
			stroke.Thickness = 2
			stroke.Parent = frame
		end
		if labels then
			local at = Maps.ToImage(map, origin + placed.Frame.Position)
			local name = outlined(holder, Locale.T(`DungeonRoom.{room.Id}`), if TOUCH then 10 else 12, TEXT)
			-- Debajo de la marca del jefe o de la sala opcional, si la tiene.
			local marked = (room.Boss or room.Optional) and not done
			name.AnchorPoint = Vector2.new(0.5, if marked then 0 else 0.5)
			name.Position = UDim2.new(at.X, 0, at.Y, if marked then 9 else 0)
			name.Size = UDim2.fromOffset(if TOUCH then 80 else 110, 28)
			name.TextWrapped = true
			name.ZIndex = 2
		end
	end
	-- Puertas cerradas (sin contar las que cierra una pelea): una raya roja.
	for _, door in cave.Doors do
		if not Dungeons.DoorOpen(door, cleared, {}) then
			caveShape(holder, map, origin + door.At, Vector2.new(door.Width + 4, 3), -door.Yaw, KINDS.Door.Color, 0.5)
		end
	end
end

-- Interfaz -------------------------------------------------------------------

local function newGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

local function newHolder(parent: Instance): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Markers"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = parent
	return holder
end

function MapController:Start()
	local gui = newGui("Map", 4)

	local toggle = Instance.new("TextButton")
	toggle.Name = "Toggle"
	local setHint = MenuIcon.Apply(toggle, "Map", TOUCH)
	local function toggleText()
		setHint(SettingsController.ActionLabel("Map"))
	end
	toggleText()
	SettingsController.OnChanged(toggleText)
	toggle.Parent = gui

	-- Minimapa
	local mini = Instance.new("ImageButton")
	mini.Name = "Minimap"
	mini.AnchorPoint = Vector2.new(1, 0)
	mini.Position = UDim2.new(1, -12, 0, MINI_TOP)
	mini.Size = UDim2.fromOffset(MINI_SIZE, MINI_SIZE)
	mini.BackgroundColor3 = DARK
	mini.AutoButtonColor = false
	mini.Visible = false
	mini.Parent = gui
	Instance.new("UICorner", mini).CornerRadius = UDim.new(0.5, 0)
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.fromRGB(200, 165, 95)
	ring.Thickness = 3
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = mini
	-- Dibujo de la cueva en el minimapa: recortado en círculo (CanvasGroup) y
	-- movido con el jugador (ver el Heartbeat).
	local miniClip = Instance.new("CanvasGroup")
	miniClip.Name = "CaveClip"
	miniClip.BackgroundTransparency = 1
	miniClip.Size = UDim2.fromScale(1, 1)
	miniClip.Visible = false
	miniClip.Parent = mini
	Instance.new("UICorner", miniClip).CornerRadius = UDim.new(0.5, 0)
	local miniCave = newHolder(miniClip)
	miniCave.Name = "Cave"
	local miniView = newView(newHolder(mini), false)
	miniView.holder.ZIndex = 2
	local where = outlined(mini, "", 13, TEXT)
	where.Name = "Where"
	where.AnchorPoint = Vector2.new(1, 0)
	where.Position = UDim2.new(1, 0, 1, 4)
	where.Size = UDim2.fromOffset(240, MINI_LABEL - 4)
	where.TextXAlignment = Enum.TextXAlignment.Right

	-- Mapa grande: la imagen a la izquierda y el título con la leyenda a la derecha.
	local bigGui = newGui("BigMap", 6)
	local backdrop = Instance.new("TextButton") -- tocar fuera lo cierra
	backdrop.Name = "Backdrop"
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.BackgroundTransparency = 1
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Visible = false
	backdrop.Parent = bigGui
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = PANEL
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = 2
	panel.Parent = bigGui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
	local image = Instance.new("ImageLabel")
	image.Name = "Image"
	image.Position = UDim2.fromOffset(8, 8)
	image.BackgroundColor3 = DARK
	image.ClipsDescendants = true
	image.Parent = panel
	Instance.new("UICorner", image).CornerRadius = UDim.new(0, 8)
	local bigCave = newHolder(image)
	bigCave.Name = "Cave"
	local bigView = newView(newHolder(image), true)
	bigView.holder.ZIndex = 2
	local names = newHolder(image)
	names.Name = "Subareas"

	local side = Instance.new("Frame")
	side.Name = "Legend"
	side.BackgroundTransparency = 1
	side.AnchorPoint = Vector2.new(1, 0)
	side.Position = UDim2.new(1, -8, 0, 8)
	side.Size = UDim2.new(0, LEGEND_WIDTH - 8, 1, -16)
	side.Parent = panel
	local closeSize = if TOUCH then 44 else 32
	local title = outlined(side, "", 16, GOLD)
	title.TextWrapped = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, -closeSize - 6, 0, 44)
	-- Un nombre largo (la Tumba del Faraón Olvidado, en móvil) se achica en vez de cortarse.
	title.TextScaled = true
	Instance.new("UITextSizeConstraint", title).MaxTextSize = 16
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(closeSize, closeSize)
	close.BackgroundColor3 = DARK
	close.Font = Enum.Font.GothamBlack
	close.TextSize = 18
	close.TextColor3 = TEXT
	close.Text = "X"
	close.Parent = side
	Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
	local legend = newHolder(side)
	-- Solo lo que puede haber en esa zona: portales y servicios, en la ciudad;
	-- fogatas y mazmorra, afuera.
	local function fillLegend(city: boolean, cave: boolean)
		legend:ClearAllChildren()
		local row = 36
		for _, kind in if cave then CAVE_LEGEND else LEGEND do
			local onlyCity = kind == "Portal" or kind == "Place"
			local onlyZones = kind == "Campfire" or kind == "Dungeon"
			if not cave and ((onlyCity and not city) or (onlyZones and city)) then
				continue
			end
			row += 24
			dot(legend, kind).Position = UDim2.fromOffset(8, row)
			local text = outlined(legend, Locale.T(`Map.{kind}`), 13, TEXT)
			text.AnchorPoint = Vector2.new(0, 0.5)
			text.Position = UDim2.fromOffset(22, row)
			text.Size = UDim2.new(1, -22, 0, 20)
			text.TextXAlignment = Enum.TextXAlignment.Left
		end
	end

	local function fit()
		local view = bigGui.AbsoluteSize
		local size = math.max(100, math.min(view.Y - 32, view.X - LEGEND_WIDTH - 40, BIG_MAX))
		image.Size = UDim2.fromOffset(size, size)
		panel.Size = UDim2.fromOffset(size + LEGEND_WIDTH + 16, size + 16)
	end
	bigGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	-- Zona, marcas y visibilidad
	local function refreshMarkers()
		local map, zone = currentMap()
		if not map then
			return
		end
		local markers = collect(zone, map)
		if mini.Visible then
			fill(miniView, markers)
		end
		if panel.Visible then
			fill(bigView, markers)
		end
	end

	local function refreshZone()
		local map, zone = currentMap()
		local free = player:GetAttribute("OpenPanel") == nil
		toggle.Visible = map ~= nil and free
		mini.Visible = map ~= nil and free and not TOUCH
		player:SetAttribute("MinimapHeight", if map and not TOUCH then MINI_SIZE + MINI_LABEL + 10 else 0)
		if not map then
			return
		end
		mini.Image = map.Image
		image.Image = map.Image
		local caveDef = map.Cave
		title.Text = if caveDef then Locale.T(`Dungeon.{caveDef.Id}`) else Locale.T(`Zone.{zone}`)
		fillLegend(zone == World.City, caveDef ~= nil)
		names:ClearAllChildren()
		miniClip.Visible = caveDef ~= nil
		bigCave.Visible = caveDef ~= nil
		if caveDef then
			drawCave(bigCave, map, true)
			drawCave(miniCave, map, false)
		end
		local zoneDef = World.Zones[zone]
		for _, subarea in if zoneDef then zoneDef.Subareas else {} do
			local middle = Vector2.zero
			for _, corner in subarea.Region do
				middle += corner / #subarea.Region
			end
			local at = Maps.ToImage(map, Vector3.new(middle.X, 0, middle.Y))
			local name = outlined(names, Locale.T(`Subarea.{subarea.Id}`), if TOUCH then 12 else 16, GOLD)
			name.AnchorPoint = Vector2.new(0.5, 0.5)
			name.Position = UDim2.fromScale(at.X, at.Y)
			name.Size = UDim2.fromOffset(if TOUCH then 110 else 170, 40)
			name.TextWrapped = true
			name.TextStrokeTransparency = 0
		end
		refreshMarkers()
	end

	local function setOpen(open: boolean)
		if open == panel.Visible or (open and not currentMap()) then
			return
		end
		panel.Visible = open
		backdrop.Visible = open
		FeedbackController.PlayUi(if open then "Open" else "Close")
		if open then
			player:SetAttribute("OpenPanel", PANEL_NAME)
			refreshMarkers()
		elseif player:GetAttribute("OpenPanel") == PANEL_NAME then
			player:SetAttribute("OpenPanel", nil)
		end
	end
	for _, button in { toggle, mini } :: { GuiButton } do
		button.Activated:Connect(function()
			setOpen(true)
		end)
	end
	for _, button in { close, backdrop } do
		button.Activated:Connect(function()
			setOpen(false)
		end)
	end
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "Map") then
			setOpen(not panel.Visible)
		end
	end)
	-- Un panel a la vez (atributo OpenPanel del jugador, ver InventoryController).
	player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
		if panel.Visible and player:GetAttribute("OpenPanel") ~= PANEL_NAME then
			panel.Visible = false
			backdrop.Visible = false
		end
		refreshZone()
	end)
	player:GetAttributeChangedSignal("Zone"):Connect(function()
		if not currentMap() then
			setOpen(false)
		end
		refreshZone()
	end)
	for _, attribute in { "Level", "Spec" } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshMarkers)
	end
	QuestController.OnChanged(refreshMarkers)
	PartyController.OnChanged(refreshMarkers)
	DungeonController.OnChanged(refreshZone)
	refreshZone()

	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited < UPDATE or not (mini.Visible or panel.Visible) then
			return
		end
		waited = 0
		local map, zone = currentMap()
		local root = rootOf(player)
		if not map then
			return
		end
		if panel.Visible then
			layout(bigView, map, Vector2.new(0.5, 0.5), 1)
		end
		if mini.Visible and root then
			local span = MINI_RANGE / map.Size
			local at = Maps.ToImage(map, root.Position)
			-- Cerca del borde de la imagen se mueve la flecha, no el mapa.
			local center =
				Vector2.new(math.clamp(at.X, span / 2, 1 - span / 2), math.clamp(at.Y, span / 2, 1 - span / 2))
			mini.ImageRectSize = Vector2.one * span * Maps.ImageSize
			mini.ImageRectOffset = (center - Vector2.one * span / 2) * Maps.ImageSize
			if map.Cave then
				miniCave.Size = UDim2.fromScale(1 / span, 1 / span)
				miniCave.Position = UDim2.fromScale(0.5 - center.X / span, 0.5 - center.Y / span)
			end
			layout(miniView, map, center, span)
			local subarea = World.SubareaAt(root.Position)
			where.Text = if map.Cave
				then Locale.T(`Dungeon.{map.Cave.Id}`)
				else Locale.T(if subarea then `Subarea.{subarea.Id}` else `Zone.{zone}`)
		end
	end)
end

return MapController
