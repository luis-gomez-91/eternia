--!strict
-- Eventos de zona como datos (PLAN.md, "Eventos de zona"; el del Bosque
-- Sombrío en fichas/zonas/bosque-sombrio.md, "Evento de zona"). Los corre
-- ZoneService: cada `Interval` segundos avisa `Warning` segundos antes, salen
-- las oleadas hacia el objetivo (el molino) y el evento termina al morir la
-- última oleada (salvado), al llegar el objetivo a 0 o al pasar `Duration`.
--
-- Participación: puntos por daño a los mobs del evento, curación a otros
-- jugadores cerca y golpes al estandarte. Bronce, plata y oro según la
-- fracción del puntaje del mejor (el oro solo si se salvó el objetivo).
--
-- Textos en Eternia.csv: Event.<Id> (nombre), Event.<Id>.Warning,
-- Event.<Id>.Start, Event.<Id>.Saved y Event.<Id>.Lost.

local Progression = require(script.Parent.Progression)
local World = require(script.Parent.World)

export type Tier = "Bronze" | "Silver" | "Gold"

export type WaveDef = {
	At: number, -- segundos desde el comienzo
	Mobs: { { Mob: string, Count: number } },
}

export type EventDef = {
	Id: string,
	Zone: string,
	Subarea: string, -- de ahí salen los participantes y su nivel
	Interval: number,
	Warning: number,
	Duration: number,
	Target: Vector3, -- lo que atacan (el molino); con `Targets`, el centro del lugar
	TargetHealth: number, -- vida de cada objetivo
	-- Varios objetivos (las 3 carretas de la caravana): cada uno con su vida;
	-- el evento se pierde si caen todos y se salva si queda al menos uno.
	Targets: { Vector3 }?,
	-- Ráfagas (tormenta de arena): cada `Interval` segundos una franja de
	-- `Width` studs cruza `Length` studs de lado a lado dentro de `Depth` (z
	-- desde el centro), avisa `Warn` segundos, hace `Damage` (de nivel 1) y empuja.
	Gust: { Interval: number, Warn: number, Width: number, Length: number, Depth: number, Damage: number, Push: number }?,
	-- Cada mob del evento a `SiegeRange` studs o menos del objetivo le quita
	-- `SiegeDamage` por segundo.
	SiegeRange: number,
	SiegeDamage: number,
	Spawns: { Vector3 }, -- de dónde salen las oleadas (el borde del bosque)
	Waves: { WaveDef },
	MinLevel: number, -- nivel mínimo de los mobs (el de los jugadores, sin bajar de esto)
	MaxLevel: number,
	-- Puntos: por punto de daño, por punto de curación y por golpe al estandarte.
	Points: { Damage: number, Heal: number, BannerHit: number },
	BannerMob: string,
	-- XpShare: parte de la XP de la banda de MinLevel (ZoneEvents.RewardXp).
	Rewards: { [Tier]: { XpShare: number, Gold: number, ItemChance: number } },
	-- Señales de Data/Feedback que oyen los de la zona: al empezar (el cuerno
	-- goblin) y con cada ráfaga.
	StartCue: string,
	GustCue: string?,
}

local ZoneEvents = {}

-- Fracción del puntaje del mejor para cada medalla (de la más alta a la más baja).
ZoneEvents.Thresholds = { { Tier = "Gold", At = 0.7 }, { Tier = "Silver", At = 0.4 }, { Tier = "Bronze", At = 0.1 } }

ZoneEvents.List = {
	{
		Id = "SandStorm",
		Zone = "RedSands",
		Subarea = "SaltOasis",
		Interval = 30 * 60,
		Warning = 30,
		Duration = 5 * 60,
		Target = World.RedSands.Well,
		TargetHealth = 1500,
		Targets = World.RedSands.Carts,
		SiegeRange = 9,
		SiegeDamage = 5,
		Gust = { Interval = 20, Warn = 1.5, Width = 8, Length = 240, Depth = 60, Damage = 21, Push = 40 },
		StartCue = "SandGust",
		GustCue = "SandGust",
		-- Los bandidos salen de las dunas al oeste, al este y al sur del pueblo.
		Spawns = { World.RedSands.At(-130, 20), World.RedSands.At(130, 10), World.RedSands.At(0, 140) },
		Waves = {
			{ At = 0, Mobs = { { Mob = "Bandit", Count = 4 }, { Mob = "BanditArcher", Count = 2 } } },
			{ At = 70, Mobs = { { Mob = "Bandit", Count = 3 }, { Mob = "BanditArcher", Count = 3 } } },
			{
				At = 140,
				Mobs = {
					{ Mob = "Bandit", Count = 3 },
					{ Mob = "BanditArcher", Count = 2 },
					{ Mob = "BanditDrummer", Count = 1 },
				},
			},
		},
		MinLevel = 10,
		MaxLevel = 13,
		Points = { Damage = 1, Heal = 1, BannerHit = 40 },
		BannerMob = "WarDrum",
		Rewards = {
			Bronze = { XpShare = 0.01, Gold = 60, ItemChance = 0 },
			Silver = { XpShare = 0.02, Gold = 120, ItemChance = 0.25 },
			Gold = { XpShare = 0.03, Gold = 200, ItemChance = 0.5 },
		},
	},
	{
		Id = "GoblinInvasion",
		Zone = "Shadowwood",
		StartCue = "GoblinHorn",
		Subarea = "MillClearing",
		Interval = 30 * 60,
		Warning = 30,
		Duration = 5 * 60,
		Target = World.Shadowwood.Mill,
		TargetHealth = 2800,
		SiegeRange = 12,
		SiegeDamage = 4,
		-- Borde del Bosque Profundo, al oeste del pueblo.
		Spawns = {
			World.Shadowwood.At(-100, 0),
			World.Shadowwood.At(-105, 30),
			World.Shadowwood.At(-95, -30),
		},
		Waves = {
			{ At = 0, Mobs = { { Mob = "GoblinRaider", Count = 4 } } },
			{ At = 70, Mobs = { { Mob = "GoblinRaider", Count = 3 }, { Mob = "GoblinShaman", Count = 2 } } },
			{
				At = 140,
				Mobs = {
					{ Mob = "GoblinRaider", Count = 3 },
					{ Mob = "GoblinShaman", Count = 1 },
					{ Mob = "GoblinStandardBearer", Count = 1 },
				},
			},
		},
		MinLevel = 3,
		MaxLevel = 10,
		Points = { Damage = 1, Heal = 1, BannerHit = 40 },
		BannerMob = "WarBanner",
		Rewards = {
			Bronze = { XpShare = 0.01, Gold = 20, ItemChance = 0 },
			Silver = { XpShare = 0.02, Gold = 40, ItemChance = 0.25 },
			Gold = { XpShare = 0.03, Gold = 70, ItemChance = 0.5 },
		},
	},
} :: { EventDef }

ZoneEvents.ById = {} :: { [string]: EventDef }
for _, def in ZoneEvents.List do
	assert(ZoneEvents.ById[def.Id] == nil, `Evento repetido: {def.Id}`)
	ZoneEvents.ById[def.Id] = def
end

-- Medalla de un jugador con `score` puntos si el mejor hizo `best`. Sin
-- salvar el objetivo no hay oro: queda en plata.
function ZoneEvents.Tier(score: number, best: number, saved: boolean): Tier?
	if score <= 0 or best <= 0 then
		return nil
	end
	local fraction = score / best
	for _, threshold in ZoneEvents.Thresholds do
		if fraction >= threshold.At and (threshold.Tier ~= "Gold" or saved) then
			return threshold.Tier :: Tier
		end
	end
	return nil
end

-- Nivel de los mobs: el más alto de los jugadores que están, entre los
-- límites del evento (sin jugadores, el mínimo).
function ZoneEvents.MobLevel(def: EventDef, levels: { number }): number
	local level = def.MinLevel
	for _, value in levels do
		level = math.max(level, value)
	end
	return math.clamp(level, def.MinLevel, def.MaxLevel)
end

-- Oleadas que tocan entre `from` (sin incluir) y `to` segundos del evento.
function ZoneEvents.WavesBetween(def: EventDef, from: number, to: number): { number }
	local list = {}
	for index, wave in def.Waves do
		if wave.At > from and wave.At <= to then
			table.insert(list, index)
		end
	end
	return list
end

-- XP del cofre de ese escalón.
function ZoneEvents.RewardXp(def: EventDef, tier: Tier): number
	return Progression.ShareXp(def.Rewards[tier].XpShare, def.MinLevel)
end

return ZoneEvents
