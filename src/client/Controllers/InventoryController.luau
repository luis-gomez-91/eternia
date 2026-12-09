--!strict
-- Panel de inventario (tecla I por defecto o botón "Mochila"): a la izquierda el
-- personaje en 3D rodeado de las 8 ranuras de equipo, con las stats debajo; a la
-- derecha la mochila de 40 espacios. En táctil son dos pestañas (Personaje y
-- Mochila) y las stats van al costado del personaje.
-- Al tocar un ítem se ve su detalle, comparado con lo que hay puesto en esa
-- ranura, con el botón para equiparlo o quitarlo. El servidor decide: el panel
-- solo pide (EquipItem, UnequipItem) y se redibuja con lo que llega por
-- InventorySync.
--
-- También muestra los avisos de botín (LootReceived y LootExtras) arriba de la
-- barra, uno encima de otro, y el oro del jugador (atributo Gold) junto a los
-- espacios de la mochila. Los materiales no ocupan la mochila: en PC se ven
-- debajo de ella cuando no hay un ítem elegido; en táctil, en su pestaña. La mochila
-- también la usa el diálogo de vender y desmontar (InventoryController.Bag).
-- Un ítem de la mochila se puede tirar (desde Raro, pulsando dos veces) o
-- proteger con candado (ItemAction); el candado se ve en su celda.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local ItemIcons = require(ReplicatedStorage.Shared.Data.ItemIcons)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local MobLoot = require(ReplicatedStorage.Shared.Data.MobLoot)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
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
-- El personaje con sus ranuras: casco, hombreras y pechera a la izquierda, guantes,
-- botas y amuleto a la derecha, y las manos debajo.
local DOLL_WIDTH = 300
local HEADER = 36
local SLOT_STEP = CELL + 6
local WEAPON_TOP = HEADER + 3 * SLOT_STEP
local DOLL_HEIGHT = WEAPON_TOP + SLOT_STEP
local STATS_HEIGHT = 96
local BAG_LEFT = if TOUCH then 16 else 16 + DOLL_WIDTH + 18
local PANEL_WIDTH = BAG_LEFT + BAG_WIDTH + SCROLL_BAR + 32
local TURN = 45 -- grados que gira el personaje por toque
local SLOT_SPOTS: { [string]: UDim2 } = {
	Helmet = UDim2.fromOffset(2, HEADER),
	Shoulders = UDim2.fromOffset(2, HEADER + SLOT_STEP),
	Chest = UDim2.fromOffset(2, HEADER + 2 * SLOT_STEP),
	Gloves = UDim2.fromOffset(DOLL_WIDTH - CELL - 2, HEADER),
	Boots = UDim2.fromOffset(DOLL_WIDTH - CELL - 2, HEADER + SLOT_STEP),
	Amulet = UDim2.fromOffset(DOLL_WIDTH - CELL - 2, HEADER + 2 * SLOT_STEP),
	MainHand = UDim2.fromOffset(DOLL_WIDTH / 2 - CELL - 3, WEAPON_TOP),
	OffHand = UDim2.fromOffset(DOLL_WIDTH / 2 + 3, WEAPON_TOP),
}
local ACTION_HEIGHT = if TOUCH then 60 else 40
local CLOSE_SIZE = if TOUCH then 44 else 32
-- Alto del detalle, y con el efecto de un arma única. En PC siempre hay lugar
-- para el efecto; en táctil, la mochila se achica solo cuando lo tiene.
local DETAIL_HEIGHT = 76
local EFFECT_HEIGHT = 32
local DETAIL_SPACE = if TOUCH then DETAIL_HEIGHT else DETAIL_HEIGHT + EFFECT_HEIGHT
local TAB_STEP = 108 -- pestañas de táctil
local MATERIAL_ROW = if TOUCH then 44 else 24 -- ícono y alto de cada material
local MATERIAL_COLUMNS = if TOUCH then 2 else 3
local TOAST_ICON = 22

local function bagHeight(rows: number): number
	return rows * (CELL + CELL_GAP) - CELL_GAP
end

local function detailTop(rows: number): number
	return BAG_TOP + bagHeight(rows) + 8
end

local function panelHeight(rows: number): number
	return detailTop(rows) + DETAIL_SPACE + 12
end
local DARK = Color3.fromRGB(25, 25, 30)
local PANEL = Color3.fromRGB(38, 34, 32)
local CELL_COLOR = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(160, 150, 140)
local BETTER = Color3.fromRGB(110, 220, 120)
local WORSE = Color3.fromRGB(255, 110, 100)
local BLOCKED = Color3.fromRGB(255, 140, 120)
local TITLE = Color3.fromRGB(230, 190, 90)
local TOAST_HOLD = 3
local TOAST_MAX = 4 -- avisos a la vez; al pasarse, sale el más viejo
local CONFIRM_TIME = 3 -- segundos para pulsar otra vez "Tirar"
local LOCK_COLOR = Color3.fromRGB(240, 200, 90)
local DISCARD_ARMED = Color3.fromRGB(170, 60, 50)
-- Botones de candado y tirar del detalle: en táctil, de 44 px lado a lado.
local TOOL = if TOUCH then 44 else 30
local TOOLS_WIDTH = if TOUCH then 2 * TOOL + 6 else TOOL

-- Lo que suma un ítem, en el orden en que se muestra. Las que son porcentaje.
local STAT_ORDER = { "Main", "Stamina", "Armor", "Crit", "Haste" }
local PERCENT = { Armor = true, Crit = true, Haste = true }

local player = Players.LocalPlayer

local InventoryController = {}

local inventory: { Items.Item } = {}
local equipped: { [string]: Items.Item } = {}
local materials: { [string]: number } = {}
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
	if Items.BagAfterEquip(item, #inventory, equipped) > Items.InventorySize then
		return Locale.T("Inventory.NoRoom")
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

-- Candado dibujado (sin imagen que subir): arco arriba y cuerpo abajo.
local function padlock(parent: Instance, size: number, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Padlock"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local shackle = Instance.new("Frame")
	shackle.Name = "Shackle"
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.Position = UDim2.fromScale(0.5, 0.04)
	shackle.Size = UDim2.fromScale(0.52, 0.6)
	shackle.BackgroundTransparency = 1
	shackle.Parent = holder
	Instance.new("UICorner", shackle).CornerRadius = UDim.new(0.5, 0)
	local ring = Instance.new("UIStroke")
	ring.Thickness = math.max(1.5, size * 0.11)
	ring.Color = color
	ring.Parent = shackle
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 1)
	body.Size = UDim2.fromScale(0.8, 0.55)
	body.BackgroundColor3 = color
	body.BorderSizePixel = 0
	body.ZIndex = 2
	body.Parent = holder
	corner(body, math.max(1, math.floor(size * 0.1)))
	return holder
end

-- Tacho dibujado: tapa, asa y cuerpo con dos rayas.
local function trashCan(parent: Instance, size: number, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Trash"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local function bar(name: string, position: UDim2, barSize: UDim2, anchor: Vector2): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.AnchorPoint = anchor
		frame.Position = position
		frame.Size = barSize
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		frame.Parent = holder
		return frame
	end
	bar("Handle", UDim2.fromScale(0.5, 0.04), UDim2.fromScale(0.3, 0.1), Vector2.new(0.5, 0))
	bar("Lid", UDim2.fromScale(0.5, 0.14), UDim2.fromScale(0.86, 0.1), Vector2.new(0.5, 0))
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 0.98)
	body.Size = UDim2.fromScale(0.62, 0.68)
	body.BackgroundTransparency = 1
	body.Parent = holder
	local outline = Instance.new("UIStroke")
	outline.Thickness = math.max(1.5, size * 0.09)
	outline.Color = color
	outline.Parent = body
	for i, x in { 0.36, 0.64 } do
		bar(`Line{i}`, UDim2.fromScale(x, 0.42), UDim2.new(0, math.max(1, size * 0.07), 0.42, 0), Vector2.new(0.5, 0))
	end
	return holder
end

type Square = {
	button: TextButton,
	icon: ImageLabel,
	text: TextLabel, -- sin ítem, el nombre de la ranura; con ítem, su nivel
	note: TextLabel, -- "no suma"
	stroke: UIStroke,
	lock: Frame, -- candado chico en la esquina
}

type Ui = {
	gui: ScreenGui,
	panel: Frame,
	slots: { [string]: Square },
	cells: { Square },
	who: TextLabel,
	basic: TextLabel,
	combat: TextLabel,
	viewport: ViewportFrame,
	count: TextLabel,
	detail: Frame,
	detailName: TextLabel,
	detailInfo: TextLabel,
	detailStats: TextLabel,
	detailEffect: TextLabel,
	action: TextButton,
	actionOffHand: TextButton,
	lockButton: TextButton,
	discardButton: TextButton,
	layoutActions: (both: boolean, tools: boolean) -> (),
	materials: Frame,
	materialsList: ScrollingFrame,
	materialsEmpty: TextLabel,
	toasts: Frame,
	toggle: TextButton,
	fitContent: () -> (), -- táctil: el alto cambia con el detalle
}

local ui: Ui
local turned = 0
-- "Tirar" pulsado una vez en un ítem desde Raro: espera la segunda.
local armed: { id: string, untilTime: number }? = nil
local portrait: Model? = nil

local function turnPortrait()
	if portrait then
		-- La cámara mira hacia +Z: el personaje la mira de frente con giro 0.
		portrait:PivotTo(CFrame.Angles(0, math.rad(turned), 0))
	end
end

-- Copia el personaje, con lo que lleva puesto, dentro del recuadro 3D.
local function drawPortrait()
	if not ui or not ui.panel.Visible then
		return
	end
	local world = ui.viewport:FindFirstChildOfClass("WorldModel") :: WorldModel
	world:ClearAllChildren()
	portrait = nil
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return
	end
	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	for _, child in copy:GetDescendants() do
		if child:IsA("LuaSourceContainer") or child:IsA("LayerCollector") or child:IsA("Sound") then
			child:Destroy()
		end
	end
	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	copy.PrimaryPart = root
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	copy.Parent = world
	portrait = copy
	turnPortrait()
end

local function paint(square: Square, item: Items.Item?, emptyText: string, dim: boolean)
	square.note.Visible = false
	square.lock.Visible = item ~= nil and item.Locked == true
	if not item then
		square.icon.Image = ""
		square.text.Text = emptyText
		square.text.TextColor3 = MUTED
		square.text.Position = UDim2.fromScale(0, 0)
		square.text.Size = UDim2.fromScale(1, 1)
		square.stroke.Color = DARK
		square.stroke.Transparency = 0.5
		return
	end
	local color = Items.Rarities[item.Rarity].Color
	square.icon.Image = ItemIcons.Of(item)
	square.icon.ImageColor3 = if dim then Color3.fromRGB(110, 110, 110) else Color3.new(1, 1, 1)
	square.text.Text = Locale.T("Hud.Level", { level = item.Level })
	square.text.TextColor3 = if dim then MUTED else TEXT
	square.text.Position = UDim2.new(0, 0, 1, -16)
	square.text.Size = UDim2.new(1, 0, 0, 14)
	square.stroke.Color = color
	square.stroke.Transparency = if dim then 0.5 else 0
end

-- Lo que suma el ítem, con la diferencia contra lo que saldría (un arma de dos
-- manos saca también la secundaria), y si reemplaza algo.
local function compare(item: Items.Item, inBag: boolean): (string, boolean)
	local level = Progression.LevelOf(player)
	local class = Classes[classId()]
	local armor = if class then class.Armor else "Cloth"
	local stats = Items.StatsOf(item, level, armor)
	local other = if inBag then equipped[item.Slot] else nil
	local displaced = if inBag then Items.Displaced(item, equipped) else nil
	local otherStats: { [string]: number } = {}
	for _, old in { other or false, displaced or false } :: { any } do
		if old and Items.FitsClass(old, classId()) then
			for stat, value in Items.StatsOf(old, level, armor) :: any do
				otherStats[stat] = (otherStats[stat] or 0) + value
			end
		end
	end
	local parts = {}
	for _, stat in STAT_ORDER do
		local value = shown(stat, (stats :: any)[stat])
		local before = shown(stat, otherStats[stat] or 0)
		if value == 0 and before == 0 then
			continue
		end
		local line = `{statName(stat)} +{Locale.Number(value)}{if PERCENT[stat] then "%" else ""}`
		if inBag then
			local diff = math.round((value - before) * 10) / 10
			if diff ~= 0 then
				local color = if diff > 0 then BETTER else WORSE
				local hex = color:ToHex()
				line ..= ` <font color="#{hex}">({if diff > 0 then "+" else ""}{Locale.Number(diff)})</font>`
			end
		end
		table.insert(parts, line)
	end
	return table.concat(parts, " · "), other ~= nil or displaced ~= nil
end

local function setAction(button: TextButton, text: string, active: boolean)
	button.Text = text
	button.Active = active
	button.BackgroundColor3 = if active then Color3.fromRGB(70, 130, 80) else Color3.fromRGB(70, 60, 55)
	button.TextColor3 = if active then TEXT else BLOCKED
end

local function render()
	if not ui then
		return
	end
	-- Ranuras de equipo
	for slot, square in ui.slots do
		local item = equipped[slot]
		local works = item ~= nil and Items.FitsClass(item, classId())
		paint(square, item, Items.SlotName(slot :: Items.Slot), item ~= nil and not works)
		if item and not works then
			-- Quedó de otra clase: se avisa encima del ícono que no suma.
			square.note.Visible = true
			square.stroke.Color = WORSE
			square.stroke.Transparency = 0
		end
		local isSelected = selected ~= nil and selected.kind == "Slot" and selected.id == slot
		square.stroke.Thickness = if isSelected then 3 else 1.5
	end
	-- Mochila
	for i, cell in ui.cells do
		local item = inventory[i]
		paint(cell, item, "", item ~= nil and blockReason(item) ~= nil)
		local isSelected = selected ~= nil and selected.kind == "Bag" and item ~= nil and item.Id == selected.id
		cell.stroke.Thickness = if isSelected then 3 else 1.5
	end
	-- Materiales e Insignias: ícono, nombre y cuántos.
	for _, child in ui.materialsList:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local owned = 0
	local function addMaterial(icon: string, name: string, amount: number)
		owned += 1
		local entry = Instance.new("Frame")
		entry.Name = "Material"
		entry.BackgroundTransparency = 1
		entry.LayoutOrder = owned
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromOffset(MATERIAL_ROW, MATERIAL_ROW)
		image.BackgroundColor3 = CELL_COLOR
		image.Image = icon
		image.Parent = entry
		corner(image, 6)
		local text = label(entry, `{name} <b>{Locale.Number(amount)}</b>`, if TOUCH then 15 else 13)
		text.RichText = true
		text.Position = UDim2.fromOffset(MATERIAL_ROW + 6, 0)
		text.Size = UDim2.new(1, -(MATERIAL_ROW + 6), 1, 0)
		shrinkToFit(text, 9)
		entry.Parent = ui.materialsList
	end
	local insignias = player:GetAttribute("Insignias")
	if typeof(insignias) == "number" and insignias > 0 then
		addMaterial(ItemIcons.Insignias, Locale.T("Currency.Insignias"), insignias)
	end
	for _, id in MobLoot.MaterialOrder do
		local amount = materials[id]
		if amount and amount > 0 then
			addMaterial(ItemIcons.Material[id] or "", Locale.T(`Material.{id}`), amount)
		end
	end
	ui.materialsEmpty.Visible = owned == 0
	local gold = player:GetAttribute("Gold")
	ui.count.Text = Locale.T("Inventory.Count", { count = #inventory, max = Items.InventorySize })
		.. "   "
		.. Locale.T("Inventory.Gold", { gold = Locale.Number(if typeof(gold) == "number" then gold else 0) })
	-- Quién es y sus stats
	local who = { Locale.T("Hud.Level", { level = Progression.LevelOf(player) }) }
	if classId() ~= "" then
		table.insert(who, Locale.T(`Class.{classId()}`))
	end
	local spec = player:GetAttribute("Spec")
	if typeof(spec) == "string" and spec ~= "" then
		table.insert(who, Locale.T(`Spec.{spec}`))
	end
	ui.who.Text = `{player.DisplayName}\n<font color="#{MUTED:ToHex()}">{table.concat(who, " · ")}</font>`
	local function attr(name: string): number
		local v = player:GetAttribute(name)
		return if typeof(v) == "number" then v else 0
	end
	local function titled(key: string, lines: { string }): string
		return `<font color="#{TITLE:ToHex()}">{Locale.T(key)}</font>\n{table.concat(lines, "\n")}`
	end
	ui.basic.Text = titled("Inventory.Basic", {
		statText("Main", attr("StatMain")),
		statText("Stamina", attr("StatStamina")),
		`{Locale.T("Stat.Health")} {Locale.Number(math.floor(attr("StatHealth")))}`,
		statText("Armor", attr("StatArmor")),
	})
	ui.combat.Text = titled("Inventory.Combat", {
		statText("Crit", attr("StatCrit")),
		statText("Haste", attr("StatHaste")),
		`{Locale.T("Stat.Power")} {Locale.Number(attr("GearPower"))}`,
	})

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
	ui.detailEffect.Text = item and Uniques.EffectText(item) or ""
	if not TOUCH then
		ui.materials.Visible = item == nil
	end
	ui.fitContent()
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
	local inBag = current.kind == "Bag"
	-- Un arma de una mano del Warrior también puede ir en la secundaria.
	local second = if inBag
			and Items.CanOffHand(item)
			and Items.FitsClass(item, classId())
		then Items.ToOffHand(item)
		else nil
	local statLines, swaps = compare(item, inBag)
	if second then
		local secondLines = compare(second, true)
		statLines ..= `\n<font color="#{MUTED:ToHex()}">{Locale.T("Inventory.OffHand")}:</font> {secondLines}`
	end
	ui.detailStats.Text = statLines

	if not inBag then
		setAction(ui.action, Locale.T("Inventory.Unequip"), #inventory < Items.InventorySize)
	else
		local reason = blockReason(item)
		setAction(ui.action, reason or Locale.T(if swaps then "Inventory.Swap" else "Inventory.Equip"), reason == nil)
	end
	if second then
		local reason = blockReason(second)
		setAction(ui.actionOffHand, reason or Locale.T("Inventory.OffHand"), reason == nil)
	end
	ui.layoutActions(second ~= nil, inBag)
	if inBag then
		local glyph = ui.lockButton:FindFirstChild("Padlock")
		local color = if item.Locked then LOCK_COLOR else MUTED
		for _, part in glyph and glyph:GetDescendants() or {} do
			if part:IsA("Frame") and part.BackgroundTransparency < 1 then
				part.BackgroundColor3 = color
			elseif part:IsA("UIStroke") then
				part.Color = color
			end
		end
		local isArmed = armed ~= nil and armed.id == item.Id and os.clock() < armed.untilTime
		ui.discardButton.BackgroundColor3 = if isArmed then DISCARD_ARMED else CELL_COLOR
		ui.discardButton.AutoButtonColor = not item.Locked
		local trash = ui.discardButton:FindFirstChild("Trash")
		for _, part in trash and trash:GetDescendants() or {} do
			if part:IsA("Frame") and part.BackgroundTransparency < 1 then
				part.BackgroundColor3 = if item.Locked then MUTED else TEXT
			elseif part:IsA("UIStroke") then
				part.Color = if item.Locked then MUTED else TEXT
			end
		end
	end
end

local function setOpen(open: boolean)
	if ui.panel.Visible ~= open then
		FeedbackController.PlayUi(if open then "Open" else "Close")
	end
	ui.panel.Visible = open
	ui.toggle.Visible = not open -- abierto, se cierra con la X
	if open then
		render()
		drawPortrait()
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

	if not TOUCH then
		local title = label(panel, Locale.T("Inventory.Title"), 20)
		title.Position = UDim2.fromOffset(16, 10)
		title.Size = UDim2.fromOffset(200, 26)
	end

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

	-- Un cuadro con ícono: una ranura de equipo o un espacio de la mochila.
	local function square(parent: Instance, name: string): Square
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.Size = UDim2.fromOffset(CELL, CELL)
		button.BackgroundColor3 = CELL_COLOR
		button.Parent = parent
		corner(button, 6)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromOffset(2, 2)
		icon.Size = UDim2.new(1, -4, 1, -4)
		icon.Parent = button
		corner(icon, 5)
		local text = label(button, "", if TOUCH then 13 else 11)
		shrinkToFit(text, 7)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.TextStrokeTransparency = 0.2
		local note = label(button, Locale.T("Inventory.NoBonus"), 11, WORSE)
		note.Size = UDim2.new(1, 0, 0, 16)
		note.TextXAlignment = Enum.TextXAlignment.Center
		note.TextStrokeTransparency = 0
		shrinkToFit(note, 8)
		note.Visible = false
		local lockSize = if TOUCH then 16 else 13
		local lock = padlock(button, lockSize, LOCK_COLOR)
		lock.AnchorPoint = Vector2.new(1, 0)
		lock.Position = UDim2.new(1, -3, 0, 3)
		lock.ZIndex = 3
		lock.Visible = false
		return { button = button, icon = icon, text = text, note = note, stroke = stroke, lock = lock }
	end

	-- Personaje, ranuras y stats: a la izquierda en PC, en su pestaña en táctil.
	local character = Instance.new("ScrollingFrame")
	character.Name = "Equipment"
	character.BackgroundTransparency = 1
	character.BorderSizePixel = 0
	character.Position = UDim2.fromOffset(15, BAG_TOP - 1)
	character.CanvasSize = UDim2.fromOffset(0, if TOUCH then DOLL_HEIGHT + 4 else DOLL_HEIGHT + STATS_HEIGHT + 4)
	character.ScrollingDirection = Enum.ScrollingDirection.Y
	character.ScrollBarThickness = 4
	character.ScrollBarImageColor3 = MUTED
	character.Parent = panel

	-- El personaje y sus ranuras van juntos, para achicarlos a la vez si no entran.
	local doll = Instance.new("Frame")
	doll.Name = "Doll"
	doll.BackgroundTransparency = 1
	doll.Size = UDim2.fromOffset(DOLL_WIDTH, DOLL_HEIGHT)
	doll.Parent = character
	local dollScale = Instance.new("UIScale")
	dollScale.Parent = doll

	local who = label(doll, "", 14)
	who.RichText = true
	who.TextXAlignment = Enum.TextXAlignment.Center
	who.Size = UDim2.fromOffset(DOLL_WIDTH, HEADER - 4)
	shrinkToFit(who, 9)

	local viewport = Instance.new("ViewportFrame")
	viewport.Position = UDim2.fromOffset(CELL + 10, HEADER)
	viewport.Size = UDim2.fromOffset(DOLL_WIDTH - 2 * (CELL + 10), 3 * SLOT_STEP - 6)
	viewport.BackgroundColor3 = DARK
	viewport.Ambient = Color3.fromRGB(180, 175, 170)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.4, -0.6, 0.7)
	viewport.Parent = doll
	corner(viewport, 8)
	Instance.new("WorldModel").Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.3, -13), Vector3.new(0, -0.1, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	for _, turn in { { "<", -TURN, 2 }, { ">", TURN, DOLL_WIDTH - CELL - 2 } } do
		local button = Instance.new("TextButton")
		button.Name = if turn[1] == "<" then "TurnLeft" else "TurnRight"
		button.Text = turn[1] :: string
		button.Position = UDim2.fromOffset(turn[3] :: number, WEAPON_TOP)
		button.Size = UDim2.fromOffset(CELL, CELL)
		button.BackgroundColor3 = DARK
		button.Font = Enum.Font.GothamBlack
		button.TextSize = 20
		button.TextColor3 = TEXT
		button.Parent = doll
		corner(button, 8)
		button.Activated:Connect(function()
			turned += turn[2] :: number
			FeedbackController.PlayUi("Click")
			turnPortrait()
		end)
	end

	local slots = {}
	for _, slot in Items.SlotOrder do
		local entry = square(doll, `Slot{slot}`)
		entry.button.Position = SLOT_SPOTS[slot]
		entry.button.Activated:Connect(function()
			selected = if equipped[slot] then { kind = "Slot", id = slot } else nil
			FeedbackController.PlayUi("Click")
			render()
		end)
		slots[slot] = entry
	end

	-- Stats en dos columnas: debajo del personaje en PC, al costado en táctil.
	local function statsColumn(index: number): TextLabel
		local l = label(character, "", 13)
		l.RichText = true
		l.TextYAlignment = Enum.TextYAlignment.Top
		local width = if TOUCH then (BAG_WIDTH - DOLL_WIDTH - 24) / 2 else DOLL_WIDTH / 2 - 4
		local left = if TOUCH then DOLL_WIDTH + 16 else 4
		l.Position = UDim2.fromOffset(left + index * (width + 4), if TOUCH then HEADER else DOLL_HEIGHT + 4)
		l.Size = UDim2.fromOffset(width, STATS_HEIGHT)
		return l
	end
	local basic = statsColumn(0)
	local combat = statsColumn(1)

	-- Mochila, a la derecha.
	local count = label(panel, "", 14, MUTED)
	count.Position = UDim2.fromOffset(BAG_LEFT, 16)
	count.Size = UDim2.fromOffset(BAG_WIDTH - CLOSE_SIZE - 8, 20)
	if TOUCH then
		local left = 3 * TAB_STEP + 4
		count.Position = UDim2.fromOffset(BAG_LEFT + left, 12)
		count.Size = UDim2.fromOffset(BAG_WIDTH - left - CLOSE_SIZE - 8, 20)
		shrinkToFit(count, 9)
	end
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Bag"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromOffset(BAG_LEFT, BAG_TOP)
	grid.CanvasSize = UDim2.fromOffset(0, bagHeight(BAG_ROWS) + 6)
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ScrollBarThickness = SCROLL_BAR
	grid.ScrollBarImageColor3 = MUTED
	grid.Parent = panel
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL, CELL)
	layout.CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	-- Margen para que el borde de las celdas de la orilla no se recorte.
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 3)
	padding.PaddingTop = UDim.new(0, 3)
	padding.Parent = grid
	local cells = {}
	for i = 1, Items.InventorySize do
		local cell = square(grid, `Cell{i}`)
		cell.button.LayoutOrder = i
		cell.button.Activated:Connect(function()
			local item = inventory[i]
			selected = if item then { kind = "Bag", id = item.Id } else nil
			FeedbackController.PlayUi("Click")
			render()
		end)
		cells[i] = cell
	end

	-- Materiales: debajo de la mochila en PC (donde va el detalle), pestaña en táctil.
	local materialsFrame = Instance.new("Frame")
	materialsFrame.Name = "Materials"
	materialsFrame.BackgroundTransparency = 1
	materialsFrame.Size = UDim2.fromOffset(BAG_WIDTH, if TOUCH then 260 else DETAIL_SPACE)
	materialsFrame.Position = UDim2.fromOffset(BAG_LEFT, BAG_TOP + 6)
	materialsFrame.Parent = panel
	local titleSize = if TOUCH then 16 else 13
	label(materialsFrame, Locale.T("Inventory.TabMaterials"), titleSize, TITLE).Size = UDim2.new(1, 0, 0, titleSize + 4)
	-- Lista en columnas que baja si no entra (en PC hay lugar para 9 sin bajar).
	local materialsList = Instance.new("ScrollingFrame")
	materialsList.Name = "List"
	materialsList.BackgroundTransparency = 1
	materialsList.BorderSizePixel = 0
	materialsList.Position = UDim2.fromOffset(0, titleSize + 8)
	materialsList.Size = UDim2.new(1, 0, 1, -(titleSize + 8))
	materialsList.CanvasSize = UDim2.new()
	materialsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	materialsList.ScrollingDirection = Enum.ScrollingDirection.Y
	materialsList.ScrollBarThickness = if TOUCH then 6 else 4
	materialsList.Parent = materialsFrame
	local materialsGrid = Instance.new("UIGridLayout")
	materialsGrid.CellSize = UDim2.new(1 / MATERIAL_COLUMNS, -8, 0, MATERIAL_ROW)
	materialsGrid.CellPadding = UDim2.fromOffset(8, 4)
	materialsGrid.SortOrder = Enum.SortOrder.LayoutOrder
	materialsGrid.Parent = materialsList
	local materialsEmpty = label(materialsFrame, Locale.T("Inventory.NoMaterials"), if TOUCH then 16 else 13, MUTED)
	materialsEmpty.Name = "Empty"
	materialsEmpty.Position = materialsList.Position
	materialsEmpty.Size = UDim2.new(1, 0, 0, 40)
	materialsEmpty.TextYAlignment = Enum.TextYAlignment.Top

	-- En táctil el personaje y la mochila no entran juntos: van en pestañas.
	if TOUCH then
		local tabs: { [string]: TextButton } = {}
		local function show(name: string)
			character.Visible = name == "Character"
			grid.Visible = name == "Bag"
			count.Visible = name == "Bag"
			materialsFrame.Visible = name == "Materials"
			for id, tab in tabs do
				tab.BackgroundColor3 = if id == name then CELL_COLOR else DARK
				tab.TextColor3 = if id == name then TEXT else MUTED
			end
		end
		for index, name in { "Character", "Bag", "Materials" } do
			local tab = Instance.new("TextButton")
			tab.Name = `Tab{name}`
			tab.Text = Locale.T(`Inventory.Tab{name}`)
			tab.Position = UDim2.fromOffset(16 + (index - 1) * TAB_STEP, 4)
			tab.Size = UDim2.fromOffset(TAB_STEP - 6, 36)
			tab.Font = Enum.Font.GothamBold
			tab.TextSize = 15
			tab.Parent = panel
			corner(tab, 8)
			tab.Activated:Connect(function()
				FeedbackController.PlayUi("Click")
				show(name)
			end)
			tabs[name] = tab
		end
		show("Bag")
	else
		character.Size = UDim2.fromOffset(DOLL_WIDTH + 8, panelHeight(BAG_ROWS) - BAG_TOP - 8)
	end

	-- Detalle del ítem elegido, abajo a la derecha.
	local detail = Instance.new("Frame")
	detail.Name = "Detail"
	detail.Size = UDim2.fromOffset(BAG_WIDTH, DETAIL_SPACE)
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
	shrinkToFit(detailStats, 9)
	local detailEffect = label(detail, "", 12, TITLE)
	detailEffect.Position = UDim2.fromOffset(10, DETAIL_HEIGHT - 2)
	detailEffect.TextYAlignment = Enum.TextYAlignment.Top
	shrinkToFit(detailEffect, 9)
	local function actionButton(name: string): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 14
		button.TextWrapped = true
		button.Parent = detail
		corner(button, 8)
		button.Activated:Connect(function()
			local current = selected
			if not current then
				return
			end
			if not button.Active then
				FeedbackController.PlayUi("Error")
				return
			end
			FeedbackController.PlayUi("Click")
			if current.kind == "Bag" then
				Remotes.Event("EquipItem"):FireServer(current.id, name == "ActionOffHand")
			else
				Remotes.Event("UnequipItem"):FireServer(current.id)
			end
			selected = nil
		end)
		return button
	end
	local action = actionButton("Action")
	local actionOffHand = actionButton("ActionOffHand")

	-- Candado y tirar (solo ítems de la mochila), a la izquierda de los botones.
	local function toolButton(name: string): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Size = UDim2.fromOffset(TOOL, TOOL)
		button.BackgroundColor3 = CELL_COLOR
		button.Parent = detail
		corner(button, 6)
		return button
	end
	local lockButton = toolButton("Lock")
	local lockGlyph = padlock(lockButton, math.floor(TOOL * 0.55), TEXT)
	lockGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
	lockGlyph.Position = UDim2.fromScale(0.5, 0.5)
	local discardButton = toolButton("Discard")
	local trash = trashCan(discardButton, math.floor(TOOL * 0.6), TEXT)
	trash.AnchorPoint = Vector2.new(0.5, 0.5)
	trash.Position = UDim2.fromScale(0.5, 0.5)

	local function selectedBagItem(): Items.Item?
		local current = selected
		if not current or current.kind ~= "Bag" then
			return nil
		end
		for _, item in inventory do
			if item.Id == current.id then
				return item
			end
		end
		return nil
	end
	lockButton.Activated:Connect(function()
		local item = selectedBagItem()
		if not item then
			return
		end
		FeedbackController.PlayUi("Click")
		local id, value = item.Id, not item.Locked
		task.spawn(function()
			Remotes.Function("ItemAction"):InvokeServer("Lock", id, value)
		end)
	end)
	discardButton.Activated:Connect(function()
		local item = selectedBagItem()
		if not item then
			return
		end
		local itemName = InventoryController.ItemText(item)
		if item.Locked then
			FeedbackController.PlayUi("Error")
			InventoryController.Toast(Locale.T("Inventory.LockedNote"), BLOCKED)
			return
		end
		local now = os.clock()
		local current = armed
		if Items.ConfirmDiscard(item) and not (current and current.id == item.Id and now < current.untilTime) then
			armed = { id = item.Id, untilTime = now + CONFIRM_TIME }
			discardButton.BackgroundColor3 = DISCARD_ARMED
			FeedbackController.PlayUi("Click")
			InventoryController.Toast(Locale.T("Inventory.DiscardConfirm", { item = itemName }), BLOCKED)
			task.delay(CONFIRM_TIME, function()
				if armed and armed.id == item.Id and os.clock() >= armed.untilTime then
					armed = nil
					discardButton.BackgroundColor3 = CELL_COLOR
				end
			end)
			return
		end
		armed = nil
		discardButton.BackgroundColor3 = CELL_COLOR
		selected = nil
		local id = item.Id
		task.spawn(function()
			local ok, done = pcall(function()
				return Remotes.Function("ItemAction"):InvokeServer("Discard", id)
			end)
			if ok and done then
				FeedbackController.PlayUi("Click")
				InventoryController.Toast(Locale.T("Loot.Discarded", { item = itemName }), TEXT)
			else
				FeedbackController.PlayUi("Error")
			end
		end)
	end)

	-- Con dos botones: uno sobre otro, y en táctil lado a lado para no achicarlos.
	-- `tools`: con candado y tirar (un ítem de la mochila).
	local function layoutActions(both: boolean, tools: boolean)
		actionOffHand.Visible = both
		lockButton.Visible = tools
		discardButton.Visible = tools
		local actionsWidth = if both and TOUCH then 224 else 140
		local textWidth = detailText
		if both and TOUCH then
			local width = 104
			action.Position = UDim2.new(1, -16 - width, 0.5, 0)
			action.Size = UDim2.fromOffset(width, ACTION_HEIGHT)
			actionOffHand.Position = UDim2.new(1, -10, 0.5, 0)
			actionOffHand.Size = action.Size
			textWidth = BAG_WIDTH - 2 * width - 36
		elseif both then
			action.Position = UDim2.new(1, -10, 0.5, -18)
			action.Size = UDim2.fromOffset(130, 32)
			actionOffHand.Position = UDim2.new(1, -10, 0.5, 18)
			actionOffHand.Size = action.Size
		else
			action.Position = UDim2.new(1, -10, 0.5, 0)
			action.Size = UDim2.fromOffset(130, ACTION_HEIGHT)
		end
		if tools then
			local right = -actionsWidth - 6
			if TOUCH then
				discardButton.Position = UDim2.new(1, right, 0.5, 0)
				lockButton.Position = UDim2.new(1, right - TOOL - 6, 0.5, 0)
			else
				lockButton.Position = UDim2.new(1, right, 0.5, -(TOOL / 2 + 2))
				discardButton.Position = UDim2.new(1, right, 0.5, TOOL / 2 + 2)
			end
			textWidth -= TOOLS_WIDTH + 6
		end
		detailName.Size = UDim2.fromOffset(textWidth, 20)
		detailInfo.Size = UDim2.fromOffset(textWidth, 16)
		detailStats.Size = UDim2.fromOffset(textWidth, 32)
		detailEffect.Size = UDim2.fromOffset(textWidth, EFFECT_HEIGHT - 4)
	end
	layoutActions(false, false)

	-- En táctil la mochila y el personaje usan todo el alto; con un ítem elegido
	-- dejan lugar al detalle.
	local function fitContent()
		if not TOUCH then
			return
		end
		local full = panel.Size.Y.Offset - BAG_TOP - 8
		local detailHeight = DETAIL_HEIGHT + (if detailEffect.Text ~= "" then EFFECT_HEIGHT else 0)
		detail.Size = UDim2.fromOffset(BAG_WIDTH, detailHeight)
		detail.Position = UDim2.fromOffset(BAG_LEFT, panel.Size.Y.Offset - detailHeight - 12)
		local height = if detail.Visible then full - detailHeight - 8 else full
		grid.Size = UDim2.fromOffset(BAG_WIDTH + SCROLL_BAR + 4, height)
		character.Size = UDim2.fromOffset(BAG_WIDTH + 8, height)
		local value = math.min(1, full / (DOLL_HEIGHT + 4))
		dollScale.Scale = value
		character.CanvasSize = UDim2.fromOffset(0, math.floor((DOLL_HEIGHT + 4) * value))
	end

	-- Filas de la mochila a la vista: el alto del panel depende de ellas.
	local function layoutRows(rows: number)
		grid.Size = UDim2.fromOffset(BAG_WIDTH + SCROLL_BAR + 4, bagHeight(rows) + 6)
		grid.ScrollingEnabled = rows < BAG_ROWS
		detail.Position = UDim2.fromOffset(BAG_LEFT, detailTop(rows))
		if not TOUCH then
			materialsFrame.Position = detail.Position
		end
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
			grid.ScrollingEnabled = true
			fitContent()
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

	-- Avisos de botín: arriba de la barra de habilidades, el más nuevo abajo.
	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.AnchorPoint = Vector2.new(0.5, 1)
	toasts.Position = UDim2.new(0.5, 0, 1, -180)
	toasts.Size = UDim2.fromOffset(420, TOAST_MAX * 24)
	toasts.BackgroundTransparency = 1
	toasts.Parent = gui
	local toastLayout = Instance.new("UIListLayout")
	toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
	toastLayout.Parent = toasts

	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	return {
		gui = gui,
		panel = panel,
		slots = slots,
		cells = cells,
		who = who,
		basic = basic,
		combat = combat,
		viewport = viewport,
		count = count,
		detail = detail,
		detailName = detailName,
		detailInfo = detailInfo,
		detailStats = detailStats,
		detailEffect = detailEffect,
		action = action,
		actionOffHand = actionOffHand,
		lockButton = lockButton,
		discardButton = discardButton,
		layoutActions = layoutActions,
		materials = materialsFrame,
		materialsList = materialsList,
		materialsEmpty = materialsEmpty,
		toasts = toasts,
		toggle = toggle,
		fitContent = fitContent,
	}
end

local toastCount = 0
local activeToasts: { GuiObject } = {}

-- Pone un aviso en la pila y lo apaga solo (textos e íconos).
local function pushToast(toast: GuiObject)
	if #activeToasts >= TOAST_MAX then
		table.remove(activeToasts, 1):Destroy()
	end
	toastCount += 1
	toast.Name = "Toast"
	toast.LayoutOrder = toastCount
	toast.Size = UDim2.new(1, 0, 0, 24)
	toast.Parent = ui.toasts
	table.insert(activeToasts, toast)
	task.delay(TOAST_HOLD, function()
		if not table.find(activeToasts, toast) then
			return -- ya salió para dejar lugar
		end
		local info = TweenInfo.new(0.6)
		local fade: Tween? = nil
		for _, part in { toast :: Instance, unpack(toast:GetDescendants()) } do
			if part:IsA("TextLabel") then
				fade = TweenService:Create(part, info, { TextTransparency = 1, TextStrokeTransparency = 1 })
			elseif part:IsA("ImageLabel") then
				fade = TweenService:Create(part, info, { ImageTransparency = 1 })
			else
				continue
			end
			(fade :: Tween):Play()
		end
		if fade then
			fade.Completed:Wait()
		end
		local index = table.find(activeToasts, toast)
		if index then
			table.remove(activeToasts, index)
			toast:Destroy()
		end
	end)
end

local function toastText(text: string, color: Color3): TextLabel
	local l = label(ui.toasts, text, 18, color)
	l.TextStrokeTransparency = 0.3
	l.RichText = true
	return l
end

-- Aviso de una línea que se apaga solo.
local function showToast(text: string, color: Color3)
	local toast = toastText(text, color)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	shrinkToFit(toast, 11)
	pushToast(toast)
end

-- Nombre del ítem con su rareza, en su color (texto enriquecido).
function InventoryController.ItemText(item: Items.Item): string
	local rarity = Items.Rarities[item.Rarity]
	local itemName = Locale.T("Loot.ItemRarity", { name = Items.NameOf(item), rarity = Items.RarityName(item.Rarity) })
	return `<font color="#{rarity.Color:ToHex()}">{itemName}</font>`
end

-- Aviso de una línea arriba de la barra (texto enriquecido).
function InventoryController.Toast(text: string, color: Color3?)
	showToast(text, color or TEXT)
end

-- `waiting`: no entró en la mochila y quedó en el suelo.
local function showLoot(item: Items.Item, given: boolean, waiting: boolean?)
	local name = InventoryController.ItemText(item)
	local key = if given then "Loot.Received" elseif waiting then "Loot.Waiting" else "Loot.Lost"
	showToast(Locale.T(key, { item = name }), if given then TEXT else BLOCKED)
	if given then
		FeedbackController.PlayLoot(item.Rarity)
	else
		FeedbackController.PlayUi("Error") -- mochila llena
	end
end

-- Oro y materiales de un mob, en una sola línea y sin sonido (caen seguido); cada
-- material con su ícono delante.
local function showExtras(gold: number, found: { string })
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = row
	local order = 0
	local function add(piece: GuiObject)
		order += 1
		piece.LayoutOrder = order
		piece.Parent = row
	end
	local function text(value: string)
		local l = toastText(value, TEXT)
		l.TextWrapped = false
		l.AutomaticSize = Enum.AutomaticSize.X
		l.Size = UDim2.fromScale(0, 1)
		add(l)
	end
	local parts = { "+" }
	if gold > 0 then
		table.insert(
			parts,
			`<font color="#{TITLE:ToHex()}">{Locale.T("Inventory.Gold", { gold = Locale.Number(gold) })}</font>`
		)
	end
	text(table.concat(parts, " "))
	for _, id in found do
		if order > 1 or gold > 0 then
			text("·")
		end
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromOffset(TOAST_ICON, TOAST_ICON)
		icon.Image = ItemIcons.Material[id] or ""
		corner(icon, 4)
		add(icon)
		text(Locale.T(`Material.{id}`))
	end
	pushToast(row)
end

local changedListeners: { () -> () } = {}

-- Ítems de la mochila (lo último que mandó el servidor).
function InventoryController.Bag(): { Items.Item }
	return inventory
end

-- Lo que suma un ítem que todavía no se tiene, con la diferencia contra lo puesto.
function InventoryController.Compare(item: Items.Item): string
	return (compare(item, true))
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
	-- Los íconos de materiales salen en avisos de pocos segundos: cargarlos antes.
	task.spawn(function()
		local icons = { ItemIcons.Insignias }
		for _, icon in ItemIcons.Material do
			table.insert(icons, icon)
		end
		ContentProvider:PreloadAsync(icons)
	end)
	player:GetAttributeChangedSignal("OpenPanel"):Connect(onOpenPanelChanged)

	Remotes.Event("InventorySync").OnClientEvent:Connect(function(newInventory, newEquipped)
		inventory = newInventory
		equipped = newEquipped
		render()
		-- El cuerpo y el arma cambian en el servidor un instante después.
		task.delay(0.3, drawPortrait)
		for _, listener in changedListeners do
			task.spawn(listener)
		end
	end)
	player.CharacterAppearanceLoaded:Connect(function()
		task.delay(0.5, drawPortrait)
	end)
	player:GetAttributeChangedSignal("Class"):Connect(function()
		task.delay(0.5, drawPortrait)
	end)
	Remotes.Event("LootReceived").OnClientEvent:Connect(showLoot)
	Remotes.Event("LootExtras").OnClientEvent:Connect(showExtras)
	Remotes.Event("MaterialsSync").OnClientEvent:Connect(function(newMaterials)
		materials = newMaterials
		render()
	end)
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
			"Insignias",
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
