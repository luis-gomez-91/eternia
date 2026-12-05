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
	Threshold: number?, -- fracción de vida bajo la que se activa (Sed insaciable)
	Duration: number?, -- segundos del efecto que deja (Armadura de escarcha, Congelación)
	Ticks: number?, -- pulsos de la quemadura que deja (Piel de brasas)
	Interval: number?,
	Distance: number?, -- studs desde los que cuenta (Francotirador)
}

local Passives: { [string]: PassiveDef } = {
	-- Warrior de Armas
	-- Tus críticos dejan al enemigo sangrando: 3 pulsos de 8 de daño (en rango 5).
	DeepWounds = {
		Id = "DeepWounds",
		Icon = "rbxassetid://92034259636291",
		Shows = { Arg = "damage", Key = "BleedDamage", Scale = 1 },
		PerRank = { BleedDamage = 1.6 },
		Ticks = 3,
		Interval = 1,
	},
	-- El tercer golpe del combo hace 30% más daño (en rango 5).
	CrushingBlow = {
		Id = "CrushingBlow",
		Icon = "rbxassetid://100765813404821",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.06 },
	},
	-- Golpe mortal y Ejecutar tienen +20% de crítico (en rango 5).
	Precision = {
		Id = "Precision",
		Icon = "rbxassetid://97803346942530",
		Shows = { Arg = "percent", Key = "Crit", Scale = 100 },
		PerRank = { Crit = 0.04 },
	},
	-- Cada crítico te da 5 de Energía (en rango 5).
	Tactician = {
		Id = "Tactician",
		Icon = "rbxassetid://92644813695406",
		Shows = { Arg = "energy", Key = "Energy", Scale = 1 },
		PerRank = { Energy = 1 },
	},

	-- Warrior de Furia
	-- Tus críticos te enfurecen: +10% de daño durante 4 s (en rango 5).
	Enrage = {
		Id = "Enrage",
		Icon = "rbxassetid://75948085422046",
		Shows = { Arg = "percent", Key = "DamageBonus", Scale = 100 },
		PerRank = { DamageBonus = 0.02 },
		Duration = 4,
	},
	-- El ataque básico es 15% más rápido (en rango 5).
	Frenzy = {
		Id = "Frenzy",
		Icon = "rbxassetid://83266668293296",
		Shows = { Arg = "percent", Key = "Speed", Scale = 100 },
		PerRank = { Speed = 0.03 },
	},
	-- Con menos de la mitad de la vida, Sed de sangre te cura el doble (en rango 5).
	Insatiable = {
		Id = "Insatiable",
		Icon = "rbxassetid://105019012124033",
		Shows = { Arg = "percent", Key = "DrainBonus", Scale = 100 },
		PerRank = { DrainBonus = 0.2 },
		Threshold = 0.5,
	},
	-- Enfurecido, el ataque básico genera 50% más Energía (en rango 5).
	Relentless = {
		Id = "Relentless",
		Icon = "rbxassetid://135939110672483",
		Shows = { Arg = "percent", Key = "EnergyBonus", Scale = 100 },
		PerRank = { EnergyBonus = 0.1 },
	},

	-- Warrior Guardián
	-- 20% de bloquear un golpe (en rango 5): ese golpe hace la mitad de daño.
	Block = {
		Id = "Block",
		Icon = "rbxassetid://91765332613894",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.04 },
	},
	-- Recibes 10% menos daño (en rango 5).
	IronSkin = {
		Id = "IronSkin",
		Icon = "rbxassetid://114076812433085",
		Shows = { Arg = "percent", Key = "Reduction", Scale = 100 },
		PerRank = { Reduction = 0.02 },
	},
	-- Cada golpe bloqueado te da 10 de Energía (en rango 5).
	Revenge = {
		Id = "Revenge",
		Icon = "rbxassetid://120492509925052",
		Shows = { Arg = "energy", Key = "Energy", Scale = 1 },
		PerRank = { Energy = 2 },
	},
	-- Muro de escudo te cura el 20% de la vida al usarlo (en rango 5).
	Unbreakable = {
		Id = "Unbreakable",
		Icon = "rbxassetid://113307649857901",
		Shows = { Arg = "percent", Key = "Heal", Scale = 100 },
		PerRank = { Heal = 0.04 },
	},

	-- Paladín de Protección
	-- En tu Consagración recibes 10% menos daño (en rango 5).
	HallowedGround = {
		Id = "HallowedGround",
		Icon = "rbxassetid://87287730934783",
		Shows = { Arg = "percent", Key = "Reduction", Scale = 100 },
		PerRank = { Reduction = 0.02 },
	},
	-- Escudo sagrado te da un escudo del 10% de tu vida durante 6 s (en rango 5).
	FaithShield = {
		Id = "FaithShield",
		Icon = "rbxassetid://74371478257562",
		Shows = { Arg = "percent", Key = "Absorb", Scale = 100 },
		PerRank = { Absorb = 0.02 },
		Duration = 6,
	},
	-- Con menos del 35% de vida recibes 20% menos daño (en rango 5).
	UnwaveringFaith = {
		Id = "UnwaveringFaith",
		Icon = "rbxassetid://99511698276698",
		Shows = { Arg = "percent", Key = "Reduction", Scale = 100 },
		PerRank = { Reduction = 0.04 },
		Threshold = 0.35,
	},
	-- Cada golpe del combo te cura el 1% de la vida (en rango 5).
	RighteousHand = {
		Id = "RighteousHand",
		Icon = "rbxassetid://128891480186604",
		Shows = { Arg = "percent", Key = "Heal", Scale = 100 },
		PerRank = { Heal = 0.002 },
	},

	-- Paladín Sagrado
	-- Golpe sagrado tiene 100% (en rango 5) de dejar sin carga la próxima Luz sagrada.
	InfusionOfLight = {
		Id = "InfusionOfLight",
		Icon = "rbxassetid://128363850532777",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.2 },
	},
	-- Tus curaciones son 15% más fuertes (en rango 5).
	RadiantLight = {
		Id = "RadiantLight",
		Icon = "rbxassetid://122876411686002",
		Shows = { Arg = "percent", Key = "HealBonus", Scale = 100 },
		PerRank = { HealBonus = 0.03 },
	},
	-- Cada golpe del combo cura al aliado más herido el 2% de su vida (en rango 5).
	JudgmentOfLight = {
		Id = "JudgmentOfLight",
		Icon = "rbxassetid://132412060226632",
		Shows = { Arg = "percent", Key = "Heal", Scale = 100 },
		PerRank = { Heal = 0.004 },
	},
	-- Cada Luz sagrada te devuelve 10 de Energía (en rango 5).
	Wisdom = {
		Id = "Wisdom",
		Icon = "rbxassetid://84296551258139",
		Shows = { Arg = "energy", Key = "Energy", Scale = 1 },
		PerRank = { Energy = 2 },
	},

	-- Paladín de Castigo
	-- El combo hace 20% más daño (en rango 5).
	SealOfRighteousness = {
		Id = "SealOfRighteousness",
		Icon = "rbxassetid://110086636356351",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.04 },
	},
	-- Cada golpe del combo tiene 20% (en rango 5) de dejar gratis el próximo Veredicto.
	ArtOfWar = {
		Id = "ArtOfWar",
		Icon = "rbxassetid://128614495140157",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.04 },
	},
	-- Cada Veredicto te da 10% más de daño durante 5 s (en rango 5).
	Zeal = {
		Id = "Zeal",
		Icon = "rbxassetid://80713068590657",
		Shows = { Arg = "percent", Key = "DamageBonus", Scale = 100 },
		PerRank = { DamageBonus = 0.02 },
		Duration = 5,
	},
	-- Tus críticos te curan el 3% de la vida (en rango 5).
	CrusaderLight = {
		Id = "CrusaderLight",
		Icon = "rbxassetid://76980639136818",
		Shows = { Arg = "percent", Key = "Heal", Scale = 100 },
		PerRank = { Heal = 0.006 },
	},

	-- Ranger Tirador
	-- Contra enemigos con más del 70% de vida tienes +40% de crítico (en rango 5).
	CarefulAim = {
		Id = "CarefulAim",
		Icon = "rbxassetid://78999067756149",
		Shows = { Arg = "percent", Key = "Crit", Scale = 100 },
		PerRank = { Crit = 0.08 },
		Threshold = 0.7,
	},
	-- A más de 20 studs del objetivo haces 10% más daño (en rango 5).
	Sniper = {
		Id = "Sniper",
		Icon = "rbxassetid://72364717823654",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.02 },
		Distance = 20,
	},
	-- La Retirada tiene 100% (en rango 5) de dejar sin carga el próximo Disparo apuntado.
	ParthianShot = {
		Id = "ParthianShot",
		Icon = "rbxassetid://88336419646075",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.2 },
	},
	-- Tus críticos hacen 50% más de daño (en rango 5): ×2,5 en vez de ×2.
	Lethality = {
		Id = "Lethality",
		Icon = "rbxassetid://81385444050632",
		Shows = { Arg = "percent", Key = "CritDamage", Scale = 100 },
		PerRank = { CritDamage = 0.1 },
	},

	-- Ranger de Bestias
	-- Tu bestia hace 20% más daño (en rango 5).
	PackLeader = {
		Id = "PackLeader",
		Icon = "rbxassetid://128998289410715",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.04 },
	},
	-- Cada mordida de tu bestia te da 4 de Energía (en rango 5).
	WildBond = {
		Id = "WildBond",
		Icon = "rbxassetid://100084794019148",
		Shows = { Arg = "energy", Key = "Energy", Scale = 1 },
		PerRank = { Energy = 0.8 },
	},
	-- Con tu bestia a menos de 20 studs recibes 10% menos daño (en rango 5).
	Loyalty = {
		Id = "Loyalty",
		Icon = "rbxassetid://108695355317504",
		Shows = { Arg = "percent", Key = "Reduction", Scale = 100 },
		PerRank = { Reduction = 0.02 },
		Distance = 20,
	},
	-- Disparo potente hace que tu bestia muerda al objetivo al instante con
	-- 100% más daño (en rango 5).
	Coordination = {
		Id = "Coordination",
		Icon = "rbxassetid://89490738526262",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.2 },
	},

	-- Ranger Trampero
	-- El ataque básico envenena: 6 de daño por segundo durante 3 s (en rango 5).
	ToxicArrows = {
		Id = "ToxicArrows",
		Icon = "rbxassetid://135582255711950",
		Shows = { Arg = "damage", Key = "PoisonDamage", Scale = 1 },
		PerRank = { PoisonDamage = 1.2 },
		Ticks = 3,
		Interval = 1,
	},
	-- Los enemigos envenenados reciben 10% más de tu daño (en rango 5).
	Toxins = {
		Id = "Toxins",
		Icon = "rbxassetid://88345793558590",
		Shows = { Arg = "percent", Key = "PoisonedBonus", Scale = 100 },
		PerRank = { PoisonedBonus = 0.02 },
	},
	-- Trampa de hielo, Bomba de veneno y Red hacen 25% más daño (en rango 5).
	SharpTraps = {
		Id = "SharpTraps",
		Icon = "rbxassetid://100492912641606",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.05 },
	},
	-- Cada pulso de tu veneno te da 2 de Energía (en rango 5).
	ToxicHarvest = {
		Id = "ToxicHarvest",
		Icon = "rbxassetid://71302845464136",
		Shows = { Arg = "energy", Key = "Energy", Scale = 1 },
		PerRank = { Energy = 0.4 },
	},

	-- Sacerdote de Luz
	-- Castigo deja al objetivo ardiendo de luz: 6 de daño por segundo durante 5 s (en rango 5).
	HolyFire = {
		Id = "HolyFire",
		Icon = "rbxassetid://110852820845995",
		Shows = { Arg = "damage", Key = "DotDamage", Scale = 1 },
		PerRank = { DotDamage = 1.2 },
		Ticks = 5,
		Interval = 1,
	},
	-- Curación tiene 100% (en rango 5) de dejar Renovar en quienes cura.
	Prayer = {
		Id = "Prayer",
		Icon = "rbxassetid://135205308001371",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.2 },
	},
	-- El rayo de luz hace 40% más daño (en rango 5).
	BlindingLight = {
		Id = "BlindingLight",
		Icon = "rbxassetid://91339357500422",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.08 },
	},
	-- Tus curaciones a aliados con menos de la mitad de la vida son 30% más fuertes (en rango 5).
	DivineGrace = {
		Id = "DivineGrace",
		Icon = "rbxassetid://88502990530940",
		Shows = { Arg = "percent", Key = "HealBonus", Scale = 100 },
		PerRank = { HealBonus = 0.06 },
		Threshold = 0.5,
	},

	-- Sacerdote de Disciplina
	-- Castigo cura al aliado más herido el 100% del daño que hace (en rango 5).
	Contrition = {
		Id = "Contrition",
		Icon = "rbxassetid://120244564360610",
		Shows = { Arg = "percent", Key = "Share", Scale = 100 },
		PerRank = { Share = 0.2 },
	},
	-- Escudo de luz te da 10% más de daño durante 6 s (en rango 5).
	BorrowedTime = {
		Id = "BorrowedTime",
		Icon = "rbxassetid://72696813948555",
		Shows = { Arg = "percent", Key = "DamageBonus", Scale = 100 },
		PerRank = { DamageBonus = 0.02 },
		Duration = 6,
	},
	-- Escudo de luz absorbe 30% más (en rango 5).
	Grace = {
		Id = "Grace",
		Icon = "rbxassetid://135494522870975",
		Shows = { Arg = "percent", Key = "AbsorbBonus", Scale = 100 },
		PerRank = { AbsorbBonus = 0.06 },
	},
	-- El rayo de luz cura al aliado más herido el 50% del daño que hace (en rango 5).
	Mercy = {
		Id = "Mercy",
		Icon = "rbxassetid://116863323397323",
		Shows = { Arg = "percent", Key = "Share", Scale = 100 },
		PerRank = { Share = 0.1 },
	},

	-- Sacerdote de Sombra
	-- Cada pulso de tu Dolor sombrío te devuelve 1 de maná (en rango 5).
	DarkThoughts = {
		Id = "DarkThoughts",
		Icon = "rbxassetid://74572060342912",
		Shows = { Arg = "mana", Key = "Mana", Scale = 1 },
		PerRank = { Mana = 0.2 },
	},
	-- Los enemigos con tu Dolor sombrío reciben 10% más de tu daño (en rango 5).
	Despair = {
		Id = "Despair",
		Icon = "rbxassetid://101900373845405",
		Shows = { Arg = "percent", Key = "PainedBonus", Scale = 100 },
		PerRank = { PainedBonus = 0.02 },
	},
	-- Cada pulso de Tortura mental tiene 100% (en rango 5) de renovar tu Dolor sombrío en el objetivo.
	Agony = {
		Id = "Agony",
		Icon = "rbxassetid://88052067653889",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.2 },
	},
	-- El 10% de tu daño de sombra (en rango 5) te cura a ti y a los aliados a menos de 20 studs.
	VampiricEmbrace = {
		Id = "VampiricEmbrace",
		Icon = "rbxassetid://126062300354238",
		Shows = { Arg = "percent", Key = "Heal", Scale = 100 },
		PerRank = { Heal = 0.02 },
		Distance = 20,
	},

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

	-- Brujo de Maldiciones
	-- Tus maldiciones (Corrupción, Maldición de debilidad, Plaga) hacen 40% más daño (en rango 5).
	Malignancy = {
		Id = "Malignancy",
		Icon = "rbxassetid://136713601597384",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.08 },
	},
	-- Drenar vida hace 20% más daño por cada maldición tuya en el objetivo (en rango 5).
	SoulSiphon = {
		Id = "SoulSiphon",
		Icon = "rbxassetid://128311384474437",
		Shows = { Arg = "percent", Key = "BonusPerCurse", Scale = 100 },
		PerRank = { BonusPerCurse = 0.04 },
	},
	-- Los enemigos con tu Corrupción reciben 10% más de tu daño (en rango 5).
	Torment = {
		Id = "Torment",
		Icon = "rbxassetid://136292630915438",
		Shows = { Arg = "percent", Key = "CorruptedBonus", Scale = 100 },
		PerRank = { CorruptedBonus = 0.02 },
	},
	-- Los enemigos con tu Maldición de debilidad reciben 10% más daño de todos (en rango 5).
	Misery = {
		Id = "Misery",
		Icon = "rbxassetid://108860234832318",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.02 },
	},

	-- Brujo de Invocación
	-- Tus demonios hacen 20% más daño (en rango 5).
	DemonicMastery = {
		Id = "DemonicMastery",
		Icon = "rbxassetid://96353572572663",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.04 },
	},
	-- Cada golpe de tus demonios te devuelve 1 de maná (en rango 5).
	FelPact = {
		Id = "FelPact",
		Icon = "rbxassetid://139772618503710",
		Shows = { Arg = "mana", Key = "Mana", Scale = 1 },
		PerRank = { Mana = 0.2 },
	},
	-- Con tu guardián a menos de 20 studs recibes 10% menos daño (en rango 5).
	DemonicWard = {
		Id = "DemonicWard",
		Icon = "rbxassetid://96856726953437",
		Shows = { Arg = "percent", Key = "Reduction", Scale = 100 },
		PerRank = { Reduction = 0.02 },
		Distance = 20,
	},
	-- Explosión de sombra hace que tus demonios ataquen al objetivo al instante
	-- con 100% más daño (en rango 5).
	Demonfire = {
		Id = "Demonfire",
		Icon = "rbxassetid://137807091331174",
		Shows = { Arg = "percent", Key = "Bonus", Scale = 100 },
		PerRank = { Bonus = 0.2 },
	},

	-- Brujo de Caos
	-- Descarga del caos tiene +25% de crítico (en rango 5).
	ChaoticEnergy = {
		Id = "ChaoticEnergy",
		Icon = "rbxassetid://72790809801135",
		Shows = { Arg = "percent", Key = "Crit", Scale = 100 },
		PerRank = { Crit = 0.05 },
	},
	-- Los enemigos que arden por ti reciben 10% más de tu daño (en rango 5).
	Conflagration = {
		Id = "Conflagration",
		Icon = "rbxassetid://121680651316482",
		Shows = { Arg = "percent", Key = "BurningBonus", Scale = 100 },
		PerRank = { BurningBonus = 0.02 },
	},
	-- Cada pulso de tu quemadura tiene 10% de dejar sin carga la próxima
	-- Descarga del caos (en rango 5).
	Pyroclasm = {
		Id = "Pyroclasm",
		Icon = "rbxassetid://94030566664180",
		Shows = { Arg = "percent", Key = "Chance", Scale = 100 },
		PerRank = { Chance = 0.02 },
	},
	-- Tus críticos hacen 50% más daño (×2,5 en vez de ×2, en rango 5).
	Ruin = {
		Id = "Ruin",
		Icon = "rbxassetid://94428277411972",
		Shows = { Arg = "percent", Key = "CritDamage", Scale = 100 },
		PerRank = { CritDamage = 0.1 },
	},
}

for _, def in Passives do
	table.freeze(def.Shows)
	table.freeze(def.PerRank)
	table.freeze(def)
end

-- Valor de un efecto de la pasiva en `rank` (0 si está apagada).
-- Golpe bloqueado (Bloqueo): fracción del daño que se evita.
local BLOCK_REDUCTION = 0.5

local function value(passiveId: string, key: string, rank: number): number
	local def = Passives[passiveId]
	return if def and rank > 0 then (def.PerRank[key] or 0) * rank else 0
end

return table.freeze({
	Passives = table.freeze(Passives),
	Value = value,
	BlockReduction = BLOCK_REDUCTION,
})
