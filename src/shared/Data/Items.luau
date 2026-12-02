--!strict
-- Equipo como datos. Ver PLAN.md, "Equipo, loot y herrero" y "Stats".
-- Fase 1: las 6 ranuras, las 4 rarezas con su color y multiplicador, nivel de
-- ítem, stats y Poder de equipo. Los efectos legendarios, el herrero y los
-- materiales llegan en la Fase 4.
--
-- Un ítem guardado es una tabla chica (ver `Item`); su nombre, sus stats y su
-- poder se calculan siempre desde estos datos, así un ajuste de números llega
-- también a lo que el jugador ya tiene. Los nombres salen de la tabla de textos
-- (claves Item.Slot.*, Item.Rarity.*, Item.Weapon.<clase>, Item.Armor.*).

local Classes = require(script.Parent.Classes)
local Locale = require(script.Parent.Parent.Locale)

export type Slot = "Weapon" | "Helmet" | "Chest" | "Gloves" | "Boots" | "Amulet"
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary"
export type Stat = "Damage" | "Health" | "Crit"

export type Item = {
	Id: string, -- único (GUID)
	Slot: Slot,
	Rarity: Rarity,
	Level: number, -- nivel de ítem: se equipa con ese nivel o más
	Class: string?, -- armas: la clase que la usa
	Armor: ("Plate" | "Leather" | "Cloth")?, -- casco, pechera, guantes y botas
}

export type Stats = { Damage: number, Health: number, Crit: number }

local Items = {}

Items.InventorySize = 40

-- Orden de las ranuras en el panel de equipo.
Items.SlotOrder = { "Weapon", "Helmet", "Chest", "Gloves", "Boots", "Amulet" } :: { Slot }

-- Stats de cada ranura en el nivel 1 y rareza Común. Daño: % de daño y
-- curación; Vida: puntos de vida; Crítico: puntos de % de probabilidad.
Items.Slots = {
	Weapon = { Stats = { Damage = 6 } },
	Helmet = { Stats = { Health = 15 } },
	Chest = { Stats = { Health = 25 } },
	Gloves = { Stats = { Crit = 2 } },
	Boots = { Stats = { Health = 10 } },
	Amulet = { Stats = { Damage = 3, Crit = 1 } },
} :: { [Slot]: { Stats: { [Stat]: number } } }

-- Rarezas: color del nombre y del borde, multiplicador de stats (PLAN.md) y orden.
Items.Rarities = {
	Common = { Color = Color3.fromRGB(190, 190, 190), Multiplier = 1, Order = 1 },
	Rare = { Color = Color3.fromRGB(70, 150, 255), Multiplier = 1.2, Order = 2 },
	Epic = { Color = Color3.fromRGB(170, 90, 240), Multiplier = 1.45, Order = 3 },
	Legendary = { Color = Color3.fromRGB(255, 140, 30), Multiplier = 1.75, Order = 4 },
} :: { [Rarity]: { Color: Color3, Multiplier: number, Order: number } }

-- Cada nivel de ítem sube las stats un 12% del valor del nivel 1.
Items.LevelGrowth = 0.12

-- Stats base del personaje y lo que suma cada nivel por encima del 1.
Items.BaseStats = { Damage = 0, Health = 100, Crit = 5 } :: Stats
Items.StatsPerLevel = { Damage = 1, Health = 5, Crit = 0 } :: Stats
Items.CritCap = 50

-- El loot cae para la clase del jugador esta fracción de las veces (PLAN.md).
Items.OwnClassChance = 0.8

function Items.StatsOf(item: Item): Stats
	local stats: Stats = { Damage = 0, Health = 0, Crit = 0 }
	local scale = (1 + Items.LevelGrowth * (item.Level - 1)) * Items.Rarities[item.Rarity].Multiplier
	for stat, value in Items.Slots[item.Slot].Stats do
		-- El crítico no crece con el nivel: es una probabilidad con tope.
		local grown = if stat == "Crit" then value * Items.Rarities[item.Rarity].Multiplier else value * scale
		-- Vida en puntos enteros; Daño y Crítico con un decimal.
		stats[stat] = if stat == "Health" then math.round(grown) else math.round(grown * 10) / 10
	end
	return stats
end

-- Poder de un ítem: resume nivel y rareza en un número.
function Items.PowerOf(item: Item): number
	return math.round(item.Level * 10 * Items.Rarities[item.Rarity].Multiplier)
end

function Items.SlotName(slot: Slot): string
	return Locale.T(`Item.Slot.{slot}`)
end

function Items.RarityName(rarity: Rarity): string
	return Locale.T(`Item.Rarity.{rarity}`)
end

-- Nombre del ítem en el idioma del jugador: el arma de su clase ("Espada") o la
-- pieza con su tipo de armadura ("Pechera de placa").
function Items.NameOf(item: Item): string
	if item.Slot == "Weapon" then
		local key = `Item.Weapon.{item.Class or ""}`
		return if Locale.Has(key) then Locale.T(key) else Items.SlotName("Weapon")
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
	if item.Slot == "Weapon" then
		return item.Class == classId
	elseif item.Armor then
		return item.Armor == class.Armor
	end
	return true
end

-- Stats del personaje con su nivel y el equipo puesto.
function Items.TotalStats(level: number, equipped: { Item }): Stats
	local total: Stats = {
		Damage = Items.BaseStats.Damage + Items.StatsPerLevel.Damage * (level - 1),
		Health = Items.BaseStats.Health + Items.StatsPerLevel.Health * (level - 1),
		Crit = Items.BaseStats.Crit + Items.StatsPerLevel.Crit * (level - 1),
	}
	for _, item in equipped do
		local stats = Items.StatsOf(item)
		total.Damage += stats.Damage
		total.Health += stats.Health
		total.Crit += stats.Crit
	end
	total.Crit = math.min(total.Crit, Items.CritCap)
	total.Health = math.floor(total.Health)
	return total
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

local function pickWeighted<T>(weights: { [T]: number }, rng: Random): T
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

-- Arma un ítem nuevo de `level` para un jugador de la clase `classId`.
-- El Id lo pone el servidor (HttpService:GenerateGUID).
function Items.Roll(loot: LootTable, level: number, classId: string, rng: Random): Item
	local slotWeights: { [Slot]: number } = loot.Slots
		or { Weapon = 1, Helmet = 1, Chest = 1, Gloves = 1, Boots = 1, Amulet = 1 }
	local slot = pickWeighted(slotWeights, rng)
	local forClass = if rng:NextNumber() < Items.OwnClassChance
		then classId
		else classIds[rng:NextInteger(1, #classIds)]
	local item: Item = {
		Id = "",
		Slot = slot,
		Rarity = pickWeighted(loot.Rarities, rng),
		Level = level,
	}
	if slot == "Weapon" then
		item.Class = forClass
	elseif slot ~= "Amulet" then
		item.Armor = Classes[forClass].Armor
	end
	return item
end

return Items
