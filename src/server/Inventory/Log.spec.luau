--!strict
-- Pruebas de Inventory/Log (mismo formato que Mobs/Threat.spec).

local Log = require(script.Parent.Log)

local function item(id: string): any
	return { Id = id, Slot = "Helmet", Rarity = "Rare", Level = 3, Armor = "Plate" }
end

return function(t: any)
	local expect = t.expect

	t.test("el botín guarda una copia del ítem", function()
		local source = item("a")
		local entry = Log.Entry("Loot", source, "Goblin", 100)
		expect.equal(entry.ItemId, "a")
		expect.equal(entry.Source, "Goblin")
		expect.equal(entry.Time, 100)
		expect.truthy(entry.Item)
		source.Level = 9
		expect.equal((entry.Item :: any).Level, 3)
	end)

	t.test("equipar y quitar guardan solo el Id", function()
		expect.falsy(Log.Entry("Equip", item("a")).Item)
		expect.falsy(Log.Entry("Unequip", item("a")).Item)
	end)

	t.test("suma al final sin tocar la lista original", function()
		local list = { Log.Entry("Loot", item("a")) }
		local result = Log.Append(list, { Log.Entry("Equip", item("a")) })
		expect.equal(#list, 1)
		expect.equal(#result, 2)
		expect.equal(result[2].Kind, "Equip")
	end)

	t.test("al pasarse del tope borra las más viejas", function()
		local list = {}
		for i = 1, 4 do
			table.insert(list, Log.Entry("Loot", item(`i{i}`)))
		end
		local result = Log.Append(list, { Log.Entry("Loot", item("i5")), Log.Entry("Loot", item("i6")) }, 3)
		expect.equal(#result, 3)
		expect.equal(result[1].ItemId, "i4")
		expect.equal(result[3].ItemId, "i6")
	end)

	t.test("no falta nada si el jugador tiene todo", function()
		local list = { Log.Entry("Loot", item("a")), Log.Entry("Equip", item("a")) }
		expect.equal(#Log.Missing(list, { a = true }), 0)
	end)

	t.test("encuentra el ítem ganado que ya no está", function()
		local list = { Log.Entry("Loot", item("a")), Log.Entry("Loot", item("b")) }
		local missing = Log.Missing(list, { a = true })
		expect.equal(#missing, 1)
		expect.equal(missing[1].Id, "b")
	end)

	t.test("lo que no entró por mochila llena no cuenta como perdido", function()
		local list = { Log.Entry("Full", item("a")) }
		expect.equal(#Log.Missing(list, {}), 0)
	end)

	t.test("lo quitado a propósito no cuenta como perdido", function()
		local list = { Log.Entry("Loot", item("a")), Log.Entry("Removed", item("a")) }
		expect.equal(#Log.Missing(list, {}), 0)
	end)

	t.test("un ítem devuelto cuenta como del jugador", function()
		local list = { Log.Entry("Loot", item("a")), Log.Entry("Removed", item("a")), Log.Entry("Returned", item("a")) }
		expect.equal(#Log.Missing(list, {}), 1)
	end)

	t.test("junta los Ids de la mochila y lo puesto", function()
		local owned = Log.Owned({ item("a") }, { Helmet = item("b") })
		expect.truthy(owned.a)
		expect.truthy(owned.b)
		expect.falsy(owned.c)
	end)
end
