--!strict
-- Panel de inventario (tecla I por defecto o botón "Mochila"): a la izquierda las 7 ranuras
-- de equipo y las stats del personaje; a la derecha la mochila de 40 espacios.
-- Al tocar un ítem se ve su detalle, comparado con lo que hay puesto en esa
-- ranura, con el botón para equiparlo o quitarlo. El servidor decide: el panel
-- solo pide (EquipItem, UnequipItem) y se redibuja con lo que llega por
-- InventorySync.
--
-- También muestra el aviso de botín (LootReceived) arriba de la barra, y el oro
-- del jugador (atributo Gold) junto a los espacios de la mochila. La mochila
-- también la usa el diálogo de vender y desmontar (InventoryController.Bag).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Locale = require(ReplicatedStorage.Shared.Locale)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)
local MenuIcon = require(script.Parent.Parent.Util.MenuIcon)

local COLUMNS = 8
local BAG_ROWS = 5 -- 8 x 5 = Items.InventorySize
-- En pantallas táctiles las celdas son más grandes y la mochila muestra las
-- filas que entran con celdas de 44 px o más (el mínimo recomendado para
-- tocar) una vez achicado el panel; el resto se ve deslizando.
local TOUCH = UserInputService.TouchEnabled
local MIN_TOUCH_CELL = 44
local CELL = if TOUCH then 62 else 54
local CELL_GAP = if TOUCH then 8 else 6
local MIN_ROWS = if TOUCH then 3 else BAG_ROWS
local SCROLL_BAR = if TOUCH then 6 else 0
local BAG_WIDTH = COLUMNS * (CELL + CELL_GAP) - CELL_GAP
local BAG_TOP = 44
-- Ranuras de equipo a la izquierda: en PC una columna; en táctil dos columnas
-- de botones altos (también de 44 px o más) y una columna más ancha.
local LEFT_WIDTH = if TOUCH then 250 else 170
local SLOT_COLUMNS = if TOUCH then 2 else 1
local SLOT_WIDTH = (LEFT_WIDTH - (SLOT_COLUMNS - 1) * 8) / SLOT_COLUMNS
local SLOT_HEIGHT = if TOUCH then 60 else 34
local SLOT_STEP = SLOT_HEIGHT + (if TOUCH then 6 else 4)
local BAG_LEFT = 16 + LEFT_WIDTH + 18
local PANEL_WIDTH = BAG_LEFT + BAG_WIDTH + SCROLL_BAR + 32
-- Las stats van debajo de las ranuras, en la misma columna (se desliza si el
-- panel es bajo).
local STATS_HEIGHT = 100
local STATS_TOP = math.ceil(#Items.SlotOrder / SLOT_COLUMNS) * SLOT_STEP + 4
local ACTION_HEIGHT = if TOUCH then 60 else 40
local CLOSE_SIZE = if TOUCH then 44 else 32

local function bagHeight(rows: number): number
	return rows * (CELL + CELL_GAP) - CELL_GAP
end

local function detailTop(rows: number): number
	return BAG_TOP + bagHeight(rows) + 8
end

local function panelHeight(rows: number): number
	return detailTop(rows) + 76 + 12
end
local DARK = Color3.fromRGB(25, 25, 30)
local PANEL = Color3.fromRGB(38, 34, 32)
local CELL_COLOR = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(160, 150, 140)
local BETTER = Color3.fromRGB(110, 220, 120)
local WORSE = Color3.fromRGB(255, 110, 100)
local BLOCKED = Color3.fromRGB(255, 140, 120)
local TOAST_HOLD = 3

-- Lo que suma un ítem, en el orden en que se muestra. Las que son porcentaje.
local STAT_ORDER = { "Main", "Stamina", "Armor", "Crit", "Haste" }
local PERCENT = { Armor = true, Crit = true, Haste = true }

local player = Players.LocalPlayer

local InventoryController = {}

local inventory: { Items.Item } = {}
local equipped: { [string]: Items.Item } = {}
-- Lo elegido para ver el detalle: un ítem de la mochila o una ranura de equipo.
local selected: { kind: "Bag" | "Slot", id: string }? = nil

local function classId(): string
	local value = player:GetAttribute("Class")
	return if typeof(value) == "string" then value else ""
end

-- Nombre de la stat principal de la clase (la del Paladín Sagrado es Intelecto).
local function mainStatKey(): string
	local class = classId()
	if class == "Warrior" or (class == "Paladin" and player:GetAttribute("Spec") ~= "Paladin.Holy") then
		return "Stat.Strength"
	end
	return if class == "Ranger" then "Stat.Agility" else "Stat.Intellect"
end

local function statName(stat: string): string
	return Locale.T(if stat == "Main" then mainStatKey() else `Stat.{stat}`)
end

-- Armor llega como fracción; se muestra como porcentaje.
local function shown(stat: string, value: number): number
	return math.round((if stat == "Armor" then value * 100 else value) * 10) / 10
end

local function statText(stat: string, value: number): string
	return `{statName(stat)} {Locale.Number(shown(stat, value))}{if PERCENT[stat] then "%" else ""}`
end

-- Por qué no se puede equipar (nil si se puede).
local function blockReason(item: Items.Item): string?
	if not Items.FitsClass(item, classId()) then
		return Locale.T(
			if item.Slot == "MainHand" or item.Slot == "OffHand"
				then "Inventory.OtherClassWeapon"
				else "Inventory.OtherArmor"
		)
	end
	if Progression.LevelOf(player) < item.Level then
		return Locale.T("Inventory.RequiresLevel", { level = item.Level })
	end
	return nil
end

local function corner(parent: Instance, radius: number)
	Instance.new("UICorner", parent).CornerRadius = UDim.new(0, radius)
end

local function label(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color or TEXT
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Text = text
	l.Parent = parent
	return l
end

-- Achica el texto (hasta `minSize`) si no entra: los textos traducidos pueden
-- ser hasta un 30% más largos (PLAN.md, "Idiomas y localización").
local function shrinkToFit(l: TextLabel, minSize: number)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = l.TextSize
	constraint.MinTextSize = minSize
	constraint.Parent = l
	l.TextScaled = true
end

type Ui = {
	gui: ScreenGui,
	panel: Frame,
	slots: { [string]: { button: TextButton, slotName: TextLabel, name: TextLabel, stroke: UIStroke } },
	cells: { { button: TextButton, text: TextLabel, stroke: UIStroke } },
	stats: TextLabel,
	count: TextLabel,
	detail: Frame,
	detailName: TextLabel,
	detailInfo: TextLabel,
	detailStats: TextLabel,
	action: TextButton,
	toast: TextLabel,
	toggle: TextButton,
}

local ui: Ui

local function render()
	if not ui then
		return
	end
	-- Ranuras de equipo
	for slot, entry in ui.slots do
		local item = equipped[slot]
		if item then
			local works = Items.FitsClass(item, classId())
			-- El nivel va junto al nombre de la ranura, así el del ítem tiene la línea entera.
			entry.slotName.Text = `{Items.SlotName(slot)} · {Locale.T("Hud.Level", { level = item.Level })}`
			entry.name.Text = Items.NameOf(item)
			entry.name.TextColor3 = if works then Items.Rarities[item.Rarity].Color else MUTED
			entry.stroke.Color = Items.Rarities[item.Rarity].Color
			entry.stroke.Transparency = if works then 0.1 else 0.6
		else
			entry.slotName.Text = Items.SlotName(slot)
			entry.name.Text = Locale.T("Inventory.Empty")
			entry.name.TextColor3 = MUTED
			entry.stroke.Color = DARK
			entry.stroke.Transparency = 0.5
		end
	end
	-- Mochila
	for i, cell in ui.cells do
		local item = inventory[i]
		cell.button.Visible = true
		if item then
			local color = Items.Rarities[item.Rarity].Color
			cell.text.Text = `{Items.SlotName(item.Slot)}\n{Locale.T("Hud.Level", { level = item.Level })}`
			cell.text.TextColor3 = if blockReason(item) then MUTED else color
			cell.stroke.Color = color
			cell.stroke.Transparency = 0.1
			cell.button.BackgroundColor3 = CELL_COLOR
		else
			cell.text.Text = ""
			cell.stroke.Color = DARK
			cell.stroke.Transparency = 0.6
			cell.button.BackgroundColor3 = Color3.fromRGB(45, 40, 37)
		end
		local isSelected = selected ~= nil and selected.kind == "Bag" and item ~= nil and item.Id == selected.id
		cell.stroke.Thickness = if isSelected then 3 else 1.5
	end
	local gold = player:GetAttribute("Gold")
	ui.count.Text = Locale.T("Inventory.Count", { count = #inventory, max = Items.InventorySize })
		.. "   "
		.. Locale.T("Inventory.Gold", { gold = Locale.Number(if typeof(gold) == "number" then gold else 0) })
	-- Stats del personaje
	local function attr(name: string): number
		local v = player:GetAttribute(name)
		return if typeof(v) == "number" then v else 0
	end
	ui.stats.Text = table.concat({
		statText("Main", attr("StatMain")),
		statText("Stamina", attr("StatStamina")),
		`{Locale.T("Stat.Health")} {Locale.Number(math.floor(attr("StatHealth")))}`,
		statText("Armor", attr("StatArmor")),
		statText("Crit", attr("StatCrit")),
		statText("Haste", attr("StatHaste")),
		`{Locale.T("Stat.Power")} {Locale.Number(attr("GearPower"))}`,
	}, "\n")

	-- Detalle
	local item: Items.Item? = nil
	local current = selected
	if current and current.kind == "Bag" then
		for _, it in inventory do
			if it.Id == current.id then
				item = it
			end
		end
	elseif current then
		item = equipped[current.id]
	end
	ui.detail.Visible = item ~= nil
	if not item or not current then
		selected = nil
		return
	end
	local rarity = Items.Rarities[item.Rarity]
	ui.detailName.Text = Items.NameOf(item)
	ui.detailName.TextColor3 = rarity.Color
	ui.detailInfo.Text = Locale.T("Inventory.ItemInfo", {
		rarity = Items.RarityName(item.Rarity),
		slot = Items.SlotName(item.Slot),
		level = item.Level,
		power = Items.PowerOf(item),
	})
	-- Stats con la diferencia contra lo puesto en esa ranura.
	local level = Progression.LevelOf(player)
	local class = Classes[classId()]
	local armor = if class then class.Armor else "Cloth"
	local stats = Items.StatsOf(item, level, armor)
	local other = if current.kind == "Bag" then equipped[item.Slot] else nil
	local otherStats = if other then Items.StatsOf(other, level, armor) else nil
	local parts = {}
	for _, stat in STAT_ORDER do
		local value = shown(stat, (stats :: any)[stat])
		local before = if otherStats then shown(stat, (otherStats :: any)[stat]) else 0
		if value == 0 and before == 0 then
			continue
		end
		local line = `{statName(stat)} +{Locale.Number(value)}{if PERCENT[stat] then "%" else ""}`
		if current.kind == "Bag" then
			local diff = math.round((value - before) * 10) / 10
			if diff ~= 0 then
				local color = if diff > 0 then BETTER else WORSE
				local hex = color:ToHex()
				line ..= ` <font color="#{hex}">({if diff > 0 then "+" else ""}{Locale.Number(diff)})</font>`
			end
		end
		table.insert(parts, line)
	end
	ui.detailStats.Text = table.concat(parts, " · ")

	local reason = if current.kind == "Bag" then blockReason(item) else nil
	if current.kind == "Slot" then
		ui.action.Text = Locale.T("Inventory.Unequip")
		ui.action.Active = #inventory < Items.InventorySize
	elseif reason then
		ui.action.Text = reason
		ui.action.Active = false
	else
		ui.action.Text = Locale.T(if other then "Inventory.Swap" else "Inventory.Equip")
		ui.action.Active = true
	end
	ui.action.BackgroundColor3 = if ui.action.Active then Color3.fromRGB(70, 130, 80) else Color3.fromRGB(70, 60, 55)
	ui.action.TextColor3 = if ui.action.Active then TEXT else BLOCKED
end

local function setOpen(open: boolean)
	if ui.panel.Visible ~= open then
		FeedbackController.PlayUi(if open then "Open" else "Close")
	end
	ui.panel.Visible = open
	ui.toggle.Visible = not open -- abierto, se cierra con la X
	if open then
		render()
	end
	-- Un panel a la vez: el atributo OpenPanel del jugador dice cuál está abierto,
	-- y los demás se cierran y ocultan su botón (OptionsController hace lo mismo).
	if open then
		player:SetAttribute("OpenPanel", "Inventory")
	elseif player:GetAttribute("OpenPanel") == "Inventory" then
		player:SetAttribute("OpenPanel", nil)
	end
end

local function onOpenPanelChanged()
	if not ui then
		return
	end
	local openPanel = player:GetAttribute("OpenPanel")
	if openPanel ~= nil and openPanel ~= "Inventory" then
		setOpen(false)
		ui.toggle.Visible = false
	elseif openPanel == nil then
		ui.toggle.Visible = not ui.panel.Visible
	end
end

local function buildUi(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Inventory"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	-- Botón para abrir: arriba a la derecha, en PC y en móvil.
	local toggle = Instance.new("TextButton")
	toggle.Name = "Toggle"
	-- Solo ícono (la mochila); en PC lleva la tecla como pista.
	local setHint = MenuIcon.Apply(toggle, "Backpack", TOUCH)
	local function toggleText()
		setHint(SettingsController.ActionLabel("Inventory"))
	end
	toggleText()
	SettingsController.OnChanged(toggleText)
	toggle.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(PANEL_WIDTH, panelHeight(BAG_ROWS))
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.05
	panel.Visible = false
	panel.Active = true -- los clics en el panel no llegan al juego (no atacan)
	panel.Parent = gui
	corner(panel, 12)
	-- En táctil, tocar fuera del panel lo cierra (la X queda chica en
	-- pantallas bajas). Mientras está abierto, ese toque no llega al juego.
	if TOUCH then
		local backdrop = Instance.new("TextButton")
		backdrop.Name = "Backdrop"
		backdrop.Text = ""
		backdrop.AutoButtonColor = false
		backdrop.BackgroundTransparency = 1
		backdrop.Size = UDim2.fromScale(1, 1)
		backdrop.ZIndex = 0
		backdrop.Visible = false
		backdrop.Parent = gui
		panel:GetPropertyChangedSignal("Visible"):Connect(function()
			backdrop.Visible = panel.Visible
		end)
		backdrop.Activated:Connect(function()
			setOpen(false)
		end)
	end
	-- Se achica en pantallas chicas (móvil apaisado).
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local title = label(panel, Locale.T("Inventory.Title"), 20)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(200, 26)

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	-- En táctil, más grande y pegado al borde (arriba de la mochila no hay más
	-- lugar); además se cierra tocando fuera del panel.
	close.Position = if TOUCH then UDim2.new(1, -6, 0, 0) else UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(CLOSE_SIZE, CLOSE_SIZE)
	close.BackgroundColor3 = DARK
	close.Font = Enum.Font.GothamBlack
	close.TextSize = 18
	close.TextColor3 = TEXT
	close.Text = "X"
	close.Parent = panel
	corner(close, 8)
	close.Activated:Connect(function()
		setOpen(false)
	end)

	-- Ranuras de equipo y stats, a la izquierda.
	local left = Instance.new("ScrollingFrame")
	left.Name = "Equipment"
	left.BackgroundTransparency = 1
	left.BorderSizePixel = 0
	left.Position = UDim2.fromOffset(15, BAG_TOP - 1)
	left.CanvasSize = UDim2.fromOffset(0, STATS_TOP + STATS_HEIGHT + 2)
	left.ScrollingDirection = Enum.ScrollingDirection.Y
	left.ScrollBarThickness = 4
	left.ScrollBarImageColor3 = MUTED
	left.Parent = panel
	local function sizeLeft()
		left.Size = UDim2.fromOffset(LEFT_WIDTH + 8, panel.Size.Y.Offset - BAG_TOP - 8)
	end
	panel:GetPropertyChangedSignal("Size"):Connect(sizeLeft)
	sizeLeft()
	local slots = {}
	for i, slot in Items.SlotOrder do
		local button = Instance.new("TextButton")
		button.Name = `Slot{slot}`
		button.Text = ""
		button.AutoButtonColor = true
		local column = (i - 1) % SLOT_COLUMNS
		local row = (i - 1) // SLOT_COLUMNS
		button.Position = UDim2.fromOffset(1 + column * (SLOT_WIDTH + 8), 1 + row * SLOT_STEP)
		button.Size = UDim2.fromOffset(SLOT_WIDTH, SLOT_HEIGHT)
		button.BackgroundColor3 = CELL_COLOR
		button.Parent = left
		corner(button, 6)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		local slotName = label(button, Items.SlotName(slot), if TOUCH then 13 else 11, MUTED)
		slotName.Position = UDim2.fromOffset(8, if TOUCH then 8 else 2)
		slotName.Size = UDim2.new(1, -12, 0, if TOUCH then 18 else 14)
		-- En táctil la ranura es angosta (dos columnas): el nombre del ítem usa hasta
		-- dos líneas; en PC entra en una.
		local name = label(button, Locale.T("Inventory.Empty"), if TOUCH then 14 else 13)
		name.Position = UDim2.fromOffset(8, if TOUCH then 26 else 16)
		name.Size = UDim2.new(1, -12, 0, if TOUCH then 30 else 18)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextWrapped = TOUCH
		name.LineHeight = if TOUCH then 0.9 else 1
		button.Activated:Connect(function()
			selected = if equipped[slot] then { kind = "Slot", id = slot } else nil
			FeedbackController.PlayUi("Click")
			render()
		end)
		slots[slot] = { button = button, slotName = slotName, name = name, stroke = stroke }
	end

	local stats = label(left, "", 13)
	stats.Position = UDim2.fromOffset(1, STATS_TOP)
	stats.Size = UDim2.fromOffset(LEFT_WIDTH, STATS_HEIGHT)
	stats.TextYAlignment = Enum.TextYAlignment.Top

	-- Mochila, a la derecha.
	local count = label(panel, "", 14, MUTED)
	count.Position = UDim2.fromOffset(BAG_LEFT, 16)
	count.Size = UDim2.fromOffset(BAG_WIDTH - CLOSE_SIZE - 8, 20)
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Bag"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromOffset(BAG_LEFT, BAG_TOP)
	grid.CanvasSize = UDim2.fromOffset(0, bagHeight(BAG_ROWS))
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = SCROLL_BAR
	grid.ScrollBarImageColor3 = MUTED
	grid.Parent = panel
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL, CELL)
	layout.CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local cells = {}
	for i = 1, Items.InventorySize do
		local button = Instance.new("TextButton")
		button.Name = `Cell{i}`
		button.Text = ""
		button.LayoutOrder = i
		button.BackgroundColor3 = CELL_COLOR
		button.Parent = grid
		corner(button, 6)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		local text = label(button, "", if TOUCH then 13 else 11)
		shrinkToFit(text, 7)
		text.Size = UDim2.fromScale(1, 1)
		text.TextXAlignment = Enum.TextXAlignment.Center
		button.Activated:Connect(function()
			local item = inventory[i]
			selected = if item then { kind = "Bag", id = item.Id } else nil
			FeedbackController.PlayUi("Click")
			render()
		end)
		cells[i] = { button = button, text = text, stroke = stroke }
	end

	-- Detalle del ítem elegido, abajo a la derecha.
	local detail = Instance.new("Frame")
	detail.Name = "Detail"
	detail.Size = UDim2.fromOffset(BAG_WIDTH, 76)
	detail.BackgroundColor3 = DARK
	detail.BackgroundTransparency = 0.2
	detail.Visible = false
	detail.Parent = panel
	corner(detail, 8)
	local detailName = label(detail, "", 16)
	detailName.Position = UDim2.fromOffset(10, 6)
	-- Ancho hasta el botón de acción (10 de margen, 130 del botón y 10 de margen).
	local detailText = BAG_WIDTH - 10 - 130 - 20
	detailName.Size = UDim2.fromOffset(detailText, 20)
	shrinkToFit(detailName, 11)
	local detailInfo = label(detail, "", 12, MUTED)
	detailInfo.Position = UDim2.fromOffset(10, 26)
	detailInfo.Size = UDim2.fromOffset(detailText, 16)
	detailInfo.TextWrapped = false
	shrinkToFit(detailInfo, 9)
	local detailStats = label(detail, "", 13)
	detailStats.Position = UDim2.fromOffset(10, 42)
	detailStats.Size = UDim2.fromOffset(detailText, 32)
	detailStats.RichText = true
	detailStats.TextYAlignment = Enum.TextYAlignment.Top
	local action = Instance.new("TextButton")
	action.Name = "Action"
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.new(1, -10, 0.5, 0)
	action.Size = UDim2.fromOffset(130, ACTION_HEIGHT)
	action.Font = Enum.Font.GothamBold
	action.TextSize = 14
	action.TextWrapped = true
	action.Parent = detail
	corner(action, 8)
	action.Activated:Connect(function()
		local current = selected
		if not current then
			return
		end
		if not action.Active then
			FeedbackController.PlayUi("Error")
			return
		end
		FeedbackController.PlayUi("Click")
		if current.kind == "Bag" then
			Remotes.Event("EquipItem"):FireServer(current.id)
		else
			Remotes.Event("UnequipItem"):FireServer(current.id)
		end
		selected = nil
	end)

	-- Filas de la mochila a la vista: el alto del panel depende de ellas.
	local function layoutRows(rows: number)
		grid.Size = UDim2.fromOffset(BAG_WIDTH + SCROLL_BAR + 4, bagHeight(rows))
		grid.ScrollingEnabled = rows < BAG_ROWS
		detail.Position = UDim2.fromOffset(BAG_LEFT, detailTop(rows))
		panel.Size = UDim2.fromOffset(PANEL_WIDTH, panelHeight(rows))
	end
	-- Con el espacio real de la pantalla (sin la barra de arriba de Roblox). En
	-- táctil, quita filas a la vista hasta que las celdas lleguen a 44 px.
	local function fit()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			return
		end
		if TOUCH then
			-- En táctil el panel toma todo el alto: solo se achica si no entra a lo
			-- ancho (la grilla se estira hasta el detalle, que queda abajo, y se
			-- desliza si no entran las 5 filas).
			local value = math.min(1, (view.X - 24) / PANEL_WIDTH)
			scale.Scale = value
			local height = (view.Y - 16) / value
			layoutRows(BAG_ROWS)
			panel.Size = UDim2.fromOffset(PANEL_WIDTH, height)
			grid.Size = UDim2.fromOffset(BAG_WIDTH + SCROLL_BAR + 4, height - BAG_TOP - 8 - 76 - 12)
			grid.ScrollingEnabled = true
			detail.Position = UDim2.fromOffset(BAG_LEFT, height - 76 - 12)
			return
		end
		local rows = BAG_ROWS
		local value
		while true do
			value = math.min(1, (view.Y - 16) / panelHeight(rows), (view.X - 24) / PANEL_WIDTH)
			if not TOUCH or CELL * value >= MIN_TOUCH_CELL or rows <= MIN_ROWS then
				break
			end
			rows -= 1
		end
		layoutRows(rows)
		scale.Scale = value
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)

	-- Aviso de botín: arriba de la barra de habilidades.
	local toast = Instance.new("TextLabel")
	toast.Name = "Toast"
	toast.Text = ""
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Position = UDim2.new(0.5, 0, 1, -180)
	toast.Size = UDim2.fromOffset(420, 30)
	toast.BackgroundTransparency = 1
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = 18
	toast.TextStrokeTransparency = 0.3
	toast.RichText = true
	toast.TextTransparency = 1
	toast.TextStrokeTransparency = 1
	toast.Parent = gui

	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	return {
		gui = gui,
		panel = panel,
		slots = slots,
		cells = cells,
		stats = stats,
		count = count,
		detail = detail,
		detailName = detailName,
		detailInfo = detailInfo,
		detailStats = detailStats,
		action = action,
		toast = toast,
		toggle = toggle,
	}
end

local toastStamp = 0

local function showLoot(item: Items.Item, given: boolean)
	local rarity = Items.Rarities[item.Rarity]
	local itemName = Locale.T("Loot.ItemRarity", { name = Items.NameOf(item), rarity = Items.RarityName(item.Rarity) })
	local name = `<font color="#{rarity.Color:ToHex()}">{itemName}</font>`
	ui.toast.Text = Locale.T(if given then "Loot.Received" else "Loot.Lost", { item = name })
	ui.toast.TextColor3 = if given then TEXT else BLOCKED
	if given then
		FeedbackController.PlayLoot(item.Rarity)
	else
		FeedbackController.PlayUi("Error") -- mochila llena
	end
	ui.toast.TextTransparency = 0
	ui.toast.TextStrokeTransparency = 0.3
	local stamp = os.clock()
	toastStamp = stamp
	task.delay(TOAST_HOLD, function()
		if toastStamp == stamp then
			TweenService:Create(ui.toast, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
				:Play()
		end
	end)
end

local changedListeners: { () -> () } = {}

-- Ítems de la mochila (lo último que mandó el servidor).
function InventoryController.Bag(): { Items.Item }
	return inventory
end

-- Avisa cada vez que llega la mochila nueva.
function InventoryController.OnChanged(listener: () -> ())
	table.insert(changedListeners, listener)
end

function InventoryController.IsOpen(): boolean
	return ui ~= nil and ui.panel.Visible
end

function InventoryController:Start()
	ui = buildUi()
	player:GetAttributeChangedSignal("OpenPanel"):Connect(onOpenPanelChanged)

	Remotes.Event("InventorySync").OnClientEvent:Connect(function(newInventory, newEquipped)
		inventory = newInventory
		equipped = newEquipped
		render()
		for _, listener in changedListeners do
			task.spawn(listener)
		end
	end)
	Remotes.Event("LootReceived").OnClientEvent:Connect(showLoot)
	for _, name in
		{
			"StatMain",
			"StatStamina",
			"StatHealth",
			"StatArmor",
			"StatCrit",
			"StatHaste",
			"Spec",
			"GearPower",
			"Level",
			"Class",
			"Gold",
		}
	do
		player:GetAttributeChangedSignal(name):Connect(render)
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "Inventory") then
			setOpen(not ui.panel.Visible)
		end
	end)

	Remotes.Event("RequestInventory"):FireServer()
end

return InventoryController
