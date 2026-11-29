--!strict
-- Medidor de daño de la zona de práctica: aparece arriba al pegarle a
-- un muñeco y se va unos segundos después de dejar de pegar. Lee los atributos
-- que publica PracticeService (PracticeDamage, PracticeStart, PracticeLast y
-- PracticeKill).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)

-- Igual que en el servidor: sin pegar este tiempo, la tanda terminó.
local IDLE_RESET = 5
-- Segundos que el medidor sigue a la vista después de terminar la tanda.
local LINGER = 10
-- Tiempo mínimo para el daño por segundo (el primer golpe solo no da un número útil).
local MIN_SECONDS = 1

local player = Players.LocalPlayer

local PracticeController = {}

local function number(attribute: string): number?
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "number" then value else nil
end

function PracticeController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Practice"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Parent = player:WaitForChild("PlayerGui")

	local touch = UserInputService.TouchEnabled
	local frame = Instance.new("Frame")
	frame.Name = "Meter"
	-- En PC arriba al centro. En pantallas táctiles el centro lo ocupan los
	-- botones de habilidades, así que va arriba a la izquierda, al lado del
	-- botón de menú de Roblox.
	frame.AnchorPoint = if touch then Vector2.zero else Vector2.new(0.5, 0)
	frame.Position = if touch then UDim2.fromOffset(100, 6) else UDim2.new(0.5, 0, 0, 12)
	frame.Size = UDim2.fromOffset(if touch then 190 else 220, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	frame.BackgroundTransparency = 0.25
	frame.Visible = false
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local function line(order: number, size: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextColor3 = color
		l.Size = UDim2.new(1, -12, 0, size + 4)
		l.LayoutOrder = order
		l.Text = ""
		l.Parent = frame
		return l
	end
	local big, small = if touch then 16 else 20, if touch then 12 else 13
	local dps = line(1, big, Color3.fromRGB(240, 190, 50))
	local detail = line(2, small, Color3.fromRGB(240, 235, 225))
	local kill = line(3, small, Color3.fromRGB(150, 220, 150))

	RunService.Heartbeat:Connect(function()
		local damage, start, last = number("PracticeDamage"), number("PracticeStart"), number("PracticeLast")
		if not (damage and start and last) then
			frame.Visible = false
			return
		end
		local now = workspace:GetServerTimeNow()
		if now - last > IDLE_RESET + LINGER then
			frame.Visible = false
			return
		end
		-- Mientras dura la tanda, el tiempo corre; al terminar, queda hasta el último golpe.
		local finish = if now - last > IDLE_RESET then last else now
		local seconds = math.max(finish - start, MIN_SECONDS)
		frame.Visible = true
		dps.Text = Locale.T("Practice.Dps", { dps = Locale.Number(damage / seconds, 0) })
		detail.Text = Locale.T("Practice.Detail", {
			damage = Locale.Number(damage, 0),
			seconds = Locale.Number(finish - start, 1),
		})
		local killSeconds = number("PracticeKill")
		kill.Visible = killSeconds ~= nil
		if killSeconds then
			kill.Text = Locale.T("Practice.Kill", { seconds = Locale.Number(killSeconds, 1) })
		end
	end)
end

return PracticeController
