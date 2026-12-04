--!strict
-- NPCs como datos (fichas/npcs/): dónde están, sus colores en caja gris y qué
-- dicen. El cuerpo lo arma ArenaService (etiqueta "Npc", atributo "Npc" con el
-- Id); hablar con ellos es solo del cliente (NpcController): un ProximityPrompt
-- abre el diálogo con el saludo que corresponde, los temas para preguntar y,
-- si tiene, su función (el Maestro Oren: un botón por especialización de la
-- clase, que pide el cambio al servidor como el selector provisorio, y otro que
-- abre la pantalla de habilidades).
--
-- Textos en Eternia.csv: el nombre en Npc.<Id>, cada línea en Npc.<Id>.<Key>,
-- y el botón de un tema en Npc.Topic.<Key>.
--
-- Marcador sobre la cabeza ("Available" = "!", algo nuevo para hacer; "Ready"
-- = "?", algo para entregar): primero el de sus historias (Data/Quests, por
-- `Giver` y `TurnIn`) y si no, el del saludo elegido (Oren al llegar al nivel
-- 10 sin especialización).
--
-- Funciones (`Action`): "Finder" (Sela, buscador de grupo), "Specs" (Oren), "Salvage" (Bruno desmonta) y "Sell"
-- (Lía compra). Las dos últimas pagan Items.SellValue en oro; el servidor
-- (InventoryService) valida que el jugador esté junto al NPC. Sela además vende
-- los únicos de jefes (`Uniques`).

local Finder = require(script.Parent.Finder)
local Progression = require(script.Parent.Progression)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

export type Marker = "Available" | "Ready"

-- Se cumple si se cumplen todos los campos que tiene.
export type Condition = {
	MinLevel: number?,
	MaxLevel: number?,
	NoSpec: boolean?, -- todavía sin especialización
	QuestDone: string?, -- ya entregó ese encargo o historia
}

export type LineDef = { Key: string, When: Condition?, Marker: Marker? }
export type TopicDef = { Key: string, When: Condition? }
export type Action = "Specs" | "Salvage" | "Sell" | "Finder"

export type NpcDef = {
	Id: string,
	Position: Vector3, -- pies, sobre el suelo
	LookAt: Vector3,
	Colors: { Skin: Color3, Torso: Color3, Legs: Color3 },
	Greetings: { LineDef }, -- el primero que se cumple; el último va sin condición
	Topics: { TopicDef }?,
	Action: { Kind: Action, When: Condition? }?,
	Uniques: boolean?, -- vende únicos de jefes por Insignias (Data/Uniques)
	Farewell: string?, -- línea al despedirse (si no, se cierra sin más)
}

-- Lo que el diálogo sabe del jugador (sin `Quests`, como si no hubiera
-- aceptado nada).
export type Context = { Level: number, Spec: string?, Quests: Quests.State? }

local Npcs = {}

-- Studs desde el centro de un lugar de la ciudad hacia su puesto, y hacia un
-- costado para que el poste del cartel no lo tape.
local TOWARD_BOOTH = 2
-- Nivel de las especializaciones (y del buscador de grupo de la Vigía Sela).
local SPEC_LEVEL = Progression.SpecLevel
local ASIDE = 5.5

-- De pie delante del puesto de un lugar de World.CityDef, mirando a la plaza.
local function atPlace(placeId: string): (Vector3, Vector3)
	local city = World.CityDef
	for _, placeDef in city.Places do
		if placeDef.Id == placeId then
			local away = (placeDef.Position - city.Center) * Vector3.new(1, 0, 1)
			local out = if away.Magnitude > 1 then away.Unit else Vector3.zAxis
			local side = out:Cross(Vector3.yAxis)
			local position = placeDef.Position + out * TOWARD_BOOTH + side * ASIDE
			return position, position - out * 10
		end
	end
	error(`Lugar de la ciudad sin definir: {placeId}`)
end

local function colors(skin: Color3, torso: Color3, legs: Color3)
	return { Skin = skin, Torso = torso, Legs = legs }
end

local function npc(def: NpcDef): NpcDef
	return def
end

local maraAt, maraLook = atPlace("Dock")
local brunoAt, brunoLook = atPlace("Blacksmith")
local liaAt, liaLook = atPlace("Shop")
local orenAt, orenLook = atPlace("ClassMaster")
local selaAt, selaLook = atPlace("DungeonBoard")
local mill = World.Shadowwood.Mill
local deepForest = World.Subareas.DeepForest.Campfire
local ruins = World.Subareas.TempleRuins.Campfire
local oasis = World.Subareas.SaltOasis.Campfire
local dunes = World.Subareas.DuneSea.Campfire
local buried = World.Subareas.BuriedCity.Campfire

Npcs.List = {
	npc({
		Id = "CaptainMara",
		Position = maraAt,
		LookAt = maraLook,
		Colors = colors(Color3.fromRGB(160, 110, 75), Color3.fromRGB(30, 45, 90), Color3.fromRGB(45, 38, 35)),
		Greetings = { { Key = "Greeting" } },
		Topics = { { Key = "Blacksmith" }, { Key = "DungeonBoard" }, { Key = "Shadowwood" } },
	}),
	npc({
		Id = "SmithBruno",
		Position = brunoAt,
		LookAt = brunoLook,
		Colors = colors(Color3.fromRGB(225, 180, 150), Color3.fromRGB(120, 80, 50), Color3.fromRGB(70, 60, 55)),
		Greetings = { { Key = "Greeting" } },
		Action = { Kind = "Salvage" },
	}),
	npc({
		Id = "ShopkeeperLia",
		Position = liaAt,
		LookAt = liaLook,
		Colors = colors(Color3.fromRGB(235, 195, 165), Color3.fromRGB(80, 140, 70), Color3.fromRGB(110, 85, 60)),
		Greetings = { { Key = "Greeting" } },
		Action = { Kind = "Sell" },
		Farewell = "Farewell",
	}),
	npc({
		Id = "MasterOren",
		Position = orenAt,
		LookAt = orenLook,
		Colors = colors(Color3.fromRGB(230, 200, 180), Color3.fromRGB(150, 150, 155), Color3.fromRGB(120, 120, 125)),
		Greetings = {
			{ Key = "BeforeTen", When = { MaxLevel = SPEC_LEVEL - 1 } },
			{ Key = "ChooseSpec", When = { MinLevel = SPEC_LEVEL, NoSpec = true }, Marker = "Available" },
			{ Key = "Greeting" },
		},
		Action = { Kind = "Specs", When = { MinLevel = SPEC_LEVEL } },
	}),
	npc({
		Id = "LookoutSela",
		Position = selaAt,
		LookAt = selaLook,
		Colors = colors(Color3.fromRGB(240, 220, 205), Color3.fromRGB(60, 100, 170), Color3.fromRGB(90, 70, 50)),
		Greetings = {
			{ Key = "BeforeTen", When = { MaxLevel = SPEC_LEVEL - 1 } },
			{ Key = "Greeting" },
		},
		Topics = { { Key = "HardMode" } },
		Action = { Kind = "Finder", When = { MinLevel = Finder.MinLevel } },
		Uniques = true,
	}),
	npc({
		-- En la puerta del molino (que mira a la fogata del Claro).
		Id = "MillerHilda",
		Position = mill + Vector3.new(-9, 0, 0),
		LookAt = World.Subareas.MillClearing.Campfire,
		Colors = colors(Color3.fromRGB(240, 190, 165), Color3.fromRGB(235, 230, 220), Color3.fromRGB(150, 90, 70)),
		Greetings = { { Key = "Greeting" } },
		Topics = { { Key = "Invasion" } },
	}),
	npc({
		Id = "ScoutNara",
		Position = deepForest + Vector3.new(8, 0, -6),
		LookAt = deepForest,
		Colors = colors(Color3.fromRGB(95, 65, 45), Color3.fromRGB(70, 100, 55), Color3.fromRGB(60, 50, 40)),
		Greetings = { { Key = "Greeting" } },
		Topics = { { Key = "GreyFang" } },
	}),
	npc({
		-- Al pie de la escalinata, junto a la fogata de las Ruinas.
		Id = "HermitTobias",
		Position = ruins + Vector3.new(-8, 0, -6),
		LookAt = ruins,
		Colors = colors(Color3.fromRGB(150, 175, 120), Color3.fromRGB(110, 80, 55), Color3.fromRGB(90, 70, 50)),
		Greetings = {
			{ Key = "DenOpen", When = { QuestDone = "BlackrootGate" } },
			{ Key = "Greeting" },
		},
		Topics = { { Key = "Roots" } },
	}),
	npc({
		-- Junto al pozo, delante de las carpas de su caravana.
		Id = "MerchantIdris",
		Position = oasis + Vector3.new(12, 0, -14),
		LookAt = oasis,
		Colors = colors(Color3.fromRGB(175, 125, 85), Color3.fromRGB(205, 160, 90), Color3.fromRGB(95, 70, 50)),
		Greetings = { { Key = "Greeting" } },
		Topics = { { Key = "Storm" } },
	}),
	npc({
		Id = "GuideSafia",
		Position = dunes + Vector3.new(-9, 0, -6),
		LookAt = dunes,
		Colors = colors(Color3.fromRGB(185, 120, 85), Color3.fromRGB(205, 175, 125), Color3.fromRGB(120, 85, 60)),
		Greetings = { { Key = "Greeting" } },
		Topics = { { Key = "ScorpionKing" } },
	}),
	npc({
		Id = "ArchaeologistNeith",
		Position = buried + Vector3.new(9, 0, -8),
		LookAt = buried,
		Colors = colors(Color3.fromRGB(235, 200, 175), Color3.fromRGB(110, 85, 55), Color3.fromRGB(80, 70, 60)),
		Greetings = {
			{ Key = "TombOpen", When = { QuestDone = "KeyOfAnkhamon" } },
			{ Key = "Greeting" },
		},
		Topics = { { Key = "Ankhamon" } },
	}),
} :: { NpcDef }

Npcs.ById = {} :: { [string]: NpcDef }
for _, def in Npcs.List do
	assert(Npcs.ById[def.Id] == nil, `NPC repetido: {def.Id}`)
	Npcs.ById[def.Id] = def
end

function Npcs.Matches(condition: Condition?, context: Context): boolean
	if not condition then
		return true
	end
	if condition.MinLevel and context.Level < condition.MinLevel then
		return false
	end
	if condition.MaxLevel and context.Level > condition.MaxLevel then
		return false
	end
	if condition.NoSpec and context.Spec ~= nil then
		return false
	end
	if condition.QuestDone and not (context.Quests and context.Quests.Done[condition.QuestDone]) then
		return false
	end
	return true
end

-- Saludo que toca según el jugador.
function Npcs.Greeting(def: NpcDef, context: Context): LineDef
	for _, line in def.Greetings do
		if Npcs.Matches(line.When, context) then
			return line
		end
	end
	error(`{def.Id}: ningún saludo se cumple (el último debe ir sin condición)`)
end

local EMPTY_QUESTS = Quests.NewState()

-- Historia que el NPC tiene para el jugador: la que se entrega, si no la nueva
-- y si no la que se está haciendo (Quests.PendingForNpc).
function Npcs.Quest(def: NpcDef, context: Context): (Quests.QuestDef?, Quests.Status?)
	return Quests.PendingForNpc(def.Id, context.Quests or EMPTY_QUESTS, context.Level)
end

function Npcs.Marker(def: NpcDef, context: Context): Marker?
	local _, status = Npcs.Quest(def, context)
	return Quests.MarkerOf(status) or Npcs.Greeting(def, context).Marker
end

-- Temas que el jugador puede preguntar ahora.
function Npcs.Topics(def: NpcDef, context: Context): { TopicDef }
	local topics = {}
	for _, topic in def.Topics or {} do
		if Npcs.Matches(topic.When, context) then
			table.insert(topics, topic)
		end
	end
	return topics
end

-- Función del NPC disponible ahora (botón aparte en el diálogo).
function Npcs.ActionFor(def: NpcDef, context: Context): Action?
	local action = def.Action
	return if action and Npcs.Matches(action.When, context) then action.Kind else nil
end

-- Clave de Eternia.csv de una línea del NPC.
function Npcs.LineKey(def: NpcDef, key: string): string
	return `Npc.{def.Id}.{key}`
end

return Npcs
