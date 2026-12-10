--!strict
-- Habilidades como datos. Cliente y servidor leen la misma tabla:
-- el cliente para el ritmo de los controles, el servidor para validar.
-- Distancias en studs (1 stud ≈ 0,28 m).
--
-- Fase 0: cada clase tiene su ataque básico, sus 3 activas de clase (las mismas
-- para sus 3 especializaciones) y una definitiva provisoria. Ver PLAN.md, "Clases".

export type BasicHit = {
	Damage: number,
	Recovery: number, -- segundos mínimos hasta el siguiente golpe o disparo
	Cue: string, -- animación, efectos y sonido (Data/Feedback)
}

-- MeleeCombo: golpes al frente en un cono. Ranged: un disparo al objetivo.
export type BasicKind = "MeleeCombo" | "Ranged"

export type BasicAttack = {
	Id: string, -- su nombre sale de la tabla de textos: clave Ability.<Id>
	Kind: BasicKind,
	Range: number, -- alcance desde el borde del objetivo
	ArcDot: number, -- coseno del medio ángulo del cono frontal (0,5 = 120° en total)
	ComboReset: number, -- sin atacar este tiempo, el combo vuelve al golpe 1
	ResourcePerHit: number, -- Energía que genera o Maná que recupera cada acierto
	Speed: number?, -- Ranged: studs por segundo del proyectil (sin valor: instantáneo)
	Impact: string?, -- tipo de impacto que se ve (Data/Feedback.Impacts); "Melee" por defecto
	Hits: { BasicHit },
}

-- Activas: gastan recurso y tienen tiempo de espera propio, más la espera global.
-- Kind decide qué hace; cada tipo usa solo algunos de los campos opcionales.
--   Cleave: daña a todos en el cono frontal.
--   SelfBuff: más daño o crítico por un tiempo, recurso al instante y, con
--     NoCooldowns, activas sin tiempo de espera mientras dura.
--   Charge: corre (o salta, con Jump) hasta un enemigo y lo golpea; con Radius
--     golpea también a los que están alrededor al llegar.
--   Strike: daña a un objetivo (cuerpo a cuerpo o con proyectil); puede
--     salpicar alrededor, dejar daño en el tiempo y curar al que lo lanza.
--   Line: proyectil que avanza recto y atraviesa a todos los que toca.
--   Area: daña (y puede curar aliados) en un círculo, en el objetivo o en uno mismo,
--     una vez o en varios pulsos; con Dot, lo deja en cada enemigo que toca.
--   Heal: cura al que la usa y a los aliados cercanos.
--   Blink: teletransporte hacia adelante.
--   Leap: salto hacia atrás.
--   Shield: escudo que absorbe daño (fracción de la vida máxima) por un tiempo.
--   Wall: muro delante del personaje que daña y quema a quien esté en él, en pulsos.
--   Transform: definitiva que da más daño por un tiempo, puede revivir una vez,
--     agrandar al personaje (Scale) y hacerlo volar un trecho (Flight).
--   Barrage: canalizado que dispara un proyectil al objetivo en cada pulso.
--   Taunt: el enemigo pasa a atacar al que la usa (amenaza más alta que nadie).
--   Guard: el que la usa (y con Radius, sus aliados cercanos) recibe menos daño;
--     con Immune no recibe daño y con TauntRadius provoca a los enemigos cercanos.
--   Heal con Single: cura solo al aliado más herido a menos de Radius (o a uno mismo).
--   Summon: llama al compañero `Pet` (la bestia del Ranger por defecto; los
--     demonios del Brujo), que lo sigue y ataca a lo que él ataca (`Damage` por
--     ataque cada `Interval` s; con Radius, a todos alrededor del objetivo). Con
--     Duration se va a los tantos segundos (Demonio colosal).
--   Command: la bestia salta al objetivo y lo golpea (necesita la bestia viva).
--   Trap: trampa lanzada a los pies del objetivo; se arma tras `Delay` s y estalla
--     cuando un enemigo pisa `TriggerRadius`, dañando a todos en `Radius`.
--   Barrage sin Channel: los proyectiles salen igual aunque el que la usa se mueva
--     o use otra habilidad (Ráfaga).
--   Heal con Ticks: cura en el tiempo (`Heal` en cada pulso; Renovar), una por
--     aliado y por jugador: otra la renueva.
--   Shield con Single: escudo al aliado más herido a menos de Radius (Escudo de luz).
export type ActiveKind =
	"Cleave"
	| "SelfBuff"
	| "Charge"
	| "Strike"
	| "Line"
	| "Area"
	| "Heal"
	| "Blink"
	| "Leap"
	| "Shield"
	| "Wall"
	| "Transform"
	| "Barrage"
	| "Taunt"
	| "Guard"
	| "Summon"
	| "Command"
	| "Trap"

-- Daño en el tiempo: `Damage` en cada pulso, `Ticks` pulsos cada `Interval` s.
-- Burn: es una quemadura (el enemigo queda "ardiendo" para las pasivas de Fuego).
-- Poison: es veneno (el enemigo queda "envenenado" para las pasivas del Trampero);
-- como la quemadura, uno por enemigo y por jugador: otro lo renueva.
-- Shadow: es el Dolor sombrío del Sacerdote de Sombra (para sus pasivas), con
-- la misma regla de uno por enemigo y por jugador.
-- Curse: es una maldición del Brujo ("Corruption" o "Weakness", server/Combat/Curses),
-- una de cada por enemigo y por jugador; sus pulsos usan los bonos de daño.
export type DotDef = {
	Damage: number,
	Ticks: number,
	Interval: number,
	Burn: boolean?,
	Poison: boolean?,
	Shadow: boolean?,
	Curse: string?,
}

-- Suelo que arde: daña a quien esté dentro, en pulsos, y lo deja ardiendo.
export type GroundDef = { Radius: number, Damage: number, Ticks: number, Interval: number, Cue: string }

-- Frío sobre el enemigo (Mage de Escarcha, server/Combat/Status): lo ralentiza
-- `Amount` (0,3 = 30% más lento) durante `Duration` s.
export type ChillDef = { Amount: number, Duration: number }

-- Debilidad sobre el enemigo (Maldición de debilidad, server/Combat/Status):
-- hace `Amount` menos daño (0,2 = 20% menos) durante `Duration` s.
export type WeakenDef = { Amount: number, Duration: number }

-- Lo que cambia en el rango 5 (PLAN.md, "Puntos"): campos que reemplazan a los
-- de la habilidad. Solo los que usa cada tipo.
export type Rank5Def = {
	Ticks: number?, -- Area: un pulso más (Lluvia de meteoros: 4 meteoros) · Barrage: más proyectiles
	Interval: number?, -- Barrage: más seguidos para que entren en el canalizado
	CastTime: number?, -- carga más corta
	Duration: number?, -- Wall: dura más · Shield: dura más
	Absorb: number?, -- Shield: absorbe más
	Width: number?, -- Line: más ancha
	Distance: number?, -- Blink/Leap: más lejos
	Ground: GroundDef?, -- Strike: deja el suelo ardiendo
	Radius: number?, -- Area: más grande · Strike: salpica alrededor
	SplashDamage: number?, -- Strike: daño de la salpicadura
	Freeze: number?, -- Area: congela más tiempo
	Dot: DotDef?, -- Strike: deja daño en el tiempo (Golpe mortal: sangrado)
	Drain: number?, -- Strike: cura más
	ExecuteBelow: number?, -- Strike: umbral de vida más alto para el daño extra
	Root: number?, -- Strike: enreda más tiempo
	Weaken: WeakenDef?, -- Strike/Area: debilita más
}

export type ActiveDef = {
	Id: string, -- su nombre sale de la tabla de textos: clave Ability.<Id>
	Kind: ActiveKind,
	Cost: number, -- recurso de la clase (Energía o Maná)
	Cooldown: number,
	Cue: string, -- animación, efectos y sonido (Data/Feedback)
	-- Imagen del botón ("rbxassetid://…"); sin ícono, el botón muestra el nombre.
	-- PLAN.md, "Íconos de habilidades". Las imágenes están en assets/icons.
	Icon: string?,
	Impact: string?, -- tipo de impacto que se ve (Data/Feedback.Impacts)
	Damage: number?,
	Range: number?,
	ArcDot: number?,
	Duration: number?, -- SelfBuff: segundos que dura · Leap: segundos en el aire
	DamageBonus: number?, -- SelfBuff: 0,2 = +20% de daño
	EnergyGain: number?, -- SelfBuff: recurso que da al usarla
	Speed: number?, -- Charge: studs/s del personaje · Strike/Line: del proyectil
	Delay: number?, -- segundos desde que se usa hasta que sale el golpe o el proyectil
	Radius: number?, -- Area: radio · Strike: radio de salpicadura · Heal: alcance a aliados
	SplashDamage: number?, -- Strike: daño a los demás dentro de Radius
	Width: number?, -- Line: ancho a cada lado
	Ticks: number?, -- Area: cantidad de pulsos (1 por defecto)
	Interval: number?, -- Area: segundos entre pulsos · Summon: entre mordidas · Barrage: entre proyectiles
	AtSelf: boolean?, -- Area: centrada en uno mismo en vez del objetivo
	Dot: DotDef?, -- Strike: daño en el tiempo tras el golpe
	Drain: number?, -- Strike/Area/Transform: fracción del daño que cura al que la lanza
	Heal: number?, -- Heal/Area: fracción de la vida máxima que cura
	Distance: number?, -- Blink/Leap: studs que recorre
	-- Hechizos con carga (PLAN.md, "Hechizos con carga"): sale al terminar la carga.
	CastTime: number?, -- segundos de carga; sin valor, instantánea
	CastCue: string?, -- señal mientras carga (brillo que ven todos)
	CastMove: number?, -- velocidad al cargar, fracción de la normal (CAST_MOVE por defecto)
	-- Se lanza quieto: el personaje se frena y moverse corta la carga o el
	-- canalizado (los hechizos más grandes).
	Rooted: boolean?,
	Absorb: number?, -- Shield: fracción de la vida máxima que absorbe
	Length: number?, -- Wall: largo del muro
	Forward: number?, -- Wall: distancia del personaje al muro
	Revive: number?, -- Transform: vida con que revive (fracción), una vez por combate
	Ground: GroundDef?, -- Strike: suelo que arde donde explota
	Chill: ChillDef?, -- Strike/Area: ralentiza a quien golpea
	Freeze: number?, -- Area: segundos que congela a quien golpea
	-- Canalizado (PLAN.md, "Hechizos con carga"): se cobra al empezar y los
	-- `Ticks` pulsos salen mientras dura; esquivar o cancelar corta lo que falta.
	Channel: number?,
	-- Cargas arcanas (Mage Arcano, ver ARCANE_CHARGES): la habilidad suma
	-- cargas o las gasta; las dos pegan más con cada carga.
	ChargeGain: number?,
	ChargeConsume: boolean?,
	PulseCue: string?, -- Barrage: señal de cada proyectil
	Pull: number?, -- Area: studs que acerca al centro a cada enemigo por pulso (no a jefes)
	-- Warrior (PLAN.md, "Warrior: sus 3 ramas").
	Threat: number?, -- multiplica la amenaza de su daño (Golpe de escudo)
	ExecuteBelow: number?, -- Strike: bajo esta fracción de vida del objetivo pega más
	ExecuteBonus: number?, -- Strike: daño extra bajo ExecuteBelow (1,5 = +150%)
	CritBonus: number?, -- SelfBuff: crítico extra mientras dura (0,25 = +25%)
	NoCooldowns: boolean?, -- SelfBuff: las activas no tienen espera mientras dura
	Jump: boolean?, -- Charge: salta en vez de correr
	Scale: number?, -- Transform: tamaño del personaje mientras dura
	-- Transform: vuelo corto hacia adelante al activarla (Fénix): `Flight`
	-- studs en `FlightTime` s, en arco.
	Flight: number?,
	FlightTime: number?,
	Reduction: number?, -- Guard: fracción menos de daño recibido (0,4 = 40% menos)
	-- Paladín (PLAN.md, "Paladín: sus 3 ramas").
	Single: boolean?, -- Heal: cura al aliado más herido a menos de Radius en vez de a todos
	HealShare: number?, -- SelfBuff/Strike/Barrage: fracción del daño hecho que cura al aliado más herido (Faro de luz, Penitencia)
	Immune: boolean?, -- Guard: no recibe daño mientras dura (Defensor divino)
	TauntRadius: number?, -- Guard: provoca a los enemigos a menos de este radio
	-- Ranger (PLAN.md, "Ranger: sus 3 ramas").
	BasicHaste: number?, -- SelfBuff: ataque básico más rápido mientras dura (0,3 = 30%)
	PetBonus: number?, -- SelfBuff: daño extra de la bestia mientras dura (Furia salvaje)
	TriggerRadius: number?, -- Trap: distancia a la que un enemigo la hace estallar
	Root: number?, -- Strike: segundos que el enemigo queda enredado (no camina, sí ataca)
	-- Sacerdote (PLAN.md, "Sacerdote: sus 3 ramas"). HealShare también vale en
	-- Strike y Barrage: cada golpe cura al aliado más herido esa fracción del daño.
	HealRadius: number?, -- Area: alcance de su curación alrededor del que la usa (Radius si no hay)
	-- Brujo (PLAN.md, "Brujo: sus 3 ramas").
	Weaken: WeakenDef?, -- Strike/Area: el enemigo golpeado hace menos daño
	Pet: string?, -- Summon: qué compañero llama (server/Combat/Pets: "Imp", "Guardian", "Colossus")
	-- Interrumpe (al estilo WoW): corta el hechizo con barra o la curación
	-- canalizada del enemigo que golpea (MobService.Interrupt). Una por clase.
	Interrupt: boolean?,
	NeedsShield: boolean?, -- solo con un escudo puesto (PLAN.md, "Armas")
	Rank5: Rank5Def?, -- efecto extra en el rango 5
}

local Abilities: { [string]: BasicAttack } = {
	WarriorCombo = {
		Id = "WarriorCombo",
		Kind = "MeleeCombo",
		Range = 7,
		ArcDot = 0.5,
		ComboReset = 1.2,
		ResourcePerHit = 5,
		-- Antes 12, 12 y 22 con 8 de Energía: medido en el muñeco, solo el kit de
		-- clase ya mataba casi tan rápido como un Mage completo (Fase 2). Con 6, 6
		-- y 12 pegaba menos que los de distancia con mucho más riesgo (4 dic 2026).
		Hits = {
			{ Damage = 8, Recovery = 0.45, Cue = "WarriorCombo1" },
			{ Damage = 8, Recovery = 0.45, Cue = "WarriorCombo2" },
			{ Damage = 16, Recovery = 0.75, Cue = "WarriorCombo3" },
		},
	},
	-- Warrior con mandoble o hacha grande: más lento y más fuerte, con el mismo daño y la misma
	-- Energía por segundo que el combo de una mano.
	WarriorGreatCombo = {
		Id = "WarriorGreatCombo",
		Kind = "MeleeCombo",
		Range = 7,
		ArcDot = 0.5,
		ComboReset = 1.6,
		ResourcePerHit = 7,
		Hits = {
			{ Damage = 11.5, Recovery = 0.65, Cue = "WarriorGreat1" },
			{ Damage = 11.5, Recovery = 0.65, Cue = "WarriorGreat2" },
			{ Damage = 22.5, Recovery = 1.05, Cue = "WarriorGreat3" },
		},
	},
	-- Warrior con dos armas: cuatro golpes rápidos, el último con las dos, con el
	-- mismo daño y la misma Energía por segundo que el combo de una mano.
	WarriorDualCombo = {
		Id = "WarriorDualCombo",
		Kind = "MeleeCombo",
		Range = 7,
		ArcDot = 0.5,
		ComboReset = 1.1,
		ResourcePerHit = 3.4,
		Hits = {
			{ Damage = 5, Recovery = 0.32, Cue = "WarriorDual1" },
			{ Damage = 5, Recovery = 0.32, Cue = "WarriorDual2" },
			{ Damage = 5, Recovery = 0.32, Cue = "WarriorDual3" },
			{ Damage = 14, Recovery = 0.54, Cue = "WarriorDual4" },
		},
	},
	-- Paladín: dos golpes de maza; el segundo, más lento, pega más.
	PaladinCombo = {
		Id = "PaladinCombo",
		Kind = "MeleeCombo",
		Range = 7,
		ArcDot = 0.5,
		ComboReset = 1.3,
		ResourcePerHit = 10,
		Impact = "Holy",
		-- Antes 15 y 24 con 10 de Energía: medido en el muñeco, el kit de clase
		-- mataba el doble de rápido que el del Warrior (Fase 2).
		Hits = {
			{ Damage = 8, Recovery = 0.55, Cue = "PaladinCombo1" },
			{ Damage = 12, Recovery = 0.8, Cue = "PaladinCombo2" },
		},
	},
	-- Paladín con martillo de dos manos: más lento y más fuerte, con el mismo daño
	-- y la misma Energía por segundo que la maza.
	PaladinHammerCombo = {
		Id = "PaladinHammerCombo",
		Kind = "MeleeCombo",
		Range = 7,
		ArcDot = 0.5,
		ComboReset = 1.7,
		ResourcePerHit = 14.5,
		Impact = "Holy",
		Hits = {
			{ Damage = 11.5, Recovery = 0.8, Cue = "PaladinHammer1" },
			{ Damage = 17.5, Recovery = 1.15, Cue = "PaladinHammer2" },
		},
	},
	-- Los básicos a distancia pegan por segundo algo más de la mitad que el combo
	-- del Warrior: es el precio de pegar de lejos.
	RangerShot = {
		Id = "RangerShot",
		Kind = "Ranged",
		Range = 40,
		ArcDot = 0.8,
		ComboReset = 1,
		-- Antes 11 de daño y 8 de Energía: medido en el muñeco, pegaba y cargaba
		-- mucho más que el combo del Warrior o el disparo del Mage (Fase 2).
		ResourcePerHit = 6,
		Speed = 140,
		Impact = "Arrow",
		Hits = { { Damage = 5.5, Recovery = 0.5, Cue = "RangerShot" } },
	},
	-- Ranger con ballesta: más lento y más fuerte, con el mismo daño y la misma
	-- Energía por segundo que el arco.
	CrossbowShot = {
		Id = "CrossbowShot",
		Kind = "Ranged",
		Range = 40,
		ArcDot = 0.8,
		ComboReset = 1.2,
		ResourcePerHit = 9,
		Speed = 170,
		Impact = "Arrow",
		Hits = { { Damage = 8.25, Recovery = 0.75, Cue = "CrossbowShot" } },
	},
	MagicBolt = {
		Id = "MagicBolt",
		Kind = "Ranged",
		Range = 38,
		ArcDot = 0.8,
		ComboReset = 1,
		ResourcePerHit = 3,
		Speed = 90,
		Impact = "Arcane",
		Hits = { { Damage = 6.5, Recovery = 0.6, Cue = "MagicBolt" } },
	},
	LightRay = {
		Id = "LightRay",
		Kind = "Ranged",
		Range = 35,
		ArcDot = 0.8,
		ComboReset = 1,
		ResourcePerHit = 3,
		Impact = "Holy",
		-- Antes 9: medido en el muñeco, el kit de clase solo ya hacía al
		-- Sacerdote más rápido que el resto de su rol (Fase 2).
		Hits = { { Damage = 6, Recovery = 0.6, Cue = "LightRay" } },
	},
	ShadowBolt = {
		Id = "ShadowBolt",
		Kind = "Ranged",
		Range = 38,
		ArcDot = 0.8,
		ComboReset = 1,
		ResourcePerHit = 3,
		Speed = 80,
		Impact = "Shadow",
		Hits = { { Damage = 6.5, Recovery = 0.6, Cue = "ShadowBolt" } },
	},
}

local Actives: { [string]: ActiveDef } = {
	-- Warrior
	Cleave = {
		Id = "Cleave",
		Cue = "Cleave",
		Icon = "rbxassetid://83120447753827",
		Kind = "Cleave",
		Cost = 20,
		Cooldown = 4,
		Damage = 20,
		Range = 8,
		ArcDot = 0, -- 180°: todo lo que está al frente
	},
	BattleShout = {
		Id = "BattleShout",
		Cue = "BattleShout",
		Icon = "rbxassetid://92721561938638",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 20,
		Duration = 8,
		DamageBonus = 0.2,
		EnergyGain = 30,
	},
	Charge = {
		Id = "Charge",
		Interrupt = true,
		Cue = "Charge",
		Icon = "rbxassetid://127130803326420",
		Kind = "Charge",
		Cost = 15,
		Cooldown = 12,
		Damage = 25,
		Range = 25,
		ArcDot = 0.5,
		Speed = 70,
	},

	-- Warrior de Armas: golpes lentos y muy fuertes.
	MortalStrike = {
		Id = "MortalStrike",
		Icon = "rbxassetid://126218039687520",
		Cue = "MortalStrike",
		Kind = "Strike",
		Impact = "Heavy",
		Cost = 30,
		Cooldown = 6,
		Damage = 38,
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.35,
		Rank5 = { Dot = { Damage = 6, Ticks = 6, Interval = 1 } },
	},
	Execute = {
		Id = "Execute",
		Icon = "rbxassetid://138499649410533",
		Cue = "Execute",
		Kind = "Strike",
		Impact = "Heavy",
		Cost = 20,
		Cooldown = 4,
		Damage = 20,
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.3,
		ExecuteBelow = 0.2,
		ExecuteBonus = 1.5,
		Rank5 = { ExecuteBelow = 0.3 },
	},
	-- Avatar de guerra (definitiva de Armas): más grande y con más daño.
	Avatar = {
		Id = "Avatar",
		Icon = "rbxassetid://119162420855816",
		Cue = "Avatar",
		Kind = "Transform",
		Cost = 0,
		Cooldown = 1,
		Duration = 10,
		DamageBonus = 0.3,
		Scale = 1.25,
	},

	-- Warrior de Furia: velocidad, críticos y frenesí.
	Bloodthirst = {
		Id = "Bloodthirst",
		Icon = "rbxassetid://108631759963186",
		Cue = "Bloodthirst",
		Kind = "Strike",
		Cost = 20,
		Cooldown = 4,
		Damage = 34,
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.2,
		Drain = 0.2,
		Rank5 = { Drain = 0.3 },
	},
	Recklessness = {
		Id = "Recklessness",
		Icon = "rbxassetid://76564936368419",
		Cue = "Recklessness",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 45,
		Duration = 10,
		CritBonus = 0.25,
		Rank5 = { Duration = 14 },
	},
	HeroicLeap = {
		Id = "HeroicLeap",
		Icon = "rbxassetid://88385527689562",
		Cue = "HeroicLeap",
		Kind = "Charge",
		Impact = "Heavy",
		Cost = 15,
		Cooldown = 18,
		Damage = 40,
		Range = 30,
		ArcDot = 0.5,
		Speed = 40,
		Radius = 8,
		Jump = true,
		Rank5 = { Radius = 11 },
	},
	-- Masacre (definitiva de Furia): sin esperas y con la Energía llena.
	Massacre = {
		Id = "Massacre",
		Icon = "rbxassetid://87540214171453",
		Cue = "Massacre",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 1,
		Duration = 6,
		DamageBonus = 0.1,
		EnergyGain = 100,
		NoCooldowns = true,
	},

	-- Warrior Guardián (tank): escudo, amenaza y bloqueo.
	ShieldSlam = {
		Id = "ShieldSlam",
		NeedsShield = true,
		Icon = "rbxassetid://74364707471175",
		Cue = "ShieldSlam",
		Kind = "Strike",
		Impact = "Heavy",
		Cost = 15,
		Cooldown = 5,
		Damage = 40,
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.25,
		Threat = 3,
		Rank5 = { Radius = 6, SplashDamage = 20 },
	},
	Taunt = {
		Id = "Taunt",
		Icon = "rbxassetid://108093609562019",
		Cue = "Taunt",
		Kind = "Taunt",
		Cost = 0,
		Cooldown = 8,
		Range = 30,
		ArcDot = 0.5,
		Rank5 = { Radius = 10 },
	},
	ShieldWall = {
		Id = "ShieldWall",
		NeedsShield = true,
		Icon = "rbxassetid://139910025568956",
		Cue = "ShieldWall",
		Kind = "Guard",
		Cost = 0,
		Cooldown = 40,
		Duration = 8,
		Reduction = 0.4,
		Rank5 = { Duration = 12 },
	},
	-- Bastión (definitiva de Guardián): el grupo cercano recibe menos daño.
	Bastion = {
		Id = "Bastion",
		Icon = "rbxassetid://109173547382089",
		Cue = "Bastion",
		Kind = "Guard",
		Cost = 0,
		Cooldown = 1,
		Duration = 8,
		Reduction = 0.3,
		Radius = 25,
	},

	-- Paladín
	HolyStrike = {
		Id = "HolyStrike",
		Interrupt = true,
		Cue = "HolyStrike",
		Icon = "rbxassetid://72535989943506",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 20,
		Cooldown = 5,
		Damage = 25, -- antes 40 (ver PaladinCombo)
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.3,
	},
	Consecration = {
		Id = "Consecration",
		Cue = "Consecration",
		Icon = "rbxassetid://111956222476091",
		Kind = "Area",
		Impact = "Holy",
		Cost = 25,
		Cooldown = 15,
		Damage = 8,
		Radius = 10,
		AtSelf = true,
		Delay = 0.35,
		Ticks = 6,
		Interval = 1,
	},
	HealingLight = {
		Id = "HealingLight",
		Cue = "HealingLight",
		Icon = "rbxassetid://82274935017050",
		Kind = "Heal",
		Cost = 30,
		Cooldown = 18,
		Heal = 0.25,
		Radius = 20,
		Delay = 0.4,
	},

	-- Paladín de Protección (tank): auras, amenaza y algo de curación propia.
	HolyShield = {
		Id = "HolyShield",
		NeedsShield = true,
		Icon = "rbxassetid://87156055032850",
		Cue = "HolyShield",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 20,
		Cooldown = 8,
		Damage = 55,
		Range = 30,
		ArcDot = 0.8,
		Speed = 80,
		Delay = 0.2,
		Threat = 3,
		Rank5 = { Radius = 8, SplashDamage = 20 },
	},
	Judgment = {
		Id = "Judgment",
		Icon = "rbxassetid://100986705248774",
		Cue = "Judgment",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 15,
		Cooldown = 6,
		Damage = 45,
		Range = 30,
		ArcDot = 0.8,
		Delay = 0.25,
		Drain = 0.5,
		Rank5 = { Drain = 0.75 },
	},
	DevotionAura = {
		Id = "DevotionAura",
		Icon = "rbxassetid://127004080338301",
		Cue = "DevotionAura",
		Kind = "Guard",
		Cost = 0,
		Cooldown = 30,
		Duration = 10,
		Reduction = 0.2,
		Radius = 20,
		Rank5 = { Duration = 14 },
	},
	-- Defensor divino (definitiva de Protección): inmune y provoca a todos alrededor.
	DivineDefender = {
		Id = "DivineDefender",
		Icon = "rbxassetid://112497249805290",
		Cue = "DivineDefender",
		Kind = "Guard",
		Cost = 0,
		Cooldown = 1,
		Duration = 4,
		Reduction = 1,
		Immune = true,
		TauntRadius = 20,
	},

	-- Paladín Sagrado (sanador): cura cuerpo a cuerpo.
	HolyLight = {
		Id = "HolyLight",
		Icon = "rbxassetid://106055294530413",
		Cue = "HolyLight",
		CastCue = "HolyLightCharge",
		Kind = "Heal",
		Cost = 20,
		Cooldown = 2,
		Heal = 0.35,
		Radius = 30,
		Single = true,
		CastTime = 1,
		Rank5 = { CastTime = 0.75 },
	},
	BeaconOfLight = {
		Id = "BeaconOfLight",
		Icon = "rbxassetid://122220695442746",
		Cue = "BeaconOfLight",
		Kind = "SelfBuff",
		Cost = 10,
		Cooldown = 20,
		Duration = 15,
		-- El sanador pega para curar: con el Faro pega más fuerte (Fase 2, muñeco).
		DamageBonus = 0.35,
		HealShare = 0.6,
		Rank5 = { Duration = 20 },
	},
	LayOnHands = {
		Id = "LayOnHands",
		Icon = "rbxassetid://129940368538829",
		Cue = "LayOnHands",
		Kind = "Heal",
		Cost = 0,
		Cooldown = 90,
		Heal = 1,
		Radius = 30,
		Single = true,
		Delay = 0.2,
		Rank5 = { Absorb = 0.2 },
	},
	-- Amanecer (definitiva de Sagrado): cura mucho al grupo.
	Dawn = {
		Id = "Dawn",
		Icon = "rbxassetid://130649789466647",
		Cue = "Dawn",
		Kind = "Heal",
		Cost = 0,
		Cooldown = 1,
		Heal = 0.5,
		Radius = 30,
		Delay = 0.3,
	},

	-- Paladín de Castigo (daño): golpes sagrados cuerpo a cuerpo.
	Verdict = {
		Id = "Verdict",
		Icon = "rbxassetid://88309116220967",
		Cue = "Verdict",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 25,
		Cooldown = 4,
		Damage = 50,
		Range = 8,
		ArcDot = 0.5,
		Delay = 0.3,
		Rank5 = { Radius = 6, SplashDamage = 20 },
	},
	DivineStorm = {
		Id = "DivineStorm",
		Icon = "rbxassetid://118523498822574",
		Cue = "DivineStorm",
		Kind = "Area",
		Impact = "Holy",
		Cost = 25,
		Cooldown = 8,
		Damage = 40,
		Radius = 10,
		AtSelf = true,
		Delay = 0.2,
		Drain = 0.2,
		Rank5 = { Radius = 13 },
	},
	HammerOfWrath = {
		Id = "HammerOfWrath",
		Icon = "rbxassetid://76459778158122",
		Cue = "HammerOfWrath",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 15,
		Cooldown = 10,
		Damage = 45,
		Range = 30,
		ArcDot = 0.8,
		Speed = 90,
		Delay = 0.25,
		ExecuteBelow = 0.35,
		ExecuteBonus = 1,
		Rank5 = { ExecuteBelow = 0.5 },
	},
	-- Ira vengadora (definitiva de Castigo): alas, más daño y curación propia.
	AvengingWrath = {
		Id = "AvengingWrath",
		Icon = "rbxassetid://110195363132967",
		Cue = "AvengingWrath",
		Kind = "Transform",
		Cost = 0,
		Cooldown = 1,
		Duration = 12,
		DamageBonus = 0.3,
		Drain = 0.2,
	},

	-- Ranger
	PowerShot = {
		Id = "PowerShot",
		Interrupt = true,
		Cue = "PowerShot",
		Icon = "rbxassetid://79066903599955",
		Kind = "Strike",
		Impact = "Arrow",
		Cost = 25,
		Cooldown = 6,
		Damage = 30, -- antes 45 (ver RangerShot)
		Range = 45,
		ArcDot = 0.8,
		Speed = 170,
		Delay = 0.45,
	},
	ArrowRain = {
		Id = "ArrowRain",
		Cue = "ArrowRain",
		Icon = "rbxassetid://119338109628759",
		Kind = "Area",
		Impact = "Arrow",
		Cost = 30,
		Cooldown = 14,
		Damage = 12,
		Range = 40,
		ArcDot = 0.8,
		Radius = 8,
		Delay = 0.8,
		Ticks = 3,
		Interval = 0.35,
	},
	Disengage = {
		Id = "Disengage",
		Cue = "Disengage",
		Icon = "rbxassetid://84586715026915",
		Kind = "Leap",
		Cost = 10,
		Cooldown = 10,
		Distance = 20,
		Duration = 0.35,
	},

	-- Ranger Tirador: a distancia, mucho crítico.
	AimedShot = {
		Id = "AimedShot",
		Icon = "rbxassetid://123141305545476",
		Cue = "AimedShot",
		CastCue = "AimedShotCharge",
		Kind = "Strike",
		Impact = "Arrow",
		Cost = 25,
		Cooldown = 3,
		Damage = 55,
		Range = 45,
		ArcDot = 0.8,
		Speed = 200,
		Delay = 0.05,
		CastTime = 1,
		Rank5 = { CastTime = 0.75 },
	},
	RapidFire = {
		Id = "RapidFire",
		Icon = "rbxassetid://114749817201983",
		Cue = "RapidFire",
		Kind = "Barrage",
		Impact = "Arrow",
		Cost = 20,
		Cooldown = 10,
		Damage = 12, -- por flecha
		Range = 40,
		ArcDot = 0.8,
		Speed = 160,
		Delay = 0.1,
		Ticks = 6,
		Interval = 0.2,
		PulseCue = "RapidFireArrow",
		Rank5 = { Ticks = 8 },
	},
	Trueshot = {
		Id = "Trueshot",
		Icon = "rbxassetid://95220724778405",
		Cue = "Trueshot",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 45,
		Duration = 10,
		CritBonus = 0.25,
		BasicHaste = 0.3,
		Rank5 = { Duration = 14 },
	},
	-- Tormenta de flechas (definitiva de Tirador): una lluvia enorme que frena.
	ArrowStorm = {
		Id = "ArrowStorm",
		Icon = "rbxassetid://127594246120285",
		Cue = "ArrowStorm",
		Kind = "Area",
		Impact = "Arrow",
		Cost = 0,
		Cooldown = 1,
		Damage = 35,
		Range = 45,
		ArcDot = 0.8,
		Radius = 16,
		Delay = 0.6,
		Ticks = 8,
		Interval = 0.3,
		Chill = { Amount = 0.3, Duration = 1 },
	},

	-- Ranger de Bestias: una bestia que pelea a su lado.
	CallBeast = {
		Id = "CallBeast",
		Icon = "rbxassetid://107360010254312",
		Cue = "CallBeast",
		CastCue = "CallBeastCharge",
		Kind = "Summon",
		Cost = 20,
		Cooldown = 20,
		Damage = 11, -- por mordida
		Interval = 1.5, -- segundos entre mordidas
		CastTime = 1.5,
		Rooted = true,
		Rank5 = { Interval = 1.2 },
	},
	BestialWrath = {
		Id = "BestialWrath",
		Icon = "rbxassetid://86607385449850",
		Cue = "BestialWrath",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 30,
		Duration = 10,
		DamageBonus = 0.2,
		PetBonus = 0.5,
		Rank5 = { Duration = 14 },
	},
	KillCommand = {
		Id = "KillCommand",
		Icon = "rbxassetid://89644420647641",
		Cue = "KillCommand",
		Kind = "Command",
		Impact = "Heavy",
		Cost = 20,
		Cooldown = 6,
		Damage = 46,
		Range = 40,
		ArcDot = 0.8,
		Delay = 0.25,
		Rank5 = { Radius = 6, SplashDamage = 25 },
	},
	-- Estampida (definitiva de Bestias): 6 bestias cruzan el área del objetivo.
	Stampede = {
		Id = "Stampede",
		Icon = "rbxassetid://89747756530611",
		Cue = "Stampede",
		Kind = "Area",
		Impact = "Heavy",
		Cost = 0,
		Cooldown = 1,
		Damage = 45,
		Range = 40,
		ArcDot = 0.8,
		Radius = 12,
		Delay = 0.5,
		Ticks = 6,
		Interval = 0.3,
	},

	-- Ranger Trampero: trampas, venenos y control.
	FrostTrap = {
		Id = "FrostTrap",
		Icon = "rbxassetid://137234296869636",
		Cue = "FrostTrap",
		Kind = "Trap",
		Impact = "Frost",
		Cost = 15,
		Cooldown = 12,
		Damage = 65,
		Range = 35,
		ArcDot = 0.8,
		Radius = 8,
		TriggerRadius = 4,
		Delay = 0.5, -- se arma
		Duration = 20, -- sin estallar, desaparece
		Freeze = 3,
		Rank5 = { Freeze = 4 },
	},
	PoisonBomb = {
		Id = "PoisonBomb",
		Icon = "rbxassetid://77931492503238",
		Cue = "PoisonBomb",
		Kind = "Area",
		Impact = "Venom",
		Cost = 25,
		Cooldown = 10,
		Damage = 22, -- por pulso
		Range = 35,
		ArcDot = 0.8,
		Radius = 9,
		Delay = 0.4,
		Ticks = 5,
		Interval = 1,
		Dot = { Damage = 5, Ticks = 3, Interval = 1, Poison = true },
		Rank5 = { Radius = 12 },
	},
	Net = {
		Id = "Net",
		Icon = "rbxassetid://93431929897757",
		Cue = "Net",
		Kind = "Strike",
		Impact = "Arrow",
		Cost = 10,
		Cooldown = 15,
		Damage = 45,
		Range = 35,
		ArcDot = 0.8,
		Speed = 90,
		Delay = 0.15,
		Root = 4,
		Rank5 = { Radius = 8, SplashDamage = 15 },
	},
	-- Campo minado (definitiva de Trampero): minas que estallan y frenan.
	Minefield = {
		Id = "Minefield",
		Icon = "rbxassetid://78550704166321",
		Cue = "Minefield",
		Kind = "Area",
		Impact = "Fire",
		Cost = 0,
		Cooldown = 1,
		Damage = 50,
		Range = 40,
		ArcDot = 0.8,
		Radius = 14,
		Delay = 0.5,
		Ticks = 6,
		Interval = 0.35,
		Chill = { Amount = 0.5, Duration = 3 },
	},

	-- Mage
	ArcaneOrb = {
		Id = "ArcaneOrb",
		Interrupt = true,
		Cue = "ArcaneOrb",
		Icon = "rbxassetid://100348224842789",
		Kind = "Line",
		Impact = "Arcane",
		Cost = 10,
		Cooldown = 6,
		Damage = 30,
		Range = 35,
		Width = 3,
		Speed = 35,
		Delay = 0.25,
		Rank5 = { Width = 5 },
	},
	Blink = {
		Id = "Blink",
		Cue = "Blink",
		Icon = "rbxassetid://117971607227249",
		Kind = "Blink",
		Cost = 10,
		Cooldown = 12,
		Distance = 30,
		Rank5 = { Distance = 40 },
	},
	Fireball = {
		Id = "Fireball",
		Cue = "Fireball",
		Icon = "rbxassetid://115453557511246",
		Kind = "Strike",
		Impact = "Fire",
		Cost = 14,
		Cooldown = 3,
		-- Con carga pega más que una instantánea del mismo costo (antes 35 y 15).
		Damage = 57,
		Range = 40,
		ArcDot = 0.8,
		Speed = 75,
		Delay = 0.1,
		Radius = 6,
		SplashDamage = 20,
		CastTime = 1,
		CastCue = "FireballCharge",
		-- Deja al enemigo ardiendo 4 s (PLAN.md, "Ejemplo: Mage de Fuego").
		Dot = { Damage = 3, Ticks = 4, Interval = 1, Burn = true },
		Rank5 = { Ground = { Radius = 6, Damage = 5, Ticks = 3, Interval = 1, Cue = "BurningGround" } },
	},
	ManaBarrier = {
		Id = "ManaBarrier",
		Cue = "ManaBarrier",
		Icon = "rbxassetid://111453638704785",
		Kind = "Shield",
		Cost = 20,
		Cooldown = 25,
		Absorb = 0.2,
		Duration = 6,
		Rank5 = { Absorb = 0.3 },
	},
	FlameWall = {
		Id = "FlameWall",
		Cue = "FlameWall",
		Icon = "rbxassetid://88279551281630",
		Kind = "Wall",
		Impact = "Fire",
		Cost = 20,
		Cooldown = 15,
		Damage = 7, -- por pulso a quien esté en el muro
		Interval = 0.5,
		Duration = 6,
		Length = 28, -- 8 m
		Width = 2, -- grosor a cada lado
		Forward = 8,
		Rank5 = { Duration = 9 },
	},
	-- Mage de Escarcha (PLAN.md, "Las 18 especializaciones"): daño constante
	-- que ralentiza y congela.
	IceLance = {
		Id = "IceLance",
		Icon = "rbxassetid://86534093186028",
		Cue = "IceLance",
		Kind = "Strike",
		Impact = "Frost",
		Cost = 9,
		Cooldown = 2,
		Damage = 45,
		Range = 40,
		ArcDot = 0.8,
		Speed = 90,
		Delay = 0.1,
		Chill = { Amount = 0.3, Duration = 3 },
		Rank5 = { Radius = 6, SplashDamage = 20 },
	},
	FrostNova = {
		Id = "FrostNova",
		Icon = "rbxassetid://73413074184743",
		Cue = "FrostNova",
		Kind = "Area",
		Impact = "Frost",
		Cost = 25,
		Cooldown = 18,
		Damage = 30,
		Radius = 12,
		AtSelf = true,
		Freeze = 3,
		Rank5 = { Freeze = 4 },
	},
	Blizzard = {
		Id = "Blizzard",
		Icon = "rbxassetid://98041581044254",
		Cue = "Blizzard",
		CastCue = "BlizzardChannel",
		Kind = "Area",
		Impact = "Frost",
		Cost = 25,
		Cooldown = 12,
		Damage = 22, -- por pulso
		Range = 40,
		ArcDot = 0.8,
		Radius = 12,
		Delay = 0.3,
		Ticks = 6,
		Interval = 0.5,
		Channel = 3,
		Rooted = true,
		Chill = { Amount = 0.5, Duration = 1.5 },
		Rank5 = { Radius = 15 },
	},
	IceAge = {
		Id = "IceAge",
		Icon = "rbxassetid://78434346250774",
		Cue = "IceAge",
		Kind = "Area",
		Impact = "Frost",
		Cost = 0,
		Cooldown = 1,
		Damage = 60,
		Radius = 25,
		AtSelf = true,
		Delay = 0.3,
		Freeze = 3,
	},
	-- Mage Arcano: daño muy alto que crece mientras más maná gastas.
	ArcaneBlast = {
		Id = "ArcaneBlast",
		Icon = "rbxassetid://81933877508995",
		Cue = "ArcaneBlast",
		Kind = "Strike",
		Impact = "Arcane",
		Cost = 10, -- sube con cada carga (CostOf)
		Cooldown = 0,
		Damage = 27,
		Range = 40,
		ArcDot = 0.8,
		Speed = 80,
		Delay = 0.05,
		CastTime = 0.75,
		CastCue = "ArcaneBlastCharge",
		ChargeGain = 1,
		Rank5 = { CastTime = 0.5 },
	},
	ArcaneMissiles = {
		Id = "ArcaneMissiles",
		Icon = "rbxassetid://100404636202435",
		Cue = "ArcaneMissiles",
		CastCue = "ArcaneMissilesChannel",
		Kind = "Barrage",
		Impact = "Arcane",
		Cost = 15,
		Cooldown = 4,
		Damage = 14, -- por misil
		Range = 40,
		ArcDot = 0.8,
		Speed = 60,
		Ticks = 5,
		Interval = 0.3,
		Channel = 1.5,
		PulseCue = "ArcaneMissile",
		ChargeConsume = true,
		Rank5 = { Ticks = 6, Interval = 0.25 },
	},
	ArcanePower = {
		Id = "ArcanePower",
		Icon = "rbxassetid://93429193948490",
		Cue = "ArcanePower",
		Kind = "SelfBuff",
		Cost = 20,
		Cooldown = 45,
		Duration = 10,
		DamageBonus = 0.3,
		Rank5 = { Duration = 14 },
	},
	Singularity = {
		Id = "Singularity",
		Icon = "rbxassetid://109745044990747",
		Cue = "Singularity",
		Kind = "Area",
		Impact = "Arcane",
		Cost = 0,
		Cooldown = 1,
		Damage = 35,
		Range = 40,
		ArcDot = 0.8,
		Radius = 18,
		Delay = 0.3,
		Ticks = 4,
		Interval = 0.5,
		Pull = 5,
	},
	Phoenix = {
		Id = "Phoenix",
		Cue = "Phoenix",
		Icon = "rbxassetid://99693925373002",
		Kind = "Transform",
		Cost = 0,
		Cooldown = 1,
		Duration = 10,
		DamageBonus = 0.3,
		Revive = 0.5,
		Flight = 30,
		FlightTime = 1.2,
	},

	-- Sacerdote
	Smite = {
		Id = "Smite",
		Interrupt = true,
		Cue = "Smite",
		Icon = "rbxassetid://111874713537447",
		Kind = "Strike",
		Impact = "Holy",
		Cost = 20,
		Cooldown = 6,
		Damage = 30, -- antes 35 (ver LightRay)
		Range = 35,
		ArcDot = 0.8,
		Delay = 0.35,
	},
	Heal = {
		Id = "Heal",
		Cue = "PriestHeal",
		Icon = "rbxassetid://108733629382809",
		Kind = "Heal",
		Cost = 25,
		Cooldown = 5, -- antes 8: en nivel 12 (solo Curar y Renovar) no sostenía al tank
		Heal = 0.3,
		Radius = 25,
		Delay = 0.45,
	},
	HolyNova = {
		Id = "HolyNova",
		Cue = "HolyNova",
		Icon = "rbxassetid://84710246428537",
		Kind = "Area",
		Impact = "Holy",
		Cost = 25,
		Cooldown = 10,
		Damage = 20,
		Radius = 10,
		AtSelf = true,
		Delay = 0.3,
		Heal = 0.1,
	},

	-- Sacerdote de Luz (sanador): curación directa, en el tiempo y en área.
	Renew = {
		Id = "Renew",
		Icon = "rbxassetid://86841901166142",
		Cue = "Renew",
		Kind = "Heal",
		Cost = 15,
		Cooldown = 4,
		Heal = 0.05, -- por pulso
		Radius = 30,
		Single = true,
		Ticks = 6,
		Interval = 1,
		Rank5 = { Ticks = 8 },
	},
	CircleOfHealing = {
		Id = "CircleOfHealing",
		Icon = "rbxassetid://120988002234142",
		Cue = "CircleOfHealing",
		CastCue = "CircleOfHealingCharge",
		Kind = "Heal",
		Cost = 30,
		Cooldown = 12,
		Heal = 0.35,
		Radius = 30,
		CastTime = 1,
		Rank5 = { CastTime = 0.75 },
	},
	HolyWord = {
		Id = "HolyWord",
		Icon = "rbxassetid://126499091300099",
		Cue = "HolyWord",
		Kind = "Heal",
		Cost = 20,
		Cooldown = 20,
		Heal = 0.6,
		Radius = 30,
		Single = true,
		Delay = 0.15,
		Rank5 = { Absorb = 0.15 },
	},

	-- Sacerdote de Disciplina (sanador): escudos y curar haciendo daño, sin cargas.
	LightShield = {
		Id = "LightShield",
		Icon = "rbxassetid://84810193841303",
		Cue = "LightShield",
		Kind = "Shield",
		Cost = 20,
		Cooldown = 6,
		Absorb = 0.25,
		Duration = 10,
		Radius = 30,
		Single = true,
		Rank5 = { Duration = 15 },
	},
	Penance = {
		Id = "Penance",
		Icon = "rbxassetid://88144744481877",
		Cue = "Penance",
		Kind = "Barrage",
		Impact = "Holy",
		Cost = 20,
		Cooldown = 8,
		Damage = 20, -- por rayo
		Range = 35,
		ArcDot = 0.8,
		Speed = 120,
		Delay = 0.1,
		Ticks = 3,
		Interval = 0.3,
		HealShare = 0.5,
		PulseCue = "PenanceBolt",
		Rank5 = { Ticks = 4 },
	},
	Atonement = {
		Id = "Atonement",
		Icon = "rbxassetid://78638214312727",
		Cue = "Atonement",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 30,
		Duration = 12,
		DamageBonus = 0.1,
		HealShare = 0.5,
		Rank5 = { Duration = 16 },
	},
	-- Barrera (definitiva de Disciplina): el grupo recibe menos daño.
	Barrier = {
		Id = "Barrier",
		Icon = "rbxassetid://112020048084735",
		Cue = "Barrier",
		Kind = "Guard",
		Cost = 0,
		Cooldown = 1,
		Duration = 10,
		Reduction = 0.4,
		Radius = 20,
	},

	-- Sacerdote de Sombra (daño): daño en el tiempo y robo de vida.
	ShadowPain = {
		Id = "ShadowPain",
		Icon = "rbxassetid://110723610139186",
		Cue = "ShadowPain",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 15,
		Cooldown = 3,
		Damage = 10,
		Range = 38,
		ArcDot = 0.8,
		Delay = 0.2,
		Dot = { Damage = 7, Ticks = 12, Interval = 1, Shadow = true },
		Rank5 = { Dot = { Damage = 7, Ticks = 16, Interval = 1, Shadow = true } },
	},
	MindFlay = {
		Id = "MindFlay",
		Icon = "rbxassetid://73725466790573",
		Cue = "MindFlay",
		CastCue = "MindFlayChannel",
		Kind = "Barrage",
		Impact = "Shadow",
		Cost = 15,
		Cooldown = 4,
		Damage = 24, -- por pulso
		Range = 38,
		ArcDot = 0.8,
		Ticks = 4,
		Interval = 0.5,
		Channel = 2,
		Chill = { Amount = 0.3, Duration = 1 },
		PulseCue = "MindFlayPulse",
		Rank5 = { Ticks = 5, Interval = 0.4 },
	},
	Shadowform = {
		Id = "Shadowform",
		Icon = "rbxassetid://128742705682958",
		Cue = "Shadowform",
		Kind = "Transform",
		Cost = 0,
		Cooldown = 45,
		Duration = 15,
		DamageBonus = 0.25,
		Drain = 0.15,
		Rank5 = { Duration = 20 },
	},
	-- Vacío (definitiva de Sombra): daño enorme en el área y cura al grupo.
	Void = {
		Id = "Void",
		Icon = "rbxassetid://110544853333747",
		Cue = "Void",
		Kind = "Area",
		Impact = "Shadow",
		Cost = 0,
		Cooldown = 1,
		Damage = 60,
		Range = 38,
		ArcDot = 0.8,
		Radius = 12,
		Delay = 0.5,
		Ticks = 3,
		Interval = 0.4,
		Heal = 0.3,
		HealRadius = 30,
	},

	-- Brujo
	Corruption = {
		Id = "Corruption",
		Cue = "Corruption",
		Icon = "rbxassetid://94299462145310",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 15,
		Cooldown = 8,
		Damage = 0,
		Range = 38,
		ArcDot = 0.8,
		Delay = 0.3,
		Dot = { Damage = 8, Ticks = 6, Interval = 1, Curse = "Corruption" },
	},
	DrainLife = {
		Id = "DrainLife",
		Cue = "DrainLife",
		Icon = "rbxassetid://104984132615928",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 20,
		Cooldown = 10,
		Damage = 0,
		Range = 30,
		ArcDot = 0.8,
		Delay = 0.2,
		Dot = { Damage = 10, Ticks = 4, Interval = 0.5 },
		Drain = 0.5,
	},
	ShadowBlast = {
		Id = "ShadowBlast",
		Interrupt = true,
		Cue = "ShadowBlast",
		Icon = "rbxassetid://96003169501636",
		Kind = "Area",
		Impact = "Shadow",
		Cost = 30,
		Cooldown = 12,
		Damage = 35,
		Range = 38,
		ArcDot = 0.8,
		Radius = 8,
		Delay = 0.6,
	},

	-- Brujo de Maldiciones (daño y soporte): daño en el tiempo y debilitar
	-- enemigos, sin cargas. Mejora Corrupción y Drenar vida con sus pasivas.
	CurseOfWeakness = {
		Id = "CurseOfWeakness",
		Icon = "rbxassetid://89833324492796",
		Cue = "CurseOfWeakness",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 15,
		Cooldown = 12,
		Damage = 0,
		Range = 38,
		ArcDot = 0.8,
		Delay = 0.2,
		Dot = { Damage = 7, Ticks = 12, Interval = 1, Curse = "Weakness" },
		Weaken = { Amount = 0.2, Duration = 12 },
		Rank5 = { Weaken = { Amount = 0.3, Duration = 12 } },
	},
	SeedOfCorruption = {
		Id = "SeedOfCorruption",
		Icon = "rbxassetid://126481916225873",
		Cue = "SeedOfCorruption",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 25,
		Cooldown = 10,
		Damage = 70,
		SplashDamage = 50,
		Radius = 10,
		Range = 38,
		ArcDot = 0.8,
		Delay = 3, -- la semilla estalla a los 3 s
		Rank5 = { Radius = 14 },
	},
	SoulHarvest = {
		Id = "SoulHarvest",
		Icon = "rbxassetid://127309499921445",
		Cue = "SoulHarvest",
		Kind = "Transform",
		Cost = 0,
		Cooldown = 45,
		Duration = 15,
		DamageBonus = 0.2,
		Drain = 0.1,
		Rank5 = { Duration = 20 },
	},
	-- Plaga (definitiva de Maldiciones): las maldiciones saltan a todos en el área.
	Plague = {
		Id = "Plague",
		Icon = "rbxassetid://128577466117375",
		Cue = "Plague",
		Kind = "Area",
		Impact = "Shadow",
		Cost = 0,
		Cooldown = 1,
		Damage = 30,
		Range = 38,
		ArcDot = 0.8,
		Radius = 14,
		Delay = 0.4,
		Ticks = 3,
		Interval = 0.5,
		Dot = { Damage = 8, Ticks = 6, Interval = 1, Curse = "Corruption" },
		Weaken = { Amount = 0.2, Duration = 12 },
	},

	-- Brujo de Invocación (daño): demonios que pelean a su lado.
	SummonImp = {
		Id = "SummonImp",
		Icon = "rbxassetid://123222807023807",
		Cue = "SummonImp",
		CastCue = "SummonCharge",
		Kind = "Summon",
		Pet = "Imp",
		Cost = 20,
		Cooldown = 20,
		Damage = 10, -- por bola de fuego vil
		Interval = 1.5,
		CastTime = 1.5,
		Rooted = true,
		Rank5 = { Interval = 1.2 },
	},
	SummonGuardian = {
		Id = "SummonGuardian",
		Icon = "rbxassetid://98166149496559",
		Cue = "SummonGuardian",
		CastCue = "SummonCharge",
		Kind = "Summon",
		Pet = "Guardian",
		Cost = 25,
		Cooldown = 25,
		Damage = 15, -- por hachazo
		Interval = 2,
		CastTime = 1.5,
		Rooted = true,
		Rank5 = { Interval = 1.6 },
	},
	Offering = {
		Id = "Offering",
		Icon = "rbxassetid://123235398777870",
		Cue = "Offering",
		Kind = "SelfBuff",
		Cost = 0,
		Cooldown = 30,
		Duration = 10,
		DamageBonus = 0.1,
		PetBonus = 0.5,
		Rank5 = { Duration = 14 },
	},
	-- Demonio colosal (definitiva de Invocación): pelea 15 s y golpea en área.
	ColossalDemon = {
		Id = "ColossalDemon",
		Icon = "rbxassetid://134018186631514",
		Cue = "ColossalDemon",
		Kind = "Summon",
		Pet = "Colossus",
		Cost = 0,
		Cooldown = 1,
		Damage = 35,
		Interval = 1,
		Radius = 8,
		Duration = 15,
	},

	-- Brujo de Caos (daño): fuego oscuro explosivo.
	ChaosBolt = {
		Id = "ChaosBolt",
		Icon = "rbxassetid://105723241737603",
		Cue = "ChaosBolt",
		CastCue = "ChaosBoltCharge",
		Kind = "Strike",
		Impact = "Fel",
		Cost = 25,
		Cooldown = 4,
		Damage = 70,
		Range = 38,
		ArcDot = 0.8,
		Speed = 70,
		CastTime = 1,
		Rank5 = { CastTime = 0.75 },
	},
	Immolate = {
		Id = "Immolate",
		Icon = "rbxassetid://77395224278703",
		Cue = "Immolate",
		Kind = "Strike",
		Impact = "Fel",
		Cost = 15,
		Cooldown = 6,
		Damage = 12,
		Range = 38,
		ArcDot = 0.8,
		Delay = 0.25,
		Dot = { Damage = 10, Ticks = 6, Interval = 1, Burn = true },
		Rank5 = { Dot = { Damage = 10, Ticks = 9, Interval = 1, Burn = true } },
	},
	RainOfFire = {
		Id = "RainOfFire",
		Icon = "rbxassetid://75123113676344",
		Cue = "RainOfFire",
		Kind = "Area",
		Impact = "Fel",
		Cost = 30,
		Cooldown = 15,
		Damage = 17,
		Range = 40,
		ArcDot = 0.8,
		Radius = 10,
		Delay = 0.5,
		Ticks = 6,
		Interval = 0.5,
		Rank5 = { Radius = 13 },
	},
	-- Cataclismo (definitiva de Caos): gran explosión de fuego oscuro en el área.
	Cataclysm = {
		Id = "Cataclysm",
		Icon = "rbxassetid://79334218419459",
		Cue = "Cataclysm",
		Kind = "Area",
		Impact = "Fel",
		Cost = 0,
		Cooldown = 1,
		Damage = 150,
		Range = 40,
		ArcDot = 0.8,
		Radius = 16,
		Delay = 1,
		Dot = { Damage = 10, Ticks = 4, Interval = 1, Burn = true },
	},

	-- Definitivas provisorias (Fase 0), una por clase, con la tecla R. Se usan
	-- con la barra de definitiva llena en vez de recurso (Cost 0). Las finales
	-- son una por especialización, en el nivel 50 (Fase 2).
	-- Activa de Armas (nivel 30) y definitiva provisoria de las otras ramas del
	-- Warrior: como definitiva no gasta Energía.
	Whirlwind = {
		Id = "Whirlwind",
		Cue = "Whirlwind",
		Icon = "rbxassetid://70485699850451",
		Kind = "Area",
		Cost = 30,
		Cooldown = 25,
		Damage = 35,
		Radius = 11,
		AtSelf = true,
		Delay = 0.1,
		Ticks = 4,
		Interval = 0.35,
		Rank5 = { Ticks = 5 },
	},
	DawnHammer = {
		Id = "DawnHammer",
		Cue = "DawnHammer",
		Icon = "rbxassetid://77447008813583",
		Kind = "Area",
		Impact = "Holy",
		Cost = 0,
		Cooldown = 1,
		Damage = 70,
		Radius = 14,
		AtSelf = true,
		Delay = 0.45,
		Heal = 0.4,
	},
	Volley = {
		Id = "Volley",
		Cue = "Volley",
		Icon = "rbxassetid://83590150421872",
		Kind = "Area",
		Impact = "Arrow",
		Cost = 0,
		Cooldown = 1,
		Damage = 28,
		Range = 45,
		ArcDot = 0.8,
		Radius = 11,
		Delay = 0.6,
		Ticks = 5,
		Interval = 0.3,
	},
	-- Activa de Fuego (nivel 30) y definitiva provisoria de las otras ramas del Mage.
	MeteorShower = {
		Id = "MeteorShower",
		Cue = "MeteorShower",
		Icon = "rbxassetid://126009370361460",
		Kind = "Area",
		Impact = "Fire",
		Cost = 30,
		Cooldown = 20,
		Damage = 45,
		Range = 40,
		ArcDot = 0.8,
		Radius = 10,
		Delay = 1,
		Ticks = 3,
		Interval = 0.35,
		Rank5 = { Ticks = 4 },
	},
	-- Definitiva provisoria del Sacerdote y definitiva propia de Luz.
	DivineHymn = {
		Id = "DivineHymn",
		Cue = "DivineHymn",
		Icon = "rbxassetid://131337215788772",
		Kind = "Area",
		Impact = "Holy",
		Cost = 0,
		Cooldown = 1,
		Damage = 30,
		Radius = 16,
		AtSelf = true,
		Delay = 0.4,
		Heal = 0.5,
		HealRadius = 30,
	},
	ShadowPact = {
		Id = "ShadowPact",
		Cue = "ShadowPact",
		Icon = "rbxassetid://118667443740862",
		Kind = "Strike",
		Impact = "Shadow",
		Cost = 0,
		Cooldown = 1,
		Damage = 90,
		Range = 38,
		ArcDot = 0.8,
		Delay = 0.5,
		Drain = 0.5,
		Dot = { Damage = 15, Ticks = 4, Interval = 1 },
	},
}

-- Barra de definitiva: puntos para llenarla. Suman el daño hecho, la curación
-- hecha y el daño recibido (este último vale el doble). Con unos 3.000 de daño
-- contra el jefe de prueba se llena unas 2 veces por pelea.
local ULTIMATE_FILL = 1500
local ULTIMATE_TAKEN_WEIGHT = 2

-- Tipos que necesitan un enemigo elegido para usarse.
local NEEDS_TARGET: { [ActiveKind]: boolean } = {
	Charge = true,
	Strike = true,
	Barrage = true,
	Taunt = true,
	Command = true,
	Trap = true,
}

-- Cargas arcanas (Mage Arcano): como mucho `Max`; cada una suma `Damage` al
-- daño y `Cost` al costo de lo que las suma; se pierden a los `Duration` s sin
-- sumar otra. El jugador las lleva en el atributo ArcaneCharges.
local ARCANE_CHARGES = { Max = 4, Damage = 0.25, Cost = 0.5, Duration = 10 }

-- Costo de la activa con `charges` cargas arcanas; `free` (Claridad) la deja gratis.
local function costOf(def: ActiveDef, charges: number, free: boolean?): number
	if free and def.ChargeConsume then
		return 0
	end
	if def.ChargeGain then
		return def.Cost * (1 + ARCANE_CHARGES.Cost * charges)
	end
	return def.Cost
end

-- Espera mínima entre dos activas cualesquiera.
local GLOBAL_COOLDOWN = 0.5

-- Velocidad al cargar un hechizo si la habilidad no dice otra (fracción de la normal).
local CAST_MOVE = 0.5

-- Probabilidad base de crítico (doble de daño) hasta que lleguen los stats de equipo.
local BASE_CRIT_CHANCE = 0.05

export type DodgeDef = {
	Charges: number, -- cargas máximas
	Recharge: number, -- segundos para recuperar una carga
	Distance: number, -- studs recorridos
	Duration: number, -- segundos que dura el dash
	Invulnerable: number, -- segundos sin recibir daño desde que empieza
	Cue: string, -- animación, efectos y sonido (Data/Feedback)
}

-- Esquivar: igual para todas las clases.
local DODGE: DodgeDef = {
	Charges = 2,
	Recharge = 4,
	Distance = 16,
	Duration = 0.2,
	Invulnerable = 0.3,
	Cue = "Dodge",
}

-- Strike y Charge necesitan un enemigo elegido; Area también, salvo la centrada en uno mismo.
local function needsTarget(def: ActiveDef): boolean
	return NEEDS_TARGET[def.Kind] == true or (def.Kind == "Area" and not def.AtSelf)
end

for _, def in Actives do
	if def.Dot then
		table.freeze(def.Dot)
	end
	if def.Chill then
		table.freeze(def.Chill)
	end
	if def.Weaken then
		table.freeze(def.Weaken)
	end
	if def.Rank5 then
		if def.Rank5.Ground then
			table.freeze(def.Rank5.Ground)
		end
		if def.Rank5.Dot then
			table.freeze(def.Rank5.Dot)
		end
		if def.Rank5.Weaken then
			table.freeze(def.Rank5.Weaken)
		end
		table.freeze(def.Rank5)
	end
	table.freeze(def)
end
for _, def in Abilities do
	for _, hit in def.Hits do
		table.freeze(hit)
	end
	table.freeze(def.Hits)
	table.freeze(def)
end

return table.freeze({
	Abilities = table.freeze(Abilities),
	Actives = table.freeze(Actives),
	NeedsTarget = needsTarget,
	ArcaneCharges = table.freeze(ARCANE_CHARGES),
	CostOf = costOf,
	GlobalCooldown = GLOBAL_COOLDOWN,
	CastMove = CAST_MOVE,
	UltimateFill = ULTIMATE_FILL,
	UltimateTakenWeight = ULTIMATE_TAKEN_WEIGHT,
	BaseCritChance = BASE_CRIT_CHANCE,
	Dodge = table.freeze(DODGE),
})
