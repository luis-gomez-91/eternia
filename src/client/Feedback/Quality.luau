--!strict
-- Modo de gráficos (alto o bajo) para los efectos de combate. Las reglas están
-- en Data/Feedback.Graphics:
--   * Atributo "GraphicsMode" del jugador: "Low" o "High" lo fija a mano
--     (el menú de opciones lo pondrá; sirve también para probar en Studio).
--   * Sin atributo (automático): bajo si la calidad gráfica de Roblox está en
--     AutoQualityMax o menos; con calidad "Automática", bajo desde que los FPS
--     se mantienen por debajo de LowFps (hasta el fin de la sesión).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Feedback = require(ReplicatedStorage.Shared.Data.Feedback)

local Graphics = Feedback.Graphics
local MODE_ATTRIBUTE = "GraphicsMode"

local Quality = {}

local player = Players.LocalPlayer
local gameSettings = UserSettings():GetService("UserGameSettings")

local lowByFps = false

-- Calidad elegida en el menú de Roblox (1 a 10), o nil si es "Automática".
local function savedQuality(): number?
	local ok, setting = pcall(function()
		return gameSettings.SavedQualityLevel
	end)
	if not ok or setting == Enum.SavedQualitySetting.Automatic then
		return nil
	end
	return setting.Value
end

function Quality.IsLow(): boolean
	local mode = player and player:GetAttribute(MODE_ATTRIBUTE)
	if mode == "Low" then
		return true
	elseif mode == "High" then
		return false
	end
	local level = savedQuality()
	if level then
		return level <= Graphics.AutoQualityMax
	end
	return lowByFps
end

-- Reglas del modo bajo (Data/Feedback.Graphics.Low).
Quality.Low = Graphics.Low

-- Cantidad de piezas de un efecto según el modo (al menos 1).
function Quality.Pieces(count: number): number
	if Quality.IsLow() then
		return math.max(1, math.round(count * Graphics.Low.PieceScale))
	end
	return count
end

-- Promedio de FPS por ventanas de FpsWindow segundos, desde FpsGrace segundos
-- después de entrar (al cargar los FPS bajan siempre).
if RunService:IsClient() then
	task.delay(Graphics.FpsGrace, function()
		local frames = 0
		local elapsed = 0
		local connection: RBXScriptConnection
		connection = RunService.Heartbeat:Connect(function(dt)
			frames += 1
			elapsed += dt
			if elapsed >= Graphics.FpsWindow then
				if frames / elapsed < Graphics.LowFps then
					lowByFps = true
					connection:Disconnect()
				end
				frames = 0
				elapsed = 0
			end
		end)
	end)
end

return Quality
