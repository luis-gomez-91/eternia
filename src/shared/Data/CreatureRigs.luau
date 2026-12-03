--!strict
-- Rig propio de los mobs que no son humanos: la malla cortada en partes (patas,
-- cola, tenazas, cabeza) unidas con Motor6D al torso ("Body"), en
-- ServerStorage.MobModels. Cada motor se llama como su pieza. Aquí va, por
-- tipo de paso (`Gait` en server/Mobs/Bodies), cómo camina cada pieza y qué
-- hace en cada gesto (los mismos nombres que Data/MobMotions, que mueve el
-- cuerpo entero). Lo aplica MobGaitController.
--
-- Ángulos en grados sobre la articulación, con los ejes del mob (frente -Z):
-- Pitch positivo lleva adelante lo que cuelga y levanta lo que apunta al
-- frente; Yaw positivo adelanta una pata derecha y atrasa una izquierda; Roll
-- positivo levanta lo que sale a la derecha y baja lo que sale a la izquierda.
--
-- El golpe cae al terminar el aviso (T = 1), que es cuando el servidor hace el
-- daño: la carga va antes y el último tramo del aviso es el golpe.

local MobMotions = require(script.Parent.MobMotions)

export type Leg = {
	Phase: number, -- desfase en el ciclo (0 a 1)
	-- "Pendulum": pata que cuelga y se mece adelante y atrás.
	-- "Sweep": patas abiertas al costado que barren en horizontal.
	Style: "Pendulum" | "Sweep",
	Swing: number, -- amplitud a cada lado, grados
}

export type Rig = {
	Legs: { [string]: Leg },
	-- Vaivén quieto: grados y ciclos por segundo.
	Idle: { [string]: { Pitch: number?, Yaw: number?, Roll: number?, Speed: number } },
	Gestures: { [string]: { [string]: MobMotions.Motion } },
}

type Key = MobMotions.Key

local function motion(wind: { Key }, after: { Key }): MobMotions.Motion
	return { Wind = wind, After = after }
end

-- Carga hasta `cocked`, golpea al terminar el aviso (`hit`), aguanta y vuelve.
local function strike(cocked: Key, hit: Key, back: number?): MobMotions.Motion
	local function at(key: Key, t: number): Key
		return { T = t, Pitch = key.Pitch, Yaw = key.Yaw, Roll = key.Roll }
	end
	return motion({ at(cocked, 0.78), at(hit, 1) }, { at(hit, 0.12), { T = back or 0.4 } })
end

-- Reacción sin aviso (golpe recibido, sobresalto).
local function flinch(key: Key, duration: number): MobMotions.Motion
	return motion({}, { { T = 0.08, Pitch = key.Pitch, Yaw = key.Yaw, Roll = key.Roll }, { T = duration } })
end

-- Muerte: llega a la postura y se queda.
local function fall(key: Key): MobMotions.Motion
	return motion({}, { { T = 0.5, Pitch = key.Pitch, Yaw = key.Yaw, Roll = key.Roll } })
end

-- Patas abiertas que se encogen bajo el cuerpo al morir (Roll hacia arriba).
local function curl(names: { string }): { [string]: MobMotions.Motion }
	local parts = {}
	for _, name in names do
		parts[name] = fall({ T = 0, Roll = if string.find(name, "Left") then -35 else 35 })
	end
	return parts
end

local Rigs: { [string]: Rig } = {}

-- Lobo: trote en diagonal.
Rigs.Quad = {
	Legs = {
		FrontLeftLeg = { Phase = 0, Style = "Pendulum", Swing = 30 },
		BackRightLeg = { Phase = 0, Style = "Pendulum", Swing = 30 },
		FrontRightLeg = { Phase = 0.5, Style = "Pendulum", Swing = 30 },
		BackLeftLeg = { Phase = 0.5, Style = "Pendulum", Swing = 30 },
	},
	Idle = {
		Head = { Pitch = 3, Speed = 0.25 },
		Tail = { Yaw = 10, Speed = 0.4 },
	},
	Gestures = {
		-- Mordisco: echa la cabeza atrás y la lanza.
		Lunge = {
			Head = strike({ T = 0, Pitch = 28 }, { T = 0, Pitch = -26 }),
			FrontLeftLeg = strike({ T = 0, Pitch = -14 }, { T = 0, Pitch = 26 }),
			FrontRightLeg = strike({ T = 0, Pitch = -14 }, { T = 0, Pitch = 26 }),
			Tail = strike({ T = 0, Pitch = 14 }, { T = 0, Pitch = -18 }),
		},
		-- Embestida: se agazapa en el aviso y salta con las patas estiradas.
		Pounce = {
			Head = motion(
				{ { T = 0.5, Pitch = -18 }, { T = 1, Pitch = -22 } },
				{ { T = 0.1, Pitch = 14 }, { T = 0.7 } }
			),
			FrontLeftLeg = motion(
				{ { T = 0.5, Pitch = -22 }, { T = 1, Pitch = -26 } },
				{ { T = 0.1, Pitch = 55 }, { T = 0.45, Pitch = 45 }, { T = 0.7 } }
			),
			FrontRightLeg = motion(
				{ { T = 0.5, Pitch = -22 }, { T = 1, Pitch = -26 } },
				{ { T = 0.1, Pitch = 55 }, { T = 0.45, Pitch = 45 }, { T = 0.7 } }
			),
			BackLeftLeg = motion(
				{ { T = 0.5, Pitch = 24 }, { T = 1, Pitch = 28 } },
				{ { T = 0.1, Pitch = -50 }, { T = 0.45, Pitch = -40 }, { T = 0.7 } }
			),
			BackRightLeg = motion(
				{ { T = 0.5, Pitch = 24 }, { T = 1, Pitch = 28 } },
				{ { T = 0.1, Pitch = -50 }, { T = 0.45, Pitch = -40 }, { T = 0.7 } }
			),
			Tail = motion({ { T = 1, Pitch = -20 } }, { { T = 0.1, Pitch = 16 }, { T = 0.7 } }),
		},
		-- Aullido: hocico al cielo.
		Roar = {
			Head = motion({ { T = 0.5, Pitch = 48 }, { T = 1, Pitch = 52 } }, { { T = 0.3, Pitch = 40 }, { T = 0.7 } }),
			Tail = motion({ { T = 0.5, Pitch = -25 }, { T = 1, Pitch = -25 } }, { { T = 0.7 } }),
		},
		Alert = { Head = flinch({ T = 0, Pitch = 22 }, 0.35), Tail = flinch({ T = 0, Pitch = -25 }, 0.35) },
		Hurt = { Head = flinch({ T = 0, Pitch = -14, Yaw = 14 }, 0.25), Tail = flinch({ T = 0, Pitch = 22 }, 0.25) },
		Death = {
			Head = fall({ T = 0, Pitch = -30 }),
			Tail = fall({ T = 0, Pitch = 25 }),
			FrontLeftLeg = fall({ T = 0, Pitch = 35 }),
			FrontRightLeg = fall({ T = 0, Pitch = 15 }),
			BackLeftLeg = fall({ T = 0, Pitch = -35 }),
			BackRightLeg = fall({ T = 0, Pitch = -15 }),
		},
	},
}

local SPIDER_LEGS = { "FrontLeftLegs", "FrontRightLegs", "BackLeftLegs", "BackRightLegs" }

-- Araña: las patas delanteras se alzan antes de morder, escupir o pisar.
local function spiderRear(up: number, down: number, back: number?): { [string]: MobMotions.Motion }
	return {
		FrontLeftLegs = strike({ T = 0, Roll = -up }, { T = 0, Roll = down, Yaw = -14 }, back),
		FrontRightLegs = strike({ T = 0, Roll = up }, { T = 0, Roll = -down, Yaw = 14 }, back),
	}
end

Rigs.Spider = {
	Legs = {
		FrontLeftLegs = { Phase = 0, Style = "Sweep", Swing = 18 },
		BackRightLegs = { Phase = 0, Style = "Sweep", Swing = 18 },
		FrontRightLegs = { Phase = 0.5, Style = "Sweep", Swing = 18 },
		BackLeftLegs = { Phase = 0.5, Style = "Sweep", Swing = 18 },
	},
	Idle = {},
	Gestures = {
		Lunge = spiderRear(40, 8),
		Spit = spiderRear(28, 4),
		Throw = spiderRear(34, 6),
		Smash = spiderRear(48, 10, 0.6),
		Curse = spiderRear(40, 4),
		Roar = spiderRear(45, 0, 0.7),
		Pounce = spiderRear(30, 10, 0.7),
		Alert = {
			FrontLeftLegs = flinch({ T = 0, Roll = -26 }, 0.35),
			FrontRightLegs = flinch({ T = 0, Roll = 26 }, 0.35),
		},
		Hurt = {
			BackLeftLegs = flinch({ T = 0, Roll = -10 }, 0.25),
			BackRightLegs = flinch({ T = 0, Roll = 10 }, 0.25),
		},
		Death = curl(SPIDER_LEGS),
	},
}

-- Las dos tenazas juntas: se abren y cierran de golpe.
local function pinch(open: number, close: number, lift: number): { [string]: MobMotions.Motion }
	return {
		LeftClaw = strike({ T = 0, Yaw = open, Pitch = lift }, { T = 0, Yaw = -close }),
		RightClaw = strike({ T = 0, Yaw = -open, Pitch = lift }, { T = 0, Yaw = close }),
	}
end

local function with(
	base: { [string]: MobMotions.Motion },
	extra: { [string]: MobMotions.Motion }
): { [string]: MobMotions.Motion }
	local result = table.clone(base)
	for name, part in extra do
		result[name] = part
	end
	return result
end

-- Cola: Pitch negativo la azota hacia adelante.
Rigs.Scorpion = {
	Legs = {
		LeftLegs = { Phase = 0, Style = "Sweep", Swing = 14 },
		RightLegs = { Phase = 0.5, Style = "Sweep", Swing = 14 },
	},
	Idle = {
		Tail = { Pitch = 5, Speed = 0.35 },
		LeftClaw = { Yaw = 5, Speed = 0.3 },
		RightClaw = { Yaw = -5, Speed = 0.3 },
	},
	Gestures = {
		Swipe = pinch(32, 24, 12),
		Lunge = pinch(30, 20, 10),
		Sting = with(pinch(14, 0, 0), { Tail = strike({ T = 0, Pitch = 26 }, { T = 0, Pitch = -48 }, 0.45) }),
		Spit = { Tail = strike({ T = 0, Pitch = 22 }, { T = 0, Pitch = -32 }) },
		Throw = with(pinch(20, 6, 20), { Tail = strike({ T = 0, Pitch = 30 }, { T = 0, Pitch = -30 }) }),
		Smash = with(pinch(16, 10, 40), { Tail = strike({ T = 0, Pitch = 20 }, { T = 0, Pitch = -20 }, 0.6) }),
		Pounce = pinch(36, 18, 8),
		Roar = with(pinch(30, 0, 35), { Tail = strike({ T = 0, Pitch = 22 }, { T = 0, Pitch = 22 }, 0.7) }),
		Alert = {
			Tail = flinch({ T = 0, Pitch = 20 }, 0.35),
			LeftClaw = flinch({ T = 0, Pitch = 22, Yaw = 16 }, 0.35),
			RightClaw = flinch({ T = 0, Pitch = 22, Yaw = -16 }, 0.35),
		},
		Hurt = { Tail = flinch({ T = 0, Pitch = 18 }, 0.25) },
		Death = with(curl({ "LeftLegs", "RightLegs" }), {
			Tail = fall({ T = 0, Pitch = 35 }),
			LeftClaw = fall({ T = 0, Pitch = -12, Yaw = 14 }),
			RightClaw = fall({ T = 0, Pitch = -12, Yaw = -14 }),
		}),
	},
}

Rigs.Scarab = {
	Legs = {
		LeftLegs = { Phase = 0, Style = "Sweep", Swing = 30 },
		RightLegs = { Phase = 0.5, Style = "Sweep", Swing = 30 },
	},
	Idle = { Head = { Yaw = 5, Speed = 0.3 } },
	Gestures = {
		-- Cornada: agacha la cabeza y la levanta.
		Lunge = { Head = strike({ T = 0, Pitch = -24 }, { T = 0, Pitch = 30 }) },
		Pounce = { Head = motion({ { T = 1, Pitch = -26 } }, { { T = 0.1, Pitch = -20 }, { T = 0.7 } }) },
		Spit = { Head = strike({ T = 0, Pitch = 24 }, { T = 0, Pitch = -18 }) },
		Alert = { Head = flinch({ T = 0, Pitch = 24 }, 0.35) },
		Hurt = { Head = flinch({ T = 0, Pitch = -18 }, 0.25) },
		Death = with(curl({ "LeftLegs", "RightLegs" }), { Head = fall({ T = 0, Pitch = -25 }) }),
	},
}

-- Gólem: pasos pesados con los brazos al revés de las piernas.
Rigs.Golem = {
	Legs = {
		LeftLeg = { Phase = 0, Style = "Pendulum", Swing = 26 },
		RightLeg = { Phase = 0.5, Style = "Pendulum", Swing = 26 },
	},
	Idle = {
		LeftArm = { Pitch = 3, Speed = 0.2 },
		RightArm = { Pitch = -3, Speed = 0.2 },
	},
	Gestures = {
		-- Puñetazo con la derecha.
		Swipe = {
			RightArm = strike({ T = 0, Pitch = -55, Roll = 18 }, { T = 0, Pitch = 85 }, 0.55),
			LeftArm = strike({ T = 0, Pitch = 20 }, { T = 0, Pitch = -20 }, 0.55),
		},
		Lunge = { RightArm = strike({ T = 0, Pitch = -45 }, { T = 0, Pitch = 80 }, 0.55) },
		-- Temblor: los dos brazos arriba y al suelo.
		Smash = {
			LeftArm = strike({ T = 0, Pitch = 160, Roll = -10 }, { T = 0, Pitch = 40 }, 0.65),
			RightArm = strike({ T = 0, Pitch = 160, Roll = 10 }, { T = 0, Pitch = 40 }, 0.65),
		},
		Roar = {
			LeftArm = strike({ T = 0, Roll = -50 }, { T = 0, Roll = -50 }, 0.7),
			RightArm = strike({ T = 0, Roll = 50 }, { T = 0, Roll = 50 }, 0.7),
		},
		Alert = { LeftArm = flinch({ T = 0, Roll = -18 }, 0.35), RightArm = flinch({ T = 0, Roll = 18 }, 0.35) },
		Hurt = { LeftArm = flinch({ T = 0, Pitch = -14 }, 0.25), RightArm = flinch({ T = 0, Pitch = -14 }, 0.25) },
		Death = {
			LeftArm = fall({ T = 0, Pitch = 25, Roll = -30 }),
			RightArm = fall({ T = 0, Pitch = -15, Roll = 30 }),
			LeftLeg = fall({ T = 0, Pitch = 20 }),
			RightLeg = fall({ T = 0, Pitch = -10 }),
		},
	},
}

local CreatureRigs = {}

CreatureRigs.Rigs = Rigs
-- Pasos por segundo como mucho (en una embestida las patas no vibran).
CreatureRigs.MaxCycleRate = 8

-- Studs que avanza el mob en un ciclo para que el pie apoyado no patine.
-- `reach` es la distancia de la articulación al pie.
function CreatureRigs.CycleDistance(reach: number, swing: number): number
	return 4 * reach * math.sin(math.rad(swing))
end

-- Ángulo (grados, positivo = pie adelante) y levantada (0 a 1) de una pata en el
-- punto `phase` de su ciclo. La primera mitad el pie está apoyado y va hacia
-- atrás al paso del suelo; la segunda vuelve adelante por el aire.
function CreatureRigs.Step(phase: number, swing: number): (number, number)
	local s = phase % 1
	local limit = math.sin(math.rad(swing))
	if s < 0.5 then
		return math.deg(math.asin(limit * (1 - 4 * s))), 0
	end
	local u = (s - 0.5) * 2
	return -swing * math.cos(u * math.pi), math.sin(u * math.pi)
end

return CreatureRigs
