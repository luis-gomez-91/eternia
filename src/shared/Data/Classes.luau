--!strict
-- Clases del juego como datos. Ver PLAN.md, sección "Clases".
-- Fase 0: las 6 clases con su ataque básico y sus 3 activas de clase.

export type Resource = "Energy" | "Mana"
export type Role = "Tank" | "Healer" | "Damage" | "Support"

export type ClassDef = {
	Id: string, -- su nombre sale de la tabla de textos: clave Class.<Id>
	Order: number, -- orden en el selector
	Resource: Resource,
	Roles: { Role },
	BasicAttack: string,
	-- Ataque básico propio de una forma de llevar las armas (Data/Stances).
	StanceAttacks: { [string]: string }?,
	MaxResource: number, -- el Maná sube además con el Intelecto del equipo (Gear.MaxMana)
	-- Maná: empieza lleno y se recupera solo (esta fracción de MaxResource por segundo).
	-- Energía: empieza en 0 y la genera el ataque básico.
	ResourceRegen: number,
	Actives: { string }, -- activas de clase, en orden de tecla (1, 2, 3)
	Ultimate: string, -- definitiva (tecla R); provisoria hasta las especializaciones
	-- Color de la clase (GUIA-VISUAL.md, "Colores de las clases"): sus efectos,
	-- el acento del arma provisoria y el borde de sus botones.
	Color: Color3,
	-- Tipo de armadura (PLAN.md, "Clases"): elige la versión de cada set de
	-- apariencia que usa la clase (Data/Sets).
	Armor: "Plate" | "Leather" | "Cloth",
}

local Classes: { [string]: ClassDef } = {
	Warrior = {
		Id = "Warrior",
		Order = 1,
		Resource = "Energy",
		Roles = { "Tank", "Damage" },
		BasicAttack = "WarriorCombo",
		StanceAttacks = { TwoHand = "WarriorGreatCombo", Dual = "WarriorDualCombo" },
		MaxResource = 100,
		ResourceRegen = 0,
		Actives = { "Cleave", "BattleShout", "Charge" },
		Ultimate = "Whirlwind",
		Color = Color3.fromRGB(160, 32, 46),
		Armor = "Plate",
	},
	Paladin = {
		Id = "Paladin",
		Order = 2,
		Resource = "Energy",
		Roles = { "Tank", "Healer", "Damage" },
		BasicAttack = "PaladinCombo",
		StanceAttacks = { Hammer = "PaladinHammerCombo" },
		MaxResource = 100,
		ResourceRegen = 0,
		Actives = { "HolyStrike", "Consecration", "HealingLight" },
		Ultimate = "DawnHammer",
		Color = Color3.fromRGB(224, 160, 48),
		Armor = "Plate",
	},
	Ranger = {
		Id = "Ranger",
		Order = 3,
		Resource = "Energy",
		Roles = { "Damage" },
		BasicAttack = "RangerShot",
		StanceAttacks = { Crossbow = "CrossbowShot" },
		MaxResource = 100,
		ResourceRegen = 0,
		Actives = { "PowerShot", "ArrowRain", "Disengage" },
		Ultimate = "Volley",
		Color = Color3.fromRGB(216, 200, 58),
		Armor = "Leather",
	},
	Mage = {
		Id = "Mage",
		Order = 4,
		Resource = "Mana",
		Roles = { "Damage" },
		BasicAttack = "MagicBolt",
		MaxResource = 150,
		ResourceRegen = 0.02,
		Actives = { "ArcaneOrb", "Blink", "ManaBarrier" },
		Ultimate = "MeteorShower",
		Color = Color3.fromRGB(47, 107, 255),
		Armor = "Cloth",
	},
	Priest = {
		Id = "Priest",
		Order = 5,
		Resource = "Mana",
		Roles = { "Healer", "Damage" },
		BasicAttack = "LightRay",
		MaxResource = 150,
		ResourceRegen = 0.02,
		Actives = { "Smite", "Heal", "HolyNova" },
		Ultimate = "DivineHymn",
		Color = Color3.fromRGB(255, 244, 214),
		Armor = "Cloth",
	},
	Warlock = {
		Id = "Warlock",
		Order = 6,
		Resource = "Mana",
		Roles = { "Damage", "Support" },
		BasicAttack = "ShadowBolt",
		MaxResource = 150,
		ResourceRegen = 0.02,
		Actives = { "Corruption", "DrainLife", "ShadowBlast" },
		Ultimate = "ShadowPact",
		Color = Color3.fromRGB(138, 63, 208),
		Armor = "Cloth",
	},
}

for _, class in Classes do
	table.freeze(class.Roles)
	table.freeze(class.Actives)
	table.freeze(class)
end

return table.freeze(Classes)
