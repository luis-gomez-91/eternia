--!strict
-- Especializaciones como datos. Ver PLAN.md, "Las 18 especializaciones" y
-- "Reglas de especialización". Cada clase elige 1 de 3 en el nivel 10; el
-- equipo sirve para las 3 y se cambia gratis fuera de combate.
--
-- Cada especialización suma 3 activas (espacios 4 a 6, en orden de desbloqueo:
-- niveles 10, 20 y 30), 4 pasivas (15, 25, 35 y 40) y una definitiva (50).
-- Las listas se llenan a medida que se hacen sus habilidades (una clase por
-- PR): una habilidad que todavía no está en Data/Abilities no aparece en la
-- barra ni se puede subir, y sin definitiva propia queda la provisoria de la clase.

local Classes = require(script.Parent.Classes)

export type SpecDef = {
	Id: string, -- "<Clase>.<Rama>"; su nombre sale de la clave Spec.<Id>
	Class: string,
	Order: number, -- orden dentro de su clase en el selector
	-- Rol con que se mide en la zona de práctica y se arma el grupo. Trampero
	-- ("daño y control") y Maldiciones ("daño y soporte") cuentan como daño.
	Role: Classes.Role,
	Actives: { string }, -- espacios 4, 5 y 6
	Passives: { string }, -- pasivas 1 a 4
	Ultimate: string?, -- definitiva (nivel 50)
}

type Kit = { Actives: { string }, Passives: { string }, Ultimate: string? }

local function spec(class: string, branch: string, order: number, role: Classes.Role, kit: Kit?): SpecDef
	return {
		Id = `{class}.{branch}`,
		Class = class,
		Order = order,
		Role = role,
		Actives = if kit then kit.Actives else {},
		Passives = if kit then kit.Passives else {},
		Ultimate = if kit then kit.Ultimate else nil,
	}
end

local LIST: { SpecDef } = {
	spec("Warrior", "Arms", 1, "Damage", {
		Actives = { "MortalStrike", "Execute", "Whirlwind" },
		Passives = { "DeepWounds", "CrushingBlow", "Precision", "Tactician" },
		Ultimate = "Avatar",
	}),
	spec("Warrior", "Fury", 2, "Damage", {
		Actives = { "Bloodthirst", "Recklessness", "HeroicLeap" },
		Passives = { "Enrage", "Frenzy", "Insatiable", "Relentless" },
		Ultimate = "Massacre",
	}),
	spec("Warrior", "Guardian", 3, "Tank", {
		Actives = { "Taunt", "ShieldSlam", "ShieldWall" },
		Passives = { "Block", "IronSkin", "Revenge", "Unbreakable" },
		Ultimate = "Bastion",
	}),
	spec("Paladin", "Protection", 1, "Tank", {
		Actives = { "HolyShield", "Judgment", "DevotionAura" },
		Passives = { "HallowedGround", "FaithShield", "UnwaveringFaith", "RighteousHand" },
		Ultimate = "DivineDefender",
	}),
	spec("Paladin", "Holy", 2, "Healer", {
		Actives = { "HolyLight", "BeaconOfLight", "LayOnHands" },
		Passives = { "InfusionOfLight", "RadiantLight", "JudgmentOfLight", "Wisdom" },
		Ultimate = "Dawn",
	}),
	spec("Paladin", "Retribution", 3, "Damage", {
		Actives = { "Verdict", "DivineStorm", "HammerOfWrath" },
		Passives = { "SealOfRighteousness", "ArtOfWar", "Zeal", "CrusaderLight" },
		Ultimate = "AvengingWrath",
	}),
	spec("Ranger", "Marksman", 1, "Damage", {
		Actives = { "AimedShot", "RapidFire", "Trueshot" },
		Passives = { "CarefulAim", "Sniper", "ParthianShot", "Lethality" },
		Ultimate = "ArrowStorm",
	}),
	spec("Ranger", "Beasts", 2, "Damage", {
		Actives = { "CallBeast", "BestialWrath", "KillCommand" },
		Passives = { "PackLeader", "WildBond", "Loyalty", "Coordination" },
		Ultimate = "Stampede",
	}),
	spec("Ranger", "Trapper", 3, "Damage", {
		Actives = { "FrostTrap", "PoisonBomb", "Net" },
		Passives = { "ToxicArrows", "Toxins", "SharpTraps", "ToxicHarvest" },
		Ultimate = "Minefield",
	}),
	spec("Mage", "Fire", 1, "Damage", {
		Actives = { "Fireball", "FlameWall", "MeteorShower" },
		Passives = { "Ignition", "RisingHeat", "EmberSkin", "Pyromaniac" },
		Ultimate = "Phoenix",
	}),
	spec("Mage", "Frost", 2, "Damage", {
		Actives = { "IceLance", "FrostNova", "Blizzard" },
		Passives = { "Shatter", "BitingCold", "FrostArmor", "Frostbite" },
		Ultimate = "IceAge",
	}),
	spec("Mage", "Arcane", 3, "Damage", {
		Actives = { "ArcaneBlast", "ArcaneMissiles", "ArcanePower" },
		Passives = { "Clearcasting", "ArcaneSurge", "Displacement", "ArcaneMastery" },
		Ultimate = "Singularity",
	}),
	spec("Priest", "Light", 1, "Healer", {
		Actives = { "Renew", "CircleOfHealing", "HolyWord" },
		Passives = { "HolyFire", "Prayer", "BlindingLight", "DivineGrace" },
		Ultimate = "DivineHymn",
	}),
	spec("Priest", "Discipline", 2, "Healer", {
		Actives = { "LightShield", "Penance", "Atonement" },
		Passives = { "Contrition", "BorrowedTime", "Grace", "Mercy" },
		Ultimate = "Barrier",
	}),
	spec("Priest", "Shadow", 3, "Damage", {
		Actives = { "ShadowPain", "MindFlay", "Shadowform" },
		Passives = { "DarkThoughts", "Despair", "Agony", "VampiricEmbrace" },
		Ultimate = "Void",
	}),
	spec("Warlock", "Curses", 1, "Damage", {
		Actives = { "CurseOfWeakness", "SeedOfCorruption", "SoulHarvest" },
		Passives = { "Malignancy", "SoulSiphon", "Torment", "Misery" },
		Ultimate = "Plague",
	}),
	spec("Warlock", "Summoning", 2, "Damage", {
		Actives = { "SummonImp", "SummonGuardian", "Offering" },
		Passives = { "DemonicMastery", "FelPact", "DemonicWard", "Demonfire" },
		Ultimate = "ColossalDemon",
	}),
	spec("Warlock", "Chaos", 3, "Damage", {
		Actives = { "ChaosBolt", "Immolate", "RainOfFire" },
		Passives = { "ChaoticEnergy", "Conflagration", "Pyroclasm", "Ruin" },
		Ultimate = "Cataclysm",
	}),
}

-- Rangos (PLAN.md, "Puntos"): cada punto sube un rango. Las activas empiezan
-- en 1 al desbloquearse, las pasivas en 0 y la definitiva en 1.
local RANKS = table.freeze({
	Active = table.freeze({ Min = 1, Max = 5 }),
	Passive = table.freeze({ Min = 0, Max = 5 }),
	Ultimate = table.freeze({ Min = 1, Max = 3 }),
})

-- Cada rango de una activa sobre el 1 sube su daño o curación en esta fracción.
local RANK_BONUS = 0.1

local byId: { [string]: SpecDef } = {}
local byClass: { [string]: { SpecDef } } = {}
for _, def in LIST do
	assert(Classes[def.Class], `Especialización de una clase que no existe: {def.Id}`)
	assert(#def.Actives <= 3 and #def.Passives <= 4, `Demasiadas habilidades en {def.Id}`)
	table.freeze(def.Actives)
	table.freeze(def.Passives)
	table.freeze(def)
	byId[def.Id] = def
	local list = byClass[def.Class] or {}
	table.insert(list, def)
	byClass[def.Class] = list
end
for _, list in byClass do
	table.sort(list, function(a, b)
		return a.Order < b.Order
	end)
	table.freeze(list)
end

return table.freeze({
	Specs = table.freeze(byId),
	-- Las 3 especializaciones de la clase, en orden.
	ForClass = function(classId: string): { SpecDef }
		return byClass[classId] or {}
	end,
	Ranks = RANKS,
	RankBonus = RANK_BONUS,
})
