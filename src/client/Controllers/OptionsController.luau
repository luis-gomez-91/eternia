--!strict
-- Menú de opciones (tecla O por defecto o botón "Opciones", arriba a la derecha):
--   * Controles: la tecla de cada acción. Al tocar una, espera la tecla nueva
--     (Escape cancela); si otra acción la usaba, intercambian. En pantallas solo
--     táctiles se avisa que las teclas se cambian con teclado.
--   * Gráficos: automático, alto o bajo (Feedback/Quality).
--   * Volumen: efectos, música, ambiente y voces, de 0 a 100%.
-- Los cambios se aplican al momento y se guardan en el perfil (SettingsController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Settings = require(ReplicatedStorage.Shared.Data.Settings)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)
local MenuIcon = require(script.Parent.Parent.Util.MenuIcon)

local PANEL_SIZE = Vector2.new(440, 440)
local ROW_HEIGHT = 30
local DARK = Color3.fromRGB(25, 25, 30)
local PANEL = Color3.fromRGB(38, 34, 32)
local ROW = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(160, 150, 140)
local ACCENT = Color3.fromRGB(240, 190, 50)
local WARN = Color3.fromRGB(255, 140, 120)

local player = Players.LocalPlayer

local OptionsController = {}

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
	l.TextTruncate = Enum.TextTruncate.AtEnd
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

local function actionName(actionId: string): string
	local n = string.match(actionId, "^Ability(%d)$")
	if n then
		return Locale.T("Action.Ability", { n = tonumber(n) })
	end
	return Locale.T(`Action.{actionId}`)
end

function OptionsController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Options"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón para abrir: en PC a la izquierda del de la mochila; en pantallas
	-- táctiles debajo, porque a la izquierda está el botón de cambiar objetivo.
	local toggle = button(gui, "", 15)
	toggle.Name = "Toggle"
	local setHint = MenuIcon.Apply(toggle, "Options", UserInputService.TouchEnabled)
	local function toggleText()
		setHint(SettingsController.ActionLabel("Options"))
	end
	toggleText()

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
	local function fit()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			return
		end
		if UserInputService.TouchEnabled then
			-- En táctil el panel toma todo el alto y la lista se desliza: los
			-- botones siguen de 44 px o más.
			scale.Scale = 1
			panel.Size = UDim2.fromOffset(math.min(PANEL_SIZE.X, view.X - 24), view.Y - 16)
		else
			scale.Scale = math.min(1, (view.Y - 16) / PANEL_SIZE.Y, (view.X - 24) / PANEL_SIZE.X)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)

	local title = label(panel, Locale.T("Options.Title"), 20)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(300, 26)

	local close = button(panel, "X", 18)
	close.Name = "Close"
	close.Font = Enum.Font.GothamBlack
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(
		if UserInputService.TouchEnabled then 44 else 32,
		if UserInputService.TouchEnabled then 44 else 32
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(16, 48)
	list.Size = UDim2.new(1, -24, 1, -58)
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

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local function section(text: string)
		local header = label(list, text, 16, ACCENT)
		header.Size = UDim2.new(1, -10, 0, 26)
		header.TextYAlignment = Enum.TextYAlignment.Bottom
		header.LayoutOrder = nextOrder()
	end

	local function row(name: string): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.Size = UDim2.new(1, -10, 0, ROW_HEIGHT)
		frame.BackgroundColor3 = ROW
		frame.LayoutOrder = nextOrder()
		frame.Parent = list
		corner(frame, 6)
		return frame
	end

	-- Controles ---------------------------------------------------------------
	section(Locale.T("Options.Controls"))
	local capturing: string? = nil
	local keyButtons: { [string]: TextButton } = {}
	local status = label(list, "", 13, WARN)
	status.Size = UDim2.new(1, -10, 0, 0)
	status.AutomaticSize = Enum.AutomaticSize.Y
	status.Visible = false
	status:GetPropertyChangedSignal("Text"):Connect(function()
		status.Visible = status.Text ~= ""
	end)

	local function refreshKeys()
		for actionId, keyButton in keyButtons do
			keyButton.Text = if capturing == actionId
				then Locale.T("Options.PressKey")
				else SettingsController.ActionLabel(actionId)
			keyButton.TextColor3 = if capturing == actionId then ACCENT else TEXT
		end
	end

	local function stopCapture()
		capturing = nil
		refreshKeys()
		-- La tecla recién apretada no debe disparar su acción al soltar el menú:
		-- se reactivan las acciones un instante después.
		task.delay(0.15, SettingsController.SetCapturing, false)
	end

	local keyboardOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if keyboardOnly then
		local note = label(list, Locale.T("Options.KeyboardOnly"), 13, MUTED)
		note.Size = UDim2.new(1, -10, 0, 20)
		note.LayoutOrder = nextOrder()
	else
		local basic = label(list, Locale.T("Options.Basic"), 13, MUTED)
		basic.Size = UDim2.new(1, -10, 0, 18)
		basic.LayoutOrder = nextOrder()
		for _, action in Settings.Actions do
			local frame = row(`Key{action.Id}`)
			local name = label(frame, actionName(action.Id), 14)
			name.Position = UDim2.fromOffset(10, 0)
			name.Size = UDim2.new(1, -150, 1, 0)
			local keyButton = button(frame, "", 14)
			keyButton.Name = "Key"
			keyButton.AnchorPoint = Vector2.new(1, 0.5)
			keyButton.Position = UDim2.new(1, -4, 0.5, 0)
			keyButton.Size = UDim2.fromOffset(130, ROW_HEIGHT - 6)
			keyButton.Activated:Connect(function()
				FeedbackController.PlayUi("Click")
				status.Text = ""
				capturing = if capturing == action.Id then nil else action.Id
				SettingsController.SetCapturing(capturing ~= nil)
				refreshKeys()
			end)
			keyButtons[action.Id] = keyButton
		end
		status.LayoutOrder = nextOrder()
		local reset = button(list, Locale.T("Options.ResetKeys"), 14)
		reset.Name = "ResetKeys"
		reset.Size = UDim2.fromOffset(170, ROW_HEIGHT)
		reset.LayoutOrder = nextOrder()
		reset.Activated:Connect(function()
			FeedbackController.PlayUi("Click")
			local settings = SettingsController.Get()
			settings.Keys = Settings.Default().Keys
			status.Text = ""
			SettingsController.Set(settings)
		end)
	end

	UserInputService.InputBegan:Connect(function(input)
		local actionId = capturing
		if not actionId or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			status.Text = ""
			stopCapture()
			return
		end
		if not Settings.CanBind(input.KeyCode) then
			status.Text = Locale.T("Options.KeyReserved")
			FeedbackController.PlayUi("Error")
			return
		end
		local settings = SettingsController.Get()
		Settings.Bind(settings, actionId, input.KeyCode)
		FeedbackController.PlayUi("Click")
		status.Text = ""
		SettingsController.Set(settings)
		stopCapture()
	end)

	-- Gráficos ----------------------------------------------------------------
	section(Locale.T("Options.Graphics"))
	local graphicsRow = row("Graphics")
	local graphicsLayout = Instance.new("UIListLayout")
	graphicsLayout.FillDirection = Enum.FillDirection.Horizontal
	graphicsLayout.Padding = UDim.new(0, 6)
	graphicsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	graphicsLayout.Parent = graphicsRow
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4)
	padding.Parent = graphicsRow
	local graphicsButtons: { [string]: TextButton } = {}
	for i, mode in Settings.GraphicsModes do
		local modeButton = button(graphicsRow, Locale.T(`Graphics.{mode}`), 14)
		modeButton.Name = mode
		modeButton.LayoutOrder = i
		modeButton.Size = UDim2.new(1 / #Settings.GraphicsModes, -6, 1, -6)
		modeButton.Activated:Connect(function()
			FeedbackController.PlayUi("Click")
			local settings = SettingsController.Get()
			settings.Graphics = mode
			SettingsController.Set(settings)
		end)
		graphicsButtons[mode] = modeButton
	end

	-- Aspecto ----------------------------------------------------------------
	section(Locale.T("Options.Appearance"))
	local helmetRow = row("HideHelmet")
	local helmetName = label(helmetRow, Locale.T("Options.HideHelmet"), 14)
	helmetName.Position = UDim2.fromOffset(10, 0)
	helmetName.Size = UDim2.new(1, -90, 1, 0)
	local helmetButton = button(helmetRow, "", 14)
	helmetButton.Name = "Toggle"
	helmetButton.AnchorPoint = Vector2.new(1, 0.5)
	helmetButton.Position = UDim2.new(1, -4, 0.5, 0)
	helmetButton.Size = UDim2.fromOffset(64, ROW_HEIGHT - 6)
	helmetButton.Activated:Connect(function()
		FeedbackController.PlayUi("Click")
		local settings = SettingsController.Get()
		settings.HideHelmet = not settings.HideHelmet
		SettingsController.Set(settings)
	end)

	-- Volumen -----------------------------------------------------------------
	section(Locale.T("Options.Volume"))
	local volumeLabels: { [string]: TextLabel } = {}
	for _, group in Settings.VolumeGroups do
		local frame = row(`Volume{group}`)
		local name = label(frame, Locale.T(`Volume.{group}`), 14)
		name.Position = UDim2.fromOffset(10, 0)
		name.Size = UDim2.new(1, -150, 1, 0)
		local function step(direction: number)
			FeedbackController.PlayUi("Click")
			local settings = SettingsController.Get()
			settings.Volumes[group] = (settings.Volumes[group] or 1) + direction * Settings.VolumeStep
			SettingsController.Set(settings)
		end
		local minus = button(frame, "-", 18)
		minus.Name = "Minus"
		minus.AnchorPoint = Vector2.new(1, 0.5)
		minus.Position = UDim2.new(1, -96, 0.5, 0)
		minus.Size = UDim2.fromOffset(34, ROW_HEIGHT - 6)
		minus.Activated:Connect(function()
			step(-1)
		end)
		local value = label(frame, "", 14)
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.new(1, -40, 0.5, 0)
		value.Size = UDim2.fromOffset(54, ROW_HEIGHT)
		value.TextXAlignment = Enum.TextXAlignment.Center
		volumeLabels[group] = value
		local plus = button(frame, "+", 18)
		plus.Name = "Plus"
		plus.AnchorPoint = Vector2.new(1, 0.5)
		plus.Position = UDim2.new(1, -4, 0.5, 0)
		plus.Size = UDim2.fromOffset(34, ROW_HEIGHT - 6)
		plus.Activated:Connect(function()
			step(1)
		end)
	end

	local function refresh()
		toggleText()
		refreshKeys()
		local settings = SettingsController.Get()
		for mode, modeButton in graphicsButtons do
			local selected = settings.Graphics == mode
			modeButton.BackgroundColor3 = if selected then ACCENT else DARK
			modeButton.TextColor3 = if selected then DARK else TEXT
		end
		helmetButton.Text = Locale.T(if settings.HideHelmet then "Options.On" else "Options.Off")
		helmetButton.BackgroundColor3 = if settings.HideHelmet then ACCENT else DARK
		helmetButton.TextColor3 = if settings.HideHelmet then DARK else TEXT
		for group, value in volumeLabels do
			value.Text = `{Locale.Number(math.round((settings.Volumes[group] or 1) * 100))}%`
		end
	end
	SettingsController.OnChanged(refresh)
	refresh()

	local function setOpen(open: boolean)
		if panel.Visible ~= open then
			FeedbackController.PlayUi(if open then "Open" else "Close")
		end
		panel.Visible = open
		toggle.Visible = not open
		if not open and capturing then
			status.Text = ""
			stopCapture()
		end
		-- Un panel a la vez (atributo OpenPanel del jugador, ver InventoryController).
		if open then
			player:SetAttribute("OpenPanel", "Options")
		elseif player:GetAttribute("OpenPanel") == "Options" then
			player:SetAttribute("OpenPanel", nil)
		end
	end
	-- Si se abre otro panel, este se cierra y su botón se oculta hasta que aquel se cierre.
	player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
		local openPanel = player:GetAttribute("OpenPanel")
		if openPanel ~= nil and openPanel ~= "Options" then
			setOpen(false)
			toggle.Visible = false
		elseif openPanel == nil then
			toggle.Visible = not panel.Visible
		end
	end)
	toggle.Activated:Connect(function()
		setOpen(true)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "Options") then
			setOpen(not panel.Visible)
		end
	end)
end

return OptionsController
