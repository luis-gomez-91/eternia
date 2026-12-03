--!strict
-- Mundo por zonas como datos (PLAN.md, "Las 5 zonas" y "Reglas de dificultad").
-- Cada zona tiene sus subáreas en orden (entrada, centro, fondo); cada subárea,
-- su banda de niveles, su fogata (punto de reaparición) y los mobs con el nivel
-- de cada uno. La geometría en caja gris la arma ArenaService; los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService.
--
-- Cada subárea tiene su forma vista de arriba (`Region`). El Bosque Sombrío
-- (fichas/zonas/bosque-sombrio.md) es un mapa abierto con el Molino de Hilda
-- en el medio y sus 3 subáreas alrededor (World.Shadowwood); las Arenas Rojas
-- siguen en franjas hacia -Z hasta que se rehagan. Cada subárea tiene sus
-- cofres escondidos (una vez por cuenta, ZoneService). La Ciudadela (CityDef) es la de la tarea 4: los portales de
-- las zonas que todavía no existen quedan apagados. Los nombres salen de la
-- tabla de textos: Zone.<Id>, Subarea.<Id> y Place.<Id>.

export type SpawnDef = {
	Mob: string, -- Id de Data/Mobs
	Level: number, -- nivel con que aparece (escala vida, daño y XP, ver Progression.MobScale)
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
	Spawns: { SpawnDef },
	Chests: { ChestDef },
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

local function spawn(mob: string, level: number, x: number, z: number): SpawnDef
	return { Mob = mob, Level = level, Position = Vector3.new(x, 0, z) }
end

local function chest(id: string, x: number, y: number, z: number, gold: number, requires: string?): ChestDef
	return { Id = id, Position = Vector3.new(x, y, z), Gold = gold, Requires = requires }
end

-- Separación mínima entre las zonas y con la ciudad (de borde a borde): más
-- que el radio de carga del place (StreamingTargetRadius, 1.024), así desde
-- una zona no se ve nada de otra (PLAN.md, "Mapas abiertos").
World.ZoneSpacing = 1500
-- Quien cae por debajo de esta altura vuelve a su punto de reaparición
-- (WorldService): el seguro por si alguien sale del mapa.
World.FallLimit = -50

-- Plano del Bosque Sombrío (fichas/zonas/bosque-sombrio.md, "Mapa"): un mapa
-- abierto de 700 studs por lado, lejos de la ciudad, con el Molino de Hilda en
-- el medio. Los puntos se escriben en coordenadas del plano: `u` hacia el
-- este (+X) y `v` hacia el sur (+Z), desde el centro de la zona; lo que se
-- camina llega a 310 studs del centro y el resto es el anillo de montañas que
-- la cierra (solo se sale por el portal o volviendo a la ciudad).
local SW_ORIGIN = Vector3.new(-2000, 0, -400)

local function sw(u: number, v: number, y: number?): Vector3
	return SW_ORIGIN + Vector3.new(u, y or 0, v)
end

-- Polígono del plano (en orden, sin repetir el primero) a coordenadas del mundo.
local function swRegion(points: { { number } }): { Vector2 }
	local region = {}
	for _, point in points do
		table.insert(region, Vector2.new(SW_ORIGIN.X + point[1], SW_ORIGIN.Z + point[2]))
	end
	return region
end

World.Shadowwood = {
	Origin = SW_ORIGIN,
	At = sw,
	Half = 350, -- medio lado de la zona, con los bordes
	Walkable = 310, -- medio lado de lo que se camina
	-- Molino de Hilda: el pueblo, adonde llega el portal. Lo atacan los
	-- goblins del evento de zona (ZoneEvents).
	Mill = sw(30, 20),
	-- Claro del suroeste con el Ogro del Claro (jefe de la historia 2).
	OgreClearing = sw(-200, 225),
	-- Río de oeste a este entre el Claro y las Ruinas: un cauce hundido con
	-- agua donde se nada (de v = RiverV - RiverHalf a RiverV + RiverHalf), que
	-- nace en unas rocas en u = RiverFrom y se mete en las montañas del este.
	-- El puente de piedra del camino a las Ruinas lo cruza.
	RiverV = -60,
	RiverHalf = 10,
	RiverFrom = -30,
	Bridge = sw(120, -60),
	-- Lago neblinoso y árbol gigante del Bosque Profundo.
	Lake = sw(-245, -30),
	LakeRadius = 34,
	GiantTree = sw(-230, -195),
	-- Guarida de Colmillo Gris (hondonada) al fondo noroeste.
	Den = sw(-262, -262),
	-- Cueva de las arañas y cortina de telarañas.
	SpiderCave = sw(-160, -122),
	Webs = sw(-220, 92),
	-- Peñón del mirador al sur del pueblo, junto a los acantilados: el lugar
	-- alto con vista de la zona (fuera del camino de las oleadas del evento).
	Lookout = sw(-40, 205),
	-- Colina del templo: plataforma de 120 × 80 a 4 studs, escalinata al sur,
	-- el cristal morado encima y la puerta de la Guarida de Raíz Negra detrás,
	-- al pie de las montañas.
	Temple = sw(180, -232),
	TempleSize = Vector2.new(120, 80),
	TempleTop = 4,
	DungeonDoor = sw(180, -296),
	-- Campamentos goblin de las Ruinas (el C es el aserradero del borde este)
	-- y del Claro.
	RuinCamps = { sw(50, -160), sw(270, -120), sw(285, -250) },
	GoblinCamp = sw(190, 200),
	GoblinPost = sw(250, 60),
	RootChamber = sw(60, -290),
}

-- Profundidad del cauce del río y del lago (el agua llega casi al suelo).
World.Shadowwood.WaterBed = -4

-- El punto cae en el agua del Bosque (río o lago), con `margin` studs de más.
function World.Shadowwood.InWater(position: Vector3, margin: number?): boolean
	local plan = World.Shadowwood
	local extra = margin or 0
	local u, v = position.X - SW_ORIGIN.X, position.Z - SW_ORIGIN.Z
	local inRiver = math.abs(v - plan.RiverV) <= plan.RiverHalf + extra
		and u >= plan.RiverFrom - extra
		and u <= plan.Walkable + extra
	local inLake = ((position - plan.Lake) * Vector3.new(1, 0, 1)).Magnitude <= plan.LakeRadius + extra
	return inRiver or inLake
end

-- Plano de las Arenas Rojas (vista de arriba; el portal llega a la fogata del
-- Oasis de Sal). Está al este del Bosque Sombrío, centrada en x = 400, y
-- avanza hacia -Z igual que el Bosque. La geometría la arma ArenaService.
World.RedSands = {
	X = 400, -- eje de la zona
	HalfWidth = 95,
	-- Oasis de Sal: de z = -50 a -330. Mar de Dunas: hasta -700. Ciudad
	-- Enterrada: hasta -1060, con la puerta de la Tumba al fondo.
	DunesStart = -330,
	CityStart = -700,
	CityEnd = -1060,
	-- Pozo turquesa y carpas de la caravana (las 3 carretas del evento).
	Well = Vector3.new(415, 0, -92),
	Carts = { Vector3.new(372, 0, -100), Vector3.new(398, 0, -118), Vector3.new(436, 0, -104) },
	-- Nido del Escorpión Rey (hondonada con huesos).
	Nest = Vector3.new(358, 0, -588),
	-- Escondite del Cabecilla Rashid, al borde del Oasis.
	Hideout = Vector3.new(425, 0, -305),
	-- Avenida de columnas de la Ciudad Enterrada y la puerta de la Tumba.
	Gate = Vector3.new(400, 0, -1050),
}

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
				swChest("UnderBridge", 125, -60, -4, 60),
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
				swChest("GreyFangDen", -275, -276, 0, 100),
				swChest("HiddenStream", -288, -62, 0, 110),
			},
		},
		{
			-- Noreste, pasando el río: la colina del templo con sus columnas,
			-- campamentos goblin en las laderas y la puerta de la mazmorra.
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
				-- Campamento A (oeste)
				swSpawn("GoblinRaider", 8, 45, -152),
				swSpawn("GoblinRaider", 8, 58, -155),
				swSpawn("GoblinShaman", 8, 44, -168),
				swSpawn("GoblinForeman", 10, 56, -170),
				-- Campamento B (este)
				swSpawn("GoblinRaider", 9, 264, -112),
				swSpawn("GoblinRaider", 9, 278, -114),
				swSpawn("GoblinShaman", 9, 266, -128),
				swSpawn("GoblinForeman", 10, 278, -130),
				-- Campamento C: el aserradero del borde este
				swSpawn("GoblinRaider", 9, 278, -242),
				swSpawn("GoblinShaman", 10, 292, -244),
				swSpawn("GoblinShaman", 9, 280, -258),
				swSpawn("GoblinForeman", 10, 292, -258),
				-- Guardianes de Musgo dormidos entre las columnas
				swSpawn("MossGuardian", 9, 110, -180),
				swSpawn("MossGuardian", 9, 250, -180),
				swSpawn("MossGuardian", 10, 180, -170),
				swSpawn("MossGuardian", 10, 110, -285),
				swSpawn("MossGuardian", 10, 250, -285),
			},
			Chests = {
				swChest("StairTop", 180, -198, 4, 120),
				swChest("FallenColumn", 30, -245, 0, 130),
				swChest("RootChamber", 60, -292, 0, 150, "PurifyRoots"),
			},
		},
	},
}

local RS = World.RedSands

-- Franja de las Arenas Rojas de z = `front` a `back`, de borde a borde.
local function rsBand(front: number, back: number): { Vector2 }
	local west, east = RS.X - RS.HalfWidth, RS.X + RS.HalfWidth
	return { Vector2.new(west, front), Vector2.new(east, front), Vector2.new(east, back), Vector2.new(west, back) }
end

-- `count` mobs en círculo de `radius` studs alrededor de (cx, cz), cada uno
-- en `levels[i]` (el último se repite).
local function pack(
	mob: string,
	levels: { number },
	cx: number,
	cz: number,
	count: number,
	radius: number
): { SpawnDef }
	local list = {}
	for i = 1, count do
		local angle = (i / count) * 2 * math.pi + cz * 0.01
		local level = levels[math.min(i, #levels)]
		local x = if count == 1 then cx else cx + math.sin(angle) * radius
		local z = if count == 1 then cz else cz + math.cos(angle) * radius
		table.insert(list, spawn(mob, level, math.round(x), math.round(z)))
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

local RedSands: ZoneDef = {
	Id = "RedSands",
	MinLevel = 10,
	MaxLevel = 20,
	Subareas = {
		{
			Id = "SaltOasis",
			Zone = "RedSands",
			MinLevel = 10,
			MaxLevel = 13,
			-- Desde la entrada (el portal llega al pozo, antes del muro del frente).
			Region = rsBand(-40, RS.DunesStart),
			-- Junto al pozo, donde se llega desde el portal.
			Campfire = Vector3.new(400, 0, -70),
			Board = Vector3.new(386, 0, -74),
			Spawns = join(
				-- Escorpiones entre las rocas, al oeste del pozo
				pack("Scorpion", { 10, 10, 11 }, 345, -150, 3, 7),
				pack("Scorpion", { 11, 12, 12 }, 340, -215, 3, 7),
				-- Campamento bandido al este
				pack("Bandit", { 10, 10, 11, 11 }, 455, -190, 4, 8),
				pack("Bandit", { 12, 12, 13, 13 }, 450, -255, 4, 8),
				-- Escarabajos en los campos de sal
				pack("Beetle", { 11, 12, 13 }, 385, -235, 3, 8),
				pack("Beetle", { 12, 13 }, 470, -140, 2, 5),
				-- Escondite de Rashid, jefe de la historia 2
				pack("BanditChief", { 15 }, RS.Hideout.X, RS.Hideout.Z, 1, 0),
				pack("Bandit", { 13, 13 }, RS.Hideout.X, RS.Hideout.Z + 8, 2, 12)
			),
			Chests = {
				chest("FallenPalm", 352, 0, -100, 150),
				chest("BehindTents", 372, 0, -60, 160),
				chest("BanditStash", 470, 0, -215, 180),
			},
		},
		{
			Id = "DuneSea",
			Zone = "RedSands",
			MinLevel = 14,
			MaxLevel = 17,
			Region = rsBand(RS.DunesStart, RS.CityStart),
			-- Oasis chico del Mar de Dunas.
			Campfire = Vector3.new(400, 0, -365),
			Board = Vector3.new(414, 0, -371),
			Spawns = join(
				pack("Bandit", { 14, 14, 15 }, 345, -430, 3, 7),
				pack("BanditArcher", { 14, 15 }, 340, -445, 2, 12),
				pack("Scorpion", { 14, 14, 15 }, 450, -450, 3, 7),
				pack("Bandit", { 15, 15, 16 }, 372, -525, 3, 7),
				pack("BanditArcher", { 15, 16 }, 390, -545, 2, 12),
				-- Nido del Escorpión Rey (élite cada 10 min)
				pack("ScorpionKing", { 16 }, RS.Nest.X, RS.Nest.Z, 1, 0),
				pack("Bandit", { 16, 16, 16 }, 455, -600, 3, 7),
				pack("BanditArcher", { 16, 17 }, 465, -620, 2, 12),
				pack("Scorpion", { 16, 16 }, 395, -645, 2, 6),
				-- Cementerio al borde de la Ciudad Enterrada
				pack("Mummy", { 16, 17, 17 }, 455, -680, 3, 7)
			),
			Chests = {
				chest("DuneTop", 455, 8, -470, 220),
				chest("CamelBones", 340, 0, -400, 240),
				chest("KingNest", 344, 0, -578, 280),
				chest("SandCurtain", 462, 0, -382, 300, "RouteBeacons"),
			},
		},
		{
			Id = "BuriedCity",
			Zone = "RedSands",
			MinLevel = 18,
			MaxLevel = 20,
			Region = rsBand(RS.CityStart, RS.CityEnd),
			-- Al pie de la avenida.
			Campfire = Vector3.new(400, 0, -735),
			Board = Vector3.new(386, 0, -741),
			Spawns = join(
				-- Casas hundidas: 3 momias con un sacerdote
				pack("Mummy", { 18, 18, 19 }, 350, -780, 3, 7),
				pack("MummyPriest", { 18 }, 350, -795, 1, 0),
				pack("Mummy", { 18, 19, 19 }, 450, -800, 3, 7),
				pack("MummyPriest", { 19 }, 450, -815, 1, 0),
				pack("Mummy", { 19, 19, 19 }, 345, -895, 3, 7),
				pack("MummyPriest", { 19, 20 }, 345, -910, 2, 6),
				pack("Mummy", { 19, 19, 19 }, 455, -930, 3, 7),
				pack("MummyPriest", { 20 }, 455, -945, 1, 0),
				-- Estatuas vivas junto a la avenida
				pack("SandGuard", { 19 }, 372, -850, 1, 0),
				pack("SandGuard", { 19 }, 428, -870, 1, 0),
				pack("SandGuard", { 20 }, 372, -975, 1, 0),
				pack("SandGuard", { 20 }, 428, -990, 1, 0),
				-- Un Centurión por barrio (encargo 12)
				pack("Centurion", { 18 }, 322, -800, 1, 0),
				pack("Centurion", { 19 }, 478, -905, 1, 0),
				pack("Centurion", { 19 }, 322, -1000, 1, 0)
			),
			Chests = {
				chest("ColumnTop", 400, 14, -905, 320),
				chest("SunkenHouse", 335, 0, -950, 360),
				chest("SealedHall", 466, 0, -1025, 400, "BreakSeals"),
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
	Spawn = CITY + Vector3.new(0, 0, 16),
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
for zoneId, zone in World.Zones do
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
