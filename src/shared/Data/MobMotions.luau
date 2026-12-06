--!strict
-- Movimientos de cuerpo entero de los mobs sin rig R15 (los de rig propio, de una
-- malla o de piezas; las partes se mueven además con Data/CreatureRigs): el cliente los aplica al Motor6D "BodyMotor" encima del paso
-- (MobGaitController). Los mobs con rig R15 hacen el mismo gesto con su pose
-- de Data/Poses (`RigPoses`), salvo que el ataque nombre la suya (`Pose`).
--
-- Un movimiento tiene dos tramos: el aviso (`Wind`, con T de 0 a 1 sobre el
-- WindUp del ataque, que termina en la postura del golpe) y lo que sigue
-- (`After`, con T en segundos desde que el servidor hace el daño). La embestida
-- es la excepción: pega mientras corre, así que sale al empezar `After`. Y y Z son fracciones del alto del cuerpo
-- (el frente es -Z); Pitch, Roll y Yaw en grados (Pitch positivo levanta el
-- frente). `Shake` es un temblor lateral que crece durante el aviso.

export type Key = {
	T: number,
	Y: number?,
	Z: number?,
	Pitch: number?,
	Roll: number?,
	Yaw: number?,
}

export type Motion = {
	Wind: { Key },
	After: { Key },
	Shake: number?, -- grados
	Hold: boolean?, -- se queda en la última clave (muerte)
	Soft: boolean?, -- no corta un gesto en curso (golpe recibido, sobresalto)
}

export type Offset = {
	Y: number,
	Z: number,
	Pitch: number,
	Roll: number,
	Yaw: number,
}

local Motions: { [string]: Motion } = {
	-- Golpe frontal: se echa atrás y se lanza hacia adelante.
	Lunge = {
		Wind = { { T = 0.78, Z = 0.14, Pitch = 20 }, { T = 1, Z = -0.22, Pitch = -18 } },
		After = { { T = 0.12, Z = -0.18, Pitch = -12 }, { T = 0.4 } },
	},
	-- Barrido de tenazas o brazos: gira a un lado y cruza al otro.
	Swipe = {
		Wind = { { T = 0.78, Yaw = -40, Roll = 8 }, { T = 1, Z = -0.1, Yaw = 30, Roll = -8 } },
		After = { { T = 0.12, Yaw = 34 }, { T = 0.45 } },
	},
	-- Aguijón: agacha el frente (la cola sube) y azota.
	Sting = {
		Wind = { { T = 0.8, Y = 0.04, Z = 0.1, Pitch = -22 }, { T = 1, Z = -0.2, Pitch = 12 } },
		After = { { T = 0.12, Z = -0.16, Pitch = 10 }, { T = 0.45 } },
	},
	-- Proyectil: se levanta y suelta de golpe.
	Spit = {
		Wind = { { T = 0.8, Z = 0.1, Pitch = 22 }, { T = 1, Z = -0.12, Pitch = -12 } },
		After = { { T = 0.45 } },
	},
	-- Embestida: se agazapa y sale inclinado hacia adelante.
	Pounce = {
		Wind = { { T = 0.5, Y = -0.08, Z = 0.1, Pitch = -6 }, { T = 1, Y = -0.1, Z = 0.14, Pitch = -10 } },
		After = { { T = 0.1, Y = 0.08, Pitch = -16 }, { T = 0.45, Y = 0.02, Pitch = -10 }, { T = 0.7 } },
		Shake = 3,
	},
	-- Golpe al suelo: se alza y cae con todo el cuerpo.
	Smash = {
		Wind = { { T = 0.8, Y = 0.22, Pitch = 22 }, { T = 1, Y = -0.08, Pitch = -16 } },
		After = { { T = 0.25, Y = -0.05, Pitch = -10 }, { T = 0.6 } },
	},
	-- Lanza varias cosas al aire (rocas, charcos, cepos).
	Throw = {
		Wind = {
			{ T = 0.35, Y = -0.05 },
			{ T = 0.8, Y = 0.1, Pitch = 20, Yaw = -18 },
			{ T = 1, Pitch = -12, Yaw = 20 },
		},
		After = { { T = 0.5 } },
	},
	-- Llamada o rugido: crece hacia arriba y tiembla.
	Roar = {
		Wind = { { T = 0.5, Y = 0.08, Pitch = 18 }, { T = 1, Y = 0.1, Pitch = 22 } },
		After = { { T = 0.3, Y = 0.06, Pitch = 16 }, { T = 0.7 } },
		Shake = 7,
	},
	-- Escudo: se encoge para cubrirse y se endereza.
	Brace = {
		Wind = { { T = 0.5, Y = -0.1, Pitch = -12 }, { T = 1, Y = -0.12, Pitch = -14 } },
		After = { { T = 0.15, Y = 0.06, Pitch = 6 }, { T = 0.5 } },
	},
	-- Canalización: flota meciéndose mientras reza.
	Pray = {
		Wind = {
			{ T = 0.15, Y = 0.1, Pitch = 10 },
			{ T = 0.4, Y = 0.16, Pitch = 12, Roll = 7 },
			{ T = 0.65, Y = 0.1, Pitch = 10, Roll = -7 },
			{ T = 0.9, Y = 0.16, Pitch = 12, Roll = 7 },
			{ T = 1, Y = 0.18, Pitch = 14 },
		},
		After = { { T = 0.2, Y = 0.04, Pitch = -6 }, { T = 0.5 } },
	},
	-- Banda que cruza la sala: se ladea y barre.
	Sweep = {
		Wind = { { T = 0.8, Y = 0.08, Yaw = 55 }, { T = 1, Y = 0.1, Yaw = 62 } },
		After = { { T = 0.15, Y = -0.04, Yaw = -55, Pitch = -10 }, { T = 0.4, Yaw = -45 }, { T = 0.75 } },
	},
	-- Marca sobre los jugadores: se alza despacio, girando.
	Curse = {
		Wind = { { T = 0.3, Y = 0.1, Pitch = 12 }, { T = 0.9, Y = 0.16, Pitch = 16, Yaw = 20 }, { T = 1, Y = 0.18 } },
		After = { { T = 0.12, Y = -0.04, Pitch = -14 }, { T = 0.5 } },
		Shake = 3,
	},
	-- Saco o vasija que está por abrirse: tiembla en el lugar.
	Wobble = {
		Wind = { { T = 0.5, Roll = 8 }, { T = 1, Y = 0.06 } },
		After = { { T = 0.15, Y = -0.05 }, { T = 0.35 } },
		Shake = 12,
	},
	-- Sobresalto al detectar al jugador.
	Alert = {
		Wind = {},
		After = { { T = 0.12, Y = 0.12, Pitch = 12 }, { T = 0.35 } },
		Soft = true,
	},
	-- Golpe recibido: se echa atrás un instante.
	Hurt = {
		Wind = {},
		After = { { T = 0.06, Z = 0.04, Pitch = 7 }, { T = 0.25 } },
		Soft = true,
	},
	-- Se vuelca de costado y se queda.
	Death = {
		Wind = {},
		After = { { T = 0.15, Y = 0.06, Roll = 12 }, { T = 0.6, Y = -0.3, Roll = 85 } },
		Hold = true,
	},
}

local MobMotions = {}

MobMotions.Motions = Motions

-- Movimiento por tipo de ataque; `ByAttack` manda sobre el tipo.
MobMotions.ByKind = {
	Melee = "Lunge",
	Swing = "Lunge",
	Bolt = "Spit",
	Charge = "Pounce",
	Slam = "Smash",
	Barrage = "Throw",
	Summon = "Roar",
	Shield = "Brace",
	Channel = "Pray",
	Wall = "Sweep",
	Mark = "Curse",
	Cone = "Sweep",
	Stripes = "Smash",
}

MobMotions.ByAttack = {
	ScorpionClaw = "Swipe",
	ScorpionSting = "Sting",
	KingClaws = "Swipe",
	KingSting = "Sting",
	GuardianPunch = "Swipe",
	GrunonKnife = "Swipe",
	BanditSlash = "Swipe",
	RashidSlash = "Swipe",
	RashidLash = "Swipe",
	PharaohScepter = "Swipe",
	SacHatch = "Wobble",
	CanopeHatch = "Wobble",
	RootLash = "Wobble",
	BroodBurst = "Wobble",
	-- Zonas con forma (difícil): los que lanzan luz alzan los brazos.
	AnkhHalo = "Curse",
	PharaohRays = "Curse",
	BroodStrands = "Spit",
}

-- La misma idea en los mobs de forma humana (rig R15): la pose de cada gesto.
MobMotions.RigPoses = {
	Lunge = "GoblinClub",
	Swipe = "MobSlash",
	Sting = "GoblinClub",
	Spit = "MobCast",
	Pounce = "MobCharge",
	Smash = "MobSlam",
	Throw = "MobThrow",
	Roar = "MobCall",
	Brace = "MobBrace",
	Pray = "MobPray",
	Sweep = "MobSweep",
	Curse = "MobPray",
	Alert = "MobAlert",
	Hurt = "MobHurt",
	Death = "MobDeath",
}

function MobMotions.ForAttack(attackId: string, kind: string): string?
	return MobMotions.ByAttack[attackId] or MobMotions.ByKind[kind]
end

local ZERO: Key = { T = 0 }

local function mix(a: Key, b: Key, alpha: number): Offset
	-- Suavizado de entrada y salida.
	local s = alpha * alpha * (3 - 2 * alpha)
	local function lerp(from: number?, to: number?): number
		local f = from or 0
		return f + ((to or 0) - f) * s
	end
	return {
		Y = lerp(a.Y, b.Y),
		Z = lerp(a.Z, b.Z),
		Pitch = lerp(a.Pitch, b.Pitch),
		Roll = lerp(a.Roll, b.Roll),
		Yaw = lerp(a.Yaw, b.Yaw),
	}
end

local function walk(first: Key, keys: { Key }, t: number): Offset
	local previous = first
	for _, key in keys do
		if t <= key.T then
			local span = key.T - previous.T
			return mix(previous, key, if span > 0 then (t - previous.T) / span else 1)
		end
		previous = key
	end
	return mix(previous, previous, 1)
end

-- Postura a los `t` segundos de empezar el aviso de `windUp` segundos, y si el
-- movimiento ya terminó.
function MobMotions.Sample(motion: Motion, windUp: number, t: number): (Offset, boolean)
	if t < windUp then
		local u = math.max(t, 0) / windUp
		local offset = walk(ZERO, motion.Wind, u)
		local shake = motion.Shake
		if shake then
			offset.Roll += math.sin(t * 38) * shake * u
		end
		return offset, false
	end
	-- El golpe arranca desde la postura cargada.
	local loaded = motion.Wind[#motion.Wind] or ZERO
	local charged: Key = {
		T = 0,
		Y = loaded.Y,
		Z = loaded.Z,
		Pitch = loaded.Pitch,
		Roll = loaded.Roll,
		Yaw = loaded.Yaw,
	}
	local after = t - windUp
	local last = motion.After[#motion.After]
	local done = not motion.Hold and (last == nil or after >= last.T)
	return walk(charged, motion.After, after), done
end

return MobMotions
