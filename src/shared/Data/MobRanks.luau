--!strict
-- Rangos de los mobs (PLAN.md, "Rangos de los mobs"): un mob común puede
-- aparecer Raro, Épico o Legendario, con más vida, daño y XP, más grande y con
-- rasgos que cambian cómo pelea. Un rasgo es una pasiva o un ataque de
-- Data/Mobs (o más velocidad), así que sirve para cualquier mob sin modelo nuevo.
-- Los élites con nombre, los jefes, los objetos y los ayudantes no tienen rango.

local Items = require(script.Parent.Items)
local Mobs = require(script.Parent.Mobs)

export type Rank = "Rare" | "Epic" | "Legendary"
export type Trait = "Swift" | "Fury" | "Tough" | "Shield" | "Caller" | "Venom" | "Burst"

export type RankDef = {
	Health: number,
	Damage: number,
	Xp: number,
	Scale: number, -- tamaño del cuerpo y de la placa
	Traits: number, -- cuántos rasgos al azar
	Always: { Trait }?, -- rasgos fijos, además de los del azar
	Attacks: { string }, -- ataques avisados que suma
	Color: Color3, -- el de la rareza del equipo
	Aura: boolean?,
}

export type TraitDef = {
	Passive: Mobs.MobPassive?,
	Attack: string?,
	Speed: number?, -- multiplica su velocidad
}

local MobRanks = {}

MobRanks.Ranks = {
	Rare = {
		Health = 2,
		Damage = 1.2,
		Xp = 3,
		Scale = 1.15,
		Traits = 1,
		Attacks = {},
		Color = Items.Rarities.Rare.Color,
	},
	Epic = {
		Health = 5,
		Damage = 1.4,
		Xp = 8,
		Scale = 1.25,
		Traits = 2,
		Attacks = { "RankQuake" },
		Color = Items.Rarities.Epic.Color,
		Aura = true,
	},
	Legendary = {
		Health = 15,
		Damage = 1.6,
		Xp = 20,
		Scale = 1.4,
		Traits = 2,
		Always = { "Caller" },
		Attacks = { "RankNova", "RankQuake" },
		Color = Items.Rarities.Legendary.Color,
		Aura = true,
	},
} :: { [Rank]: RankDef }

-- El nombre que se ve sale de la clave MobTrait.<Id>.
MobRanks.Traits = {
	Swift = { Speed = 1.3 },
	Fury = { Passive = "Enrage" },
	Tough = { Passive = "Tough" },
	Shield = { Attack = "RankShield" },
	Caller = { Attack = "RankCall" },
	Venom = { Passive = "Venom" },
	Burst = { Passive = "Burst" },
} :: { [Trait]: TraitDef }

-- Un mob común reaparece Raro 1 de cada 15 veces.
MobRanks.RareChance = 1 / 15
-- Un Épico por zona: el primero a los `First` s de abrir el servidor y los
-- demás a los `Interval` s de caer el anterior. `Legendary` es la probabilidad
-- de que en su lugar salga un Legendario. No salen con un jugador a menos de
-- `Clear` studs.
MobRanks.Timer = table.freeze({ First = 600, Interval = 900, Legendary = 0.1, Clear = 60 })

local TRAIT_ORDER: { Trait } = { "Swift", "Fury", "Tough", "Shield", "Caller", "Venom", "Burst" }

-- Si un mob puede tener rango.
function MobRanks.Eligible(def: Mobs.MobDef): boolean
	return def.Template ~= nil
		and def.Template ~= "Elite"
		and not def.Elite
		and not def.Boss
		and not def.Phases
		and def.WalkSpeed > 0
end

-- Rango con que reaparece un mob común (nil: Normal).
function MobRanks.RollRespawn(def: Mobs.MobDef, rng: Random): Rank?
	return if MobRanks.Eligible(def) and rng:NextNumber() < MobRanks.RareChance then "Rare" else nil
end

-- Rasgos de un mob con ese rango: sin repetir ni darle una pasiva que ya tiene.
function MobRanks.RollTraits(def: Mobs.MobDef, rank: Rank, rng: Random): { Trait }
	local rankDef = MobRanks.Ranks[rank]
	local result: { Trait } = table.clone(rankDef.Always or {} :: { Trait })
	local pool: { Trait } = {}
	for _, trait in TRAIT_ORDER do
		local passive = MobRanks.Traits[trait].Passive
		if not table.find(result, trait) and not (passive and table.find(def.Passives or {}, passive)) then
			table.insert(pool, trait)
		end
	end
	for _ = 1, math.min(rankDef.Traits, #pool) do
		table.insert(result, table.remove(pool, rng:NextInteger(1, #pool)) :: Trait)
	end
	return result
end

-- Copia del mob con lo que suman su rango y sus rasgos a cómo pelea. La vida,
-- el daño y la XP los multiplica MobService.
function MobRanks.Apply(def: Mobs.MobDef, rank: Rank, traits: { Trait }): Mobs.MobDef
	local rankDef = MobRanks.Ranks[rank]
	local ranked = table.clone(def)
	local passives = table.clone(def.Passives or {})
	-- Los ataques que suma van primero: son los de espera larga.
	local attacks = table.clone(rankDef.Attacks)
	for _, trait in traits do
		local traitDef = MobRanks.Traits[trait]
		if traitDef.Passive then
			table.insert(passives, traitDef.Passive)
		end
		if traitDef.Attack then
			table.insert(attacks, traitDef.Attack)
		end
		ranked.WalkSpeed *= traitDef.Speed or 1
	end
	table.move(def.Attacks, 1, #def.Attacks, #attacks + 1, attacks)
	ranked.Passives = passives
	ranked.Attacks = attacks
	ranked.HitRadius = def.HitRadius * rankDef.Scale
	return table.freeze(ranked)
end

return table.freeze(MobRanks)
