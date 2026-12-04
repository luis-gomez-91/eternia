--!strict
-- Cómo lleva las armas cada personaje (PLAN.md, "Armas"): la postura de los
-- brazos, que se mantiene quieto y corriendo, y los gestos que cambian con ella.
-- Sale de la clase y del equipo puesto (atributo GearLook); sin postura, los
-- brazos siguen la animación normal. La aplica Feedback/Poser en cada cliente.
-- Hoy, el Warrior (arma y escudo, dos manos o dos armas), el Paladín (arma y escudo
-- o martillo), el Ranger con ballesta y los hechiceros con bastón, libro u orbe.

local Poses = require(script.Parent.Poses)

export type StanceDef = {
	-- Giro de cada articulación en guardia, como en Data/Poses.
	Joints: { [string]: Poses.Angles },
	-- Arma de dos manos: dónde y hacia dónde la sostienen los dos brazos (como
	-- `Grip` y `Blade` en Data/Poses) y a cuántos studs más
	-- atrás agarra la izquierda (negativo, más adelante). Con `Level`, el arma no
	-- se ladea: su lado de arriba queda hacia arriba.
	Hold: { Grip: { number }, Blade: { number }, Spread: number, Level: boolean? }?,
	-- Las poses comunes no mueven estas articulaciones (el brazo del escudo);
	-- solo las que están en `Poses`.
	Locked: { [string]: boolean }?,
	-- Pose que reemplaza a la de la señal, por Id de señal o de pose.
	Poses: { [string]: string },
}

local Stances = {}

Stances.Defs = {
	-- El escudo por delante del pecho y la espada lista a un lado.
	Shield = {
		Joints = {
			LeftShoulder = { 35, 0, 15 },
			LeftElbow = { 55, 0, 0 },
			RightShoulder = { 5, 0, 10 },
			RightElbow = { 35, 0, 0 },
		},
		Locked = { LeftShoulder = true, LeftElbow = true },
		Poses = {
			ShieldSlam = "ShieldBash",
			Charge = "ShieldCharge",
			ShieldWall = "ShieldRaise",
			Bastion = "ShieldRaise",
			HolyShield = "ShieldBash",
			DivineDefender = "ShieldRaise",
		},
	},
	-- El mandoble o el hacha grande en diagonal por delante, con las dos manos.
	TwoHand = {
		Joints = {},
		Hold = { Grip = { 0.1, -0.4, -0.6 }, Blade = { 50, 10 }, Spread = 0.65 },
		Poses = {
			WarriorSlashRight = "GreatSlashRight",
			WarriorSlashLeft = "GreatSlashLeft",
			WarriorOverhead = "GreatOverhead",
			WarriorCleave = "GreatCleave",
			WarriorCharge = "GreatCharge",
			WarriorShout = "GreatShout",
			PaladinSlam = "GreatOverhead",
			Dodge = "GreatDodge",
		},
	},
	-- El martillo en diagonal, con la cabeza alta a la izquierda. Los hechizos se
	-- lanzan sin soltarlo.
	Hammer = {
		Joints = {},
		Hold = { Grip = { 0.15, -0.5, -0.5 }, Blade = { 42, 25 }, Spread = 0.7 },
		Poses = {
			WarriorOverhead = "HammerSmash",
			WarriorCleave = "GreatCleave",
			WarriorShout = "GreatShout",
			PaladinSlam = "HammerSmash",
			CastRight = "HammerPoint",
			CastPush = "HammerPoint",
			CastOverhead = "HammerSmash",
			CastRaise = "HammerRaise",
			CastChannel = "HammerChannel",
			Dodge = "GreatDodge",
		},
	},
	-- Una hoja en cada mano, abiertas y hacia adelante.
	Dual = {
		Joints = {
			RightShoulder = { 15, 0, 18 },
			RightElbow = { 45, 0, 0 },
			LeftShoulder = { 25, 0, -15 },
			LeftElbow = { 50, 0, 0 },
		},
		Poses = {
			WarriorSlashRight = "DualSlashRight",
			WarriorSlashLeft = "DualSlashLeft",
			WarriorOverhead = "DualOverhead",
			WarriorCleave = "DualCleave",
			WarriorCharge = "DualCharge",
			Bloodthirst = "DualCross",
			PaladinSlam = "DualOverhead",
		},
	},
	-- La ballesta cruzada por delante, con una mano en el gatillo y otra debajo.
	Crossbow = {
		Joints = {},
		Hold = { Grip = { 0.2, -0.45, -0.45 }, Blade = { -10, 20 }, Spread = -0.9, Level = true },
		Poses = {
			BowShot = "CrossbowShot",
			BowPower = "CrossbowPower",
			BowSky = "CrossbowSky",
			WarriorShout = "GreatShout",
			Dodge = "GreatDodge",
		},
	},
	-- El bastón de pie al costado, con el antebrazo por delante.
	Staff = {
		Joints = {
			RightShoulder = { 10, 0, 15 },
			RightElbow = { 75, 0, 0 },
			RightWrist = { 0, 0, 0 },
		},
		Poses = {},
	},
	-- El libro u orbe sobre la mano izquierda, por delante, y el arma lista. El
	-- brazo izquierdo no se mueve al lanzar: todo sale de la derecha.
	Focus = {
		Joints = {
			LeftShoulder = { 20, 0, 5 },
			LeftElbow = { 70, 0, 0 },
			LeftWrist = { 0, 0, 0 },
			RightShoulder = { 5, 0, 10 },
			RightElbow = { 40, 0, 0 },
		},
		Locked = { LeftShoulder = true, LeftElbow = true, LeftWrist = true },
		Poses = {},
	},
} :: { [string]: StanceDef }

-- Si hay un escudo puesto, según el texto de GearLooks.Describe.
function Stances.HasShield(look: unknown): boolean
	return typeof(look) == "string" and string.find(look, "OffHand.Shield.", 1, true) ~= nil
end

-- Postura según la clase y el texto de GearLooks.Describe.
function Stances.Of(classId: unknown, look: unknown): string?
	if typeof(look) ~= "string" then
		return nil
	elseif string.find(look, "OffHand.Book.", 1, true) or string.find(look, "OffHand.Orb.", 1, true) then
		return "Focus"
	elseif string.find(look, "MainHand.Crossbow.", 1, true) then
		return "Crossbow"
	elseif
		string.find(look, "MainHand.Staff.", 1, true)
		or string.find(look, "MainHand.Mage.", 1, true)
		or string.find(look, "MainHand.Priest.", 1, true)
	then
		return "Staff"
	elseif string.find(look, "MainHand.Hammer.", 1, true) then
		return "Hammer"
	elseif string.find(look, "MainHand.Greatsword.", 1, true) or string.find(look, "MainHand.GreatAxe.", 1, true) then
		return "TwoHand"
	elseif Stances.HasShield(look) then
		return "Shield"
	elseif classId == "Warrior" and string.find(look, "OffHand.", 1, true) then
		return "Dual"
	end
	return nil
end

return Stances
