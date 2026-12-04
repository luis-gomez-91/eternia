--!strict
-- Mapa de la zona (imágenes y puntos en Data/Maps), con el norte hacia arriba:
--   * Minimapa (solo PC): círculo arriba a la derecha con lo que hay cerca y el
--     nombre de la subárea; tocarlo abre el mapa grande. En táctil no está,
--     porque la pantalla ya lleva muchos botones.
--   * Mapa grande: tecla M o su botón de menú; la zona entera con su leyenda.
-- Marca al jugador, su grupo, fogatas, puerta de la mazmorra, portales y lugares
-- de la ciudad, NPCs y tablones ("!" algo nuevo, "?" algo para entregar) y el
-- objetivo más cercano de cada encargo. Los enemigos no se marcan. Donde no hay
-- mapa (mazmorras, barco del tutorial) no se ve nada.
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

type Kind = "You" | "Party" | "Quest" | "Npc" | Maps.PointKind

-- `Square`: rombo en vez de círculo. El orden es el de la leyenda.
local KINDS: { [Kind]: { Color: Color3, Size: number, Square: boolean? } } = {
	Party = { Color = Color3.fromRGB(90, 190, 255), Size = 10 },
	Quest = { Color = Color3.fromRGB(255, 205, 60), Size = 10, Square = true },
	Campfire = { Color = Color3.fromRGB(255, 130, 50), Size = 9 },
	Dungeon = { Color = Color3.fromRGB(190, 60, 70), Size = 12, Square = true },
	Portal = { Color = Color3.fromRGB(170, 100, 240), Size = 12 },
	Place = { Color = Color3.fromRGB(245, 240, 230), Size = 8 },
	Npc = { Color = Color3.fromRGB(150, 225, 130), Size = 8 },
}
local LEGEND: { Kind } = { "Quest", "Party", "Campfire", "Npc", "Dungeon", "Portal", "Place" }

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
	return Maps.Zones[zone], zone
end

local function rootOf(who: Player): BasePart?
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Marcas ---------------------------------------------------------------------

local function collect(zone: string, map: Maps.MapDef): { Marker }
	local markers: { Marker } = {}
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
				Kind = "Quest",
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
			name.Size = UDim2.fromOffset(140, 14)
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
	local miniView = newView(newHolder(mini), false)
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
	local bigView = newView(newHolder(image), true)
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
	local function fillLegend(city: boolean)
		legend:ClearAllChildren()
		local row = 36
		for _, kind in LEGEND do
			local onlyCity = kind == "Portal" or kind == "Place"
			local onlyZones = kind == "Campfire" or kind == "Dungeon"
			if (onlyCity and not city) or (onlyZones and city) then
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
		title.Text = Locale.T(`Zone.{zone}`)
		fillLegend(zone == World.City)
		names:ClearAllChildren()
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
			layout(miniView, map, center, span)
			local subarea = World.SubareaAt(root.Position)
			where.Text = Locale.T(if subarea then `Subarea.{subarea.Id}` else `Zone.{zone}`)
		end
	end)
end

return MapController
