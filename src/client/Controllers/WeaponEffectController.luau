--!strict
-- Aviso de que actuó el efecto del arma única que lleva el jugador (Uniques.Effects):
-- el ícono del arma, a la izquierda de la barra de carga, con lo que hizo encima.
-- Lo manda el servidor (WeaponProc). Se queda a la vista mientras duran las
-- acumulaciones (Mandoble del Faraón) o el descuento (Bastón del Rey Goblin,
-- atributo NextDiscount); los demás se ven un momento.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ItemIcons = require(ReplicatedStorage.Shared.Data.ItemIcons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)

local ICON_SIZE = 44
local LABEL_WIDTH = 120
local SHOW_TIME = 1.5
local GOLD = Color3.fromRGB(255, 205, 90)
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local player = Players.LocalPlayer

local WeaponEffectController = {}

function WeaponEffectController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WeaponEffect"
	gui.ResetOnSpawn = false

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	-- La barra de carga está centrada en 0,66 de alto (AbilityController).
	icon.Position = UDim2.new(0.5, -180, 0.66, 0)
	icon.Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE)
	icon.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	icon.BorderSizePixel = 0
	icon.Visible = false
	icon.Parent = gui
	Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = icon
	local scale = Instance.new("UIScale")
	scale.Parent = icon

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	-- Arriba: debajo lo taparía la barra de vida en pantallas bajas.
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 0, -6)
	label.Size = UDim2.fromOffset(LABEL_WIDTH, 32)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0.3
	label.Parent = icon

	gui.Parent = player:WaitForChild("PlayerGui")

	local untilTime = 0
	local function refresh()
		icon.Visible = os.clock() < untilTime or player:GetAttribute("NextDiscount") ~= nil
	end

	Remotes.Event("WeaponProc").OnClientEvent:Connect(function(id: unknown, stacks: unknown)
		local effect = if typeof(id) == "string" then Uniques.Effects[id] else nil
		if not effect then
			return
		end
		icon.Image = ItemIcons.Unique[id :: string] or ""
		label.Text = Uniques.ProcText(id :: string, if typeof(stacks) == "number" then stacks else nil)
		local duration = if effect.Stack then effect.Duration :: number else SHOW_TIME
		untilTime = os.clock() + duration
		refresh()
		task.delay(duration + 0.05, refresh)
		scale.Scale = 1.5
		TweenService:Create(scale, POP, { Scale = 1 }):Play()
	end)

	-- Gastar el descuento o cambiar de arma lo quita enseguida.
	local function clear()
		untilTime = 0
		refresh()
	end
	player:GetAttributeChangedSignal("NextDiscount"):Connect(function()
		if player:GetAttribute("NextDiscount") == nil then
			clear()
		end
	end)
	player:GetAttributeChangedSignal("WeaponEffect"):Connect(clear)
end

return WeaponEffectController
