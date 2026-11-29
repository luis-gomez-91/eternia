--!strict
-- Pasivas como datos. Ver PLAN.md, "Cómo funcionan las habilidades": no se
-- aprietan, siempre están encendidas y cambian cómo funcionan las activas.
-- Van de rango 0 (apagada) a 5; cada valor de `PerRank` se multiplica por el
-- rango, así que el rango 5 da el número del plan. Qué hace cada una lo
-- programa el servidor (Combat/Passives); aquí solo están sus números.

export type PassiveDef = {
	Id: string, -- su nombre sale de la tabla de textos: clave Ability.<Id>
	Icon: string?,
	PerRank: { [string]: number },
	-- Número de su descripción (Ability.<Id>.Desc) en la pantalla de habilidades:
	-- el valor de `Key` en el rango actual por `Scale`, en el argumento `Arg`.
	Shows: { Arg: string, Key: string, Scale: number },
	MaxStacks: number?, -- acumulaciones como máximo (Calor creciente)
	Duration: number?, -- segundos del efecto que deja (Armadura de escarcha, Congelación)
	Ticks: number?, -- pulsos de la quemadura que deja (Piel de brasas)
	Interval: number?,
}

local Passives: { [string]: PassiveDef } = {
	-- Mage de Fuego
	-- Los críticos dejan al enemigo ardiendo 4 s más (en rango 5).
	Ignition = {
		Id = "Ignition",
		Icon = "rbxassetid://85595001685393",
		Shows = { Arg = "seconds", Key = "BurnSeconds", Scale = 1 },
		PerRank = { BurnSeconds = 0.8 },
	},
	-- Cada Bola de fuego que acierta da +5% de crítico (en rango 5), hasta 5
	-- veces. Se reinicia al hacer un crítico.
	RisingHeat = {
		Id = "RisingHeat",
		Icon = "rbxassetid://120673090117127",
		Shows = { Arg = "percent", Key = "CritPerStack", Scale = 100 },
		PerRank = { CritPerStack = 0.01 },
		MaxStacks = 5,
	},
	-- Quien te golpea cuerpo a cuerpo se quema: 3 pulsos de 10 de daño en rango 5.
	EmberSkin = {
		Id = "EmberSkin",
		Icon = "rbxassetid://117008409198233",
		Shows = { Arg = "damage", Key = "BurnDamage", Scale = 1 },
		PerRank = { BurnDamage = 2 },
		Ticks = 3,
		Interval = 1,
	},
	-- Los enemigos que están ardiendo reciben 10% más de tu daño (en rango 5).
	Pyromaniac = {
		Id = "Pyromaniac",
		Icon = "rbxassetid://74775682881076",
		Shows = { Arg = "percent", Key = "BurningBonus", Scale = 100 },
		PerRank = { BurningBonus = 0.02 },
	},

	-- Mage de Escarcha
	-- Lanza de hielo contra enemigos congelados: +50% de crítico (en rango 5).
	Shatter = {
		Id = "Shatter",
		Icon = "rbxassetid://76914509255163",
		Shows = { Arg = "percent", Key = "CritVsFrozen", Scale = 100 },
		PerRank = { CritVsFrozen = 0.1 },
	},
	-- Los enemigos ralentizados o congelados reciben 10% más de tu daño (en rango 5).
	BitingCold = {
		Id = "BitingCold",
		Icon = "rbxassetid://72663334829705",
		Shows = { Arg = "percent", Key = "ChilledBonus", Scale = 100 },
		PerRank = { ChilledBonus = 0.02 },
	},
	-- Quien te golpea cuerpo a cuerpo queda 30% más lento durante 3 s (en rango 5).
	FrostArmor = {
		Id = "FrostArmor",
		Icon = "rbxassetid://114183318451492",
		Shows = { Arg = "percent", Key = "Slow", Scale = 100 },
		PerRank = { Slow = 0.06 },
		Duration = 3,
	},
	-- Cada Lanza de hielo a un enemigo ralentizado tiene 20% de congelarlo 1,5 s (en rango 5).
	Frostbite = {
		Id = "Frostbite",
		Icon = "rbxassetid://108329968860716",
		Shows = { Arg = "percent", Key = "FreezeChance", Scale = 100 },
		PerRank = { FreezeChance = 0.04 },
		Duration = 1.5,
	},

	-- Mage Arcano
	-- Cada Explosión arcana tiene 20% de dejar gratis los próximos Misiles arcanos (en rango 5).
	Clearcasting = {
		Id = "Clearcasting",
		Icon = "rbxassetid://74871613535269",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.04 },
	},
	-- Cada carga arcana da +5% de crítico a todos tus hechizos (en rango 5).
	ArcaneSurge = {
		Id = "ArcaneSurge",
		Icon = "rbxassetid://78640731358244",
		Shows = { Arg = "percent", Key = "CritPerCharge", Scale = 100 },
		PerRank = { CritPerCharge = 0.01 },
	},
	-- Parpadeo te deja un escudo del 10% de tu vida durante 4 s (en rango 5).
	Displacement = {
		Id = "Displacement",
		Icon = "rbxassetid://91167088117841",
		Shows = { Arg = "percent", Key = "Absorb", Scale = 100 },
		PerRank = { Absorb = 0.02 },
		Duration = 4,
	},
	-- Cada carga que gastan los Misiles arcanos devuelve 2,5% de tu maná (en rango 5).
	ArcaneMastery = {
		Id = "ArcaneMastery",
		Icon = "rbxassetid://120128372494222",
		Shows = { Arg = "percent", Key = "ManaPerCharge", Scale = 100 },
		PerRank = { ManaPerCharge = 0.005 },
	},
}

for _, def in Passives do
	table.freeze(def.Shows)
	table.freeze(def.PerRank)
	table.freeze(def)
end

-- Valor de un efecto de la pasiva en `rank` (0 si está apagada).
local function value(passiveId: string, key: string, rank: number): number
	local def = Passives[passiveId]
	return if def and rank > 0 then (def.PerRank[key] or 0) * rank else 0
end

return table.freeze({
	Passives = table.freeze(Passives),
	Value = value,
})
