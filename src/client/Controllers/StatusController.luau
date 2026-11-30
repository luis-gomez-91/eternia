--!strict
-- Estados de control que se ven en los enemigos (server/Combat/Status):
-- ralentizado con un tinte celeste suave, congelado con una capa de hielo
-- marcada, enredado (Red del Trampero) con un contorno de cuerda y envenenado
-- con un tinte verde veneno. Lee los atributos SlowUntil, FrozenUntil,
-- RootedUntil y PoisonedUntil del modelo; si hay varios, manda el primero de
-- esa lista al revés (congelado, enredado, ralentizado, envenenado).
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
local ROPE = Color3.fromRGB(200, 160, 100) -- madera clara de los efectos del Ranger
local VENOM = Color3.fromRGB(200, 240, 40)
local ROOTED_FILL = 0.7
local POISON_FILL = 0.8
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
	local rooted = untilOf(model, "RootedUntil") > now
	local slowed = untilOf(model, "SlowUntil") > now
	local poisoned = untilOf(model, "PoisonedUntil") > now
	local highlight = model:FindFirstChild("StatusHighlight")
	if not frozen and not rooted and not slowed and not poisoned then
		if highlight then
			highlight:Destroy()
		end
		return
	end
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "StatusHighlight"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		highlight = h
	end
	local h = highlight :: Highlight
	if frozen then
		h.FillColor, h.OutlineColor = ICE, ICE
		h.FillTransparency, h.OutlineTransparency = FROZEN_FILL, 0
	elseif rooted then
		h.FillColor, h.OutlineColor = ROPE, ROPE
		h.FillTransparency, h.OutlineTransparency = ROOTED_FILL, 0
	elseif slowed then
		h.FillColor, h.OutlineColor = ICE, ICE
		h.FillTransparency, h.OutlineTransparency = SLOW_FILL, 1
	else
		h.FillColor, h.OutlineColor = VENOM, VENOM
		h.FillTransparency, h.OutlineTransparency = POISON_FILL, 1
	end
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
					or model:GetAttribute("RootedUntil")
					or model:GetAttribute("PoisonedUntil")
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
