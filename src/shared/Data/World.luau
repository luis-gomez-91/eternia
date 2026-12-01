--!strict
-- Mundo por zonas como datos (PLAN.md, "Las 5 zonas" y "Reglas de dificultad").
-- Cada zona tiene sus subáreas en orden (entrada, centro, fondo); cada subárea,
-- su banda de niveles, su fogata (punto de reaparición) y los mobs con el nivel
-- de cada uno. La geometría en caja gris la arma ArenaService; los jugadores
-- (fogatas, portal, volver a la ciudad) los maneja WorldService.
--
-- Fase 3, tarea 3: el Bosque Sombrío tiene por ahora solo el Claro del Molino,
-- que es la subárea de prueba de la Fase 0. Las otras dos llegan con su caja
-- gris (tarea 8). Los nombres salen de la tabla de textos: Zone.<Id> y Subarea.<Id>.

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
	Spawns: { SpawnDef },
}

export type ZoneDef = {
	Id: string,
	MinLevel: number, -- el portal de la ciudad se enciende en este nivel (tarea 4)
	MaxLevel: number,
	Subareas: { SubareaDef }, -- en orden; la primera es la entrada desde el portal
}

-- Ciudad provisoria hasta la Ciudadela en caja gris (tarea 4): una plaza con el
-- punto de aparición y un portal a cada zona.
export type CityDef = {
	Center: Vector3,
	Size: Vector3, -- plaza (ancho, alto, largo)
	Spawn: Vector3,
	Portals: { { Zone: string, Position: Vector3 } },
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

World.CityDef = {
	Center = Vector3.new(0, 0, 100),
	Size = Vector3.new(60, 1, 60),
	Spawn = Vector3.new(0, 0, 110),
	Portals = {
		{ Zone = "Shadowwood", Position = Vector3.new(0, 0, 74) },
	},
} :: CityDef

-- Todas las subáreas de todas las zonas, por Id.
World.Subareas = {} :: { [string]: SubareaDef }
for zoneId, zone in World.Zones do
	assert(zone.Id == zoneId, `Zona {zoneId} con Id distinto`)
	for _, subarea in zone.Subareas do
		assert(subarea.Zone == zoneId, `{subarea.Id}: no es de la zona {zoneId}`)
		assert(World.Subareas[subarea.Id] == nil, `Subárea repetida: {subarea.Id}`)
		World.Subareas[subarea.Id] = subarea
	end
end

-- Primera subárea de la zona: donde se llega por el portal.
function World.Entry(zoneId: string): SubareaDef?
	local zone = World.Zones[zoneId]
	return zone and zone.Subareas[1]
end

return World
