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
-- La XP (`XpShare`: parte de la XP de la banda de su nivel, Quests.XpOf) y
-- el oro se dan al entregar. Lo hecho queda en el perfil (State).
--
-- Textos en Eternia.csv: Quest.<Id> (nombre), Quest.<Id>.Offer (al ofrecerlo),
-- Quest.<Id>.Active (mientras se hace), Quest.<Id>.Done (al entregarlo) y
-- Quest.<Id>.Goal<n> (cada objetivo, con {done} y {total}).
--
-- Este módulo no usa servicios: el servidor (QuestService) y el cliente
-- (QuestController, NpcController) llaman a las mismas reglas.

local Progression = require(script.Parent.Progression)
local World = require(script.Parent.World)

-- Punto del plano del Bosque Sombrío (World.Shadowwood.At).
local sw = World.Shadowwood.At
-- Punto del plano de las Arenas Rojas (World.RedSands.At).
local rs = World.RedSands.At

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
	XpShare: number, -- parte de la XP de la banda de MinLevel (Quests.XpOf)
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
	-- La primera: cierra el tutorial (Data/Tutorial, `Quest`) y, con la XP
	-- del tutorial y la de los lobos, sube al nivel 2.
	quest({
		Id = "WolvesAtTheMill",
		Kind = "Story",
		Subarea = "MillClearing",
		Giver = "MillerHilda",
		TurnIn = "MillerHilda",
		MinLevel = 1,
		Objectives = { { Kind = "Kill", Mob = "GreyWolf", Subarea = "MillClearing", Count = 3 } },
		XpShare = 0.016,
		Gold = 10,
	}),
	quest({
		Id = "SmokeAtTheMill",
		Kind = "Story",
		Subarea = "MillClearing",
		Giver = "MillerHilda",
		TurnIn = "MillerHilda",
		MinLevel = 2,
		Requires = "WolvesAtTheMill",
		Objectives = {
			{ Kind = "Kill", Mob = "GoblinRaider", Subarea = "MillClearing", Count = 4 },
			{ Kind = "Collect", Mob = "GoblinRaider", Subarea = "MillClearing", Chance = 1, Count = 1 },
		},
		XpShare = 0.015,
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
		XpShare = 0.03,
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
				-- Los 4 altares en la cima de la Colina del Templo Verde.
				Points = { sw(165, -225), sw(200, -222), sw(164, -252), sw(198, -254) },
			},
		},
		XpShare = 0.05,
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
		XpShare = 0.065,
		Gold = 150,
	}),

	-- Encargos del tablón del Claro del Molino ------------------------------
	quest({
		Id = "WolvesInTheFields",
		Kind = "Task",
		Subarea = "MillClearing",
		MinLevel = 1,
		Objectives = { { Kind = "Kill", Mob = "GreyWolf", Subarea = "MillClearing", Count = 6 } },
		XpShare = 0.009,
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
		XpShare = 0.009,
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
				-- De la granja del este, por los campos de trigo, hasta la
				-- fogata del pueblo (donde está el portal).
				Route = { sw(205, 140), sw(165, 108), sw(122, 82), sw(78, 62), sw(18, 56) },
				Ambushes = {
					[3] = { Mob = "GoblinRaider", Level = 2, Count = 2 },
					[4] = { Mob = "GoblinRaider", Level = 3, Count = 2 },
				},
			},
		},
		XpShare = 0.009,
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
				-- Faroles en los campos, lejos de los campamentos goblin.
				Points = { sw(95, 85), sw(70, 190), sw(215, 15) },
			},
		},
		XpShare = 0.009,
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
		XpShare = 0.023,
		Gold = 25,
	}),
	quest({
		Id = "WebbedPath",
		Kind = "Task",
		Subarea = "DeepForest",
		MinLevel = 4,
		Objectives = { { Kind = "Kill", Mob = "VenomSpider", Subarea = "DeepForest", Count = 10 } },
		XpShare = 0.023,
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
				-- Faroles de luciérnagas por el bosque, lejos de los nidos.
				Points = { sw(-100, -40), sw(-282, 20), sw(-205, -165), sw(-40, -240) },
			},
		},
		XpShare = 0.023,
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
				-- El explorador herido va en una carretilla desde el extremo oeste
				-- del bosque hasta la fogata del claro de las luciérnagas, al sur
				-- de las telarañas: a más de 45 studs de sus arañas, que si no
				-- se sumaban a la emboscada.
				Route = { sw(-285, 45), sw(-255, 42), sw(-225, 38), sw(-192, 30), sw(-158, 22) },
				Ambushes = {
					[2] = { Mob = "VenomSpider", Level = 5, Count = 2 },
					[3] = { Mob = "GreyWolf", Level = 6, Count = 2 },
				},
			},
		},
		XpShare = 0.023,
		Gold = 25,
	}),

	-- Encargos del tablón de las Ruinas del Templo Verde --------------------
	quest({
		Id = "WalkingStone",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = { { Kind = "Kill", Mob = "MossGuardian", Subarea = "TempleRuins", Count = 6 } },
		XpShare = 0.028,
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
		XpShare = 0.028,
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
				-- Raíces negras al pie de la colina, entre los campamentos (lejos de
				-- los capataces).
				Points = { sw(60, -110), sw(230, -100), sw(295, -212), sw(60, -212) },
			},
		},
		XpShare = 0.028,
		Gold = 40,
	}),
	quest({
		Id = "Foremen",
		Kind = "Task",
		Subarea = "TempleRuins",
		MinLevel = 8,
		Objectives = { { Kind = "Kill", Mob = "GoblinForeman", Subarea = "TempleRuins", Count = 3 } },
		XpShare = 0.028,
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
		XpShare = 0.025,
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
		XpShare = 0.035,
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
				-- Los 4 obeliscos de la avenida de la Ciudad Enterrada, 2 antes y 2
				-- después de la plaza del obelisco gigante, fuera del alcance de
				-- los barrios.
				Points = { rs(195, -225), rs(265, -225), rs(200, -278), rs(255, -295) },
			},
		},
		XpShare = 0.045,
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
		XpShare = 0.055,
		Gold = 300,
	}),

	-- Encargos del tablón del Oasis de Sal ----------------------------------
	quest({
		Id = "ScorpionsAtTheWell",
		Kind = "Task",
		Subarea = "SaltOasis",
		MinLevel = 10,
		Objectives = { { Kind = "Kill", Mob = "Scorpion", Subarea = "SaltOasis", Count = 8 } },
		XpShare = 0.016,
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
		XpShare = 0.016,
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
				-- El camello de Idris, del pozo al mojón del borde del Mar de Dunas
				-- por el camino del oeste.
				Route = { rs(-30, 45), rs(-75, 55), rs(-115, 62), rs(-150, 55), rs(-178, 42) },
				Ambushes = {
					[3] = { Mob = "Bandit", Level = 12, Count = 2 },
					[4] = { Mob = "Bandit", Level = 13, Count = 3 },
				},
			},
		},
		XpShare = 0.016,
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
				Points = { rs(60, 140), rs(120, -20), rs(-200, 150) },
			},
		},
		XpShare = 0.016,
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
		XpShare = 0.024,
		Gold = 90,
	}),
	quest({
		Id = "CrossbowsInTheDunes",
		Kind = "Task",
		Subarea = "DuneSea",
		MinLevel = 14,
		Objectives = { { Kind = "Kill", Mob = "BanditArcher", Subarea = "DuneSea", Count = 10 } },
		XpShare = 0.024,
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
				-- Balizas de la ruta de caravanas: dos en las dunas, una en el
				-- rellano de la meseta y otra en su cima, junto a donde llega el
				-- camino (fuera del alcance del Escorpión Rey, en su nido).
				Points = { rs(-355, 45), rs(-20, -150), rs(-228, -128), rs(-228, -232) },
			},
		},
		XpShare = 0.024,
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
				-- El camellero herido, de un mojón al pie de la meseta hasta la
				-- fogata del oasis chico.
				Route = { rs(-330, -80), rs(-320, -45), rs(-290, -25), rs(-250, 0), rs(-212, -22) },
				Ambushes = {
					[2] = { Mob = "Bandit", Level = 15, Count = 2 },
					[3] = { Mob = "Scorpion", Level = 15, Count = 2 },
				},
			},
		},
		XpShare = 0.024,
		Gold = 90,
	}),

	-- Encargos del tablón de la Ciudad Enterrada ----------------------------
	quest({
		Id = "RestlessWraps",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = { { Kind = "Kill", Mob = "Mummy", Subarea = "BuriedCity", Count = 8 } },
		XpShare = 0.02,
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
		XpShare = 0.02,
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
				Points = { rs(135, -295), rs(330, -222), rs(300, -328), rs(160, -312) },
			},
		},
		XpShare = 0.02,
		Gold = 120,
	}),
	quest({
		Id = "Centurions",
		Kind = "Task",
		Subarea = "BuriedCity",
		MinLevel = 18,
		Objectives = { { Kind = "Kill", Mob = "Centurion", Subarea = "BuriedCity", Count = 3 } },
		XpShare = 0.02,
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

-- XP que da al entregarlo.
function Quests.XpOf(def: QuestDef): number
	return Progression.ShareXp(def.XpShare, def.MinLevel)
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
