--!strict
-- Pruebas de Data/GearLooks: escalones, rareza y casco oculto.

local GearLooks = require(script.Parent.GearLooks)

return function(t: any)
	local expect = t.expect
	local worn = {
		{ Slot = "Helmet", Armor = "Plate", Level = 5, Rarity = "Common" },
		{ Slot = "Chest", Armor = "Plate", Level = 40, Rarity = "Epic" },
		{ Slot = "MainHand", Class = "Warrior", Level = 20, Rarity = "Rare" },
	}

	t.test("el escalón sale del nivel del ítem", function()
		expect.equal(GearLooks.Tier(19), 1)
		expect.equal(GearLooks.Tier(20), 2)
		expect.equal(GearLooks.Tier(39), 2)
		expect.equal(GearLooks.Tier(40), 3)
	end)

	t.test("cada pieza lleva el tinte de su rareza", function()
		local text = GearLooks.Describe(worn)
		expect.equal(text, "Chest.Plate.3.Epic,Helmet.Plate.1.Common,MainHand.Warrior.2.Rare")
		local parts, slots = GearLooks.Parts(text)
		expect.equal(parts[1].Model, "PlateChest3")
		expect.equal(parts[1].Tint, GearLooks.Tints.Epic)
		expect.equal(parts[2].Tint, nil)
		expect.truthy(slots.Chest and slots.Helmet)
		expect.equal(GearLooks.Held(text)[1].Tint, GearLooks.Tints.Rare)
	end)

	t.test("el casco se puede ocultar", function()
		local _, slots = GearLooks.Parts(GearLooks.WithoutHelmet(GearLooks.Describe(worn)))
		expect.equal(slots.Helmet, nil)
		expect.truthy(slots.Chest)
	end)
end
