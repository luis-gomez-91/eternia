--!strict
-- Ícono de cada tipo de equipo (PNG en assets/icons/items, ids en
-- assets/icons/uploaded.json). Mientras no haya un ícono propio por tipo, cada
-- uno usa el de una pieza única de jefe; la rareza la dice el borde. Los únicos
-- tienen el suyo (Unique).

local ItemIcons = {}

-- Casco, hombreras, pechera, guantes y botas, por tipo de armadura.
ItemIcons.Armor = {
	Helmet = {
		Plate = "rbxassetid://91608835077909",
		Leather = "rbxassetid://92514396685384",
		Cloth = "rbxassetid://129258519598268",
	},
	Shoulders = {
		Plate = "rbxassetid://125598718272463",
		Leather = "rbxassetid://133065576812284",
		Cloth = "rbxassetid://132073498994842",
	},
	Chest = {
		Plate = "rbxassetid://90324552828517",
		Leather = "rbxassetid://70554555364629",
		Cloth = "rbxassetid://128464725803444",
	},
	Gloves = {
		Plate = "rbxassetid://137142905148120",
		Leather = "rbxassetid://90226698903384",
		Cloth = "rbxassetid://71414410021339",
	},
	Boots = {
		Plate = "rbxassetid://117155653542871",
		Leather = "rbxassetid://121384956819920",
		Cloth = "rbxassetid://125138577605833",
	},
} :: { [string]: { [string]: string } }

-- El arma de cada clase, las otras que usa (Items.ClassWeapons) y las secundarias
-- de los hechiceros (Items.Focuses).
ItemIcons.Weapon = {
	Warrior = "rbxassetid://129710068915873",
	Greatsword = "rbxassetid://99918804050363",
	Axe = "rbxassetid://125526334966556",
	GreatAxe = "rbxassetid://133479870215833",
	Paladin = "rbxassetid://109398936709100",
	Hammer = "rbxassetid://129812538030823",
	Ranger = "rbxassetid://84585595817462",
	Mage = "rbxassetid://112143760765987",
	Priest = "rbxassetid://79241566108156",
	Warlock = "rbxassetid://109930181664774",
	Crossbow = "rbxassetid://135990814421140",
	Staff = "rbxassetid://121252457160226",
	Wand = "rbxassetid://112122749730549",
	Dagger = "rbxassetid://115435119459364",
	Mace = "rbxassetid://109398936709100",
	Book = "rbxassetid://126986172646832",
	Orb = "rbxassetid://125496352901871",
} :: { [string]: string }

ItemIcons.Shield = "rbxassetid://126528321325013"
ItemIcons.Amulet = "rbxassetid://129048950197190"

-- Objetos únicos de jefes (Data/Uniques), por Id.
ItemIcons.Unique = {
	HunterClothHat = "rbxassetid://129258519598268",
	HunterClothMitts = "rbxassetid://71414410021339",
	HunterLeatherGloves = "rbxassetid://90226698903384",
	HunterLeatherHood = "rbxassetid://92514396685384",
	HunterPendant = "rbxassetid://129048950197190",
	HunterPlateGauntlets = "rbxassetid://137142905148120",
	HunterPlateHelm = "rbxassetid://91608835077909",
	SpiderBook = "rbxassetid://137380545171804",
	SpiderClothSandals = "rbxassetid://71670442404154",
	SpiderDagger = "rbxassetid://73958562542885",
	SpiderLeatherBoots = "rbxassetid://116950224580135",
	SpiderPlateBoots = "rbxassetid://71171037728543",
	SpiderShield = "rbxassetid://126528321325013",
	SpiderWand = "rbxassetid://109930181664774",
	KragBow = "rbxassetid://84585595817462",
	KragClothRobe = "rbxassetid://128464725803444",
	KragGreatsword = "rbxassetid://99918804050363",
	KragLeatherChest = "rbxassetid://70554555364629",
	KragMace = "rbxassetid://109398936709100",
	KragPlateChest = "rbxassetid://90324552828517",
	KragSeal = "rbxassetid://89527389885614",
	KragStaff = "rbxassetid://112143760765987",
	SandGuardClothHat = "rbxassetid://73809122933578",
	SandGuardClothMitts = "rbxassetid://107651756744710",
	SandGuardLeatherGloves = "rbxassetid://96748648642474",
	SandGuardLeatherHood = "rbxassetid://123044249832883",
	SandGuardPendant = "rbxassetid://89886742975781",
	SandGuardPlateGauntlets = "rbxassetid://138638464337270",
	SandGuardPlateHelm = "rbxassetid://132561670536861",
	PriestessBook = "rbxassetid://126986172646832",
	PriestessClothSandals = "rbxassetid://125138577605833",
	PriestessDagger = "rbxassetid://115435119459364",
	PriestessLeatherBoots = "rbxassetid://121384956819920",
	PriestessPlateBoots = "rbxassetid://117155653542871",
	PriestessShield = "rbxassetid://85126469773723",
	PriestessWand = "rbxassetid://112122749730549",
	PharaohBow = "rbxassetid://140090500102747",
	PharaohClothRobe = "rbxassetid://93853835095164",
	PharaohGreatsword = "rbxassetid://139478001436767",
	PharaohLeatherChest = "rbxassetid://96642807767563",
	PharaohMace = "rbxassetid://124214980747421",
	PharaohPlateChest = "rbxassetid://118455838471106",
	PharaohSeal = "rbxassetid://96967284754514",
	PharaohStaff = "rbxassetid://79241566108156",
} :: { [string]: string }

-- Materiales del herrero (Data/MobLoot.MaterialOrder), por Id, y la moneda de
-- las mazmorras, que se muestra con ellos (PNG en assets/icons/materials).
ItemIcons.Material = {
	RoughHide = "rbxassetid://83072944272923",
	SoftChitin = "rbxassetid://81238017968510",
	CoarseCloth = "rbxassetid://115250873894592",
	MossyShard = "rbxassetid://81765255293601",
	HardChitin = "rbxassetid://140692428873284",
	FineCloth = "rbxassetid://104091378238612",
	SealedWraps = "rbxassetid://72663208252291",
	Fang = "rbxassetid://98697977602890",
	Venom = "rbxassetid://113204685877916",
	Scrap = "rbxassetid://88584524704943",
	AncientDust = "rbxassetid://86242883708037",
	Core = "rbxassetid://99949848576802",
} :: { [string]: string }

ItemIcons.Insignias = "rbxassetid://95687406764342"

function ItemIcons.Of(item: {
	Slot: string,
	Class: string?,
	Weapon: string?,
	Armor: string?,
	Unique: string?,
}): string
	local unique = ItemIcons.Unique[item.Unique or ""]
	if unique then
		return unique
	elseif item.Slot == "MainHand" or (item.Slot == "OffHand" and item.Weapon) then
		return ItemIcons.Weapon[item.Weapon or item.Class or ""] or ""
	elseif item.Slot == "OffHand" then
		return ItemIcons.Shield
	elseif item.Slot == "Amulet" then
		return ItemIcons.Amulet
	end
	local byArmor = ItemIcons.Armor[item.Slot]
	return (byArmor and byArmor[item.Armor or ""]) or ""
end

return ItemIcons
