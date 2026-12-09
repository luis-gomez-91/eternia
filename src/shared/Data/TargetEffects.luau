--!strict
-- Efectos que muestra el marco del objetivo (TargetFrameController), en este
-- orden: cada uno lee un atributo del modelo y se dibuja con el ícono de la
-- habilidad que lo pone y un borde de su color. `Until` es la hora del
-- servidor en que termina (se ve la cuenta); `Flag`, un atributo verdadero, y
-- `Amount`, un número mayor que 0 (los dos sin cuenta). Cambiar un ícono es
-- cambiar la habilidad o el color aquí.

local Abilities = require(script.Parent.Abilities)

export type Kind = "Until" | "Flag" | "Amount"

export type Effect = {
	Attribute: string,
	Kind: Kind,
	Ability: string, -- de Data/Abilities: su ícono
	Color: Color3,
	Debuff: boolean, -- borde fino del color (perjudica) o grueso (ayuda)
}

local TargetEffects = {}

local function effect(attribute: string, kind: Kind, ability: string, color: Color3, debuff: boolean): Effect
	return { Attribute = attribute, Kind = kind, Ability = ability, Color = color, Debuff = debuff }
end

-- En un enemigo: los estados de server/Combat/Status y los daños en el tiempo
-- de los jugadores, y después lo que lo ayuda a él.
TargetEffects.Enemy = {
	effect("FrozenUntil", "Until", "FrostNova", Color3.fromRGB(160, 225, 255), true),
	effect("RootedUntil", "Until", "Net", Color3.fromRGB(200, 160, 100), true),
	effect("SlowUntil", "Until", "IceLance", Color3.fromRGB(160, 225, 255), true),
	effect("BurningUntil", "Until", "Fireball", Color3.fromRGB(255, 120, 35), true),
	effect("PoisonedUntil", "Until", "PoisonBomb", Color3.fromRGB(200, 240, 40), true),
	effect("PainedUntil", "Until", "ShadowPain", Color3.fromRGB(95, 60, 170), true),
	effect("CorruptedUntil", "Until", "Corruption", Color3.fromRGB(150, 90, 210), true),
	effect("WeakenedUntil", "Until", "CurseOfWeakness", Color3.fromRGB(150, 90, 210), true),
	effect("Enraged", "Flag", "Recklessness", Color3.fromRGB(255, 70, 45), false),
	effect("ShieldHP", "Amount", "LightShield", Color3.fromRGB(255, 215, 110), false),
} :: { Effect }

-- En un aliado: sus protecciones y lo que le hacen los mobs.
TargetEffects.Ally = {
	effect("ShieldUntil", "Until", "LightShield", Color3.fromRGB(140, 210, 255), false),
	effect("GuardUntil", "Until", "ShieldWall", Color3.fromRGB(225, 235, 255), false),
	effect("EnragedUntil", "Until", "Recklessness", Color3.fromRGB(255, 70, 45), false),
	effect("SlowUntil", "Until", "IceLance", Color3.fromRGB(160, 225, 255), true),
} :: { Effect }

-- Ícono de un efecto.
function TargetEffects.Icon(def: Effect): string
	local ability = Abilities.Actives[def.Ability]
	return if ability then ability.Icon or "" else ""
end

return TargetEffects
