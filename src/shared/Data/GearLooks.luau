--!strict
-- Aspecto del equipo puesto (PLAN.md, "Aspecto del equipo"): según la ranura, el
-- tipo de armadura y el escalón del nivel de ítem, no según cada objeto. Las
-- mallas viven en ServerStorage.Gear y se pegan como las piezas de silueta
-- (Data/Feedback.Silhouettes). Prueba: solo casco y hombreras de placa, en 2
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

-- Texto que resume lo que se ve de lo puesto ("Helmet.Plate.1,..."), para
-- publicarlo como atributo del jugador.
function GearLooks.Describe(items: { { Slot: string, Armor: string?, Level: number } }): string
	local list = {}
	for _, item in items do
		local key = `{item.Slot}.{item.Armor or ""}`
		if PIECES[key] then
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
