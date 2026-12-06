--!strict
-- Tutorial de la primera sesión (PLAN.md, "Primera sesión (tutorial)"; ficha de
-- la Capitana Mara): el jugador llega en el barco de Mara, elige clase, se
-- mueve, pelea con 3 goblins de abordaje (ataque básico, esquivar, una
-- activa y la definitiva) y, ya en el muelle, Mara lo lleva por la ciudad
-- (herrero, tablón de mazmorras) hasta el portal del Bosque Sombrío. Al otro
-- lado termina con la primera misión del Claro del Molino: aceptarla de Hilda
-- (se explica el "!"), matar los lobos y entregarla (se explica el "?"); con la
-- XP del tutorial, la de los lobos y la de la misión sube al nivel 2. Se puede
-- saltar en cualquier momento; el barco y la ciudad duran menos de 3 minutos.
--
-- Este módulo tiene las reglas puras (qué paso sigue con cada cosa que hace el
-- jugador y cuántos goblins tiene que haber vivos) y el plano del barco y del
-- recorrido. TutorialService las aplica en el servidor y TutorialController
-- las muestra (panel de Mara, objetivo, selector de clase y la guía).
-- Textos: Tutorial.<Paso>, las líneas de Mara en Npc.CaptainMara.<Key> y las
-- de Hilda en Npc.MillerHilda.<Key>.

local Progression = require(script.Parent.Progression)
local World = require(script.Parent.World)

export type Step =
	"Class"
	| "Move"
	| "Attack"
	| "Dodge"
	| "Abilities"
	| "Smith"
	| "Board"
	| "Portal"
	| "Travel"
	| "Accept"
	| "Hunt"
	| "TurnIn"
	| "Done"

-- Lo que el servidor ve hacer al jugador durante el tutorial.
export type Event =
	{ Kind: "ChooseClass" }
	| { Kind: "Moved", Distance: number } -- studs en horizontal desde donde empezó el paso
	| { Kind: "Kill" } -- murió uno de sus goblins
	| { Kind: "Dodge" }
	| { Kind: "Active" } -- usó una activa (no la definitiva)
	| { Kind: "Ultimate" }
	| { Kind: "Arrive", Stop: Step } -- llegó a la parada del recorrido
	| { Kind: "Zone", Zone: string } -- está en esa zona (atributo "Zone")
	| { Kind: "Quest", Status: string } -- estado de la primera misión (Quests.StatusOf)

export type Progress = {
	Step: Step,
	Kills: number,
	UsedActive: boolean,
	UsedUltimate: boolean,
}

-- Parada del recorrido por la ciudad: adónde tiene que llegar el jugador, el
-- camino de Mara (puntos sobre el suelo, el último es donde se queda) y lo que
-- dice al llegar.
export type StopDef = { Step: Step, Position: Vector3, Path: { Vector3 }, Line: string }

local Tutorial = {}

Tutorial.Steps = {
	"Class",
	"Move",
	"Attack",
	"Dodge",
	"Abilities",
	"Smith",
	"Board",
	"Portal",
	"Travel",
	"Accept",
	"Hunt",
	"TurnIn",
	"Done",
} :: { Step }
-- Pasos que se hacen en el barco, y los de la primera misión, en el Bosque
-- (el resto, en la ciudad).
Tutorial.OnShip = { Class = true, Move = true, Attack = true, Dodge = true, Abilities = true } :: { [Step]: boolean }
Tutorial.InClearing = { Accept = true, Hunt = true, TurnIn = true } :: { [Step]: boolean }

-- Atributo "Zone" del jugador mientras está en el barco (se pelea como en una zona).
Tutorial.Zone = "Tutorial"
-- XP al cruzar el portal (barco y ciudad hechos): parte de la XP de la banda
-- del 1 al 10 (fichas/zonas/bosque-sombrio.md, "XP del 1 al 10"). Saltarlo
-- antes no da nada. Con los lobos y la misión alcanza para el nivel 2.
Tutorial.XpShare = 0.012
Tutorial.XP = Progression.ShareXp(Tutorial.XpShare, 1)
-- La primera misión, la zona donde se hace y la NPC que la da.
Tutorial.Quest = "WolvesAtTheMill"
Tutorial.QuestZone = "Shadowwood"
Tutorial.QuestNpc = "MillerHilda"
Tutorial.MaxSeconds = 180 -- duración objetivo (se mide en las pruebas, no corta nada)
Tutorial.MoveDistance = 10
Tutorial.Goblins = 3
Tutorial.Mob = "DeckGoblin"
-- Pasos en los que se pelea: el cliente marca con la flecha al enemigo más
-- cercano (en el barco) y dibuja el círculo rojo de detección de los hostiles.
Tutorial.Fights = { Attack = true, Dodge = true, Abilities = true, Hunt = true } :: { [Step]: boolean }
Tutorial.MobLevel = 1
-- Distancia (horizontal) a una parada para contar como llegado.
Tutorial.ArriveRadius = 12
-- Segundos entre el último goblin y el muelle (Mara dice "Nada mal").
Tutorial.DockDelay = 3

-- Barco de Mara: anclado mar adentro, al sur del muelle de la Ciudadela, con la
-- proa hacia la ciudad (-Z). La cubierta está a la altura del suelo (y = 0)
-- para que los goblins aparezcan sobre ella como en cualquier subárea.
local SHIP = Vector3.new(0, 0, 545)
Tutorial.Ship = {
	Center = SHIP,
	Width = 26, -- en X
	Length = 70, -- en Z
	Spawn = SHIP + Vector3.new(0, 0, 24), -- popa, mirando a la proa
	Mara = SHIP + Vector3.new(7, 0, 16),
	-- Los goblins esperan en la punta del barco más lejos del jugador (la proa al
	-- empezar), para que vaya él a buscarlos: el primero de cada lista es el del
	-- paso de atacar.
	MobSpawns = {
		-- A un costado de la línea del centro: desde la otra punta, el mástil los tapaba.
		Bow = { SHIP + Vector3.new(-5, 0, -24), SHIP + Vector3.new(5, 0, -25), SHIP + Vector3.new(0, 0, -29) },
		Stern = { SHIP + Vector3.new(-5, 0, 27), SHIP + Vector3.new(5, 0, 28), SHIP + Vector3.new(0, 0, 31) },
	},
	-- Si el jugador se aleja más que esto del centro (cayó al mar), vuelve a la popa.
	Bounds = 45,
}

-- Llegada al muelle de la Ciudadela, mirando a la escalinata.
local city = World.CityDef
Tutorial.DockArrival = city.Dock + Vector3.new(0, 0, 8)

local function placeAt(placeId: string): Vector3
	for _, placeDef in city.Places do
		if placeDef.Id == placeId then
			return placeDef.Position
		end
	end
	error(`Lugar de la ciudad sin definir: {placeId}`)
end

-- Delante de un lugar, del lado de la plaza.
local function inFront(position: Vector3, distance: number): Vector3
	local toCenter = (city.Center - position) * Vector3.new(1, 0, 1)
	return position + toCenter.Unit * distance
end

local portal = city.Portals[1]
assert(portal.Zone == "Shadowwood", "El primer portal de la ciudad tiene que ser el del Bosque Sombrío")
local portalFront = portal.Position + (city.PortalPlaza - portal.Position).Unit * 9
local smith = inFront(placeAt("Blacksmith"), 10)
local board = inFront(placeAt("DungeonBoard"), 8)
local stairsTop = Vector3.new(city.Dock.X, 0, city.Center.Z + city.Radius - 3)

-- Mara se queda a un costado de cada parada, para no tapar el lugar.
Tutorial.Stops = {
	{
		Step = "Smith",
		Position = smith,
		Path = {
			city.Dock + Vector3.new(0, 0, -2),
			stairsTop,
			city.Center + Vector3.new(30, 0, 30),
			smith + Vector3.new(-4, 0, 6),
		},
		Line = "Blacksmith",
	},
	{
		Step = "Board",
		Position = board,
		Path = { board + Vector3.new(5, 0, 2) },
		Line = "DungeonBoard",
	},
	{
		Step = "Portal",
		Position = portalFront,
		Path = { board + Vector3.new(-8, 0, -4), portalFront + Vector3.new(5, 0, 3) },
		Line = "Shadowwood",
	},
} :: { StopDef }

-- Objetivo en pantalla de cada paso (Tutorial.<Paso>); los de controles tienen
-- otra versión para pantallas táctiles (Tutorial.<Paso>.Touch).
Tutorial.Objective = {
	Class = "Tutorial.Class",
	Move = "Tutorial.Move",
	Attack = "Tutorial.Attack",
	Dodge = "Tutorial.Dodge",
	Abilities = "Tutorial.Abilities",
	Smith = "Tutorial.Follow",
	Board = "Tutorial.Follow",
	Portal = "Tutorial.Follow",
	Travel = "Tutorial.Travel",
	Accept = "Tutorial.Accept",
	Hunt = "Tutorial.Hunt",
	TurnIn = "Tutorial.TurnIn",
} :: { [Step]: string }
Tutorial.TouchObjective =
	{ Move = true, Attack = true, Dodge = true, Abilities = true, Accept = true, TurnIn = true } :: { [Step]: boolean }
-- Lo que dice Mara al empezar cada paso (Npc.CaptainMara.<Key>); en el
-- recorrido, además, la línea de cada parada al llegar.
Tutorial.MaraLine = {
	Class = "Ship",
	Move = "Weapon",
	Attack = "Boarders",
	Dodge = "DodgeTip",
	Abilities = "AbilitiesTip",
	Smith = "AfterFight",
} :: { [Step]: string }
-- Lo que dice Hilda en los pasos de la primera misión (Npc.MillerHilda.<Key>).
Tutorial.HildaLine = {
	Accept = "TutorialCall",
	Hunt = "TutorialHunt",
	TurnIn = "TutorialBack",
} :: { [Step]: string }

Tutorial.StopOf = {} :: { [Step]: StopDef }
for _, stop in Tutorial.Stops do
	Tutorial.StopOf[stop.Step] = stop
end

local NEXT: { [Step]: Step } = {}
for index = 1, #Tutorial.Steps - 1 do
	NEXT[Tutorial.Steps[index]] = Tutorial.Steps[index + 1]
end

function Tutorial.New(): Progress
	return { Step = "Class", Kills = 0, UsedActive = false, UsedUltimate = false }
end

-- Aplica lo que hizo el jugador. Devuelve true si pasó al paso siguiente.
function Tutorial.Apply(progress: Progress, event: Event): boolean
	local step = progress.Step
	local done = false
	if event.Kind == "Kill" then
		progress.Kills += 1
	end
	if step == "Class" then
		done = event.Kind == "ChooseClass"
	elseif step == "Move" then
		done = event.Kind == "Moved" and event.Distance >= Tutorial.MoveDistance
	elseif step == "Attack" then
		done = event.Kind == "Kill"
	elseif step == "Dodge" then
		done = event.Kind == "Dodge"
	elseif step == "Abilities" then
		if event.Kind == "Active" then
			progress.UsedActive = true
		elseif event.Kind == "Ultimate" then
			progress.UsedUltimate = true
		end
		done = progress.UsedActive and progress.UsedUltimate and progress.Kills >= Tutorial.Goblins
	elseif step == "Travel" then
		done = event.Kind == "Zone" and event.Zone == Tutorial.QuestZone
	elseif step == "Accept" then
		done = event.Kind == "Quest" and event.Status ~= "Available" and event.Status ~= "Locked"
	elseif step == "Hunt" then
		done = event.Kind == "Quest" and (event.Status == "Ready" or event.Status == "Done")
	elseif step == "TurnIn" then
		done = event.Kind == "Quest" and event.Status == "Done"
	elseif event.Kind == "Arrive" then
		done = event.Stop == step
	end
	if done then
		progress.Step = NEXT[step] or step
	end
	return done
end

-- Puntos donde aparecen los goblins nuevos: la punta del barco más lejos de
-- `from` (el jugador), así tiene que ir a buscarlos.
function Tutorial.SpawnsFor(from: Vector3): { Vector3 }
	local spawns = Tutorial.Ship.MobSpawns
	local toBow = ((from - spawns.Bow[1]) * Vector3.new(1, 0, 1)).Magnitude
	local toStern = ((from - spawns.Stern[1]) * Vector3.new(1, 0, 1)).Magnitude
	return if toBow >= toStern then spawns.Bow else spawns.Stern
end

-- Goblins que tiene que haber vivos en este paso: uno para el ataque, otro para
-- esquivar y en las habilidades los que falten para los 3; si los mató antes
-- de usar la activa y la definitiva, sigue habiendo uno para probarlas.
function Tutorial.MobsWanted(progress: Progress): number
	local step = progress.Step
	if step == "Attack" or step == "Dodge" then
		return 1
	elseif step == "Abilities" then
		local missing = math.max(0, Tutorial.Goblins - progress.Kills)
		if not (progress.UsedActive and progress.UsedUltimate) then
			missing = math.max(missing, 1)
		end
		return math.min(missing, 2)
	end
	return 0
end

return Tutorial
