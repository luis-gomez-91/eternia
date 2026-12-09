--!strict
-- Pruebas de Data/Items: reglas por rareza del botín en el suelo y de tirar.

local Items = require(script.Parent.Items)

return function(t: any)
	local expect = t.expect

	local function item(rarity: Items.Rarity): Items.Item
		return { Id = "x", Slot = "Chest", Rarity = rarity, Level = 1, Armor = "Plate" }
	end

	t.test("desde Épico el botín se nota (haz alto y aviso a los cercanos)", function()
		expect.falsy(Items.Notable(item("Common")))
		expect.falsy(Items.Notable(item("Rare")))
		expect.truthy(Items.Notable(item("Epic")))
		expect.truthy(Items.Notable(item("Legendary")))
	end)

	t.test("desde Raro tirar pide confirmación", function()
		expect.falsy(Items.ConfirmDiscard(item("Common")))
		expect.truthy(Items.ConfirmDiscard(item("Rare")))
		expect.truthy(Items.ConfirmDiscard(item("Epic")))
		expect.truthy(Items.ConfirmDiscard(item("Legendary")))
	end)

	t.test("el candado vuelve igual a la mochila al quitarse", function()
		local weapon: Items.Item = { Id = "w", Slot = "MainHand", Rarity = "Rare", Level = 5, Class = "Warrior" }
		weapon.Locked = true
		expect.truthy(Items.ToBag(Items.ToOffHand(weapon)).Locked)
	end)
end
