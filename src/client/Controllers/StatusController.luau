--!strict
-- Estados de control que se ven en los enemigos (server/Combat/Status):
-- ralentizado con un tinte celeste suave y congelado con una capa de hielo
-- marcada. Lee los atributos SlowUntil y FrozenUntil del modelo.
-- Roblox dibuja como mucho 31 Highlight a la vez: solo existen mientras dura
-- el estado.
--
-- En los jugadores (Warrior): contorno carmesí mientras está enfurecido
-- (atributo EnragedUntil del personaje) y de acero mientras recibe menos daño
-- por Muro de escudo o Bastión (GuardUntil). La protección manda si hay las dos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)

local ICE = Color3.fromRGB(160, 225, 255)
local SLOW_FILL = 0.8
local FROZEN_FILL = 0.35
local CHECK_INTERVAL = 0.15
local ENRAGE = Classes.Warrior.Color
local GUARD = Color3.fromRGB(225, 235, 255) -- acero, como los efectos del Warrior
local PLAYER_FILL = 0.85

local StatusController = {}

local function untilOf(model: Instance, attribute: string): number
	local value = model:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function update(model: Instance, now: number)
	local frozen = untilOf(model, "FrozenUntil") > now
	local slowed = not frozen and untilOf(model, "SlowUntil") > now
	local highlight = model:FindFirstChild("StatusHighlight")
	if not frozen and not slowed then
		if highlight then
			highlight:Destroy()
		end
		return
	end
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "StatusHighlight"
		h.FillColor = ICE
		h.OutlineColor = ICE
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		highlight = h
	end
	local h = highlight :: Highlight
	h.FillTransparency = if frozen then FROZEN_FILL else SLOW_FILL
	h.OutlineTransparency = if frozen then 0 else 1
end

-- Contorno de los estados del jugador sobre su personaje.
local function updatePlayer(character: Model, now: number)
	local guarded = untilOf(character, "GuardUntil") > now
	local enraged = untilOf(character, "EnragedUntil") > now
	local highlight = character:FindFirstChild("PlayerStatusHighlight")
	if not guarded and not enraged then
		if highlight then
			highlight:Destroy()
		end
		return
	end
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "PlayerStatusHighlight"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.FillTransparency = PLAYER_FILL
		h.Parent = character
		highlight = h
	end
	local h = highlight :: Highlight
	local color = if guarded then GUARD else ENRAGE
	h.FillColor = color
	h.OutlineColor = color
end

function StatusController:Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			local now = workspace:GetServerTimeNow()
			for _, model in CollectionService:GetTagged("Enemy") do
				if
					model:GetAttribute("SlowUntil")
					or model:GetAttribute("FrozenUntil")
					or model:FindFirstChild("StatusHighlight")
				then
					update(model, now)
				end
			end
			for _, player in Players:GetPlayers() do
				local character = player.Character
				if
					character
					and (
						character:GetAttribute("GuardUntil")
						or character:GetAttribute("EnragedUntil")
						or character:FindFirstChild("PlayerStatusHighlight")
					)
				then
					updatePlayer(character, now)
				end
			end
		end
	end)
end

return StatusController
