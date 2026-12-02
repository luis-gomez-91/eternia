--!strict
-- Mazmorras como datos (PLAN.md, "Mazmorras y jefes"; fichas/mazmorras). Cada
-- una es un recorrido de salas en línea hacia -Z desde una entrada; cada sala
-- tiene sus mobs (con su nivel en normal), y puede ser de jefe, prender un
-- punto de control al limpiarse y tener una reja en su salida que se abre al
-- limpiarla. La última sala es la del jefe final: al limpiarla aparecen el
-- cofre personal y el portal de salida. La geometría la arma Dungeon/Build y
-- la partida la maneja DungeonService. Los nombres salen de la tabla de
-- textos: Dungeon.<Id> y Dungeon.Mode.<Modo>.
--
-- Reglas (PLAN.md, "Reglas", y la ficha de la Guarida de Raíz Negra):
--   * Normal: de 1 a 4 jugadores; la vida de los mobs sube con el grupo
--     (GroupHealth) y el daño no cambia.
--   * Difícil: grupo de 4, nivel más alto, mobs 2 niveles más arriba, vida ×1,5
--     sobre la de normal del mismo grupo y daño ×1,3; XP ×1,5 y oro ×2.
--   * Muerte: se reaparece en el último punto de control prendido; si muere
--     todo el grupo, el jefe vuelve con la vida llena (MobService) y los jefes
--     ya derrotados quedan muertos.
--   * Cofre personal al final: cada jugador abre el suyo una vez. La primera
--     victoria del día en cada mazmorra duplica el oro del cofre y la XP ganada
--     en la partida.

local Hazards = require(script.Parent.Hazards)
local Items = require(script.Parent.Items)

export type Mode = "Normal" | "Hard"

export type SpawnDef = {
	Mob: string, -- Id de Data/Mobs
	Level: number, -- nivel en normal (en difícil, + Hard.LevelBonus)
	Offset: Vector3, -- desde el centro de la sala (Y = 0)
	HardOnly: boolean?, -- el mob de más por grupo del modo difícil
}

export type EmergeDef = {
	Mob: string,
	Level: number,
	At: number, -- 0 a 1, desde la entrada de la sala
	Offsets: { Vector3 }, -- desde el centro de la sala
	HardOffsets: { Vector3 }?, -- los de más del modo difícil
	Warn: number, -- segundos de aviso (círculo en el suelo) antes de que salgan
}

export type RoomDef = {
	Id: string,
	Length: number, -- a lo largo del recorrido (Z)
	Width: number,
	Spawns: { SpawnDef },
	Boss: boolean?, -- sala de jefe: cuenta para el avance y usa BossLoot
	Checkpoint: boolean?, -- al limpiarla se prende el punto de control de su salida
	Gate: boolean?, -- reja en la salida, que se abre al limpiarla
	-- Trampa de la sala (franjas del túnel, charcos de la galería): suelta una
	-- tanda cada `Interval` segundos mientras haya jugadores y no esté limpia.
	Hazard: Hazards.RoomHazard?,
	-- Mobs que salen del suelo o de los sarcófagos cuando el primero del grupo
	-- cruza `At` (fracción del largo de la sala): la sala no se limpia sin ellos.
	Emerge: { EmergeDef }?,
}

export type DungeonDef = {
	Id: string,
	Theme: "Roots" | "Sand", -- colores de la caja gris (Dungeon/Build)
	Zone: string, -- zona de la puerta (Data/World)
	MinLevel: { Normal: number, Hard: number },
	Requires: string, -- historia (Data/Quests) que abre la puerta
	-- Sala cuyo punto de control tiene atajo desde la entrada: al limpiarla se abre una
	-- puerta junto a la entrada que lleva allí (para el que entra tarde o reaparece).
	Shortcut: number?,
	EntranceLength: number, -- pasillo de la entrada, antes de la primera sala
	Rooms: { RoomDef },
	BossLoot: { Normal: Items.LootTable, Hard: Items.LootTable },
	Chest: {
		Gold: number, -- en normal
		Items: number, -- piezas seguras
		ExtraItemChance: number, -- probabilidad de una pieza más
		Loot: { Normal: Items.LootTable, Hard: Items.LootTable },
	},
}

-- Sala ubicada en el recorrido: Z de su comienzo, su centro y su final,
-- relativos al origen de la partida (la entrada está en Z = 0).
export type PlacedRoom = {
	Room: RoomDef,
	Index: number,
	Start: number,
	Center: number,
	End: number,
}

export type Member = { Level: number, Done: { [string]: boolean } }
export type EntryError = "Mode" | "TooMany" | "NeedFull" | "Level" | "Locked"

export type ChestReward = { Gold: number, Items: number, XpBonus: boolean }

local Dungeons = {}

-- Valor del atributo "Zone" del jugador dentro de una mazmorra.
Dungeons.Zone = "Dungeon"
Dungeons.MaxPlayers = 4
-- Jugadores que pide el modo difícil (en Studio, 1: ver DungeonService).
Dungeons.HardPlayers = 4
-- Vida de los mobs por tamaño del grupo (ficha de la Guarida, "Escala por grupo").
Dungeons.GroupHealth = { 1, 1.8, 2.5, 3.2 }
Dungeons.Hard = { Health = 1.5, Damage = 1.3, LevelBonus = 2, Xp = 1.5, Gold = 2 }
-- Primera victoria del día: oro del cofre y XP de la partida, por esto.
Dungeons.FirstWinBonus = 2
-- Distancia a la puerta del que entra y de cada compañero que va con él.
Dungeons.DoorDistance = 16
Dungeons.GatherDistance = 60
-- Distancia para abrir el cofre personal.
Dungeons.ChestDistance = 10
-- Separación entre partidas que comparten servidor (en Studio).
Dungeons.SlotSpacing = 400
Dungeons.FirstSlotX = 1600

local function spawn(mob: string, level: number, x: number, z: number, hardOnly: boolean?): SpawnDef
	return { Mob = mob, Level = level, Offset = Vector3.new(x, 0, z), HardOnly = hardOnly }
end

-- Guarida de Raíz Negra (fichas/mazmorras/guarida-de-raiz-negra.md): las 7 salas
-- de la ficha en caja gris y sus 3 jefes. Falta de la ficha lo que el motor de
-- ataques no sabe hacer todavía: el capullo que envuelve, las ondas con hueco y la
-- mecánica de difícil de cada jefe (ver ESTADO.md). El escudo de raíces vivas y
-- los círculos seguros de Krag ya están. El atajo de la galería a la entrada tampoco existe.
local BlackrootDen: DungeonDef = {
	Id = "BlackrootDen",
	Theme = "Roots",
	Zone = "Shadowwood",
	MinLevel = { Normal = 7, Hard = 10 },
	Requires = "BlackrootGate",
	Shortcut = 6,
	EntranceLength = 24,
	Rooms = {
		-- 1. Empalizada goblin: 2 grupos junto a fogatas.
		{
			Id = "Palisade",
			Length = 64,
			Width = 44,
			Gate = true,
			Spawns = {
				spawn("GoblinRaider", 8, -10, 10),
				spawn("GoblinRaider", 8, -4, 10),
				spawn("GoblinRaider", 8, -7, 4),
				spawn("GoblinShaman", 8, -7, 14),
				spawn("GoblinRaider", 8, 10, -10),
				spawn("GoblinRaider", 8, 4, -10),
				spawn("GoblinRaider", 8, 7, -4),
				spawn("GoblinShaman", 8, 7, -14),
				spawn("GoblinRaider", 8, 0, 0, true),
				spawn("GoblinRaider", 8, 12, 2, true),
			},
		},
		-- 2. Túnel de las raíces: arañas en los nichos de las paredes.
		{
			Id = "RootTunnel",
			Length = 72,
			Width = 30,
			Gate = true,
			-- Trampa del túnel: franjas de raíz de pared a pared.
			Hazard = {
				Kind = "Strips",
				Interval = 4,
				Warn = 1,
				Count = 2,
				HardCount = 3,
				Width = 5,
				Damage = 18,
				Stun = 1,
			},
			Spawns = {
				spawn("VenomSpider", 8, -10, 22),
				spawn("VenomSpider", 8, 10, 8),
				spawn("VenomSpider", 8, -10, -6),
				spawn("VenomSpider", 8, 10, -20),
				spawn("VenomSpider", 8, 0, -28, true),
			},
		},
		-- 3. Coto de caza: Gruñón.
		{
			Id = "HuntingGround",
			Length = 80,
			Width = 60,
			Boss = true,
			Checkpoint = true,
			Gate = true,
			Spawns = { spawn("GrunonHunter", 9, 0, -8) },
		},
		-- 4. Puente del nido: 3 sacos de huevos que sueltan crías.
		{
			Id = "NestBridge",
			Length = 64,
			Width = 26,
			Gate = true,
			Spawns = {
				spawn("EggSac", 8, -6, 14),
				spawn("EggSac", 8, 6, 0),
				spawn("EggSac", 8, 0, -14),
			},
		},
		-- 5. Cámara del nido: Madre Araña.
		{
			Id = "NestChamber",
			Length = 80,
			Width = 70,
			Boss = true,
			Checkpoint = true,
			Gate = true,
			Spawns = { spawn("BroodMother", 9, 0, -10) },
		},
		-- 6. Galería de las estatuas: 2 guardianes de musgo dormidos.
		{
			Id = "StatueGallery",
			Length = 64,
			Width = 40,
			Checkpoint = true,
			Gate = true,
			-- Suelo de la galería: charcos morados de las raíces que laten.
			Hazard = { Kind = "Puddles", Interval = 1.5, Warn = 1, Count = 1, Radius = 4, Life = 5, Dps = 6 },
			Spawns = {
				spawn("MossGuardian", 9, -9, 6),
				spawn("MossGuardian", 9, 9, -8),
				spawn("MossGuardian", 9, 0, -16, true),
			},
		},
		-- 7. Trono de Raíz: Rey Goblin Krag.
		{
			Id = "Throne",
			Length = 90,
			Width = 72,
			Boss = true,
			Spawns = { spawn("KragKing", 10, 0, -12) },
		},
	},
	BossLoot = {
		Normal = { Chance = 1, Rarities = { Common = 55, Rare = 40, Epic = 5 } },
		Hard = { Chance = 1, Rarities = { Rare = 60, Epic = 37, Legendary = 3 } },
	},
	Chest = {
		Gold = 80,
		Items = 1,
		ExtraItemChance = 0.5,
		Loot = {
			Normal = { Chance = 1, Rarities = { Common = 45, Rare = 45, Epic = 10 } },
			Hard = { Chance = 1, Rarities = { Rare = 55, Epic = 40, Legendary = 5 } },
		},
	},
}

-- Tumba del Faraón Olvidado (fichas/mazmorras/tumba-del-faraon-olvidado.md): 7
-- salas y 3 jefes sobre el escudo que absorbe, la canalización que se corta, el
-- muro con hueco y las marcas. Faltan de la ficha: los charcos de arena del
-- pasillo no ralentizan, los escarabajos no salen de la arena, las momias de la
-- galería no salen de los sarcófagos al cruzar la mitad y el atajo; en difícil,
-- los sacerdotes de Ankhamon no se reviven.
local ForgottenTomb: DungeonDef = {
	Id = "ForgottenTomb",
	Theme = "Sand",
	Zone = "RedSands",
	MinLevel = { Normal = 17, Hard = 20 },
	Requires = "KeyOfAnkhamon",
	Shortcut = 6,
	EntranceLength = 24,
	Rooms = {
		-- 1. Vestíbulo de arena: 2 grupos de momias con un sacerdote.
		{
			Id = "SandVestibule",
			Length = 64,
			Width = 44,
			Gate = true,
			Spawns = {
				spawn("Mummy", 18, -10, 10),
				spawn("Mummy", 18, -4, 10),
				spawn("Mummy", 18, -7, 4),
				spawn("MummyPriest", 18, -7, 14),
				spawn("Mummy", 18, 10, -10),
				spawn("Mummy", 18, 4, -10),
				spawn("Mummy", 18, 7, -4),
				spawn("MummyPriest", 18, 7, -14),
				spawn("Mummy", 18, 0, 0, true),
				spawn("Mummy", 18, 12, 2, true),
			},
		},
		-- 2. Pasillo de arenas movedizas: charcos y escarabajos.
		{
			Id = "QuicksandHall",
			Length = 72,
			Width = 30,
			Gate = true,
			Hazard = {
				Kind = "Puddles",
				Interval = 3,
				Warn = 1,
				Count = 1,
				HardCount = 2,
				Radius = 4,
				Life = 8,
				Dps = 0,
				Slow = 0.5,
				Sand = true,
			},
			Spawns = {},
			-- Los 4 escarabajos salen de la arena al pasar (la ficha: "que salen de la arena").
			Emerge = {
				{
					Mob = "Beetle",
					Level = 18,
					At = 0.2,
					Warn = 1.2,
					Offsets = { Vector3.new(-10, 0, 22), Vector3.new(10, 0, 8) },
				},
				{
					Mob = "Beetle",
					Level = 18,
					At = 0.55,
					Warn = 1.2,
					Offsets = { Vector3.new(-10, 0, -6), Vector3.new(10, 0, -20) },
					HardOffsets = { Vector3.new(0, 0, -28) },
				},
			},
		},
		-- 3. Sala de los Guardianes.
		{
			Id = "GuardianHall",
			Length = 80,
			Width = 60,
			Boss = true,
			Checkpoint = true,
			Gate = true,
			Spawns = { spawn("SandGuardian", 19, 0, -8) },
		},
		-- 4. Cámara de los canopes: 4 vasijas con escudo que sueltan escarabajos.
		{
			Id = "CanopeChamber",
			Length = 64,
			Width = 40,
			Gate = true,
			Spawns = {
				spawn("Canope", 18, -12, 12),
				spawn("Canope", 18, 12, 12),
				spawn("Canope", 18, -12, -12),
				spawn("Canope", 18, 12, -12),
			},
		},
		-- 5. Santuario del Ankh: Sacerdotisa Momia.
		{
			Id = "AnkhSanctum",
			Length = 80,
			Width = 64,
			Boss = true,
			Checkpoint = true,
			Gate = true,
			Spawns = { spawn("MummyPriestess", 19, 0, -10) },
		},
		-- 6. Galería de los sarcófagos: guardias y momias, con rayos de sol en el suelo.
		{
			Id = "SarcophagusGallery",
			Length = 64,
			Width = 40,
			Checkpoint = true,
			Gate = true,
			Hazard = { Kind = "Puddles", Interval = 2, Warn = 1, Count = 1, Radius = 4, Life = 3, Dps = 8 },
			Spawns = {
				spawn("SandGuard", 19, -9, 6),
				spawn("SandGuard", 19, 9, -8),
			},
			-- Las 3 momias salen de los sarcófagos al cruzar la mitad de la sala.
			Emerge = {
				{
					Mob = "Mummy",
					Level = 18,
					At = 0.5,
					Warn = 1,
					Offsets = { Vector3.new(-16, 0, -12), Vector3.new(0, 0, -22), Vector3.new(16, 0, -12) },
				},
			},
		},
		-- 7. Cámara del Sol Eterno: Faraón Ankhamon.
		{
			Id = "EternalSunChamber",
			Length = 90,
			Width = 70,
			Boss = true,
			Spawns = { spawn("Pharaoh", 20, 0, -12) },
		},
	},
	BossLoot = {
		Normal = { Chance = 1, Rarities = { Common = 50, Rare = 43, Epic = 7 } },
		Hard = { Chance = 1, Rarities = { Rare = 55, Epic = 41, Legendary = 4 } },
	},
	Chest = {
		Gold = 300,
		Items = 1,
		ExtraItemChance = 0.5,
		Loot = {
			Normal = { Chance = 1, Rarities = { Common = 35, Rare = 52, Epic = 13 } },
			Hard = { Chance = 1, Rarities = { Rare = 50, Epic = 44, Legendary = 6 } },
		},
	},
}

Dungeons.ById = {
	BlackrootDen = BlackrootDen,
	ForgottenTomb = ForgottenTomb,
} :: { [string]: DungeonDef }

-- Mazmorra de cada puerta, por zona (una por zona).
Dungeons.OfZone = {} :: { [string]: DungeonDef }
for id, def in Dungeons.ById do
	assert(def.Id == id, `Mazmorra {id} con Id distinto`)
	assert(#def.Rooms > 0, `{id}: sin salas`)
	Dungeons.OfZone[def.Zone] = def
end

function Dungeons.IsMode(mode: unknown): boolean
	return mode == "Normal" or mode == "Hard"
end

-- Multiplicador de la vida de los mobs para un grupo de `players`.
function Dungeons.HealthScale(mode: Mode, players: number): number
	local group = Dungeons.GroupHealth[math.clamp(players, 1, #Dungeons.GroupHealth)]
	return if mode == "Hard" then group * Dungeons.Hard.Health else group
end

function Dungeons.DamageScale(mode: Mode): number
	return if mode == "Hard" then Dungeons.Hard.Damage else 1
end

function Dungeons.XpScale(mode: Mode): number
	return if mode == "Hard" then Dungeons.Hard.Xp else 1
end

function Dungeons.MobLevel(spawnDef: SpawnDef, mode: Mode): number
	return if mode == "Hard" then spawnDef.Level + Dungeons.Hard.LevelBonus else spawnDef.Level
end

-- Mobs de una sala en ese modo (los HardOnly solo en difícil).
function Dungeons.SpawnsOf(room: RoomDef, mode: Mode): { SpawnDef }
	local list = {}
	for _, spawnDef in room.Spawns do
		if mode == "Hard" or not spawnDef.HardOnly then
			table.insert(list, spawnDef)
		end
	end
	return list
end

-- Si un grupo puede entrar: `members` es el grupo entero (el primero, el que
-- entra). Devuelve el motivo y, si es de alguien, su posición en la lista.
function Dungeons.EntryError(
	def: DungeonDef,
	mode: unknown,
	members: { Member },
	hardPlayers: number
): (EntryError?, number?)
	if not Dungeons.IsMode(mode) then
		return "Mode", nil
	end
	if #members > Dungeons.MaxPlayers then
		return "TooMany", nil
	end
	if mode == "Hard" and #members < hardPlayers then
		return "NeedFull", nil
	end
	local minLevel = def.MinLevel[mode :: Mode]
	for i, member in members do
		if member.Level < minLevel then
			return "Level", i
		end
		if not member.Done[def.Requires] then
			return "Locked", i
		end
	end
	return nil, nil
end

-- Salas en el recorrido, en orden, con su Z (hacia -Z desde la entrada).
function Dungeons.Layout(def: DungeonDef): { PlacedRoom }
	local placed = {}
	local z = -def.EntranceLength
	for index, room in def.Rooms do
		table.insert(placed, {
			Room = room,
			Index = index,
			Start = z,
			Center = z - room.Length / 2,
			End = z - room.Length,
		})
		z -= room.Length
	end
	return placed
end

function Dungeons.BossCount(def: DungeonDef): number
	local count = 0
	for _, room in def.Rooms do
		if room.Boss then
			count += 1
		end
	end
	return count
end

-- Sala del último punto de control prendido (0: la entrada). `cleared` son
-- las salas limpias por índice.
function Dungeons.Checkpoint(def: DungeonDef, cleared: { [number]: boolean }): number
	local last = 0
	for index, room in def.Rooms do
		if room.Checkpoint and cleared[index] then
			last = index
		end
	end
	return last
end

-- Lo que da el cofre personal: oro, piezas y si la XP de la partida se repite
-- (primera victoria del día). `roll` da un número entre 0 y 1.
function Dungeons.ChestReward(def: DungeonDef, mode: Mode, firstToday: boolean, roll: () -> number): ChestReward
	local gold = def.Chest.Gold * (if mode == "Hard" then Dungeons.Hard.Gold else 1)
	if firstToday then
		gold *= Dungeons.FirstWinBonus
	end
	local items = def.Chest.Items + (if roll() < def.Chest.ExtraItemChance then 1 else 0)
	return { Gold = gold, Items = items, XpBonus = firstToday }
end

-- Origen de la partida número `slot` (0 en un servidor de mazmorra).
function Dungeons.Origin(slot: number): Vector3
	return Vector3.new(Dungeons.FirstSlotX + slot * Dungeons.SlotSpacing, 0, 0)
end

-- Clave del botín diario (perfil, Daily) de la primera victoria del día.
function Dungeons.DailyKey(def: DungeonDef): string
	return `Dungeon.{def.Id}`
end

return Dungeons
