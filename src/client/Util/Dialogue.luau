--!strict
-- Panel de diálogo compartido: lo usan los NPCs (NpcController) y los tablones
-- de encargos (QuestController). Un título, un texto y una lista de botones;
-- si los botones no entran (vender con la mochila llena), la lista se desliza.
--
-- Abrirlo marca el atributo OpenPanel = "Dialogue" del jugador (un panel a la
-- vez): si se abre otro panel, o el jugador se aleja de lo que tiene delante o
-- muere, se cierra solo.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local FeedbackController = require(script.Parent.Parent.Controllers.FeedbackController)

local PANEL = Color3.fromRGB(38, 34, 32)
local BUTTON = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local NAME = Color3.fromRGB(255, 225, 150)
local SELECTED = Color3.fromRGB(240, 190, 50)

local TOUCH = UserInputService.TouchEnabled
-- Botones de 44 px o más en pantallas táctiles (GUIA-VISUAL-TECNICA.md).
local BUTTON_HEIGHT = if TOUCH then 44 else 34
local BUTTON_GAP = 6
local CLOSE_SIZE = if TOUCH then 44 else 30
local PANEL_WIDTH = 460
-- Alto máximo de la lista de botones antes de deslizar.
local LIST_MAX = if TOUCH then 200 else 300
-- Más lejos que esto de lo que se tiene delante, el diálogo se cierra solo.
local CLOSE_DISTANCE = 16

local player = Players.LocalPlayer

export type Button = {
	Text: string,
	OnClick: () -> (),
	Selected: boolean?, -- resaltado (la especialización elegida)
	RichText: boolean?, -- el texto trae colores (nombres de ítems por rareza)
	Icon: string?, -- imagen a la izquierda (la pieza que se vende)
}

local Dialogue = {}

type Ui = {
	panel: Frame,
	name: TextLabel,
	text: TextLabel,
	buttons: ScrollingFrame,
}

local ui: Ui? = nil
local anchor: BasePart? = nil
local onClosed: (() -> ())? = nil

local function build(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Dialogue"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- En PC abajo a la derecha, para no tapar al personaje; en pantallas
	-- táctiles al centro, lejos del joystick y de los botones del pulgar.
	panel.AnchorPoint = if TOUCH then Vector2.new(0.5, 0.5) else Vector2.new(1, 1)
	panel.Position = if TOUCH then UDim2.fromScale(0.5, 0.45) else UDim2.new(1, -24, 1, -150)
	panel.Size = UDim2.fromScale(0.9, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.08
	panel.Active = true -- los clics en el panel no llegan al juego
	panel.Visible = false
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(PANEL_WIDTH, math.huge)
	limit.Parent = panel
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 12)
	end
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = panel

	local function text(order: number, size: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextWrapped = true
		l.RichText = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = color
		l.Parent = panel
		return l
	end
	local name = text(1, 18, NAME)
	-- La X va al lado del nombre (colgada de él, para no entrar en la lista).
	name.Size = UDim2.new(1, -CLOSE_SIZE, 0, 0)
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Position = UDim2.new(1, 4, 0, -4)
	close.Size = UDim2.fromOffset(CLOSE_SIZE, CLOSE_SIZE)
	close.BackgroundColor3 = BUTTON
	close.Font = Enum.Font.GothamBlack
	close.TextSize = 16
	close.TextColor3 = TEXT
	close.Text = "X"
	close.Parent = name
	Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
	close.Activated:Connect(function()
		Dialogue.Close()
	end)
	local line = text(2, if TOUCH then 16 else 17, TEXT)
	line.Font = Enum.Font.Gotham

	local buttons = Instance.new("ScrollingFrame")
	buttons.LayoutOrder = 3
	buttons.BackgroundTransparency = 1
	buttons.BorderSizePixel = 0
	-- El alto lo pone Show según los botones (el automático de un
	-- ScrollingFrame no siempre llega a tiempo y el panel queda corto).
	buttons.Size = UDim2.fromScale(1, 0)
	buttons.AutomaticCanvasSize = Enum.AutomaticSize.Y
	buttons.CanvasSize = UDim2.new()
	buttons.ScrollBarThickness = if TOUCH then 6 else 4
	buttons.ScrollingDirection = Enum.ScrollingDirection.Y
	buttons.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, BUTTON_GAP)
	list.Parent = buttons

	return { panel = panel, name = name, text = line, buttons = buttons }
end

local function get(): Ui
	if not ui then
		ui = build()
	end
	return ui :: Ui
end

-- Dibuja el título, el texto y los botones (reemplaza los anteriores).
function Dialogue.Show(title: string, text: string, buttons: { Button })
	local u = get()
	u.name.Text = title
	u.text.Text = text
	for _, child in u.buttons:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	for i, def in buttons do
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.Size = UDim2.new(1, -8, 0, BUTTON_HEIGHT)
		b.BackgroundColor3 = if def.Selected then SELECTED else BUTTON
		b.AutoButtonColor = true
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.TextColor3 = if def.Selected then Color3.new(0.1, 0.08, 0.05) else TEXT
		b.RichText = def.RichText == true
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.Text = def.Text
		b.Parent = u.buttons
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		if def.Icon then
			local icon = Instance.new("ImageLabel")
			icon.BackgroundTransparency = 1
			icon.Position = UDim2.fromOffset(2, 2)
			icon.Size = UDim2.fromOffset(BUTTON_HEIGHT - 4, BUTTON_HEIGHT - 4)
			icon.Image = def.Icon
			icon.Parent = b
			Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 5)
		end
		b.Activated:Connect(def.OnClick)
	end
	local height = math.max(0, #buttons * (BUTTON_HEIGHT + BUTTON_GAP) - BUTTON_GAP)
	u.buttons.Size = UDim2.new(1, 0, 0, math.min(height, LIST_MAX))
	u.buttons.Visible = #buttons > 0
	u.buttons.CanvasPosition = Vector2.zero
end

-- Abre el panel frente a `at` (se cierra al alejarse). `closed` se llama al
-- cerrarse por cualquier motivo.
function Dialogue.Open(at: BasePart, closed: (() -> ())?)
	if anchor then
		Dialogue.Close(true)
	end
	anchor = at
	onClosed = closed
	player:SetAttribute("OpenPanel", "Dialogue")
	get().panel.Visible = true
	FeedbackController.PlayUi("Open")
end

-- Con `silent` no suena (al pasar a otro panel, que suena solo).
function Dialogue.Close(silent: boolean?)
	if not anchor then
		return
	end
	anchor = nil
	get().panel.Visible = false
	if not silent then
		FeedbackController.PlayUi("Close")
	end
	if player:GetAttribute("OpenPanel") == "Dialogue" then
		player:SetAttribute("OpenPanel", nil)
	end
	local closed = onClosed
	onClosed = nil
	if closed then
		closed()
	end
end

function Dialogue.IsOpen(): boolean
	return anchor ~= nil
end

-- Un panel a la vez: si se abre otro, el diálogo se cierra.
player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
	if anchor and player:GetAttribute("OpenPanel") ~= "Dialogue" then
		Dialogue.Close(true)
	end
end)

-- Alejarse o morir cierra el diálogo.
task.spawn(function()
	while true do
		task.wait(0.25)
		local at = anchor
		if at then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				not root
				or not at.Parent
				or (((root :: BasePart).Position - at.Position) * Vector3.new(1, 0, 1)).Magnitude > CLOSE_DISTANCE
			then
				Dialogue.Close()
			end
		end
	end
end)

return Dialogue
