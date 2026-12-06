--!strict
-- Zonas con forma de los jefes en difícil (PLAN.md, "Daño de los jefes"): anillo
-- con centro seguro, cono, franjas con pasillos y el suelo que se achica (un
-- anillo cuyo hueco se cierra en cada golpe). Todo en el plano (sin altura): lo
-- usan el servidor para decidir a quién pega (MobService), el cliente para
-- dibujar el aviso (MobFeedbackController) y los pilotos de tools/boss-trial.

local FLAT = Vector3.new(1, 0, 1)

local Shapes = {}

local function flat(vector: Vector3): Vector3
	return vector * FLAT
end

-- Anillo: entre `hole` y `radius` desde `center`. `pad` agranda el borde de
-- afuera y achica el hueco (el borde del personaje toca la zona).
function Shapes.InRing(center: Vector3, hole: number, radius: number, point: Vector3, pad: number): boolean
	local distance = flat(point - center).Magnitude
	return distance <= radius + pad and distance > hole - pad
end

-- Cono de `angle` grados y `length` de largo desde `origin` hacia `direction`
-- (plano y unitario). Con 180 es la media sala de adelante.
function Shapes.InCone(
	origin: Vector3,
	direction: Vector3,
	length: number,
	angle: number,
	point: Vector3,
	pad: number
): boolean
	local offset = flat(point - origin)
	local distance = offset.Magnitude
	if distance > length + pad then
		return false
	end
	if distance <= pad then
		return true
	end
	local along = offset:Dot(direction)
	local side = (offset - direction * along).Magnitude
	-- El borde del personaje cuenta: se abre el cono lo que ocupa a esa distancia.
	local spread = math.atan2(side, along)
	return spread <= math.rad(angle) / 2 + math.asin(math.min(1, pad / distance))
end

-- Franjas: `count` bandas de `width` de ancho y `length` de largo, paralelas a
-- `direction`, con pasillos de `lane` entre ellas, centradas en `origin` y
-- corridas `offset` studs hacia el costado.
export type Stripes = {
	Origin: Vector3,
	Direction: Vector3,
	Count: number,
	Width: number,
	Lane: number,
	Length: number,
	Offset: number,
}

-- Distancia al costado (desde la línea de `origin`) del centro de cada banda.
function Shapes.StripeCenters(stripes: Stripes): { number }
	local centers = {}
	local step = stripes.Width + stripes.Lane
	for index = 1, stripes.Count do
		table.insert(centers, (index - (stripes.Count + 1) / 2) * step + stripes.Offset)
	end
	return centers
end

-- La dirección al costado de las franjas (derecha de `direction`).
function Shapes.Side(direction: Vector3): Vector3
	return direction:Cross(Vector3.yAxis)
end

function Shapes.InStripes(stripes: Stripes, point: Vector3, pad: number): boolean
	local offset = flat(point - stripes.Origin)
	local along = offset:Dot(stripes.Direction)
	if math.abs(along) > stripes.Length / 2 + pad then
		return false
	end
	local side = offset:Dot(Shapes.Side(stripes.Direction))
	for _, center in Shapes.StripeCenters(stripes) do
		if math.abs(side - center) <= stripes.Width / 2 + pad then
			return true
		end
	end
	return false
end

-- Corrimiento de la segunda tanda de franjas: caen sobre los pasillos de la
-- primera (con `lane` igual a `width`, los pasillos pasan a ser franjas).
function Shapes.NextOffset(stripes: Stripes): number
	return stripes.Offset + (stripes.Width + stripes.Lane) / 2
end

return table.freeze(Shapes)
