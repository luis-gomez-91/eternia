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
local Locale = require(script.Parent.Parent.Locale)

export type UniqueDef = {
	Id: string,
	Boss: string, -- Id de Data/Mobs
	Slot: Items.Slot,
	Armor: ("Plate" | "Leather" | "Cloth")?,
	-- Armas y secundarias: clases que la usan y su campo `Weapon` (DEFAULT: el arma
	-- de siempre de la clase, o un escudo).
	Classes: { [string]: string }?,
}

-- Efecto propio de un arma (el servidor lo aplica en Combat/WeaponEffects). Las
-- fracciones menores que 1 se muestran como porcentaje.
export type EffectDef = {
	Every: number?, -- actúa en uno de cada tantos golpes básicos que aciertan:
	Shield: number?, -- escudo, fracción de la vida del jugador
	Root: number?, -- segundos que enraíza (a los jefes no)
	Below: number?, -- contra enemigos con menos de esta fracción de vida:
	Damage: number?, -- daño extra
	Chance: number?, -- probabilidad de Discount (al usar una activa) o Absorb (al curar con una)
	Discount: number?, -- fracción que cuesta menos la próxima activa
	Absorb: number?, -- fracción de la curación que queda como escudo
	Stack: number?, -- daño extra por cada activa que golpea,
	Max: number?, -- hasta tantas veces
	Shielded: number?, -- daño extra contra enemigos con escudo
	Mana: number?, -- fracción del maná que devuelve interrumpir un hechizo
	Duration: number?, -- segundos del escudo o de las acumulaciones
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

-- Efecto de cada arma del jefe final, por el Id del único. Su texto es la clave
-- Item.Effect.<Id>, con los números de aquí como argumentos en minúscula, y el aviso
-- en pantalla cuando actúa, Item.Proc.<Id>.
Uniques.Effects = {
	KragMace = { Every = 5, Shield = 0.05, Duration = 6 },
	KragGreatsword = { Below = 0.3, Damage = 0.08 },
	KragBow = { Every = 6, Root = 1 },
	KragStaff = { Chance = 0.1, Discount = 0.5 },
	PharaohMace = { Chance = 0.1, Absorb = 0.2, Duration = 6 },
	PharaohGreatsword = { Stack = 0.02, Max = 3, Duration = 6 },
	PharaohBow = { Shielded = 0.2 },
	PharaohStaff = { Mana = 0.1 },
} :: { [string]: EffectDef }

-- Qué hace el arma, para el detalle y la tienda (nil si no tiene efecto).
function Uniques.EffectText(item: Items.Item): string?
	local effect = Uniques.Effects[item.Unique or ""]
	if not effect then
		return nil
	end
	local args: { [string]: number } = {}
	for name, value in effect :: any do
		args[string.lower(name)] = if value < 1 then math.round(value * 1000) / 10 else value
	end
	return Locale.T(`Item.Effect.{item.Unique}`, args)
end

-- Aviso corto de que el efecto actuó (clave Item.Proc.<Id>). `stacks`: las
-- acumulaciones que lleva, si las tiene.
function Uniques.ProcText(id: string, stacks: number?): string
	local effect = Uniques.Effects[id]
	local value = effect.Damage or effect.Shielded or effect.Discount or effect.Mana or 0
	if effect.Stack then
		value = effect.Stack * (stacks or 1)
	end
	return Locale.T(`Item.Proc.{id}`, { value = math.round(value * 1000) / 10 })
end

-- Id del único con efecto entre las piezas que suman stats (nil si no hay).
function Uniques.EffectOf(equipped: { Items.Item }): string?
	for _, item in equipped do
		if item.Slot == "MainHand" and Uniques.Effects[item.Unique or ""] then
			return item.Unique
		end
	end
	return nil
end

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
