--!strict
-- Ícono de cada tipo de equipo (PNG en assets/icons/items, ids en
-- assets/icons/uploaded.json). Mientras no haya un ícono propio por tipo, cada
-- uno usa el de una pieza única de jefe; la rareza la dice el borde.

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

function ItemIcons.Of(item: { Slot: string, Class: string?, Weapon: string?, Armor: string? }): string
	if item.Slot == "MainHand" or (item.Slot == "OffHand" and item.Weapon) then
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
