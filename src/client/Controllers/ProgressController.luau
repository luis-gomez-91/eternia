--!strict
-- Nivel y XP en el HUD: una barra muy fina de XP debajo de la de recurso y el
-- nivel a la derecha de las barras ("Nv 3"). Al subir de nivel, un aviso grande
-- en el centro que se desvanece, con el nombre de la habilidad que se desbloquea
-- y el portal de la ciudad que se enciende. Lee los atributos Level, XP y XPToNext que
-- publica el servidor (DataService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local World = require(ReplicatedStorage.Shared.Data.World)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Locale = require(ReplicatedStorage.Shared.Locale)
local AbilityController = require(script.Parent.AbilityController)
local FeedbackController = require(script.Parent.FeedbackController)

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

type Banner = { group: CanvasGroup, scale: UIScale, title: TextLabel, subtitle: TextLabel }

local function newLabel(parent: Instance, y: number, height: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.fromRGB(60, 35, 10)
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label.Parent = parent
	return label
end

local function buildBanner(): Banner
	local gui = Instance.new("ScreenGui")
	gui.Name = "LevelUp"
	gui.ResetOnSpawn = false
	-- Todo el aviso se desvanece junto (GroupTransparency).
	local group = Instance.new("CanvasGroup")
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.18)
	group.Size = UDim2.fromOffset(520, 116)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.Visible = false -- un CanvasGroup transparente igual se dejaba ver un poco
	group.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = group
	local title = newLabel(group, 0, 60, 44, LEVEL_UP_COLOR)
	-- Una línea por habilidad nueva y otra por portal encendido.
	local subtitle = newLabel(group, 60, 52, 20, Color3.new(1, 1, 1))
	subtitle.TextYAlignment = Enum.TextYAlignment.Top
	gui.Parent = player:WaitForChild("PlayerGui")
	return { group = group, scale = scale, title = title, subtitle = subtitle }
end

-- Activas, definitiva y pasivas que se desbloquean al pasar de `from` a `to`.
local function unlockedBetween(from: number, to: number): { string }
	local classId, specId = Loadout.Of(player)
	local names = {}
	if not classId then
		return names
	end
	local slots: { Loadout.Slot } = { 1, 2, 3, 4, 5, 6, "Ultimate" }
	for _, slot in slots do
		local now = Loadout.AbilityAt(classId, specId, to, slot)
		if now and now ~= Loadout.AbilityAt(classId, specId, from, slot) then
			table.insert(names, Locale.T(`Ability.{now}`))
		end
	end
	-- Pasivas nuevas.
	local before: { [string]: boolean } = {}
	for _, entry in Loadout.Rankables(classId, specId, from) do
		before[entry.Id] = true
	end
	for _, entry in Loadout.Rankables(classId, specId, to) do
		if entry.Kind == "Passive" and not before[entry.Id] then
			table.insert(names, Locale.T(`Ability.{entry.Id}`))
		end
	end
	return names
end

local shownAt = 0

local function showLevelUp(banner: Banner, level: number, unlocked: { string }, portals: { string })
	banner.title.Text = Locale.T("Hud.LevelUp", { level = level })
	local lines = {}
	if #unlocked > 0 then
		table.insert(lines, Locale.T("Hud.NewAbility", { names = table.concat(unlocked, ", ") }))
	end
	for _, zone in portals do
		table.insert(lines, Locale.T("Hud.PortalOpen", { zone = Locale.T(`Zone.{zone}`) }))
	end
	banner.subtitle.Text = table.concat(lines, "\n")
	banner.group.GroupTransparency = 0
	banner.group.Visible = true
	banner.scale.Scale = 0.7
	TweenService:Create(banner.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local stamp = os.clock()
	shownAt = stamp
	-- Con habilidad nueva queda un poco más para alcanzar a leerla.
	local hold = if banner.subtitle.Text ~= "" then LEVEL_UP_HOLD + 1 else LEVEL_UP_HOLD
	task.delay(hold, function()
		if shownAt ~= stamp then
			return -- llegó otro aviso
		end
		local fade = TweenService:Create(banner.group, TweenInfo.new(LEVEL_UP_FADE), { GroupTransparency = 1 })
		fade.Completed:Connect(function()
			if shownAt == stamp then
				banner.group.Visible = false
			end
		end)
		fade:Play()
	end)
end

function ProgressController:Start()
	local banner = buildBanner()
	local lastLevel = player:GetAttribute("Level")
	player:GetAttributeChangedSignal("Level"):Connect(function()
		local level = player:GetAttribute("Level")
		-- La primera vez es la carga de los datos, no una subida.
		if typeof(level) == "number" and typeof(lastLevel) == "number" and level > lastLevel then
			showLevelUp(banner, level, unlockedBetween(lastLevel, level), World.PortalsOpenedBetween(lastLevel, level))
			FeedbackController.PlayLocal("LevelUp")
			if #World.PortalsOpenedBetween(lastLevel, level) > 0 then
				task.delay(0.8, FeedbackController.PlayUi, "PortalUnlock")
			end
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
		level.Text = Locale.T("Hud.Level", { level = number("Level") })
	end)
end

return ProgressController
