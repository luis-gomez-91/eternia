--!strict
-- Mundo por zonas como datos (PLAN.md, "Las 5 zonas" y "Reglas de dificultad").
-- Cada zona tiene sus subáreas en orden (entrada, centro, fondo); cada subárea,
-- su banda de niveles, su fogata (punto de reaparición) y los mobs con el nivel
-- de cada uno. La geometría en caja gris la arma ArenaService; los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService.
--
-- El Bosque Sombrío tiene por ahora solo el Claro del Molino, que es la
-- subárea de prueba de la Fase 0; las otras dos llegan con su caja gris (tarea
-- 8 de la Fase 3). La Ciudadela (CityDef) es la de la tarea 4: los portales de
-- las zonas que todavía no existen quedan apagados. Los nombres salen de la
-- tabla de textos: Zone.<Id>, Subarea.<Id> y Place.<Id>.

export type SpawnDef = {
	Mob: string, -- Id de Data/Mobs
	Level: number, -- nivel con que aparece (escala vida, daño y XP, ver Progression.MobScale)
	Position: Vector3,
}

export type SubareaDef = {
	Id: string,
	Zone: string,
	MinLevel: number,
	MaxLevel: number,
	Campfire: Vector3, -- centro de la fogata, sobre el suelo
	Board: Vector3, -- tablón de encargos (Data/Quests), junto a la fogata
	Spawns: { SpawnDef },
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

local Shadowwood: ZoneDef = {
	Id = "Shadowwood",
	MinLevel = 1,
	MaxLevel = 10,
	Subareas = {
		{
			-- Subárea de prueba de la Fase 0 (ver el plano en ArenaService).
			Id = "MillClearing",
			Zone = "Shadowwood",
			MinLevel = 1,
			MaxLevel = 3,
			Campfire = Vector3.new(0, 0, -8),
			Board = Vector3.new(-10, 0, -12),
			Spawns = {
				-- Goblins
				{ Mob = "GoblinRaider", Level = 2, Position = Vector3.new(-32, 0, -86) },
				{ Mob = "GoblinRaider", Level = 2, Position = Vector3.new(-25, 0, -93) },
				{ Mob = "GoblinRaider", Level = 3, Position = Vector3.new(-35, 0, -96) },
				-- Arañas con un goblin de guardia (en la zona real son del Bosque
				-- Profundo; aquí quedan en el tope del Claro)
				{ Mob = "VenomSpider", Level = 3, Position = Vector3.new(38, 0, -123) },
				{ Mob = "VenomSpider", Level = 3, Position = Vector3.new(31, 0, -131) },
				{ Mob = "GoblinRaider", Level = 3, Position = Vector3.new(34, 0, -116) },
				-- Lobos
				{ Mob = "GreyWolf", Level = 1, Position = Vector3.new(-33, 0, -168) },
				{ Mob = "GreyWolf", Level = 2, Position = Vector3.new(-25, 0, -175) },
				-- Jefe de la misión de historia 2
				{ Mob = "ClearingOgre", Level = 5, Position = Vector3.new(0, 0, -235) },
			},
		},
	},
}

World.Zones = {
	Shadowwood = Shadowwood,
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
for zoneId, zone in World.Zones do
	assert(zone.Id == zoneId, `Zona {zoneId} con Id distinto`)
	for _, subarea in zone.Subareas do
		assert(subarea.Zone == zoneId, `{subarea.Id}: no es de la zona {zoneId}`)
		assert(World.Subareas[subarea.Id] == nil, `Subárea repetida: {subarea.Id}`)
		World.Subareas[subarea.Id] = subarea
		for _, spawn in subarea.Spawns do
			World.SubareaOfSpawn[spawn] = subarea.Id
		end
	end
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
