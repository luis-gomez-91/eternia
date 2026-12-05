--!strict
-- Aspecto del equipo puesto (PLAN.md, "Aspecto del equipo"): según la ranura, el
-- tipo de armadura y el escalón del nivel de ítem, no según cada objeto. Las
-- mallas viven en ServerStorage.Gear y se pegan como las piezas de silueta
-- (Data/Feedback.Silhouettes) o como las armas (Data/Feedback.Weapons). Casco,
-- hombreras, pechera, guantes y botas de placa, cuero y tela, el arma de cada
-- clase, el escudo, el libro y el orbe, en 3 escalones; el amuleto no se ve.
-- La rareza tiñe la pieza (`Tints`, sobre el SurfaceAppearance de su plantilla).
-- La pechera es ropa en capas: su plantilla en Gear ya trae las jaulas
-- (WrapLayer) y el punto de agarre, y se adapta sola a cada cuerpo.
-- Sin tipos de Roblox salvo CFrame y Vector3.

local GearLooks = {}

GearLooks.TierTwoLevel = 20
GearLooks.TierThreeLevel = 40

function GearLooks.Tier(level: number): number
	return if level >= GearLooks.TierThreeLevel then 3 elseif level >= GearLooks.TierTwoLevel then 2 else 1
end

-- Color por el que se multiplica la textura según la rareza (Común, la suya).
GearLooks.Tints = {
	Rare = Color3.fromRGB(165, 203, 255),
	Epic = Color3.fromRGB(212, 170, 255),
	Legendary = Color3.fromRGB(255, 198, 135),
} :: { [string]: Color3 }

-- Parte un elemento del texto de Describe: ranura, tipo, escalón, rareza y, en las
-- armas con malla propia, el Id del único (vacío en las demás).
local function parse(entry: string): (string?, string?, string?, string?, string?)
	return string.match(entry, "^(%a+)%.(%a+)%.(%d)%.(%a+)%.?(%a*)$")
end

-- El mismo texto sin el casco (opción "Ocultar el casco").
function GearLooks.WithoutHelmet(description: string): string
	local list = {}
	for _, entry in string.split(description, ",") do
		if parse(entry) ~= "Helmet" then
			table.insert(list, entry)
		end
	end
	return table.concat(list, ",")
end

-- Cada pieza se ajustó una vez sobre un maniquí R15 estándar; en cada jugador
-- se escala con el ancho de su cabeza o su torso.
-- Casco y hombreras, en el formato de Feedback.SilhouettePart. La hombrera sale
-- de la malla como la izquierda; la derecha es la misma girada 180°. `Width` y
-- la altura (`Y`, desde la unión o el centro de la parte) van en fracción de la
-- parte del cuerpo.
type Fit = { Width: number, Y: number, X: number?, Z: number? }

local SHOULDER_FITS: { [string]: { Fit } } = {
	Plate = {
		{ Width = 0.7, X = 0.27, Y = 0.14 },
		{ Width = 0.7, X = 0.27, Y = 0.14 },
		{ Width = 0.72, X = 0.27, Y = 0.16 },
	},
	Leather = {
		{ Width = 0.66, X = 0.25, Y = 0.17 },
		{ Width = 0.7, X = 0.25, Y = 0.18 },
		{ Width = 0.7, X = 0.25, Y = 0.18 },
	},
	Cloth = {
		{ Width = 0.64, X = 0.25, Y = 0.16 },
		{ Width = 0.66, X = 0.25, Y = 0.15 },
		{ Width = 0.66, X = 0.25, Y = 0.16 },
	},
}

local HELMET_FITS: { [string]: { Fit } } = {
	Plate = { { Width = 1.15, Y = 0.12 }, { Width = 1.15, Y = 0.12 }, { Width = 1.3, Y = 0.28, Z = 0.1 } },
	Leather = { { Width = 1.18, Y = 0.13 }, { Width = 1.4, Y = 0.22 }, { Width = 1.75, Y = 0.15, Z = 0.05 } },
	Cloth = {
		{ Width = 1.6, Y = 0.06, Z = 0.03 },
		{ Width = 1.55, Y = 0.08, Z = 0.08 },
		{ Width = 1.9, Y = 0, Z = 0.1 },
	},
}

local function shoulder(armor: string, tier: number, side: number)
	local fit = SHOULDER_FITS[armor][tier]
	return {
		Part = "UpperTorso",
		Joint = if side < 0 then "LeftShoulder" else "RightShoulder",
		Model = `{armor}Shoulders{tier}`,
		Width = fit.Width,
		Offset = Vector3.new(side * (fit.X or 0), fit.Y, fit.Z or 0),
		Rotation = if side < 0 then CFrame.identity else CFrame.Angles(0, math.pi, 0),
	}
end

local function helmet(armor: string, tier: number)
	local fit = HELMET_FITS[armor][tier]
	return {
		Part = "Head",
		Model = `{armor}Helmet{tier}`,
		Width = fit.Width,
		Offset = Vector3.new(0, fit.Y, fit.Z or 0),
		Rotation = CFrame.identity,
		HidesHair = true,
	}
end

-- Guantes y botas: piezas rígidas estiradas a la parte del cuerpo. `Fill` es el
-- tamaño en fracción de la parte y `Y` la altura desde su centro. `Yaw` endereza
-- las mallas que salieron con la punta girada.
local GLOVE_FILL = Vector3.new(1.45, 0.85, 1.45)
local GLOVE_Y = -0.08
local BOOT_FILL = Vector3.new(1.65, 1.2, 2.05)
local BOOT_Y = -0.15
-- La caña queda al fondo de la malla (la punta del pie la alarga): se adelanta.
local BOOT_Z = -0.24
local BOOT_Z_OF: { [string]: number } = {
	PlateBoots3 = -0.37,
	LeatherBoots3 = -0.37,
	ClothBoots3 = -0.37,
}
local BOOT_YAW: { [string]: number } = {
	PlateBoots1 = -55,
	PlateBoots2 = -50,
	ClothBoots1 = 25,
	ClothBoots2 = 30,
}

local function limb(part: string, model: string, fill: Vector3, y: number, z: number?)
	return {
		Part = part,
		Model = model,
		Fill = fill,
		Offset = Vector3.new(0, y, z or 0),
		Rotation = CFrame.Angles(0, math.rad(BOOT_YAW[model] or 0), 0),
	}
end

local function layered(model: string)
	return { Part = "UpperTorso", Model = model, Layered = true }
end

-- La túnica sencilla de cada tipo de armadura: se ve sin pechera puesta.
function GearLooks.Base(armor: string)
	return layered(`{armor}Base`)
end

local PIECES: { [string]: (number) -> { any } } = {}
for _, armor in { "Plate", "Leather", "Cloth" } do
	PIECES[`Helmet.{armor}`] = function(tier)
		return { helmet(armor, tier) }
	end
	PIECES[`Shoulders.{armor}`] = function(tier)
		return { shoulder(armor, tier, -1), shoulder(armor, tier, 1) }
	end
	PIECES[`Chest.{armor}`] = function(tier)
		return { layered(`{armor}Chest{tier}`) }
	end
	PIECES[`Gloves.{armor}`] = function(tier)
		local model = `{armor}Gloves{tier}`
		return {
			limb("LeftLowerArm", model, GLOVE_FILL, GLOVE_Y),
			limb("RightLowerArm", model, GLOVE_FILL, GLOVE_Y),
		}
	end
	PIECES[`Boots.{armor}`] = function(tier)
		local model = `{armor}Boots{tier}`
		return {
			limb("LeftLowerLeg", model, BOOT_FILL, BOOT_Y, BOOT_Z_OF[model] or BOOT_Z),
			limb("RightLowerLeg", model, BOOT_FILL, BOOT_Y, BOOT_Z_OF[model] or BOOT_Z),
		}
	end
end

-- Piezas de silueta de la clase (Data/Feedback.Silhouettes) que tapa cada ranura
-- puesta. El halo del Sacerdote flota sobre la cabeza y se queda.
GearLooks.Replaces = {
	Helmet = { RangerHood = true, RangerHoodLining = true, MageHat = true, WarlockHood = true },
	Shoulders = { WarriorPauldron = true },
} :: { [string]: { [string]: boolean } }

-- Armas: cada malla está de pie (la punta o la cabeza hacia +Y) y se estira a
-- `Length` studs de alto. `Grip` es cuánto queda el centro por delante de la
-- mano sobre ese eje, en fracción del largo.
type WeaponShape = {
	Hand: "RightHand" | "LeftHand",
	Length: number,
	Grip: number,
	Held: "Forward" | "Upright",
	Model: string?, -- usa las mallas de otra arma
}

local WEAPONS: { [string]: WeaponShape } = {
	Warrior = { Hand = "RightHand", Length = 3.6, Grip = 0.38, Held = "Forward" },
	Greatsword = { Hand = "RightHand", Length = 5.6, Grip = 0.25, Held = "Forward" },
	Axe = { Hand = "RightHand", Length = 3.2, Grip = 0.35, Held = "Forward" },
	GreatAxe = { Hand = "RightHand", Length = 5.4, Grip = 0.25, Held = "Forward" },
	Paladin = { Hand = "RightHand", Length = 3.2, Grip = 0.35, Held = "Forward" },
	Hammer = { Hand = "RightHand", Length = 4.5, Grip = 0.25, Held = "Forward" },
	Ranger = { Hand = "LeftHand", Length = 4, Grip = 0, Held = "Upright" },
	Mage = { Hand = "RightHand", Length = 6, Grip = 0.22, Held = "Upright" },
	Priest = { Hand = "RightHand", Length = 6, Grip = 0.22, Held = "Upright" },
	Warlock = { Hand = "RightHand", Length = 2, Grip = 0.35, Held = "Forward" },
	Crossbow = { Hand = "RightHand", Length = 3.2, Grip = 0.22, Held = "Forward" },
	Staff = { Hand = "RightHand", Length = 6, Grip = 0.22, Held = "Upright" },
	Wand = { Hand = "RightHand", Length = 2, Grip = 0.35, Held = "Forward", Model = "Warlock" },
	Dagger = { Hand = "RightHand", Length = 2.2, Grip = 0.32, Held = "Forward" },
	Mace = { Hand = "RightHand", Length = 2.6, Grip = 0.35, Held = "Forward", Model = "Paladin" },
}

-- El bastón con el antebrazo por delante (Data/Stances, "Staff"): de pie, tomado
-- casi del medio.
local STAFF_GRIP = 0.08

local SHIELD_HEIGHT = 2.6
-- Con el brazo colgando, y por delante del cuerpo con el brazo en guardia
-- (Data/Stances, "Shield").
local SHIELD_HUNG = CFrame.new(-0.4, 0.6, -0.2) * CFrame.Angles(0, math.rad(45), 0)
local SHIELD_RAISED = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0)

-- Libro y orbe: alto, y dónde van con el brazo colgando o con el antebrazo por
-- delante (Data/Stances, "Focus"), de pie sobre la mano.
local FOCUSES: { [string]: { Length: number, Hung: CFrame, Raised: CFrame } } = {
	Book = {
		Length = 1.15,
		Hung = CFrame.new(-0.2, -0.2, 0.2) * CFrame.Angles(0, math.rad(90), 0),
		Raised = CFrame.new(0, -0.1, -0.35) * CFrame.Angles(math.rad(-90), 0, 0),
	},
	Orb = {
		Length = 0.9,
		Hung = CFrame.new(0, -0.5, 0.2),
		Raised = CFrame.new(0, -0.1, -0.42) * CFrame.Angles(math.rad(-90), 0, 0),
	},
}

-- Giro propio de una malla que no salió mirando como las demás.
local BOW_TURN = CFrame.Angles(0, math.rad(90), 0) -- la cuerda hacia el personaje
-- La hoja de canto, en las que salieron con la punta hacia abajo.
local BLADE_FLIP = CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.pi)
-- Media vuelta: el frente del escudo hacia afuera y la tapa del libro hacia el
-- jugador, que es el lado que ve la cámara.
local HALF_TURN = CFrame.Angles(0, math.pi, 0)
local TURNS: { [string]: CFrame } = {
	RangerWeapon1 = BOW_TURN,
	RangerWeapon2 = BOW_TURN,
	-- La hoja de canto, no acostada.
	WarriorWeapon1 = CFrame.Angles(0, math.rad(90), 0),
	WarriorWeapon2 = CFrame.Angles(0, math.rad(90), 0),
	RangerWeapon3 = BOW_TURN,
	GreatswordWeapon1 = BLADE_FLIP,
	GreatswordWeapon2 = BLADE_FLIP,
	GreatswordWeapon3 = BLADE_FLIP,
	WarriorWeapon3 = BLADE_FLIP,
	DaggerWeapon1 = CFrame.Angles(0, math.rad(90), 0),
	DaggerWeapon2 = BLADE_FLIP,
	DaggerWeapon3 = BLADE_FLIP,
}
-- Hachas y martillos: la cabeza de canto.
for _, kind in { "Axe", "GreatAxe", "Hammer" } do
	for tier = 1, 3 do
		TURNS[`{kind}Weapon{tier}`] = CFrame.Angles(0, math.rad(90), 0)
	end
end

-- Únicos (Data/Uniques) con malla propia, que se llama como su Id, y su giro. Se
-- toman como las de su tipo; los que no están aquí usan la malla del tipo. La
-- rareza no los tiñe: perderían los colores de su jefe.
local UNIQUES: { [string]: CFrame } = {
	KragMace = CFrame.identity,
	KragGreatsword = CFrame.Angles(0, math.rad(90), 0), -- la hoja de canto
	KragBow = BOW_TURN,
	KragStaff = CFrame.identity,
	PharaohMace = CFrame.Angles(0, math.rad(90), 0), -- el disco de canto
	PharaohGreatsword = CFrame.Angles(0, math.rad(90), 0),
	PharaohBow = BOW_TURN,
	PharaohStaff = CFrame.identity,
	SpiderShield = HALF_TURN,
	SpiderBook = HALF_TURN,
	SpiderDagger = BLADE_FLIP,
	SpiderWand = CFrame.identity,
	PriestessShield = HALF_TURN,
	PriestessBook = HALF_TURN,
	PriestessDagger = BLADE_FLIP,
	PriestessWand = CFrame.identity,
}

-- Las piezas de mano de ese texto (formato de Feedback.WeaponPart, más
-- `Length`), y qué ranuras cubren. `raised`: con la secundaria o el bastón en guardia.
function GearLooks.Held(description: string, raised: boolean?): ({ any }, { [string]: boolean })
	local parts, slots = {}, {}
	for _, entry in string.split(description, ",") do
		local slot, kind, tier, rarity, unique = parse(entry)
		local uniqueTurn = UNIQUES[unique or ""]
		local tint = if uniqueTurn then nil else GearLooks.Tints[rarity or ""]
		-- La malla: la del único, o la de su tipo y escalón.
		local function mesh(name: string): (string, CFrame)
			if uniqueTurn then
				return unique :: string, uniqueTurn
			end
			return name, TURNS[name] or CFrame.identity
		end
		if slot == "MainHand" and WEAPONS[kind :: string] then
			local shape = WEAPONS[kind :: string]
			local model, turn = mesh(`{shape.Model or kind}Weapon{tier}`)
			local standing = raised and shape.Held == "Upright"
			local along = CFrame.new(0, shape.Length * (if standing then STAFF_GRIP else shape.Grip), 0)
			table.insert(parts, {
				Hand = shape.Hand,
				Model = model,
				Tint = tint,
				Length = shape.Length,
				Offset = (if standing or shape.Held == "Forward"
					then CFrame.Angles(math.rad(-90), 0, 0) * along
					else along) * turn,
			})
			slots.MainHand = true
		elseif slot == "OffHand" and WEAPONS[kind :: string] then
			-- La segunda arma: la misma malla y el mismo agarre, en la izquierda.
			local shape = WEAPONS[kind :: string]
			local model, turn = mesh(`{kind}Weapon{tier}`)
			table.insert(parts, {
				Hand = "LeftHand",
				Model = model,
				Tint = tint,
				Length = shape.Length,
				Offset = CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, shape.Length * shape.Grip, 0) * turn,
			})
			slots.OffHand = true
		elseif slot == "OffHand" and FOCUSES[kind :: string] then
			local focus = FOCUSES[kind :: string]
			local model, turn = mesh(`{kind}{tier}`)
			table.insert(parts, {
				Hand = "LeftHand",
				Model = model,
				Tint = tint,
				Length = focus.Length,
				Offset = (if raised then focus.Raised else focus.Hung) * turn,
			})
			slots.OffHand = true
		elseif slot == "OffHand" then
			local model, turn = mesh(`Shield{tier}`)
			table.insert(parts, {
				Hand = "LeftHand",
				Model = model,
				Tint = tint,
				Length = SHIELD_HEIGHT,
				Offset = (if raised then SHIELD_RAISED else SHIELD_HUNG) * turn,
			})
			slots.OffHand = true
		end
	end
	return parts, slots
end

-- Texto que resume lo que se ve de lo puesto ("Helmet.Plate.1.Rare,..."), para
-- publicarlo como atributo del jugador.
function GearLooks.Describe(items: {
	{
		Slot: string,
		Armor: string?,
		Class: string?,
		Weapon: string?,
		Level: number,
		Rarity: string,
		Unique: string?,
	}
}): string
	local list = {}
	for _, item in items do
		local key = `{item.Slot}.{item.Armor or ""}`
		local weapon = item.Weapon or item.Class or ""
		local look = `{GearLooks.Tier(item.Level)}.{item.Rarity}`
		if UNIQUES[item.Unique or ""] then
			look ..= `.{item.Unique}`
		end
		if item.Slot == "MainHand" and WEAPONS[weapon] then
			table.insert(list, `MainHand.{weapon}.{look}`)
		elseif item.Slot == "OffHand" then
			table.insert(list, `OffHand.{item.Weapon or "Shield"}.{look}`)
		elseif PIECES[key] then
			table.insert(list, `{key}.{look}`)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- Las piezas a pegar para ese texto, y qué ranuras cubren.
function GearLooks.Parts(description: string): ({ any }, { [string]: boolean })
	local parts, slots = {}, {}
	for _, entry in string.split(description, ",") do
		local slot, armor, tier, rarity = parse(entry)
		local build = if slot then PIECES[`{slot}.{armor}`] else nil
		if build and slot then
			for _, part in build(tonumber(tier) :: number) do
				part.Tint = GearLooks.Tints[rarity or ""]
				table.insert(parts, part)
			end
			slots[slot] = true
		end
	end
	return parts, slots
end

return GearLooks
