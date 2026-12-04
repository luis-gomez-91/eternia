--!strict
-- Objetos únicos de los jefes de mazmorra (fichas/objetos/OBJETOS.md) y la
-- tienda de Insignias que los vende (Vigía Sela).
--
-- Un único es un ítem normal (Data/Items) con el campo `Unique`: sus stats salen
-- de la misma tabla que el resto; cambian el nombre (Item.Unique.<Id>) y el ícono
-- (ItemIcons.Unique). Un arma que usan varias clases cae en la versión de la clase
-- a la que le toca.
--
-- Botín: al morir un jefe, cada jugador puede recibir una pieza de su lista en
-- vez de la pieza normal (DropChance). Insignias: las da el cofre de la mazmorra.

local Dungeons = require(script.Parent.Dungeons)
local Items = require(script.Parent.Items)

export type UniqueDef = {
	Id: string,
	Boss: string, -- Id de Data/Mobs
	Slot: Items.Slot,
	Armor: ("Plate" | "Leather" | "Cloth")?,
	-- Armas y secundarias: clases que la usan y su campo `Weapon` (DEFAULT: el arma
	-- de siempre de la clase, o un escudo).
	Classes: { [string]: string }?,
}

local Uniques = {}

Uniques.DropChance = { Normal = 0.35, Hard = 0.6 } :: { [Dungeons.Mode]: number }
Uniques.Rarities = {
	Normal = { Rare = 90, Epic = 10 },
	Hard = { Epic = 95, Legendary = 5 },
} :: { [Dungeons.Mode]: { [Items.Rarity]: number } }

-- Insignias del cofre, tope que se puede juntar, y lo que se compra con ellas: la
-- pieza de normal (Rara) o la de difícil (Épica).
Uniques.Insignias = { Normal = 10, Hard = 20 } :: { [Dungeons.Mode]: number }
Uniques.MaxInsignias = 2000
Uniques.Price = { Normal = 100, Hard = 200 } :: { [Dungeons.Mode]: number }
Uniques.ShopRarity = { Normal = "Rare", Hard = "Epic" } :: { [Dungeons.Mode]: Items.Rarity }

local DEFAULT = ""
local WEAPONS: { [string]: { Slot: Items.Slot, Classes: { [string]: string } } } = {
	Shield = { Slot = "OffHand", Classes = { Warrior = DEFAULT, Paladin = DEFAULT } },
	Book = { Slot = "OffHand", Classes = { Mage = "Book", Priest = "Book", Warlock = "Book" } },
	Dagger = { Slot = "MainHand", Classes = { Mage = "Dagger", Warlock = "Dagger" } },
	Wand = { Slot = "MainHand", Classes = { Mage = "Wand", Priest = "Wand", Warlock = DEFAULT } },
	Mace = { Slot = "MainHand", Classes = { Paladin = DEFAULT, Priest = "Mace" } },
	Greatsword = { Slot = "MainHand", Classes = { Warrior = "Greatsword" } },
	Bow = { Slot = "MainHand", Classes = { Ranger = DEFAULT } },
	Staff = { Slot = "MainHand", Classes = { Mage = DEFAULT, Priest = DEFAULT, Warlock = "Staff" } },
}

Uniques.List = {} :: { UniqueDef }
Uniques.ById = {} :: { [string]: UniqueDef }
Uniques.OfBoss = {} :: { [string]: { UniqueDef } }

local function add(def: UniqueDef)
	assert(Uniques.ById[def.Id] == nil, `Único repetido: {def.Id}`)
	Uniques.ById[def.Id] = def
	table.insert(Uniques.List, def)
	local list = Uniques.OfBoss[def.Boss] or {}
	table.insert(list, def)
	Uniques.OfBoss[def.Boss] = list
end

-- Las piezas de un jefe: las de armadura (Id, ranura y tipo), las armas y
-- secundarias (Id igual al tipo de WEAPONS) y su amuleto.
local function boss(mobId: string, prefix: string, armor: { { string } }, weapons: { string }, amulet: string?)
	for _, piece in armor do
		add({ Id = prefix .. piece[1], Boss = mobId, Slot = piece[2] :: any, Armor = piece[3] :: any })
	end
	for _, id in weapons do
		add({ Id = prefix .. id, Boss = mobId, Slot = WEAPONS[id].Slot, Classes = WEAPONS[id].Classes })
	end
	if amulet then
		add({ Id = prefix .. amulet, Boss = mobId, Slot = "Amulet" })
	end
end

-- El primer jefe de cada mazmorra da cascos y guantes; el segundo, botas y armas
-- de una mano; el último, pecheras y armas con efecto propio.
local FIRST = {
	{ "PlateHelm", "Helmet", "Plate" },
	{ "LeatherHood", "Helmet", "Leather" },
	{ "ClothHat", "Helmet", "Cloth" },
	{ "PlateGauntlets", "Gloves", "Plate" },
	{ "LeatherGloves", "Gloves", "Leather" },
	{ "ClothMitts", "Gloves", "Cloth" },
}
local SECOND = {
	{ "PlateBoots", "Boots", "Plate" },
	{ "LeatherBoots", "Boots", "Leather" },
	{ "ClothSandals", "Boots", "Cloth" },
}
local LAST = {
	{ "PlateChest", "Chest", "Plate" },
	{ "LeatherChest", "Chest", "Leather" },
	{ "ClothRobe", "Chest", "Cloth" },
}
local SECOND_WEAPONS = { "Shield", "Book", "Dagger", "Wand" }
local LAST_WEAPONS = { "Mace", "Greatsword", "Bow", "Staff" }

-- Guarida de Raíz Negra
boss("GrunonHunter", "Hunter", FIRST, {}, "Pendant")
boss("BroodMother", "Spider", SECOND, SECOND_WEAPONS)
boss("KragKing", "Krag", LAST, LAST_WEAPONS, "Seal")
-- Tumba del Faraón Olvidado
boss("SandGuardian", "SandGuard", FIRST, {}, "Pendant")
boss("MummyPriestess", "Priestess", SECOND, SECOND_WEAPONS)
boss("Pharaoh", "Pharaoh", LAST, LAST_WEAPONS, "Seal")

-- Mazmorra de cada jefe y su nivel en normal. La tienda las muestra en orden.
Uniques.DungeonOrder = { "BlackrootDen", "ForgottenTomb" }
local placeOf: { [string]: { Dungeon: Dungeons.DungeonDef, Spawn: Dungeons.SpawnDef } } = {}
for _, dungeon in Dungeons.ById do
	for _, room in dungeon.Rooms do
		for _, spawnDef in room.Spawns do
			if room.Boss and Uniques.OfBoss[spawnDef.Mob] then
				placeOf[spawnDef.Mob] = { Dungeon = dungeon, Spawn = spawnDef }
			end
		end
	end
end
for mobId in Uniques.OfBoss do
	assert(placeOf[mobId], `Únicos de un jefe sin mazmorra: {mobId}`)
end

function Uniques.DungeonOf(def: UniqueDef): Dungeons.DungeonDef
	return placeOf[def.Boss].Dungeon
end

-- La pieza para la clase `classId`, o nil si esa clase no la usa.
function Uniques.Make(def: UniqueDef, classId: string, rarity: Items.Rarity, level: number): Items.Item?
	local item: Items.Item = {
		Id = "",
		Slot = def.Slot,
		Rarity = rarity,
		Level = level,
		Armor = def.Armor,
		Unique = def.Id,
	}
	if def.Classes then
		local weapon = def.Classes[classId]
		if not weapon then
			return nil
		end
		item.Class = classId
		item.Weapon = if weapon ~= DEFAULT then weapon else nil
	end
	return if Items.FitsClass(item, classId) then item else nil
end

-- Sortea si el jefe da una de sus piezas y cuál. Nil si no toca, o si el mob no
-- tiene únicos.
function Uniques.Roll(mobId: string, mode: Dungeons.Mode, level: number, classId: string, rng: Random): Items.Item?
	local list = Uniques.OfBoss[mobId]
	if not list or rng:NextNumber() >= Uniques.DropChance[mode] then
		return nil
	end
	local forClass = Items.RollClass(classId, rng)
	local rarity = Items.PickWeighted(Uniques.Rarities[mode], rng)
	local options: { Items.Item } = {}
	for _, def in list do
		local item = Uniques.Make(def, forClass, rarity, level)
		if item then
			table.insert(options, item)
		end
	end
	return if #options > 0 then options[rng:NextInteger(1, #options)] else nil
end

-- La pieza como la vende la tienda: con el nivel del jefe en ese modo, sin pasar
-- el del jugador.
function Uniques.ShopItem(def: UniqueDef, mode: Dungeons.Mode, classId: string, playerLevel: number): Items.Item?
	local level = math.min(Dungeons.MobLevel(placeOf[def.Boss].Spawn, mode), playerLevel)
	return Uniques.Make(def, classId, Uniques.ShopRarity[mode], level)
end

export type BuyError = "Level" | "Class" | "Insignias" | "Full"

-- Por qué no se puede comprar (nil si se puede).
function Uniques.BuyError(
	def: UniqueDef,
	mode: Dungeons.Mode,
	classId: string,
	playerLevel: number,
	insignias: number,
	bagCount: number
): BuyError?
	if playerLevel < Uniques.DungeonOf(def).MinLevel[mode] then
		return "Level"
	elseif not Uniques.ShopItem(def, mode, classId, playerLevel) then
		return "Class"
	elseif insignias < Uniques.Price[mode] then
		return "Insignias"
	elseif bagCount >= Items.InventorySize then
		return "Full"
	end
	return nil
end

return table.freeze(Uniques)
