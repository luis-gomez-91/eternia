--!strict
-- Equipo como datos. Ver PLAN.md, "Equipo, loot y herrero" y "Stats".
-- Fase 1: las 8 ranuras, las 4 rarezas con su color y multiplicador, nivel de
-- ítem, stats (Data/Gear) y Poder de equipo. Los efectos legendarios, el herrero y los
-- materiales llegan en la Fase 4.
--
-- Un ítem guardado es una tabla chica (ver `Item`); su nombre, sus stats y su
-- poder se calculan siempre desde estos datos, así un ajuste de números llega
-- también a lo que el jugador ya tiene. Los nombres salen de la tabla de textos
-- (claves Item.Slot.*, Item.Rarity.*, Item.Weapon.<clase o arma>, Item.Armor.*).

local Classes = require(script.Parent.Classes)
local Gear = require(script.Parent.Gear)
local Locale = require(script.Parent.Parent.Locale)

export type Slot = Gear.Slot
export type Rarity = Gear.Rarity

export type Item = {
	Id: string, -- único (GUID)
	Slot: Slot,
	Rarity: Rarity,
	Level: number, -- nivel de ítem: se equipa con ese nivel o más
	Class: string?, -- armas y secundarias: la clase para la que cayó
	-- Arma distinta de la de siempre de su clase (Items.ClassWeapons). En la mano
	-- secundaria, el libro u orbe (Items.Focuses) o el arma que se lleva ahí
	-- (Items.ToOffHand); sin esto, es un escudo.
	Weapon: string?,
	Armor: ("Plate" | "Leather" | "Cloth")?, -- casco, hombreras, pechera, guantes y botas
	Unique: string?, -- objeto único de un jefe (Data/Uniques): su nombre y su ícono
	Locked: boolean?, -- candado: no se tira, vende ni desmonta
}

export type Stats = Gear.Stats

local Items = {}

Items.InventorySize = 40

-- Orden de las ranuras en el panel de equipo.
Items.SlotOrder = Gear.SlotOrder

-- Clases con escudo en la mano secundaria.
Items.ShieldClasses = { Warrior = true, Paladin = true } :: { [string]: boolean }

-- Secundarias de hechicero que usa cada clase (PLAN.md, "Armas").
Items.Focuses = {
	Mage = { "Book", "Orb" },
	Priest = { "Book" },
	Warlock = { "Book", "Orb" },
} :: { [string]: { string } }

-- Armas que una clase usa además de la suya de siempre.
Items.ClassWeapons = {
	Warrior = { "Greatsword", "Axe", "GreatAxe" },
	Paladin = { "Hammer" },
	Ranger = { "Crossbow" },
	Mage = { "Wand", "Dagger" },
	Priest = { "Wand", "Mace" },
	Warlock = { "Dagger", "Staff" },
} :: { [string]: { string } }

-- Armas de una mano: la de siempre de una clase (por su Id) o de ClassWeapons.
-- Las demás son de dos manos.
local ONE_HAND: { [string]: boolean } = {
	Warrior = true,
	Paladin = true,
	Warlock = true,
	Wand = true,
	Dagger = true,
	Mace = true,
	Axe = true,
}

-- Clases que llevan un arma de una mano en cada mano.
Items.DualClasses = { Warrior = true } :: { [string]: boolean }

-- Si el arma ocupa las dos manos.
function Items.IsTwoHand(item: Item): boolean
	return item.Slot == "MainHand" and not ONE_HAND[item.Weapon or item.Class or ""]
end

function Items.IsShield(item: Item): boolean
	return item.Slot == "OffHand" and item.Weapon == nil
end

-- Si es un libro u orbe de hechicero.
function Items.IsFocus(item: Item): boolean
	return item.Slot == "OffHand" and (item.Weapon == "Book" or item.Weapon == "Orb")
end

-- Si es un arma llevada en la mano secundaria.
local function isSecondWeapon(item: Item): boolean
	return item.Slot == "OffHand" and not Items.IsShield(item) and not Items.IsFocus(item)
end

-- Si el arma también puede ir en la mano secundaria.
function Items.CanOffHand(item: Item): boolean
	return item.Slot == "MainHand" and Items.DualClasses[item.Class or ""] == true and not Items.IsTwoHand(item)
end

-- La misma arma, para la mano secundaria. En la mochila siempre es de la
-- principal: al sacársela vuelve con Items.ToBag.
function Items.ToOffHand(item: Item): Item
	local copy = table.clone(item)
	copy.Slot = "OffHand"
	copy.Weapon = item.Weapon or item.Class
	return copy
end

function Items.ToBag(item: Item): Item
	if not isSecondWeapon(item) then
		return item
	end
	local copy = table.clone(item)
	copy.Slot = "MainHand"
	-- El arma de siempre de la clase no lleva nombre propio.
	copy.Weapon = if item.Weapon ~= item.Class then item.Weapon else nil
	return copy
end

-- Lo que vuelve a la mochila al ponerse `item`, además de lo que había en su
-- ranura: la secundaria con un arma de dos manos, y esa arma con una secundaria.
function Items.Displaced(item: Item, equipped: { [string]: Item }): Item?
	if Items.IsTwoHand(item) then
		return equipped.OffHand
	elseif item.Slot == "OffHand" and equipped.MainHand and Items.IsTwoHand(equipped.MainHand) then
		return equipped.MainHand
	end
	return nil
end

-- Espacios que ocupa la mochila después de ponerse `item`, que estaba en ella.
function Items.BagAfterEquip(item: Item, count: number, equipped: { [string]: Item }): number
	return count - 1 + (if equipped[item.Slot] then 1 else 0) + (if Items.Displaced(item, equipped) then 1 else 0)
end

-- Rarezas: color del nombre y del borde, multiplicador de stats (Data/Gear) y orden.
Items.Rarities = {
	Common = { Color = Color3.fromRGB(190, 190, 190), Multiplier = Gear.RarityMultiplier.Common, Order = 1 },
	Rare = { Color = Color3.fromRGB(70, 150, 255), Multiplier = Gear.RarityMultiplier.Rare, Order = 2 },
	Epic = { Color = Color3.fromRGB(170, 90, 240), Multiplier = Gear.RarityMultiplier.Epic, Order = 3 },
	Legendary = { Color = Color3.fromRGB(255, 140, 30), Multiplier = Gear.RarityMultiplier.Legendary, Order = 4 },
} :: { [Rarity]: { Color: Color3, Multiplier: number, Order: number } }

-- Segundos que vuela el botín desde el mob hasta el suelo (servidor y cliente).
Items.DropFlight = 0.8

-- Desde Épico el botín en el suelo se nota más (haz alto, aviso a los cercanos).
function Items.Notable(item: Item): boolean
	return Items.Rarities[item.Rarity].Order >= Items.Rarities.Epic.Order
end

-- Desde Raro, tirarlo pide confirmación.
function Items.ConfirmDiscard(item: Item): boolean
	return Items.Rarities[item.Rarity].Order >= Items.Rarities.Rare.Order
end

-- El loot cae para la clase del jugador esta fracción de las veces (PLAN.md).
Items.OwnClassChance = 0.8

-- El ítem como pieza de Data/Gear.
function Items.PieceOf(item: Item): Gear.Piece
	return {
		Slot = item.Slot,
		Rarity = item.Rarity,
		Level = item.Level,
		TwoHand = Items.IsTwoHand(item),
		Shield = Items.IsShield(item),
		SecondWeapon = isSecondWeapon(item),
		Focus = if Items.IsFocus(item) then item.Weapon else nil,
		Weapon = if item.Slot == "MainHand" then item.Weapon or item.Class else nil,
	}
end

local function pieces(list: { Item }): { Gear.Piece }
	local result = {}
	for _, item in list do
		table.insert(result, Items.PieceOf(item))
	end
	return result
end

-- Lo que suma el ítem solo, en un personaje de `level` de tipo `armor` (la
-- Armadura se mide contra ese nivel).
function Items.StatsOf(item: Item, level: number, armor: Gear.Armor): Stats
	local base = Gear.TotalStats(level, armor, {})
	local with = Gear.TotalStats(level, armor, pieces({ item }))
	local result = {}
	for stat, value in with :: any do
		result[stat] = value - (base :: any)[stat]
	end
	return result :: any
end

-- Poder de un ítem: resume nivel y rareza en un número. Un arma de dos manos
-- vale por las dos ranuras.
function Items.PowerOf(item: Item): number
	local slots = if Items.IsTwoHand(item) then 2 else 1
	return math.round(item.Level * 10 * Items.Rarities[item.Rarity].Multiplier) * slots
end

function Items.SlotName(slot: Slot): string
	return Locale.T(`Item.Slot.{slot}`)
end

function Items.RarityName(rarity: Rarity): string
	return Locale.T(`Item.Rarity.{rarity}`)
end

-- Nombre del ítem en el idioma del jugador: el arma ("Espada"), la secundaria o la pieza con su tipo de armadura ("Pechera de placa").
-- Un único de jefe lleva su nombre propio.
function Items.NameOf(item: Item): string
	local uniqueKey = `Item.Unique.{item.Unique or ""}`
	if item.Unique and Locale.Has(uniqueKey) then
		return Locale.T(uniqueKey)
	end
	if item.Slot == "MainHand" or (item.Slot == "OffHand" and not Items.IsShield(item)) then
		local key = `Item.Weapon.{item.Weapon or item.Class or ""}`
		return if Locale.Has(key) then Locale.T(key) else Items.SlotName("MainHand")
	elseif item.Slot == "OffHand" then
		return Locale.T("Item.Shield")
	end
	local slotName = Items.SlotName(item.Slot)
	return if item.Armor then Locale.T(`Item.Armor.{item.Armor}`, { slot = slotName }) else slotName
end

-- Si la clase puede usar el ítem (sin mirar el nivel).
function Items.FitsClass(item: Item, classId: string): boolean
	local class = Classes[classId]
	if not class then
		return false
	end
	if item.Slot == "MainHand" then
		return item.Class == classId
	elseif Items.IsFocus(item) then
		return table.find(Items.Focuses[classId] or {}, item.Weapon :: string) ~= nil
	elseif isSecondWeapon(item) then
		return item.Class == classId and Items.DualClasses[classId] == true
	elseif item.Slot == "OffHand" then
		return Items.ShieldClasses[classId] == true
	elseif item.Armor then
		return item.Armor == class.Armor
	end
	return true
end

-- Stats del personaje con su nivel, su clase y el equipo puesto.
function Items.TotalStats(level: number, classId: string, equipped: { Item }): Stats
	local class = Classes[classId]
	return Gear.TotalStats(level, if class then class.Armor else "Cloth", pieces(equipped))
end

-- Oro que pagan la tienda (vender) y el herrero (desmontar) por un ítem: el
-- nivel por lo que vale su rareza. Provisorio hasta que la Fase 4 lo equilibre
-- con la analítica de la beta; desmontar sumará materiales.
Items.SellGold = { Common = 2, Rare = 6, Epic = 15, Legendary = 40 } :: { [Rarity]: number }

function Items.SellValue(item: Item): number
	return math.max(1, math.round(item.Level * Items.SellGold[item.Rarity]))
end

function Items.TotalPower(equipped: { Item }): number
	local power = 0
	for _, item in equipped do
		power += Items.PowerOf(item)
	end
	return power
end

-- Sorteos ------------------------------------------------------------------

export type LootTable = {
	Chance: number, -- probabilidad de soltar algo por jugador que le pegó
	Rarities: { [Rarity]: number }, -- pesos
	Slots: { [Slot]: number }?, -- pesos; sin esto, todas iguales
}

function Items.PickWeighted<T>(weights: { [T]: number }, rng: Random): T
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = rng:NextNumber() * total
	local last: T
	for key, weight in weights do
		last = key
		roll -= weight
		if roll <= 0 then
			return key
		end
	end
	return last
end

local classIds: { string } = {}
for id in Classes do
	table.insert(classIds, id)
end
table.sort(classIds)

-- Clase para la que cae el botín de un jugador de la clase `classId`.
function Items.RollClass(classId: string, rng: Random): string
	return if rng:NextNumber() < Items.OwnClassChance then classId else classIds[rng:NextInteger(1, #classIds)]
end

-- Arma un ítem nuevo de `level` para un jugador de la clase `classId`.
-- El Id lo pone el servidor (HttpService:GenerateGUID).
function Items.Roll(loot: LootTable, level: number, classId: string, rng: Random): Item
	local slotWeights: { [Slot]: number } = loot.Slots
		or { MainHand = 1, OffHand = 1, Helmet = 1, Shoulders = 1, Chest = 1, Gloves = 1, Boots = 1, Amulet = 1 }
	local slot = Items.PickWeighted(slotWeights, rng)
	local forClass = Items.RollClass(classId, rng)
	-- El Ranger no tiene secundaria: le toca su arma.
	local focuses = Items.Focuses[forClass]
	if slot == "OffHand" and not focuses and not Items.ShieldClasses[forClass] then
		slot = "MainHand"
	end
	local item: Item = {
		Id = "",
		Slot = slot,
		Rarity = Items.PickWeighted(loot.Rarities, rng),
		Level = level,
	}
	if slot == "MainHand" or slot == "OffHand" then
		item.Class = forClass
		-- Entre el arma de siempre de la clase y las otras que usa, todas igual.
		local others = if slot == "MainHand" then Items.ClassWeapons[forClass] else nil
		if others then
			item.Weapon = others[rng:NextInteger(0, #others)]
		elseif slot == "OffHand" and focuses then
			item.Weapon = focuses[rng:NextInteger(1, #focuses)]
		end
	elseif slot ~= "Amulet" then
		item.Armor = Classes[forClass].Armor
	end
	return item
end

return Items
