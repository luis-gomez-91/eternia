--!strict
-- Cuerpos de mobs: piezas simples pegadas a una raíz con Humanoid (caja gris),
-- o un modelo R15 de ServerStorage.MobModels si el cuerpo lo nombra en `Model`.
-- Así caminan con MoveTo y chocan con el escenario. Si el modelo falta en el
-- place, se usa la caja gris.
-- Un cuerpo puede partir de otro (`Base`: el Chamán y el Capataz son el
-- goblin con piezas de más), sumar piezas (`Extras`, pegadas a la raíz también
-- sobre un modelo R15) y cambiar de tamaño (`Scale`).

export type Body = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
}

type PartDef = {
	Name: string,
	Size: Vector3,
	At: CFrame, -- posición respecto al suelo bajo la raíz, mirando a -Z
	Color: Color3,
	Shape: Enum.PartType?,
	Material: Enum.Material?,
	On: string?, -- pieza del modelo a la que se pega (si falta, al cuerpo)
}

type Animations = { Idle: string, Walk: string, Run: string }

type BodyDef = {
	Base: string?, -- toma raíz, piezas, modelo y animaciones de este cuerpo
	Scale: number?,
	Extras: { PartDef }?,
	RootSize: Vector3?,
	HipHeight: number?, -- distancia del suelo a la base de la raíz
	Parts: { PartDef }?,
	-- Modelo R15 en ServerStorage.MobModels (con HumanoidRootPart y Humanoid)
	-- y sus animaciones. Reemplaza a `Parts`.
	Model: string?,
	Animations: Animations?,
	-- Cuerpo sin rig (lobo, araña, gólem): el modelo trae un Motor6D "BodyMotor"
	-- (a las cajas se les arma uno) y el cliente lo mueve para el paso y los
	-- gestos (MobGaitController).
	Gait: string?,
}

-- Pieza de más pegada a una parte del rig (una pata): se mueve con ella.
local function on(part: string, def: PartDef): PartDef
	def.On = part
	return def
end

local function p(
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	material: Enum.Material?
): PartDef
	return { Name = name, Size = size, At = at, Color = color, Shape = shape, Material = material }
end

local ServerStorage = game:GetService("ServerStorage")

-- Animaciones R15 de Roblox (sirven en cualquier juego).
local R15: Animations = {
	Idle = "rbxassetid://507766388",
	Walk = "rbxassetid://507777826",
	Run = "rbxassetid://507767714",
}
-- Velocidad (studs/s) a la que caminar y correr se ven a ritmo normal en un
-- cuerpo con la cadera a REF_HIP studs, como el Animate de Roblox: un cuerpo
-- más alto da pasos más largos, así que su animación va más lenta y no patina.
local WALK_ANIM_SPEED = 6.4
local RUN_ANIM_SPEED = 12.8
local REF_HIP = 2

local BALL = Enum.PartType.Ball
local NEON = Enum.Material.Neon

local GOBLIN = Color3.fromRGB(95, 140, 60)
local LEATHER = Color3.fromRGB(100, 70, 45)
local WOOD = Color3.fromRGB(110, 75, 40)
local SPIDER = Color3.fromRGB(55, 40, 70)
local VENOM = Color3.fromRGB(200, 240, 40)
-- Ojos ámbar de goblin, araña y ogro: el rojo queda para el aviso de peligro (GUIA-VISUAL).
local EYE = Color3.fromRGB(230, 120, 20)
local WOLF = Color3.fromRGB(125, 125, 130)
local WOLF_DARK = Color3.fromRGB(80, 80, 88)
local OGRE = Color3.fromRGB(150, 120, 85)
local OGRE_CLOTH = Color3.fromRGB(90, 60, 50)
-- Demonios del Brujo de Invocación (compañeros, no enemigos): piel violeta,
-- cuernos claros y ojos y fuego verde vil, los colores del Brujo.
local DEMON = Color3.fromRGB(105, 55, 140)
local DEMON_DARK = Color3.fromRGB(55, 35, 75)
local HORN = Color3.fromRGB(215, 205, 185)
local FEL = Color3.fromRGB(175, 255, 50)
-- Bosque Sombrío: raíces negras con brillo morado (acento de la zona), piedra
-- musgosa del templo y madera de los tótems.
local ROOT = Color3.fromRGB(140, 70, 200)
local ROOT_DARK = Color3.fromRGB(45, 30, 55)
local STONE = Color3.fromRGB(125, 130, 118)
local STONE_DARK = Color3.fromRGB(95, 100, 90)
local MOSS = Color3.fromRGB(85, 125, 60)
local CLOTH = Color3.fromRGB(150, 60, 45)

-- Arenas Rojas: arena rojiza, vendas crema, turquesa y oro viejo (acento de la zona).
local SAND_RED = Color3.fromRGB(190, 95, 60)
local OCHRE = Color3.fromRGB(205, 160, 90)
local TURQUOISE = Color3.fromRGB(60, 190, 180)
local GOLD = Color3.fromRGB(215, 175, 70)
local BANDAGE = Color3.fromRGB(225, 215, 185)
local SANDSTONE = Color3.fromRGB(190, 160, 115)
local TURBAN_BLUE = Color3.fromRGB(60, 90, 150)
local TURBAN_RED = Color3.fromRGB(150, 45, 40)
local SKIN = Color3.fromRGB(170, 120, 85)
local SCARAB_SHELL = Color3.fromRGB(35, 130, 140)

local function scorpionLegs(): { PartDef }
	local legs = {}
	for side = -1, 1, 2 do
		for i = 0, 2 do
			local z = -0.8 + i * 0.8
			table.insert(
				legs,
				p(
					"Leg",
					Vector3.new(1.8, 0.2, 0.2),
					CFrame.new(side * 1.3, 0.8, z) * CFrame.Angles(0, 0, side * math.rad(-30)),
					SAND_RED
				)
			)
		end
	end
	return legs
end

local function spiderLegs(): { PartDef }
	local legs = {}
	for side = -1, 1, 2 do
		for i = 0, 3 do
			local z = -1.1 + i * 0.75
			local spread = math.rad(-35 + i * 23)
			local at = CFrame.new(side * 2.1, 1.1, z) * CFrame.Angles(0, side * spread, side * math.rad(-35))
			table.insert(legs, p("Leg", Vector3.new(2.8, 0.25, 0.25), at, SPIDER))
		end
	end
	return legs
end

local function concat(...: { PartDef }): { PartDef }
	local result = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #result + 1, result)
	end
	return result
end

-- Los de forma humana (goblins, Chamán, Gruñón, Krag, bandidos, momias,
-- sacerdotes, guardias y el Faraón) son R15 del auto setup de Studio y llevan
-- `Animations`; sus gestos son poses (Data/Poses). Los demás llevan `Gait`: los
-- animales y el gólem son la malla cortada en partes con Motor6D (Data/CreatureRigs).
local Defs: { [string]: BodyDef } = {
	Goblin = {
		RootSize = Vector3.new(2, 2, 1),
		HipHeight = 1.2,
		Model = "Goblin", -- concepto 3D (Meshy + auto setup R15), ver assets/models/goblin
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(0.6, 1.3, 0.6), CFrame.new(-0.45, 0.65, 0), LEATHER),
			p("RightLeg", Vector3.new(0.6, 1.3, 0.6), CFrame.new(0.45, 0.65, 0), LEATHER),
			p("Torso", Vector3.new(1.8, 1.6, 1.1), CFrame.new(0, 2.1, 0), GOBLIN),
			p("Head", Vector3.new(1.4, 1.2, 1.2), CFrame.new(0, 3.5, -0.1), GOBLIN),
			p("LeftEar", Vector3.new(0.8, 0.25, 0.3), CFrame.new(-0.95, 3.7, 0) * CFrame.Angles(0, 0, 0.4), GOBLIN),
			p("RightEar", Vector3.new(0.8, 0.25, 0.3), CFrame.new(0.95, 3.7, 0) * CFrame.Angles(0, 0, -0.4), GOBLIN),
			p("LeftEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(-0.3, 3.6, -0.72), EYE, nil, NEON),
			p("RightEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(0.3, 3.6, -0.72), EYE, nil, NEON),
			p("LeftArm", Vector3.new(0.5, 1.4, 0.5), CFrame.new(-1.15, 2.1, 0), GOBLIN),
			p("RightArm", Vector3.new(0.5, 1.4, 0.5), CFrame.new(1.15, 2.1, -0.2), GOBLIN),
			p(
				"Club",
				Vector3.new(0.45, 2.4, 0.45),
				CFrame.new(1.2, 2.6, -1) * CFrame.Angles(math.rad(-50), 0, 0),
				WOOD
			),
		},
	},
	Spider = {
		RootSize = Vector3.new(3, 1.4, 3),
		HipHeight = 0.6,
		Model = "Spider", -- malla de Meshy (assets/models/mobs/spider)
		Gait = "Spider",
		Parts = concat({
			p("Body", Vector3.new(2.6, 1.8, 2.6), CFrame.new(0, 1.5, -0.2), SPIDER, BALL),
			p("Abdomen", Vector3.new(3, 2.4, 3.2), CFrame.new(0, 1.9, 2), SPIDER, BALL),
			p("Mark", Vector3.new(1, 0.2, 1.2), CFrame.new(0, 3.1, 2), VENOM, nil, NEON),
			p("Head", Vector3.new(1.5, 1.2, 1.3), CFrame.new(0, 1.5, -1.7), SPIDER, BALL),
			p("LeftEye", Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.35, 1.8, -2.3), EYE, BALL, NEON),
			p("RightEye", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0.35, 1.8, -2.3), EYE, BALL, NEON),
			p("Fangs", Vector3.new(0.8, 0.5, 0.3), CFrame.new(0, 1.1, -2.35), VENOM, nil, NEON),
		}, spiderLegs()),
	},
	Wolf = {
		RootSize = Vector3.new(2, 2, 3),
		HipHeight = 1.2,
		Model = "Wolf", -- malla de Meshy (assets/models/mobs/wolf); las cajas son el respaldo
		Gait = "Quad",
		Parts = {
			p("Body", Vector3.new(2, 1.8, 4), CFrame.new(0, 2.4, 0.2), WOLF),
			p("Head", Vector3.new(1.5, 1.4, 1.6), CFrame.new(0, 3.1, -2.4), WOLF),
			p("Snout", Vector3.new(0.9, 0.7, 1.1), CFrame.new(0, 2.8, -3.6), WOLF_DARK),
			p("LeftEar", Vector3.new(0.4, 0.6, 0.3), CFrame.new(-0.45, 4, -2.3), WOLF_DARK),
			p("RightEar", Vector3.new(0.4, 0.6, 0.3), CFrame.new(0.45, 4, -2.3), WOLF_DARK),
			p(
				"LeftEye",
				Vector3.new(0.25, 0.2, 0.1),
				CFrame.new(-0.4, 3.3, -3.22),
				Color3.fromRGB(255, 200, 60),
				nil,
				NEON
			),
			p(
				"RightEye",
				Vector3.new(0.25, 0.2, 0.1),
				CFrame.new(0.4, 3.3, -3.22),
				Color3.fromRGB(255, 200, 60),
				nil,
				NEON
			),
			p("FrontLeftLeg", Vector3.new(0.5, 1.6, 0.5), CFrame.new(-0.6, 0.8, -1.4), WOLF_DARK),
			p("FrontRightLeg", Vector3.new(0.5, 1.6, 0.5), CFrame.new(0.6, 0.8, -1.4), WOLF_DARK),
			p("BackLeftLeg", Vector3.new(0.5, 1.6, 0.5), CFrame.new(-0.6, 0.8, 1.6), WOLF_DARK),
			p("BackRightLeg", Vector3.new(0.5, 1.6, 0.5), CFrame.new(0.6, 0.8, 1.6), WOLF_DARK),
			p(
				"Tail",
				Vector3.new(0.4, 0.4, 1.8),
				CFrame.new(0, 2.9, 2.9) * CFrame.Angles(math.rad(25), 0, 0),
				WOLF_DARK
			),
		},
	},
	-- Diablillo: chico, con cuernos y alas cortas; lanza fuego vil desde la mano.
	-- Malla de la generación de Studio con rig R15 (assets/models/mobs/imp); la
	-- llama de la mano va aparte. Sin el modelo quedan las cajas.
	Imp = {
		RootSize = Vector3.new(1.4, 1.4, 1),
		HipHeight = 0.8,
		Model = "Imp",
		Animations = R15,
		Extras = {
			on("RightHand", p("Flame", Vector3.new(0.5, 0.5, 0.5), CFrame.new(1.64, 2.4, -0.45), FEL, BALL, NEON)),
		},
		Parts = {
			p("LeftLeg", Vector3.new(0.4, 0.9, 0.4), CFrame.new(-0.3, 0.45, 0), DEMON_DARK),
			p("RightLeg", Vector3.new(0.4, 0.9, 0.4), CFrame.new(0.3, 0.45, 0), DEMON_DARK),
			p("Torso", Vector3.new(1.2, 1.1, 0.8), CFrame.new(0, 1.45, 0), DEMON),
			p("Head", Vector3.new(1.1, 1, 1), CFrame.new(0, 2.5, -0.05), DEMON),
			p("LeftHorn", Vector3.new(0.2, 0.6, 0.2), CFrame.new(-0.35, 3.15, 0) * CFrame.Angles(0, 0, 0.35), HORN),
			p("RightHorn", Vector3.new(0.2, 0.6, 0.2), CFrame.new(0.35, 3.15, 0) * CFrame.Angles(0, 0, -0.35), HORN),
			p("LeftEye", Vector3.new(0.22, 0.16, 0.1), CFrame.new(-0.25, 2.6, -0.57), FEL, nil, NEON),
			p("RightEye", Vector3.new(0.22, 0.16, 0.1), CFrame.new(0.25, 2.6, -0.57), FEL, nil, NEON),
			p("LeftArm", Vector3.new(0.35, 1, 0.35), CFrame.new(-0.8, 1.45, 0), DEMON),
			p(
				"RightArm",
				Vector3.new(0.35, 1, 0.35),
				CFrame.new(0.8, 1.55, -0.3) * CFrame.Angles(math.rad(-40), 0, 0),
				DEMON
			),
			p(
				"LeftWing",
				Vector3.new(0.9, 0.7, 0.1),
				CFrame.new(-0.6, 1.9, 0.5) * CFrame.Angles(0, 0.5, 0.3),
				DEMON_DARK
			),
			p(
				"RightWing",
				Vector3.new(0.9, 0.7, 0.1),
				CFrame.new(0.6, 1.9, 0.5) * CFrame.Angles(0, -0.5, -0.3),
				DEMON_DARK
			),
			p(
				"Tail",
				Vector3.new(0.2, 0.2, 1.2),
				CFrame.new(0, 1, 0.9) * CFrame.Angles(math.rad(30), 0, 0),
				DEMON_DARK
			),
		},
	},
	-- Guardián vil (y, más grande, el Demonio colosal): demonio de armadura oscura con hacha.
	-- Malla de la generación de Studio con rig R15 y el hacha soldada a la mano
	-- derecha (assets/models/mobs/felguard). Sin el modelo quedan las cajas.
	Felguard = {
		RootSize = Vector3.new(2.4, 2.4, 1.4),
		HipHeight = 1.8,
		Model = "Felguard",
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(0.9, 1.8, 0.9), CFrame.new(-0.6, 0.9, 0), DEMON_DARK),
			p("RightLeg", Vector3.new(0.9, 1.8, 0.9), CFrame.new(0.6, 0.9, 0), DEMON_DARK),
			p("Torso", Vector3.new(2.6, 2.2, 1.4), CFrame.new(0, 2.9, 0), DEMON),
			p("Belt", Vector3.new(2.7, 0.4, 1.5), CFrame.new(0, 1.9, 0), DEMON_DARK),
			p("LeftPauldron", Vector3.new(1.1, 0.6, 1.3), CFrame.new(-1.6, 3.9, 0), DEMON_DARK),
			p("RightPauldron", Vector3.new(1.1, 0.6, 1.3), CFrame.new(1.6, 3.9, 0), DEMON_DARK),
			p("Head", Vector3.new(1.3, 1.3, 1.2), CFrame.new(0, 4.7, -0.1), DEMON),
			p("LeftHorn", Vector3.new(0.3, 1, 0.3), CFrame.new(-0.55, 5.6, 0) * CFrame.Angles(0, 0, 0.4), HORN),
			p("RightHorn", Vector3.new(0.3, 1, 0.3), CFrame.new(0.55, 5.6, 0) * CFrame.Angles(0, 0, -0.4), HORN),
			p("LeftEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(-0.3, 4.85, -0.72), FEL, nil, NEON),
			p("RightEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(0.3, 4.85, -0.72), FEL, nil, NEON),
			p("LeftArm", Vector3.new(0.8, 2.2, 0.8), CFrame.new(-1.75, 2.8, 0), DEMON),
			p("RightArm", Vector3.new(0.8, 2.2, 0.8), CFrame.new(1.75, 2.8, -0.2), DEMON),
			p(
				"Haft",
				Vector3.new(0.3, 3.6, 0.3),
				CFrame.new(1.8, 3.2, -1.3) * CFrame.Angles(math.rad(-45), 0, 0),
				WOOD
			),
			p(
				"AxeHead",
				Vector3.new(0.2, 1.2, 1.4),
				CFrame.new(1.8, 4.5, -2.6) * CFrame.Angles(math.rad(-45), 0, 0),
				FEL,
				nil,
				NEON
			),
		},
	},
	-- Chamán Goblin: malla propia (máscara de madera, manto de hojas y bastón con
	-- cristal morado) con rig R15 del auto setup de Studio (el bastón va en la
	-- mano izquierda); camina con las animaciones R15 y ataca con Data/Poses.
	-- Sin el modelo cae al goblin de cajas.
	GoblinShaman = {
		RootSize = Vector3.new(2, 2, 1.2),
		HipHeight = 1.4,
		Model = "GoblinShaman", -- assets/models/mobs/shaman
		Animations = R15,
	},
	-- Capataz goblin: el goblin más grande. Las piezas de casco y hombrera de
	-- bloques quedaban sueltas sobre la malla encorvada (y antes de corregir el
	-- pivote del auto setup, escondidas dentro del cuerpo), así que no van.
	GoblinForeman = {
		Base = "Goblin",
		Scale = 1.3,
	},
	-- Portaestandarte del evento: grande y con el asta a la espalda.
	GoblinBearer = {
		Base = "Goblin",
		Scale = 1.25,
		Extras = {
			p("Pole", Vector3.new(0.3, 6.5, 0.3), CFrame.new(0, 3.6, 0.8), WOOD),
			p("Flag", Vector3.new(2, 1.5, 0.1), CFrame.new(1, 6, 0.8), CLOTH),
		},
	},
	-- Colmillo Gris: el doble que un Lobo Gris, con raíces negras brillantes
	-- enredadas en una pata trasera (la melena y el colmillo van en la malla).
	GreyFang = {
		Base = "Wolf",
		Scale = 2,
		Extras = {
			on("BackRightLeg", p("RootsA", Vector3.new(0.3, 1.2, 0.3), CFrame.new(0.45, 0.9, 1.15), ROOT, nil, NEON)),
			on(
				"BackRightLeg",
				p(
					"RootsB",
					Vector3.new(0.3, 0.9, 0.3),
					CFrame.new(0.2, 1.7, 1.0) * CFrame.Angles(0, 0, 0.5),
					ROOT,
					nil,
					NEON
				)
			),
		},
	},
	-- Guarida de Raíz Negra. Gruñón: goblin cazador con capucha de lobo y arpón.
	Grunon = {
		RootSize = Vector3.new(3.4, 4, 2),
		HipHeight = 3.2,
		Model = "GoblinHunter", -- assets/models/mobs/grunon
		Animations = R15,
	},
	-- Madre Araña: tres veces la Araña Escupidora, con raíces moradas en el abdomen.
	BroodMother = {
		Base = "Spider",
		Scale = 3,
		Extras = {
			p("RootsA", Vector3.new(0.35, 1.1, 0.35), CFrame.new(-0.55, 2.3, 0.9), ROOT, nil, NEON),
			p("RootsB", Vector3.new(0.35, 1.1, 0.35), CFrame.new(0.55, 2.3, 1.1), ROOT, nil, NEON),
			p("RootsC", Vector3.new(0.35, 0.8, 0.35), CFrame.new(0, 2.4, 0.4), ROOT, nil, NEON),
		},
	},
	-- Cría de Araña: la Escupidora en chico.
	BroodSpider = {
		Base = "Spider",
		Scale = 0.4,
	},
	-- Saco de huevos del puente del nido.
	EggSac = {
		RootSize = Vector3.new(3, 3, 3),
		HipHeight = 0.5,
		Model = "EggSac", -- la malla de los sacos de la Guarida (ZoneProps.EggSacs)
		Gait = "Still",
		Parts = {
			p("Sac", Vector3.new(4, 4.4, 4), CFrame.new(0, 2.2, 0), CLOTH, BALL),
			p("Glow", Vector3.new(2, 2.4, 2), CFrame.new(0, 2.4, 0), VENOM, BALL, NEON),
			p("Webs", Vector3.new(5, 0.4, 5), CFrame.new(0, 0.2, 0), Color3.fromRGB(225, 225, 230)),
		},
	},
	-- Raíz viva de Krag: tronco de raíz negra con un cristal morado.
	RootPillar = {
		RootSize = Vector3.new(3, 3, 3),
		HipHeight = 0.5,
		Model = "RootPillar", -- la raíz de ZoneProps.RootPillar a 9 studs
		Gait = "Still",
		Parts = {
			p("Trunk", Vector3.new(2.6, 6, 2.6), CFrame.new(0, 3, 0), ROOT_DARK),
			p("Knot", Vector3.new(3.6, 2, 3.6), CFrame.new(0, 1, 0), ROOT_DARK, BALL),
			p("Gem", Vector3.new(1.2, 1.6, 1.2), CFrame.new(0, 6.3, 0), ROOT, BALL, NEON),
		},
	},
	-- Rey Goblin Krag: goblin enorme con corona de raíces, manto de pieles y cetro.
	Krag = {
		RootSize = Vector3.new(5, 5, 3),
		HipHeight = 3.6,
		Model = "GoblinKing", -- assets/models/mobs/krag
		Animations = R15,
	},

	-- Escorpión de Arena: caparazón ocre con puntas oscuras, tenazas y cola con aguijón.
	Scorpion = {
		RootSize = Vector3.new(2.4, 1.4, 3),
		HipHeight = 0.5,
		Model = "Scorpion", -- assets/models/mobs/scorpion
		Gait = "Scorpion",
		Parts = concat({
			p("Body", Vector3.new(2.2, 1.1, 3), CFrame.new(0, 1.1, 0), OCHRE),
			p("Head", Vector3.new(1.4, 0.9, 1), CFrame.new(0, 1.1, -1.8), SAND_RED),
			p("LeftClaw", Vector3.new(0.9, 0.7, 1.6), CFrame.new(-1.2, 1.1, -2.6), SAND_RED),
			p("RightClaw", Vector3.new(0.9, 0.7, 1.6), CFrame.new(1.2, 1.1, -2.6), SAND_RED),
			p("Tail1", Vector3.new(0.7, 0.7, 1.6), CFrame.new(0, 1.8, 1.9), OCHRE),
			p("Tail2", Vector3.new(0.6, 1.6, 0.6), CFrame.new(0, 2.8, 2.4), OCHRE),
			p("Sting", Vector3.new(0.5, 0.9, 0.5), CFrame.new(0, 3.9, 1.8), VENOM, nil, NEON),
			p("LeftEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(-0.35, 1.3, -2.32), EYE, nil, NEON),
			p("RightEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(0.35, 1.3, -2.32), EYE, nil, NEON),
		}, scorpionLegs()),
	},
	-- Escorpión Rey: el escorpión del tamaño de una carreta, rojo oscuro con vetas doradas.
	ScorpionKing = {
		RootSize = Vector3.new(7.2, 4.2, 9),
		HipHeight = 1.5,
		Model = "ScorpionKing", -- malla de la generación de Studio (2 dic 2026)
		Gait = "Scorpion",
		-- Respaldo si falta el modelo: el escorpión común a 3 veces su tamaño.
		Parts = {
			p("Body", Vector3.new(6.6, 3.3, 9), CFrame.new(0, 3.3, 0), OCHRE),
			p("Tail", Vector3.new(1.8, 4.8, 1.8), CFrame.new(0, 7.5, 6.5), OCHRE),
			p("Sting", Vector3.new(1.5, 2.7, 1.5), CFrame.new(0, 11.7, 5.4), VENOM, nil, NEON),
		},
	},
	-- Bandido del Desierto: turbante, capa rojo oscuro y cimitarra.
	Bandit = {
		RootSize = Vector3.new(2, 2, 1),
		HipHeight = 1.4,
		Model = "Bandit", -- assets/models/mobs/bandit
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(0.7, 1.5, 0.7), CFrame.new(-0.5, 0.75, 0), LEATHER),
			p("RightLeg", Vector3.new(0.7, 1.5, 0.7), CFrame.new(0.5, 0.75, 0), LEATHER),
			p("Torso", Vector3.new(1.9, 1.8, 1.1), CFrame.new(0, 2.4, 0), LEATHER),
			p("Cape", Vector3.new(2, 2.2, 0.2), CFrame.new(0, 2.3, 0.65), TURBAN_RED),
			p("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 3.9, 0), SKIN),
			p("Turban", Vector3.new(1.5, 0.7, 1.5), CFrame.new(0, 4.5, 0), TURBAN_BLUE),
			p("LeftArm", Vector3.new(0.6, 1.8, 0.6), CFrame.new(-1.3, 2.4, 0), SKIN),
			p("RightArm", Vector3.new(0.6, 1.8, 0.6), CFrame.new(1.3, 2.4, -0.3), SKIN),
			p("Blade", Vector3.new(0.15, 0.4, 2.4), CFrame.new(1.4, 2.4, -1.7), Color3.fromRGB(205, 210, 220)),
		},
	},
	-- Cabecilla Rashid: más grande, turbante rojo y látigo.
	BanditChief = {
		Base = "Bandit",
		Scale = 1.35,
		Extras = {
			p("Whip", Vector3.new(0.12, 0.12, 5), CFrame.new(-1.4, 2.2, -3), WOOD),
		},
	},
	-- Cabecilla del Tambor: el bandido grande con el tambor a la espalda.
	BanditDrummer = {
		Base = "Bandit",
		Scale = 1.3,
		Extras = {
			p("DrumBack", Vector3.new(1.6, 1.6, 0.8), CFrame.new(0, 2.6, 0.9), WOOD, Enum.PartType.Cylinder),
		},
	},
	-- Ballestero Bandido: capa color arena y ballesta grande.
	BanditArcher = {
		Base = "Bandit",
		Extras = {
			p("Bow", Vector3.new(0.2, 0.2, 2.6), CFrame.new(1.3, 2.5, -1.6), WOOD),
			p("BowArm", Vector3.new(2.6, 0.2, 0.2), CFrame.new(1.3, 2.5, -1.6), WOOD),
		},
	},
	-- Tambor de guerra: tambor grande de madera con aros dorados.
	Drum = {
		RootSize = Vector3.new(2, 3, 2),
		HipHeight = 0.5,
		Parts = {
			p(
				"Barrel",
				Vector3.new(3, 3, 3),
				CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
				WOOD,
				Enum.PartType.Cylinder
			),
			p(
				"Skin",
				Vector3.new(0.2, 2.8, 2.8),
				CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90)),
				BANDAGE,
				Enum.PartType.Cylinder
			),
			p(
				"Ring",
				Vector3.new(0.3, 3.2, 3.2),
				CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
				GOLD,
				Enum.PartType.Cylinder
			),
			p("Legs", Vector3.new(2.6, 0.7, 2.6), CFrame.new(0, 0.35, 0), WOOD),
		},
	},
	-- Escarabajo Cavador: caparazón turquesa metálico con bordes dorados y cuernos cortos.
	Scarab = {
		RootSize = Vector3.new(2.4, 1.6, 3),
		HipHeight = 0.5,
		Model = "Scarab", -- malla de la generación de Studio (2 dic 2026)
		Gait = "Scarab",
		Parts = concat({
			p("Shell", Vector3.new(2.6, 1.6, 3.4), CFrame.new(0, 1.3, 0.2), SCARAB_SHELL, BALL),
			p("Rim", Vector3.new(2.7, 0.2, 3.5), CFrame.new(0, 0.8, 0.2), GOLD),
			p("Head", Vector3.new(1.3, 0.9, 1), CFrame.new(0, 1, -1.9), Color3.fromRGB(40, 40, 50)),
			p("LeftHorn", Vector3.new(0.2, 0.7, 0.2), CFrame.new(-0.35, 1.7, -2.1), Color3.fromRGB(40, 40, 50)),
			p("RightHorn", Vector3.new(0.2, 0.7, 0.2), CFrame.new(0.35, 1.7, -2.1), Color3.fromRGB(40, 40, 50)),
			p("LeftEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(-0.3, 1.1, -2.4), EYE, nil, NEON),
			p("RightEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(0.3, 1.1, -2.4), EYE, nil, NEON),
		}, scorpionLegs()),
	},
	-- Momia Vendada: alta, de vendas crema, con detalles dorados y ojos turquesa apagados.
	Mummy = {
		RootSize = Vector3.new(2.2, 3, 1.4),
		HipHeight = 2.2,
		Model = "Mummy", -- assets/models/mobs/mummy
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(0.9, 2.4, 0.9), CFrame.new(-0.6, 1.2, 0), BANDAGE),
			p("RightLeg", Vector3.new(0.9, 2.4, 0.9), CFrame.new(0.6, 1.2, 0), BANDAGE),
			p("Torso", Vector3.new(2.2, 2.6, 1.3), CFrame.new(0, 3.7, 0), BANDAGE),
			p("Belt", Vector3.new(2.3, 0.4, 1.4), CFrame.new(0, 2.6, 0), GOLD),
			p("Head", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 5.7, 0), BANDAGE),
			p("LeftEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(-0.3, 5.8, -0.72), TURQUOISE, nil, NEON),
			p("RightEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(0.3, 5.8, -0.72), TURQUOISE, nil, NEON),
			p(
				"LeftArm",
				Vector3.new(0.8, 2.6, 0.8),
				CFrame.new(-1.6, 3.8, -0.5) * CFrame.Angles(math.rad(-30), 0, 0),
				BANDAGE
			),
			p(
				"RightArm",
				Vector3.new(0.8, 2.6, 0.8),
				CFrame.new(1.6, 3.8, -0.5) * CFrame.Angles(math.rad(-30), 0, 0),
				BANDAGE
			),
			p("LeftBracer", Vector3.new(0.9, 0.4, 0.9), CFrame.new(-1.6, 3.2, -0.9), GOLD),
			p("RightBracer", Vector3.new(0.9, 0.4, 0.9), CFrame.new(1.6, 3.2, -0.9), GOLD),
		},
	},
	-- Centurión Vendado: la momia más grande, con peto y yelmo dorados.
	Centurion = {
		Base = "Mummy",
		Scale = 1.3,
	},
	-- Sacerdote Vendado: flaco y encorvado, báculo corto con un ankh dorado y aro turquesa.
	Priest = {
		RootSize = Vector3.new(2, 3, 1.2),
		HipHeight = 2,
		Model = "Priest", -- assets/models/mobs/priest
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(0.7, 2.2, 0.7), CFrame.new(-0.45, 1.1, 0), BANDAGE),
			p("RightLeg", Vector3.new(0.7, 2.2, 0.7), CFrame.new(0.45, 1.1, 0), BANDAGE),
			p(
				"Torso",
				Vector3.new(1.6, 2.4, 1),
				CFrame.new(0, 3.4, -0.1) * CFrame.Angles(math.rad(-10), 0, 0),
				BANDAGE
			),
			p("Head", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 5.2, -0.5), BANDAGE),
			p("LeftEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(-0.28, 5.3, -1.12), TURQUOISE, nil, NEON),
			p("RightEye", Vector3.new(0.25, 0.2, 0.1), CFrame.new(0.28, 5.3, -1.12), TURQUOISE, nil, NEON),
			p("Sash", Vector3.new(1.7, 0.5, 1.1), CFrame.new(0, 3.9, -0.2), TURQUOISE),
			p("Staff", Vector3.new(0.25, 5, 0.25), CFrame.new(1.3, 2.7, -0.8), WOOD),
			p("Ankh", Vector3.new(0.9, 0.9, 0.2), CFrame.new(1.3, 5.6, -0.8), GOLD, nil, NEON),
			p(
				"Ring",
				Vector3.new(0.12, 3.6, 3.6),
				CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
				GOLD,
				Enum.PartType.Cylinder,
				NEON
			),
		},
	},
	-- Guardia de Arena: estatua de arenisca con cabeza de chacal, el doble de alta que un jugador.
	SandGuard = {
		RootSize = Vector3.new(3.4, 4, 2.4),
		HipHeight = 2.6,
		Model = "SandGuard", -- assets/models/mobs/sandguard
		Animations = R15,
		Parts = {
			p("LeftLeg", Vector3.new(1.6, 2.7, 1.6), CFrame.new(-1, 1.35, 0), SANDSTONE),
			p("RightLeg", Vector3.new(1.6, 2.7, 1.6), CFrame.new(1, 1.35, 0), SANDSTONE),
			p("Torso", Vector3.new(4.2, 3.8, 2.4), CFrame.new(0, 4.5, 0), OCHRE),
			p("Collar", Vector3.new(4.4, 0.6, 2.6), CFrame.new(0, 6.2, 0), GOLD),
			p("Head", Vector3.new(1.6, 1.7, 2.2), CFrame.new(0, 7.3, -0.5), SANDSTONE),
			p("LeftEar", Vector3.new(0.4, 1.3, 0.4), CFrame.new(-0.55, 8.6, -0.2), SANDSTONE),
			p("RightEar", Vector3.new(0.4, 1.3, 0.4), CFrame.new(0.55, 8.6, -0.2), SANDSTONE),
			p("LeftEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(-0.45, 7.5, -1.62), TURQUOISE, nil, NEON),
			p("RightEye", Vector3.new(0.3, 0.2, 0.1), CFrame.new(0.45, 7.5, -1.62), TURQUOISE, nil, NEON),
			p("LeftArm", Vector3.new(1.4, 4.4, 1.4), CFrame.new(-3, 3.6, -0.2), OCHRE),
			p("RightArm", Vector3.new(1.4, 4.4, 1.4), CFrame.new(3, 3.6, -0.5), OCHRE),
			p("Spear", Vector3.new(0.4, 0.4, 6.5), CFrame.new(3.1, 3.4, -3), SANDSTONE),
			p("SpearTip", Vector3.new(0.5, 0.5, 1.2), CFrame.new(3.1, 3.4, -6.7), GOLD),
		},
	},
	-- Guardián de Arena (jefe): la estatua de la sala de entrada, tres veces más alta que un jugador.
	SandGuardian = {
		Base = "SandGuard",
		Scale = 1.7,
	},
	-- Sacerdotisa Momia (jefa): alta y delgada, máscara dorada, velo turquesa y báculo con ankh.
	-- Sacerdote de Ankhamon: túnica negra y dorada, máscara de chacal y bastón dorado
	-- (malla de la generación de Studio); respaldo: el sacerdote vendado.
	AnkhamonPriest = {
		RootSize = Vector3.new(2, 3, 1.2),
		HipHeight = 2,
		Model = "AnkhamonPriest",
		Animations = R15,
	},
	MummyPriestess = {
		Base = "Priest",
		Scale = 1.5,
	},
	-- Faraón Ankhamon (jefe final): malla propia con tocado de rayas, máscara
	-- dorada, cetro y mayal; unas 2,5 veces un jugador.
	Pharaoh = {
		RootSize = Vector3.new(4.2, 5.7, 2.7),
		HipHeight = 4.2,
		Model = "Pharaoh", -- assets/models/mobs/pharaoh
		Animations = R15,
	},
	-- Ankh de piedra: estatua baja con un ankh de oro encima.
	StoneAnkh = {
		RootSize = Vector3.new(2, 3, 2),
		HipHeight = 0.5,
		Parts = {
			p("Base", Vector3.new(2.6, 1, 2.6), CFrame.new(0, 0.5, 0), SANDSTONE),
			p("Pillar", Vector3.new(1.4, 3, 1.4), CFrame.new(0, 2.5, 0), OCHRE),
			p("Ankh", Vector3.new(1.6, 1.6, 0.3), CFrame.new(0, 4.8, 0), GOLD, nil, NEON),
		},
	},
	-- Canope: vasija de arcilla con tapa de chacal y vetas turquesa.
	Canope = {
		RootSize = Vector3.new(2, 3, 2),
		HipHeight = 0.5,
		Model = "Canope", -- malla de la generación de Studio (2 dic 2026)
		Gait = "Still",
		Parts = {
			p("Jar", Vector3.new(2.2, 3, 2.2), CFrame.new(0, 1.5, 0), OCHRE, BALL),
			p("Lid", Vector3.new(1.4, 1.2, 1.6), CFrame.new(0, 3.4, 0), SANDSTONE),
			p("Band", Vector3.new(2.3, 0.3, 2.3), CFrame.new(0, 1.8, 0), TURQUOISE, nil, NEON),
		},
	},
	-- Guardián de Musgo: gólem de piedra el doble de alto que un jugador.
	Golem = {
		RootSize = Vector3.new(3, 3, 2),
		HipHeight = 2.5,
		Model = "Golem", -- malla de Meshy (assets/models/mobs/golem)
		Gait = "Golem",
		Parts = {
			p("LeftLeg", Vector3.new(1.6, 2.7, 1.6), CFrame.new(-1, 1.35, 0), STONE_DARK),
			p("RightLeg", Vector3.new(1.6, 2.7, 1.6), CFrame.new(1, 1.35, 0), STONE_DARK),
			p("Torso", Vector3.new(4.4, 3.8, 2.6), CFrame.new(0, 4.5, 0), STONE),
			p("Crack", Vector3.new(0.45, 1.8, 0.1), CFrame.new(0.2, 4.6, -1.32), ROOT, nil, NEON),
			p("Head", Vector3.new(1.8, 1.6, 1.7), CFrame.new(0, 7.2, -0.2), STONE),
			p("LeftEye", Vector3.new(0.35, 0.22, 0.1), CFrame.new(-0.4, 7.3, -1.07), EYE, nil, NEON),
			p("RightEye", Vector3.new(0.35, 0.22, 0.1), CFrame.new(0.4, 7.3, -1.07), EYE, nil, NEON),
			p("LeftShoulder", Vector3.new(1.9, 1.6, 1.9), CFrame.new(-2.9, 5.9, 0), STONE_DARK),
			p("RightShoulder", Vector3.new(1.9, 1.6, 1.9), CFrame.new(2.9, 5.9, 0), STONE_DARK),
			p("LeftMoss", Vector3.new(2, 0.4, 2), CFrame.new(-2.9, 6.8, 0), MOSS),
			p("RightMoss", Vector3.new(2, 0.4, 2), CFrame.new(2.9, 6.8, 0), MOSS),
			p("LeftArm", Vector3.new(1.5, 4.8, 1.5), CFrame.new(-3.1, 3.3, -0.2), STONE),
			p("RightArm", Vector3.new(1.5, 4.8, 1.5), CFrame.new(3.1, 3.3, -0.2), STONE),
			p("Vines", Vector3.new(0.5, 3, 0.5), CFrame.new(-1.4, 4.2, -1.3), ROOT_DARK),
		},
	},
	-- Tótem de raíz del chamán: poste de madera con raíces y un cristal morado.
	Totem = {
		RootSize = Vector3.new(1, 3, 1),
		HipHeight = 0.5,
		Parts = {
			p("Pole", Vector3.new(0.9, 3.6, 0.9), CFrame.new(0, 1.8, 0), WOOD),
			p("Crystal", Vector3.new(1, 1, 1), CFrame.new(0, 4, 0), ROOT, BALL, NEON),
			p("Roots", Vector3.new(2, 0.5, 2), CFrame.new(0, 0.25, 0), ROOT_DARK),
		},
	},
	-- Estandarte goblin: asta con bandera clavada entre piedras.
	Banner = {
		RootSize = Vector3.new(1, 4, 1),
		HipHeight = 0.5,
		Parts = {
			p("Pole", Vector3.new(0.4, 8, 0.4), CFrame.new(0, 4, 0), WOOD),
			p("Flag", Vector3.new(2.6, 2, 0.15), CFrame.new(1.4, 6.8, 0), CLOTH),
			p("Stones", Vector3.new(2.2, 0.8, 2.2), CFrame.new(0, 0.4, 0), STONE_DARK),
		},
	},
	Ogre = {
		RootSize = Vector3.new(4, 4, 3),
		HipHeight = 2.6,
		Gait = "Heavy",
		Parts = {
			p("LeftLeg", Vector3.new(1.6, 3, 1.6), CFrame.new(-1.2, 1.5, 0), OGRE_CLOTH),
			p("RightLeg", Vector3.new(1.6, 3, 1.6), CFrame.new(1.2, 1.5, 0), OGRE_CLOTH),
			p("Belly", Vector3.new(5, 4.6, 3.6), CFrame.new(0, 5.2, 0), OGRE),
			p("Belt", Vector3.new(5.1, 0.8, 3.7), CFrame.new(0, 3.4, 0), OGRE_CLOTH),
			p("Head", Vector3.new(2.6, 2.4, 2.4), CFrame.new(0, 8.6, -0.3), OGRE),
			p("Jaw", Vector3.new(2.2, 0.8, 0.6), CFrame.new(0, 7.8, -1.5), OGRE),
			p("LeftTusk", Vector3.new(0.3, 0.7, 0.3), CFrame.new(-0.6, 8.3, -1.7), Color3.fromRGB(240, 235, 210)),
			p("RightTusk", Vector3.new(0.3, 0.7, 0.3), CFrame.new(0.6, 8.3, -1.7), Color3.fromRGB(240, 235, 210)),
			p("LeftEye", Vector3.new(0.4, 0.3, 0.1), CFrame.new(-0.6, 9, -1.52), EYE, nil, NEON),
			p("RightEye", Vector3.new(0.4, 0.3, 0.1), CFrame.new(0.6, 9, -1.52), EYE, nil, NEON),
			p("LeftArm", Vector3.new(1.4, 4.4, 1.4), CFrame.new(-3.3, 5.2, 0), OGRE),
			p("RightArm", Vector3.new(1.4, 4.4, 1.4), CFrame.new(3.3, 5.2, -0.4), OGRE),
			p("Club", Vector3.new(1.2, 6, 1.2), CFrame.new(3.4, 6, -2.4) * CFrame.Angles(math.rad(-55), 0, 0), WOOD),
		},
	},
}

-- Sin su modelo en el place, los goblins con malla propia caen a la caja del goblin.
for _, id in { "GoblinShaman", "Grunon", "Krag" } do
	Defs[id].Parts = Defs.Goblin.Parts
end
-- Igual el Sacerdote de Ankhamon: sin su modelo cae a las piezas del sacerdote vendado.
Defs.AnkhamonPriest.Parts = Defs.Priest.Parts

local Bodies = {}

-- El Humanoid solo camina: la vida real está en atributos.
local function setupHumanoid(humanoid: Humanoid)
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	for _, state in
		{
			Enum.HumanoidStateType.Dead,
			Enum.HumanoidStateType.FallingDown,
			Enum.HumanoidStateType.Ragdoll,
			Enum.HumanoidStateType.Climbing,
			Enum.HumanoidStateType.Swimming,
			Enum.HumanoidStateType.Seated,
		}
	do
		humanoid:SetStateEnabled(state, false)
	end
end

-- Quieto, caminando o corriendo según la velocidad. Se reproduce en el servidor
-- y llega sola a los clientes por el Animator.
local function animate(humanoid: Humanoid, animations: Animations)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local function load(id: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = animator:LoadAnimation(animation)
		track.Looped = true
		return track
	end
	local idle = load(animations.Idle)
	local walk = load(animations.Walk)
	local run = load(animations.Run)
	local current = idle
	idle:Play()
	humanoid.Running:Connect(function(speed: number)
		-- La cadera se lee cada vez: el cuerpo se escala después de armarlo.
		local relative = speed / (math.max(humanoid.HipHeight, 0.5) / REF_HIP)
		local nextTrack = idle
		if speed > 0.5 then
			nextTrack = if relative > (WALK_ANIM_SPEED + RUN_ANIM_SPEED) / 2 then run else walk
		end
		if nextTrack ~= current then
			current:Stop(0.2)
			nextTrack:Play(0.2)
			current = nextTrack
		end
		if nextTrack ~= idle then
			nextTrack:AdjustSpeed(relative / (if nextTrack == run then RUN_ANIM_SPEED else WALK_ANIM_SPEED))
		end
	end)
end

-- Lo que el auto setup de Studio deja en un rig R15 y el juego no usa: las poses
-- del editor (InitialPoses, unas 200 CFrameValue), las jaulas de ropa en capas
-- (WrapTarget), el Animate de Roblox (Animate o AnimateScript) con sus animaciones (las del mob salen de
-- `Animations`, y un LocalScript no corre en un mob) y los valores de escala del
-- avatar (el mob se escala con ScaleTo; sin la escala automática del Humanoid,
-- que los vuelve a crear). Cada mob humanoide pasaba de unas 500
-- instancias a unas 150; con el streaming, todo eso llegaba a cada cliente.
local SETUP_LEFTOVERS = {
	OriginalPosition = "Vector3Value",
	OriginalSize = "Vector3Value",
	AvatarPartScaleType = "StringValue",
	InitialPoses = "Folder",
	Animate = "LocalScript",
	AnimateScript = "LocalScript",
	PlayEmote = "BindableFunction",
}
local slimmed: { [Model]: boolean } = {}

-- Quita una vez de la plantilla lo que sobra (las copias ya salen sin eso).
local function slim(template: Model)
	if slimmed[template] then
		return
	end
	slimmed[template] = true
	local humanoid = template:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutomaticScalingEnabled = false
	end
	for _, descendant in template:GetDescendants() do
		if descendant:IsA("WrapTarget") or SETUP_LEFTOVERS[descendant.Name] == descendant.ClassName then
			descendant:Destroy()
		end
	end
end

local function buildFromModel(def: BodyDef, template: Model, ground: CFrame): Body?
	slim(template)
	local model = template:Clone()
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		warn(`[Bodies] {template.Name} no tiene HumanoidRootPart o Humanoid`)
		model:Destroy()
		return nil
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			-- El color de la pieza multiplica la textura: con el gris por defecto
			-- (163) el mob salía casi negro. Blanco = la textura tal cual.
			if part:FindFirstChildOfClass("SurfaceAppearance") then
				part.Color = Color3.new(1, 1, 1)
			end
			if part ~= root then
				part.CanCollide = false
				part.CanTouch = false
				part.Massless = true
			end
		end
	end
	root.Transparency = 1
	root.CanCollide = true
	-- El auto setup deja el pivote de la raíz en los pies: con él, el modelo
	-- quedaba alto (y caía) y las piezas de `Extras` tantos studs más abajo.
	root.PivotOffset = CFrame.identity
	model.PrimaryPart = root
	model:PivotTo(ground * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	setupHumanoid(humanoid)
	if def.Animations then
		animate(humanoid, def.Animations)
	end
	if def.Gait then
		model:SetAttribute("Gait", def.Gait)
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return { model = model, root = root, humanoid = humanoid }
end

-- Pega una pieza a `base` (la raíz o el cuerpo que se mueve), parada respecto a `ground`.
local function attach(model: Model, base: BasePart, ground: CFrame, partDef: PartDef)
	local part = Instance.new("Part")
	part.Name = partDef.Name
	part.Size = partDef.Size
	part.Shape = partDef.Shape or Enum.PartType.Block
	part.Material = partDef.Material or Enum.Material.SmoothPlastic
	part.Color = partDef.Color
	part.CFrame = ground * partDef.At
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
end

local function buildFromParts(def: BodyDef, ground: CFrame): Body
	local model = Instance.new("Model")
	local rootSize = def.RootSize :: Vector3
	local hipHeight = def.HipHeight :: number

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = rootSize
	root.CFrame = ground * CFrame.new(0, hipHeight + rootSize.Y / 2, 0)
	root.Transparency = 1
	root.CanCollide = true
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = model

	-- Con `Gait`, las piezas cuelgan de un núcleo invisible que el cliente mueve.
	local base = root
	if def.Gait then
		local core = Instance.new("Part")
		core.Name = "Body"
		core.Size = Vector3.one
		core.CFrame = root.CFrame
		core.Transparency = 1
		core.CanCollide = false
		core.CanTouch = false
		core.CanQuery = false
		core.Massless = true
		core.Parent = model
		local motor = Instance.new("Motor6D")
		motor.Name = "BodyMotor"
		motor.Part0 = root
		motor.Part1 = core
		motor.Parent = root
		model:SetAttribute("Gait", def.Gait)
		base = core
	end

	for _, partDef in def.Parts or {} do
		attach(model, base, ground, partDef)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = hipHeight
	setupHumanoid(humanoid)
	humanoid.Parent = model

	model.PrimaryPart = root
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return { model = model, root = root, humanoid = humanoid }
end

local function buildBase(def: BodyDef, ground: CFrame): Body
	if def.Model then
		local folder = ServerStorage:FindFirstChild("MobModels")
		local template = folder and folder:FindFirstChild(def.Model)
		if template and template:IsA("Model") then
			local body = buildFromModel(def, template, ground)
			if body then
				return body
			end
		else
			warn(`[Bodies] Falta ServerStorage.MobModels.{def.Model}; se usa la caja gris`)
		end
	end
	return buildFromParts(def, ground)
end

-- Arma el cuerpo parado en `ground` (punto del suelo, mirando a su -Z), con el
-- tamaño multiplicado por `size` (rangos).
function Bodies.Build(bodyId: string, ground: CFrame, size: number?): Body
	local own = Defs[bodyId]
	assert(own, `Cuerpo desconocido: {bodyId}`)
	local def = own
	if own.Base then
		def = Defs[own.Base]
		assert(def and not def.Base, `{bodyId}: cuerpo base inválido`)
	end
	local body = buildBase(def, ground)
	-- Las piezas de más siguen al cuerpo si este se mueve.
	local motor = body.model:FindFirstChild("BodyMotor", true)
	local base = if motor and motor:IsA("Motor6D") and motor.Part1 then motor.Part1 else body.root
	for _, partDef in own.Extras or {} do
		local limb = partDef.On and body.model:FindFirstChild(partDef.On)
		attach(body.model, if limb and limb:IsA("BasePart") then limb else base, ground, partDef)
	end
	local scale = (own.Scale or 1) * (size or 1)
	if scale ~= 1 then
		-- Escala desde la raíz y la vuelve a apoyar en el suelo.
		local lift = body.humanoid.HipHeight + body.root.Size.Y / 2
		body.model:ScaleTo(scale)
		body.humanoid.HipHeight = lift * scale - body.root.Size.Y / 2
		body.model:PivotTo(ground * CFrame.new(0, lift * scale, 0))
	end
	return body
end

return Bodies
