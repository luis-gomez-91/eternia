--!strict
-- Aspecto del equipo puesto (PLAN.md, "Aspecto del equipo"): según la ranura, el
-- tipo de armadura y el escalón del nivel de ítem, no según cada objeto. Las
-- mallas viven en ServerStorage.Gear y se pegan como las piezas de silueta
-- (Data/Feedback.Silhouettes) o como las armas (Data/Feedback.Weapons). Por
-- ahora: casco y hombreras de placa, el arma de cada clase y el escudo, en 2
-- escalones; lo que no está aquí no cambia el aspecto.
-- Sin tipos de Roblox salvo CFrame y Vector3.

local GearLooks = {}

GearLooks.TierTwoLevel = 20

function GearLooks.Tier(level: number): number
	return if level >= GearLooks.TierTwoLevel then 2 else 1
end

-- Cada pieza se ajustó una vez sobre un maniquí R15 estándar; en cada jugador
-- se escala con el ancho de su cabeza o su torso.
-- Casco y hombreras, en el formato de Feedback.SilhouettePart. La hombrera sale
-- de la malla como la izquierda; la derecha es la misma girada 180°.
local function shoulder(tier: number, side: number)
	return {
		Part = "UpperTorso",
		Joint = if side < 0 then "LeftShoulder" else "RightShoulder",
		Model = `PlateShoulders{tier}`,
		Width = 0.7,
		Offset = Vector3.new(side * 0.27, 0.14, 0),
		Rotation = if side < 0 then CFrame.identity else CFrame.Angles(0, math.pi, 0),
	}
end

local function helmet(tier: number)
	return {
		Part = "Head",
		Model = `PlateHelmet{tier}`,
		Width = 1.15,
		Offset = Vector3.new(0, 0.12, 0),
		Rotation = CFrame.identity,
		HidesHair = true,
	}
end

local PIECES: { [string]: (number) -> { any } } = {
	["Helmet.Plate"] = function(tier)
		return { helmet(tier) }
	end,
	["Shoulders.Plate"] = function(tier)
		return { shoulder(tier, -1), shoulder(tier, 1) }
	end,
}

-- Armas: cada malla está de pie (la punta o la cabeza hacia +Y) y se estira a
-- `Length` studs de alto. `Grip` es cuánto queda el centro por delante de la
-- mano sobre ese eje, en fracción del largo.
type WeaponShape = { Hand: "RightHand" | "LeftHand", Length: number, Grip: number, Held: "Forward" | "Upright" }

local WEAPONS: { [string]: WeaponShape } = {
	Warrior = { Hand = "RightHand", Length = 4.4, Grip = 0.38, Held = "Forward" },
	Paladin = { Hand = "RightHand", Length = 3.2, Grip = 0.35, Held = "Forward" },
	Ranger = { Hand = "LeftHand", Length = 4, Grip = 0, Held = "Upright" },
	Mage = { Hand = "RightHand", Length = 6, Grip = 0.22, Held = "Upright" },
	Priest = { Hand = "RightHand", Length = 6, Grip = 0.22, Held = "Upright" },
	Warlock = { Hand = "RightHand", Length = 2, Grip = 0.35, Held = "Forward" },
}

local SHIELD_HEIGHT = 2.6

-- Giro propio de una malla que no salió mirando como las demás.
local BOW_TURN = CFrame.Angles(0, math.rad(90), 0) -- la cuerda hacia el personaje
local TURNS: { [string]: CFrame } = {
	RangerWeapon1 = BOW_TURN,
	RangerWeapon2 = BOW_TURN,
	-- La hoja de canto, no acostada.
	WarriorWeapon1 = CFrame.Angles(0, math.rad(90), 0),
	WarriorWeapon2 = CFrame.Angles(0, math.rad(90), 0),
}

-- Las piezas de mano de ese texto (formato de Feedback.WeaponPart, más
-- `Length`), y qué ranuras cubren.
function GearLooks.Held(description: string): ({ any }, { [string]: boolean })
	local parts, slots = {}, {}
	for _, entry in string.split(description, ",") do
		local slot, kind, tier = string.match(entry, "^(%a+)%.(%a+)%.(%d)$")
		if slot == "MainHand" and WEAPONS[kind :: string] then
			local shape = WEAPONS[kind :: string]
			local model = `{kind}Weapon{tier}`
			local along = CFrame.new(0, shape.Length * shape.Grip, 0)
			table.insert(parts, {
				Hand = shape.Hand,
				Model = model,
				Length = shape.Length,
				Offset = (if shape.Held == "Forward" then CFrame.Angles(math.rad(-90), 0, 0) * along else along)
					* (TURNS[model] or CFrame.identity),
			})
			slots.MainHand = true
		elseif slot == "OffHand" then
			local model = `Shield{tier}`
			table.insert(parts, {
				Hand = "LeftHand",
				Model = model,
				Length = SHIELD_HEIGHT,
				Offset = CFrame.new(-0.4, 0.6, -0.2)
					* CFrame.Angles(0, math.rad(45), 0)
					* (TURNS[model] or CFrame.identity),
			})
			slots.OffHand = true
		end
	end
	return parts, slots
end

-- Texto que resume lo que se ve de lo puesto ("Helmet.Plate.1,..."), para
-- publicarlo como atributo del jugador.
function GearLooks.Describe(items: { { Slot: string, Armor: string?, Class: string?, Level: number } }): string
	local list = {}
	for _, item in items do
		local key = `{item.Slot}.{item.Armor or ""}`
		if item.Slot == "MainHand" and WEAPONS[item.Class or ""] then
			table.insert(list, `MainHand.{item.Class}.{GearLooks.Tier(item.Level)}`)
		elseif item.Slot == "OffHand" then
			table.insert(list, `OffHand.Shield.{GearLooks.Tier(item.Level)}`)
		elseif PIECES[key] then
			table.insert(list, `{key}.{GearLooks.Tier(item.Level)}`)
		end
	end
	table.sort(list)
	return table.concat(list, ",")
end

-- Las piezas a pegar para ese texto, y qué ranuras cubren.
function GearLooks.Parts(description: string): ({ any }, { [string]: boolean })
	local parts, slots = {}, {}
	for _, entry in string.split(description, ",") do
		local slot, armor, tier = string.match(entry, "^(%a+)%.(%a+)%.(%d)$")
		local build = if slot then PIECES[`{slot}.{armor}`] else nil
		if build and slot then
			for _, part in build(tonumber(tier) :: number) do
				table.insert(parts, part)
			end
			slots[slot] = true
		end
	end
	return parts, slots
end

return GearLooks
