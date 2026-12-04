--!strict
-- Pruebas de Data/Gear: contra la tabla de fichas/niveles.md.

local Gear = require(script.Parent.Gear)

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local function set(level: number): { any }
	local pieces = {}
	for _, slot in Gear.SlotOrder do
		table.insert(pieces, { Slot = slot, Rarity = "Common", Level = level })
	end
	return pieces
end

return function(t: any)
	local expect = t.expect

	t.test("el set Común completo cuadra con la tabla de niveles", function()
		expect.equal(Gear.TotalStats(1, "Plate", set(1)).Main, 14.4)
		expect.equal(Gear.TotalStats(1, "Plate", set(1)).Health, 155)
		expect.equal(Gear.TotalStats(1, "Cloth", set(1)).Health, 125)
		expect.equal(math.floor(Gear.TotalStats(50, "Plate", set(50)).Main + 0.5), 625)
		expect.equal(Gear.TotalStats(50, "Plate", set(50)).Health, 6731)
	end)

	t.test("la armadura del set depende del tipo", function()
		expect.truthy(near(Gear.TotalStats(20, "Plate", set(20)).Armor, 0.25))
		expect.truthy(near(Gear.TotalStats(20, "Leather", set(20)).Armor, 0.15))
		expect.truthy(near(Gear.TotalStats(20, "Cloth", set(20)).Armor, 0.08))
		expect.truthy(Gear.TotalStats(30, "Plate", set(20)).Armor < 0.25)
	end)

	t.test("dos manos vale lo mismo que las dos ranuras y anula la secundaria", function()
		local two = { { Slot = "MainHand", Rarity = "Common", Level = 1, TwoHand = true } }
		local both = {
			{ Slot = "MainHand", Rarity = "Common", Level = 1 },
			{ Slot = "OffHand", Rarity = "Common", Level = 1 },
		}
		expect.equal(Gear.TotalStats(1, "Plate", two).Main, Gear.TotalStats(1, "Plate", both).Main)
		table.insert(two, { Slot = "OffHand", Rarity = "Legendary", Level = 1 })
		expect.equal(Gear.TotalStats(1, "Plate", two).Main, 12)
	end)

	t.test("el escudo da Armadura y Aguante, y no stat principal", function()
		local shield = { { Slot = "OffHand", Rarity = "Common", Level = 1, Shield = true } }
		expect.equal(Gear.TotalStats(1, "Plate", shield).Main, 10)
		expect.equal(Gear.TotalStats(1, "Plate", shield).Stamina, 12.5)
		expect.truthy(near(Gear.TotalStats(1, "Plate", shield).Armor, 0.1))
	end)

	t.test("crítico y celeridad no crecen con el nivel y tienen tope", function()
		expect.equal(Gear.TotalStats(1, "Plate", set(1)).Crit, 8)
		expect.equal(Gear.TotalStats(50, "Plate", set(50)).Crit, 8)
		expect.equal(Gear.TotalStats(50, "Plate", set(50)).Haste, 3)
		local many = {}
		for _ = 1, 40 do
			table.insert(many, { Slot = "Amulet", Rarity = "Legendary", Level = 1 })
		end
		expect.equal(Gear.TotalStats(1, "Plate", many).Crit, 50)
		expect.equal(Gear.TotalStats(1, "Plate", many).Haste, 30)
	end)

	t.test("el maná máximo sube con el Intelecto del equipo y no con el nivel", function()
		local bare = Gear.TotalStats(50, "Cloth", {}).Main
		expect.equal(Gear.MaxMana(150, 10, 1), 150)
		expect.equal(Gear.MaxMana(150, bare, 50), 150)
		expect.equal(Gear.MaxMana(150, Gear.TotalStats(1, "Cloth", set(1)).Main, 1), 183)
		expect.equal(Gear.MaxMana(150, Gear.TotalStats(50, "Cloth", set(50)).Main, 50), 183)
	end)

	t.test("el daño sale de la stat principal", function()
		expect.truthy(near(Gear.DamageScale(Gear.TotalStats(1, "Plate", set(1))), 1.44))
	end)

	t.test("el equipo guardado conserva todo y el arma pasa a la mano principal", function()
		local old = { Id = "a", Slot = "Weapon", Rarity = "Epic", Level = 7, Class = "Mage" }
		local new = Gear.Migrate(old)
		expect.equal(new.Slot, "MainHand")
		expect.equal(new.Rarity, "Epic")
		expect.equal(new.Level, 7)
		expect.equal(new.Id, "a")
		expect.equal(old.Slot, "Weapon")
		expect.equal(Gear.Migrate({ Slot = "Boots" }).Slot, "Boots")
	end)
end
