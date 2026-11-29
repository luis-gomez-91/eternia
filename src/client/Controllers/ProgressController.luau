--!strict
-- Nivel y XP en el HUD: una barra muy fina de XP debajo de la de recurso y el
-- nivel a la derecha de las barras ("Nv 3"). Al subir de nivel, un aviso grande
-- en el centro que se desvanece. Lee los atributos Level, XP y XPToNext que
-- publica el servidor (DataService).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AbilityController = require(script.Parent.AbilityController)

-- Debajo de la vida (12 px) y el recurso (6 px), en el espacio antes de las habilidades.
local XP_BAR_TOP = 20
local XP_BAR_HEIGHT = 3
local XP_COLOR = Color3.fromRGB(170, 140, 255) -- lila: no se confunde con Energía ni Maná
local LEVEL_UP_COLOR = Color3.fromRGB(255, 215, 110)
local LEVEL_UP_HOLD = 1.2
local LEVEL_UP_FADE = 1

local player = Players.LocalPlayer

local ProgressController = {}

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function buildBar(bars: Frame): (Frame, Frame, TextLabel)
	local back = Instance.new("Frame")
	back.Name = "XP"
	back.Position = UDim2.fromOffset(0, XP_BAR_TOP)
	back.Size = UDim2.new(1, 0, 0, XP_BAR_HEIGHT)
	back.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	back.BackgroundTransparency = 0.3
	back.BorderSizePixel = 0
	back.Visible = false
	back.Parent = bars
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = XP_COLOR
	fill.BorderSizePixel = 0
	fill.Parent = back

	-- Nivel a la derecha de las barras, centrado en la vida y el recurso.
	local level = Instance.new("TextLabel")
	level.Name = "Level"
	level.AnchorPoint = Vector2.new(0, 0.5)
	level.Position = UDim2.new(1, 6, 0, 9)
	level.Size = UDim2.fromOffset(40, 18)
	level.BackgroundTransparency = 1
	level.Font = Enum.Font.GothamBlack
	level.TextSize = 14
	level.TextColor3 = Color3.new(1, 1, 1)
	level.TextStrokeTransparency = 0.4
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.Visible = false
	level.Parent = bars
	return back, fill, level
end

local function buildBanner(): TextLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "LevelUp"
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.18)
	label.Size = UDim2.fromOffset(400, 60)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 44
	label.TextColor3 = LEVEL_UP_COLOR
	label.TextStrokeColor3 = Color3.fromRGB(60, 35, 10)
	label.TextStrokeTransparency = 0.2
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	label.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	return label
end

local function showLevelUp(label: TextLabel, level: number)
	label.Text = `¡Nivel {level}!`
	label.TextTransparency = 0
	label.TextStrokeTransparency = 0.2
	label.Size = UDim2.fromOffset(280, 42)
	TweenService:Create(label, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(400, 60) }):Play()
	task.delay(LEVEL_UP_HOLD, function()
		if label.Text ~= `¡Nivel {level}!` then
			return -- llegó otro aviso
		end
		TweenService:Create(label, TweenInfo.new(LEVEL_UP_FADE), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end)
end

function ProgressController:Start()
	local banner = buildBanner()
	local lastLevel = player:GetAttribute("Level")
	player:GetAttributeChangedSignal("Level"):Connect(function()
		local level = player:GetAttribute("Level")
		-- La primera vez es la carga de los datos, no una subida.
		if typeof(level) == "number" and typeof(lastLevel) == "number" and level > lastLevel then
			showLevelUp(banner, level)
		end
		lastLevel = level
	end)

	local bars = AbilityController.Bars()
	while not bars do
		task.wait()
		bars = AbilityController.Bars()
	end
	local back, fill, level = buildBar(bars)
	RunService.RenderStepped:Connect(function()
		local loaded = typeof(player:GetAttribute("Level")) == "number"
		back.Visible = loaded
		level.Visible = loaded
		if not loaded then
			return
		end
		local toNext = number("XPToNext")
		fill.Size = UDim2.fromScale(if toNext > 0 then math.clamp(number("XP") / toNext, 0, 1) else 1, 1)
		level.Text = `Nv {number("Level")}`
	end)
end

return ProgressController
