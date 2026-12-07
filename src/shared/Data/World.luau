--!strict
-- Mundo por zonas como datos (PLAN.md, "Las 5 zonas" y "Reglas de dificultad").
-- Cada zona tiene sus subáreas en orden (entrada, centro, fondo); cada subárea,
-- su banda de niveles, su fogata (punto de reaparición) y los mobs con el nivel
-- de cada uno. La geometría en caja gris la arma ArenaService; los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService.
--
-- Cada subárea tiene su forma vista de arriba (`Region`). Cada zona es un mapa
-- abierto y cerrado con su pueblo en el medio y sus 3 subáreas alrededor: el
-- Bosque Sombrío (fichas/zonas/bosque-sombrio.md, World.Shadowwood) con el
-- Molino de Hilda y las Arenas Rojas (fichas/zonas/arenas-rojas.md,
-- World.RedSands) con el Oasis de Sal. Cada subárea tiene sus cofres
-- escondidos (una vez por cuenta, ZoneService). La Ciudadela (CityDef) es la de la tarea 4: los portales de
-- las zonas que todavía no existen quedan apagados. Los nombres salen de la
-- tabla de textos: Zone.<Id>, Subarea.<Id> y Place.<Id>.

export type SpawnDef = {
	Mob: string, -- Id de Data/Mobs
	Level: number, -- nivel con que aparece (escala vida, daño y XP, ver Progression.PowerScale)
	Position: Vector3,
}

-- Cofre escondido: se abre una vez por cuenta y da `Gold` (y un punto de
-- colección). Con `Requires`, solo para quien entregó ese encargo (la sala de
-- raíces se abre al entregar el de purificarlas).
export type ChestDef = {
	Id: string,
	Position: Vector3, -- pies del cofre (Y si está en alto)
	Gold: number,
	Requires: string?,
}

export type SubareaDef = {
	Id: string,
	Zone: string,
	MinLevel: number,
	MaxLevel: number,
	-- Forma de la subárea vista de arriba: polígono de puntos (x, z) del mundo,
	-- en orden. Las subáreas de una zona no se pisan (World.SubareaAt).
	Region: { Vector2 },
	Campfire: Vector3, -- centro de la fogata, sobre el suelo
	Board: Vector3, -- tablón de encargos (Data/Quests), junto a la fogata
	-- Fogatas de más, sin tablón (las zonas grandes tienen más fogatas que
	-- subáreas, PLAN.md "Mapas abiertos"): reaparición y curación como la otra.
	ExtraCampfires: { Vector3 }?,
	Spawns: { SpawnDef },
	Chests: { ChestDef },
}

-- Fogata: la principal de una subárea lleva su Id; las de más (ExtraCampfires),
-- su número detrás ("DuneSea2"). El nombre sale de Campfire.<Id>.
export type CampfireDef = {
	Id: string,
	Zone: string,
	Subarea: string,
	Position: Vector3,
}

export type ZoneDef = {
	Id: string,
	MinLevel: number, -- el portal de la ciudad se enciende en este nivel (PortalDef.Level)
	MaxLevel: number,
	Subareas: { SubareaDef }, -- en orden; la primera es la entrada desde el portal
}

-- Portal de la plaza de portales: se enciende en `Level` (el nivel mínimo de
-- la zona) si la zona ya existe en `World.Zones`; si no, queda apagado con el
-- cartel "Próximamente".
export type PortalDef = {
	Zone: string,
	Level: number,
	Accent: Color3, -- color de la zona cuando está encendido
	Position: Vector3, -- centro de la base; el portal mira al centro de la plaza
}

-- Lugar de la ciudad (punto en caja gris con su cartel, Place.<Id>). Los
-- cerrados son de adorno hasta su fase (ver la ficha de la Ciudadela).
export type PlaceDef = {
	Id: string,
	Position: Vector3,
	Open: boolean,
}

-- Ciudadela de Eternia (fichas/zonas/ciudadela.md): una terraza circular con la
-- plaza central (fuente y fogata, adonde lleva volver a la ciudad), la plaza de
-- portales al norte (-Z) y el muelle al sur, más abajo.
export type CityDef = {
	Center: Vector3, -- centro de la plaza central (la fuente)
	Radius: number, -- radio de la terraza
	Spawn: Vector3, -- fogata de la ciudad: punto de aparición y de reaparición
	PortalPlaza: Vector3,
	Portals: { PortalDef },
	Places: { PlaceDef },
	Dummies: { Vector3 }, -- muñecos de la zona de práctica
	-- Zona de práctica: el único lugar de la ciudad donde se puede pelear.
	Practice: { Center: Vector3, Radius: number },
	Dock: Vector3, -- centro del muelle, al pie de la escalinata
}
local World = {}

-- Segundos de espera al morir antes de reaparecer en la última fogata.
World.RespawnTime = 10
-- Volver a la ciudad: segundos de canalización. Se corta al recibir daño o al
-- moverse más de `ReturnMoveTolerance` studs desde donde empezó.
World.ReturnChannel = 5
World.ReturnMoveTolerance = 2
-- Distancia al centro de la fogata para tomarla como punto de reaparición y
-- recuperar vida fuera de combate (`CampfireHeal` de la vida máxima por segundo).
World.CampfireRadius = 12
World.CampfireHeal = 0.1
-- Valor del atributo "Zone" del jugador mientras está en la ciudad.
World.City = "City"

-- Separación mínima entre las zonas y con la ciudad (de borde a borde): más
-- que el radio de carga del place (StreamingTargetRadius, 1.024), así desde
-- una zona no se ve nada de otra (PLAN.md, "Mapas abiertos").
World.ZoneSpacing = 1500
-- Pendiente más empinada que se puede subir caminando (grados): la de los
-- jugadores (StarterPlayer.CharacterMaxSlopeAngle en default.project.json) y
-- la de los mobs (MobService). Las paredes del relieve son más empinadas.
World.MaxSlope = 50
-- Quien cae por debajo de esta altura vuelve a su punto de reaparición
-- (WorldService): el seguro por si alguien sale del mapa.
World.FallLimit = -50

-- Relieve de las zonas (PLAN.md, "Alturas y rincones") ----------------------
-- El suelo de cada zona es una función de su plano, `GroundAt(u, v)`: la altura
-- del suelo en ese punto, con las colinas, la montaña, la hondonada, los caminos
-- tallados, el agua y los bordes. ArenaService la escribe en Terrain al arrancar
-- y los puntos del plano (`At`) ya quedan sobre ese suelo. Las piezas comunes:

local function smooth(edge0: number, edge1: number, x: number): number
	local t = math.clamp((x - edge0) / (edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Radio de una forma con el borde irregular: `radius` ± `wobble` según el ángulo.
local function wobbly(offset: Vector2, radius: number, wobble: number, seed: number): number
	local angle = math.atan2(offset.Y, offset.X)
	return radius + wobble * math.noise(math.cos(angle) * 1.8, math.sin(angle) * 1.8, seed)
end

-- Distancia de `p` al segmento `a`–`b` y cuánto avanzó por él (0 a 1).
local function alongSegment(p: Vector2, a: Vector2, b: Vector2): (number, number)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude, t
end

-- Curva suave (Catmull-Rom) que pasa por los puntos { u, v, ... }, con un punto
-- cada `step` studs más o menos (los valores de más, como la altura de un
-- camino, se interpolan igual). Los caminos se dibujan y se tallan por ella:
-- no hacen esquinas en cada punto (PLAN.md, "Caminos en curva").
function World.Curve(points: { { number } }, step: number): { { number } }
	local out = {}
	local n = #points
	for i = 1, n - 1 do
		local p0, p1, p2, p3 = points[math.max(i - 1, 1)], points[i], points[i + 1], points[math.min(i + 2, n)]
		local length = math.sqrt((p2[1] - p1[1]) ^ 2 + (p2[2] - p1[2]) ^ 2)
		local steps = math.max(1, math.ceil(length / step))
		for s = 0, steps - 1 do
			local t = s / steps
			local t2, t3 = t * t, t * t * t
			local point = {}
			for c = 1, #p1 do
				point[c] = 0.5
					* (
						2 * p1[c]
						+ (p2[c] - p0[c]) * t
						+ (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t2
						+ (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t3
					)
			end
			table.insert(out, point)
		end
	end
	table.insert(out, table.clone(points[n]))
	return out
end

-- Caminos que cambian de altura (puntos { u, v, altura }), ya en curva y con
-- su caja en el plano para descartarlos rápido.
type Road = { Points: { { number } }, Min: Vector2, Max: Vector2 }
local ROAD_FLAT = 7 -- medio ancho llano de arriba (14 studs)
-- Pendiente de los lados de un camino (alto por ancho): más empinada que
-- World.MaxSlope, así a un rellano se sube por el camino y no por su costado.
local ROAD_STEEP = 1.5
local ROAD_SIDE = 30 -- hasta dónde se juntan sus lados con el suelo

local function makeRoads(list: { { { number } } }): { Road }
	local roads = {}
	for _, points in list do
		local curve = World.Curve(points, 6)
		local min, max = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
		for _, point in curve do
			min = min:Min(Vector2.new(point[1], point[2]))
			max = max:Max(Vector2.new(point[1], point[2]))
		end
		local reach = Vector2.one * (ROAD_FLAT + ROAD_SIDE)
		table.insert(roads, { Points = curve, Min = min - reach, Max = max + reach })
	end
	return roads
end

-- Caminos tallados: llevan su altura y a los lados (con ROAD_STEEP) se juntan
-- con el suelo. Cada camino toma la altura de su punto más cercano (así no quedan
-- escalones en las uniones de sus tramos).
local function carveRoads(p: Vector2, h: number, roads: { Road }): number
	for _, road in roads do
		if p.X >= road.Min.X and p.Y >= road.Min.Y and p.X <= road.Max.X and p.Y <= road.Max.Y then
			local nearest, level = math.huge, 0
			local points = road.Points
			for i = 2, #points do
				local a, b = points[i - 1], points[i]
				local dist, along = alongSegment(p, Vector2.new(a[1], a[2]), Vector2.new(b[1], b[2]))
				if dist < nearest then
					nearest, level = dist, a[3] + (b[3] - a[3]) * along
				end
			end
			if nearest < ROAD_FLAT + ROAD_SIDE then
				local away = math.max(0, nearest - ROAD_FLAT) * ROAD_STEEP
				h = if level >= h then math.max(h, level - away) else math.min(h, level + away)
			end
		end
	end
	return h
end

-- Meseta de borde irregular: llana a `level` y con paredes de roca (`steep`
-- studs de alto por cada stud de ancho) alrededor.
type Plateau = { Center: Vector2, Radius: number, Level: number, Steep: number, Seed: number }

local function plateau(p: Vector2, h: number, shape: Plateau): number
	local offset = p - shape.Center
	local edge = wobbly(offset, shape.Radius, 3, shape.Seed)
	local r = offset.Magnitude
	if r < edge then
		return math.max(h, shape.Level)
	end
	local fall = shape.Level - (r - edge) * shape.Steep
	return if fall > h then fall else h
end

-- Anillo de roca (una cueva a cielo abierto, una guarida, el claro del jefe):
-- paredes de `height` studs entre `inner` y `outer`, con una abertura de
-- `gapHalf` radianes hacia `gap` (dirección en el plano).
type Ring = { Center: Vector2, Inner: number, Outer: number, Height: number, Gap: Vector2, GapHalf: number }

local function rockRing(p: Vector2, h: number, ring: Ring): number
	local offset = p - ring.Center
	local r = offset.Magnitude
	if r > ring.Outer + 1 or r < ring.Inner - 1 then
		return h
	end
	local direction = if r > 0 then offset / r else Vector2.zero
	if direction:Dot(ring.Gap.Unit) > math.cos(ring.GapHalf) then
		return h
	end
	local rise = math.min(r - ring.Inner + 1, ring.Outer + 1 - r) * 4
	local top = ring.Height + 3 * math.noise(p.X / 7, p.Y / 7, 1.9)
	return math.max(h, math.min(rise, top))
end

-- Bordes: el anillo de montañas sube empinado desde lo que se camina. El borde
-- de abajo va en curva (entre `walk` y `walk` + 12, nunca más adentro).
local function borderHeight(u: number, v: number, h: number, walk: number, top: number): number
	local start = walk + 12 * math.clamp(math.noise(u / 90, v / 90, 6.1) + 0.5, 0, 1)
	local reach = math.max(math.abs(u), math.abs(v)) - start
	if reach > 0 then
		return math.max(h, math.min(reach * 3.5, top + 15 * math.noise(u / 40, v / 40, 3.3)))
	end
	return h
end

-- Lomas suaves: llanas en los lugares de `flat` ({ u, v, radio }).
local function hills(p: Vector2, amplitude: number, flat: { { number } }): number
	local level = 1
	for _, spot in flat do
		level = math.min(level, smooth(spot[3], spot[3] + 30, (p - Vector2.new(spot[1], spot[2])).Magnitude))
	end
	return level * amplitude * (math.noise(p.X / 70, p.Y / 50, 1.7) + 0.5 * math.noise(p.X / 23, p.Y / 31, 4.2))
end

-- Plano del Bosque Sombrío (fichas/zonas/bosque-sombrio.md, "Mapa"): un mapa
-- abierto de 700 studs por lado, lejos de la ciudad, con el Molino de Hilda en
-- el medio. Los puntos se escriben en coordenadas del plano: `u` hacia el
-- este (+X) y `v` hacia el sur (+Z), desde el centro de la zona; lo que se
-- camina llega a unos 310 studs del centro y el resto es el anillo de montañas
-- que la cierra (solo se sale por el portal o volviendo a la ciudad).
local SW_ORIGIN = Vector3.new(-2000, 0, -400)
local SW_WATER_BED = -4

-- Relieve del Bosque: lomas suaves (más altas en el Bosque Profundo), el río
-- en curva y el lago hundidos, el arroyo escondido, la Colina del Templo Verde
-- (dos rellanos con los campamentos goblin, a 13 y 26 studs, y la cima con el
-- templo a 40, con su camino que sube dando vueltas), el peñón del mirador,
-- los anillos de roca de la cueva de las arañas, la guarida de Colmillo Gris y
-- el claro del Ogro, y el anillo de montañas del borde.
local SW_RIVER = { V = -60, Half = 10, From = -30 }
local SW_LAKE = { Center = Vector2.new(-245, -30), Radius = 34 }
local SW_STREAM = { From = Vector2.new(-305, -100), To = Vector2.new(-262, -50), Half = 3 }
local SW_HILL: { Plateau } = {
	-- Rellano oeste (campamento A).
	{ Center = Vector2.new(110, -190), Radius = 34, Level = 13, Steep = 2.5, Seed = 1.1 },
	-- Rellano este (campamento B).
	{ Center = Vector2.new(252, -168), Radius = 32, Level = 26, Steep = 2.5, Seed = 2.3 },
	-- Cima con el templo.
	{ Center = Vector2.new(182, -238), Radius = 38, Level = 40, Steep = 2.5, Seed = 3.7 },
	-- Peñascos detrás del templo (la silueta de la montaña; no se suben).
	{ Center = Vector2.new(148, -270), Radius = 9, Level = 58, Steep = 4, Seed = 4.9 },
	{ Center = Vector2.new(218, -276), Radius = 8, Level = 52, Steep = 4, Seed = 5.6 },
	-- Peñón del mirador, al sur del pueblo.
	{ Center = Vector2.new(-40, 205), Radius = 14, Level = 12, Steep = 2.5, Seed = 6.2 },
}
local SW_RINGS: { Ring } = {
	-- Cueva de las arañas: abierta al sur.
	{
		Center = Vector2.new(-160, -122),
		Inner = 19,
		Outer = 27,
		Height = 16,
		Gap = Vector2.new(0, 1),
		GapHalf = math.rad(38),
	},
	-- Guarida de Colmillo Gris: abierta hacia el bosque (sureste).
	{
		Center = Vector2.new(-262, -262),
		Inner = 21,
		Outer = 28,
		Height = 12,
		Gap = Vector2.new(0.87, 0.5),
		GapHalf = math.rad(35),
	},
	-- Claro del Ogro: abierto hacia el camino del pueblo.
	{
		Center = Vector2.new(-200, 225),
		Inner = 30,
		Outer = 37,
		Height = 10,
		Gap = Vector2.new(80, -55),
		GapHalf = math.rad(22),
	},
}
-- Caminos que suben: a los rellanos y a la cima de la colina, y al mirador.
local SW_ROAD_POINTS = {
	{ { 118, -118, 0 }, { 112, -160, 13 } },
	{ { 130, -175, 13 }, { 165, -160, 17 }, { 205, -150, 22 }, { 232, -156, 26 } },
	{ { 248, -190, 26 }, { 225, -222, 33 }, { 205, -232, 40 } },
	{ { -60, 175, 0 }, { -42, 200, 12 } },
}
local SW_ROADS = makeRoads(SW_ROAD_POINTS)
-- Lugares que se dejan llanos (centro u, v y radio).
local SW_FLAT = {
	{ 15, 50, 75 }, -- el pueblo
	{ -150, 20, 28 },
	{ 120, -100, 24 },
	{ 190, 200, 32 },
	{ 250, 60, 24 },
	{ -200, 225, 40 },
	{ -220, 92, 30 },
	{ -160, -122, 30 },
	{ -262, -262, 30 },
	{ 140, 30, 42 },
	{ 166, 124, 40 },
	{ 22, 145, 34 },
	{ 60, -292, 20 },
	{ 285, -250, 28 },
	{ -230, -195, 25 },
	{ 30, -245, 15 },
	{ -100, -240, 18 },
}

local function swRiverV(u: number): number
	return SW_RIVER.V + 7 * math.sin(u / 50 + 0.6)
end

-- Distancia (con signo) de (u, v) a la orilla del río o del lago: negativa adentro.
local function swWaterDistance(u: number, v: number): number
	local river
	if u >= SW_RIVER.From then
		river = math.abs(v - swRiverV(u))
	else
		river = (Vector2.new(u, v) - Vector2.new(SW_RIVER.From, swRiverV(SW_RIVER.From))).Magnitude
	end
	river -= SW_RIVER.Half + 2 * math.noise(u / 20, 0.5, 4.4)
	local offset = Vector2.new(u, v) - SW_LAKE.Center
	local lake = offset.Magnitude - wobbly(offset, SW_LAKE.Radius, 4, 1.3)
	return math.min(river, lake)
end

-- El arroyo escondido que baja de las montañas al lago (angosto, se salta).
local function swInStream(u: number, v: number): boolean
	return (alongSegment(Vector2.new(u, v), SW_STREAM.From, SW_STREAM.To)) < SW_STREAM.Half
end

local function swHeight(u: number, v: number): number
	local p = Vector2.new(u, v)
	local amplitude = 2.5 + 3 * smooth(-60, -220, u)
	local h = hills(p, amplitude, SW_FLAT)
	for _, shape in SW_HILL do
		h = plateau(p, h, shape)
	end
	for _, ring in SW_RINGS do
		h = rockRing(p, h, ring)
	end
	h = carveRoads(p, h, SW_ROADS)
	-- Río, lago y arroyo hundidos, con la orilla en bajada.
	local water = swWaterDistance(u, v)
	if water < 5 then
		h = math.min(h, SW_WATER_BED * (1 - math.clamp(water / 5, 0, 1)))
	end
	local stream = alongSegment(p, SW_STREAM.From, SW_STREAM.To)
	if stream < SW_STREAM.Half + 3 then
		h = math.min(h, SW_WATER_BED * (1 - math.clamp((stream - SW_STREAM.Half) / 3, 0, 1)))
	end
	return borderHeight(u, v, h, 310, 85)
end

local function sw(u: number, v: number, y: number?): Vector3
	return SW_ORIGIN + Vector3.new(u, swHeight(u, v) + (y or 0), v)
end

-- Polígono del plano de una zona (en orden, sin repetir el primero, en
-- coordenadas u, v desde `origin`) a coordenadas del mundo.
local function planRegion(origin: Vector3, points: { { number } }): { Vector2 }
	local region = {}
	for _, point in points do
		table.insert(region, Vector2.new(origin.X + point[1], origin.Z + point[2]))
	end
	return region
end

local function swRegion(points: { { number } }): { Vector2 }
	return planRegion(SW_ORIGIN, points)
end

-- Rasgos del relieve en los datos de una zona, para las pruebas: las formas
-- altas o hundidas (centro y alcance) cuyas paredes no se suben.
type Peak = { Center: Vector2, Reach: number }

World.Shadowwood = {
	Origin = SW_ORIGIN,
	At = sw,
	GroundAt = swHeight,
	Half = 350, -- medio lado de la zona, con los bordes
	Walkable = 310, -- medio lado de lo que se camina
	WaterBed = SW_WATER_BED,
	Roads = SW_ROAD_POINTS,
	Hill = SW_HILL,
	Peaks = {
		{ Center = SW_HILL[3].Center, Reach = 70 },
		{ Center = SW_HILL[6].Center, Reach = 40 },
	} :: { Peak },
	InStream = swInStream,
	-- Molino de Hilda: el pueblo, adonde llega el portal. Lo atacan los
	-- goblins del evento de zona (ZoneEvents).
	Mill = sw(30, 20),
	-- Claro del suroeste con el Ogro del Claro (jefe de la historia 2), cerrado
	-- por un anillo de roca abierto hacia el camino.
	OgreClearing = sw(-200, 225),
	-- Río de oeste a este entre el Claro y las Ruinas: un cauce hundido en curva
	-- con agua donde se nada, que nace en unas rocas en u = RiverFrom y se mete
	-- en las montañas del este. El puente de piedra del camino a las Ruinas lo cruza.
	RiverV = swRiverV,
	RiverFrom = SW_RIVER.From,
	Bridge = sw(120, swRiverV(120)),
	-- Lago neblinoso y árbol gigante del Bosque Profundo.
	Lake = sw(SW_LAKE.Center.X, SW_LAKE.Center.Y),
	GiantTree = sw(-230, -195),
	-- Guarida de Colmillo Gris (anillo de roca) al fondo noroeste.
	Den = sw(-262, -262),
	-- Cueva de las arañas (anillo de roca abierto al sur) y cortina de telarañas.
	SpiderCave = sw(-160, -122),
	Webs = sw(-220, 92),
	Stream = SW_STREAM,
	-- Peñón del mirador al sur del pueblo, junto a los acantilados.
	Lookout = sw(-40, 205),
	-- La Colina del Templo Verde: el templo en la cima (el lugar alto con vista
	-- de la zona), con el cristal morado y la puerta de la Guarida de Raíz Negra.
	Temple = sw(182, -238),
	DungeonDoor = sw(182, -264),
	-- Campamentos goblin de las Ruinas: A y B en los rellanos de la colina y C,
	-- el aserradero del borde este, al pie; el del Claro y su puesto de vigía.
	RuinCamps = { sw(108, -192), sw(254, -166), sw(285, -250) },
	GoblinCamp = sw(190, 200),
	GoblinPost = sw(250, 60),
	RootChamber = sw(60, -292),
}

-- El punto cae en el agua del Bosque (río o lago), con `margin` studs de más.
function World.Shadowwood.InWater(position: Vector3, margin: number?): boolean
	return swWaterDistance(position.X - SW_ORIGIN.X, position.Z - SW_ORIGIN.Z) <= (margin or 0)
end

-- Plano de las Arenas Rojas (fichas/zonas/arenas-rojas.md, "Mapa"): un mapa
-- abierto de 840 studs por lado al norte de la ciudad, lejos de ella y del
-- Bosque, con el Oasis de Sal en el medio. Mismas coordenadas que el Bosque
-- (`u` al este y `v` al sur desde el centro, `RedSands.At`); lo que se camina
-- llega a unos 375 studs del centro y el resto es el anillo de mesetas rojas
-- que la cierra.
local RS_ORIGIN = Vector3.new(0, 0, -2300)

-- Relieve de las Arenas: dunas suaves, la Meseta del Escorpión (un tercio del
-- Mar de Dunas, con un rellano a 35 studs y la cima a 70), la hondonada de la
-- Ciudad Enterrada (25 studs abajo), las crestas del cañón de Rashid, el
-- recoveco de la cortina de arena, los caminos que suben y bajan tallados en
-- el relieve, las piletas y el anillo de mesetas del borde. Las paredes de la
-- meseta, la hondonada, el cañón y el borde son más empinadas que
-- World.MaxSlope: solo se sube o se baja por los caminos.
local RS_MESA = { Center = Vector2.new(-270, -270), Radius = 175, Top = 85, Shelf = 35, Peak = 70 }
local RS_BASIN = { Center = Vector2.new(230, -260), Radius = 138, Floor = -25 }
local RS_CANYON = { From = Vector2.new(215, 215), To = Vector2.new(380, 380), Half = 24, Height = 46 }
-- Las dos paredes del recoveco contra las mesetas del oeste (cofre de la cortina).
local RS_ALCOVE = {
	{ Vector2.new(-380, -73), Vector2.new(-342, -73) },
	{ Vector2.new(-380, -47), Vector2.new(-342, -47) },
}
local RS_WATER_BED = -4
-- Piletas: centro y radio (con un borde irregular de ±3).
local RS_POOLS = { { Vector2.new(0, 0), 22 }, { Vector2.new(-250, -50), 17 } }
-- Caminos que cambian de altura: puntos { u, v, altura }.
local RS_ROAD_POINTS = {
	-- Del pie de la meseta al rellano.
	{ { -95, -165, 0 }, { -150, -245, 35 } },
	-- Del rellano a la cima, por el lado norte.
	{ { -160, -215, 35 }, { -205, -170, 55 }, { -250, -190, 70 }, { -258, -215, 70 } },
	-- De la fogata 3 al fondo de la ciudad: la avenida que baja.
	{ { 230, -105, 0 }, { 230, -200, -25 } },
	-- Del cementerio al barrio oeste.
	{ { 40, -212, 0 }, { 125, -245, -25 } },
}
local RS_ROADS = makeRoads(RS_ROAD_POINTS)
-- Lugares que se dejan llanos (centro u, v y radio): pueblo, fogatas y
-- campamentos sobre el suelo de la zona.
local RS_FLAT = {
	{ 0, 10, 95 },
	{ -250, -50, 55 },
	{ -205, -30, 25 },
	{ -60, -260, 25 },
	{ 210, -80, 25 },
	{ 170, 50, 35 },
	{ 262, -18, 20 },
	{ -95, -25, 45 },
	{ -350, -5, 30 },
	{ -50, -195, 30 },
	{ -25, -295, 45 },
	{ -330, 50, 15 },
	{ -362, -60, 25 },
}

local function rsHeight(u: number, v: number): number
	local p = Vector2.new(u, v)
	-- Dunas: suaves en el Oasis, más altas al oeste; llanas en los lugares de RS_FLAT.
	local h = hills(p, 1.2 + 3 * smooth(-120, -260, u), RS_FLAT)
	-- Meseta: rellano y cima con paredes de roca.
	local mesa = p - RS_MESA.Center
	local r = mesa.Magnitude
	local outer = wobbly(mesa, RS_MESA.Radius, 10, 3.1)
	local top = wobbly(mesa, RS_MESA.Top, 8, 5.3)
	if r < outer then
		local level = if r < top - 10
			then RS_MESA.Peak
			elseif r < top then RS_MESA.Shelf + (RS_MESA.Peak - RS_MESA.Shelf) * (top - r) / 10
			elseif r < outer - 12 then RS_MESA.Shelf
			else RS_MESA.Shelf * (outer - r) / 12
		h = math.max(h, level + 0.6 * math.noise(u / 17, v / 17, 2.2))
	end
	-- Hondonada de la Ciudad Enterrada.
	local basin = p - RS_BASIN.Center
	local rim = wobbly(basin, RS_BASIN.Radius, 10, 7.7)
	if basin.Magnitude < rim then
		local depth = if basin.Magnitude < rim - 12 then 1 else (rim - basin.Magnitude) / 12
		h = math.min(h, RS_BASIN.Floor * depth + 0.5 * math.noise(u / 15, v / 15, 6.6))
	end
	-- Crestas del cañón de Rashid, a los dos lados del paso.
	local d, t = alongSegment(p, RS_CANYON.From, RS_CANYON.To)
	local side = d - RS_CANYON.Half
	if side > 0 and side < 30 then
		local bump = if side < 8 then side / 8 elseif side < 16 then 1 else (30 - side) / 14
		local ridge = RS_CANYON.Height * bump * smooth(0, 0.12, t) + 4 * math.noise(u / 11, v / 11, 9.1)
		h = math.max(h, ridge)
	end
	-- Paredes del recoveco: crestas angostas de 16 studs.
	for _, wall in RS_ALCOVE do
		local dist = alongSegment(p, wall[1], wall[2])
		if dist < 5 then
			h = math.max(h, math.min((5 - dist) * 5, 16 + 2 * math.noise(u / 6, v / 6, 7.3)))
		end
	end
	h = carveRoads(p, h, RS_ROADS)
	-- Piletas hundidas con agua.
	for _, pool in RS_POOLS do
		local offset = p - pool[1]
		local edge = wobbly(offset, pool[2], 3, 8.8)
		if offset.Magnitude < edge + 5 then
			local bank = math.clamp((offset.Magnitude - edge) / 5, 0, 1)
			h = math.min(h, RS_WATER_BED * (1 - bank))
		end
	end
	return borderHeight(u, v, h, 372, 85)
end

-- Punto del plano sobre el suelo de ese lugar, `y` studs más arriba.
local function rs(u: number, v: number, y: number?): Vector3
	return RS_ORIGIN + Vector3.new(u, rsHeight(u, v) + (y or 0), v)
end

World.RedSands = {
	Origin = RS_ORIGIN,
	At = rs,
	GroundAt = rsHeight,
	Half = 420,
	Walkable = 380,
	Mesa = RS_MESA,
	Basin = RS_BASIN,
	Roads = RS_ROAD_POINTS,
	Peaks = {
		{ Center = RS_MESA.Center, Reach = RS_MESA.Radius + 20 },
		{ Center = RS_BASIN.Center, Reach = RS_BASIN.Radius + 20 },
	} :: { Peak },
	-- Pozo turquesa del pueblo (pileta hundida con agua, se nada), con las
	-- carpas y las 3 carretas de la caravana alrededor (lo que defiende el
	-- evento de zona).
	Well = rs(0, 0),
	Carts = { rs(-38, 18), rs(40, 16), rs(0, -42) },
	-- Oasis chico del Mar de Dunas, con la fogata 2 y la Guía Safia al este.
	SmallOasis = rs(-250, -50),
	-- Campos de sal al noroeste del pozo, campamento bandido al este y su torre
	-- de vigía (un hito), y el cañón del sureste con el escondite de Rashid.
	SaltFlats = rs(-95, -25),
	BanditCamp = rs(170, 50),
	WatchTower = rs(262, -18),
	Canyon = { From = rs(215, 215), To = rs(380, 380), Half = RS_CANYON.Half },
	Hideout = rs(305, 305),
	-- Nido del Escorpión Rey en la cima de la meseta (el lugar alto con vista de
	-- la zona) y cementerio del borde, entre las dunas y la ciudad.
	Nest = rs(-270, -270),
	Cemetery = rs(-25, -295),
	-- Recoveco de la cortina de arena, entre dos paredes de roca.
	Alcove = rs(-362, -60),
	-- Ciudad Enterrada en el fondo de la hondonada: la avenida baja desde la
	-- fogata 3 hasta la plaza del obelisco gigante (el hito de la zona) y sigue
	-- hasta la puerta de la Tumba, contra el borde norte; 4 barrios alrededor.
	AvenueU = 230,
	GiantObelisk = rs(230, -260),
	Quarters = { rs(150, -280), rs(310, -230), rs(295, -310), rs(175, -320) },
	Gate = rs(230, -368),
	WaterBed = RS_WATER_BED,
}

-- El punto cae en el agua de las Arenas (el pozo o el oasis chico), con
-- `margin` studs de más.
function World.RedSands.InWater(position: Vector3, margin: number?): boolean
	local p = Vector2.new(position.X - RS_ORIGIN.X, position.Z - RS_ORIGIN.Z)
	for _, pool in RS_POOLS do
		local offset = p - pool[1]
		if offset.Magnitude <= wobbly(offset, pool[2], 3, 8.8) + (margin or 0) then
			return true
		end
	end
	return false
end

local function swSpawn(mob: string, level: number, u: number, v: number): SpawnDef
	return { Mob = mob, Level = level, Position = sw(u, v) }
end

local function swChest(id: string, u: number, v: number, y: number, gold: number, requires: string?): ChestDef
	return { Id = id, Position = sw(u, v, y), Gold = gold, Requires = requires }
end

local SWP = World.Shadowwood

local Shadowwood: ZoneDef = {
	Id = "Shadowwood",
	MinLevel = 1,
	MaxLevel = 10,
	Subareas = {
		{
			-- Campos alrededor del pueblo, del bosque al cañón y hasta los
			-- acantilados; el Ogro en su claro del suroeste.
			Id = "MillClearing",
			Zone = "Shadowwood",
			MinLevel = 1,
			MaxLevel = 3,
			Region = swRegion({
				{ -310, 150 },
				{ -110, 120 },
				{ -90, -20 },
				{ -20, -70 },
				{ 310, -70 },
				{ 310, 310 },
				{ -310, 310 },
			}),
			-- En el pueblo, junto al molino: adonde llega el portal.
			Campfire = sw(0, 50),
			Board = sw(-12, 44),
			Spawns = {
				-- Campamento goblin que saquea el grano (sureste)
				swSpawn("GoblinRaider", 2, 182, 192),
				swSpawn("GoblinRaider", 2, 198, 194),
				swSpawn("GoblinRaider", 3, 184, 208),
				swSpawn("GoblinRaider", 3, 200, 210),
				-- Puesto de vigía goblin junto al cañón
				swSpawn("GoblinRaider", 3, 244, 54),
				swSpawn("GoblinRaider", 3, 256, 58),
				swSpawn("GoblinRaider", 3, 250, 70),
				-- Lobos sueltos en los campos de trigo
				swSpawn("GreyWolf", 1, 125, 25),
				swSpawn("GreyWolf", 1, 138, 35),
				swSpawn("GreyWolf", 1, 130, 45),
				swSpawn("GreyWolf", 2, 160, 120),
				swSpawn("GreyWolf", 2, 172, 128),
				swSpawn("GreyWolf", 2, 15, 140),
				swSpawn("GreyWolf", 2, 28, 150),
				-- Jefe de la historia 2, en su claro del suroeste
				{ Mob = "ClearingOgre", Level = 5, Position = SWP.OgreClearing },
			},
			Chests = {
				swChest("MillBack", 42, 8, 0, 50),
				swChest("UnderBridge", 125, swRiverV(125), 0, 60),
				swChest("GoblinCamp", 210, 218, 0, 70),
			},
		},
		{
			-- Oeste y noroeste: árboles altos, niebla, telarañas y el lago.
			Id = "DeepForest",
			Zone = "Shadowwood",
			MinLevel = 4,
			MaxLevel = 7,
			Region = swRegion({
				{ -310, -310 },
				{ 10, -310 },
				{ -20, -70 },
				{ -90, -20 },
				{ -110, 120 },
				{ -310, 150 },
			}),
			-- Claro de las luciérnagas, a la entrada del bosque desde el pueblo.
			Campfire = sw(-150, 20),
			Board = sw(-162, 14),
			Spawns = {
				-- Telarañas entre los troncos
				swSpawn("VenomSpider", 4, -214, 84),
				swSpawn("VenomSpider", 4, -228, 96),
				swSpawn("VenomSpider", 5, -210, 102),
				-- Cueva de las arañas
				swSpawn("VenomSpider", 5, -160, -112),
				swSpawn("VenomSpider", 6, -170, -126),
				swSpawn("VenomSpider", 6, -150, -128),
				-- Nido del fondo, junto a las montañas
				swSpawn("VenomSpider", 6, -282, -125),
				swSpawn("VenomSpider", 6, -272, -138),
				-- Manada
				swSpawn("GreyWolf", 5, -80, -165),
				swSpawn("GreyWolf", 5, -92, -172),
				swSpawn("GreyWolf", 6, -84, -182),
				-- Lobos junto al tronco caído
				swSpawn("GreyWolf", 6, -122, -255),
				swSpawn("GreyWolf", 6, -134, -262),
				-- Élite raro en su guarida (cada 10 min)
				{ Mob = "GreyFang", Level = 7, Position = SWP.Den },
			},
			Chests = {
				swChest("FallenTrunk", -100, -240, 4, 80),
				swChest("WebCurtain", -258, 114, 0, 90),
				swChest("GreyFangDen", -268, -270, 0, 100),
				swChest("HiddenStream", -288, -62, 0, 110),
			},
		},
		{
			-- Noreste, pasando el río: la Colina del Templo Verde con los
			-- campamentos goblin en sus rellanos, el templo y la puerta de la
			-- mazmorra en la cima y el aserradero al pie.
			Id = "TempleRuins",
			Zone = "Shadowwood",
			MinLevel = 8,
			MaxLevel = 10,
			Region = swRegion({
				{ 10, -310 },
				{ 310, -310 },
				{ 310, -70 },
				{ -20, -70 },
			}),
			-- Al cruzar el puente, al pie de la escalinata rota.
			Campfire = sw(120, -100),
			Board = sw(132, -106),
			Spawns = {
				-- Campamento A, en el rellano oeste de la colina (13 studs). El
				-- capataz (élite) de A y B queda lejos del camino que cruza su
				-- rellano: subir despierta a los comunes y no a él (World.spec).
				swSpawn("GoblinRaider", 8, 100, -184),
				swSpawn("GoblinRaider", 8, 116, -184),
				swSpawn("GoblinShaman", 8, 100, -200),
				swSpawn("GoblinForeman", 10, 116, -200),
				-- Campamento B, en el rellano este (26 studs)
				swSpawn("GoblinRaider", 9, 246, -158),
				swSpawn("GoblinRaider", 9, 262, -158),
				swSpawn("GoblinShaman", 9, 248, -174),
				swSpawn("GoblinForeman", 10, 270, -172),
				-- Campamento C: el aserradero del borde este
				swSpawn("GoblinRaider", 9, 278, -242),
				swSpawn("GoblinShaman", 10, 292, -244),
				swSpawn("GoblinShaman", 9, 280, -258),
				swSpawn("GoblinForeman", 10, 292, -258),
				-- Guardianes de Musgo dormidos entre las columnas: al pie de la
				-- colina y dos en la cima, junto al templo
				swSpawn("MossGuardian", 9, 55, -165),
				swSpawn("MossGuardian", 9, 150, -128),
				swSpawn("MossGuardian", 10, 168, -240),
				swSpawn("MossGuardian", 10, 197, -232),
				swSpawn("MossGuardian", 10, 110, -285),
			},
			Chests = {
				swChest("StairTop", 205, -255, 0, 120),
				swChest("FallenColumn", 30, -245, 0, 130),
				swChest("RootChamber", 60, -292, 0, 150, "PurifyRoots"),
			},
		},
	},
}

local RSP = World.RedSands

local function rsRegion(points: { { number } }): { Vector2 }
	return planRegion(RS_ORIGIN, points)
end

local function rsChest(id: string, u: number, v: number, y: number, gold: number, requires: string?): ChestDef
	return { Id = id, Position = rs(u, v, y), Gold = gold, Requires = requires }
end

-- `count` mobs en círculo de `radius` studs alrededor de (u, v) del plano,
-- cada uno en `levels[i]` (el último se repite).
local function pack(mob: string, levels: { number }, u: number, v: number, count: number, radius: number): { SpawnDef }
	local list = {}
	for i = 1, count do
		local angle = (i / count) * 2 * math.pi + v * 0.01
		local level = levels[math.min(i, #levels)]
		local du = if count == 1 then 0 else math.round(math.sin(angle) * radius)
		local dv = if count == 1 then 0 else math.round(math.cos(angle) * radius)
		table.insert(list, { Mob = mob, Level = level, Position = rs(u + du, v + dv) })
	end
	return list
end

local function join(...: { SpawnDef }): { SpawnDef }
	local result = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #result + 1, result)
	end
	return result
end

-- Bordes entre las subáreas (en el plano): el Oasis rodea el pueblo y ocupa el
-- sur; el Mar de Dunas, el oeste y el noroeste; la Ciudad Enterrada, el
-- noreste. Dunas y Ciudad se tocan al norte (de RS_JOIN a RS_NORTH).
local RS_WEST = { -380, 70 } -- borde oeste entre el Oasis y las Dunas
local RS_JOIN = { -10, -130 } -- donde se juntan las 3
local RS_NORTH = { 60, -380 } -- borde norte entre las Dunas y la Ciudad
local RS_EAST = { 380, -50 } -- borde este entre el Oasis y la Ciudad

local RedSands: ZoneDef = {
	Id = "RedSands",
	MinLevel = 10,
	MaxLevel = 20,
	Subareas = {
		{
			-- El pueblo y todo el sur: campos de sal, rocas con escorpiones, el
			-- campamento bandido con su torre al este y el cañón del sureste.
			Id = "SaltOasis",
			Zone = "RedSands",
			MinLevel = 10,
			MaxLevel = 13,
			Region = rsRegion({
				{ -380, 380 },
				RS_WEST,
				{ -190, 50 },
				{ -150, -90 },
				RS_JOIN,
				{ 150, -50 },
				RS_EAST,
				{ 380, 380 },
			}),
			-- Al sur del pozo: adonde llega el portal.
			Campfire = rs(0, 48),
			Board = rs(-12, 44),
			Spawns = join(
				-- Rocas con escorpiones al sur y al suroeste
				pack("Scorpion", { 10, 10, 11 }, -110, 150, 3, 7),
				pack("Scorpion", { 11, 12, 12 }, -60, 250, 3, 7),
				pack("Scorpion", { 11, 11, 12 }, 60, 250, 3, 7),
				-- Campamento bandido al este y su torre de vigía
				pack("Bandit", { 10, 10, 11, 11 }, 170, 50, 4, 8),
				pack("Bandit", { 12, 12, 13, 13 }, 255, 8, 4, 9),
				-- Escarabajos en los campos de sal y en la arena suelta del sur
				pack("Beetle", { 11, 12, 13 }, -95, -25, 3, 8),
				pack("Beetle", { 12, 13 }, 130, 170, 2, 5),
				-- Escondite de Rashid, jefe de la historia 2, en el cañón
				pack("BanditChief", { 15 }, 305, 305, 1, 0),
				pack("Bandit", { 13, 13 }, 293, 293, 2, 10)
			),
			Chests = {
				rsChest("FallenPalm", 55, -60, 0, 150),
				rsChest("BehindTents", -58, -48, 0, 160),
				rsChest("BanditStash", 195, 70, 0, 180),
			},
		},
		{
			-- Oeste y noroeste: dunas altas, campamentos de bandidos y
			-- ballesteros, el oasis chico, el nido y el cementerio del borde.
			Id = "DuneSea",
			Zone = "RedSands",
			MinLevel = 14,
			MaxLevel = 17,
			Region = rsRegion({
				{ -380, -380 },
				RS_NORTH,
				RS_JOIN,
				{ -150, -90 },
				{ -190, 50 },
				RS_WEST,
			}),
			-- Oasis chico, al este de su pileta.
			Campfire = rs(-205, -30),
			Board = rs(-193, -36),
			-- Fogata del cementerio, entre las dunas y la ciudad.
			ExtraCampfires = { rs(-60, -260) },
			Spawns = join(
				-- Campamento junto al oasis chico (oeste)
				pack("Bandit", { 14, 14 }, -350, -5, 2, 7),
				pack("BanditArcher", { 14, 14 }, -355, -18, 2, 9),
				-- Campamento al pie de la meseta, junto a su camino
				pack("Bandit", { 14, 14, 15 }, -50, -195, 3, 7),
				pack("BanditArcher", { 14, 15 }, -55, -210, 2, 12),
				pack("Scorpion", { 14, 14, 15 }, -110, -120, 3, 7),
				-- Fuerte del rellano de la meseta (35 studs), al oeste
				pack("Bandit", { 15, 15, 16 }, -320, -140, 3, 7),
				pack("BanditArcher", { 15, 16 }, -330, -150, 2, 12),
				-- Fuerte del rellano, al norte
				pack("Bandit", { 16, 16, 16 }, -160, -330, 3, 7),
				pack("BanditArcher", { 16, 17 }, -165, -345, 2, 12),
				-- Cima de la meseta (70 studs): escorpiones y el nido del Escorpión
				-- Rey (élite cada 10 min)
				pack("Scorpion", { 16, 16 }, -290, -240, 2, 6),
				{ { Mob = "ScorpionKing", Level = 16, Position = RSP.Nest } },
				-- Cementerio al borde de la Ciudad Enterrada
				pack("Mummy", { 16, 17, 17 }, -25, -295, 3, 8),
				pack("Mummy", { 17, 17 }, 5, -335, 2, 6)
			),
			Chests = {
				-- En la cima de la meseta.
				rsChest("DuneTop", -240, -305, 0, 220),
				rsChest("CamelBones", -330, 50, 0, 240),
				rsChest("KingNest", -288, -288, 0, 280),
				rsChest("SandCurtain", -362, -60, 0, 300, "RouteBeacons"),
			},
		},
		{
			-- Noreste: la hondonada de la Ciudad Enterrada, con la avenida que baja
			-- desde la fogata, la plaza del obelisco gigante, los barrios y la
			-- puerta de la Tumba al fondo norte.
			Id = "BuriedCity",
			Zone = "RedSands",
			MinLevel = 18,
			MaxLevel = 20,
			Region = rsRegion({
				RS_NORTH,
				{ 380, -380 },
				RS_EAST,
				{ 150, -50 },
				RS_JOIN,
			}),
			-- En el borde de la hondonada, donde empieza la avenida.
			Campfire = rs(210, -80),
			Board = rs(198, -86),
			Spawns = join(
				-- Barrio este, el primero al bajar
				pack("Mummy", { 18, 19, 19 }, 310, -230, 3, 8),
				pack("MummyPriest", { 18 }, 320, -220, 1, 0),
				pack("Centurion", { 18 }, 335, -245, 1, 0),
				-- Barrio oeste
				pack("Mummy", { 18, 18, 19 }, 150, -280, 3, 8),
				pack("MummyPriest", { 19 }, 140, -270, 1, 0),
				pack("Centurion", { 19 }, 128, -292, 1, 0),
				-- Barrio del noreste
				pack("Mummy", { 19, 19, 19 }, 295, -310, 3, 8),
				pack("MummyPriest", { 19, 20 }, 305, -300, 2, 6),
				pack("Centurion", { 19 }, 317, -325, 1, 0),
				-- Barrio del noroeste, junto a la puerta
				pack("Mummy", { 19, 19, 19 }, 175, -320, 3, 8),
				pack("MummyPriest", { 20 }, 185, -310, 1, 0),
				-- Estatuas vivas en la avenida
				pack("SandGuard", { 19 }, 218, -215, 1, 0),
				pack("SandGuard", { 19 }, 242, -226, 1, 0),
				pack("SandGuard", { 20 }, 218, -300, 1, 0),
				pack("SandGuard", { 20 }, 242, -318, 1, 0)
			),
			Chests = {
				-- En la cima de una columna, subiendo por otra caída (14 studs).
				rsChest("ColumnTop", 280, -270, 14, 320),
				rsChest("SunkenHouse", 170, -334, 0, 360),
				rsChest("SealedHall", 275, -348, 0, 400, "BreakSeals"),
			},
		},
	},
}

World.Zones = {
	Shadowwood = Shadowwood,
	RedSands = RedSands,
} :: { [string]: ZoneDef }

-- Plaza de portales: 5 portales en arco al norte de su plaza, de izquierda a
-- derecha por nivel, a PORTAL_RING studs de su centro.
local CITY = Vector3.new(0, 0, 300)
local PORTAL_PLAZA = CITY + Vector3.new(0, 0, -75)
local PORTAL_RING = 26
-- Muelle: al pie de la escalinata del sur, 10 studs más abajo que la terraza.
local DOCK = CITY + Vector3.new(0, -10, 150)

local function portal(zone: string, level: number, accent: Color3, degrees: number): PortalDef
	local angle = math.rad(degrees)
	return {
		Zone = zone,
		Level = level,
		Accent = accent,
		Position = PORTAL_PLAZA + Vector3.new(math.sin(angle), 0, -math.cos(angle)) * PORTAL_RING,
	}
end

local function place(id: string, x: number, z: number, open: boolean): PlaceDef
	return { Id = id, Position = CITY + Vector3.new(x, 0, z), Open = open }
end

World.CityDef = {
	Center = CITY,
	Radius = 125,
	Spawn = CITY,
	PortalPlaza = PORTAL_PLAZA,
	-- Acentos de las paletas de PLAN.md ("Ambiente por zona").
	Portals = {
		portal("Shadowwood", 1, Color3.fromRGB(140, 70, 200), -76),
		portal("RedSands", 10, Color3.fromRGB(210, 80, 45), -38),
		portal("FrozenPeaks", 20, Color3.fromRGB(130, 200, 245), 0),
		portal("CursedMarsh", 30, Color3.fromRGB(120, 210, 60), 38),
		portal("InfernalVolcano", 40, Color3.fromRGB(255, 120, 30), 76),
	},
	Places = {
		-- Norte, junto a la plaza de portales
		place("DungeonBoard", 0, -38, true),
		place("Arena", -62, -78, false),
		place("HallOfFame", 62, -78, false),
		place("SealPortal", 0, -112, false),
		-- Oeste
		place("ClassMaster", -75, -20, true),
		place("Wardrobe", -85, 10, false),
		place("Shop", -75, 40, true),
		-- Este
		place("Blacksmith", 75, -20, true),
		place("Practice", 72, 10, true),
		place("RobuxShop", 75, 40, false),
		-- Sur, abajo
		{ Id = "Dock", Position = DOCK, Open = true },
	},
	Dummies = {
		CITY + Vector3.new(88, 0, -2),
		CITY + Vector3.new(88, 0, 10),
		CITY + Vector3.new(88, 0, 22),
	},
	-- Cubre los muñecos y el cartel de la zona, sin llegar al herrero ni a la
	-- tienda de Robux (a 30 studs de su centro).
	Practice = { Center = CITY + Vector3.new(80, 0, 10), Radius = 22 },
	Dock = DOCK,
} :: CityDef

-- Todas las subáreas de todas las zonas, por Id, y la subárea de cada sitio
-- de mob (para los encargos que piden mobs de un lugar).
World.Subareas = {} :: { [string]: SubareaDef }
World.SubareaOfSpawn = {} :: { [SpawnDef]: string }
-- Todos los cofres por Id, y la subárea de cada uno.
World.Chests = {} :: { [string]: ChestDef }
World.SubareaOfChest = {} :: { [string]: string }
-- Todas las fogatas por Id, y las de cada zona en orden (subáreas en orden, la
-- principal antes que las de más): la lista del viaje entre fogatas.
World.Campfires = {} :: { [string]: CampfireDef }
World.ZoneCampfires = {} :: { [string]: { CampfireDef } }
for zoneId, zone in World.Zones do
	World.ZoneCampfires[zoneId] = {}
	assert(zone.Id == zoneId, `Zona {zoneId} con Id distinto`)
	for _, subarea in zone.Subareas do
		assert(subarea.Zone == zoneId, `{subarea.Id}: no es de la zona {zoneId}`)
		assert(World.Subareas[subarea.Id] == nil, `Subárea repetida: {subarea.Id}`)
		World.Subareas[subarea.Id] = subarea
		for _, spawnDef in subarea.Spawns do
			World.SubareaOfSpawn[spawnDef] = subarea.Id
		end
		for _, chestDef in subarea.Chests do
			assert(World.Chests[chestDef.Id] == nil, `Cofre repetido: {chestDef.Id}`)
			World.Chests[chestDef.Id] = chestDef
			World.SubareaOfChest[chestDef.Id] = subarea.Id
		end
		local points = { subarea.Campfire }
		for _, point in subarea.ExtraCampfires or {} do
			table.insert(points, point)
		end
		for i, point in points do
			local id = if i == 1 then subarea.Id else `{subarea.Id}{i}`
			assert(World.Campfires[id] == nil, `Fogata repetida: {id}`)
			local campfire = { Id = id, Zone = zoneId, Subarea = subarea.Id, Position = point }
			World.Campfires[id] = campfire
			table.insert(World.ZoneCampfires[zoneId], campfire)
		end
	end
end

-- El punto (x, z) está dentro del polígono (regla del rayo par-impar).
local function insideRegion(region: { Vector2 }, x: number, z: number): boolean
	local inside = false
	local j = #region
	for i = 1, #region do
		local a, b = region[i], region[j]
		if (a.Y > z) ~= (b.Y > z) and x < (b.X - a.X) * (z - a.Y) / (b.Y - a.Y) + a.X then
			inside = not inside
		end
		j = i
	end
	return inside
end

-- Altura del suelo de la zona bajo `position` (las partes altas y hundidas de
-- su plano; 0 en lo llano, en las zonas sin alturas y fuera de las zonas).
function World.GroundHeight(position: Vector3): number
	for _, plan in { World.Shadowwood, World.RedSands } do
		local offset = position - plan.Origin
		if math.abs(offset.X) <= plan.Half and math.abs(offset.Z) <= plan.Half then
			return plan.GroundAt(offset.X, offset.Z)
		end
	end
	return 0
end

-- Subárea en la que cae `position` (vista de arriba), o nil si está fuera de
-- todas (la ciudad, los bordes de una zona).
function World.SubareaAt(position: Vector3): SubareaDef?
	for _, subarea in World.Subareas do
		if insideRegion(subarea.Region, position.X, position.Z) then
			return subarea
		end
	end
	return nil
end

-- Primera subárea de la zona: donde se llega por el portal.
function World.Entry(zoneId: string): SubareaDef?
	local zone = World.Zones[zoneId]
	return zone and zone.Subareas[1]
end

-- El portal lleva a algún lado (su zona ya está armada); si no, "Próximamente".
function World.PortalBuilt(portalDef: PortalDef): boolean
	return World.Entry(portalDef.Zone) ~= nil
end

-- Un jugador de nivel `level` puede cruzar el portal.
function World.PortalOpen(portalDef: PortalDef, level: number): boolean
	return World.PortalBuilt(portalDef) and level >= portalDef.Level
end

-- Zonas cuyo portal se enciende al pasar del nivel `from` al `to` (para el aviso).
function World.PortalsOpenedBetween(from: number, to: number): { string }
	local zones = {}
	for _, portalDef in World.CityDef.Portals do
		if World.PortalOpen(portalDef, to) and not World.PortalOpen(portalDef, from) then
			table.insert(zones, portalDef.Zone)
		end
	end
	return zones
end

-- Reglas de la ciudad (fichas/zonas/ciudadela.md, "Reglas"): en la ciudad no se
-- pelea, salvo en la zona de práctica. `zone` es el atributo "Zone" del jugador.
-- Fuera de esto no hay compañeros (la bestia y los demonios se guardan).
function World.CombatAllowed(zone: unknown, position: Vector3): boolean
	if zone ~= World.City then
		return true
	end
	local practice = World.CityDef.Practice
	return ((position - practice.Center) * Vector3.new(1, 0, 1)).Magnitude <= practice.Radius
end

return World
