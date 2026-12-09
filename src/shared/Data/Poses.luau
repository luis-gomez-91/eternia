--!strict
-- Poses provisorias: animaciones hechas en código sobre las articulaciones R15.
-- Se suman encima de la animación normal (caminar, quieto), así no la cortan.
-- Se reemplazan por animaciones reales poniendo `Animation` en la señal (Data/Feedback).
--
-- Cada clave dice, en un momento, cuánto gira cada articulación en grados {X, Y, Z}.
-- Entre claves se interpola suave; antes de la primera y después de la última
-- se vuelve a 0 (o se queda en la última, con `Hold`). Ejes en el espacio de la articulación:
--   X: hombros, codos y caderas hacia adelante y arriba; cintura, cuello y
--   raíz (Root, el cuerpo entero sobre la cadera) hacia atrás; rodillas hacia
--   atrás con X negativo.
--   Y: cintura y cuello giran a la izquierda.
--   Z: brazo derecho hacia afuera (el izquierdo hacia afuera con Z negativo).

export type Angles = { number } -- {X, Y, Z} en grados

export type Key = {
	Time: number,
	Joints: { [string]: Angles },
	-- Cuánto baja el cuerpo entero (fracción de la altura de la cadera), para
	-- caer al suelo al morir.
	Sink: number?,
	-- Arma de dos manos (Data/Stances): la mano derecha desde el medio de los
	-- hombros, en largos de brazo {derecha, arriba, atrás}, y la hoja en grados
	-- {arriba, izquierda}. Los dos brazos la siguen (Feedback/ArmReach).
	Grip: { number }?,
	Blade: { number }?,
}

export type PoseDef = {
	Duration: number,
	Keys: { Key },
	-- Momento del golpe. En los ataques de mobs, la pose se acelera o frena para
	-- que este momento caiga al final del aviso; después sigue a ritmo normal.
	Strike: number?,
	-- Se queda en la última clave (muerte).
	Hold: boolean?,
}

local Poses: { [string]: PoseDef } = {
	-- Garrotazo del Goblin: levanta el garrote atrás durante el aviso (se lee a
	-- 15 studs, GUIA-VISUAL-TECNICA) y baja de golpe al terminar.
	GoblinClub = {
		Duration = 1.15,
		Strike = 0.7,
		Keys = {
			{
				Time = 0.55,
				Joints = {
					Waist = { 15, 25, 0 },
					RightShoulder = { 150, 0, 25 },
					RightElbow = { 50, 0, 0 },
					Neck = { -10, 0, 0 },
				},
			},
			{
				Time = 0.65,
				Joints = {
					Waist = { 18, 28, 0 },
					RightShoulder = { 160, 0, 25 },
					RightElbow = { 55, 0, 0 },
					Neck = { -10, 0, 0 },
				},
			},
			{
				Time = 0.8,
				Joints = {
					Waist = { -25, -20, 0 },
					RightShoulder = { 40, 0, -10 },
					RightElbow = { 5, 0, 0 },
					Neck = { 10, 0, 0 },
				},
			},
			{
				Time = 0.95,
				Joints = {
					Waist = { -20, -15, 0 },
					RightShoulder = { 35, 0, -5 },
					RightElbow = { 10, 0, 0 },
				},
			},
		},
	},

	-- Clavar el estandarte: lo alza con las dos manos y lo hunde.
	GoblinPlant = {
		Duration = 1.55,
		Strike = 1.2,
		Keys = {
			{
				Time = 0.8,
				Joints = {
					Waist = { 14, 0, 0 },
					RightShoulder = { 165, 0, 12 },
					LeftShoulder = { 160, 0, -12 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
			{
				Time = 1.3,
				Joints = {
					Waist = { -35, 0, 0 },
					RightShoulder = { 35, 0, -5 },
					LeftShoulder = { 35, 0, 5 },
				},
			},
		},
	},

	-- Tajo de derecha a izquierda
	WarriorSlashRight = {
		Duration = 0.42,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 75, 0, 55 },
					RightWrist = { -20, 0, 0 },
					RightElbow = { 35, 0, 0 },
				},
			},
			{
				Time = 0.2,
				Joints = {
					Waist = { 0, 40, 0 },
					RightShoulder = { 85, 0, -35 },
					RightWrist = { -65, 0, 0 },
					RightElbow = { 5, 0, 0 },
				},
			},
			{
				Time = 0.28,
				Joints = {
					Waist = { 0, 35, 0 },
					RightShoulder = { 80, 0, -30 },
					RightWrist = { -55, 0, 0 },
					RightElbow = { 10, 0, 0 },
				},
			},
		},
	},

	-- Revés de izquierda a derecha
	WarriorSlashLeft = {
		Duration = 0.42,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { 0, 35, 0 },
					RightShoulder = { 80, 0, -40 },
					RightWrist = { -20, 0, 0 },
					RightElbow = { 45, 0, 0 },
				},
			},
			{
				Time = 0.2,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 75, 0, 60 },
					RightWrist = { -65, 0, 0 },
					RightElbow = { 5, 0, 0 },
				},
			},
			{
				Time = 0.28,
				Joints = {
					Waist = { 0, -35, 0 },
					RightShoulder = { 70, 0, 55 },
					RightWrist = { -55, 0, 0 },
					RightElbow = { 10, 0, 0 },
				},
			},
		},
	},

	-- Golpe de arriba hacia abajo con las dos manos (cierre del combo)
	WarriorOverhead = {
		Duration = 0.7,
		Keys = {
			{
				Time = 0.18,
				Joints = {
					Waist = { 12, 0, 0 },
					RightShoulder = { 165, 0, 10 },
					LeftShoulder = { 155, 0, -15 },
					RightElbow = { 30, 0, 0 },
					LeftElbow = { 30, 0, 0 },
				},
			},
			{
				Time = 0.3,
				Joints = {
					Waist = { -28, 0, 0 },
					RightShoulder = { 45, 0, -5 },
					LeftShoulder = { 50, 0, 20 },
					RightElbow = { 5, 0, 0 },
					LeftElbow = { 5, 0, 0 },
				},
			},
			{
				Time = 0.48,
				Joints = {
					Waist = { -22, 0, 0 },
					RightShoulder = { 40, 0, -5 },
					LeftShoulder = { 45, 0, 20 },
				},
			},
		},
	},

	-- Tajo: giro amplio de 180°
	WarriorCleave = {
		Duration = 0.55,
		Keys = {
			{
				Time = 0.1,
				Joints = {
					Waist = { 0, -70, 0 },
					RightShoulder = { 70, 0, 75 },
					RightElbow = { 20, 0, 0 },
					LeftShoulder = { 30, 0, -20 },
				},
			},
			{
				Time = 0.26,
				Joints = {
					Waist = { 0, 75, 0 },
					RightShoulder = { 85, 0, -45 },
					RightElbow = { 0, 0, 0 },
					LeftShoulder = { 20, 0, -40 },
				},
			},
			{
				Time = 0.36,
				Joints = {
					Waist = { 0, 65, 0 },
					RightShoulder = { 80, 0, -40 },
				},
			},
		},
	},

	-- Grito de batalla: brazos arriba, pecho afuera, cabeza atrás
	WarriorShout = {
		Duration = 0.9,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { 14, 0, 0 },
					Neck = { 22, 0, 0 },
					RightShoulder = { 140, 0, 45 },
					LeftShoulder = { 140, 0, -45 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 12, 0, 0 },
					Neck = { 18, 0, 0 },
					RightShoulder = { 135, 0, 50 },
					LeftShoulder = { 135, 0, -50 },
					RightElbow = { 30, 0, 0 },
					LeftElbow = { 30, 0, 0 },
				},
			},
		},
	},

	-- Embestida: cuerpo adelante, espada atrás, golpe al llegar
	WarriorCharge = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { -35, 0, 25 },
					LeftShoulder = { 45, 0, -10 },
				},
			},
			{
				Time = 0.32,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { -35, 0, 25 },
					LeftShoulder = { 45, 0, -10 },
				},
			},
			{
				Time = 0.42,
				Joints = {
					Waist = { -20, 25, 0 },
					RightShoulder = { 95, 0, -20 },
					LeftShoulder = { 20, 0, -20 },
				},
			},
		},
	},

	-- Warrior con mandoble (Data/Stances): los brazos siguen a la empuñadura.
	-- Tajo amplio de derecha a izquierda
	GreatSlashRight = {
		Duration = 0.62,
		Keys = {
			{
				Time = 0.14,
				Joints = { Waist = { 0, -50, 0 } },
				Grip = { 0.25, -0.05, -0.5 },
				Blade = { 35, -75 },
			},
			{
				Time = 0.3,
				Joints = { Waist = { -8, 45, 0 } },
				Grip = { -0.05, -0.2, -0.7 },
				Blade = { 0, 35 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -6, 40, 0 } },
				Grip = { -0.05, -0.25, -0.65 },
				Blade = { -5, 50 },
			},
		},
	},

	-- Revés amplio de izquierda a derecha
	GreatSlashLeft = {
		Duration = 0.62,
		Keys = {
			{
				Time = 0.14,
				Joints = { Waist = { 0, 50, 0 } },
				Grip = { -0.15, -0.05, -0.5 },
				Blade = { 35, 75 },
			},
			{
				Time = 0.3,
				Joints = { Waist = { -8, -45, 0 } },
				Grip = { 0.1, -0.2, -0.7 },
				Blade = { 0, -35 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -6, -40, 0 } },
				Grip = { 0.1, -0.25, -0.65 },
				Blade = { -5, -50 },
			},
		},
	},

	-- De arriba hacia abajo, con todo el cuerpo
	GreatOverhead = {
		Duration = 0.95,
		Keys = {
			{
				Time = 0.24,
				Joints = { Waist = { 16, 0, 0 } },
				Grip = { 0.05, 0.5, -0.4 },
				Blade = { 140, 0 },
			},
			{
				Time = 0.38,
				Joints = { Waist = { -34, 0, 0 } },
				Grip = { 0.05, -0.3, -0.7 },
				Blade = { 0, 0 },
			},
			{
				Time = 0.65,
				Joints = { Waist = { -28, 0, 0 } },
				Grip = { 0.05, -0.35, -0.65 },
				Blade = { -5, 0 },
			},
		},
	},

	-- Tajo: giro amplio de 180°
	GreatCleave = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.12,
				Joints = { Waist = { 0, -70, 0 } },
				Grip = { 0.25, -0.2, -0.5 },
				Blade = { 5, -80 },
			},
			{
				Time = 0.3,
				Joints = { Waist = { -5, 70, 0 } },
				Grip = { -0.05, -0.2, -0.7 },
				Blade = { 0, 45 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -5, 62, 0 } },
				Grip = { -0.05, -0.2, -0.65 },
				Blade = { 0, 55 },
			},
		},
	},

	-- Embestida: la hoja baja y atrás, golpe al llegar
	GreatCharge = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.08,
				Joints = { Waist = { -28, -35, 0 } },
				Grip = { 0.3, -0.5, -0.4 },
				Blade = { -15, -95 },
			},
			{
				Time = 0.32,
				Joints = { Waist = { -28, -35, 0 } },
				Grip = { 0.3, -0.5, -0.4 },
				Blade = { -15, -95 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -18, 35, 0 } },
				Grip = { 0, -0.15, -0.7 },
				Blade = { 5, 30 },
			},
		},
	},

	-- Grito con el mandoble en alto
	GreatShout = {
		Duration = 0.9,
		Keys = {
			{
				Time = 0.15,
				Joints = { Waist = { 14, 0, 0 }, Neck = { 22, 0, 0 } },
				Grip = { 0.05, 0.45, -0.5 },
				Blade = { 80, 0 },
			},
			{
				Time = 0.6,
				Joints = { Waist = { 12, 0, 0 }, Neck = { 18, 0, 0 } },
				Grip = { 0.05, 0.4, -0.5 },
				Blade = { 80, 0 },
			},
		},
	},

	-- Esquivar con la hoja pegada al cuerpo
	GreatDodge = {
		Duration = 0.32,
		Keys = {
			{
				Time = 0.06,
				Joints = { Waist = { -25, 0, 0 } },
				Grip = { 0.1, -0.4, -0.5 },
				Blade = { 75, 0 },
			},
			{
				Time = 0.2,
				Joints = { Waist = { -20, 0, 0 } },
				Grip = { 0.1, -0.4, -0.5 },
				Blade = { 75, 0 },
			},
		},
	},

	-- Paladín con martillo de dos manos (Data/Stances, "Hammer"): pesado, con más
	-- preparación. Golpe en diagonal, de arriba a la derecha hacia la izquierda
	HammerSwing = {
		Duration = 0.75,
		Keys = {
			{
				Time = 0.2,
				Joints = { Waist = { 8, -50, 0 } },
				Grip = { 0.3, 0.1, -0.45 },
				Blade = { 75, -70 },
			},
			{
				Time = 0.36,
				Joints = { Waist = { -14, 42, 0 } },
				Grip = { -0.05, -0.3, -0.7 },
				Blade = { -8, 35 },
			},
			{
				Time = 0.5,
				Joints = { Waist = { -12, 38, 0 } },
				Grip = { -0.05, -0.35, -0.65 },
				Blade = { -12, 48 },
			},
		},
	},

	-- De arriba al suelo, con todo el peso
	HammerSmash = {
		Duration = 1.05,
		Keys = {
			{
				Time = 0.28,
				Joints = { Waist = { 18, 0, 0 } },
				Grip = { 0.05, 0.5, -0.35 },
				Blade = { 150, 0 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -38, 0, 0 } },
				Grip = { 0.05, -0.35, -0.7 },
				Blade = { -8, 0 },
			},
			{
				Time = 0.74,
				Joints = { Waist = { -32, 0, 0 } },
				Grip = { 0.05, -0.4, -0.65 },
				Blade = { -12, 0 },
			},
		},
	},

	-- Hechizo hacia adelante: apunta con la cabeza del martillo
	HammerPoint = {
		Duration = 0.6,
		Keys = {
			{
				Time = 0.1,
				Joints = { Waist = { 4, -15, 0 } },
				Grip = { 0.2, -0.2, -0.4 },
				Blade = { 45, 0 },
			},
			{
				Time = 0.22,
				Joints = { Waist = { -8, 8, 0 } },
				Grip = { 0.05, -0.15, -0.75 },
				Blade = { 10, 0 },
			},
			{
				Time = 0.38,
				Joints = { Waist = { -6, 6, 0 } },
				Grip = { 0.05, -0.15, -0.72 },
				Blade = { 12, 0 },
			},
		},
	},

	-- Curación: el martillo de pie y en alto
	HammerRaise = {
		Duration = 0.85,
		Keys = {
			{
				Time = 0.25,
				Joints = { Waist = { 8, 0, 0 }, Neck = { 12, 0, 0 } },
				Grip = { 0.05, 0.25, -0.55 },
				Blade = { 88, 0 },
			},
			{
				Time = 0.6,
				Joints = { Waist = { 8, 0, 0 }, Neck = { 12, 0, 0 } },
				Grip = { 0.05, 0.28, -0.55 },
				Blade = { 88, 0 },
			},
		},
	},

	-- Carga: el martillo de pie delante del pecho
	HammerChannel = {
		Duration = 2.4,
		Keys = {
			{
				Time = 0.2,
				Joints = { Neck = { -10, 0, 0 } },
				Grip = { 0.05, -0.25, -0.6 },
				Blade = { 88, 0 },
			},
			{
				Time = 2.1,
				Joints = { Neck = { -10, 0, 0 } },
				Grip = { 0.05, -0.2, -0.6 },
				Blade = { 88, 0 },
			},
		},
	},

	-- Warrior con dos armas (Data/Stances): una hoja pega y la otra queda lista.
	-- Tajo de la derecha hacia adentro
	DualSlashRight = {
		Duration = 0.34,
		Keys = {
			{
				Time = 0.07,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 75, 0, 55 },
					RightElbow = { 35, 0, 0 },
					RightWrist = { -20, 0, 0 },
					LeftShoulder = { 25, 0, -25 },
					LeftElbow = { 50, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.16,
				Joints = {
					Waist = { -5, 35, 0 },
					RightShoulder = { 85, 0, -35 },
					RightElbow = { 5, 0, 0 },
					RightWrist = { -65, 0, 0 },
					LeftShoulder = { 20, 0, -45 },
					LeftElbow = { 55, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.22,
				Joints = {
					Waist = { -5, 30, 0 },
					RightShoulder = { 80, 0, -30 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { -55, 0, 0 },
					LeftShoulder = { 20, 0, -45 },
					LeftElbow = { 55, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
		},
	},

	-- Tajo de la izquierda hacia adentro
	DualSlashLeft = {
		Duration = 0.34,
		Keys = {
			{
				Time = 0.07,
				Joints = {
					Waist = { 0, 40, 0 },
					RightShoulder = { 25, 0, 25 },
					RightElbow = { 50, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { 75, 0, -55 },
					LeftElbow = { 35, 0, 0 },
					LeftWrist = { -20, 0, 0 },
				},
			},
			{
				Time = 0.16,
				Joints = {
					Waist = { -5, -35, 0 },
					RightShoulder = { 20, 0, 45 },
					RightElbow = { 55, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { 85, 0, 35 },
					LeftElbow = { 5, 0, 0 },
					LeftWrist = { -65, 0, 0 },
				},
			},
			{
				Time = 0.22,
				Joints = {
					Waist = { -5, -30, 0 },
					RightShoulder = { 20, 0, 45 },
					RightElbow = { 55, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { 80, 0, 30 },
					LeftElbow = { 10, 0, 0 },
					LeftWrist = { -55, 0, 0 },
				},
			},
		},
	},

	-- Revés de la derecha hacia afuera
	DualBackhand = {
		Duration = 0.34,
		Keys = {
			{
				Time = 0.07,
				Joints = {
					Waist = { 0, 35, 0 },
					RightShoulder = { 80, 0, -40 },
					RightElbow = { 45, 0, 0 },
					RightWrist = { -20, 0, 0 },
					LeftShoulder = { 25, 0, -25 },
					LeftElbow = { 50, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.16,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 75, 0, 60 },
					RightElbow = { 5, 0, 0 },
					RightWrist = { -65, 0, 0 },
					LeftShoulder = { 40, 0, -10 },
					LeftElbow = { 60, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.22,
				Joints = {
					Waist = { 0, -35, 0 },
					RightShoulder = { 70, 0, 55 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { -55, 0, 0 },
					LeftShoulder = { 40, 0, -10 },
					LeftElbow = { 60, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
		},
	},

	-- Las dos hojas a la vez, de afuera hacia adentro, cruzadas
	DualCross = {
		Duration = 0.5,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Waist = { 12, 0, 0 },
					RightShoulder = { 95, 0, 80 },
					RightElbow = { 30, 0, 0 },
					RightWrist = { -20, 0, 0 },
					LeftShoulder = { 95, 0, -80 },
					LeftElbow = { 30, 0, 0 },
					LeftWrist = { -20, 0, 0 },
				},
			},
			{
				Time = 0.24,
				Joints = {
					Waist = { -22, 0, 0 },
					RightShoulder = { 75, 0, -25 },
					RightElbow = { 5, 0, 0 },
					RightWrist = { -60, 0, 0 },
					LeftShoulder = { 65, 0, 25 },
					LeftElbow = { 5, 0, 0 },
					LeftWrist = { -60, 0, 0 },
				},
			},
			{
				Time = 0.34,
				Joints = {
					Waist = { -18, 0, 0 },
					RightShoulder = { 70, 0, -22 },
					RightElbow = { 8, 0, 0 },
					RightWrist = { -55, 0, 0 },
					LeftShoulder = { 60, 0, 22 },
					LeftElbow = { 8, 0, 0 },
					LeftWrist = { -55, 0, 0 },
				},
			},
		},
	},

	-- Las dos hojas de arriba hacia abajo
	DualOverhead = {
		Duration = 0.7,
		Keys = {
			{
				Time = 0.18,
				Joints = {
					Waist = { 14, 0, 0 },
					RightShoulder = { 165, 0, 15 },
					RightElbow = { 30, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { 165, 0, -15 },
					LeftElbow = { 30, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.3,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { 50, 0, 5 },
					RightElbow = { 5, 0, 0 },
					RightWrist = { -45, 0, 0 },
					LeftShoulder = { 50, 0, -5 },
					LeftElbow = { 5, 0, 0 },
					LeftWrist = { -45, 0, 0 },
				},
			},
			{
				Time = 0.48,
				Joints = {
					Waist = { -24, 0, 0 },
					RightShoulder = { 45, 0, 5 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { -40, 0, 0 },
					LeftShoulder = { 45, 0, -5 },
					LeftElbow = { 10, 0, 0 },
					LeftWrist = { -40, 0, 0 },
				},
			},
		},
	},

	-- Giro amplio con las dos hojas abiertas
	DualCleave = {
		Duration = 0.55,
		Keys = {
			{
				Time = 0.1,
				Joints = {
					Waist = { 0, -70, 0 },
					RightShoulder = { 75, 0, 75 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { -60, 0, 0 },
					LeftShoulder = { 70, 0, 30 },
					LeftElbow = { 30, 0, 0 },
					LeftWrist = { -60, 0, 0 },
				},
			},
			{
				Time = 0.26,
				Joints = {
					Waist = { -5, 75, 0 },
					RightShoulder = { 85, 0, -30 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { -60, 0, 0 },
					LeftShoulder = { 75, 0, -75 },
					LeftElbow = { 5, 0, 0 },
					LeftWrist = { -60, 0, 0 },
				},
			},
			{
				Time = 0.36,
				Joints = {
					Waist = { -5, 65, 0 },
					RightShoulder = { 80, 0, -25 },
					RightElbow = { 15, 0, 0 },
					RightWrist = { -55, 0, 0 },
					LeftShoulder = { 70, 0, -70 },
					LeftElbow = { 10, 0, 0 },
					LeftWrist = { -55, 0, 0 },
				},
			},
		},
	},

	-- Embestida con las hojas atrás, que se cierran al llegar
	DualCharge = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { -35, 0, 30 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { -35, 0, -30 },
					LeftElbow = { 10, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.32,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { -35, 0, 30 },
					RightElbow = { 10, 0, 0 },
					RightWrist = { 0, 0, 0 },
					LeftShoulder = { -35, 0, -30 },
					LeftElbow = { 10, 0, 0 },
					LeftWrist = { 0, 0, 0 },
				},
			},
			{
				Time = 0.42,
				Joints = {
					Waist = { -20, 0, 0 },
					RightShoulder = { 85, 0, -20 },
					RightElbow = { 5, 0, 0 },
					RightWrist = { -60, 0, 0 },
					LeftShoulder = { 75, 0, 20 },
					LeftElbow = { 5, 0, 0 },
					LeftWrist = { -60, 0, 0 },
				},
			},
		},
	},

	-- Warrior con escudo (Data/Stances): el brazo izquierdo parte de la guardia.
	-- Golpe de escudo: lo recoge y lo empuja al frente
	ShieldBash = {
		Duration = 0.55,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Waist = { 5, 45, 0 },
					LeftShoulder = { 10, 0, 10 },
					LeftElbow = { 80, 0, 0 },
					RightShoulder = { -10, 0, 20 },
				},
			},
			{
				Time = 0.25,
				Joints = {
					Waist = { -12, -45, 0 },
					LeftShoulder = { 75, 0, 15 },
					LeftElbow = { 20, 0, 0 },
					RightShoulder = { -25, 0, 25 },
				},
			},
			{
				Time = 0.36,
				Joints = {
					Waist = { -10, -40, 0 },
					LeftShoulder = { 72, 0, 15 },
					LeftElbow = { 22, 0, 0 },
					RightShoulder = { -20, 0, 25 },
				},
			},
		},
	},

	-- Embestida detrás del escudo y tajo al llegar
	ShieldCharge = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { -28, -20, 0 },
					LeftShoulder = { 60, 0, 20 },
					LeftElbow = { 40, 0, 0 },
					RightShoulder = { -35, 0, 25 },
				},
			},
			{
				Time = 0.32,
				Joints = {
					Waist = { -28, -20, 0 },
					LeftShoulder = { 60, 0, 20 },
					LeftElbow = { 40, 0, 0 },
					RightShoulder = { -35, 0, 25 },
				},
			},
			{
				Time = 0.42,
				Joints = {
					Waist = { -18, 25, 0 },
					LeftShoulder = { 35, 0, 10 },
					LeftElbow = { 55, 0, 0 },
					RightShoulder = { 95, 0, -20 },
				},
			},
		},
	},

	-- Se planta con el escudo en alto
	ShieldRaise = {
		Duration = 0.9,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { -12, 0, 0 },
					LeftShoulder = { 70, 0, 20 },
					LeftElbow = { 35, 0, 0 },
					RightShoulder = { -15, 0, 20 },
					RightElbow = { 50, 0, 0 },
				},
			},
			{
				Time = 0.65,
				Joints = {
					Waist = { -12, 0, 0 },
					LeftShoulder = { 70, 0, 20 },
					LeftElbow = { 35, 0, 0 },
					RightShoulder = { -15, 0, 20 },
					RightElbow = { 50, 0, 0 },
				},
			},
		},
	},

	-- Esquivar: agachado hacia adelante, brazos atrás
	Dodge = {
		Duration = 0.32,
		Keys = {
			{
				Time = 0.06,
				Joints = {
					Waist = { -25, 0, 0 },
					RightShoulder = { -30, 0, 15 },
					LeftShoulder = { -30, 0, -15 },
				},
			},
			{
				Time = 0.2,
				Joints = {
					Waist = { -20, 0, 0 },
					RightShoulder = { -25, 0, 15 },
					LeftShoulder = { -25, 0, -15 },
				},
			},
		},
	},

	-- Paladín: maza en diagonal, de arriba a la derecha hacia abajo a la izquierda
	PaladinSwing = {
		Duration = 0.5,
		Keys = {
			{
				Time = 0.1,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 135, 0, 55 },
					RightElbow = { 40, 0, 0 },
				},
			},
			{
				Time = 0.24,
				Joints = {
					Waist = { -10, 35, 0 },
					RightShoulder = { 65, 0, -30 },
					RightElbow = { 5, 0, 0 },
				},
			},
			{
				Time = 0.34,
				Joints = {
					Waist = { -8, 30, 0 },
					RightShoulder = { 60, 0, -25 },
					RightElbow = { 10, 0, 0 },
				},
			},
		},
	},

	-- Consagración: maza arriba con las dos manos y golpe al suelo
	PaladinSlam = {
		Duration = 0.85,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { 12, 0, 0 },
					RightShoulder = { 165, 0, 10 },
					LeftShoulder = { 160, 0, -10 },
					RightElbow = { 30, 0, 0 },
					LeftElbow = { 30, 0, 0 },
				},
			},
			{
				Time = 0.3,
				Joints = {
					Waist = { -38, 0, 0 },
					RightShoulder = { 30, 0, -5 },
					LeftShoulder = { 35, 0, 15 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { -32, 0, 0 },
					RightShoulder = { 28, 0, -5 },
					LeftShoulder = { 32, 0, 15 },
				},
			},
		},
	},

	-- Hechizo con la mano derecha al frente (proyectiles y rayos)
	CastRight = {
		Duration = 0.45,
		Keys = {
			{
				Time = 0.06,
				Joints = {
					Waist = { 0, -10, 0 },
					RightShoulder = { 60, 0, 30 },
					RightElbow = { 70, 0, 0 },
				},
			},
			{
				Time = 0.15,
				Joints = {
					Waist = { -5, 18, 0 },
					RightShoulder = { 95, 0, 0 },
					RightElbow = { 0, 0, 0 },
				},
			},
			{
				Time = 0.28,
				Joints = {
					Waist = { -4, 15, 0 },
					RightShoulder = { 90, 0, 0 },
					RightElbow = { 5, 0, 0 },
				},
			},
		},
	},

	-- Empuje con las dos manos (Orbe arcano)
	CastPush = {
		Duration = 0.7,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Waist = { 8, 0, 0 },
					RightShoulder = { 40, 0, 25 },
					LeftShoulder = { 40, 0, -25 },
					RightElbow = { 90, 0, 0 },
					LeftElbow = { 90, 0, 0 },
				},
			},
			{
				Time = 0.28,
				Joints = {
					Waist = { -12, 0, 0 },
					RightShoulder = { 95, 0, -12 },
					LeftShoulder = { 95, 0, 12 },
					RightElbow = { 0, 0, 0 },
					LeftElbow = { 0, 0, 0 },
				},
			},
			{
				Time = 0.45,
				Joints = {
					Waist = { -10, 0, 0 },
					RightShoulder = { 90, 0, -10 },
					LeftShoulder = { 90, 0, 10 },
				},
			},
		},
	},

	-- Mano derecha arriba y lanzamiento al frente (Bola de fuego, Castigo)
	CastOverhead = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { 8, -12, 0 },
					RightShoulder = { 170, 0, 15 },
					RightElbow = { 40, 0, 0 },
					LeftShoulder = { 40, 0, -15 },
				},
			},
			{
				Time = 0.32,
				Joints = {
					Waist = { -15, 15, 0 },
					RightShoulder = { 85, 0, -5 },
					RightElbow = { 0, 0, 0 },
					LeftShoulder = { 20, 0, -10 },
				},
			},
			{
				Time = 0.45,
				Joints = {
					Waist = { -12, 12, 0 },
					RightShoulder = { 80, 0, -5 },
				},
			},
		},
	},

	-- Brazos arriba y abiertos (curaciones, Nova sagrada)
	CastRaise = {
		Duration = 0.9,
		Keys = {
			{
				Time = 0.2,
				Joints = {
					Waist = { 8, 0, 0 },
					Neck = { 15, 0, 0 },
					RightShoulder = { 150, 0, 35 },
					LeftShoulder = { 150, 0, -35 },
					RightElbow = { 15, 0, 0 },
					LeftElbow = { 15, 0, 0 },
				},
			},
			{
				Time = 0.65,
				Joints = {
					Waist = { 6, 0, 0 },
					Neck = { 12, 0, 0 },
					RightShoulder = { 145, 0, 40 },
					LeftShoulder = { 145, 0, -40 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 20, 0, 0 },
				},
			},
		},
	},

	-- Canalizar con las dos manos al frente (Drenar vida)
	CastChannel = {
		Duration = 2.4,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { -8, 0, 0 },
					RightShoulder = { 90, 0, -5 },
					LeftShoulder = { 80, 0, 5 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
			{
				Time = 2.1,
				Joints = {
					Waist = { -10, 0, 0 },
					RightShoulder = { 92, 0, -5 },
					LeftShoulder = { 82, 0, 5 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
		},
	},

	-- Ranger: arco al frente con la izquierda, la derecha tensa la cuerda
	BowShot = {
		Duration = 0.45,
		Keys = {
			{
				Time = 0.07,
				Joints = {
					Waist = { 0, -25, 0 },
					LeftShoulder = { 90, 25, 0 },
					RightShoulder = { 90, 0, -30 },
					RightElbow = { 110, 0, 0 },
				},
			},
			{
				Time = 0.16,
				Joints = {
					Waist = { 0, -25, 0 },
					LeftShoulder = { 90, 25, 0 },
					RightShoulder = { 90, 0, 10 },
					RightElbow = { 40, 0, 0 },
				},
			},
			{
				Time = 0.28,
				Joints = {
					Waist = { 0, -20, 0 },
					LeftShoulder = { 85, 20, 0 },
					RightShoulder = { 70, 0, 15 },
					RightElbow = { 30, 0, 0 },
				},
			},
		},
	},

	-- Disparo potente: la misma postura con la cuerda tensa más tiempo
	BowPower = {
		Duration = 0.8,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { 0, -25, 0 },
					LeftShoulder = { 90, 25, 0 },
					RightShoulder = { 90, 0, -30 },
					RightElbow = { 120, 0, 0 },
				},
			},
			{
				Time = 0.42,
				Joints = {
					Waist = { -4, -28, 0 },
					LeftShoulder = { 92, 25, 0 },
					RightShoulder = { 92, 0, -32 },
					RightElbow = { 125, 0, 0 },
				},
			},
			{
				Time = 0.5,
				Joints = {
					Waist = { 0, -25, 0 },
					LeftShoulder = { 90, 25, 0 },
					RightShoulder = { 90, 0, 15 },
					RightElbow = { 35, 0, 0 },
				},
			},
		},
	},

	-- Lluvia de flechas: apuntar hacia el cielo
	BowSky = {
		Duration = 0.75,
		Keys = {
			{
				Time = 0.15,
				Joints = {
					Waist = { 12, -25, 0 },
					LeftShoulder = { 140, 25, 0 },
					RightShoulder = { 140, 0, -30 },
					RightElbow = { 110, 0, 0 },
				},
			},
			{
				Time = 0.4,
				Joints = {
					Waist = { 14, -25, 0 },
					LeftShoulder = { 142, 25, 0 },
					RightShoulder = { 142, 0, -30 },
					RightElbow = { 115, 0, 0 },
				},
			},
			{
				Time = 0.48,
				Joints = {
					Waist = { 12, -22, 0 },
					LeftShoulder = { 140, 25, 0 },
					RightShoulder = { 140, 0, 15 },
					RightElbow = { 35, 0, 0 },
				},
			},
		},
	},

	-- Ballesta (Data/Stances, "Crossbow"): apuntada al frente con los dos brazos;
	-- al disparar patea hacia atrás y arriba, y baja para cargar otro virote.
	CrossbowShot = {
		Duration = 0.65,
		Keys = {
			{
				Time = 0.05,
				Joints = { Waist = { 0, 0, 0 } },
				Grip = { 0.2, -0.12, -0.6 },
				Blade = { 0, 0 },
			},
			{
				Time = 0.13,
				Joints = { Waist = { 5, 0, 0 } },
				Grip = { 0.2, -0.1, -0.42 },
				Blade = { 14, 0 },
			},
			{
				Time = 0.35,
				Joints = { Waist = { -3, 0, 0 } },
				Grip = { 0.2, -0.45, -0.45 },
				Blade = { -20, 12 },
			},
		},
	},

	-- Disparo potente: apunta más tiempo y patea más fuerte
	CrossbowPower = {
		Duration = 0.8,
		Keys = {
			{
				Time = 0.12,
				Joints = { Waist = { -4, 0, 0 }, Neck = { -4, 0, 0 } },
				Grip = { 0.2, -0.08, -0.6 },
				Blade = { 0, 0 },
			},
			{
				Time = 0.42,
				Joints = { Waist = { -5, 0, 0 }, Neck = { -5, 0, 0 } },
				Grip = { 0.2, -0.06, -0.62 },
				Blade = { 0, 0 },
			},
			{
				Time = 0.5,
				Joints = { Waist = { 10, 0, 0 } },
				Grip = { 0.2, 0, -0.35 },
				Blade = { 25, 0 },
			},
		},
	},

	-- Lluvia de flechas con ballesta: hacia el cielo
	CrossbowSky = {
		Duration = 0.75,
		Keys = {
			{
				Time = 0.15,
				Joints = { Waist = { 12, 0, 0 } },
				Grip = { 0.2, 0.1, -0.55 },
				Blade = { 55, 0 },
			},
			{
				Time = 0.4,
				Joints = { Waist = { 14, 0, 0 } },
				Grip = { 0.2, 0.12, -0.55 },
				Blade = { 57, 0 },
			},
			{
				Time = 0.48,
				Joints = { Waist = { 8, 0, 0 } },
				Grip = { 0.2, 0, -0.45 },
				Blade = { 68, 0 },
			},
		},
	},

	-- Fénix: vuela un trecho con los brazos abiertos como alas, que aletean,
	-- el cuerpo echado adelante y las piernas atrás.
	PhoenixFlight = {
		Duration = 1.3,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Root = { -25, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 15, 0, 125 },
					LeftShoulder = { 15, 0, -125 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 10, 0, 0 },
					RightHip = { -25, 0, 0 },
					LeftHip = { -15, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -20, 0, 0 },
				},
			},
			{
				Time = 0.35,
				Joints = {
					Root = { -25, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 15, 0, 70 },
					LeftShoulder = { 15, 0, -70 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
					RightHip = { -25, 0, 0 },
					LeftHip = { -15, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -20, 0, 0 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Root = { -25, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 15, 0, 130 },
					LeftShoulder = { 15, 0, -130 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 10, 0, 0 },
					RightHip = { -25, 0, 0 },
					LeftHip = { -15, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -20, 0, 0 },
				},
			},
			{
				Time = 0.85,
				Joints = {
					Root = { -25, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 15, 0, 75 },
					LeftShoulder = { 15, 0, -75 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
					RightHip = { -25, 0, 0 },
					LeftHip = { -15, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -20, 0, 0 },
				},
			},
			{
				Time = 1.1,
				Joints = {
					Root = { -25, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 15, 0, 120 },
					LeftShoulder = { 15, 0, -120 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 10, 0, 0 },
					RightHip = { -25, 0, 0 },
					LeftHip = { -15, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -20, 0, 0 },
				},
			},
		},
	},

	-- Retirada: salto hacia atrás, cuerpo echado atrás y brazos al frente
	LeapBack = {
		Duration = 0.45,
		Keys = {
			{
				Time = 0.08,
				Joints = {
					Waist = { 22, 0, 0 },
					RightShoulder = { 60, 0, 30 },
					LeftShoulder = { 60, 0, -30 },
				},
			},
			{
				Time = 0.3,
				Joints = {
					Waist = { 15, 0, 0 },
					RightShoulder = { 50, 0, 30 },
					LeftShoulder = { 50, 0, -30 },
				},
			},
		},
	},
	-- Mobs de forma humana (rig R15): un gesto por tipo de movimiento
	-- (Data/MobMotions.RigPoses). Hasta `Strike` es la preparación, que se
	-- estira a lo que dura el aviso; el golpe cae en `Strike`.

	-- Tajo de lado (cimitarra, cetro, cuchillo): gira el torso atrás con el
	-- arma abierta y cruza de derecha a izquierda.
	MobSlash = {
		Duration = 1.05,
		Strike = 0.6,
		Keys = {
			{
				Time = 0.5,
				Joints = {
					Waist = { 5, -35, 0 },
					RightShoulder = { 95, 0, 70 },
					RightElbow = { 35, 0, 0 },
					LeftShoulder = { 30, 0, -20 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 0, -40, 0 },
					RightShoulder = { 100, 0, 75 },
					RightElbow = { 30, 0, 0 },
					LeftShoulder = { 30, 0, -20 },
				},
			},
			{
				Time = 0.72,
				Joints = {
					Waist = { -12, 35, 0 },
					RightShoulder = { 85, 0, -35 },
					RightElbow = { 5, 0, 0 },
					LeftShoulder = { 15, 0, -30 },
				},
			},
			{
				Time = 0.85,
				Joints = {
					Waist = { -8, 28, 0 },
					RightShoulder = { 70, 0, -30 },
					RightElbow = { 10, 0, 0 },
				},
			},
		},
	},

	-- Hechizo o disparo al frente: lleva la mano atrás junto al hombro y la
	-- empuja con la otra al lado.
	MobCast = {
		Duration = 1,
		Strike = 0.6,
		Keys = {
			{
				Time = 0.5,
				Joints = {
					Waist = { 8, -15, 0 },
					RightShoulder = { 70, 0, 35 },
					RightElbow = { 100, 0, 0 },
					LeftShoulder = { 50, 0, -15 },
					LeftElbow = { 40, 0, 0 },
					Neck = { -5, 0, 0 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 10, -18, 0 },
					RightShoulder = { 75, 0, 38 },
					RightElbow = { 105, 0, 0 },
					LeftShoulder = { 55, 0, -15 },
					LeftElbow = { 40, 0, 0 },
				},
			},
			{
				Time = 0.7,
				Joints = {
					Waist = { -12, 12, 0 },
					RightShoulder = { 95, 0, -8 },
					RightElbow = { 0, 0, 0 },
					LeftShoulder = { 30, 0, -20 },
				},
			},
			{
				Time = 0.85,
				Joints = {
					Waist = { -8, 8, 0 },
					RightShoulder = { 85, 0, -5 },
					RightElbow = { 5, 0, 0 },
				},
			},
		},
	},

	-- Golpe al suelo: alza los dos brazos sobre la cabeza y cae con el cuerpo
	-- encima, doblando las rodillas.
	MobSlam = {
		Duration = 1.2,
		Strike = 0.6,
		Keys = {
			{
				Time = 0.5,
				Joints = {
					Waist = { 18, 0, 0 },
					Neck = { 10, 0, 0 },
					RightShoulder = { 165, 0, 15 },
					LeftShoulder = { 165, 0, -15 },
					RightElbow = { 30, 0, 0 },
					LeftElbow = { 30, 0, 0 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 22, 0, 0 },
					Neck = { 12, 0, 0 },
					RightShoulder = { 175, 0, 15 },
					LeftShoulder = { 175, 0, -15 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
			{
				Time = 0.7,
				Joints = {
					Waist = { -35, 0, 0 },
					Neck = { -10, 0, 0 },
					RightShoulder = { 45, 0, 10 },
					LeftShoulder = { 45, 0, -10 },
					RightElbow = { 10, 0, 0 },
					LeftElbow = { 10, 0, 0 },
					RightHip = { 30, 0, 0 },
					LeftHip = { 30, 0, 0 },
					RightKnee = { -40, 0, 0 },
					LeftKnee = { -40, 0, 0 },
				},
				Sink = 0.15,
			},
			{
				Time = 0.95,
				Joints = {
					Waist = { -30, 0, 0 },
					RightShoulder = { 40, 0, 10 },
					LeftShoulder = { 40, 0, -10 },
					RightHip = { 25, 0, 0 },
					LeftHip = { 25, 0, 0 },
					RightKnee = { -35, 0, 0 },
					LeftKnee = { -35, 0, 0 },
				},
				Sink = 0.12,
			},
		},
	},

	-- Lanzar varias cosas (cepos, rocas, orbes): brazo derecho atrás y arriba,
	-- y suelta hacia adelante.
	MobThrow = {
		Duration = 1,
		Strike = 0.6,
		Keys = {
			{
				Time = 0.5,
				Joints = {
					Waist = { 12, -25, 0 },
					RightShoulder = { 160, 0, 30 },
					RightElbow = { 70, 0, 0 },
					LeftShoulder = { 60, 0, -20 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 14, -28, 0 },
					RightShoulder = { 165, 0, 32 },
					RightElbow = { 75, 0, 0 },
					LeftShoulder = { 60, 0, -20 },
				},
			},
			{
				Time = 0.72,
				Joints = {
					Waist = { -18, 20, 0 },
					RightShoulder = { 80, 0, -10 },
					RightElbow = { 5, 0, 0 },
					LeftShoulder = { 20, 0, -15 },
				},
			},
		},
	},

	-- Llamada, rugido o invocación: abre los brazos hacia arriba y echa la
	-- cabeza atrás.
	MobCall = {
		Duration = 1.3,
		Strike = 0.5,
		Keys = {
			{
				Time = 0.4,
				Joints = {
					Waist = { 15, 0, 0 },
					Neck = { 25, 0, 0 },
					RightShoulder = { 140, 0, 50 },
					LeftShoulder = { 140, 0, -50 },
					RightElbow = { 30, 0, 0 },
					LeftElbow = { 30, 0, 0 },
				},
			},
			{
				Time = 0.5,
				Joints = {
					Waist = { 18, 0, 0 },
					Neck = { 30, 0, 0 },
					RightShoulder = { 150, 0, 55 },
					LeftShoulder = { 150, 0, -55 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 20, 0, 0 },
				},
			},
			{
				Time = 1,
				Joints = {
					Waist = { 16, 0, 0 },
					Neck = { 25, 0, 0 },
					RightShoulder = { 145, 0, 55 },
					LeftShoulder = { 145, 0, -55 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 20, 0, 0 },
				},
			},
		},
	},

	-- Escudo: cruza los brazos delante y se encoge.
	MobBrace = {
		Duration = 1.1,
		Strike = 0.5,
		Keys = {
			{
				Time = 0.4,
				Joints = {
					Waist = { -15, 0, 0 },
					Neck = { -10, 0, 0 },
					RightShoulder = { 80, 0, -40 },
					LeftShoulder = { 80, 0, 40 },
					RightElbow = { 90, 0, 0 },
					LeftElbow = { 90, 0, 0 },
					RightHip = { 15, 0, 0 },
					LeftHip = { 15, 0, 0 },
					RightKnee = { -25, 0, 0 },
					LeftKnee = { -25, 0, 0 },
				},
				Sink = 0.08,
			},
			{
				Time = 0.8,
				Joints = {
					Waist = { -12, 0, 0 },
					RightShoulder = { 75, 0, -35 },
					LeftShoulder = { 75, 0, 35 },
					RightElbow = { 85, 0, 0 },
					LeftElbow = { 85, 0, 0 },
				},
			},
		},
	},

	-- Rezo o maldición: las dos manos al frente y arriba mientras dura la barra,
	-- y bajan de golpe al soltarlo.
	MobPray = {
		Duration = 1.1,
		Strike = 0.7,
		Keys = {
			{
				Time = 0.2,
				Joints = {
					Waist = { 10, 0, 0 },
					Neck = { 15, 0, 0 },
					RightShoulder = { 120, 0, 15 },
					LeftShoulder = { 120, 0, -15 },
					RightElbow = { 25, 0, 0 },
					LeftElbow = { 25, 0, 0 },
				},
			},
			{
				Time = 0.7,
				Joints = {
					Waist = { 14, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 135, 0, 20 },
					LeftShoulder = { 135, 0, -20 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 20, 0, 0 },
				},
			},
			{
				Time = 0.82,
				Joints = {
					Waist = { -15, 0, 0 },
					Neck = { -5, 0, 0 },
					RightShoulder = { 80, 0, -10 },
					LeftShoulder = { 80, 0, 10 },
				},
			},
		},
	},

	-- Barrido ancho que cruza la sala: los dos brazos de un lado al otro.
	MobSweep = {
		Duration = 1.2,
		Strike = 0.6,
		Keys = {
			{
				Time = 0.5,
				Joints = {
					Waist = { 5, -50, 0 },
					RightShoulder = { 90, 0, 80 },
					LeftShoulder = { 90, 0, 10 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 40, 0, 0 },
				},
			},
			{
				Time = 0.6,
				Joints = {
					Waist = { 5, -55, 0 },
					RightShoulder = { 92, 0, 85 },
					LeftShoulder = { 92, 0, 10 },
					RightElbow = { 20, 0, 0 },
					LeftElbow = { 40, 0, 0 },
				},
			},
			{
				Time = 0.78,
				Joints = {
					Waist = { -10, 50, 0 },
					RightShoulder = { 90, 0, -20 },
					LeftShoulder = { 90, 0, -80 },
					RightElbow = { 40, 0, 0 },
					LeftElbow = { 20, 0, 0 },
				},
			},
		},
	},

	-- Embestida: se agacha con los brazos atrás y sale echado hacia adelante.
	MobCharge = {
		Duration = 1,
		Strike = 0.5,
		Keys = {
			{
				Time = 0.45,
				Joints = {
					Waist = { -25, 0, 0 },
					Neck = { 15, 0, 0 },
					RightShoulder = { -35, 0, 15 },
					LeftShoulder = { -35, 0, -15 },
					RightHip = { 30, 0, 0 },
					LeftHip = { 30, 0, 0 },
					RightKnee = { -40, 0, 0 },
					LeftKnee = { -40, 0, 0 },
				},
				Sink = 0.15,
			},
			{
				Time = 0.5,
				Joints = {
					Waist = { -28, 0, 0 },
					Neck = { 15, 0, 0 },
					RightShoulder = { -40, 0, 15 },
					LeftShoulder = { -40, 0, -15 },
					RightHip = { 30, 0, 0 },
					LeftHip = { 30, 0, 0 },
					RightKnee = { -40, 0, 0 },
					LeftKnee = { -40, 0, 0 },
				},
				Sink = 0.15,
			},
			{
				Time = 0.75,
				Joints = {
					Waist = { -20, 0, 0 },
					Neck = { 10, 0, 0 },
					RightShoulder = { 60, 0, 10 },
					LeftShoulder = { 60, 0, -10 },
				},
			},
		},
	},

	-- Golpe recibido: se echa atrás un instante.
	MobHurt = {
		Duration = 0.35,
		Keys = {
			{
				Time = 0.07,
				Joints = {
					Waist = { 14, 6, 0 },
					Neck = { 14, 0, 0 },
					RightShoulder = { 20, 0, 20 },
					LeftShoulder = { 20, 0, -20 },
				},
			},
		},
	},

	-- Detecta al jugador: se yergue y alza la cabeza.
	MobAlert = {
		Duration = 0.5,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Waist = { 10, 0, 0 },
					Neck = { 18, 0, 0 },
					RightShoulder = { 25, 0, 20 },
					LeftShoulder = { 25, 0, -20 },
				},
			},
		},
	},

	-- Muerte: se dobla de rodillas y cae hacia adelante; se queda en el suelo
	-- mientras se desvanece.
	MobDeath = {
		Duration = 0.9,
		Hold = true,
		Keys = {
			{
				Time = 0.12,
				Joints = {
					Waist = { 20, 0, 0 },
					Neck = { 25, 0, 0 },
					RightShoulder = { 30, 0, 30 },
					LeftShoulder = { 30, 0, -30 },
				},
			},
			{
				Time = 0.45,
				Joints = {
					Root = { -10, 0, 0 },
					Waist = { -20, 0, 0 },
					Neck = { -10, 0, 0 },
					RightShoulder = { 10, 0, 15 },
					LeftShoulder = { 10, 0, -15 },
					RightHip = { 80, 0, 0 },
					LeftHip = { 80, 0, 0 },
					RightKnee = { -100, 0, 0 },
					LeftKnee = { -100, 0, 0 },
				},
				Sink = 0.45,
			},
			{
				Time = 0.9,
				Joints = {
					Root = { -75, 0, 0 },
					Waist = { -10, 0, 0 },
					Neck = { 20, 0, 0 },
					RightShoulder = { 160, 0, 20 },
					LeftShoulder = { 160, 0, -20 },
					RightHip = { 40, 0, 0 },
					LeftHip = { 40, 0, 0 },
					RightKnee = { -50, 0, 0 },
					LeftKnee = { -50, 0, 0 },
				},
				Sink = 0.7,
			},
		},
	},
}

for _, pose in Poses do
	for _, key in pose.Keys do
		for _, angles in key.Joints do
			table.freeze(angles)
		end
		table.freeze(key.Joints)
		table.freeze(key)
	end
	table.freeze(pose.Keys)
	table.freeze(pose)
end

return table.freeze(Poses)
