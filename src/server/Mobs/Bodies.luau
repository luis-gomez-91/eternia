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
}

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
	Animations: { Idle: string, Walk: string }?,
}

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
local R15_IDLE = "rbxassetid://507766388"
local R15_WALK = "rbxassetid://507777826"
-- Velocidad a la que la animación de caminar se ve a ritmo normal.
local WALK_ANIM_SPEED = 10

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
local LEAVES = Color3.fromRGB(60, 90, 45)
local IRON = Color3.fromRGB(110, 110, 118)
local CLOTH = Color3.fromRGB(150, 60, 45)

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

local Defs: { [string]: BodyDef } = {
	Goblin = {
		RootSize = Vector3.new(2, 2, 1),
		HipHeight = 1.2,
		Model = "Goblin", -- concepto 3D (Meshy + auto setup R15), ver assets/models/goblin
		Animations = { Idle = R15_IDLE, Walk = R15_WALK },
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
	Imp = {
		RootSize = Vector3.new(1.4, 1.4, 1),
		HipHeight = 0.8,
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
			p("Flame", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.8, 1.6, -0.9), FEL, BALL, NEON),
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
	Felguard = {
		RootSize = Vector3.new(2.4, 2.4, 1.4),
		HipHeight = 1.8,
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
	-- Chamán Goblin: el goblin con bastón alto, cristal morado y manto de hojas.
	GoblinShaman = {
		Base = "Goblin",
		Scale = 0.95,
		Extras = {
			p("Staff", Vector3.new(0.3, 5.2, 0.3), CFrame.new(1.35, 2.6, -0.5), WOOD),
			p("Crystal", Vector3.new(0.8, 0.8, 0.8), CFrame.new(1.35, 5.4, -0.5), ROOT, BALL, NEON),
			p("Mantle", Vector3.new(2, 1.8, 0.3), CFrame.new(0, 2.4, 0.7), LEAVES),
			p("Mask", Vector3.new(1.2, 0.8, 0.2), CFrame.new(0, 3.55, -0.75), ROOT_DARK),
		},
	},
	-- Capataz goblin: más grande, con casco y hombrera de hierro.
	GoblinForeman = {
		Base = "Goblin",
		Scale = 1.3,
		Extras = {
			p("Helmet", Vector3.new(1.6, 0.6, 1.5), CFrame.new(0, 4.25, -0.05), IRON),
			p("Pauldron", Vector3.new(1, 0.5, 1.1), CFrame.new(-1.15, 2.95, 0), IRON),
		},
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
	-- Colmillo Gris: el doble que un Lobo Gris, con melena erizada, colmillo
	-- partido y raíces negras en una pata.
	GreyFang = {
		Base = "Wolf",
		Scale = 2,
		Extras = {
			p("Mane", Vector3.new(2.3, 1.1, 2.4), CFrame.new(0, 3.5, -1.1), WOLF_DARK),
			p("Scar", Vector3.new(0.15, 0.6, 0.9), CFrame.new(0.3, 3.1, -3.5), Color3.fromRGB(220, 215, 205)),
			p("Fang", Vector3.new(0.2, 0.45, 0.2), CFrame.new(-0.3, 2.35, -4.05), Color3.fromRGB(240, 235, 210)),
			p("Roots", Vector3.new(0.7, 0.7, 1.4), CFrame.new(0.6, 1.1, 1.6), ROOT, nil, NEON),
		},
	},
	-- Guarida de Raíz Negra. Gruñón: goblin doble, con capucha de lobo y arpón.
	Grunon = {
		Base = "Goblin",
		Scale = 2,
		Extras = {
			p("Hood", Vector3.new(1.5, 0.9, 1.5), CFrame.new(0, 3.9, -0.05), WOLF),
			p("Cloak", Vector3.new(2, 1.8, 0.3), CFrame.new(0, 2.4, 0.7), WOLF_DARK),
			p("Harpoon", Vector3.new(0.25, 0.25, 6), CFrame.new(1.4, 2.4, -1.5), WOOD),
			p("Tip", Vector3.new(0.4, 0.4, 0.9), CFrame.new(1.4, 2.4, -4.8), IRON),
			p("Roots", Vector3.new(0.5, 1.4, 0.5), CFrame.new(1.4, 2.6, 0), ROOT, nil, NEON),
		},
	},
	-- Madre Araña: tres veces la Araña Escupidora, con raíces moradas en el abdomen.
	BroodMother = {
		Base = "Spider",
		Scale = 3,
		Extras = {
			p("RootsA", Vector3.new(0.5, 1.6, 0.5), CFrame.new(-0.8, 3.4, 2), ROOT, nil, NEON),
			p("RootsB", Vector3.new(0.5, 1.6, 0.5), CFrame.new(0.8, 3.4, 2.4), ROOT, nil, NEON),
			p("RootsC", Vector3.new(0.5, 1.2, 0.5), CFrame.new(0, 3.6, 1.2), ROOT, nil, NEON),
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
		Parts = {
			p("Trunk", Vector3.new(2.6, 6, 2.6), CFrame.new(0, 3, 0), ROOT_DARK),
			p("Knot", Vector3.new(3.6, 2, 3.6), CFrame.new(0, 1, 0), ROOT_DARK, BALL),
			p("Gem", Vector3.new(1.2, 1.6, 1.2), CFrame.new(0, 6.3, 0), ROOT, BALL, NEON),
		},
	},
	-- Rey Goblin Krag: goblin de dos veces y media, con corona de raíces y cetro.
	Krag = {
		Base = "Goblin",
		Scale = 2.5,
		Extras = {
			p("Crown", Vector3.new(1.4, 0.7, 1.4), CFrame.new(0, 4.1, -0.05), ROOT_DARK),
			p("CrownGem", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 4.6, -0.3), ROOT, BALL, NEON),
			p("Mantle", Vector3.new(2.4, 2, 0.4), CFrame.new(0, 2.4, 0.75), LEATHER),
			p("Scepter", Vector3.new(0.35, 5.6, 0.35), CFrame.new(1.5, 2.8, -0.6), ROOT_DARK),
			p("ScepterGem", Vector3.new(1, 1, 1), CFrame.new(1.5, 5.9, -0.6), ROOT, BALL, NEON),
		},
	},
	-- Guardián de Musgo: gólem de piedra el doble de alto que un jugador.
	Golem = {
		RootSize = Vector3.new(3.4, 4, 2.4),
		HipHeight = 2.6,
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

-- Quieto o caminando según la velocidad. Se reproduce en el servidor y llega
-- sola a los clientes por el Animator.
local function animate(humanoid: Humanoid, animations: { Idle: string, Walk: string })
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
	idle:Play()
	humanoid.Running:Connect(function(speed: number)
		if speed > 0.5 then
			walk:AdjustSpeed(speed / WALK_ANIM_SPEED)
			if not walk.IsPlaying then
				walk:Play(0.2)
				idle:Stop(0.2)
			end
		elseif walk.IsPlaying then
			walk:Stop(0.2)
			idle:Play(0.2)
		end
	end)
end

local function buildFromModel(def: BodyDef, template: Model, ground: CFrame): Body?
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
	model.PrimaryPart = root
	model:PivotTo(ground * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	setupHumanoid(humanoid)
	if def.Animations then
		animate(humanoid, def.Animations)
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return { model = model, root = root, humanoid = humanoid }
end

-- Pega una pieza a la raíz, parada respecto a `ground`.
local function attach(model: Model, root: BasePart, ground: CFrame, partDef: PartDef)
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
	weld.Part0 = root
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

	for _, partDef in def.Parts or {} do
		attach(model, root, ground, partDef)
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

-- Arma el cuerpo parado en `ground` (punto del suelo, mirando a su -Z).
function Bodies.Build(bodyId: string, ground: CFrame): Body
	local own = Defs[bodyId]
	assert(own, `Cuerpo desconocido: {bodyId}`)
	local def = own
	if own.Base then
		def = Defs[own.Base]
		assert(def and not def.Base, `{bodyId}: cuerpo base inválido`)
	end
	local body = buildBase(def, ground)
	for _, partDef in own.Extras or {} do
		attach(body.model, body.root, ground, partDef)
	end
	local scale = own.Scale
	if scale and scale ~= 1 then
		-- Escala desde la raíz y la vuelve a apoyar en el suelo.
		local lift = body.humanoid.HipHeight + body.root.Size.Y / 2
		body.model:ScaleTo(scale)
		body.humanoid.HipHeight = lift * scale - body.root.Size.Y / 2
		body.model:PivotTo(ground * CFrame.new(0, lift * scale, 0))
	end
	return body
end

return Bodies
