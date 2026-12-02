--!strict
-- Encargos e historia como datos (tarea 6 de la Fase 3; diseño en
-- fichas/zonas/bosque-sombrio.md, "Encargos" y "Misión de historia").
--
--   * Historia ("Story"): la da un NPC (`Giver`) y se entrega a otro o al
--     mismo (`TurnIn`); puede pedir una anterior (`Requires`).
--   * Encargo ("Task"): sale del tablón de su subárea (World, `Board`) y se
--     entrega en el mismo tablón.
--
-- Cada uno tiene sus objetivos en orden: solo avanza el primero sin terminar.
--   Kill:    matar `Count` mobs `Mob` (si tiene `Subarea`, solo los de ahí).
--   Collect: cada mob `Mob` que muere suelta la cosa pedida con `Chance`
--            (botín personal: cada jugador que le pegó sortea lo suyo).
--   Altar:   activar los puntos de `Points` (mantener `Channel` segundos; se
--            corta al recibir daño). Cada punto cuenta una vez. Con `Wake`,
--            al activar cada punto salen esos mobs (las raíces negras
--            despiertan a 2 Guardianes de Musgo).
--   Escort:  acompañar una carreta por `Route`; en los puntos de `Ambushes`
--            salen mobs y la carreta espera a que mueran.
-- La XP y el oro se dan al entregar. Lo hecho queda en el perfil (State).
--
-- Textos en Eternia.csv: Quest.<Id> (nombre), Quest.<Id>.Offer (al ofrecerlo),
-- Quest.<Id>.Active (mientras se hace), Quest.<Id>.Done (al entregarlo) y
-- Quest.<Id>.Goal<n> (cada objetivo, con {done} y {total}).
--
-- Este módulo no usa servicios: el servidor (QuestService) y el cliente
-- (QuestController, NpcController) llaman a las mismas reglas.

local World = require(script.Parent.World)

export type Kind = "Story" | "Task"

export type ObjectiveDef = {
	Kind: "Kill" | "Collect" | "Altar" | "Escort",
	Count: number,
	Mob: string?, -- Kill y Collect: Id de Data/Mobs
	Subarea: string?, -- Kill y Collect: solo los mobs de esa subárea
	Chance: number?, -- Collect: probabilidad por mob
	Points: { Vector3 }?, -- Altar: puntos para activar (pies, sobre el suelo)
	Channel: number?, -- Altar: segundos de canalizar
	Wake: { Mob: string, Level: number, Count: number }?, -- Altar: mobs que salen al activar un punto
	Prop: ("Lantern" | "Altar" | "Root" | "Seal")?, -- Altar: cómo se ve el punto (farol por defecto)
	Route: { Vector3 }?, -- Escort: de dónde sale la carreta y por dónde pasa
	Ambushes: { [number]: { Mob: string, Level: number, Count: number } }?, -- Escort: al llegar al punto n
}

export type QuestDef = {
	Id: string,
	Kind: Kind,
	Subarea: string, -- subárea donde se hace (y, si es encargo, cuyo tablón lo da)
	Giver: string?, -- Story: Id del NPC que lo da
	TurnIn: string?, -- Story: Id del NPC al que se entrega
	MinLevel: number,
	Requires: string?, -- Id de otro que debe estar entregado
	Objectives: { ObjectiveDef },
	Xp: number,
	Gold: number,
}

-- Avance de un encargo aceptado: objetivo actual, cuánto lleva en él y, en
-- los altares, qué puntos ya activó (índices como texto, para el perfil).
export type Progress = { Step: number, Count: number, Marks: { [string]: boolean }? }

-- Lo que se guarda en el perfil.
export type State = {
	Active: { [string]: Progress },
	Done: { [string]: boolean },
}

export type Status = "Locked" | "Available" | "Active" | "Ready" | "Done"

local Quests = {}

-- Distancia al NPC o al tablón para aceptar o entregar (el servidor la valida).
Quests.TalkDistance = 16
-- Escolta: la carreta avanza a esta velocidad si el jugador está a menos de
-- `EscortRange` studs; si se aleja más de `EscortLeash` o muere, la escolta
-- se corta y hay que empezarla de nuevo.
Quests.EscortSpeed = 7
Quests.EscortRange = 24
Quests.EscortLeash = 60

local function quest(def: QuestDef): QuestDef
	return def
end

Quests.List = {
	-- Historia del Claro del Molino (Molinera Hilda) ------------------------
	quest({
		Id = "SmokeAtTheMill",
		Kind = "Story",
		Subarea = "MillClearing",
		Giver = "MillerHilda",
		TurnIn = "MillerHilda",
		MinLevel = 2,
		Objectives = {
			{ Kind = "Kill", Mob = "GoblinRaider", Subarea = "MillClearing", Count = 4 },
			{ Kind = "Collect", Mob = "GoblinRaider", Subarea = "MillClearing", Chance = 1, Count = 1 },
		},
		Xp = 200,
		Gold = 25,
	}),
	quest({
		Id = "TheRoadWarden",
		Kind = "Story",
		Subarea = "MillClearing",
		Giver = "MillerHilda",
		-- El collar se lleva a la Exploradora Nara, en el Bosque Profundo.
		TurnIn = "ScoutNara",
		MinLevel = 4,
		Requires = "SmokeAtTheMill",
		Objectives = {
			{ Kind = "Collect", Mob = "ClearingOgre", Subarea = "MillClearing", Chance = 1, Count = 1 },
		},
		Xp = 800,
		Gold = 60,
	}),

	-- Historia del Bosque Profundo y las Ruinas (Nara y Tobías) -------------
	quest({
		Id = "BlackRoots",
		Kind = "Story",
		Subarea = "TempleRuins",
		Giver = "ScoutNara",
		TurnIn = "HermitTobias",
		MinLevel = 7,
		Requires = "TheRoadWarden",
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 3,
				Prop = "Altar",
				-- Los 4 altares de la plataforma del templo.
				Points = {
					Vector3.new(-28, 4, -778),
					Vector3.new(28, 4, -778),
					Vector3.new(-28, 4, -815),
					Vector3.new(28, 4, -815),
				},
			},
		},
		Xp = 1500,
		Gold = 100,
	}),
	quest({
		Id = "BlackrootGate",
		Kind = "Story",
		Subarea = "TempleRuins",
		Giver = "HermitTobias",
		TurnIn = "HermitTobias",
		MinLevel = 8,
		Requires = "BlackRoots",
		Objectives = {
			{ Kind = "Collect", Mob = "GreyFang", Subarea = "DeepForest", Chance = 1, Count = 1 },
			{ Kind = "Collect", Mob = "GoblinForeman", Subarea = "TempleRuins", Chance = 1, Count = 3 },
		},
		Xp = 2000,
		Gold = 150,
	}),

	-- Encargos del tablón del Claro del Molino ------------------------------
	quest({
		Id = "WolvesInTheFields",
		Kind = "Task",
		Subarea = "MillClearing",
		MinLevel = 1,
		Objectives = { { Kind = "Kill", Mob = "GreyWolf", Subarea = "MillClearing", Count = 6 } },
		Xp = 150,
		Gold = 15,
	}),
	quest({
		Id = "StolenGrain",
		Kind = "Task",
		Subarea = "MillClearing",
		MinLevel = 1,
		Objectives = {
			{ Kind = "Collect", Mob = "GoblinRaider", Subarea = "MillClearing", Chance = 0.6, Count = 5 },
		},
		Xp = 150,
		Gold = 15,
	}),
	quest({
		Id = "TheFlourCart",
		Kind = "Task",
		Subarea = "MillClearing",
		MinLevel = 2,
		Objectives = {
			{
				Kind = "Escort",
				Count = 1,
				-- En la caja gris: de los campos (junto a los lobos) por el
				-- centro del Claro hasta la puerta, frente al molino.
				Route = {
					Vector3.new(-8, 0, -150),
					Vector3.new(0, 0, -135),
					Vector3.new(0, 0, -100),
					Vector3.new(0, 0, -70),
					Vector3.new(0, 0, -40),
				},
				Ambushes = {
					[3] = { Mob = "GoblinRaider", Level = 2, Count = 2 },
					[4] = { Mob = "GoblinRaider", Level = 3, Count = 2 },
				},
			},
		},
		Xp = 150,
		Gold = 15,
	}),
	quest({
		Id = "Scarecrows",
		Kind = "Task",
		Subarea = "MillClearing",
		MinLevel = 1,
		Objectives = {
			{
				Kind = "Altar",
				Count = 3,
				Channel = 3,
				-- Faroles en los campos, lejos de los campamentos.
				Points = {
					Vector3.new(-62, 0, -130),
					Vector3.new(-58, 0, -200),
					Vector3.new(55, 0, -200),
				},
			},
		},
		Xp = 150,
		Gold = 15,
	}),

	-- Encargos del tablón del Bosque Profundo -------------------------------
	quest({
		Id = "Antidote",
		Kind = "Task",
		Subarea = "DeepForest",
		MinLevel = 4,
		Objectives = {
			{ Kind = "Collect", Mob = "VenomSpider", Subarea = "DeepForest", Chance = 0.6, Count = 6 },
		},
		Xp = 650,
		Gold = 25,
	}),
	quest({
		Id = "WebbedPath",
		Kind = "Task",
		Subarea = "DeepForest",
		MinLevel = 4,
		Objectives = { { Kind = "Kill", Mob = "VenomSpider", Subarea = "DeepForest", Count = 10 } },
		Xp = 650,
		Gold = 25,
	}),
	quest({
		Id = "PathOfLight",
		Kind = "Task",
		Subarea = "DeepForest",
		MinLevel = 5,
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 3,
				-- Faroles de luciérnagas a lo largo del bosque, lejos de los nidos.
				Points = {
					Vector3.new(60, 0, -290),
					Vector3.new(-62, 0, -350),
					Vector3.new(62, 0, -470),
					Vector3.new(0, 0, -522),
				},
			},
		},
		Xp = 650,
		Gold = 25,
	}),
	quest({
		Id = "LostScout",
		Kind = "Task",
		Subarea = "DeepForest",
		MinLevel = 5,
		Objectives = {
			{
				Kind = "Escort",
				Count = 1,
				-- El explorador herido va en una carretilla desde detrás de las
				-- telarañas hasta la fogata del claro de las luciérnagas.
				Route = {
					Vector3.new(52, 0, -368),
					Vector3.new(20, 0, -372),
					Vector3.new(-6, 0, -350),
					Vector3.new(-24, 0, -322),
					Vector3.new(-34, 0, -308),
				},
				Ambushes = {
					[2] = { Mob = "VenomSpider", Level = 5, Count = 2 },
					[3] = { Mob = "GreyWolf", Level = 6, Count = 2 },
				},
			},
		},
		Xp = 650,
		Gold = 25,
	}),

	-- Encargos del tablón de las Ruinas del Templo Verde --------------------
	quest({
		Id = "WalkingStone",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = { { Kind = "Kill", Mob = "MossGuardian", Subarea = "TempleRuins", Count = 6 } },
		Xp = 1000,
		Gold = 40,
	}),
	quest({
		Id = "GoblinTotems",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = {
			{ Kind = "Collect", Mob = "GoblinShaman", Subarea = "TempleRuins", Chance = 0.6, Count = 5 },
		},
		Xp = 1000,
		Gold = 40,
	}),
	quest({
		Id = "PurifyRoots",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 5,
				Prop = "Root",
				Wake = { Mob = "MossGuardian", Level = 9, Count = 2 },
				-- Raíces negras entre los campamentos, contra los muros.
				Points = {
					Vector3.new(-62, 0, -652),
					Vector3.new(62, 0, -612),
					Vector3.new(62, 0, -722),
					Vector3.new(-62, 0, -690),
				},
			},
		},
		Xp = 1000,
		Gold = 40,
	}),
	quest({
		Id = "Foremen",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = { { Kind = "Kill", Mob = "GoblinForeman", Subarea = "TempleRuins", Count = 3 } },
		Xp = 1000,
		Gold = 40,
	}),

	-- Historia de las Arenas Rojas (fichas/zonas/arenas-rojas.md, "Misión de historia") --
	quest({
		Id = "ThirstAtTheOasis",
		Kind = "Story",
		Subarea = "SaltOasis",
		Giver = "MerchantIdris",
		TurnIn = "MerchantIdris",
		MinLevel = 10,
		Objectives = {
			{ Kind = "Kill", Mob = "Bandit", Subarea = "SaltOasis", Count = 6 },
			{ Kind = "Collect", Mob = "Bandit", Subarea = "SaltOasis", Chance = 1, Count = 1 },
		},
		Xp = 3500,
		Gold = 150,
	}),
	quest({
		Id = "TheRoadCloser",
		Kind = "Story",
		Subarea = "SaltOasis",
		Giver = "MerchantIdris",
		-- El sello de Rashid se lleva a la guía Safia, en el Mar de Dunas.
		TurnIn = "GuideSafia",
		MinLevel = 14,
		Requires = "ThirstAtTheOasis",
		Objectives = {
			{ Kind = "Collect", Mob = "BanditChief", Subarea = "SaltOasis", Chance = 1, Count = 1 },
		},
		Xp = 5500,
		Gold = 200,
	}),
	quest({
		Id = "CityUnderTheSand",
		Kind = "Story",
		Subarea = "BuriedCity",
		Giver = "GuideSafia",
		TurnIn = "ArchaeologistNeith",
		MinLevel = 16,
		Requires = "TheRoadCloser",
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 3,
				Prop = "Altar",
				-- Los 4 obeliscos de la avenida de la Ciudad Enterrada.
				Points = {
					Vector3.new(355, 0, -790),
					Vector3.new(445, 0, -790),
					Vector3.new(355, 0, -940),
					Vector3.new(445, 0, -940),
				},
			},
		},
		Xp = 7500,
		Gold = 250,
	}),
	quest({
		Id = "KeyOfAnkhamon",
		Kind = "Story",
		Subarea = "BuriedCity",
		Giver = "ArchaeologistNeith",
		TurnIn = "ArchaeologistNeith",
		MinLevel = 17,
		Requires = "CityUnderTheSand",
		Objectives = {
			{ Kind = "Collect", Mob = "ScorpionKing", Subarea = "DuneSea", Chance = 1, Count = 1 },
			{ Kind = "Collect", Mob = "Centurion", Subarea = "BuriedCity", Chance = 1, Count = 3 },
		},
		Xp = 9000,
		Gold = 300,
	}),

	-- Encargos del tablón del Oasis de Sal ----------------------------------
	quest({
		Id = "ScorpionsAtTheWell",
		Kind = "Task",
		Subarea = "SaltOasis",
		MinLevel = 10,
		Objectives = { { Kind = "Kill", Mob = "Scorpion", Subarea = "SaltOasis", Count = 8 } },
		Xp = 3000,
		Gold = 60,
	}),
	quest({
		Id = "StolenWater",
		Kind = "Task",
		Subarea = "SaltOasis",
		MinLevel = 10,
		Objectives = {
			{ Kind = "Collect", Mob = "Bandit", Subarea = "SaltOasis", Chance = 0.6, Count = 6 },
		},
		Xp = 3000,
		Gold = 60,
	}),
	quest({
		Id = "SaltCaravan",
		Kind = "Task",
		Subarea = "SaltOasis",
		MinLevel = 11,
		Objectives = {
			{
				Kind = "Escort",
				Count = 1,
				-- El camello de Idris, del pozo al mojón del Mar de Dunas.
				Route = {
					Vector3.new(400, 0, -105),
					Vector3.new(400, 0, -160),
					Vector3.new(400, 0, -215),
					Vector3.new(400, 0, -270),
					Vector3.new(400, 0, -322),
				},
				Ambushes = {
					[3] = { Mob = "Bandit", Level = 12, Count = 2 },
					[4] = { Mob = "Bandit", Level = 13, Count = 3 },
				},
			},
		},
		Xp = 3000,
		Gold = 60,
	}),
	quest({
		Id = "SignalSmoke",
		Kind = "Task",
		Subarea = "SaltOasis",
		MinLevel = 10,
		Objectives = {
			{
				Kind = "Altar",
				Count = 3,
				Channel = 3,
				-- Braseros de señal en el Oasis, lejos de los campamentos.
				Points = {
					Vector3.new(335, 0, -88),
					Vector3.new(468, 0, -118),
					Vector3.new(400, 0, -290),
				},
			},
		},
		Xp = 3000,
		Gold = 60,
	}),

	-- Encargos del tablón del Mar de Dunas ----------------------------------
	quest({
		Id = "StormAntidote",
		Kind = "Task",
		Subarea = "DuneSea",
		MinLevel = 14,
		Objectives = {
			{ Kind = "Collect", Mob = "Scorpion", Subarea = "DuneSea", Chance = 0.6, Count = 6 },
		},
		Xp = 4500,
		Gold = 90,
	}),
	quest({
		Id = "CrossbowsInTheDunes",
		Kind = "Task",
		Subarea = "DuneSea",
		MinLevel = 14,
		Objectives = { { Kind = "Kill", Mob = "BanditArcher", Subarea = "DuneSea", Count = 10 } },
		Xp = 4500,
		Gold = 90,
	}),
	quest({
		Id = "RouteBeacons",
		Kind = "Task",
		Subarea = "DuneSea",
		MinLevel = 14,
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 3,
				-- Balizas a lo largo de la ruta, tras las dunas.
				Points = {
					Vector3.new(335, 0, -405),
					Vector3.new(468, 0, -430),
					Vector3.new(335, 0, -570),
					Vector3.new(468, 0, -565),
				},
			},
		},
		Xp = 4500,
		Gold = 90,
	}),
	quest({
		Id = "LostCamelDriver",
		Kind = "Task",
		Subarea = "DuneSea",
		MinLevel = 15,
		Objectives = {
			{
				Kind = "Escort",
				Count = 1,
				-- El camellero herido, de un mojón al sur hasta la fogata del oasis chico.
				Route = {
					Vector3.new(360, 0, -500),
					Vector3.new(372, 0, -460),
					Vector3.new(385, 0, -425),
					Vector3.new(392, 0, -392),
					Vector3.new(397, 0, -372),
				},
				Ambushes = {
					[2] = { Mob = "Bandit", Level = 15, Count = 2 },
					[3] = { Mob = "Scorpion", Level = 15, Count = 2 },
				},
			},
		},
		Xp = 4500,
		Gold = 90,
	}),

	-- Encargos del tablón de la Ciudad Enterrada ----------------------------
	quest({
		Id = "RestlessWraps",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = { { Kind = "Kill", Mob = "Mummy", Subarea = "BuriedCity", Count = 8 } },
		Xp = 4500,
		Gold = 120,
	}),
	quest({
		Id = "AnkhAmulets",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = {
			{ Kind = "Collect", Mob = "MummyPriest", Subarea = "BuriedCity", Chance = 0.6, Count = 5 },
		},
		Xp = 4500,
		Gold = 120,
	}),
	quest({
		Id = "BreakSeals",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = {
			{
				Kind = "Altar",
				Count = 4,
				Channel = 5,
				Prop = "Seal",
				Wake = { Mob = "SandGuard", Level = 19, Count = 2 },
				-- Sellos de arena en los barrios hundidos, contra los muros.
				Points = {
					Vector3.new(318, 0, -830),
					Vector3.new(482, 0, -850),
					Vector3.new(318, 0, -975),
					Vector3.new(482, 0, -1000),
				},
			},
		},
		Xp = 4500,
		Gold = 120,
	}),
	quest({
		Id = "Centurions",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = { { Kind = "Kill", Mob = "Centurion", Subarea = "BuriedCity", Count = 3 } },
		Xp = 4500,
		Gold = 120,
	}),
} :: { QuestDef }

Quests.ById = {} :: { [string]: QuestDef }
for _, def in Quests.List do
	assert(Quests.ById[def.Id] == nil, `Encargo repetido: {def.Id}`)
	assert(World.Subareas[def.Subarea], `{def.Id}: subárea desconocida {def.Subarea}`)
	if def.Kind == "Story" then
		assert(def.Giver and def.TurnIn, `{def.Id}: una historia necesita Giver y TurnIn`)
	end
	for i, objective in def.Objectives do
		if objective.Kind == "Altar" then
			assert(objective.Points and #objective.Points >= objective.Count, `{def.Id}: faltan puntos en {i}`)
		end
	end
	Quests.ById[def.Id] = def
end

function Quests.NewState(): State
	return { Active = {}, Done = {} }
end

-- Estado del encargo para un jugador de `level`.
function Quests.StatusOf(def: QuestDef, state: State, level: number): Status
	if state.Done[def.Id] then
		return "Done"
	end
	local progress = state.Active[def.Id]
	if progress then
		return if progress.Step > #def.Objectives then "Ready" else "Active"
	end
	if level < def.MinLevel or (def.Requires and not state.Done[def.Requires]) then
		return "Locked"
	end
	return "Available"
end

-- Objetivo en curso (nil si ya está para entregar o no está aceptado).
function Quests.Current(def: QuestDef, state: State): (ObjectiveDef?, Progress?)
	local progress = state.Active[def.Id]
	if not progress then
		return nil, nil
	end
	return def.Objectives[progress.Step], progress
end

-- Acepta el encargo si está disponible. Devuelve si lo aceptó.
function Quests.Accept(state: State, id: string, level: number): boolean
	local def = Quests.ById[id]
	if not def or Quests.StatusOf(def, state, level) ~= "Available" then
		return false
	end
	state.Active[id] = { Step = 1, Count = 0 }
	return true
end

-- Entrega el encargo si está terminado. Devuelve su definición (para dar la
-- recompensa) o nil.
function Quests.TurnIn(state: State, id: string): QuestDef?
	local def = Quests.ById[id]
	local progress = state.Active[id]
	if not def or not progress or progress.Step <= #def.Objectives then
		return nil
	end
	state.Active[id] = nil
	state.Done[id] = true
	return def
end

-- Suma `amount` al objetivo en curso y pasa al siguiente al completarlo.
local function advance(def: QuestDef, progress: Progress, amount: number)
	local objective = def.Objectives[progress.Step]
	progress.Count = math.min(objective.Count, progress.Count + amount)
	if progress.Count >= objective.Count then
		progress.Step += 1
		progress.Count = 0
		progress.Marks = nil
	end
end

-- Murió un mob al que el jugador le pegó. `roll` da un número de 0 a 1 para
-- los sorteos de Collect. Devuelve los Id de los encargos que avanzaron.
function Quests.OnKill(state: State, mobId: string, subarea: string?, roll: () -> number): { string }
	local changed = {}
	for id, progress in state.Active do
		local def = Quests.ById[id]
		local objective = def and def.Objectives[progress.Step]
		if
			objective
			and objective.Mob == mobId
			and (objective.Subarea == nil or objective.Subarea == subarea)
			and (objective.Kind == "Kill" or (objective.Kind == "Collect" and roll() < (objective.Chance or 1)))
		then
			advance(def, progress, 1)
			table.insert(changed, id)
		end
	end
	table.sort(changed)
	return changed
end

-- Activó el punto `point` de un altar del encargo. Devuelve si contó.
function Quests.MarkAltar(state: State, id: string, point: number): boolean
	local def = Quests.ById[id]
	if not def then
		return false
	end
	local objective, progress = Quests.Current(def, state)
	if not objective or not progress or objective.Kind ~= "Altar" then
		return false
	end
	local points = objective.Points :: { Vector3 }
	local key = tostring(point)
	if point < 1 or point > #points or (progress.Marks and progress.Marks[key]) then
		return false
	end
	progress.Marks = progress.Marks or {}
	(progress.Marks :: { [string]: boolean })[key] = true
	advance(def, progress, 1)
	return true
end

-- La carreta llegó al final de la escolta. Devuelve si contó.
function Quests.CompleteEscort(state: State, id: string): boolean
	local def = Quests.ById[id]
	if not def then
		return false
	end
	local objective, progress = Quests.Current(def, state)
	if not objective or not progress or objective.Kind ~= "Escort" then
		return false
	end
	advance(def, progress, objective.Count)
	return true
end

-- Encargos del tablón de una subárea, en el orden de la lista.
function Quests.ForBoard(subarea: string): { QuestDef }
	local list = {}
	for _, def in Quests.List do
		if def.Kind == "Task" and def.Subarea == subarea then
			table.insert(list, def)
		end
	end
	return list
end

-- Historias que da o recibe un NPC.
function Quests.ForNpc(npcId: string): { QuestDef }
	local list = {}
	for _, def in Quests.List do
		if def.Giver == npcId or def.TurnIn == npcId then
			table.insert(list, def)
		end
	end
	return list
end

-- Lo que el NPC o el tablón tiene para el jugador, con prioridad para lo que
-- se entrega ("Ready"), después lo nuevo ("Available") y por último lo que se
-- está haciendo ("Active"). `isGiver` dice si quien mira lo da (cuenta lo
-- nuevo y lo que se hace) e `isTurnIn`, si lo recibe (cuenta lo terminado).
function Quests.Pending(
	list: { QuestDef },
	state: State,
	level: number,
	isGiver: (QuestDef) -> boolean,
	isTurnIn: (QuestDef) -> boolean
): (QuestDef?, Status?)
	local best: QuestDef?, bestStatus: Status? = nil, nil
	local rank = { Ready = 3, Available = 2, Active = 1 }
	for _, def in list do
		local status = Quests.StatusOf(def, state, level)
		local counts = (status == "Ready" and isTurnIn(def))
			or (status == "Available" and isGiver(def))
			or (status == "Active" and isGiver(def))
		if counts and (not bestStatus or rank[status] > rank[bestStatus]) then
			best, bestStatus = def, status
		end
	end
	return best, bestStatus
end

-- Lo pendiente con un NPC (historias).
function Quests.PendingForNpc(npcId: string, state: State, level: number): (QuestDef?, Status?)
	return Quests.Pending(Quests.ForNpc(npcId), state, level, function(def)
		return def.Giver == npcId
	end, function(def)
		return def.TurnIn == npcId
	end)
end

-- Lo pendiente en un tablón (encargos).
function Quests.PendingForBoard(subarea: string, state: State, level: number): (QuestDef?, Status?)
	local always = function()
		return true
	end
	return Quests.Pending(Quests.ForBoard(subarea), state, level, always, always)
end

-- Marcador sobre la cabeza o el tablón: "Ready" ("?") o "Available" ("!").
function Quests.MarkerOf(status: Status?): ("Available" | "Ready")?
	if status == "Ready" or status == "Available" then
		return status
	end
	return nil
end

-- Revisa un estado que viene del perfil: descarta encargos que ya no existen
-- y pasos fuera de rango (si se quitó un objetivo).
function Quests.Clean(state: State)
	for id, progress in state.Active do
		local def = Quests.ById[id]
		if not def then
			state.Active[id] = nil
		elseif progress.Step < 1 or progress.Step > #def.Objectives + 1 then
			progress.Step = math.clamp(progress.Step, 1, #def.Objectives + 1)
			progress.Count = 0
			progress.Marks = nil
		end
	end
end

return Quests
