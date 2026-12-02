--!strict
-- Luz de relleno: el place trae la luz ambiente en negro y los lados sin sol de
-- los mobs y de los personajes salen casi negros. Se sube a un azul grisáceo
-- suave, solo si está más oscura (si un día el place se pone más clara, no se toca).

local Lighting = game:GetService("Lighting")

local FILL = Color3.fromRGB(80, 85, 105)

local LightingService = {}

local function luminance(color: Color3): number
	return color.R * 0.299 + color.G * 0.587 + color.B * 0.114
end

function LightingService:Init()
	if luminance(Lighting.Ambient) < luminance(FILL) then
		Lighting.Ambient = FILL
	end
end

return LightingService
