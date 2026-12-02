--!strict
-- Selector de clase provisorio (arriba a la izquierda) para probar las 6 clases
-- mientras no existe la selección de personaje. El servidor valida y cambia
-- la clase; el arma, la barra y las habilidades se actualizan solas.
--
-- Al lado, las 3 especializaciones de la clase actual (desde el nivel 10, fuera
-- de combate) y los puntos sin gastar, hasta que existan la misión del
-- entrenador y la pantalla de habilidades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local SpecData = require(ReplicatedStorage.Shared.Data.Specs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Locale = require(ReplicatedStorage.Shared.Locale)

local BUTTON_SIZE = Vector2.new(110, 30)
local SELECTED = Color3.fromRGB(240, 190, 50)
local IDLE = Color3.fromRGB(45, 40, 38)

local player = Players.LocalPlayer

local ClassPickerController = {}

function ClassPickerController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ClassPicker"
	gui.ResetOnSpawn = false

	-- Dos columnas (clases y especializaciones) para que no bajen hasta el joystick.
	local root = Instance.new("Frame")
	root.Position = UDim2.fromOffset(12, 60)
	root.AutomaticSize = Enum.AutomaticSize.XY
	root.BackgroundTransparency = 1
	root.Parent = gui
	-- En pantallas táctiles, más chico para no tapar el joystick.
	if UserInputService.TouchEnabled then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.6
		scale.Parent = root
	end
	local columns = Instance.new("UIListLayout")
	columns.FillDirection = Enum.FillDirection.Horizontal
	columns.Padding = UDim.new(0, 6)
	columns.SortOrder = Enum.SortOrder.LayoutOrder
	columns.Parent = root

	local function column(order: number): Frame
		local frame = Instance.new("Frame")
		frame.LayoutOrder = order
		frame.Size = UDim2.fromOffset(BUTTON_SIZE.X, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.BackgroundTransparency = 1
		frame.Parent = root
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame
		return frame
	end
	local list = column(1)
	local specList = column(2)

	local title = Instance.new("TextLabel")
	title.LayoutOrder = 0
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromOffset(BUTTON_SIZE.X, 18)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.5
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = Locale.T("ClassPicker.Title")
	title.Parent = list

	local buttons: { [string]: TextButton } = {}
	for id, class in Classes do
		local button = Instance.new("TextButton")
		button.Name = id
		button.LayoutOrder = class.Order
		button.Size = UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y)
		button.BackgroundColor3 = IDLE
		button.AutoButtonColor = true
		button.Font = Enum.Font.GothamBold
		button.TextSize = 14
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Text = Locale.T(`Class.{id}`)
		button.Parent = list
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
		-- Franja con el color de la clase (GUIA-VISUAL.md).
		local stripe = Instance.new("Frame")
		stripe.Name = "ClassColor"
		stripe.Size = UDim2.new(0, 5, 1, -10)
		stripe.Position = UDim2.fromOffset(5, 5)
		stripe.BackgroundColor3 = class.Color
		stripe.BorderSizePixel = 0
		stripe.Parent = button
		Instance.new("UICorner", stripe).CornerRadius = UDim.new(0, 2)
		button.Activated:Connect(function()
			Remotes.Event("SelectClass"):FireServer(id)
		end)
		buttons[id] = button
	end

	local function makeLabel(order: number): TextLabel
		local label = title:Clone()
		label.LayoutOrder = order
		label.Parent = specList
		return label
	end

	-- Especializaciones: 3 botones que cambian de texto según la clase.
	local SPEC_ORDER = 100
	local specTitle = makeLabel(SPEC_ORDER)
	specTitle.Text = Locale.T("SpecPicker.Title")
	local specButtons: { TextButton } = {}
	for i = 1, 3 do
		local button = Instance.new("TextButton")
		button.LayoutOrder = SPEC_ORDER + i
		button.Size = UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y)
		button.BackgroundColor3 = IDLE
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.TextWrapped = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Parent = specList
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
		button.Activated:Connect(function()
			local specId = button:GetAttribute("SpecId")
			if typeof(specId) == "string" then
				Remotes.Event("SelectSpec"):FireServer(specId)
			end
		end)
		specButtons[i] = button
	end
	local specHint = makeLabel(SPEC_ORDER + 10)
	specHint.TextWrapped = true
	specHint.Size = UDim2.fromOffset(BUTTON_SIZE.X, 30)
	specHint.TextYAlignment = Enum.TextYAlignment.Top

	local function refresh()
		local current = player:GetAttribute("Class")
		for id, button in buttons do
			local selected = id == current
			button.BackgroundColor3 = if selected then SELECTED else IDLE
			button.TextColor3 = if selected then Color3.new(0.1, 0.08, 0.05) else Color3.new(1, 1, 1)
		end

		local level = Progression.LevelOf(player)
		local unlocked = level >= Progression.SpecLevel
		local currentSpec = player:GetAttribute("Spec")
		local specs = if typeof(current) == "string" then SpecData.ForClass(current) else {}
		for i, button in specButtons do
			local spec = specs[i]
			button.Visible = spec ~= nil
			if spec then
				local selected = spec.Id == currentSpec
				button:SetAttribute("SpecId", spec.Id)
				button.Text = Locale.T(`Spec.{spec.Id}`)
				button.AutoButtonColor = unlocked
				button.BackgroundColor3 = if selected then SELECTED else IDLE
				button.BackgroundTransparency = if unlocked then 0 else 0.5
				button.TextColor3 = if selected then Color3.new(0.1, 0.08, 0.05) else Color3.new(1, 1, 1)
				button.TextTransparency = if unlocked then 0 else 0.5
			end
		end
		local points = player:GetAttribute("SpecPoints")
		specHint.Text = if not unlocked
			then Locale.T("SpecPicker.Locked", { level = Progression.SpecLevel })
			else Locale.T("SpecPicker.Points", { points = if typeof(points) == "number" then points else 0 })
	end
	for _, attribute in { "Class", "Spec", "Level", "SpecPoints" } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()

	-- Solo se ve en Studio: en el juego la clase se elige en el tutorial y se
	-- cambia con el Maestro Oren. Mientras se ve el panel del tutorial tampoco
	-- aparece (TutorialController, atributo local "TutorialPanel").
	local function showOutsideTutorial()
		gui.Enabled = RunService:IsStudio() and player:GetAttribute("TutorialPanel") ~= true
	end
	player:GetAttributeChangedSignal("TutorialPanel"):Connect(showOutsideTutorial)
	showOutsideTutorial()

	gui.Parent = player:WaitForChild("PlayerGui")
end

return ClassPickerController
