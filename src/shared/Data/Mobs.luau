--!strict
-- Mobs y jefes como datos. Ver las fichas en docs/fichas/mobs y docs/fichas/jefes.
-- Fase 0: los 3 mobs de la subárea de prueba y el jefe de prueba de 2 fases.
--
-- Al estilo WoW: el golpe básico de cuerpo a cuerpo (Melee) no se avisa en el
-- suelo y pega si el jugador sigue a su alcance; los hechizos (`Cast`) muestran
-- su barra y se interrumpen. Lo demás se avisa en el suelo con una zona roja
-- durante `WindUp` segundos y el daño se decide al terminar el aviso, en el
-- lugar marcado: si el jugador sale de la zona o esquiva (invulnerable), no
-- recibe daño.
--
-- Nombres provisorios (decisión pendiente: nombres finales).

-- Melee: golpe de cuerpo a cuerpo al estilo WoW, sin zona roja: pega a su
-- objetivo si sigue a su alcance cuando sale el golpe (`WindUp` es solo el
-- gesto, corto). Se evita alejándose o controlando al mob, no esquivando.
-- Swing: golpe frontal en un rectángulo. Bolt: proyectil recto que choca con el
-- primero que cruza o con una pared. Charge: el mob embiste en línea recta y daña
-- a todos los que atraviesa. Slam: círculo alrededor del mob. Barrage: círculos
-- bajo cada jugador cercano y unos al azar. Summon: llama ayudantes o pone un
-- objeto (tótem, estandarte) junto al mob, sin zona roja; si está en la lista
-- de ataques lo usa en pelea como los demás, si no solo al entrar a una fase.
local Items = require(script.Parent.Items)

-- Shield: se pone un escudo que absorbe daño (a sí mismo o a un aliado). Channel:
-- canaliza una curación que se corta con daño o aturdimiento. Wall: banda
-- que cruza la sala con un hueco. Mark: marca a jugadores y al terminar cae
-- una explosión donde estén (Maldición del faraón, Sentencia, Presa marcada).
-- Zonas con forma de los jefes en difícil (Shared/Shapes): Cone, cono de
-- `Angle` grados y `Length` de largo hacia el objetivo (180 = media sala);
-- Stripes, franjas paralelas con pasillos entre ellas. El anillo con centro
-- seguro y el suelo que se achica son un Slam con `Hole` u `Holes`.
export type AttackKind =
	"Melee"
	| "Swing"
	| "Bolt"
	| "Charge"
	| "Slam"
	| "Barrage"
	| "Summon"
	| "Shield"
	| "Channel"
	| "Wall"
	| "Mark"
	| "Cone"
	| "Stripes"

-- Escudo que absorbe `Percent` de la vida máxima de quien lo recibe (la
-- `HardPercent` en difícil). Si se rompe a tiempo, queda aturdido `Stun`
-- segundos y recibe `Vulnerable` veces el daño; si dura los `Duration`
-- segundos, se disuelve (`Heal` de su vida máxima, si se dice) y, en
-- difícil, estalla (`Blast`).
export type ShieldDef = {
	Percent: number,
	HardPercent: number?,
	Duration: number,
	Target: "Self" | "Ally",
	Range: number?, -- Ally: a cuántos studs busca al aliado
	Stun: number?,
	Vulnerable: number?,
	Heal: number?,
	Blast: { Damage: number, Knockback: number? }?, -- solo en difícil
	BreakCue: string?, -- señal de Data/Feedback al romperse
}

-- Curación canalizada: dura el `WindUp` del ataque; al terminar cura `Self` de
-- la vida máxima a quien canaliza, `Allies` a los aliados a `Radius` studs y
-- `Lowest` al aliado con menos vida. Se corta si recibe `Interrupt` de su vida
-- máxima en daño durante la canalización o si lo aturden (congelado);
-- cortada, queda `Lockout` segundos sin hacer nada.
export type ChannelDef = {
	Self: number?,
	Allies: number?,
	Lowest: number?,
	Radius: number?,
	Interrupt: number,
	Lockout: number,
}

-- Marca a `Count` jugadores (al azar o al de más vida) durante `WindUp`
-- segundos; al terminar cae una explosión de `Radius` donde esté cada uno.
export type MarkDef = {
	Count: number,
	Pick: "Random" | "Healthiest",
	SafeMarked: boolean?, -- el marcado no recibe el daño
	Hard: boolean?, -- solo en difícil
}

export type AttackDef = {
	Id: string,
	Kind: AttackKind,
	-- Daño de nivel 1 contra la plantilla Normal: 3 por segundo en el golpe
	-- básico (6 cada 2 s un Bruto, 4,5 cada 1,5 s un Rápido, 9 cada 3 s un Pesado).
	Damage: number,
	WindUp: number, -- segundos de aviso antes del golpe
	-- Hechizo con barra de lanzamiento (al estilo WoW): `Cast` segundos con la
	-- barra encima del mob, sin zona roja; después sigue como siempre (aviso de
	-- `WindUp` y golpe). Se corta con una habilidad que interrumpe
	-- (Data/Abilities, `Interrupt`) o congelándolo; cortado, no lanza hechizos
	-- con barra durante `Lockout` segundos (CAST_LOCKOUT por defecto).
	Cast: number?,
	Lockout: number?,
	Recovery: number, -- segundos quieto después del golpe (la ventana para pegarle)
	Cooldown: number,
	Opening: number?, -- segundos de pelea antes de usarlo por primera vez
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
	-- `Kin`: llama a uno de su misma especie (sin rango) en vez de `Mob`.
	-- `Max`: cuántos de los que llama puede tener vivos a la vez; con esos
	-- vivos no usa el ataque (la Corte de Krag no se junta sin fin).
	Summon: {
		Mob: string?,
		Kin: boolean?,
		Count: number,
		Level: number?,
		MatchLevel: boolean?,
		Shield: number?,
		Max: number?,
	}?, -- Shield: escudo propio de cada uno, en fracción de su vida
	Slow: { Amount: number, Duration: number }?, -- Bolt: ralentiza al jugador que toca
	Knockback: number?, -- Slam: empuja hacia afuera a los que golpea (studs/s)
	-- Charge: embestidas seguidas (contando la primera); cada una apunta a donde
	-- está el objetivo al empezarla y se avisa `RepeatWindUp` segundos.
	Repeat: number?,
	RepeatWindUp: number?,
	-- Jefes en difícil: veces seguidas en vez de `Repeat` (una lluvia que vuelve
	-- a caer donde está cada uno: el que no se mueve recibe las dos).
	HardRepeat: number?,
	Impact: string?, -- tipo de impacto que se ve en el jugador (Data/Feedback.Impacts)
	Cue: string?, -- señal de Data/Feedback al soltar el ataque
	WarnCue: string?, -- señal al empezar el aviso (sonido de aviso)
	Pose: string?, -- pose del mob (Data/Poses) desde el aviso hasta el golpe; se ajusta a `WindUp` con su `Strike`
	Suicide: boolean?, -- Slam: el mob muere al soltarlo (Cría de Araña); no da XP ni botín
	-- Barrage: cada círculo se queda en el suelo (HazardService). Trap: cepo que
	-- atrapa al primero que lo pisa (los lobos también si `Mobs`); Pool: charco
	-- que hace `Dps` por segundo. `Life` son los segundos que dura y `Arm` los que
	-- tarda en cobrar (para que el cepo no pille de nuevo al que acaba de golpear).
	-- `Merge` (solo difícil): dos charcos que se tocan forman uno de `Radius` que dura `Life`.
	Linger: {
		Kind: "Trap" | "Pool",
		Arm: number?,
		Life: number,
		Dps: number?,
		Mobs: boolean?,
		Color: Color3?,
		Merge: { Radius: number, Life: number }?,
	}?,
	Root: number?, -- Barrage: segundos inmovilizado el que golpea (y el que pisa el cepo)
	Ring: boolean?, -- Barrage: `Extra` círculos en anillo a `Spread` studs del mob, sin los de los jugadores
	Pull: number?, -- Bolt: arrastra al que toca hacia el mob (studs/s, como el empuje de Slam)
	-- Slam: `Count` círculos seguros de `Radius` dentro de la zona (se avisan en
	-- otro color): el golpe no daña a quien está dentro de uno (Corona de Krag).
	Safe: { Count: number, Radius: number }?,
	-- Bolt: envuelve al jugador en un capullo de `Health` de vida durante `Duration`
	-- segundos (no se mueve; se rompe pegándole).
	Cocoon: { Health: number, Duration: number }?,
	Pierce: boolean?, -- Bolt: atraviesa y daña a todos los de la línea
	-- Bolt: sigue al objetivo y le pega siempre (al estilo WoW); se evita
	-- interrumpiendo la barra o saliendo del alcance o de la vista al terminarla.
	Homing: boolean?,
	-- Barrage: los `Extra` círculos caen alrededor del objetivo (a `Spread`
	-- studs) en vez de alrededor del sitio del mob.
	AroundTarget: boolean?,
	-- Bolt: nube que queda en el punto donde termina (el aguijón del Escorpión Rey).
	Cloud: { Radius: number, Life: number, Dps: number, Color: Color3? }?,
	-- Barrage: de cada círculo sale un mob al soltarlo (la Plaga de escarabajos);
	-- con `Life`, se vuelve a enterrar a esos segundos si sigue vivo.
	Spawn: { Mob: string, Level: number?, Life: number? }?,
	ShieldOf: ShieldDef?, -- Shield
	Channel: ChannelDef?, -- Channel
	Wall: { Span: number, Gap: number }?, -- Wall: `Width` es el grosor de la banda
	Mark: MarkDef?, -- Mark: `Radius` es la explosión y `WindUp` los segundos de marca
	-- Summon: el primero que llama queda unido a quien lo llama (Vínculo de
	-- ankh, solo en difícil).
	Link: boolean?,
	-- Swing: si no golpea a nadie, sacude la sala y hace `Damage` a todos los jugadores a `Radius` studs (Golpe aplastante de Krag).
	Whiff: { Damage: number, Radius: number }?,
	-- Jefes en difícil (PLAN.md, "Daño de los jefes"). `HardPercent`: el
	-- golpe de la zona quita esta fracción de la vida máxima de quien lo
	-- recibe (sin contar la armadura), así que fallar dos seguidas mata con
	-- cualquier equipo. `Combo`: al soltarlo encadena este otro ataque (si
	-- ya está listo), apuntado de nuevo a donde fue el objetivo. `Aim`: a quién apunta en vez
	-- de a su objetivo (el sanador, el más lejano o uno al azar); no en una
	-- lluvia (`Barrage`), que ya cae sobre todos.
	HardPercent: number?,
	Combo: string?,
	Aim: ("Healer" | "Farthest" | "Random")?,
	-- En difícil, el jefe usa este otro ataque en su lugar (una zona con forma
	-- en vez de círculos o rectángulos; normal queda igual, para aprender).
	HardAs: string?,
	-- Aviso entero también en difícil (no se acorta con HardWindUp): zonas
	-- grandes que hay que cruzar.
	FullWindUp: boolean?,
	-- Slam: anillo con centro seguro, hueco de `Hole` studs sin daño. Con
	-- `Holes`, el hueco de cada golpe seguido (`Repeat`): el suelo se achica.
	Hole: number?,
	Holes: { number }?,
	AtHome: boolean?, -- Slam: centrado en el sitio del jefe, no donde está
	Angle: number?, -- Cone: abertura en grados
	-- Stripes: `Count` franjas de `Width` de ancho y `Length` de largo hacia el
	-- objetivo, con pasillos de `Lane`; cada golpe seguido cae sobre los
	-- pasillos del anterior (con `Lane` igual a `Width`).
	Stripes: { Count: number, Lane: number }?,
}

-- Ayudantes que curan al jefe mientras viven (los sacerdotes de Ankhamon, los
-- Ankh de piedra): al entrar a la fase salen `Count` (o `Solo` con 1 jugador)
-- en esos `Offsets` y cada uno le da `Heal` de su vida máxima por segundo.
export type HealersDef = {
	Mob: string,
	Level: number,
	Offsets: { Vector3 },
	Heal: number,
	Solo: number?,
	Shield: number?, -- escudo propio, en fracción de su vida máxima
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
	Healers: HealersDef?,
	Absorb: ShieldDef?, -- escudo que absorbe daño al entrar a la fase (el Sol eterno)
	HardAttacks: { string }?, -- ataques que suma solo en difícil
	-- En difícil, en vez de CooldownMultiplier en los ataques que pegan (la
	-- última fase ataca más seguido); Summon, Channel y Shield no cambian.
	HardCooldown: number?,
}

-- Aura de curación (tótem del chamán, estandarte goblin): mientras vive, cura
-- `Heal` de la vida máxima por segundo a los mobs de la familia `Family` a
-- `Radius` studs o menos. Con `Duration`, desaparece a los tantos segundos.
export type AuraDef = {
	Radius: number,
	Heal: number,
	Boost: number?, -- suma esto al daño de los de su familia cerca (el tambor)
	Family: string,
	Duration: number?,
}

-- Pasivas de los mobs (docs/fichas/mobs/BESTIARIO.md): no se aprietan, cambian
-- cómo pelea. Pack: siendo neutral, al pegarle a uno se suman los de su especie
-- a su LinkRange. Flee: bajo `Below` de vida huye `Duration` s y suma a la
-- pelea a los de su campamento a `Call` studs. Enrage: bajo `Below` de vida
-- pega `Damage` más y camina `Speed` más rápido. Tough: recibe `Reduction`
-- menos de daño. Flee y Enrage, una vez por pelea.
-- Venom: su golpe básico envenena (`Fraction` de su daño por segundo durante
-- `Duration` s; no se acumula). Burst: al morir deja un charco que avisa `Warn` s
-- y después hace `Dps` (de nivel 1) durante `Life` s.
export type MobPassive = "Pack" | "Flee" | "Enrage" | "Tough" | "Venom" | "Burst"

local PassiveRules = {
	Flee = { Below = 0.2, Duration = 3, Call = 25 },
	Enrage = { Below = 0.3, Damage = 0.3, Speed = 0.3 },
	Tough = { Reduction = 0.25 },
	Venom = { Fraction = 0.15, Duration = 4 },
	Burst = { Radius = 8, Warn = 1.2, Life = 4, Dps = 6 },
}

-- Plantillas de mob (PLAN.md, "Curva de poder"): vida de nivel 1 y cuánto pega
-- respecto de los números de sus ataques.
export type Template = "Weak" | "Normal" | "Tough" | "Elite"

local Templates: { [Template]: { Health: number, Damage: number } } = {
	Weak = { Health = 120, Damage = 0.75 },
	Normal = { Health = 250, Damage = 1 },
	Tough = { Health = 400, Damage = 1 },
	Elite = { Health = 1500, Damage = 2 },
}

export type MobDef = {
	Id: string, -- su nombre sale de la tabla de textos: clave Mob.<Id>
	-- Nivel con que aparece si nadie pone otro (cada sitio de Data/World pone el
	-- suyo) y el de su `XP`. La vida y el daño de esta tabla son de nivel 1 y
	-- crecen con Progression.PowerScale.
	Level: number,
	-- XP al matarlo en su nivel base (15 + 4 × nivel en los mobs comunes, ficha
	-- del Bosque Sombrío). Los mobs sueltos dan poco: la mayor parte sale de
	-- mazmorras y encargos. Los ayudantes que llama un jefe no dan.
	XP: number,
	-- Botín propio de un jefe del mundo (Data/Items.Roll). Los demás usan el botín
	-- por mob (Data/MobLoot).
	Loot: Items.LootTable?,
	Body: string, -- forma provisoria (server/Mobs/Bodies)
	Surface: string?, -- material que suena al golpearlo (Data/Feedback.Surfaces); por defecto Flesh
	-- Plantilla (Templates): su vida y cuánto pega. Los jefes, los objetos y los
	-- del evento no llevan y dicen su vida de nivel 1 en `MaxHealth`.
	Template: Template?,
	MaxHealth: number?,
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
	-- Multiplica el daño de sus ataques (sirve para hacer otra versión de un jefe
	-- con los mismos ataques).
	DamageScale: number?,
	-- Jefes de mazmorra: su daño en difícil se multiplica por esto en vez de por
	-- Dungeons.Hard.Damage (sus ayudantes siguen con el del modo). Lleva al jefe
	-- a la referencia de PLAN.md, "Daño de los jefes"; normal no cambia.
	HardDamage: number?,
	Family: string?, -- grupo para las auras de curación ("Goblin")
	SpawnShield: ShieldDef?, -- aparece con este escudo puesto (canopes)
	Aura: AuraDef?,
	-- Élite raro (Colmillo Gris): barra de vida como un jefe, aviso en la zona
	-- al aparecer y una pieza Rara segura la primera vez del día de cada jugador
	-- (Data/MobLoot).
	Elite: boolean?,
	-- Actitud (BESTIARIO.md): neutral (barra amarilla) no ataca hasta que le
	-- pegan; sin esto, hostil (barra roja). En las mazmorras todos son hostiles.
	Neutral: boolean?,
	Passives: { MobPassive }?,
}

local Attacks: { [string]: AttackDef } = {
	-- Rangos y rasgos (Data/MobRanks): los puede usar cualquier mob común. Su
	-- alcance queda por debajo del de los tiradores, para que no se alejen más.
	RankShield = {
		Id = "RankShield",
		Kind = "Shield",
		Damage = 0,
		WindUp = 0.8,
		Recovery = 0.4,
		Cooldown = 20,
		Opening = 3,
		Range = 24,
		ShieldOf = { Percent = 0.2, Duration = 8, Target = "Self" },
		Cue = "SunShield",
	},
	RankCall = {
		Id = "RankCall",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Cast = 1.8,
		Recovery = 0.5,
		Cooldown = 35,
		Opening = 6,
		Range = 24,
		Summon = { Kin = true, Count = 1, MatchLevel = true },
	},
	RankQuake = {
		Id = "RankQuake",
		Kind = "Barrage",
		Damage = 12,
		WindUp = 1.4,
		Recovery = 0.8,
		Cooldown = 12,
		Opening = 4,
		Range = 24,
		Radius = 5,
		Extra = 3,
		Spread = 11,
		AroundTarget = true,
		Impact = "Heavy",
		Cue = "OgreRock",
	},
	-- Solo los Legendarios: un golpe alrededor que empuja.
	RankNova = {
		Id = "RankNova",
		Kind = "Slam",
		Damage = 18,
		WindUp = 1.8,
		Recovery = 1.2,
		Cooldown = 16,
		Opening = 8,
		Range = 9,
		Radius = 13,
		Knockback = 25,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
	},
	-- Goblin Saqueador: garrotazo corto y rápido.
	GoblinClub = {
		Id = "GoblinClub",
		Kind = "Melee",
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.9,
		Cooldown = 2,
		Range = 4,
		Impact = "Melee",
		Cue = "GoblinClub",
		Pose = "GoblinClub",
	},
	-- Goblin de abordaje (tutorial): el mismo garrotazo, más lento y más flojo.
	DeckGoblinClub = {
		Id = "DeckGoblinClub",
		Kind = "Melee",
		Damage = 5,
		WindUp = 0.3,
		Recovery = 1,
		Cooldown = 3,
		Range = 4,
		Impact = "Melee",
		Cue = "GoblinClub",
		Pose = "GoblinClub",
	},
	-- Araña Escupidora (tiradora): escupitajo de veneno que sigue al objetivo.
	SpiderSpit = {
		Id = "SpiderSpit",
		Kind = "Bolt",
		Homing = true,
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.6,
		Cooldown = 2.5,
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
		Kind = "Melee",
		Damage = 4.5,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 3,
		Range = 3,
		Impact = "Venom",
		Cue = "SpiderBite",
	},
	-- Lobo Gris: avisa y embiste en línea recta.
	WolfCharge = {
		Id = "WolfCharge",
		Kind = "Charge",
		Damage = 13.5,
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
		Kind = "Melee",
		Damage = 4.5,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 1.5,
		Range = 3.5,
		Impact = "Melee",
		Cue = "WolfBite",
	},

	-- Jefe de prueba: Ogro del Claro.
	OgreSmash = {
		Id = "OgreSmash",
		Kind = "Swing",
		Damage = 18,
		WindUp = 1.0,
		Recovery = 1.0,
		Cooldown = 3.2,
		Range = 6,
		Length = 13,
		Width = 9,
		Impact = "Heavy",
		Cue = "OgreSmash",
	},
	-- Golpe básico del Ogro de la Prueba: sin zona roja, al que tiene de
	-- objetivo (el tank lo aguanta y el sanador lo cura; los otros ataques del
	-- ogro se esquivan).
	OgreFist = {
		Id = "OgreFist",
		Kind = "Melee",
		Damage = 12,
		WindUp = 0.4,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 6,
		Impact = "Heavy",
		Cue = "OgreSmash",
	},
	OgreStomp = {
		Id = "OgreStomp",
		Kind = "Slam",
		Damage = 25,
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
		Damage = 20,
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

	-- Chamán Goblin (prueba del combate al estilo WoW): bastonazo sin aviso si
	-- se le pegan, espina que no se esquiva (hay que interrumpir la barra), un
	-- tótem que también se interrumpe y una lluvia de fuego que cae en marcas.
	ShamanStaff = {
		Id = "ShamanStaff",
		Kind = "Melee",
		Damage = 4.5,
		WindUp = 0.3,
		Recovery = 0.4,
		Cooldown = 1.8,
		Range = 4,
		Impact = "Melee",
		Cue = "GoblinClub",
		Pose = "GoblinClub",
	},
	-- Golpe básico del chamán (lanzador): chispa sin barra que sigue al objetivo.
	ShamanBolt = {
		Id = "ShamanBolt",
		Kind = "Bolt",
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.3,
		Cooldown = 3,
		Range = 26,
		Length = 34,
		Width = 1.5,
		Speed = 50,
		Homing = true,
		Impact = "Venom",
		Cue = "ShamanBolt",
		Pose = "CastPush",
	},
	ShamanTotem = {
		Id = "ShamanTotem",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Cast = 2,
		Recovery = 0.5,
		Cooldown = 15,
		Range = 30,
		Summon = { Mob = "RootTotem", Count = 1, MatchLevel = true },
		Cue = "ShamanTotem",
		Pose = "CastRaise",
	},
	ShamanThorn = {
		Id = "ShamanThorn",
		Kind = "Bolt",
		Damage = 12,
		WindUp = 0,
		Cast = 1.6,
		Recovery = 0.3,
		Cooldown = 8,
		Range = 26,
		Length = 34,
		Width = 2,
		Speed = 50,
		Homing = true,
		Slow = { Amount = 0.3, Duration = 2 },
		Impact = "Venom",
		Cue = "ShamanThorn",
		Pose = "CastPush",
	},
	ShamanFireRain = {
		Id = "ShamanFireRain",
		Kind = "Barrage",
		Damage = 12,
		WindUp = 1.1,
		Cast = 1.5,
		Recovery = 0.4,
		Cooldown = 13,
		Range = 26,
		Radius = 4,
		Extra = 4,
		Spread = 10,
		AroundTarget = true,
		Impact = "Fire",
		Cue = "ShamanFireRain",
		Pose = "CastOverhead",
	},

	-- Guardián de Musgo: puñetazos fuertes y un temblor muy avisado.
	GuardianPunch = {
		Id = "GuardianPunch",
		Kind = "Melee",
		Damage = 9,
		WindUp = 0.3,
		Recovery = 1.5,
		Cooldown = 3,
		Range = 5,
		Impact = "Heavy",
		Cue = "GuardianPunch",
	},
	GuardianQuake = {
		Id = "GuardianQuake",
		Kind = "Slam",
		Damage = 7,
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
		Damage = 10,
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
		Kind = "Melee",
		Damage = 4.5,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 1.5,
		Range = 4,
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
		Damage = 14,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 6,
		Range = 30,
		Length = 30,
		Width = 3,
		Speed = 70,
		Pull = 38,
		Impact = "Melee",
		Cue = "GrunonHarpoon",
		WarnCue = "BossWarn",
		HardPercent = 0.35,
		Aim = "Farthest",
	},
	GrunonTraps = {
		Id = "GrunonTraps",
		Kind = "Barrage",
		Damage = 11,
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
		Cue = "TrapSnap",
		HardPercent = 0.3,
		Combo = "GrunonHarpoon",
	},
	-- Presa marcada (solo difícil): 4 s después cae un cepo grande donde estaba el marcado.
	GrunonPrey = {
		Id = "GrunonPrey",
		Kind = "Mark",
		Damage = 0,
		WindUp = 4,
		Recovery = 0.8,
		Cooldown = 20,
		Range = 60,
		Radius = 6,
		Root = 2,
		Mark = { Count = 1, Pick = "Random", Hard = true },
		Linger = { Kind = "Trap", Arm = 1.5, Life = 20, Dps = 11, Mobs = true, MobRoot = 8 },
		Impact = "Melee",
		Cue = "TrapSnap",
		WarnCue = "BossWarn",
	},
	GrunonRing = {
		Id = "GrunonRing",
		Kind = "Barrage",
		Damage = 11,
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
		Cue = "TrapSnap",
		WarnCue = "BossWarn",
		HardPercent = 0.45,
		HardAs = "GrunonSnare",
	},
	GrunonKnife = {
		Id = "GrunonKnife",
		Kind = "Melee",
		Damage = 10,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 4,
		Impact = "Melee",
		Cue = "GrunonKnife",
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
		Damage = 11,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 7,
		Range = 35,
		Radius = 5,
		Linger = { Kind = "Pool", Life = 10, Dps = 3.5, Merge = { Radius = 8, Life = 30 } },
		Impact = "Venom",
		Cue = "SpiderSpit",
		HardPercent = 0.3,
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
		Cue = "BroodCall",
	},
	BroodWeb = {
		Id = "BroodWeb",
		Kind = "Bolt",
		Damage = 4,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 35,
		Length = 40,
		Width = 1.5,
		Speed = 60,
		Cocoon = { Health = 90, Duration = 6 },
		Impact = "Venom",
		Cue = "BroodWeb",
		WarnCue = "BossWarn",
		HardPercent = 0.15,
		Aim = "Healer",
	},
	-- Golpe básico de la Madre Araña en difícil (jefes: PLAN.md, "Daño de los
	-- jefes"): dardo de veneno sin zona roja que sigue a su objetivo.
	BroodFang = {
		Id = "BroodFang",
		Kind = "Bolt",
		Damage = 20,
		WindUp = 0.4,
		Recovery = 0.6,
		Cooldown = 2.5,
		Range = 35,
		Length = 40,
		Width = 1.5,
		Speed = 55,
		Homing = true,
		Impact = "Venom",
		Cue = "SpiderSpit",
	},
	BroodRain = {
		Id = "BroodRain",
		Kind = "Barrage",
		Damage = 13,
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
		HardPercent = 0.4,
		Combo = "BroodSpit",
		HardAs = "BroodStrands",
	},
	BroodFall = {
		Id = "BroodFall",
		Kind = "Slam",
		Damage = 21,
		WindUp = 1.5,
		Recovery = 1,
		Cooldown = 20,
		Range = 12,
		Radius = 10,
		Knockback = 24,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
		HardPercent = 0.6,
	},
	-- Cría de Araña: corre hacia el jugador y explota.
	BroodBurst = {
		Id = "BroodBurst",
		Kind = "Slam",
		Damage = 9,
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
		Cue = "SacHatch",
	},

	-- Rey Goblin Krag (fichas/jefes/rey-goblin-krag.md). Sin muro de raíces ni
	-- ondas con hueco todavía; la fase 2 lleva el escudo de raíces vivas y la
	-- Corona de espinas deja 3 círculos seguros.
	KragScepter = {
		Id = "KragScepter",
		Kind = "Swing",
		Damage = 19,
		WindUp = 1.2,
		Recovery = 1.2,
		Cooldown = 3.5,
		Range = 6,
		Length = 12,
		Width = 11,
		Impact = "Heavy",
		Cue = "KragScepter",
		WarnCue = "BossWarn",
		HardPercent = 0.2,
	},
	-- Golpe básico de Krag en difícil: porrazo sin zona roja a su objetivo.
	KragJab = {
		Id = "KragJab",
		Kind = "Melee",
		Damage = 20,
		WindUp = 0.4,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 6,
		Impact = "Heavy",
		Cue = "GoblinClub",
	},
	KragRoots = {
		Id = "KragRoots",
		Kind = "Bolt",
		Damage = 14,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 7,
		Range = 40,
		Length = 45,
		Width = 4,
		Speed = 55,
		Impact = "Heavy",
		Cue = "KragRoots",
		WarnCue = "BossWarn",
		HardPercent = 0.45,
		Aim = "Farthest",
	},
	-- Ondas de raíz: una banda que cruza la sala con un hueco por donde pasar.
	-- En difícil cruza por uno al azar: por el tank solo, la fase 2 no le
	-- llegaba ni al sanador ni al daño.
	KragWaves = {
		Id = "KragWaves",
		Kind = "Wall",
		Damage = 10,
		WindUp = 1.4,
		Recovery = 0.8,
		Cooldown = 5,
		Range = 60,
		Width = 4,
		Wall = { Span = 70, Gap = 12 },
		Knockback = 8,
		Impact = "Heavy",
		Cue = "RootWave",
		WarnCue = "BossWarn",
		HardPercent = 0.4,
		Aim = "Random",
	},
	-- Golpe aplastante (solo difícil, fases 1 y 3): cono angosto sobre el tank;
	-- si no hay nadie, sacude toda la sala.
	KragCrush = {
		Id = "KragCrush",
		Kind = "Swing",
		Damage = 41,
		WindUp = 1.5,
		Recovery = 1.2,
		Cooldown = 20,
		Range = 10,
		Length = 10,
		Width = 5.5,
		Whiff = { Damage = 21, Radius = 70 },
		Impact = "Heavy",
		Cue = "KragScepter",
		WarnCue = "BossWarn",
	},
	KragCourtRaiders = {
		Id = "KragCourtRaiders",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0.8,
		Recovery = 0.8,
		Cooldown = 35,
		Range = math.huge,
		Summon = { Mob = "GoblinRaider", Count = 2, Level = 9, Max = 4 },
		Cue = "KragHorn",
	},
	KragCourtShaman = {
		Id = "KragCourtShaman",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 0.5,
		Cooldown = 35,
		Range = math.huge,
		Summon = { Mob = "GoblinShaman", Count = 1, Level = 9, Max = 2 },
	},
	KragCrown = {
		Id = "KragCrown",
		Kind = "Slam",
		Damage = 28,
		WindUp = 1.8,
		Recovery = 1,
		Cooldown = 15,
		Range = 30,
		Radius = 15,
		Safe = { Count = 3, Radius = 5 },
		Impact = "Heavy",
		Cue = "KragCrown",
		WarnCue = "BossWarn",
		HardPercent = 0.6,
		Combo = "KragRoots",
		HardAs = "KragBramble",
	},
	-- Raíz viva de la fase 2 de Krag: azota a quien está pegado a ella.
	RootLash = {
		Id = "RootLash",
		Kind = "Slam",
		Damage = 7,
		WindUp = 0.8,
		Recovery = 0.4,
		Cooldown = 3,
		Range = 4,
		Radius = 4.5,
		Impact = "Heavy",
		Cue = "RootLash",
		WarnCue = "BossWarn",
	},

	-- Capataz goblin: garrotazo más grande que el del Saqueador.
	ForemanClub = {
		Id = "ForemanClub",
		Kind = "Melee",
		Damage = 9,
		WindUp = 0.3,
		Recovery = 1,
		Cooldown = 3,
		Range = 5,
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
		Pose = "GoblinPlant",
	},

	-- Arenas Rojas (fichas/zonas/arenas-rojas.md y fichas/mobs): daño de cada
	-- ataque en el nivel base de su mob.
	-- Escorpión de Arena: pinzazo corto y aguijón que ralentiza.
	ScorpionClaw = {
		Id = "ScorpionClaw",
		Kind = "Melee",
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 2,
		Range = 4,
		Impact = "Melee",
		Cue = "ScorpionPinch",
	},
	ScorpionSting = {
		Id = "ScorpionSting",
		Kind = "Swing",
		Damage = 9.5,
		WindUp = 1.1,
		Recovery = 0.9,
		Cooldown = 6,
		Range = 5,
		Length = 7,
		Width = 2.5,
		Slow = { Amount = 0.3, Duration = 3 },
		Impact = "Venom",
		Cue = "SpiderSpit",
	},
	-- Bandido del Desierto: tajo ancho y cuchillo si se le aleja.
	BanditSlash = {
		Id = "BanditSlash",
		Kind = "Melee",
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.9,
		Cooldown = 2,
		Range = 6,
		Impact = "Melee",
		Cue = "BanditBlade",
		Pose = "GoblinClub",
	},
	BanditKnife = {
		Id = "BanditKnife",
		Kind = "Bolt",
		Damage = 5,
		WindUp = 0.8,
		Recovery = 0.6,
		Cooldown = 7,
		Range = 14,
		MinRange = 8,
		Length = 14,
		Width = 1.5,
		Speed = 45,
		Impact = "Melee",
		Cue = "ShamanThorn",
	},
	-- Ballestero Bandido (tirador): virote que sigue al objetivo y virote pesado
	-- con barra (se interrumpe).
	ArcherBolt = {
		Id = "ArcherBolt",
		Kind = "Bolt",
		Homing = true,
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.6,
		Cooldown = 2.5,
		Range = 35,
		Length = 35,
		Width = 2,
		Speed = 60,
		Impact = "Arrow",
		Cue = "ShamanThorn",
	},
	ArcherHeavy = {
		Id = "ArcherHeavy",
		Kind = "Bolt",
		Homing = true,
		Cast = 1.5,
		Damage = 11,
		WindUp = 0,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 35,
		Length = 35,
		Width = 3,
		Speed = 70,
		Pierce = true,
		Impact = "Arrow",
		Cue = "ShamanThorn",
		WarnCue = "BossWarn",
	},
	-- Escarabajo Cavador: embestida lenta y mordisco.
	BeetleCharge = {
		Id = "BeetleCharge",
		Kind = "Charge",
		Damage = 12,
		WindUp = 1.3,
		Recovery = 1,
		Cooldown = 6,
		Range = 22,
		MinRange = 6,
		Length = 20,
		Width = 3,
		Speed = 40,
		Impact = "Melee",
		Cue = "WolfCharge",
		WarnCue = "WolfGrowl",
	},
	BeetleBite = {
		Id = "BeetleBite",
		Kind = "Melee",
		Damage = 4.5,
		WindUp = 0.3,
		Recovery = 0.8,
		Cooldown = 1.5,
		Range = 3.5,
		Impact = "Melee",
		Cue = "WolfBite",
	},
	-- Momia Vendada: puñetazo lento y aplauso de arena que empuja.
	MummyPunch = {
		Id = "MummyPunch",
		Kind = "Melee",
		Damage = 9,
		WindUp = 0.3,
		Recovery = 1.2,
		Cooldown = 3,
		Range = 5,
		Impact = "Heavy",
		Cue = "MummyFist",
	},
	MummyClap = {
		Id = "MummyClap",
		Kind = "Slam",
		Damage = 7,
		WindUp = 1.5,
		Recovery = 1,
		Cooldown = 9,
		Range = 5,
		Radius = 5,
		Knockback = 8,
		Impact = "Heavy",
		Cue = "GuardianQuake",
	},
	-- Sacerdote Vendado: pone el escudo de ankh, canaliza la luz curativa y
	-- lanza un rayo menor.
	PriestShield = {
		Id = "PriestShield",
		Kind = "Shield",
		Damage = 0,
		WindUp = 1,
		Recovery = 0.5,
		Cooldown = 10,
		Range = 40,
		ShieldOf = { Percent = 0.25, Duration = 10, Target = "Ally", Range = 20 },
		Cue = "SunShield",
	},
	PriestLight = {
		Id = "PriestLight",
		Kind = "Channel",
		Damage = 0,
		WindUp = 3,
		Recovery = 0.4,
		Cooldown = 12,
		Range = 40,
		Channel = { Lowest = 0.2, Radius = 20, Interrupt = 0.15, Lockout = 2 },
		Cue = "ShamanTotem",
		WarnCue = "TotemHum",
	},
	PriestBolt = {
		Id = "PriestBolt",
		Kind = "Bolt",
		Homing = true,
		Damage = 6,
		WindUp = 0.3,
		Recovery = 0.6,
		Cooldown = 3,
		Range = 24,
		Length = 24,
		Width = 2,
		Speed = 55,
		Impact = "Holy",
		Cue = "ShamanThorn",
	},
	-- Guardián de Arena (fichas/jefes/guardian-de-arena.md).
	GuardianSpear = {
		Id = "GuardianSpear",
		Kind = "Swing",
		Damage = 37,
		WindUp = 1.3,
		Recovery = 1.2,
		Cooldown = 4,
		Range = 8,
		Length = 14,
		Width = 7,
		Impact = "Heavy",
		Cue = "OgreSmash",
		WarnCue = "BossWarn",
		HardPercent = 0.2,
	},
	-- Golpe básico del Guardián de Arena en difícil: estocada sin zona roja.
	GuardianThrust = {
		Id = "GuardianThrust",
		Kind = "Melee",
		Damage = 18,
		WindUp = 0.4,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 7,
		Impact = "Heavy",
		Cue = "GuardianPunch",
	},
	GuardianStomp = {
		Id = "GuardianStomp",
		Kind = "Slam",
		Damage = 29,
		WindUp = 1.5,
		Recovery = 1.2,
		Cooldown = 9,
		Range = 8,
		Radius = 8,
		Knockback = 12,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
		HardPercent = 0.5,
		Combo = "GuardianWhirl",
	},
	GuardianShield = {
		Id = "GuardianShield",
		Kind = "Shield",
		Damage = 0,
		WindUp = 1.5,
		Recovery = 0.5,
		Cooldown = 25,
		Range = 60,
		ShieldOf = {
			Percent = 0.06,
			HardPercent = 0.05,
			Duration = 10,
			Target = "Self",
			Stun = 3,
			Vulnerable = 1.3,
			Heal = 0.05,
			Blast = { Damage = 32, Knockback = 18 },
			BreakCue = "SandShieldBreak",
		},
		Cue = "SunShield",
		WarnCue = "BossWarn",
	},
	GuardianShieldFast = {
		Id = "GuardianShieldFast",
		Kind = "Shield",
		Damage = 0,
		WindUp = 1.5,
		Recovery = 0.5,
		Cooldown = 18,
		Range = 60,
		ShieldOf = {
			Percent = 0.06,
			HardPercent = 0.05,
			Duration = 10,
			Target = "Self",
			Stun = 3,
			Vulnerable = 1.3,
			Heal = 0.05,
			Blast = { Damage = 32, Knockback = 18 },
			BreakCue = "SandShieldBreak",
		},
		Cue = "SunShield",
		WarnCue = "BossWarn",
	},
	GuardianWhirl = {
		Id = "GuardianWhirl",
		Kind = "Barrage",
		Damage = 13,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 40,
		Radius = 4,
		Extra = 1,
		Spread = 18,
		Linger = { Kind = "Pool", Life = 8, Dps = 2, Color = Color3.fromRGB(205, 160, 90) },
		Impact = "Heavy",
		Cue = "OgreRock",
		HardPercent = 0.45,
		Combo = "GuardianRain",
		HardAs = "GuardianSweep",
	},
	GuardianRain = {
		Id = "GuardianRain",
		Kind = "Barrage",
		Damage = 18,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 14,
		Range = 40,
		Radius = 3,
		Extra = 6,
		Spread = 24,
		Repeat = 2,
		RepeatWindUp = 1,
		Impact = "Heavy",
		Cue = "OgreRock",
		HardPercent = 0.4,
	},
	-- Sacerdotisa Momia (fichas/jefes/sacerdotisa-momia.md).
	AnkhBolt = {
		Id = "AnkhBolt",
		Kind = "Bolt",
		Damage = 29,
		WindUp = 1.2,
		Recovery = 0.7,
		Cooldown = 4,
		Range = 38,
		Length = 40,
		Width = 3,
		Speed = 55,
		Impact = "Holy",
		Cue = "ShamanThorn",
		WarnCue = "BossWarn",
		HardPercent = 0.3,
		Aim = "Random",
	},
	-- Golpe básico de la Sacerdotisa en difícil: chispa del ankh sin zona roja
	-- que sigue a su objetivo.
	AnkhSpark = {
		Id = "AnkhSpark",
		Kind = "Bolt",
		Damage = 24,
		WindUp = 0.4,
		Recovery = 0.6,
		Cooldown = 2.5,
		Range = 38,
		Length = 40,
		Width = 1.5,
		Speed = 55,
		Homing = true,
		Impact = "Holy",
		Cue = "ShamanBolt",
	},
	AnkhBinding = {
		Id = "AnkhBinding",
		Kind = "Bolt",
		Damage = 0.5,
		WindUp = 1,
		Recovery = 0.7,
		Cooldown = 12,
		Range = 38,
		Length = 40,
		Width = 1.5,
		Speed = 80,
		Slow = { Amount = 1, Duration = 3 },
		Impact = "Holy",
		Cue = "SpiderSpit",
		WarnCue = "BossWarn",
		HardPercent = 0.1,
		Aim = "Healer",
	},
	AnkhLight = {
		Id = "AnkhLight",
		Kind = "Channel",
		Damage = 0,
		WindUp = 4,
		Recovery = 0.4,
		Cooldown = 30,
		Range = 50,
		Channel = { Self = 0.12, Allies = 0.25, Radius = 20, Interrupt = 0.04, Lockout = 2 },
		Cue = "ShamanTotem",
		WarnCue = "TotemHum",
	},
	AnkhLightFast = {
		Id = "AnkhLightFast",
		Kind = "Channel",
		Damage = 0,
		WindUp = 3,
		Recovery = 0.4,
		Cooldown = 18,
		Range = 50,
		Channel = { Self = 0.1, Allies = 0.25, Radius = 20, Interrupt = 0.04, Lockout = 2 },
		Cue = "ShamanTotem",
		WarnCue = "TotemHum",
	},
	AnkhCourt = {
		Id = "AnkhCourt",
		Kind = "Summon",
		Damage = 0,
		WindUp = 1,
		Recovery = 0.8,
		Cooldown = 40,
		Range = math.huge,
		Summon = { Mob = "Mummy", Count = 2, Level = 16, Shield = 0.1, Max = 4 },
		Link = true,
		Cue = "ShamanTotem",
	},
	AnkhPlague = {
		Id = "AnkhPlague",
		Kind = "Barrage",
		Damage = 11,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 16,
		Range = 40,
		Radius = 3,
		Extra = 5,
		Spread = 22,
		Spawn = { Mob = "Beetle", Level = 19, Life = 6 },
		Impact = "Heavy",
		Cue = "OgreRock",
		HardPercent = 0.35,
		HardRepeat = 2,
		Combo = "AnkhBolt",
	},
	-- Faraón Ankhamon (fichas/jefes/faraon-ankhamon.md).
	PharaohScepter = {
		Id = "PharaohScepter",
		Kind = "Swing",
		Damage = 38,
		WindUp = 1.3,
		Recovery = 1.1,
		Cooldown = 3.5,
		Range = 8,
		Length = 14,
		Width = 12,
		Impact = "Heavy",
		Cue = "PharaohScepter",
		WarnCue = "BossWarn",
		HardPercent = 0.2,
	},
	-- Golpe básico del Faraón en difícil: golpe de cayado sin zona roja.
	PharaohCrook = {
		Id = "PharaohCrook",
		Kind = "Melee",
		Damage = 18,
		WindUp = 0.4,
		Recovery = 0.8,
		Cooldown = 2.5,
		Range = 7,
		Impact = "Heavy",
		Cue = "PharaohScepter",
	},
	PharaohFlail = {
		Id = "PharaohFlail",
		Kind = "Slam",
		Damage = 31,
		WindUp = 1.5,
		Recovery = 1.1,
		Cooldown = 9,
		Range = 9,
		Radius = 10,
		Knockback = 10,
		Impact = "Heavy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
		HardPercent = 0.5,
		Combo = "PharaohOrbs",
	},
	PharaohOrbs = {
		Id = "PharaohOrbs",
		Kind = "Barrage",
		Damage = 21,
		WindUp = 1.2,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 40,
		Radius = 4,
		Extra = 2,
		Spread = 20,
		Linger = { Kind = "Pool", Life = 6, Dps = 4, Color = Color3.fromRGB(255, 225, 130) },
		Impact = "Holy",
		Cue = "OgreRock",
		HardPercent = 0.55,
		HardRepeat = 2,
		RepeatWindUp = 1,
		HardAs = "PharaohRays",
	},
	PharaohWall = {
		Id = "PharaohWall",
		Kind = "Wall",
		Damage = 31,
		WindUp = 1.6,
		Recovery = 0.8,
		Cooldown = 12,
		Range = 60,
		Width = 6,
		Wall = { Span = 70, Gap = 8 },
		Knockback = 15,
		Impact = "Heavy",
		Cue = "OgreSmash",
		WarnCue = "BossWarn",
		HardPercent = 0.6,
		Aim = "Farthest",
		Combo = "PharaohFlail",
	},
	PharaohCurse = {
		Id = "PharaohCurse",
		Kind = "Mark",
		Damage = 41,
		WindUp = 6,
		Recovery = 1,
		Cooldown = 18,
		Range = 60,
		Radius = 6,
		Mark = { Count = 2, Pick = "Random", SafeMarked = true },
		Impact = "Holy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
		HardPercent = 0.5,
	},
	PharaohSentence = {
		Id = "PharaohSentence",
		Kind = "Mark",
		Damage = 46,
		WindUp = 4,
		Recovery = 1,
		Cooldown = 35,
		Range = 60,
		Radius = 6,
		Mark = { Count = 1, Pick = "Healthiest", Hard = true },
		Linger = { Kind = "Pool", Life = 8, Dps = 6, Color = Color3.fromRGB(255, 225, 130) },
		Impact = "Holy",
		Cue = "OgreStomp",
		WarnCue = "BossWarn",
	},
	-- Zonas con forma de los jefes en difícil (PLAN.md, "Daño de los jefes"):
	-- reemplazan a un ataque de círculos o rectángulos (`HardAs`).
	-- Cerco de Gruñón: los cepos saltan en toda la sala menos pegado a él.
	GrunonSnare = {
		Id = "GrunonSnare",
		Kind = "Slam",
		Damage = 11,
		WindUp = 2.2,
		FullWindUp = true,
		Recovery = 1,
		Cooldown = 14,
		Range = 30,
		Radius = 32,
		Hole = 7,
		Impact = "Melee",
		Cue = "QuakeBoom",
		WarnCue = "RingWarn",
		HardPercent = 0.45,
	},
	-- Hebras de la Madre Araña: franjas de tela que caen dos veces, la segunda
	-- sobre los pasillos de la primera.
	BroodStrands = {
		Id = "BroodStrands",
		Kind = "Stripes",
		Damage = 13,
		WindUp = 1.8,
		FullWindUp = true,
		Recovery = 0.8,
		Cooldown = 14,
		Range = 45,
		Width = 6,
		Length = 70,
		Stripes = { Count = 6, Lane = 6 },
		Repeat = 2,
		RepeatWindUp = 1.4,
		Impact = "Venom",
		Cue = "RayBlast",
		WarnCue = "StripeWarn",
		HardPercent = 0.3,
		Combo = "BroodSpit",
	},
	-- Zarzal de Krag: las raíces cierran la sala en tres golpes hacia su trono.
	KragBramble = {
		Id = "KragBramble",
		Kind = "Slam",
		Damage = 28,
		WindUp = 2.2,
		FullWindUp = true,
		Recovery = 1,
		Cooldown = 18,
		Range = 60,
		Radius = 60,
		Holes = { 22, 14, 7 },
		AtHome = true,
		Repeat = 3,
		RepeatWindUp = 1.6,
		Impact = "Heavy",
		Cue = "QuakeBoom",
		WarnCue = "ShrinkWarn",
		HardPercent = 0.4,
		Combo = "KragRoots",
	},
	-- Barrido del Guardián: la lanza barre la media sala de adelante.
	GuardianSweep = {
		Id = "GuardianSweep",
		Kind = "Cone",
		Damage = 13,
		WindUp = 1.8,
		FullWindUp = true,
		Recovery = 1,
		Cooldown = 10,
		Range = 40,
		Length = 32,
		Angle = 180,
		Impact = "Heavy",
		Cue = "SweepCrash",
		WarnCue = "ConeWarn",
		HardPercent = 0.5,
		Combo = "GuardianRain",
	},
	-- Halo del ankh (solo difícil, en sus dos fases): la luz quema toda la sala
	-- menos al pie de la Sacerdotisa.
	AnkhHalo = {
		Id = "AnkhHalo",
		Kind = "Slam",
		Damage = 11,
		WindUp = 2.2,
		FullWindUp = true,
		Recovery = 0.8,
		Cooldown = 16,
		Range = 40,
		Radius = 34,
		Hole = 8,
		Impact = "Holy",
		Cue = "QuakeBoom",
		WarnCue = "RingWarn",
		HardPercent = 0.5,
		Combo = "AnkhBolt",
	},
	-- Rayos del sol eterno: franjas de luz, dos veces alternadas.
	PharaohRays = {
		Id = "PharaohRays",
		Kind = "Stripes",
		Damage = 21,
		WindUp = 1.8,
		FullWindUp = true,
		Recovery = 0.8,
		Cooldown = 10,
		Range = 40,
		Width = 6,
		Length = 80,
		Stripes = { Count = 6, Lane = 6 },
		Repeat = 2,
		RepeatWindUp = 1.3,
		Impact = "Holy",
		Cue = "RayBlast",
		WarnCue = "StripeWarn",
		HardPercent = 0.45,
	},

	CanopeHatch = {
		Id = "CanopeHatch",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0.5,
		Recovery = 0.5,
		Cooldown = 8,
		Range = math.huge,
		Summon = { Mob = "Beetle", Count = 2, Level = 18 },
		Cue = "SpiderAggro",
	},
	-- Guardia de Arena: lanzazo, golpe de escudo y capa de arena a media vida.
	SandLance = {
		Id = "SandLance",
		Kind = "Swing",
		Damage = 14,
		WindUp = 1.2,
		Recovery = 1.2,
		Cooldown = 4,
		Range = 7,
		Length = 10,
		Width = 5,
		Impact = "Heavy",
		Cue = "OgreSmash",
	},
	SandBash = {
		Id = "SandBash",
		Kind = "Slam",
		Damage = 10,
		WindUp = 1.4,
		Recovery = 1,
		Cooldown = 8,
		Range = 6,
		Radius = 6,
		Knockback = 10,
		Impact = "Heavy",
		Cue = "GuardianQuake",
	},
	SandCloak = {
		Id = "SandCloak",
		Kind = "Shield",
		Damage = 0,
		WindUp = 1,
		Recovery = 0.3,
		Cooldown = 0,
		Range = math.huge,
		ShieldOf = {
			Percent = 0.15,
			Duration = 8,
			Target = "Self",
			Stun = 2,
			Vulnerable = 1,
			BreakCue = "SandShieldBreak",
		},
		Cue = "ShamanTotem",
	},
	-- Escorpión Rey (élite): tenazas, aguijón con nube y se entierra a media vida.
	KingClaws = {
		Id = "KingClaws",
		Kind = "Melee",
		Damage = 10,
		WindUp = 0.3,
		Recovery = 1.1,
		Cooldown = 3.5,
		Range = 7,
		Impact = "Heavy",
		Cue = "OgreSmash",
	},
	KingSting = {
		Id = "KingSting",
		Kind = "Bolt",
		Damage = 8,
		WindUp = 1.3,
		Recovery = 0.8,
		Cooldown = 7,
		Range = 20,
		Length = 20,
		Width = 4,
		Speed = 45,
		Cloud = { Radius = 4, Life = 8, Dps = 1.5 },
		Impact = "Venom",
		Cue = "SpiderSpit",
		WarnCue = "BossWarn",
	},
	KingBurrow = {
		Id = "KingBurrow",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0,
		Recovery = 0.5,
		Cooldown = 0,
		Range = math.huge,
		Summon = { Mob = "Scorpion", Count = 2, Level = 16 },
		Cue = "SpiderAggro",
	},
	-- Cabecilla Rashid (historia 2): látigo largo y silbido que llama bandidos.
	RashidLash = {
		Id = "RashidLash",
		Kind = "Swing",
		Damage = 10,
		WindUp = 1,
		Recovery = 0.9,
		Cooldown = 3,
		Range = 12,
		Length = 12,
		Width = 3,
		Impact = "Melee",
		Cue = "ForemanClub",
	},
	RashidSlash = {
		Id = "RashidSlash",
		Kind = "Melee",
		Damage = 9,
		WindUp = 0.3,
		Recovery = 0.9,
		Cooldown = 3,
		Range = 6,
		Impact = "Melee",
		Cue = "GoblinClub",
	},
	RashidWhistle = {
		Id = "RashidWhistle",
		Kind = "Summon",
		Damage = 0,
		WindUp = 0.8,
		Recovery = 0.8,
		Cooldown = 25,
		Range = math.huge,
		Summon = { Mob = "Bandit", Count = 2, Level = 15 },
		Cue = "GoblinAggro",
	},
	-- Cabecilla del Tambor (evento): planta el tambor de guerra.
	PlantDrum = {
		Id = "PlantDrum",
		Kind = "Summon",
		Damage = 0,
		WindUp = 1.2,
		Recovery = 0.6,
		Cooldown = 25,
		Range = 40,
		Summon = { Mob = "WarDrum", Count = 1, MatchLevel = true },
		Cue = "PlantBanner",
	},
	-- Centurión Vendado (encargo 12): la momia con nombre, de puñetazo más rápido.
	CenturionPunch = {
		Id = "CenturionPunch",
		Kind = "Melee",
		Damage = 9,
		WindUp = 0.3,
		Recovery = 1,
		Cooldown = 3,
		Range = 5,
		Impact = "Heavy",
		Cue = "GuardianPunch",
	},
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
		-- Corta: espera en su punta del barco a que el jugador vaya a buscarlo.
		AggroRange = 12,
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
		Body = "Goblin",
		Family = "Goblin",
		Template = "Normal",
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
		Passives = { "Flee" },
	},
	VenomSpider = {
		Id = "VenomSpider",
		Level = 2,
		XP = 23,
		Body = "Spider",
		Template = "Weak",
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
		Body = "Wolf",
		Template = "Normal",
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
		Neutral = true,
		Passives = { "Pack" },
	},

	-- Chamán Goblin (fichas/mobs/chaman-goblin.md): se queda atrás curando.
	GoblinShaman = {
		Id = "GoblinShaman",
		Level = 8,
		XP = 47,
		Body = "GoblinShaman",
		Family = "Goblin",
		Template = "Weak",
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
		Attacks = { "ShamanTotem", "ShamanFireRain", "ShamanThorn", "ShamanStaff", "ShamanBolt" },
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
		Body = "Golem",
		Surface = "Stone",
		Template = "Tough",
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
		Neutral = true,
		Passives = { "Tough" },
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
		HardDamage = 3,
		AggroCue = "GrunonAggro",
		DeathCue = "GrunonDeath",
		Attacks = { "GrunonTraps", "GrunonHarpoon", "GrunonKnife" },
		Phases = {
			{ Below = 1, Attacks = { "GrunonTraps", "GrunonHarpoon", "GrunonKnife" }, HardAttacks = { "GrunonPrey" } },
			{
				Below = 0.5,
				Attacks = { "GrunonRing", "GrunonTraps", "GrunonHarpoon", "GrunonKnife" },
				HardAttacks = { "GrunonPrey" },
				HardCooldown = 0.75,
				OnEnter = "GrunonWhistle",
				Pause = 1.5,
				Cue = "GrunonWhistle",
			},
		},
	},
	BroodMother = {
		Id = "BroodMother",
		Level = 9,
		XP = 200,
		Body = "BroodMother",
		MaxHealth = 3600,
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
		HardDamage = 3,
		AggroCue = "BroodAggro",
		DeathCue = "BroodDeath",
		Attacks = { "BroodSpit", "BroodCall", "BroodWeb" },
		Phases = {
			{ Below = 1, Attacks = { "BroodSpit", "BroodCall", "BroodWeb" }, HardAttacks = { "BroodFang" } },
			{
				Below = 0.4,
				Attacks = { "BroodRain", "BroodSpit", "BroodCall", "BroodWeb", "BroodFall" },
				HardAttacks = { "BroodFang" },
				CooldownMultiplier = 0.8,
				HardCooldown = 0.65,
				OnEnter = "BroodFall",
				Pause = 6,
				Cue = "BroodClimb",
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
		DeathCue = "EggSacBreak",
		Attacks = { "SacHatch" },
	},
	-- Raíz viva (escudo de Krag en la fase 2): 350 de vida, quieta, no da XP.
	LivingRoot = {
		Id = "LivingRoot",
		Level = 10,
		XP = 0,
		Body = "RootPillar",
		MaxHealth = 200,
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
		MaxHealth = 4000,
		HitRadius = 3.5,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 90,
		RespawnTime = 600,
		Boss = true,
		HardDamage = 1.7,
		AggroCue = "KragAggro",
		DeathCue = "KragDeath",
		Attacks = { "KragRoots", "KragScepter" },
		Phases = {
			{ Below = 1, Attacks = { "KragRoots", "KragScepter" }, HardAttacks = { "KragCrush", "KragJab" } },
			{
				Below = 0.7,
				Attacks = { "KragCourtRaiders", "KragCourtShaman", "KragWaves", "KragScepter" },
				HardAttacks = { "KragJab" },
				OnEnter = "KragCourtRaiders",
				Pause = 1.5,
				Cue = "KragRootShield",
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
				HardAttacks = { "KragCrush", "KragJab" },
				CooldownMultiplier = 0.75,
				HardCooldown = 0.6,
				SpeedMultiplier = 1.1,
				Pause = 2,
				Cue = "KragHeartbeat",
			},
		},
	},
	-- Colmillo Gris (fichas/mobs/colmillo-gris.md): élite del Bosque Profundo,
	-- cada 10 min en su guarida.
	GreyFang = {
		Id = "GreyFang",
		Level = 7,
		XP = 300,
		Elite = true,
		Body = "GreyFang",
		Template = "Elite",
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
		Body = "GoblinForeman",
		Family = "Goblin",
		Template = "Elite",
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
		Passives = { "Enrage" },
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
		AggroCue = "BannerAggro",
		DeathCue = "GoblinDeath",
		Attacks = { "PlantBanner", "ForemanClub" },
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

	-- Arenas Rojas (fichas/zonas/arenas-rojas.md): nivel base, vida y XP de cada
	-- ficha. Los escorpiones y escarabajos salen enterrados en la ficha; en caja
	-- gris están a la vista.
	Scorpion = {
		Id = "Scorpion",
		Level = 10,
		XP = 55,
		Body = "Scorpion",
		Template = "Normal",
		HitRadius = 1.6,
		WalkSpeed = 13,
		PatrolSpeed = 6,
		PatrolRadius = 8,
		AggroRange = 20,
		LinkRange = 14,
		LeashRange = 50,
		RespawnTime = 30,
		AggroCue = "ScorpionAggro",
		DeathCue = "ScorpionDeath",
		Attacks = { "ScorpionSting", "ScorpionClaw" },
		Neutral = true,
	},
	Bandit = {
		Id = "Bandit",
		Level = 10,
		XP = 55,
		Body = "Bandit",
		Family = "Bandit",
		Template = "Normal",
		HitRadius = 1.5,
		WalkSpeed = 13,
		PatrolSpeed = 6,
		PatrolRadius = 10,
		AggroRange = 22,
		LinkRange = 16,
		LeashRange = 50,
		RespawnTime = 30,
		AggroCue = "BanditAggro",
		DeathCue = "BanditDeath",
		Attacks = { "BanditKnife", "BanditSlash" },
		Passives = { "Flee" },
	},
	BanditArcher = {
		Id = "BanditArcher",
		Level = 14,
		XP = 71,
		Body = "BanditArcher",
		Family = "Bandit",
		Template = "Normal",
		HitRadius = 1.5,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 16,
		LeashRange = 55,
		KeepDistance = 18,
		RespawnTime = 30,
		AggroCue = "BanditAggro",
		DeathCue = "BanditDeath",
		Attacks = { "ArcherHeavy", "ArcherBolt" },
	},
	Beetle = {
		Id = "Beetle",
		Level = 11,
		XP = 59,
		Body = "Scarab",
		Template = "Normal",
		HitRadius = 1.6,
		WalkSpeed = 12,
		PatrolSpeed = 5,
		PatrolRadius = 6,
		AggroRange = 18,
		LinkRange = 12,
		LeashRange = 45,
		RespawnTime = 30,
		AggroCue = "BeetleAggro",
		DeathCue = "BeetleDeath",
		Attacks = { "BeetleCharge", "BeetleBite" },
		Neutral = true,
		Passives = { "Pack" },
	},
	Mummy = {
		Id = "Mummy",
		Level = 16,
		XP = 79,
		Body = "Mummy",
		Family = "Mummy",
		Template = "Tough",
		HitRadius = 1.8,
		WalkSpeed = 10,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 20,
		LinkRange = 16,
		LeashRange = 45,
		RespawnTime = 45,
		AggroCue = "MummyAggro",
		DeathCue = "MummyDeath",
		Attacks = { "MummyClap", "MummyPunch" },
	},
	MummyPriest = {
		Id = "MummyPriest",
		Level = 18,
		XP = 87,
		Body = "AnkhamonPriest",
		Family = "Mummy",
		Template = "Tough",
		HitRadius = 1.5,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 22,
		LinkRange = 14,
		LeashRange = 45,
		KeepDistance = 14,
		RespawnTime = 45,
		AggroCue = "MummyAggro",
		DeathCue = "MummyDeath",
		Attacks = { "PriestLight", "PriestShield", "PriestBolt" },
	},
	SandGuard = {
		Id = "SandGuard",
		Level = 19,
		XP = 91,
		Body = "SandGuard",
		Surface = "Stone",
		Template = "Elite",
		HitRadius = 2.5,
		WalkSpeed = 9,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 14,
		LinkRange = 12,
		LeashRange = 40,
		RespawnTime = 60,
		AggroCue = "GuardianWake",
		DeathCue = "GuardianDeath",
		Attacks = { "SandBash", "SandLance" },
		Phases = {
			{ Below = 1, Attacks = { "SandBash", "SandLance" } },
			{ Below = 0.5, Attacks = { "SandBash", "SandLance" }, OnEnter = "SandCloak" },
		},
	},
	-- Tumba del Faraón Olvidado: los tres jefes y sus ayudantes.
	SandGuardian = {
		Id = "SandGuardian",
		Level = 19,
		XP = 320,
		Body = "SandGuardian",
		Surface = "Stone",
		MaxHealth = 4000,
		HitRadius = 3.6,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 80,
		KeepDistance = 0,
		RespawnTime = 600,
		Boss = true,
		HardDamage = 1.8,
		AggroCue = "GuardianWake",
		DeathCue = "GuardianDeath",
		Attacks = { "GuardianSpear", "GuardianStomp", "GuardianShield" },
		Phases = {
			{
				Below = 1,
				Attacks = { "GuardianSpear", "GuardianStomp", "GuardianShield" },
				HardAttacks = { "GuardianThrust" },
			},
			{
				Below = 0.5,
				Attacks = { "GuardianSpear", "GuardianStomp", "GuardianShieldFast", "GuardianWhirl", "GuardianRain" },
				HardAttacks = { "GuardianThrust" },
				SpeedMultiplier = 13 / 12,
				HardCooldown = 0.7,
				Pause = 1.5,
				Cue = "GuardianQuake",
			},
		},
	},
	MummyPriestess = {
		Id = "MummyPriestess",
		Level = 19,
		XP = 480,
		Body = "MummyPriestess",
		Family = "Mummy",
		MaxHealth = 2500,
		HitRadius = 2.2,
		WalkSpeed = 11,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 30,
		LinkRange = 0,
		LeashRange = 80,
		KeepDistance = 12,
		RespawnTime = 600,
		Boss = true,
		HardDamage = 2.2,
		AggroCue = "MummyAggro",
		DeathCue = "MummyDeath",
		Attacks = { "AnkhBolt", "AnkhBinding", "AnkhLight", "AnkhCourt" },
		Phases = {
			{
				Below = 1,
				Attacks = { "AnkhBolt", "AnkhBinding", "AnkhLight", "AnkhCourt" },
				HardAttacks = { "AnkhSpark", "AnkhHalo" },
			},
			{
				Below = 0.4,
				Attacks = { "AnkhBolt", "AnkhBinding", "AnkhLightFast", "AnkhCourt", "AnkhPlague" },
				HardAttacks = { "AnkhSpark", "AnkhHalo" },
				CooldownMultiplier = 0.8,
				HardCooldown = 0.65,
				Pause = 1.5,
				Cue = "ShamanAggro",
			},
		},
	},
	Pharaoh = {
		Id = "Pharaoh",
		Level = 20,
		XP = 800,
		Body = "Pharaoh",
		MaxHealth = 4000,
		HitRadius = 3.2,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 40,
		LinkRange = 0,
		LeashRange = 90,
		RespawnTime = 600,
		Boss = true,
		HardDamage = 1.8,
		AggroCue = "PharaohRoar",
		DeathCue = "PharaohDeath",
		Attacks = { "PharaohScepter", "PharaohFlail", "PharaohOrbs" },
		Phases = {
			{
				Below = 1,
				Attacks = { "PharaohScepter", "PharaohFlail", "PharaohOrbs" },
				HardAttacks = { "PharaohSentence", "PharaohCrook" },
			},
			{
				Below = 0.65,
				Attacks = { "PharaohScepter", "PharaohOrbs" },
				HardAttacks = { "PharaohCrook" },
				Pause = 3,
				Cue = "PharaohRoar",
				Absorb = { Percent = 0.1, Duration = 40, Target = "Self", Stun = 5, Vulnerable = 1.4, Heal = 0.1 },
				Healers = {
					Mob = "MummyPriest",
					Level = 20,
					Heal = 0.0025,
					Solo = 1,
					Shield = 0.25,
					Offsets = { Vector3.new(-14, 0, 8), Vector3.new(14, 0, 8) },
				},
			},
			{
				Below = 0.35,
				Attacks = { "PharaohScepter", "PharaohFlail", "PharaohWall", "PharaohCurse" },
				HardAttacks = { "PharaohSentence", "PharaohCrook" },
				CooldownMultiplier = 0.75,
				HardCooldown = 0.6,
				Pause = 3,
				Cue = "PharaohRoar",
				Healers = {
					Mob = "StoneAnkh",
					Level = 20,
					Heal = 0.0025,
					Solo = 1,
					Offsets = { Vector3.new(-26, 0, 12), Vector3.new(26, 0, 12) },
				},
			},
		},
	},
	StoneAnkh = {
		Id = "StoneAnkh",
		Level = 20,
		XP = 0,
		Body = "StoneAnkh",
		Surface = "Stone",
		MaxHealth = 300,
		HitRadius = 1.8,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 200,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		AggroCue = "ShamanTotem",
		DeathCue = "TotemBreak",
		Attacks = {},
	},
	Canope = {
		Id = "Canope",
		Level = 18,
		XP = 0,
		Body = "Canope",
		Surface = "Stone",
		MaxHealth = 300,
		HitRadius = 1.6,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 40,
		LinkRange = 40,
		LeashRange = 1000,
		RespawnTime = 0,
		AggroCue = "SpiderAggro",
		DeathCue = "CanopeBreak",
		Attacks = { "CanopeHatch" },
		SpawnShield = { Percent = 1, Duration = math.huge, Target = "Self" },
	},
	-- Escorpión Rey (fichas/mobs/escorpion-rey.md): élite del Mar de Dunas.
	ScorpionKing = {
		Id = "ScorpionKing",
		Level = 16,
		XP = 300,
		Elite = true,
		Body = "ScorpionKing",
		Template = "Elite",
		HitRadius = 3.2,
		WalkSpeed = 14,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 24,
		LinkRange = 0,
		LeashRange = 70,
		RespawnTime = 600,
		AggroCue = "ScorpionKingRoar",
		DeathCue = "ScorpionKingDeath",
		Attacks = { "KingSting", "KingClaws" },
		Phases = {
			{ Below = 1, Attacks = { "KingSting", "KingClaws" } },
			{
				Below = 0.5,
				Attacks = { "KingSting", "KingClaws" },
				OnEnter = "KingBurrow",
				Pause = 2,
				Relocate = 22,
				Cue = "FangHowl",
			},
			{
				Below = 0.25,
				Attacks = { "KingSting", "KingClaws" },
				OnEnter = "KingBurrow",
				Pause = 2,
				Relocate = 22,
				Cue = "FangHowl",
			},
		},
	},
	-- Cabecilla Rashid (historia 2): el Bandido con plantilla de élite, nivel 15.
	BanditChief = {
		Id = "BanditChief",
		Level = 15,
		XP = 200,
		Body = "BanditChief",
		Family = "Bandit",
		Boss = true,
		Template = "Elite",
		HitRadius = 1.9,
		WalkSpeed = 13,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 24,
		LinkRange = 0,
		LeashRange = 60,
		RespawnTime = 120,
		AggroCue = "BanditAggro",
		DeathCue = "BanditDeath",
		Attacks = { "RashidWhistle", "RashidLash", "RashidSlash" },
	},
	-- Cabecilla del Tambor (evento): Bandido de élite que planta el tambor.
	BanditDrummer = {
		Id = "BanditDrummer",
		Level = 13,
		XP = 0,
		Body = "BanditDrummer",
		Family = "Bandit",
		MaxHealth = 1500,
		HitRadius = 1.9,
		WalkSpeed = 13,
		PatrolSpeed = 6,
		PatrolRadius = 6,
		AggroRange = 22,
		LinkRange = 16,
		LeashRange = 60,
		RespawnTime = 0,
		AggroCue = "BanditDrummerAggro",
		DeathCue = "BanditDeath",
		Attacks = { "PlantDrum", "BanditSlash" },
	},
	-- Tambor de guerra: +20% de daño a los bandidos cerca hasta que lo rompen.
	WarDrum = {
		Id = "WarDrum",
		Level = 13,
		XP = 0,
		Body = "Drum",
		Surface = "Wood",
		MaxHealth = 150,
		HitRadius = 1.2,
		WalkSpeed = 0,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 0,
		LinkRange = 0,
		LeashRange = 1000,
		RespawnTime = 0,
		Aura = { Radius = 14, Heal = 0, Boost = 0.2, Family = "Bandit" },
		AggroCue = "TotemHum",
		DeathCue = "TotemBreak",
		Attacks = {},
	},
	-- Centurión Vendado (encargo 12): la Momia con nombre y plantilla de élite.
	Centurion = {
		Id = "Centurion",
		Level = 18,
		XP = 150,
		Body = "Centurion",
		Family = "Mummy",
		Template = "Elite",
		HitRadius = 2.2,
		WalkSpeed = 10,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 20,
		LinkRange = 12,
		LeashRange = 45,
		RespawnTime = 120,
		AggroCue = "GuardianWake",
		DeathCue = "GuardianDeath",
		Attacks = { "MummyClap", "CenturionPunch" },
	},
	ClearingOgre = {
		Id = "ClearingOgre",
		Level = 5,
		XP = 150,
		-- Jefe: siempre suelta algo, mejor y más armas y pecheras.
		Loot = {
			Chance = 1,
			Rarities = { Rare = 70, Epic = 30 },
			Slots = { MainHand = 3, OffHand = 1, Chest = 3, Helmet = 2, Shoulders = 2, Amulet = 1 },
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
		MaxHealth = 13400,
		HitRadius = 3.5,
		WalkSpeed = 12,
		PatrolSpeed = 0,
		PatrolRadius = 0,
		AggroRange = 20,
		LinkRange = 0,
		LeashRange = 38,
		RespawnTime = 45,
		Boss = true,
		DamageScale = 4,
		AggroCue = "OgreAggro",
		DeathCue = "OgreDeath",
		Attacks = { "OgreStomp", "OgreSmash", "OgreFist" },
		Phases = {
			{ Below = 1, Attacks = { "OgreStomp", "OgreSmash", "OgreFist" } },
			{
				Below = 0.5,
				Attacks = { "OgreRocks", "OgreStomp", "OgreSmash", "OgreFist" },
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
	local summon = attack.Summon
	assert(summon == nil or summon.Kin or Mobs[summon.Mob :: string], `{id}: llama a un mob desconocido`)
	table.freeze(attack)
end
-- Vida de nivel 1 y multiplicador de daño de un mob (su plantilla o lo suyo).
local function baseHealth(def: MobDef): number
	return if def.Template then Templates[def.Template].Health else def.MaxHealth :: number
end

local function baseDamage(def: MobDef): number
	return (if def.Template then Templates[def.Template].Damage else 1) * (def.DamageScale or 1)
end

-- Avisos de los jefes en difícil (PLAN.md, "Daño de los jefes"): un 35% más
-- cortos que en normal y nunca menos de 0,7 s (latencia de Roblox y móvil).
-- Solo los que tienen zona: el golpe básico y lo que sigue al objetivo no
-- se avisan en el suelo.
local HARD_WINDUP = 0.65
local MIN_HARD_WINDUP = 0.7

local function hardWindUp(attack: AttackDef, windUp: number?): number
	local base = windUp or attack.WindUp
	local kind = attack.Kind
	if
		kind == "Melee"
		or kind == "Summon"
		or kind == "Shield"
		or kind == "Channel"
		or attack.Homing
		or attack.FullWindUp
	then
		return base
	end
	return math.min(base, math.max(MIN_HARD_WINDUP, base * HARD_WINDUP))
end

local KNOWN_PASSIVES = { Pack = true, Flee = true, Enrage = true, Tough = true, Venom = true, Burst = true }
for id, attack in Attacks do
	assert(attack.Combo == nil or Attacks[attack.Combo], `{id}: combo desconocido`)
	assert(attack.Aim == nil or attack.Kind ~= "Barrage", `{id}: una lluvia no apunta (Aim)`)
	local swap = attack.HardAs and Attacks[attack.HardAs]
	assert(attack.HardAs == nil or (swap and swap.HardAs == nil), `{id}: HardAs desconocido o encadenado`)
	assert(attack.Kind ~= "Cone" or (attack.Angle and attack.Length), `{id}: cono sin Angle o Length`)
	assert(
		attack.Kind ~= "Stripes" or (attack.Stripes and attack.Width and attack.Length),
		`{id}: franjas sin Stripes, Width o Length`
	)
	assert(attack.Holes == nil or #attack.Holes == (attack.Repeat or 1), `{id}: un hueco por golpe (Holes)`)
end

for id, mob in Mobs do
	assert(mob.Id == id, `Mob {id} con Id distinto`)
	assert((mob.Template == nil) ~= (mob.MaxHealth == nil), `{id}: lleva plantilla o vida propia, no las dos`)
	for _, cueId in { mob.AggroCue, mob.DeathCue } do
		assert(typeof(cueId) == "string", `{id}: falta AggroCue o DeathCue`)
	end
	for _, attackId in mob.Attacks do
		assert(Attacks[attackId], `{id}: ataque desconocido {attackId}`)
	end
	for _, passive in mob.Passives or {} do
		assert(KNOWN_PASSIVES[passive], `{id}: pasiva desconocida {passive}`)
	end
	for _, phase in mob.Phases or {} do
		for _, attackId in phase.Attacks do
			assert(Attacks[attackId], `{id}: ataque desconocido {attackId}`)
		end
		assert(phase.OnEnter == nil or Attacks[phase.OnEnter], `{id}: ataque de fase desconocido`)
		for _, attackId in phase.HardAttacks or {} do
			assert(Attacks[attackId], `{id}: ataque desconocido {attackId}`)
		end
	end
	table.freeze(mob)
end

return table.freeze({
	Mobs = table.freeze(Mobs),
	Attacks = table.freeze(Attacks),
	PassiveRules = table.freeze(PassiveRules),
	Templates = table.freeze(Templates),
	BaseHealth = baseHealth,
	BaseDamage = baseDamage,
	HardWindUp = hardWindUp,
})
