--!strict
-- Zonas que se quedan en el suelo (fichas de la Guarida de Raíz Negra): cepos
-- de Gruñón, charcos de la Madre Araña, franjas de raíz del túnel y charcos de
-- la galería. Aquí solo van las reglas puras (geometría y reparto); las pone y
-- las cobra HazardService.
--
-- Tipos de zona:
--   Trap:  círculo que queda armado; el primero que lo pisa recibe el daño y
--          queda inmovilizado, y el cepo desaparece.
--   Pool:  círculo que hace daño por segundo a todos los que están dentro
--          hasta que se acaba.
--   Strip: franja rectangular que avisa y pega una vez al llenarse.

export type Kind = "Trap" | "Pool" | "Strip"

-- Lo que una sala de mazmorra suelta mientras hay jugadores (RoomDef.Hazard).
export type RoomHazard = {
	Kind: "Strips" | "Puddles",
	Interval: number, -- segundos entre tandas
	Warn: number, -- segundos de aviso antes de que pegue
	Count: number, -- franjas por tanda (Strips)
	HardCount: number?, -- en difícil
	Width: number?, -- ancho de la franja (Strips)
	Damage: number?, -- golpe de la franja, de nivel 1 (Strips)
	Stun: number?, -- segundos inmovilizado por la franja (Strips)
	Radius: number?, -- radio del charco (Puddles)
	Life: number?, -- segundos que dura el charco (Puddles)
	Dps: number?, -- daño por segundo del charco, de nivel 1 (Puddles)
	Slow: number?, -- fracción de velocidad que quita el charco (arena movediza)
	Sand: boolean?, -- charco de arena (color y daño de Impact): no de veneno
}

local Hazards = {}

-- Cada cuánto cobran las zonas de daño por segundo.
Hazards.PoolTick = 0.5
-- Cuánto queda a la vista una franja después de pegar.
Hazards.StripFlash = 0.25
-- Margen para que el borde cuente aunque el personaje solo roce la zona.
Hazards.Margin = 1.2

-- Distancia en el plano entre dos puntos.
local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Si dos círculos se tocan.
function Hazards.Touching(a: Vector3, ra: number, b: Vector3, rb: number): boolean
	return flat(a, b) <= ra + rb
end

function Hazards.InCircle(center: Vector3, radius: number, point: Vector3): boolean
	return flat(center, point) <= radius + Hazards.Margin
end

-- Franja centrada en `center`, con `direction` a lo largo (unitaria, en el plano).
function Hazards.InStrip(center: Vector3, direction: Vector3, length: number, width: number, point: Vector3): boolean
	local offset = Vector3.new(point.X - center.X, 0, point.Z - center.Z)
	local along = offset:Dot(direction)
	local side = (offset - direction * along).Magnitude
	return math.abs(along) <= length / 2 + Hazards.Margin and side <= width / 2 + Hazards.Margin
end

-- Posiciones (a lo largo de una sala de `length` studs, de -length/2 a length/2)
-- de `count` franjas de `width` studs sin tocarse entre sí. La primera cae en
-- `focus` si se da (la franja que busca a un jugador); el resto, al azar.
function Hazards.StripOffsets(length: number, count: number, width: number, focus: number?, rng: Random): { number }
	local limit = length / 2 - width
	local result: { number } = {}
	local function free(candidate: number): boolean
		for _, other in result do
			if math.abs(other - candidate) < width * 1.5 then
				return false
			end
		end
		return true
	end
	if focus then
		table.insert(result, math.clamp(focus, -limit, limit))
	end
	local tries = 0
	while #result < count and tries < 40 do
		tries += 1
		local candidate = rng:NextNumber(-limit, limit)
		if free(candidate) then
			table.insert(result, candidate)
		end
	end
	return result
end

-- Franjas de una tanda según el modo.
function Hazards.StripCount(hazard: RoomHazard, hard: boolean): number
	return if hard and hazard.HardCount then hazard.HardCount else hazard.Count
end

-- Punto al azar dentro de una sala (centrada en 0, 0) con margen de pared.
function Hazards.RandomSpot(width: number, length: number, margin: number, rng: Random): Vector3
	return Vector3.new(
		rng:NextNumber(-width / 2 + margin, width / 2 - margin),
		0,
		rng:NextNumber(-length / 2 + margin, length / 2 - margin)
	)
end

return Hazards
