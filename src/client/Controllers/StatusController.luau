--!strict
-- Estados de control que se ven en los enemigos (server/Combat/Status):
-- ralentizado con un tinte celeste suave, congelado con una capa de hielo
-- marcada, enredado (Red del Trampero) con un contorno de cuerda, ardiendo
-- (quemaduras de Fuego) con un tinte naranja, envenenado con un tinte verde veneno y con el Dolor sombrío del Sacerdote con un tinte
-- índigo, y debilitado (Maldición de debilidad del Brujo) con un tinte violeta.
-- Lee los atributos SlowUntil, FrozenUntil, RootedUntil, BurningUntil,
-- PoisonedUntil, PainedUntil y WeakenedUntil del modelo; si hay varios, manda
-- el primero de esta lista: congelado, enredado, ralentizado, ardiendo,
-- envenenado, dolorido, debilitado.
-- Roblox dibuja como mucho 31 Highlight a la vez: solo existen mientras dura
-- el estado.
--
-- En los jugadores (Warrior): contorno carmesí mientras está enfurecido
-- (atributo EnragedUntil del personaje) y de acero mientras recibe menos daño
-- por Muro de escudo, Bastión o Barrera (GuardUntil), y azul cielo mientras
-- tiene un escudo que absorbe daño (Shield y ShieldUntil: Barrera de maná,
-- Escudo de luz). Manda la protección, después el enfurecido y después el escudo.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)

local ICE = Color3.fromRGB(160, 225, 255)
local ROPE = Color3.fromRGB(200, 160, 100) -- madera clara de los efectos del Ranger
local VENOM = Color3.fromRGB(200, 240, 40)
local FIRE = Color3.fromRGB(255, 120, 35) -- fuego naranja del Mage (Data/Feedback)
local VOID = Color3.fromRGB(95, 60, 170) -- sombra del Sacerdote (Data/Feedback)
local SHIELD = Color3.fromRGB(140, 210, 255) -- azul cielo de los escudos (GUIA-VISUAL.md)
local CURSE = Classes.Warlock.Color -- violeta del Brujo
local PAIN_FILL = 0.75
local WEAKEN_FILL = 0.75
local ROOTED_FILL = 0.7
local POISON_FILL = 0.8
local BURN_FILL = 0.8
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
	local burning = untilOf(model, "BurningUntil") > now
	local poisoned = untilOf(model, "PoisonedUntil") > now
	local pained = untilOf(model, "PainedUntil") > now
	local weakened = untilOf(model, "WeakenedUntil") > now
	local highlight = model:FindFirstChild("StatusHighlight")
	if not frozen and not rooted and not slowed and not burning and not poisoned and not pained and not weakened then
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
	elseif burning then
		h.FillColor, h.OutlineColor = FIRE, FIRE
		h.FillTransparency, h.OutlineTransparency = BURN_FILL, 1
	elseif poisoned then
		h.FillColor, h.OutlineColor = VENOM, VENOM
		h.FillTransparency, h.OutlineTransparency = POISON_FILL, 1
	elseif pained then
		h.FillColor, h.OutlineColor = VOID, VOID
		h.FillTransparency, h.OutlineTransparency = PAIN_FILL, 1
	else
		h.FillColor, h.OutlineColor = CURSE, CURSE
		h.FillTransparency, h.OutlineTransparency = WEAKEN_FILL, 1
	end
end

-- Contorno de los estados del jugador sobre su personaje.
local function updatePlayer(character: Model, now: number)
	local guarded = untilOf(character, "GuardUntil") > now
	local enraged = untilOf(character, "EnragedUntil") > now
	local shield = character:GetAttribute("Shield")
	local shielded = untilOf(character, "ShieldUntil") > now and typeof(shield) == "number" and shield > 0
	local highlight = character:FindFirstChild("PlayerStatusHighlight")
	if not guarded and not enraged and not shielded then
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
	local color = if guarded then GUARD elseif enraged then ENRAGE else SHIELD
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
					or model:GetAttribute("BurningUntil")
					or model:GetAttribute("PoisonedUntil")
					or model:GetAttribute("PainedUntil")
					or model:GetAttribute("WeakenedUntil")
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
						or character:GetAttribute("ShieldUntil")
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
