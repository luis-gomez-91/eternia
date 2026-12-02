--!strict
-- Mobs y jefes como datos. Ver las fichas en docs/fichas/mobs y docs/fichas/jefes.
-- Fase 0: los 3 mobs de la subárea de prueba y el jefe de prueba de 2 fases.
--
-- Cada ataque se avisa en el suelo con una zona roja durante `WindUp` segundos
-- y el daño se decide al terminar el aviso, en el lugar marcado: si el jugador
-- sale de la zona o esquiva (invulnerable), no recibe daño.
--
-- Nombres provisorios (decisión pendiente: nombres finales).

-- Swing: golpe frontal en un rectángulo. Bolt: proyectil recto que choca con el
-- primero que cruza o con una pared. Charge: el mob embiste en línea recta y daña
-- a todos los que atraviesa. Slam: círculo alrededor del mob. Barrage: círculos
-- bajo cada jugador cercano y unos al azar. Summon: llama ayudantes o pone un
-- objeto (tótem, estandarte) junto al mob, sin zona roja; si está en la lista
-- de ataques lo usa en pelea como los demás, si no solo al entrar a una fase.
local Items = require(script.Parent.Items)

export type AttackKind = "Swing" | "Bolt" | "Charge" | "Slam" | "Barrage" | "Summon"

export type AttackDef = {
	Id: string,
	Kind: AttackKind,
	Damage: number,
	WindUp: number, -- segundos de aviso antes del golpe
	Recovery: number, -- segundos quieto después del golpe (la ventana para pegarle)
	Cooldown: number,
	Range: number, -- distancia máxima (desde el borde del objetivo) para empezar el ataque
	MinRange: number?, -- no lo usa si el objetivo está más cerca que esto
	Length: number?, -- Swing, Bolt, Charge: largo de la zona
	Width: number?, -- Swing, Bolt, Charge: ancho total de la zona
	Radius: number?, -- Slam, Barrage: radio de cada círculo
	Speed: number?, -- Bolt: velocidad del proyectil · Charge: velocidad de la embestida
	Extra: number?, -- Barrage: círculos extra al azar
	Spread: number?, -- Barrage: radio alrededor del jefe donde caen los extra
	-- Summon: `Level` fija el nivel de lo que llama; `MatchLevel`, el del que
	-- llama; sin ninguno, el nivel base del mob llamado.
	Summon: { Mob: string, Count: number, Level: number?, MatchLevel: boolean? }?,
	Slow: { Amount: number, Duration: number }?, -- Bolt: ralentiza al jugador que toca
	Knockback: number?, -- Slam: empuja hacia afuera a los que golpea (studs/s)
	-- Charge: embestidas seguidas (contando la primera); cada una apunta a donde
	-- está el objetivo al empezarla y se avisa `RepeatWindUp` segundos.
	Repeat: number?,
	RepeatWindUp: number?,
	Impact: string?, -- tipo de impacto que se ve en el jugador (Data/Feedback.Impacts)
	Cue: string?, -- señal de Data/Feedback al soltar el ataque
	WarnCue: string?, -- señal al empezar el aviso (sonido de aviso)
	Pose: string?, -- pose del mob (Data/Poses) desde el aviso hasta el golpe; se ajusta a `WindUp` con su `Strike`
	Suicide: boolean?, -- Slam: el mob muere al soltarlo (Cría de Araña); no da XP ni botín
	-- Barrage: cada círculo se queda en el suelo (HazardService). Trap: cepo que
	-- atrapa al primero que lo pisa (los lobos también si `Mobs`); Pool: charco
	-- que hace `Dps` por segundo. `Life` son los segundos que dura y `Arm` los que
	-- tarda en cobrar (para que el cepo no pille de nuevo al que acaba de golpear).
	Linger: { Kind: "Trap" | "Pool", Arm: number?, Life: number, Dps: number?, Mobs: boolean?, Color: Color3? }?,
	Root: number?, -- Barrage: segundos inmovilizado el que golpea (y el que pisa el cepo)
	Ring: boolean?, -- Barrage: `Extra` círculos en anillo a `Spread` studs del mob, sin los de los jugadores
	Pull: number?, -- Bolt: arrastra al que toca hacia el mob (studs/s, como el empuje de Slam)
	-- Slam: `Count` círculos seguros de `Radius` dentro de la zona (se avisan en
	-- otro color): el golpe no daña a quien está dentro de uno (Corona de Krag).
	Safe: { Count: number, Radius: number }?,
}

export type PhaseDef = {
	Below: number, -- empieza cuando la vida baja de esta fracción (la primera es 1)
	Attacks: { string },
	SpeedMultiplier: number?,
	CooldownMultiplier: number?, -- 0,8 = esperas un 20% más cortas
	OnEnter: string?, -- ataque que hace al entrar a la fase (p. ej. llamar ayudantes)
	Pause: number?, -- segundos inmune mientras ruge al cambiar de fase
	-- Durante la pausa se esconde y reaparece a estos studs de su objetivo, del
	-- otro lado (Colmillo Gris en la niebla).
	Relocate: number?,
	Cue: string?, -- señal al cambiar de fase (por defecto el rugido del jefe)
	-- Escudo: al entrar a la fase (pasada la pausa) el jefe es inmune hasta
	-- romper a los `Count` ayudantes `Mob` (puestos en `Offsets` respecto de su
	-- sitio); al caer el último queda aturdido `Stun` segundos y recibe `Vulnerable`
	-- veces el daño (Krag y sus raíces vivas).
	Shield: { Mob: string, Level: number, Offsets: { Vector3 }, Stun: number, Vulnerable: number }?,
}

-- Aura de curación (tótem del chamán, estandarte goblin): mientras vive, cura
-- `Heal` de la vida máxima por segundo a los mobs de la familia `Family` a
-- `Radius` studs o menos. Con `Duration`, desaparece a los tantos segundos.
export type AuraDef = {
	Radius: number,
	Heal: number,
	Family: string,
	Duration: number?,
}

export type MobDef = {
	Id: string, -- su nombre sale de la tabla de textos: clave Mob.<Id>
	-- Nivel base: la vida, el daño y la XP de esta tabla son los de este nivel.
	-- Cada sitio del mundo (Data/World) pone el nivel con que aparece y se
	-- escala con Progression.MobScale y Progression.MobXp.
	Level: number,
	-- XP al matarlo en su nivel base (15 + 4 × nivel en los mobs comunes, ficha
	-- del Bosque Sombrío). Los mobs sueltos dan poco: la mayor parte sale de
	-- mazmorras y encargos. Los ayudantes que llama un jefe no dan.
	XP: number,
	-- Botín personal (Data/Items.Roll): cada jugador que le pegó sortea aparte. El
	-- nivel del ítem es el del mob, sin pasar el del jugador (para que pueda usarlo).
	Loot: Items.LootTable?,
	Body: string, -- forma provisoria (server/Mobs/Bodies)
	Surface: string?, -- material que suena al golpearlo (Data/Feedback.Surfaces); por defecto Flesh
	MaxHealth: number,
	HitRadius: number,
	WalkSpeed: number, -- persiguiendo
	PatrolSpeed: number,
	PatrolRadius: number, -- se mueve al azar hasta esta distancia de su sitio
	AggroRange: number, -- distancia a la que detecta jugadores
	LinkRange: number, -- los mobs quietos a esta distancia se suman a la pelea
	LeashRange: number, -- si se aleja más que esto de su sitio, vuelve
	KeepDistance: number?, -- a distancia: retrocede si el jugador se acerca más
	RespawnTime: number,
	Attacks: { string }, -- en orden de prioridad
	AggroCue: string?, -- señal al detectar al jugador (Data/Feedback)
	DeathCue: string?, -- señal al morir
	Phases: { PhaseDef }?, -- jefes
	Boss: boolean?,
	-- Multiplica el daño de sus ataques (sirve para hacer la versión de otro
	-- nivel de un jefe con los mismos ataques).
	DamageScale: number?,
	Family: string?, -- grupo para las auras de curación ("Goblin")
	Aura: AuraDef?,
	-- Élite raro (Colmillo Gris): barra de vida como un jefe, aviso en la zona
	-- al aparecer y, la primera vez del día de cada jugador, `DailyLoot` en vez
	-- de `Loot`.
	Elite: boolean?,
	DailyLoot: Items.LootTable?,
}

local Attacks: { [string]: AttackDef } = {
	-- Goblin Saqueador: garrotazo corto y rápido, avisado.
	GoblinClub = {
		Id = "GoblinClub",
		Kind = "Swing",
		Damage = 8,
		WindUp = 0.7,
		Recovery = 0.9,
		Cooldown = 2.6,
		Range = 4,
		Length = 6.5,
		Width = 5,
		Impact = "Melee",
		Cue = "GoblinClub",
		Pose = "GoblinClub",
	},
	-- Goblin de abordaje (tutorial): el mismo garrotazo, más lento de avisar y
	-- más flojo, para aprender a esquivarlo.
	DeckGoblinClub = {
		Id = "DeckGoblinClub",
		Kind = "Swing",
		Damage = 5,
		WindUp = 1.2,
		Recovery = 1,
		Cooldown = 3,
		Range = 4,
		Length = 6.5,
		Width = 5,
		Impact = "Melee",
		Cue = "GoblinClub",
		Pose = "GoblinClub",
	},
	-- Araña Escupidora: escupitajo de veneno en línea recta.
	SpiderSpit = {
		Id = "SpiderSpit",
		Kind = "Bolt",
		Damage = 9,
		WindUp = 0.9,
		Recovery = 0.6,
		Cooldown = 2.6,
		Range = 30,
		Length = 40,
		Width = 2.5,
		Speed = 45,
		Impact = "Venom",
		Cue = "SpiderSpit",
	},
	-- Araña Escupidora: mordida si el jugador se le pega.
	SpiderBite = {
		Id = "SpiderBite",
		Kind = "Swing",
		Damage = 7,
		WindUp = 0.5,
		Recovery = 0.8,
		Cooldown = 3,
		Range = 3,
		Length = 5,
		Width = 4,
		Impact = "Venom",
		Cue = "SpiderBite",
	},
	-- Lobo Gris: avisa y embiste en línea recta.
	WolfCharge = {
		Id = "WolfCharge",
		Kind = "Charge",
		Damage = 18,
		WindUp = 1.1,
		Recovery = 1.4,
		Cooldown = 6,
		Range = 24,
		MinRange = 7,
		Length = 30,
		Width = 4,
		Speed = 55,
		Impact = "Melee",
		Cue = "WolfCharge",
		WarnCue = "WolfGrowl",
	},
	-- Lobo Gris: mordida de cerca entre embestidas.
	WolfBite = {
		Id = "WolfBite",
		Kind = "Swing",
		Damage = 8,
		WindUp = 0.55,
		Recovery = 0.8,
		Cooldown = 2,
		Range = 3.5,
		Length = 6,
		Width = 4.5,
		Impact = "Melee",
		Cue = "WolfBite",
	},

	-- Jefe de prueba: Ogro del Claro.
	OgreSmash = {
		Id = "OgreSmash",
		Kind = "Swing",
		Damage = 22,
		WindUp = 1.0,
		Recovery = 1.0,
		Cooldown = 3.2,
		Range = 6,
		Length = 13,
		Width = 9,
		Impact = "Heavy",
		Cue = "OgreSmash",
	},
	OgreStomp = {
		Id = "OgreStomp",
		Kind = "Slam",
		Damage = 30,
		WindUp = 1.6,
		Recovery = 1.2,
		Cooldown = 11,
		Range = 9,
		Radius = 13,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
	},
	OgreRocks = {
		Id = "OgreRocks",
		Kind = "Barrage",
		Damage = 24,
		WindUp = 1.6,
		Recovery = 0.8,
		Cooldown = 9,
		Range = 40,
		Radius = 6,
		Extra = 4,
		Spread = 26,
		Impact = "Heavy",
		Cue = "OgreRock",
		WarnCue = "BossWarn",
	},
	OgreCall = {
		Id = "OgreCall",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 0.5,
		Cooldown = 0,
		Range = math.huge,
		Summon = { Mob = "GoblinRaider", Count = 2 },
	},

	-- Chamán Goblin: pone un tótem que cura a los goblins y lanza espinas.
	ShamanTotem = {
		Id = "ShamanTotem",
		Kind = "Summon",
		Damage = 0,
		WindUp = 1,
		Recovery = 0.5,
		Cooldown = 12,
		Range = 30,
		Summon = { Mob = "RootTotem", Count = 1, MatchLevel = true },
		Cue = "ShamanTotem",
	},
	ShamanThorn = {
		Id = "ShamanThorn",
		Kind = "Bolt",
		Damage = 9,
		WindUp = 0.8,
		Recovery = 0.6,
		Cooldown = 3.5,
		Range = 24,
		Length = 30,
		Width = 2,
		Speed = 50,
		Slow = { Amount = 0.3, Duration = 2 },
		Impact = "Venom",
		Cue = "ShamanThorn",
	},

	-- Guardián de Musgo: golpes lentos, fuertes y muy avisados.
	GuardianPunch = {
		Id = "GuardianPunch",
		Kind = "Swing",
		Damage = 22,
		WindUp = 1.1,
		Recovery = 1.5,
		Cooldown = 3,
		Range = 5,
		Length = 8,
		Width = 6,
		Impact = "Heavy",
		Cue = "GuardianPunch",
	},
	GuardianQuake = {
		Id = "GuardianQuake",
		Kind = "Slam",
		Damage = 17,
		WindUp = 1.4,
		Recovery = 1,
		Cooldown = 9,
		Range = 6,
		Radius = 10,
		Knockback = 35,
		Impact = "Heavy",
		Cue = "GuardianQuake",
	},

	-- Colmillo Gris (élite): embestida triple, mordida y aullido que llama lobos.
	FangTripleCharge = {
		Id = "FangTripleCharge",
		Kind = "Charge",
		Damage = 26,
		WindUp = 1.1,
		Recovery = 1.4,
		Cooldown = 10,
		Range = 26,
		MinRange = 6,
		Length = 30,
		Width = 5,
		Speed = 60,
		Repeat = 3,
		RepeatWindUp = 0.7,
		Impact = "Melee",
		Cue = "FangCharge",
		WarnCue = "BossWarn",
	},
	FangBite = {
		Id = "FangBite",
		Kind = "Swing",
		Damage = 16,
		WindUp = 0.55,
		Recovery = 0.8,
		Cooldown = 2,
		Range = 4,
		Length = 7,
		Width = 5,
		Impact = "Melee",
		Cue = "FangBite",
	},
	FangHowl = {
		Id = "FangHowl",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 1.5,
		Cooldown = 0,
		Range = math.huge,
		Summon = { Mob = "GreyWolf", Count = 2, Level = 6 },
	},

	-- Guarida de Raíz Negra: Gruñón el Cazador (fichas/jefes/grunon-el-cazador.md).
	-- Los cepos quedan armados en el suelo (`Linger`) y el arpón arrastra (`Pull`).
	GrunonHarpoon = {
		Id = "GrunonHarpoon",
		Kind = "Bolt",
		Damage = 20,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 6,
		Range = 30,
		Length = 30,
		Width = 3,
		Speed = 70,
		Pull = 38,
		Impact = "Melee",
		Cue = "ShamanThorn",
		WarnCue = "BossWarn",
	},
	GrunonTraps = {
		Id = "GrunonTraps",
		Kind = "Barrage",
		Damage = 15,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 9,
		Range = 30,
		Radius = 3,
		Extra = 2,
		Spread = 7,
		Root = 2,
		Linger = { Kind = "Trap", Arm = 2.5, Life = 20, Mobs = true },
		Impact = "Melee",
		Cue = "OgreRock",
	},
	GrunonRing = {
		Id = "GrunonRing",
		Kind = "Barrage",
		Damage = 15,
		WindUp = 1.4,
		Recovery = 0.8,
		Cooldown = 14,
		Range = 30,
		Radius = 3,
		Extra = 6,
		Spread = 8,
		Ring = true,
		Root = 2,
		Linger = { Kind = "Trap", Arm = 2.5, Life = 20, Mobs = true },
		Impact = "Melee",
		Cue = "OgreRock",
		WarnCue = "BossWarn",
	},
	GrunonKnife = {
		Id = "GrunonKnife",
		Kind = "Swing",
		Damage = 14,
		WindUp = 0.7,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 4,
		Length = 7,
		Width = 5,
		Impact = "Melee",
		Cue = "FangBite",
		Pose = "GoblinClub",
	},
	GrunonWhistle = {
		Id = "GrunonWhistle",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 1.5,
		Cooldown = 0,
		Range = math.huge,
		Summon = { Mob = "GreyWolf", Count = 2, Level = 8 },
	},

	-- Madre Araña (fichas/jefes/madre-arana.md): el escupitajo deja un charco de
	-- 10 s y el capullo es un dardo que inmoviliza casi del todo.
	BroodSpit = {
		Id = "BroodSpit",
		Kind = "Barrage",
		Damage = 16,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 7,
		Range = 35,
		Radius = 5,
		Linger = { Kind = "Pool", Life = 10, Dps = 5 },
		Impact = "Venom",
		Cue = "SpiderSpit",
	},
	BroodCall = {
		Id = "BroodCall",
		Kind = "Summon",
		Damage = 0,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 18,
		Range = 60,
		Summon = { Mob = "BroodSpider", Count = 4, Level = 8 },
		Cue = "SpiderAggro",
	},
	BroodWeb = {
		Id = "BroodWeb",
		Kind = "Bolt",
		Damage = 6,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 35,
		Length = 40,
		Width = 1.5,
		Speed = 60,
		Slow = { Amount = 0.85, Duration = 4 },
		Impact = "Venom",
		Cue = "SpiderSpit",
		WarnCue = "BossWarn",
	},
	BroodRain = {
		Id = "BroodRain",
		Kind = "Barrage",
		Damage = 18,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 45,
		Radius = 4,
		Extra = 8,
		Spread = 22,
		Impact = "Venom",
		Cue = "OgreRock",
		WarnCue = "BossWarn",
	},
	BroodFall = {
		Id = "BroodFall",
		Kind = "Slam",
		Damage = 30,
		WindUp = 1.5,
		Recovery = 1,
		Cooldown = 20,
		Range = 12,
		Radius = 10,
		Knockback = 24,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
	},
	-- Cría de Araña: corre hacia el jugador y explota.
	BroodBurst = {
		Id = "BroodBurst",
		Kind = "Slam",
		Damage = 12,
		WindUp = 0.8,
		Recovery = 0.1,
		Cooldown = 1,
		Range = 3,
		Radius = 3,
		Suicide = true,
		Impact = "Venom",
		Cue = "OgreRock",
	},
	-- Saco de huevos del puente del nido: suelta crías mientras esté entero.
	SacHatch = {
		Id = "SacHatch",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0.5,
		Recovery = 0.5,
		Cooldown = 8,
		Range = math.huge,
		Summon = { Mob = "BroodSpider", Count = 2, Level = 8 },
		Cue = "SpiderAggro",
	},

	-- Rey Goblin Krag (fichas/jefes/rey-goblin-krag.md). Sin muro de raíces ni
	-- ondas con hueco todavía; la fase 2 lleva el escudo de raíces vivas y la
	-- Corona de espinas deja 3 círculos seguros.
	KragScepter = {
		Id = "KragScepter",
		Kind = "Swing",
		Damage = 28,
		WindUp = 1.2,
		Recovery = 1.2,
		Cooldown = 3.5,
		Range = 6,
		Length = 12,
		Width = 11,
		Impact = "Heavy",
		Cue = "OgreSmash",
		WarnCue = "BossWarn",
	},
	KragRoots = {
		Id = "KragRoots",
		Kind = "Bolt",
		Damage = 20,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 7,
		Range = 40,
		Length = 45,
		Width = 4,
		Speed = 55,
		Impact = "Heavy",
		Cue = "ShamanThorn",
		WarnCue = "BossWarn",
	},
	KragWaves = {
		Id = "KragWaves",
		Kind = "Barrage",
		Damage = 15,
		WindUp = 1.4,
		Recovery = 0.8,
		Cooldown = 9,
		Range = 45,
		Radius = 5,
		Extra = 5,
		Spread = 24,
		Impact = "Heavy",
		Cue = "OgreRock",
		WarnCue = "BossWarn",
	},
	KragCourtRaiders = {
		Id = "KragCourtRaiders",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0.8,
		Recovery = 0.8,
		Cooldown = 25,
		Range = math.huge,
		Summon = { Mob = "GoblinRaider", Count = 2, Level = 9 },
		Cue = "GoblinAggro",
	},
	KragCourtShaman = {
		Id = "KragCourtShaman",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 0.5,
		Cooldown = 25,
		Range = math.huge,
		Summon = { Mob = "GoblinShaman", Count = 1, Level = 9 },
	},
	KragCrown = {
		Id = "KragCrown",
		Kind = "Slam",
		Damage = 40,
		WindUp = 1.8,
		Recovery = 1,
		Cooldown = 15,
		Range = 30,
		Radius = 15,
		Safe = { Count = 3, Radius = 5 },
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
	},
	-- Raíz viva de la fase 2 de Krag: azota a quien está pegado a ella.
	RootLash = {
		Id = "RootLash",
		Kind = "Slam",
		Damage = 10,
		WindUp = 0.8,
		Recovery = 0.4,
		Cooldown = 3,
		Range = 4,
		Radius = 4.5,
		Impact = "Heavy",
		Cue = "ShamanThorn",
		WarnCue = "BossWarn",
	},

	-- Capataz goblin: garrotazo más grande que el del Saqueador.
	ForemanClub = {
		Id = "ForemanClub",
		Kind = "Swing",
		Damage = 20,
		WindUp = 0.9,
		Recovery = 1,
		Cooldown = 3,
		Range = 5,
		Length = 8,
		Width = 6.5,
		Impact = "Heavy",
		Cue = "ForemanClub",
		Pose = "GoblinClub",
	},
	-- Portaestandarte (evento de zona): clava un estandarte que cura a los goblins.
	PlantBanner = {
		Id = "PlantBanner",
		Kind = "Summon",
		Damage = 0,
		WindUp = 1.2,
		Recovery = 0.6,
		Cooldown = 25,
		Range = 40,
		Summon = { Mob = "WarBanner", Count = 1, MatchLevel = true },
		Cue = "PlantBanner",
	},
}

-- Mobs sueltos: poco botín, más guantes y botas (PLAN.md, "Piezas de equipo").
local MOB_LOOT: Items.LootTable = {
	Chance = 0.25,
	Rarities = { Common = 85, Rare = 15 },
	Slots = { Gloves = 3, Boots = 3, Helmet = 1, Chest = 1, Weapon = 1, Amulet = 0.5 },
}

local Mobs: { [string]: MobDef } = {
	-- Goblin de abordaje: los 3 del barco del tutorial (Data/Tutorial). Siempre
	-- sueltos (sin XP ni botín: el tutorial da su XP al terminar) y con poca
	-- vida, para que cada pelea dure unos segundos.
	DeckGoblin = {
		Id = "DeckGoblin",
		Level = 1,
		XP = 0,
		Body = "Goblin",
		Family = "Goblin",
		MaxHealth = 60,
		HitRadius = 1.5,
		WalkSpeed = 12,
		PatrolSpeed = 5,
		PatrolRadius = 3,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 40,
		RespawnTime = 30,
		AggroCue = "GoblinAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "DeckGoblinClub" },
	},
	GoblinRaider = {
		Id = "GoblinRaider",
		Level = 2,
		XP = 23,
		Loot = MOB_LOOT,
		Body = "Goblin",
		Family = "Goblin",
		MaxHealth = 180,
		HitRadius = 1.5,
		WalkSpeed = 14,
		PatrolSpeed = 6,
		PatrolRadius = 8,
		AggroRange = 18,
		LinkRange = 14,
		LeashRange = 50,
		RespawnTime = 30,
		AggroCue = "GoblinAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "GoblinClub" },
	},
	VenomSpider = {
		Id = "VenomSpider",
		Level = 2,
		XP = 23,
		Loot = MOB_LOOT,
		Body = "Spider",
		MaxHealth = 140,
		HitRadius = 2,
		WalkSpeed = 13,
		PatrolSpeed = 5,
		PatrolRadius = 6,
		AggroRange = 26,
		LinkRange = 14,
		LeashRange = 50,
		KeepDistance = 12,
		RespawnTime = 30,
		AggroCue = "SpiderAggro",
		DeathCue = "SpiderDeath",
		Attacks = { "SpiderBite", "SpiderSpit" },
	},
	GreyWolf = {
		Id = "GreyWolf",
		Level = 3,
		XP = 27,
		Loot = MOB_LOOT,
		Body = "Wolf",
		MaxHealth = 220,
		HitRadius = 2,
		WalkSpeed = 16,
		PatrolSpeed = 7,
		PatrolRadius = 10,
		AggroRange = 22,
		LinkRange = 16,
		LeashRange = 55,
		RespawnTime = 30,
		AggroCue = "WolfGrowl",
		DeathCue = "WolfDeath",
		Attacks = { "WolfCharge", "WolfBite" },
	},

	-- Chamán Goblin (fichas/mobs/chaman-goblin.md): se queda atrás curando.
	GoblinShaman = {
		Id = "GoblinShaman",
		Level = 8,
		XP = 47,
		Loot = MOB_LOOT,
		Body = "GoblinShaman",
		Family = "Goblin",
		MaxHealth = 165,
		HitRadius = 1.5,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 22,
		LinkRange = 14,
		LeashRange = 45,
		KeepDistance = 14,
		RespawnTime = 30,
		AggroCue = "ShamanAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "ShamanTotem", "ShamanThorn" },
	},
	-- Tótem de raíz del chamán: no ataca; se rompe de 2 o 3 golpes.
	RootTotem = {
		Id = "RootTotem",
		Level = 8,
		XP = 0,
		Body = "Totem",
		Surface = "Wood",
		MaxHealth = 60,
		HitRadius = 1,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 0,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		Aura = { Radius = 10, Heal = 0.04, Family = "Goblin", Duration = 8 },
		AggroCue = "TotemHum",
		DeathCue = "TotemBreak",
		Attacks = {},
	},
	-- Guardián de Musgo (fichas/mobs/guardian-de-musgo.md): estatua que despierta.
	MossGuardian = {
		Id = "MossGuardian",
		Level = 9,
		XP = 77,
		Loot = MOB_LOOT,
		Body = "Golem",
		Surface = "Stone",
		MaxHealth = 720,
		HitRadius = 2.5,
		WalkSpeed = 10,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 14,
		LinkRange = 12,
		LeashRange = 40,
		RespawnTime = 45,
		AggroCue = "GuardianWake",
		DeathCue = "GuardianDeath",
		Attacks = { "GuardianQuake", "GuardianPunch" },
	},
	-- Guarida de Raíz Negra: jefes y adds (fichas/jefes y fichas/mobs). Nivel
	-- base = el que tienen en la mazmorra, con la vida de su ficha.
	GrunonHunter = {
		Id = "GrunonHunter",
		Level = 9,
		XP = 150,
		Body = "Grunon",
		Family = "Goblin",
		MaxHealth = 4000,
		HitRadius = 2.5,
		WalkSpeed = 14,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 80,
		RespawnTime = 600,
		Boss = true,
		AggroCue = "GoblinAggro",
		DeathCue = "OgreDeath",
		Attacks = { "GrunonTraps", "GrunonHarpoon", "GrunonKnife" },
		Phases = {
			{ Below = 1, Attacks = { "GrunonTraps", "GrunonHarpoon", "GrunonKnife" } },
			{
				Below = 0.5,
				Attacks = { "GrunonRing", "GrunonTraps", "GrunonHarpoon", "GrunonKnife" },
				OnEnter = "GrunonWhistle",
				Pause = 1.5,
				Cue = "FangHowl",
			},
		},
	},
	BroodMother = {
		Id = "BroodMother",
		Level = 9,
		XP = 200,
		Body = "BroodMother",
		MaxHealth = 5000,
		HitRadius = 3.5,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 80,
		KeepDistance = 14,
		RespawnTime = 600,
		Boss = true,
		AggroCue = "SpiderAggro",
		DeathCue = "SpiderDeath",
		Attacks = { "BroodSpit", "BroodCall", "BroodWeb" },
		Phases = {
			{ Below = 1, Attacks = { "BroodSpit", "BroodCall", "BroodWeb" } },
			{
				Below = 0.4,
				Attacks = { "BroodRain", "BroodSpit", "BroodCall", "BroodWeb", "BroodFall" },
				CooldownMultiplier = 0.8,
				OnEnter = "BroodFall",
				Pause = 6,
				Cue = "SpiderAggro",
			},
		},
	},
	BroodSpider = {
		Id = "BroodSpider",
		Level = 8,
		XP = 0,
		Body = "BroodSpider",
		MaxHealth = 40,
		HitRadius = 1,
		WalkSpeed = 18,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 200,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		AggroCue = "SpiderAggro",
		DeathCue = "SpiderDeath",
		Attacks = { "BroodBurst" },
	},
	EggSac = {
		Id = "EggSac",
		Level = 8,
		XP = 0,
		Body = "EggSac",
		MaxHealth = 300,
		HitRadius = 2,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 40,
		LinkRange = 40,
		LeashRange = 1000,
		RespawnTime = 0,
		AggroCue = "SpiderAggro",
		DeathCue = "TotemBreak",
		Attacks = { "SacHatch" },
	},
	-- Raíz viva (escudo de Krag en la fase 2): 600 de vida, quieta, no da XP.
	LivingRoot = {
		Id = "LivingRoot",
		Level = 10,
		XP = 0,
		Body = "RootPillar",
		MaxHealth = 600,
		HitRadius = 2.2,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 8,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		AggroCue = "SpiderAggro",
		DeathCue = "TotemBreak",
		Attacks = { "RootLash" },
	},
	KragKing = {
		Id = "KragKing",
		Level = 10,
		XP = 450,
		Body = "Krag",
		Family = "Goblin",
		MaxHealth = 7500,
		HitRadius = 3.5,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 90,
		RespawnTime = 600,
		Boss = true,
		AggroCue = "OgreAggro",
		DeathCue = "OgreDeath",
		Attacks = { "KragRoots", "KragScepter" },
		Phases = {
			{ Below = 1, Attacks = { "KragRoots", "KragScepter" } },
			{
				Below = 0.7,
				Attacks = { "KragCourtRaiders", "KragCourtShaman", "KragWaves", "KragScepter" },
				OnEnter = "KragCourtRaiders",
				Pause = 1.5,
				Shield = {
					Mob = "LivingRoot",
					Level = 10,
					Offsets = { Vector3.new(-24, 0, -8), Vector3.new(24, 0, -8), Vector3.new(0, 0, -28) },
					Stun = 6,
					Vulnerable = 1.5,
				},
			},
			{
				Below = 0.35,
				Attacks = { "KragCrown", "KragRoots", "KragScepter" },
				CooldownMultiplier = 0.75,
				SpeedMultiplier = 1.1,
				Pause = 2,
			},
		},
	},
	-- Colmillo Gris (fichas/mobs/colmillo-gris.md): élite del Bosque Profundo,
	-- cada 10 min en su guarida.
	GreyFang = {
		Id = "GreyFang",
		Level = 7,
		XP = 300,
		Loot = { Chance = 0.5, Rarities = { Common = 40, Rare = 60 } },
		DailyLoot = { Chance = 1, Rarities = { Rare = 100 } },
		Elite = true,
		Body = "GreyFang",
		MaxHealth = 1460,
		HitRadius = 3,
		WalkSpeed = 17,
		PatrolSpeed = 6,
		PatrolRadius = 8,
		AggroRange = 26,
		LinkRange = 0,
		LeashRange = 50,
		RespawnTime = 600,
		AggroCue = "FangHowl",
		DeathCue = "FangDeath",
		Attacks = { "FangTripleCharge", "FangBite" },
		Phases = {
			{ Below = 1, Attacks = { "FangTripleCharge", "FangBite" } },
			{ Below = 0.7, Attacks = { "FangTripleCharge", "FangBite" }, OnEnter = "FangHowl", Cue = "FangHowl" },
			{ Below = 0.4, Attacks = { "FangTripleCharge", "FangBite" }, OnEnter = "FangHowl", Cue = "FangHowl" },
			{
				Below = 0.3,
				Attacks = { "FangTripleCharge", "FangBite" },
				OnEnter = "FangTripleCharge",
				Pause = 2,
				Relocate = 22,
				Cue = "FangHowl",
			},
		},
	},
	-- Capataz goblin (encargo 12): un Saqueador con nombre y más vida, uno por
	-- campamento de las Ruinas.
	GoblinForeman = {
		Id = "GoblinForeman",
		Level = 10,
		XP = 110,
		Loot = { Chance = 0.6, Rarities = { Common = 60, Rare = 40 } },
		Body = "GoblinForeman",
		Family = "Goblin",
		MaxHealth = 1100,
		HitRadius = 2,
		WalkSpeed = 14,
		PatrolSpeed = 5,
		PatrolRadius = 5,
		AggroRange = 18,
		LinkRange = 16,
		LeashRange = 45,
		RespawnTime = 90,
		AggroCue = "ForemanAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "ForemanClub" },
	},
	-- Portaestandarte (evento de zona): Saqueador de élite con el estandarte.
	GoblinStandardBearer = {
		Id = "GoblinStandardBearer",
		Level = 3,
		XP = 0,
		Body = "GoblinBearer",
		Family = "Goblin",
		MaxHealth = 600,
		HitRadius = 2,
		WalkSpeed = 13,
		PatrolSpeed = 6,
		PatrolRadius = 6,
		AggroRange = 20,
		LinkRange = 16,
		LeashRange = 60,
		RespawnTime = 0,
		AggroCue = "ForemanAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "PlantBanner", "ForemanClub" },
		DamageScale = 0.5,
	},
	-- Estandarte goblin: cura a los goblins cerca hasta que alguien lo rompe.
	WarBanner = {
		Id = "WarBanner",
		Level = 3,
		XP = 0,
		Body = "Banner",
		Surface = "Wood",
		MaxHealth = 150,
		HitRadius = 1,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 0,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		Aura = { Radius = 14, Heal = 0.03, Family = "Goblin" },
		AggroCue = "TotemHum",
		DeathCue = "TotemBreak",
		Attacks = {},
	},
	ClearingOgre = {
		Id = "ClearingOgre",
		Level = 5,
		XP = 150,
		-- Jefe: siempre suelta algo, mejor y más armas y pecheras.
		Loot = {
			Chance = 1,
			Rarities = { Rare = 70, Epic = 30 },
			Slots = { Weapon = 3, Chest = 3, Helmet = 2, Amulet = 1 },
		},
		Body = "Ogre",
		MaxHealth = 3000,
		HitRadius = 3.5,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 20,
		LinkRange = 0,
		LeashRange = 38,
		RespawnTime = 45,
		Boss = true,
		AggroCue = "OgreAggro",
		DeathCue = "OgreDeath",
		Attacks = { "OgreStomp", "OgreSmash" },
		Phases = {
			{ Below = 1, Attacks = { "OgreStomp", "OgreSmash" } },
			{
				Below = 0.5,
				Attacks = { "OgreRocks", "OgreStomp", "OgreSmash" },
				SpeedMultiplier = 1.2,
				CooldownMultiplier = 0.8,
				OnEnter = "OgreCall",
				Pause = 1.5,
			},
		},
	},
	-- Prueba de jefe de la Fase 2 (tank y sanador, ver PLAN.md): el Ogro del
	-- Claro en nivel 50 para un grupo de tank, sanador y un DPS. No está en la
	-- arena: lo pone la herramienta de Studio ServerStorage.BossTrial, sin XP,
	-- botín ni reaparición.
	TrialOgre = {
		Id = "TrialOgre",
		Level = 50,
		XP = 0,
		Body = "Ogre",
		MaxHealth = 20000,
		HitRadius = 3.5,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 20,
		LinkRange = 0,
		LeashRange = 38,
		RespawnTime = 45,
		Boss = true,
		DamageScale = 1.5,
		AggroCue = "OgreAggro",
		DeathCue = "OgreDeath",
		Attacks = { "OgreStomp", "OgreSmash" },
		Phases = {
			{ Below = 1, Attacks = { "OgreStomp", "OgreSmash" } },
			{
				Below = 0.5,
				Attacks = { "OgreRocks", "OgreStomp", "OgreSmash" },
				SpeedMultiplier = 1.2,
				CooldownMultiplier = 0.8,
				OnEnter = "OgreCall",
				Pause = 1.5,
			},
		},
	},
}

for id, attack in Attacks do
	assert(attack.Id == id, `Ataque {id} con Id distinto`)
	assert(attack.Summon == nil or Mobs[attack.Summon.Mob], `{id}: llama a un mob desconocido`)
	table.freeze(attack)
end
for id, mob in Mobs do
	assert(mob.Id == id, `Mob {id} con Id distinto`)
	for _, cueId in { mob.AggroCue, mob.DeathCue } do
		assert(typeof(cueId) == "string", `{id}: falta AggroCue o DeathCue`)
	end
	for _, attackId in mob.Attacks do
		assert(Attacks[attackId], `{id}: ataque desconocido {attackId}`)
	end
	for _, phase in mob.Phases or {} do
		for _, attackId in phase.Attacks do
			assert(Attacks[attackId], `{id}: ataque desconocido {attackId}`)
		end
		assert(phase.OnEnter == nil or Attacks[phase.OnEnter], `{id}: ataque de fase desconocido`)
	end
	table.freeze(mob)
end

return table.freeze({
	Mobs = table.freeze(Mobs),
	Attacks = table.freeze(Attacks),
})
