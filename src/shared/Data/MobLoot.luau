--!strict
-- Botín por mob como datos (PLAN.md, "Botín por mob"; BESTIARIO.md, "Botín").
--
-- Cada mob tiene su lista (Lines): la capa común de su columna (oro y equipo) y
-- los dos materiales de su familia. Cada línea se sortea por separado, así que
-- pueden caer varias o ninguna. El sorteo (Roll) lee la misma lista que verá la
-- enciclopedia, para que nunca muestre otra probabilidad que la real.
--
-- Los que no están en Materials (jefes, invocaciones, objetos, tutorial) no
-- tienen botín por mob: los jefes llevan su tabla (Data/Mobs.Loot, Data/Dungeons).

local Items = require(script.Parent.Items)
local MobRanks = require(script.Parent.MobRanks)
local Mobs = require(script.Parent.Mobs)

-- Columna de la tabla: el rango del mob, o la que le toca por ser élite.
export type Tier = "Normal" | MobRanks.Rank

export type Line = {
	Kind: "Gold" | "Gear" | "Material",
	Id: string, -- "Gold", la rareza del equipo o el material
	Chance: number,
}

export type Drops = {
	Gold: number,
	Gear: { Items.Rarity },
	Materials: { string },
}

local MobLoot = {}

-- Materiales en el orden en que se muestran. El nombre sale de Material.<Id>.
MobLoot.MaterialOrder = {
	"RoughHide",
	"SoftChitin",
	"CoarseCloth",
	"MossyShard",
	"HardChitin",
	"FineCloth",
	"SealedWraps",
	"Fang",
	"Venom",
	"Scrap",
	"AncientDust",
	"Core",
}

type MobMaterials = { Main: string, Scarce: string }

local function from(main: string, scarce: string): MobMaterials
	return table.freeze({ Main = main, Scarce = scarce })
end

MobLoot.Materials = table.freeze({
	-- Bosque Sombrío
	GoblinRaider = from("CoarseCloth", "Scrap"),
	GoblinShaman = from("CoarseCloth", "Scrap"),
	GoblinForeman = from("CoarseCloth", "Scrap"),
	GoblinStandardBearer = from("CoarseCloth", "Scrap"),
	VenomSpider = from("SoftChitin", "Venom"),
	GreyWolf = from("RoughHide", "Fang"),
	GreyFang = from("RoughHide", "Fang"),
	MossGuardian = from("MossyShard", "Core"),
	-- Arenas Rojas y Tumba
	Scorpion = from("HardChitin", "Venom"),
	Beetle = from("HardChitin", "Venom"),
	ScorpionKing = from("HardChitin", "Venom"),
	Bandit = from("FineCloth", "Scrap"),
	BanditArcher = from("FineCloth", "Scrap"),
	BanditChief = from("FineCloth", "Scrap"),
	BanditDrummer = from("FineCloth", "Scrap"),
	Mummy = from("SealedWraps", "AncientDust"),
	MummyPriest = from("SealedWraps", "AncientDust"),
	Centurion = from("SealedWraps", "AncientDust"),
	SandGuard = from("SealedWraps", "AncientDust"),
}) :: { [string]: MobMaterials }

-- Cabecillas del evento de zona: salen sueltos, pero dan su botín.
MobLoot.EventLeaders = table.freeze({ GoblinStandardBearer = true, BanditDrummer = true }) :: { [string]: boolean }

type Column = {
	Gold: number,
	Common: number,
	Rare: number,
	Epic: number,
	Main: number,
	Scarce: number,
	GoldScale: number, -- cuánto oro más que un mob Normal (como su XP)
}

MobLoot.Tiers = table.freeze({
	Normal = { Gold = 0.6, Common = 0.06, Rare = 0.01, Epic = 0, Main = 0.35, Scarce = 0.08, GoldScale = 1 },
	Rare = { Gold = 1, Common = 0.25, Rare = 0.3, Epic = 0.02, Main = 0.8, Scarce = 0.3, GoldScale = 3 },
	Epic = { Gold = 1, Common = 0, Rare = 1, Epic = 0.2, Main = 1, Scarce = 0.7, GoldScale = 8 },
	Legendary = { Gold = 1, Common = 0, Rare = 1, Epic = 1, Main = 1, Scarce = 1, GoldScale = 20 },
}) :: { [Tier]: Column }

-- Oro de un mob Normal: su nivel × esto, con una variación de ±25%.
MobLoot.GoldPerLevel = 0.8
MobLoot.GoldSpread = 0.25

-- Equipo de mobs: más guantes y botas (PLAN.md, "Piezas de equipo").
local GEAR_SLOTS: { [Items.Slot]: number } =
	{ Gloves = 3, Boots = 3, Helmet = 1, Shoulders = 1, Chest = 1, MainHand = 1, OffHand = 1, Amulet = 0.5 }

-- Tabla de Items.Roll para una pieza de esa rareza.
function MobLoot.GearTable(rarity: Items.Rarity): Items.LootTable
	return { Chance = 1, Rarities = { [rarity] = 1 } :: any, Slots = GEAR_SLOTS }
end

-- Columna que le toca: la de su rango; los élites con nombre (Elite), la de
-- Épico; los de plantilla de élite y los cabecillas de evento, la de Raro.
function MobLoot.TierOf(def: Mobs.MobDef, rank: MobRanks.Rank?): Tier
	if rank then
		return rank
	elseif def.Elite then
		return "Epic"
	elseif def.Template == "Elite" or MobLoot.EventLeaders[def.Id] then
		return "Rare"
	end
	return "Normal"
end

-- Lista del mob en esa columna, sin las líneas de 0%. Vacía si no tiene botín.
-- Un élite con nombre da el Raro seguro solo la primera muerte del día
-- (`repeated` = false); después, con la probabilidad de la columna Raro.
function MobLoot.Lines(def: Mobs.MobDef, tier: Tier, repeated: boolean?): { Line }
	local materials = MobLoot.Materials[def.Id]
	if not materials then
		return {}
	end
	local column = MobLoot.Tiers[tier]
	local rare = if def.Elite and repeated then MobLoot.Tiers.Rare.Rare else column.Rare
	local lines: { Line } = {}
	local function add(kind: any, id: string, chance: number)
		if chance > 0 then
			table.insert(lines, { Kind = kind, Id = id, Chance = chance })
		end
	end
	add("Gold", "Gold", column.Gold)
	add("Material", materials.Main, column.Main)
	add("Material", materials.Scarce, column.Scarce)
	add("Gear", "Common", column.Common)
	add("Gear", "Rare", rare)
	add("Gear", "Epic", column.Epic)
	return lines
end

-- Sortea la lista de un mob de `level` para un jugador.
function MobLoot.Roll(def: Mobs.MobDef, tier: Tier, level: number, repeated: boolean, rng: Random): Drops
	local drops: Drops = { Gold = 0, Gear = {}, Materials = {} }
	for _, line in MobLoot.Lines(def, tier, repeated) do
		if rng:NextNumber() >= line.Chance then
			continue
		end
		if line.Kind == "Gold" then
			local spread = 1 + rng:NextNumber(-MobLoot.GoldSpread, MobLoot.GoldSpread)
			local amount = level * MobLoot.GoldPerLevel * MobLoot.Tiers[tier].GoldScale * spread
			drops.Gold = math.max(1, math.round(amount))
		elseif line.Kind == "Gear" then
			table.insert(drops.Gear, line.Id :: Items.Rarity)
		else
			table.insert(drops.Materials, line.Id)
		end
	end
	return drops
end

for id, materials in MobLoot.Materials do
	assert(Mobs.Mobs[id], `Botín de un mob desconocido: {id}`)
	for _, material in { materials.Main, materials.Scarce } do
		assert(table.find(MobLoot.MaterialOrder, material), `{id}: material desconocido {material}`)
	end
end

return table.freeze(MobLoot)
