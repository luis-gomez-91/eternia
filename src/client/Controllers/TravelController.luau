--!strict
-- Viaje y reaparición (WorldService en el servidor):
--   * Botón "Ciudad" (tecla H por defecto; en PC arriba a la derecha, en móvil
--     arriba al centro), solo fuera de la ciudad: empieza la vuelta (5 s de canalización); apretarlo otra vez la corta.
--     La barra sale del atributo "ReturnEndsAt" del jugador; el servidor la corta
--     si recibe daño o se mueve.
--   * Al morir, cuenta los segundos hasta reaparecer en la última fogata.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Tutorial = require(ReplicatedStorage.Shared.Data.Tutorial)
local World = require(ReplicatedStorage.Shared.Data.World)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)

local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local BAR_COLOR = Color3.fromRGB(200, 200, 215)
local BAR_SIZE = Vector2.new(220, 18)
local TOUCH = UserInputService.TouchEnabled

local player = Players.LocalPlayer

local TravelController = {}

local function corner(parent: Instance, radius: number)
	Instance.new("UICorner", parent).CornerRadius = UDim.new(0, radius)
end

local function returnEndsAt(): number?
	local value = player:GetAttribute("ReturnEndsAt")
	return if typeof(value) == "number" then value else nil
end

local function inCity(): boolean
	return player:GetAttribute("Zone") == World.City
end

function TravelController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Travel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Botón: en PC a la izquierda del de habilidades; en pantallas táctiles arriba
	-- al centro, porque la columna de la derecha llega al arco de los botones de combate.
	local toggle = Instance.new("TextButton")
	toggle.Name = "ReturnToCity"
	toggle.AnchorPoint = if TOUCH then Vector2.new(0.5, 0) else Vector2.new(1, 0)
	toggle.Position = if TOUCH then UDim2.new(0.5, 0, 0, 12) else UDim2.new(1, -366, 0, 12)
	toggle.Size = UDim2.fromOffset(110, 36)
	toggle.BackgroundColor3 = DARK
	toggle.BackgroundTransparency = 0.2
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 15
	toggle.TextColor3 = TEXT
	toggle.Parent = gui
	corner(toggle, 8)
	local function toggleText()
		toggle.Text = if TOUCH
			then Locale.T("Travel.Toggle")
			else Locale.T("Travel.ToggleKey", { key = SettingsController.ActionLabel("ReturnToCity") })
	end
	toggleText()
	SettingsController.OnChanged(toggleText)

	-- Se ve fuera de la ciudad y mientras no haya un panel abierto (como los demás botones).
	local function refreshToggle()
		-- En el barco del tutorial no hay vuelta: se sale terminándolo o saltándolo.
		toggle.Visible = not inCity()
			and player:GetAttribute("Zone") ~= Tutorial.Zone
			and player:GetAttribute("OpenPanel") == nil
	end
	refreshToggle()
	player:GetAttributeChangedSignal("Zone"):Connect(refreshToggle)
	player:GetAttributeChangedSignal("OpenPanel"):Connect(refreshToggle)

	local function press()
		if inCity() then
			return
		end
		Remotes.Event("ReturnToCity"):FireServer(returnEndsAt() == nil)
	end
	toggle.Activated:Connect(press)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "ReturnToCity") then
			press()
		end
	end)

	-- Barra de canalización sobre el personaje (abajo están la de los hechizos y,
	-- en móvil, los botones de combate).
	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0.5, 0.5)
	back.Position = UDim2.fromScale(0.5, 0.3)
	back.Size = UDim2.fromOffset(BAR_SIZE.X, BAR_SIZE.Y)
	back.BackgroundColor3 = DARK
	back.BackgroundTransparency = 0.2
	back.BorderSizePixel = 0
	back.Visible = false
	back.Parent = gui
	corner(back, 6)
	local stroke = Instance.new("UIStroke")
	stroke.Color = BAR_COLOR
	stroke.Thickness = 1.5
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = BAR_COLOR
	fill.BorderSizePixel = 0
	fill.Parent = back
	corner(fill, 6)
	local barLabel = Instance.new("TextLabel")
	barLabel.BackgroundTransparency = 1
	barLabel.Size = UDim2.fromScale(1, 1)
	barLabel.Font = Enum.Font.GothamBold
	barLabel.TextSize = 13
	barLabel.TextColor3 = Color3.new(1, 1, 1)
	barLabel.TextStrokeTransparency = 0.4
	barLabel.ZIndex = 2
	barLabel.Text = Locale.T("Travel.Channel")
	barLabel.Parent = back

	-- Si la barra desaparece sin llegar a la ciudad, se cortó.
	player:GetAttributeChangedSignal("ReturnEndsAt"):Connect(function()
		if returnEndsAt() == nil and back.Visible and not inCity() then
			FeedbackController.PlayLocal("CastCancel")
		end
	end)

	-- Cuenta para reaparecer.
	local respawnLabel = Instance.new("TextLabel")
	respawnLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	respawnLabel.Position = UDim2.fromScale(0.5, 0.42)
	respawnLabel.Size = UDim2.fromOffset(360, 40)
	respawnLabel.BackgroundTransparency = 1
	respawnLabel.Font = Enum.Font.GothamBold
	respawnLabel.TextSize = 24
	respawnLabel.TextColor3 = TEXT
	respawnLabel.TextStrokeTransparency = 0.3
	respawnLabel.Visible = false
	respawnLabel.Parent = gui
	local respawnAt: number? = nil

	local function onCharacter(character: Model)
		respawnAt = nil
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				respawnAt = os.clock() + World.RespawnTime
			end)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	RunService.RenderStepped:Connect(function()
		local endsAt = returnEndsAt()
		back.Visible = endsAt ~= nil
		if endsAt then
			local left = endsAt - workspace:GetServerTimeNow()
			fill.Size = UDim2.fromScale(math.clamp(1 - left / World.ReturnChannel, 0, 1), 1)
		end
		local at = respawnAt
		respawnLabel.Visible = at ~= nil
		if at then
			respawnLabel.Text = Locale.T("Travel.Respawn", { seconds = math.max(1, math.ceil(at - os.clock())) })
		end
	end)
end

return TravelController
