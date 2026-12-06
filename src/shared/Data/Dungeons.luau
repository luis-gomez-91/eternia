--!strict
-- Mazmorras como datos (PLAN.md, "Mazmorras y jefes"; fichas/mazmorras). Cada
-- sala tiene sus mobs (con su nivel en normal), y puede ser de jefe, prender un
-- punto de control al limpiarse y abrir puertas. La última sala es la del jefe
-- final: al limpiarla aparecen el cofre personal y el portal de salida. Cada
-- mazmorra es una cueva (`Cave`): cada sala en su lugar (`At`, `Yaw`), unidas
-- por túneles con salones sin mobs, puertas que abren las salas limpias y las
-- que cierra la pelea de un jefe (PLAN.md, "Estructura de una mazmorra"). El
-- relieve (suelo y techo de cada columna) sale de `Dungeons.Column`, con el
-- estilo de su `Theme` (`Dungeons.Styles`: cueva de raíces o tumba tallada), y
-- lo escribe en Terrain Dungeon/Build.
-- La partida la maneja DungeonService. Los nombres salen de la tabla de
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
local Progression = require(script.Parent.Progression)

export type Mode = "Normal" | "Hard"
export type Theme = "Roots" | "Sand"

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
	Checkpoint: boolean?, -- al limpiarla se prende su punto de control (Cave.Checkpoints)
	-- Trampa de la sala (franjas del túnel, charcos de la galería): suelta una
	-- tanda cada `Interval` segundos mientras haya jugadores y no esté limpia.
	Hazard: Hazards.RoomHazard?,
	-- Mobs que salen del suelo o de los sarcófagos cuando el primero del grupo
	-- cruza `At` (fracción del largo de la sala): la sala no se limpia sin ellos.
	Emerge: { EmergeDef }?,
	-- Centro (u, suelo, v) desde la entrada de la partida y giro en grados (0: se entra por el sur y el fondo queda al norte, -Z; 90:
	-- el fondo al oeste). Los Offset de los mobs van en ese marco: X de lado a
	-- lado y -Z hacia el fondo.
	At: Vector3,
	Yaw: number,
	Round: boolean?, -- redonda en vez de rectangular (Width de diámetro)
	Ceiling: number?, -- alto del techo sobre el suelo (si no, Cave.Ceiling)
	-- Puente: el suelo es una franja de este ancho a lo largo de la sala y a
	-- los lados hay un foso, que sube en rampa en los dos extremos.
	Bridge: number?,
	Optional: boolean?, -- sala que se puede saltar (no la pide ninguna puerta)
	Chest: boolean?, -- al limpiarla, un cofre por jugador (SideChest)
}

-- Túnel de una cueva: una línea de puntos (u, suelo, v) que se recorre con
-- ese ancho; el suelo sube o baja en rampa de un punto al otro (en escalones
-- en una tumba).
export type TunnelDef = {
	Points: { Vector3 },
	Width: number,
	Ceiling: number?,
	-- Atajo: Id de la puerta que lo abre (hasta entonces no figura en el mapa).
	Shortcut: string?,
}

-- Lugar de la cueva sin mobs (el salón central): redondo, con su suelo.
export type HallDef = {
	Id: string,
	At: Vector3,
	Width: number,
	Ceiling: number?,
}

-- Puerta de una cueva (raíces o losa, según el tema), de lado a lado de un túnel en `At` (mirando
-- a lo largo de `Yaw`, como una sala). Abierta si están limpias todas las
-- salas de `Opens` (sin `Opens`, abierta desde el principio) y no hay pelea
-- en la sala de `Seal` (la recámara del jefe se cierra al empezar).
export type DoorDef = {
	Id: string,
	At: Vector3,
	Yaw: number,
	Width: number,
	Opens: { string }?,
	Seal: string?,
}

export type CaveDef = {
	Halls: { HallDef },
	Tunnels: { TunnelDef },
	Doors: { DoorDef },
	-- Punto de control que prende cada sala al limpiarse (Id de sala → lugar).
	Checkpoints: { [string]: Vector3 },
	Entrance: Vector3, -- donde se aparece al entrar
	Ceiling: number, -- alto del techo de las salas que no dicen otro
	TunnelCeiling: number,
	-- Cofre de las salas con `Chest`: oro en normal (×Hard.Gold en difícil) y
	-- una pieza de BossLoot.
	SideChestGold: number,
}

export type DungeonDef = {
	Id: string,
	Theme: Theme, -- estilo de la cueva (Dungeons.Styles) y su aspecto (Dungeon/Build)
	Zone: string, -- zona de la puerta (Data/World)
	MinLevel: { Normal: number, Hard: number },
	Requires: string, -- historia (Data/Quests) que abre la puerta
	Rooms: { RoomDef },
	Cave: CaveDef,
	BossLoot: { Normal: Items.LootTable, Hard: Items.LootTable },
	Chest: {
		Gold: number, -- en normal
		-- XP de terminarla en normal: parte de la XP de la banda de su nivel
		-- mínimo (Progression.ShareXp); en difícil, × Hard.Xp.
		XpShare: number,
		Items: number, -- piezas seguras
		ExtraItemChance: number, -- probabilidad de una pieza más
		Loot: { Normal: Items.LootTable, Hard: Items.LootTable },
	},
}

-- Sala ubicada en la partida: `Frame` es su centro sobre el suelo, desde el
-- origen de la partida, con -Z hacia el fondo de la sala (se entra por +Z).
export type PlacedRoom = {
	Room: RoomDef,
	Index: number,
	Frame: CFrame,
}

export type Member = { Level: number, Done: { [string]: boolean } }
export type EntryError = "Mode" | "TooMany" | "NeedFull" | "Level" | "Locked"

export type ChestReward = { Gold: number, Items: number, Xp: number, XpBonus: boolean }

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
Dungeons.SlotSpacing = 700
Dungeons.FirstSlotX = 1600

local function spawn(mob: string, level: number, x: number, z: number, hardOnly: boolean?): SpawnDef
	return { Mob = mob, Level = level, Offset = Vector3.new(x, 0, z), HardOnly = hardOnly }
end

-- Guarida de Raíz Negra (fichas/mazmorras/guarida-de-raiz-negra.md): cueva de
-- raíces con el Salón de la Raíz en el centro, el ala del cazador al oeste
-- (Gruñón, en la sala alta), el ala del nido al este (Madre Araña, en la sala
-- hundida), la sala opcional del botín y, al norte, la puerta que piden los dos
-- jefes, la galería y el trono de Krag. Las recámaras de los jefes conservan el
-- tamaño y los pilares de la caja gris ya medida.
local function uv(u: number, y: number, v: number): Vector3
	return Vector3.new(u, y, v)
end

local BlackrootDen: DungeonDef = {
	Id = "BlackrootDen",
	Theme = "Roots",
	Zone = "Shadowwood",
	MinLevel = { Normal = 7, Hard = 10 },
	Requires = "BlackrootGate",
	Rooms = {
		-- 1. Empalizada goblin: 2 grupos junto a fogatas.
		{
			Id = "Palisade",
			At = uv(0, 0, -62),
			Yaw = 0,
			Length = 64,
			Width = 44,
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
		-- 2. Túnel de las raíces: arañas en los nichos de las paredes y techo bajo.
		{
			Id = "RootTunnel",
			At = uv(0, -8, -170),
			Yaw = 0,
			Length = 72,
			Width = 30,
			Ceiling = 18,
			Checkpoint = true,
			-- Trampa del túnel: franjas de raíz de pared a pared.
			Hazard = {
				Kind = "Strips",
				Interval = 4,
				Warn = 1,
				Count = 2,
				HardCount = 3,
				Width = 5,
				Damage = 12,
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
		-- 3. Perrera de Gruñón (ala oeste): sus lobos y un saqueador.
		{
			Id = "Kennel",
			At = uv(-100, -4, -250),
			Yaw = 90,
			Length = 48,
			Width = 36,
			Spawns = {
				spawn("GreyWolf", 8, -8, 4),
				spawn("GreyWolf", 8, 8, 2),
				spawn("GreyWolf", 8, 0, -8),
				spawn("GoblinRaider", 8, 0, -16),
				spawn("GreyWolf", 8, 10, -12, true),
			},
		},
		-- 4. Coto de caza: Gruñón (la sala alta del ala oeste).
		{
			Id = "HuntingGround",
			At = uv(-140, 4, -350),
			Yaw = 0,
			Length = 80,
			Width = 60,
			Ceiling = 34,
			Boss = true,
			Spawns = { spawn("GrunonHunter", 9, 0, -8) },
		},
		-- 5. Botín de Krag (opcional): repisa sobre la perrera con un cofre.
		{
			Id = "Hoard",
			At = uv(-95, 6, -182),
			Yaw = 180,
			Round = true,
			Length = 34,
			Width = 34,
			Ceiling = 20,
			Optional = true,
			Chest = true,
			Spawns = {
				spawn("GoblinForeman", 9, 0, -6),
				spawn("GoblinStandardBearer", 8, -7, -2),
				spawn("GoblinRaider", 8, 6, 0),
				spawn("GoblinRaider", 8, -3, 4),
			},
		},
		-- 6. Puente del nido (ala este): 3 sacos de huevos sobre el foso.
		{
			Id = "NestBridge",
			At = uv(90, -18, -255),
			Yaw = -90,
			Length = 64,
			Width = 44,
			Bridge = 18,
			Spawns = {
				spawn("EggSac", 8, -6, 14),
				spawn("EggSac", 8, 6, 0),
				spawn("EggSac", 8, 0, -14),
			},
		},
		-- 7. Cámara del nido: Madre Araña (la sala hundida del ala este).
		{
			Id = "NestChamber",
			At = uv(150, -22, -350),
			Yaw = 0,
			Length = 80,
			Width = 70,
			Ceiling = 34,
			Boss = true,
			Spawns = { spawn("BroodMother", 9, 0, -10) },
		},
		-- 8. Galería de las estatuas: 2 guardianes de musgo.
		{
			Id = "StatueGallery",
			At = uv(0, -8, -360),
			Yaw = 0,
			Length = 64,
			Width = 40,
			Checkpoint = true,
			-- Suelo de la galería: charcos morados de las raíces que laten.
			Hazard = { Kind = "Puddles", Interval = 1.5, Warn = 1, Count = 1, Radius = 4, Life = 5, Dps = 4 },
			Spawns = {
				spawn("MossGuardian", 9, -9, 6),
				spawn("MossGuardian", 9, 9, -8),
				spawn("MossGuardian", 9, 0, -16, true),
			},
		},
		-- 9. Trono de Raíz: Rey Goblin Krag (sala hundida y alta).
		{
			Id = "Throne",
			At = uv(0, -16, -470),
			Yaw = 0,
			Length = 90,
			Width = 72,
			Ceiling = 40,
			Boss = true,
			Spawns = { spawn("KragKing", 10, 0, -12) },
		},
	},
	Cave = {
		Ceiling = 26,
		TunnelCeiling = 16,
		Entrance = uv(0, 0, -8),
		SideChestGold = 30,
		Halls = {
			{ Id = "RootHall", At = uv(0, -12, -270), Width = 68, Ceiling = 30 },
		},
		Tunnels = {
			{ Points = { uv(0, 0, 6), uv(0, 0, -34) }, Width = 16 }, -- entrada
			{ Points = { uv(0, 0, -90), uv(0, -8, -138) }, Width = 14 },
			{ Points = { uv(0, -8, -202), uv(0, -12, -240) }, Width = 14 },
			-- Ala oeste: salón → perrera → coto (sube) y la rampa angosta al botín.
			{ Points = { uv(-30, -12, -262), uv(-55, -9, -252), uv(-80, -4, -250) }, Width = 14 },
			{
				Points = { uv(-120, -4, -250), uv(-136, -4, -250), uv(-140, -1, -280), uv(-140, 4, -314) },
				Width = 14,
			},
			{ Points = { uv(-100, -4, -236), uv(-98, 1, -214), uv(-95, 6, -196) }, Width = 8 },
			-- Ala este: salón → puente (baja) → nido.
			{ Points = { uv(30, -12, -262), uv(45, -16, -256), uv(62, -18, -255) }, Width = 14 },
			{
				Points = { uv(118, -18, -255), uv(136, -18, -255), uv(150, -20, -282), uv(150, -22, -314) },
				Width = 14,
			},
			-- Norte: salón → galería → trono.
			{ Points = { uv(0, -12, -300), uv(0, -8, -332) }, Width = 14 },
			{ Points = { uv(0, -8, -388), uv(0, -16, -430) }, Width = 16 },
			-- Atajos de las recámaras al salón.
			{
				Points = { uv(-112, 4, -345), uv(-94, 4, -345), uv(-60, -4, -318), uv(-26, -12, -288) },
				Width = 12,
				Shortcut = "GrunonShortcut",
			},
			{
				Points = { uv(113, -22, -345), uv(96, -22, -345), uv(60, -18, -318), uv(26, -12, -288) },
				Width = 12,
				Shortcut = "BroodShortcut",
			},
		},
		Doors = {
			{ Id = "PalisadeGate", At = uv(0, 0, -104), Yaw = 0, Width = 14, Opens = { "Palisade" } },
			{ Id = "TunnelGate", At = uv(0, -8, -216), Yaw = 0, Width = 14, Opens = { "RootTunnel" } },
			{ Id = "KennelGate", At = uv(-132, -4, -250), Yaw = 90, Width = 14, Opens = { "Kennel" } },
			{ Id = "GrunonSeal", At = uv(-140, 4, -300), Yaw = 0, Width = 14, Seal = "HuntingGround" },
			{ Id = "GrunonShortcut", At = uv(-100, 4, -345), Yaw = -90, Width = 12, Opens = { "HuntingGround" } },
			{ Id = "BridgeGate", At = uv(130, -18, -255), Yaw = -90, Width = 14, Opens = { "NestBridge" } },
			{ Id = "BroodSeal", At = uv(150, -22, -300), Yaw = 0, Width = 14, Seal = "NestChamber" },
			{ Id = "BroodShortcut", At = uv(104, -22, -345), Yaw = 90, Width = 12, Opens = { "NestChamber" } },
			{
				Id = "KragDoor",
				At = uv(0, -12, -314),
				Yaw = 0,
				Width = 14,
				Opens = { "HuntingGround", "NestChamber" },
			},
			{ Id = "GalleryGate", At = uv(0, -8, -400), Yaw = 0, Width = 16, Opens = { "StatueGallery" } },
			{ Id = "KragSeal", At = uv(0, -16, -416), Yaw = 0, Width = 16, Seal = "Throne" },
		},
		Checkpoints = {
			RootTunnel = uv(0, -12, -254),
			StatueGallery = uv(0, -8, -382),
		},
	},
	BossLoot = {
		Normal = { Chance = 1, Rarities = { Common = 55, Rare = 40, Epic = 5 } },
		Hard = { Chance = 1, Rarities = { Rare = 60, Epic = 37, Legendary = 3 } },
	},
	Chest = {
		Gold = 80,
		XpShare = 0.06,
		Items = 1,
		ExtraItemChance = 0.5,
		Loot = {
			Normal = { Chance = 1, Rarities = { Common = 45, Rare = 45, Epic = 10 } },
			Hard = { Chance = 1, Rarities = { Rare = 55, Epic = 40, Legendary = 5 } },
		},
	},
}

-- Tumba del Faraón Olvidado (fichas/mazmorras/tumba-del-faraon-olvidado.md):
-- tumba de piedra tallada con el Salón de los Chacales en el centro, el ala de
-- la arena al oeste (baja: Guardián de Arena en la sala hundida), el ala del
-- ankh al este (sube: Sacerdotisa Momia en la sala alta), la cámara opcional
-- del escriba sobre los canopes y, al norte, la puerta que piden los dos jefes,
-- la galería y la Cámara del Sol Eterno. Las recámaras de los jefes conservan
-- el tamaño de la fila ya medida. En difícil, los sacerdotes de Ankhamon no se
-- reviven (falta de la ficha).
local ForgottenTomb: DungeonDef = {
	Id = "ForgottenTomb",
	Theme = "Sand",
	Zone = "RedSands",
	MinLevel = { Normal = 17, Hard = 20 },
	Requires = "KeyOfAnkhamon",
	Rooms = {
		-- 1. Vestíbulo de arena: 2 grupos de momias con un sacerdote.
		{
			Id = "SandVestibule",
			At = uv(0, 0, -62),
			Yaw = 0,
			Length = 64,
			Width = 44,
			Checkpoint = true,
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
		-- 2. Pasillo de arenas movedizas (ala oeste): charcos y escarabajos.
		{
			Id = "QuicksandHall",
			At = uv(-95, -16, -160),
			Yaw = 90,
			Length = 72,
			Width = 30,
			Ceiling = 18,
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
			-- Los 4 escarabajos salen de la arena al pasar.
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
		-- 3. Sala de los Guardianes: Guardián de Arena (la sala hundida).
		{
			Id = "GuardianHall",
			At = uv(-150, -22, -260),
			Yaw = 0,
			Length = 80,
			Width = 60,
			Ceiling = 30,
			Boss = true,
			Spawns = { spawn("SandGuardian", 19, 0, -8) },
		},
		-- 4. Cámara de los canopes (ala este): 4 vasijas con escudo.
		{
			Id = "CanopeChamber",
			At = uv(95, -4, -160),
			Yaw = -90,
			Length = 64,
			Width = 40,
			Spawns = {
				spawn("Canope", 18, -12, 12),
				spawn("Canope", 18, 12, 12),
				spawn("Canope", 18, -12, -12),
				spawn("Canope", 18, 12, -12),
			},
		},
		-- 5. Cámara del escriba (opcional): repisa sobre los canopes con un cofre.
		{
			Id = "ScribeChamber",
			At = uv(100, 4, -90),
			Yaw = 180,
			Round = true,
			Length = 34,
			Width = 34,
			Ceiling = 18,
			Optional = true,
			Chest = true,
			Spawns = {
				spawn("SandGuard", 19, 0, -6),
				spawn("Mummy", 18, -7, 2),
				spawn("Mummy", 18, 7, 2),
			},
		},
		-- 6. Santuario del Ankh: Sacerdotisa Momia (la sala alta).
		{
			Id = "AnkhSanctum",
			At = uv(150, 4, -260),
			Yaw = 0,
			Length = 80,
			Width = 64,
			Ceiling = 30,
			Boss = true,
			Spawns = { spawn("MummyPriestess", 19, 0, -10) },
		},
		-- 7. Galería de los sarcófagos: guardias y momias, con rayos de sol en el suelo.
		{
			Id = "SarcophagusGallery",
			At = uv(0, -14, -270),
			Yaw = 0,
			Length = 64,
			Width = 40,
			Checkpoint = true,
			Hazard = { Kind = "Puddles", Interval = 2, Warn = 1, Count = 1, Radius = 4, Life = 3, Dps = 4 },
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
		-- 8. Cámara del Sol Eterno: Faraón Ankhamon (hundida, con el techo alto).
		{
			Id = "EternalSunChamber",
			At = uv(0, -20, -380),
			Yaw = 0,
			Length = 90,
			Width = 70,
			Ceiling = 40,
			Boss = true,
			Spawns = { spawn("Pharaoh", 20, 0, -12) },
		},
	},
	Cave = {
		Ceiling = 24,
		TunnelCeiling = 14,
		Entrance = uv(0, 0, -8),
		SideChestGold = 100,
		Halls = {
			{ Id = "JackalHall", At = uv(0, -10, -170), Width = 68, Ceiling = 30 },
		},
		Tunnels = {
			{ Points = { uv(0, 0, 6), uv(0, 0, -30) }, Width = 16 }, -- entrada
			-- Escalinata del vestíbulo al salón.
			{ Points = { uv(0, 0, -94), uv(0, -10, -136) }, Width = 14 },
			-- Ala oeste: salón → pasillo (baja) → Guardianes (baja).
			{ Points = { uv(-33, -10, -166), uv(-59, -16, -160) }, Width = 14 },
			{ Points = { uv(-131, -16, -160), uv(-150, -16, -164), uv(-150, -22, -220) }, Width = 14 },
			-- Ala este: salón → canopes (sube) → santuario (sube) y la escalera angosta al escriba.
			{ Points = { uv(33, -10, -166), uv(63, -4, -160) }, Width = 14 },
			{ Points = { uv(127, -4, -160), uv(150, -4, -164), uv(150, 4, -220) }, Width = 14 },
			{ Points = { uv(100, -4, -140), uv(100, 4, -107) }, Width = 8 },
			-- Norte: salón → galería → Cámara del Sol Eterno.
			{ Points = { uv(0, -10, -204), uv(0, -14, -238) }, Width = 14 },
			{ Points = { uv(0, -14, -302), uv(0, -20, -335) }, Width = 16 },
			-- Atajos de las recámaras al salón.
			{
				Points = { uv(-122, -22, -262), uv(-100, -22, -262), uv(-60, -16, -222), uv(-26, -10, -190) },
				Width = 12,
				Shortcut = "GuardianShortcut",
			},
			{
				Points = { uv(120, 4, -262), uv(100, 4, -262), uv(60, -4, -222), uv(26, -10, -190) },
				Width = 12,
				Shortcut = "SanctumShortcut",
			},
		},
		Doors = {
			{ Id = "VestibuleGate", At = uv(0, 0, -100), Yaw = 0, Width = 14, Opens = { "SandVestibule" } },
			{ Id = "QuicksandGate", At = uv(-150, -16, -178), Yaw = 0, Width = 14, Opens = { "QuicksandHall" } },
			{ Id = "GuardianSeal", At = uv(-150, -22, -210), Yaw = 0, Width = 14, Seal = "GuardianHall" },
			{
				Id = "GuardianShortcut",
				At = uv(-110, -22, -262),
				Yaw = -90,
				Width = 12,
				Opens = { "GuardianHall" },
			},
			{ Id = "CanopeGate", At = uv(150, -4, -178), Yaw = 0, Width = 14, Opens = { "CanopeChamber" } },
			{ Id = "SanctumSeal", At = uv(150, 4, -210), Yaw = 0, Width = 14, Seal = "AnkhSanctum" },
			{ Id = "SanctumShortcut", At = uv(108, 4, -262), Yaw = 90, Width = 12, Opens = { "AnkhSanctum" } },
			{
				Id = "PharaohDoor",
				At = uv(0, -10, -210),
				Yaw = 0,
				Width = 14,
				Opens = { "GuardianHall", "AnkhSanctum" },
			},
			{ Id = "GalleryGate", At = uv(0, -14, -310), Yaw = 0, Width = 16, Opens = { "SarcophagusGallery" } },
			{ Id = "SunSeal", At = uv(0, -20, -326), Yaw = 0, Width = 16, Seal = "EternalSunChamber" },
		},
		Checkpoints = {
			SandVestibule = uv(0, -10, -152),
			SarcophagusGallery = uv(0, -14, -292),
		},
	},
	BossLoot = {
		Normal = { Chance = 1, Rarities = { Common = 50, Rare = 43, Epic = 7 } },
		Hard = { Chance = 1, Rarities = { Rare = 55, Epic = 41, Legendary = 4 } },
	},
	Chest = {
		Gold = 300,
		XpShare = 0.07,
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

-- Salas de la partida, en orden, con su marco desde el origen.
function Dungeons.Layout(def: DungeonDef): { PlacedRoom }
	local placed = {}
	for index, room in def.Rooms do
		table.insert(placed, {
			Room = room,
			Index = index,
			Frame = CFrame.new(room.At) * CFrame.Angles(0, math.rad(room.Yaw), 0),
		})
	end
	return placed
end

-- Si `point` (desde el origen de la partida) cae dentro de la sala, y a qué
-- fracción de su largo desde la entrada (0 al entrar, 1 en el fondo).
function Dungeons.InRoom(placed: PlacedRoom, point: Vector3): (boolean, number)
	local room = placed.Room
	local localPoint = placed.Frame:PointToObjectSpace(point)
	local depth = math.clamp((room.Length / 2 - localPoint.Z) / room.Length, 0, 1)
	if room.Round then
		local flat = Vector2.new(localPoint.X, localPoint.Z)
		return flat.Magnitude <= room.Width / 2, depth
	end
	return math.abs(localPoint.X) <= room.Width / 2 and math.abs(localPoint.Z) <= room.Length / 2, depth
end

function Dungeons.RoomIndex(def: DungeonDef, id: string): number?
	for index, room in def.Rooms do
		if room.Id == id then
			return index
		end
	end
	return nil
end

-- Si una puerta de la cueva está abierta: todas las salas de `Opens` limpias
-- (por Id) y sin pelea en la sala que la sella.
function Dungeons.DoorOpen(door: DoorDef, cleared: { [string]: boolean }, fighting: { [string]: boolean }): boolean
	if door.Seal and fighting[door.Seal] then
		return false
	end
	for _, id in door.Opens or {} do
		if not cleared[id] then
			return false
		end
	end
	return true
end

-- Relieve de una cueva -----------------------------------------------------------

export type Column = {
	Inside: boolean, -- hay cueva (aire) en esta columna
	Floor: number, -- altura del suelo
	Ceiling: number, -- altura del techo
	Distance: number, -- hasta la pared: negativa adentro
	Room: number?, -- sala cuyo suelo es (índice)
	Pit: boolean, -- fondo del foso de un puente
	Drift: number, -- arena amontonada junto a la pared (ya sumada al suelo)
	Stair: boolean, -- bajo un escalón de un túnel (Dungeons.Steps)
}

-- Estilo del relieve de cada tema: la cueva de raíces (esquinas redondas,
-- paredes con ruido suave, techo en bóveda, suelo con relieve y túneles en
-- rampa) y la tumba tallada (esquinas casi vivas, muros rectos rotos a tramos
-- por bloques que faltan, siempre hacia afuera, techo plano, suelo liso con
-- arena junto a las paredes y túneles en escalones de 1 stud).
export type Style = {
	Corner: number, -- radio de las esquinas de las salas
	Vault: boolean, -- techo en bóveda desde la pared (si no, plano)
	Bump: number, -- relieve del suelo fuera de las recámaras de los jefes
	Block: number?, -- lado de los bloques que faltan en los muros (si no, ruido suave)
	Steps: boolean, -- los túneles que suben o bajan, en escalones
	Drift: number, -- alto máximo de la arena junto a las paredes (no en recámaras ni túneles)
}

Dungeons.Styles = {
	Roots = { Corner = 6, Vault = true, Bump = 0.6, Block = nil, Steps = false, Drift = 0 },
	Sand = { Corner = 1, Vault = false, Bump = 0, Block = 6, Steps = true, Drift = 1.6 },
} :: { [Theme]: Style }

Dungeons.Cave = {
	WallHeight = 7, -- alto del techo en bóveda justo junto a la pared
	PitDepth = 14,
	PitRamp = 16, -- largo de la rampa del foso en cada extremo del puente
	Step = 1, -- alto de cada escalón de un túnel
}

type Shape = {
	Kind: "Box" | "Round" | "Segment",
	U: number,
	V: number,
	Cos: number,
	Sin: number,
	HalfX: number,
	HalfZ: number,
	Floor: number,
	Floor2: number, -- en un tramo, el suelo del final
	DU: number, -- en un tramo, hacia el final
	DV: number,
	Height: number,
	Pad: number, -- cuánto sale la pared hacia afuera, como mucho
	Flat: boolean,
	Room: number?,
	Bridge: number?,
}

local shapeCache: { [DungeonDef]: { Shape } } = {}

local function shapesOf(def: DungeonDef): { Shape }
	local cached = shapeCache[def]
	if cached then
		return cached
	end
	local cave = def.Cave
	local shapes: { Shape } = {}
	for index, room in def.Rooms do
		local yaw = math.rad(room.Yaw)
		table.insert(shapes, {
			Kind = if room.Round then "Round" else "Box",
			U = room.At.X,
			V = room.At.Z,
			Cos = math.cos(yaw),
			Sin = math.sin(yaw),
			HalfX = room.Width / 2,
			HalfZ = room.Length / 2,
			Floor = room.At.Y,
			Floor2 = room.At.Y,
			DU = 0,
			DV = 0,
			Height = room.Ceiling or cave.Ceiling,
			Pad = 5,
			Flat = room.Boss == true or room.Bridge ~= nil,
			Room = index,
			Bridge = room.Bridge,
		})
	end
	for _, hall in cave.Halls do
		table.insert(shapes, {
			Kind = "Round",
			U = hall.At.X,
			V = hall.At.Z,
			Cos = 1,
			Sin = 0,
			HalfX = hall.Width / 2,
			HalfZ = hall.Width / 2,
			Floor = hall.At.Y,
			Floor2 = hall.At.Y,
			DU = 0,
			DV = 0,
			Height = hall.Ceiling or cave.Ceiling,
			Pad = 5,
			Flat = false,
			Room = nil,
			Bridge = nil,
		})
	end
	for _, tunnel in cave.Tunnels do
		for i = 2, #tunnel.Points do
			local a, b = tunnel.Points[i - 1], tunnel.Points[i]
			table.insert(shapes, {
				Kind = "Segment",
				U = a.X,
				V = a.Z,
				Cos = 1,
				Sin = 0,
				HalfX = tunnel.Width / 2,
				HalfZ = 0,
				Floor = a.Y,
				Floor2 = b.Y,
				DU = b.X - a.X,
				DV = b.Z - a.Z,
				Height = tunnel.Ceiling or cave.TunnelCeiling,
				Pad = 3,
				Flat = false,
				Room = nil,
				Bridge = nil,
			})
		end
	end
	shapeCache[def] = shapes
	return shapes
end

-- Cuántos escalones tiene un tramo que sube o baja `rise` (0: rampa).
local function stepCount(rise: number): number
	return math.round(math.abs(rise) / Dungeons.Cave.Step)
end

-- Suelo de un tramo en escalones a la fracción `t` de su largo: cada escalón
-- queda a la altura del extremo más alto de su tramo de rampa.
local function steppedFloor(floor: number, floor2: number, t: number): number
	local count = stepCount(floor2 - floor)
	if count == 0 then
		return floor + (floor2 - floor) * t
	end
	local index = if floor2 > floor then math.ceil(t * count - 1e-6) else math.floor(t * count + 1e-6)
	return floor + (floor2 - floor) * math.clamp(index, 0, count) / count
end

-- Distancia con signo a la forma (negativa adentro, sin el ruido de la pared),
-- el suelo en ese punto y, en una sala, el punto en su marco.
local function measure(shape: Shape, style: Style, u: number, v: number): (number, number, number, number)
	local du, dv = u - shape.U, v - shape.V
	if shape.Kind == "Segment" then
		local length2 = shape.DU * shape.DU + shape.DV * shape.DV
		local t = if length2 > 0 then math.clamp((du * shape.DU + dv * shape.DV) / length2, 0, 1) else 0
		local eu, ev = du - shape.DU * t, dv - shape.DV * t
		local floor = if style.Steps
			then steppedFloor(shape.Floor, shape.Floor2, t)
			else shape.Floor + (shape.Floor2 - shape.Floor) * t
		return math.sqrt(eu * eu + ev * ev) - shape.HalfX, floor, 0, 0
	end
	local x = du * shape.Cos - dv * shape.Sin
	local z = du * shape.Sin + dv * shape.Cos
	if shape.Kind == "Round" then
		return math.sqrt(x * x + z * z) - shape.HalfX, shape.Floor, x, z
	end
	local r = style.Corner
	local qx, qz = math.abs(x) - (shape.HalfX - r), math.abs(z) - (shape.HalfZ - r)
	local outside = math.sqrt(math.max(qx, 0) ^ 2 + math.max(qz, 0) ^ 2)
	return outside + math.min(math.max(qx, qz), 0) - r, shape.Floor, x, z
end

-- Cuánto sale la pared hacia afuera en (u, v): con ruido suave o, en una
-- tumba, a bloques (falta el bloque o la pared sigue recta).
local function wallPad(style: Style, shape: Shape, u: number, v: number, noise: number): number
	local block = style.Block
	if block then
		local cell = math.noise(math.floor(u / block) + 0.37, math.floor(v / block) + 0.61, 5.3)
		return if cell > 0.12 then shape.Pad * 0.7 else 0
	end
	return shape.Pad * (0.4 + 0.6 * noise)
end

-- Suelo y techo de la cueva en la columna (u, v), desde el origen de la
-- partida. Las paredes salen hacia afuera (nunca entran en la sala), el techo
-- sube en bóveda desde la pared o es plano (según el estilo) y las salas
-- mandan sobre los túneles que entran en ellas. Las recámaras de los jefes y
-- los puentes tienen el suelo llano; el resto, con el relieve o la arena del
-- estilo.
function Dungeons.Column(def: DungeonDef, u: number, v: number): Column
	local cave = Dungeons.Cave
	local style = Dungeons.Styles[def.Theme]
	local noise = math.clamp(math.noise(u / 14, v / 14, 7.7) * 1.2 + 0.5, 0, 1)
	local best: Shape? = nil
	local bestDistance = math.huge
	local bestFloor = 0
	local bestX, bestZ = 0, 0
	local owner: Shape? = nil -- sala o salón que contiene el punto
	local ownerFloor, ownerX, ownerZ = 0, 0, 0
	local ceiling = -math.huge
	for _, shape in shapesOf(def) do
		local raw, floor, x, z = measure(shape, style, u, v)
		local distance = raw - wallPad(style, shape, u, v, noise)
		if distance < bestDistance then
			best, bestDistance, bestFloor, bestX, bestZ = shape, distance, floor, x, z
		end
		if raw < 0 and shape.Kind ~= "Segment" and not owner then
			owner, ownerFloor, ownerX, ownerZ = shape, floor, x, z
		end
		if distance < 0 then
			local height = if style.Vault then math.min(shape.Height, cave.WallHeight - distance) else shape.Height
			ceiling = math.max(ceiling, floor + height)
		end
	end
	local shape = owner or best :: Shape
	local floor = if owner then ownerFloor else bestFloor
	local x = if owner then ownerX else bestX
	local z = if owner then ownerZ else bestZ
	local base = floor
	local pit = false
	local drift = 0
	if shape.Bridge and math.abs(x) > shape.Bridge / 2 + 1.5 * noise then
		pit = true
		floor -= cave.PitDepth * math.clamp((shape.HalfZ - math.abs(z)) / cave.PitRamp, 0, 1)
	elseif not shape.Flat then
		floor += style.Bump * math.noise(u / 9, v / 9, 3.1)
		if owner and style.Drift > 0 then
			-- Arena que entra por las grietas: se amontona en los últimos 5 studs.
			local near = math.clamp((5 + bestDistance) / 5, 0, 1)
			drift = style.Drift * near * math.clamp(math.noise(u / 7, v / 7, 9.1) * 1.5 + 0.6, 0, 1)
			floor += drift
		end
	end
	if ceiling == -math.huge then
		ceiling = base + shape.Height
	end
	return {
		Inside = bestDistance < 0,
		Floor = floor,
		Ceiling = math.max(ceiling, base + cave.WallHeight + 1),
		Distance = bestDistance,
		Room = shape.Room,
		Pit = pit,
		Drift = drift,
		Stair = owner == nil and style.Steps and shape.Kind == "Segment" and stepCount(shape.Floor2 - shape.Floor) > 0,
	}
end

export type Step = {
	At: Vector3, -- centro de la cara de arriba (u, altura, v)
	Direction: Vector3, -- a lo largo del túnel (plano)
	Run: number, -- largo del escalón
	Width: number,
	Rise: number, -- cuánto más alto que el anterior (o más bajo, si baja)
}

-- Escalones de los túneles que suben o bajan, en un estilo con `Steps`: uno
-- por cada tramo de rampa, a la altura que da Dungeons.Column.
function Dungeons.Steps(def: DungeonDef): { Step }
	local steps: { Step } = {}
	if not Dungeons.Styles[def.Theme].Steps then
		return steps
	end
	for _, tunnel in def.Cave.Tunnels do
		for i = 2, #tunnel.Points do
			local a, b = tunnel.Points[i - 1], tunnel.Points[i]
			local count = stepCount(b.Y - a.Y)
			local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			if count == 0 or flat.Magnitude < 1 then
				continue
			end
			local run = flat.Magnitude / count
			for k = 0, count - 1 do
				local t = (k + 0.5) / count
				local point = a:Lerp(b, t)
				table.insert(steps, {
					At = Vector3.new(point.X, steppedFloor(a.Y, b.Y, t), point.Z),
					Direction = flat.Unit,
					Run = run,
					Width = tunnel.Width,
					Rise = (b.Y - a.Y) / count,
				})
			end
		end
	end
	return steps
end

-- Rectángulo (u, v) que ocupa la cueva, con `margin` de más por lado, y la
-- altura del suelo más bajo y del techo más alto.
function Dungeons.Bounds(def: DungeonDef, margin: number): (Vector2, Vector2, number, number)
	local min, max = Vector2.one * math.huge, -Vector2.one * math.huge
	local low, high = math.huge, -math.huge
	for _, shape in shapesOf(def) do
		local reach = math.max(shape.HalfX, shape.HalfZ) + shape.Pad + margin
		for _, point in { Vector2.new(shape.U, shape.V), Vector2.new(shape.U + shape.DU, shape.V + shape.DV) } do
			min = min:Min(point - Vector2.one * reach)
			max = max:Max(point + Vector2.one * reach)
		end
		low = math.min(low, shape.Floor, shape.Floor2 - (if shape.Bridge then Dungeons.Cave.PitDepth else 0))
		high = math.max(high, math.max(shape.Floor, shape.Floor2) + shape.Height)
	end
	return min, max, low, high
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

-- Lo que da el cofre personal: oro, piezas, la XP de terminarla y si la XP
-- de la partida (la de los mobs y esta) se repite (primera victoria del día). `roll` da un número entre 0 y 1.
function Dungeons.ChestReward(def: DungeonDef, mode: Mode, firstToday: boolean, roll: () -> number): ChestReward
	local gold = def.Chest.Gold * (if mode == "Hard" then Dungeons.Hard.Gold else 1)
	if firstToday then
		gold *= Dungeons.FirstWinBonus
	end
	local items = def.Chest.Items + (if roll() < def.Chest.ExtraItemChance then 1 else 0)
	local xp = Progression.ShareXp(def.Chest.XpShare, def.MinLevel.Normal) * Dungeons.XpScale(mode)
	return { Gold = gold, Items = items, Xp = math.round(xp), XpBonus = firstToday }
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
