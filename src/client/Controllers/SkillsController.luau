--!strict
-- Pantalla de habilidades (tecla K por defecto o botón "Habilidades", arriba a
-- la derecha). Muestra el árbol de la especialización (PLAN.md, "Puntos"): las
-- 6 activas, la definitiva y las 4 pasivas, con su rango, su descripción y lo
-- que suma el rango 5. El botón "+" gasta un punto (remoto RaiseRank) y
-- "Reiniciar puntos" los devuelve todos (ResetRanks), solo fuera de combate.
-- El servidor valida todo; la pantalla se redibuja con los atributos que
-- publica (Spec, Ranks, SpecPoints, Level, CombatUntil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AbilityData = require(ReplicatedStorage.Shared.Data.Abilities)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Locale = require(ReplicatedStorage.Shared.Locale)
local PassiveData = require(ReplicatedStorage.Shared.Data.Passives)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)

local PANEL_SIZE = Vector2.new(480, 480)
local DARK = Color3.fromRGB(25, 25, 30)
local PANEL = Color3.fromRGB(38, 34, 32)
local ROW = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(160, 150, 140)
local ACCENT = Color3.fromRGB(240, 190, 50)
local WARN = Color3.fromRGB(255, 140, 120)
-- Botones de 44 px o más en pantallas táctiles (GUIA-VISUAL-TECNICA.md).
local TOUCH = UserInputService.TouchEnabled
local ICON_SIZE = if TOUCH then 48 else 44
local RAISE_SIZE = if TOUCH then 48 else 36
-- Cada cuánto se revisa si el jugador salió de combate con la pantalla abierta.
local COMBAT_CHECK = 0.5

local player = Players.LocalPlayer

local SkillsController = {}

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
	l.Text = text
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, size: number): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = DARK
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = size
	b.TextColor3 = TEXT
	b.Text = text
	b.Parent = parent
	corner(b, 6)
	return b
end

-- La abre otro controlador (el Maestro Oren); se asigna en Start.
local openSkills: (() -> ())? = nil

local function inCombat(): boolean
	local untilTime = player:GetAttribute("CombatUntil")
	return typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

local function iconOf(entry: Loadout.TreeEntry): string?
	if entry.Kind == "Passive" then
		local def = PassiveData.Passives[entry.Id]
		return def and def.Icon
	end
	local def = AbilityData.Actives[entry.Id]
	return def and def.Icon
end

-- Descripción con el número del rango actual (o del 1 si todavía está en 0).
local function description(entry: Loadout.TreeEntry, rank: number): string
	local key = `Ability.{entry.Id}.Desc`
	if not Locale.Has(key) then
		return ""
	end
	local passive = PassiveData.Passives[entry.Id]
	if passive then
		local shows = passive.Shows
		local value = PassiveData.Value(entry.Id, shows.Key, math.max(rank, 1)) * shows.Scale
		return Locale.T(key, { [shows.Arg] = Locale.Number(value, if value % 1 == 0 then 0 else 1) })
	end
	return Locale.T(key)
end

type Row = {
	frame: Frame,
	icon: ImageLabel,
	name: TextLabel,
	rank: TextLabel,
	raise: TextButton,
}

-- Abre la pantalla (desde el diálogo del Maestro Oren).
function SkillsController.Open()
	if openSkills then
		openSkills()
	end
end

function SkillsController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Skills"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón para abrir: en PC a la izquierda del de Opciones; en pantallas
	-- táctiles debajo de él.
	local toggle = button(gui, "", 15)
	toggle.Name = "Toggle"
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = if TOUCH then UDim2.new(1, -12, 0, 100) else UDim2.new(1, -248, 0, 12)
	toggle.Size = UDim2.fromOffset(110, 36)
	toggle.BackgroundTransparency = 0.2
	corner(toggle, 8)
	local function toggleText()
		toggle.Text = if TOUCH
			then Locale.T("Skills.Toggle")
			else Locale.T("Skills.ToggleKey", { key = SettingsController.ActionLabel("Skills") })
	end
	toggleText()
	SettingsController.OnChanged(toggleText)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.05
	panel.Visible = false
	panel.Active = true -- los clics en el panel no llegan al juego
	panel.Parent = gui
	corner(panel, 12)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	-- En PC se achica entero si no entra. En pantallas táctiles no: el panel toma
	-- el alto que hay y la lista se desliza, así los botones siguen de 44 px o más
	-- y el texto se lee.
	local function fit()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			return
		end
		if TOUCH then
			scale.Scale = 1
			panel.Size = UDim2.fromOffset(math.min(PANEL_SIZE.X, view.X - 24), math.min(PANEL_SIZE.Y, view.Y - 16))
		else
			scale.Scale = math.min(1, (view.Y - 16) / PANEL_SIZE.Y, (view.X - 24) / PANEL_SIZE.X)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)

	local title = label(panel, Locale.T("Skills.Title"), 20)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(200, 26)

	local points = label(panel, "", 16, ACCENT)
	points.Position = UDim2.fromOffset(16, 38)
	points.Size = UDim2.fromOffset(200, 22)

	local close = button(panel, "X", 18)
	close.Name = "Close"
	close.Font = Enum.Font.GothamBlack
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(if TOUCH then 44 else 32, if TOUCH then 44 else 32)

	local reset = button(panel, Locale.T("Skills.Reset"), 14)
	reset.Name = "Reset"
	reset.AnchorPoint = Vector2.new(1, 0)
	reset.Position = UDim2.new(1, if TOUCH then -62 else -50, 0, 8)
	reset.Size = UDim2.fromOffset(150, if TOUCH then 44 else 32)

	local notice = label(panel, "", 13, WARN)
	notice.Position = UDim2.fromOffset(16, 62)
	notice.Size = UDim2.new(1, -32, 0, 18)
	notice.TextWrapped = true
	notice.TextTruncate = Enum.TextTruncate.AtEnd

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(16, 86)
	list.Size = UDim2.new(1, -24, 1, -96)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = MUTED
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Filas: se arman de nuevo al cambiar de clase o especialización y se
	-- actualizan (rango, bloqueo, botón) con cada cambio de atributos.
	local rows: { [string]: Row } = {}
	local builtFor = ""

	local function section(text: string, order: number)
		local header = label(list, text, 16, ACCENT)
		header.Name = "Section"
		header.Size = UDim2.new(1, -10, 0, 26)
		header.TextYAlignment = Enum.TextYAlignment.Bottom
		header.LayoutOrder = order
	end

	local function buildRow(entry: Loadout.TreeEntry, order: number): Row
		local frame = Instance.new("Frame")
		frame.Name = entry.Id
		frame.Size = UDim2.new(1, -10, 0, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.BackgroundColor3 = ROW
		frame.LayoutOrder = order
		frame.Parent = list
		corner(frame, 6)
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 6)
		padding.PaddingBottom = UDim.new(0, 6)
		padding.PaddingLeft = UDim.new(0, 6)
		padding.PaddingRight = UDim.new(0, 6)
		padding.Parent = frame

		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE)
		icon.BackgroundColor3 = DARK
		icon.Image = iconOf(entry) or ""
		icon.Parent = frame
		corner(icon, 6)

		-- Texto a la derecha del ícono: nombre y rango, descripción y rango 5.
		local textColumn = Instance.new("Frame")
		textColumn.Name = "Text"
		textColumn.BackgroundTransparency = 1
		textColumn.Position = UDim2.fromOffset(ICON_SIZE + 10, 0)
		textColumn.Size = UDim2.new(1, -(ICON_SIZE + 10 + RAISE_SIZE + 10), 0, 0)
		textColumn.AutomaticSize = Enum.AutomaticSize.Y
		textColumn.Parent = frame
		local column = Instance.new("UIListLayout")
		column.Padding = UDim.new(0, 2)
		column.SortOrder = Enum.SortOrder.LayoutOrder
		column.Parent = textColumn

		local name = label(textColumn, Locale.T(`Ability.{entry.Id}`), 15)
		name.LayoutOrder = 1
		name.Size = UDim2.new(1, 0, 0, 18)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local rank = label(textColumn, "", 13, ACCENT)
		rank.LayoutOrder = 2
		rank.Size = UDim2.new(1, 0, 0, 16)
		local function wrapped(text: string, position: number, color: Color3)
			if text == "" then
				return
			end
			local l = label(textColumn, text, 12, color)
			l.LayoutOrder = position
			l.Font = Enum.Font.Gotham
			l.Size = UDim2.fromScale(1, 0)
			l.AutomaticSize = Enum.AutomaticSize.Y
			l.TextWrapped = true
			l.Name = if position == 3 then "Desc" else "Rank5"
		end
		wrapped(description(entry, 0), 3, MUTED)
		local rank5Key = `Ability.{entry.Id}.Rank5`
		if entry.Kind == "Active" and Locale.Has(rank5Key) then
			wrapped(Locale.T(rank5Key), 4, MUTED)
		end

		local raise = button(frame, Locale.T("Skills.Raise"), 22)
		raise.Name = "Raise"
		raise.AnchorPoint = Vector2.new(1, 0)
		raise.Position = UDim2.new(1, 0, 0, (ICON_SIZE - RAISE_SIZE) / 2)
		raise.Size = UDim2.fromOffset(RAISE_SIZE, RAISE_SIZE)
		raise.Activated:Connect(function()
			if raise.Active then
				FeedbackController.PlayUi("Click")
				Remotes.Event("RaiseRank"):FireServer(entry.Id)
			end
		end)
		return { frame = frame, icon = icon, name = name, rank = rank, raise = raise }
	end

	local function rebuild(classId: string, specId: string?)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(rows)
		local order = 0
		local lastKind: string? = nil
		for _, entry in Loadout.Tree(classId, specId) do
			if entry.Kind ~= lastKind then
				lastKind = entry.Kind
				order += 1
				local key = if entry.Kind == "Active"
					then "Skills.Actives"
					elseif entry.Kind == "Ultimate" then "Skills.Ultimate"
					else "Skills.Passives"
				section(Locale.T(key), order)
			end
			order += 1
			rows[entry.Id] = buildRow(entry, order)
		end
	end

	local function refresh()
		local classId, specId, level = Loadout.Of(player)
		if not classId then
			return
		end
		local key = `{classId}/{specId or ""}`
		if key ~= builtFor then
			builtFor = key
			rebuild(classId, specId)
		end
		local ranks = Loadout.RanksOf(player)
		local free = player:GetAttribute("SpecPoints")
		points.Text = Locale.T("Skills.Points", { points = if typeof(free) == "number" then free else 0 })
		local fighting = inCombat()
		notice.Text = if not specId
			then Locale.T("Skills.NoSpec", { level = Progression.SpecLevel })
			elseif fighting then Locale.T("Skills.ResetInCombat")
			else ""
		reset.Visible = specId ~= nil
		reset.Active = not fighting
		reset.AutoButtonColor = not fighting
		reset.TextTransparency = if fighting then 0.5 else 0

		for _, entry in Loadout.Tree(classId, specId) do
			local row = rows[entry.Id]
			if not row then
				continue
			end
			local unlocked = level >= entry.Level
			local rank = Loadout.Rank(classId, specId, level, ranks, entry.Id)
			row.rank.Text = if unlocked
				then Locale.T("Skills.Rank", { rank = rank, max = entry.Max })
				else Locale.T("Skills.Locked", { level = entry.Level })
			row.rank.TextColor3 = if unlocked then ACCENT else MUTED
			row.icon.ImageTransparency = if unlocked and (rank > 0 or entry.Kind ~= "Passive") then 0 else 0.6
			row.name.TextColor3 = if unlocked then TEXT else MUTED
			local canRaise = Loadout.CanRaise(classId, specId, level, ranks, entry.Id)
			row.raise.Visible = specId ~= nil and unlocked and rank < entry.Max
			row.raise.Active = canRaise
			row.raise.AutoButtonColor = canRaise
			row.raise.BackgroundColor3 = if canRaise then ACCENT else DARK
			row.raise.TextColor3 = if canRaise then DARK else MUTED
			local desc = row.frame:FindFirstChild("Desc", true)
			if desc and desc:IsA("TextLabel") then
				desc.Text = description(entry, rank)
			end
		end
	end

	for _, attribute in { "Class", "Spec", "Ranks", "SpecPoints", "Level", "CombatUntil" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			if panel.Visible then
				refresh()
			end
		end)
	end

	reset.Activated:Connect(function()
		if reset.Active then
			FeedbackController.PlayUi("Click")
			Remotes.Event("ResetRanks"):FireServer()
		end
	end)

	local function setOpen(open: boolean)
		if panel.Visible ~= open then
			FeedbackController.PlayUi(if open then "Open" else "Close")
		end
		panel.Visible = open
		toggle.Visible = not open
		if open then
			refresh()
			player:SetAttribute("OpenPanel", "Skills")
		elseif player:GetAttribute("OpenPanel") == "Skills" then
			player:SetAttribute("OpenPanel", nil)
		end
	end
	-- Un panel a la vez (atributo OpenPanel del jugador, ver InventoryController).
	player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
		local openPanel = player:GetAttribute("OpenPanel")
		if openPanel ~= nil and openPanel ~= "Skills" then
			setOpen(false)
			toggle.Visible = false
		elseif openPanel == nil then
			toggle.Visible = not panel.Visible
		end
	end)
	openSkills = function()
		setOpen(true)
	end
	toggle.Activated:Connect(function()
		setOpen(true)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "Skills") then
			setOpen(not panel.Visible)
		end
	end)

	-- El aviso de combate se apaga solo al salir de combate.
	task.spawn(function()
		while true do
			task.wait(COMBAT_CHECK)
			if panel.Visible then
				local fighting = inCombat()
				if reset.Active == fighting then
					refresh()
				end
			end
		end
	end)
end

return SkillsController
