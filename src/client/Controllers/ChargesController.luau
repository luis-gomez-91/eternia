--!strict
-- Cargas arcanas del Mage Arcano: 4 rombos justo encima de la barra de carga,
-- encendidos según las cargas que tiene (atributos ArcaneCharges y
-- ArcaneChargesUntil que publica el servidor). Solo se ven mientras tiene alguna.
-- Con Claridad (atributo Clearcasting) los rombos brillan en blanco: los
-- próximos Misiles arcanos son gratis.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AbilityData = require(ReplicatedStorage.Shared.Data.Abilities)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)

local PIP_SIZE = 16
local PIP_GAP = 8
local LIT = Classes.Mage.Color
local CLEAR = Color3.fromRGB(235, 240, 255)
local DIM = Color3.fromRGB(30, 30, 40)

local player = Players.LocalPlayer

local ChargesController = {}

function ChargesController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ArcaneCharges"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local max = AbilityData.ArcaneCharges.Max
	local row = Instance.new("Frame")
	row.AnchorPoint = Vector2.new(0.5, 1)
	-- La barra de carga está centrada en 0,66 de alto (AbilityController).
	row.Position = UDim2.new(0.5, 0, 0.66, -16)
	row.Size = UDim2.fromOffset(max * PIP_SIZE + (max - 1) * PIP_GAP, PIP_SIZE * 1.5)
	row.BackgroundTransparency = 1
	row.Visible = false
	row.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, PIP_GAP)
	layout.Parent = row

	local pips: { Frame } = {}
	for i = 1, max do
		local pip = Instance.new("Frame")
		pip.Size = UDim2.fromOffset(PIP_SIZE, PIP_SIZE)
		pip.Rotation = 45 -- rombo
		pip.BorderSizePixel = 0
		pip.LayoutOrder = i
		pip.Parent = row
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 1.5
		stroke.Transparency = 0.3
		stroke.Parent = pip
		pips[i] = pip
	end

	RunService.RenderStepped:Connect(function()
		local charges = player:GetAttribute("ArcaneCharges")
		local untilTime = player:GetAttribute("ArcaneChargesUntil")
		local count = if typeof(charges) == "number"
				and typeof(untilTime) == "number"
				and workspace:GetServerTimeNow() < untilTime
			then charges
			else 0
		row.Visible = count > 0
		if count == 0 then
			return
		end
		local lit = if player:GetAttribute("Clearcasting") then CLEAR else LIT
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= count then lit else DIM
			pip.BackgroundTransparency = if i <= count then 0 else 0.4
		end
	end)
end

return ChargesController
