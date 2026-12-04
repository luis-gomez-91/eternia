--!strict
-- Reglas nuevas de equipo y stats: 8 ranuras (PLAN.md, "Stats" y "Piezas de
-- equipo"). Data/Items arma con ellas las stats del juego.
-- Sin tipos de Roblox ni textos, para poder probarlo fuera de Studio.

local Progression = require(script.Parent.Progression)

export type Slot = "MainHand" | "OffHand" | "Helmet" | "Shoulders" | "Chest" | "Gloves" | "Boots" | "Amulet"
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary"
export type Armor = "Plate" | "Leather" | "Cloth"

export type Piece = {
	Slot: Slot,
	Rarity: Rarity,
	Level: number,
	TwoHand: boolean?, -- arma de dos manos: va en MainHand y bloquea OffHand
	Shield: boolean?,
	SecondWeapon: boolean?, -- arma de una mano en la mano secundaria
	Focus: string?, -- secundaria de hechicero: Book u Orb
	Weapon: string?, -- tipo de arma de la mano principal (Gear.WeaponBonus)
}

export type Stats = {
	Main: number, -- Fuerza, Agilidad o Intelecto, según la clase
	Stamina: number,
	Health: number,
	Armor: number, -- fracción del daño que quita contra un mob de tu nivel
	Crit: number, -- %
	Haste: number, -- %
}

local Gear = {}

Gear.SlotOrder = { "MainHand", "OffHand", "Helmet", "Shoulders", "Chest", "Gloves", "Boots", "Amulet" } :: { Slot }

-- El escudo cambia su stat principal por Aguante: aguanta más y pega menos.
local SHIELD = { Main = 0, Stamina = 0.5, Crit = 0, Haste = 0 }

-- La segunda arma cambia la mitad de su stat principal por Crítico y Celeridad.
local SECOND_WEAPON = { Main = 0.25, Stamina = 0, Crit = 2, Haste = 2 }

-- Las secundarias de los hechiceros, igual: el libro da Celeridad y el orbe, Crítico.
local FOCUSES = {
	Book = { Main = 0.25, Stamina = 0, Crit = 0, Haste = 2 },
	Orb = { Main = 0.25, Stamina = 0, Crit = 2, Haste = 0 },
} :: { [string]: { Main: number, Stamina: number, Crit: number, Haste: number } }

-- Lo propio de cada tipo de arma en la mano principal, además de su stat: 2% de
-- Crítico, 2% de Celeridad o 0,5 de Aguante. Las claves con nombre de clase son su
-- arma de siempre (espada, maza, arco, bastón, báculo y varita).
local CRIT = { Stamina = 0, Crit = 2, Haste = 0 }
local HASTE = { Stamina = 0, Crit = 0, Haste = 2 }
local STAMINA = { Stamina = 0.5, Crit = 0, Haste = 0 }
Gear.WeaponBonus = {
	Warrior = HASTE,
	Greatsword = CRIT,
	Axe = CRIT,
	GreatAxe = CRIT,
	Paladin = STAMINA,
	Hammer = STAMINA,
	Mace = STAMINA,
	Ranger = HASTE,
	Crossbow = CRIT,
	Mage = HASTE,
	Priest = HASTE,
	Staff = HASTE,
	Warlock = CRIT,
	Wand = CRIT,
	Dagger = HASTE,
} :: { [string]: { Stamina: number, Crit: number, Haste: number } }
local NO_BONUS = { Stamina = 0, Crit = 0, Haste = 0 }

-- Pieza Común de nivel 1.
local SLOTS: { [Slot]: { Main: number, Stamina: number, Crit: number, Haste: number } } = {
	MainHand = { Main = 1.5, Stamina = 0, Crit = 0, Haste = 0 },
	OffHand = { Main = 0.5, Stamina = 0, Crit = 0, Haste = 0 },
	Helmet = { Main = 0.3, Stamina = 0.8, Crit = 0, Haste = 0 },
	Shoulders = { Main = 0.3, Stamina = 0.7, Crit = 0, Haste = 0 },
	Chest = { Main = 0.5, Stamina = 1.2, Crit = 0, Haste = 0 },
	Gloves = { Main = 0.3, Stamina = 0.4, Crit = 2, Haste = 0 },
	Boots = { Main = 0.2, Stamina = 0.4, Crit = 0, Haste = 2 },
	Amulet = { Main = 0.8, Stamina = 0, Crit = 1, Haste = 1 },
}

Gear.RarityMultiplier = { Common = 1, Rare = 1.2, Epic = 1.45, Legendary = 1.75 } :: { [Rarity]: number }

Gear.BaseMain = 10
Gear.BaseStamina = { Plate = 12, Leather = 10, Cloth = 9 } :: { [Armor]: number }
Gear.HealthPerStamina = 10
Gear.BaseCrit = 5
Gear.CritCap = 50
Gear.HasteCap = 30
-- Cuánto del Intelecto que da el equipo sube el maná máximo (0,5 = la mitad).
Gear.ManaShare = 0.5

-- Reducción del set Común completo de tu nivel, cómo se reparte entre las piezas
-- y lo que suma el escudo.
Gear.SetArmor = { Plate = 0.25, Leather = 0.15, Cloth = 0.08 } :: { [Armor]: number }
Gear.ArmorShare = { Helmet = 0.2, Shoulders = 0.15, Chest = 0.35, Gloves = 0.15, Boots = 0.15 } :: { [string]: number }
Gear.ShieldArmor = 0.1
Gear.ArmorCap = 0.6

local function round1(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

-- Con Celeridad (en %), las esperas, las cargas, los canalizados y el ataque
-- básico duran menos.
function Gear.Hasted(seconds: number, haste: number): number
	return seconds / (1 + haste / 100)
end

-- Maná máximo con `main` de Intelecto. Como los costos no crecen con el nivel,
-- solo cuenta lo que el equipo suma sobre la curva de poder.
function Gear.MaxMana(base: number, main: number, level: number): number
	local gear = main / (Gear.BaseMain * Progression.PowerScale(level)) - 1
	return math.floor(base * (1 + Gear.ManaShare * math.max(0, gear)) + 0.5)
end

-- Stats del personaje con su nivel, su tipo de armadura y lo puesto.
function Gear.TotalStats(level: number, armor: Armor, equipped: { Piece }): Stats
	local scale = Progression.PowerScale(level)
	local main = Gear.BaseMain * scale
	local stamina = Gear.BaseStamina[armor] * scale
	local reduction, crit, haste = 0, Gear.BaseCrit, 0

	local twoHand = false
	for _, piece in equipped do
		if piece.Slot == "MainHand" and piece.TwoHand then
			twoHand = true
		end
	end

	for _, piece in equipped do
		if piece.Slot == "OffHand" and twoHand then
			continue
		end
		local base = if piece.Shield
			then SHIELD
			elseif piece.SecondWeapon then SECOND_WEAPON
			else FOCUSES[piece.Focus or ""] or SLOTS[piece.Slot]
		local rarity = Gear.RarityMultiplier[piece.Rarity]
		local grown = Progression.PowerScale(piece.Level) * rarity
		local mainValue = base.Main
		if piece.Slot == "MainHand" and piece.TwoHand then
			mainValue += SLOTS.OffHand.Main -- mismo presupuesto que las dos manos
		end
		local bonus = if piece.Slot == "MainHand" then Gear.WeaponBonus[piece.Weapon or ""] or NO_BONUS else NO_BONUS
		main += mainValue * grown
		stamina += (base.Stamina + bonus.Stamina) * grown
		crit += (base.Crit + bonus.Crit) * rarity
		haste += (base.Haste + bonus.Haste) * rarity
		-- Armadura contra tu nivel: una pieza atrasada quita menos.
		local relative = grown / scale
		reduction += Gear.SetArmor[armor] * (Gear.ArmorShare[piece.Slot] or 0) * relative
		if piece.Shield then
			reduction += Gear.ShieldArmor * relative
		end
	end

	return {
		Main = round1(main),
		Stamina = round1(stamina),
		Health = math.floor(stamina * Gear.HealthPerStamina + 0.5),
		Armor = math.min(reduction, Gear.ArmorCap),
		Crit = math.min(round1(crit), Gear.CritCap),
		Haste = math.min(round1(haste), Gear.HasteCap),
	}
end

-- El daño de una habilidad es el suyo de nivel 1 por esto (PLAN.md, "Stats").
function Gear.DamageScale(stats: Stats): number
	return stats.Main / Gear.BaseMain
end

-- Equipo ya guardado: conserva ranura, rareza y nivel; el arma pasa a la mano
-- principal. Devuelve una copia y no pierde los demás campos.
function Gear.Migrate(item: { [string]: any }): { [string]: any }
	local copy = table.clone(item)
	if copy.Slot == "Weapon" then
		copy.Slot = "MainHand"
	end
	return copy
end

return Gear
