--!strict
-- Pruebas de Shared/Loadout (mismo formato que Mobs/Threat.spec): espacios de
-- la barra, puntos y rangos.

local Loadout = require(script.Parent.Loadout)

return function(t: any)
	local expect = t.expect

	t.test("las activas de clase se desbloquean en los niveles 1, 3 y 6", function()
		expect.equal(Loadout.AbilityAt("Warrior", nil, 1, 1), "Cleave")
		expect.equal(Loadout.AbilityAt("Warrior", nil, 2, 2), nil)
		expect.equal(Loadout.AbilityAt("Warrior", nil, 6, 3), "Charge")
	end)

	t.test("sin especialización la definitiva es la de la clase", function()
		expect.equal(Loadout.AbilityAt("Mage", nil, 50, "Ultimate"), "MeteorShower")
	end)

	t.test("una especialización de otra clase no cuenta", function()
		expect.equal(Loadout.Rankables("Warrior", "Mage.Fire", 20)[1], nil)
	end)

	t.test("los puntos empiezan en el nivel 10 y llegan a 41", function()
		expect.equal(Loadout.FreePoints("Warrior", nil, 9, {}), 0)
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 10, {}), 1)
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 50, {}), 41)
	end)

	t.test("una activa empieza en rango 1 y sube con puntos", function()
		local ranks = {}
		expect.equal(Loadout.Rank("Warrior", "Warrior.Arms", 12, ranks, "Cleave"), 1)
		expect.truthy(Loadout.CanRaise("Warrior", "Warrior.Arms", 12, ranks, "Cleave"))
		ranks.Cleave = 3
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 12, ranks), 1)
		ranks.Charge = 2
		expect.falsy(Loadout.CanRaise("Warrior", "Warrior.Arms", 12, ranks, "Cleave"))
	end)

	t.test("no se pasa del rango 5", function()
		expect.falsy(Loadout.CanRaise("Warrior", "Warrior.Arms", 50, { Cleave = 5 }, "Cleave"))
	end)

	t.test("sin especialización no se gastan puntos", function()
		expect.falsy(Loadout.CanRaise("Warrior", nil, 20, {}, "Cleave"))
	end)

	t.test("limpia rangos de habilidades que no tiene o fuera de límite", function()
		local clean = Loadout.Sanitize("Warrior", "Warrior.Arms", 20, { Cleave = 9, Fireball = 3, Charge = 1 })
		expect.equal(clean.Cleave, 5)
		expect.equal(clean.Fireball, nil)
		expect.equal(clean.Charge, nil)
	end)

	t.test("reinicia los rangos si gastan más puntos de los que hay", function()
		local clean = Loadout.Sanitize("Warrior", "Warrior.Arms", 10, { Cleave = 5 })
		expect.equal(clean.Cleave, nil)
	end)

	t.test("cada rango suma 10% de daño", function()
		expect.equal(Loadout.RankMultiplier(1), 1)
		expect.equal(Loadout.RankMultiplier(5), 1.4)
	end)
end
