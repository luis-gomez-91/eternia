--!strict
-- Pruebas de Mobs/FightLog. Devuelve una función que recibe `t` con
-- t.test(nombre, fn) y t.expect (equal, truthy, falsy).

local FightLog = require(script.Parent.FightLog)

return function(t: any)
	local expect = t.expect

	t.test("cuenta los ataques por objetivo y su parte", function()
		local log = FightLog.new(0)
		FightLog.Attack(log, "tank")
		FightLog.Attack(log, "tank")
		FightLog.Attack(log, "tank")
		FightLog.Attack(log, "mage")
		expect.equal(log.attackTotal, 4)
		expect.equal(log.attacks.tank, 3)
		expect.equal(FightLog.AttackShare(log, "tank"), 0.75)
		expect.equal(FightLog.AttackShare(log, "healer"), 0)
	end)

	t.test("sin ataques la parte es 0", function()
		local log = FightLog.new(0)
		expect.equal(FightLog.AttackShare(log, "tank"), 0)
	end)

	t.test("cuenta los cambios de objetivo", function()
		local log = FightLog.new(0)
		FightLog.Attack(log, "tank")
		FightLog.Attack(log, "mage")
		FightLog.Attack(log, "mage")
		FightLog.Attack(log, "tank")
		expect.equal(log.swaps, 2)
	end)

	t.test("suma daño, recibido, curado y muertes por miembro", function()
		local log = FightLog.new(0)
		FightLog.Damage(log, "mage", 100)
		FightLog.Damage(log, "mage", 50)
		FightLog.Hurt(log, "tank", 30)
		FightLog.Heal(log, "healer", 20)
		FightLog.Death(log, "tank")
		expect.equal(log.damage.mage, 150)
		expect.equal(log.taken.tank, 30)
		expect.equal(log.healed.healer, 20)
		expect.equal(log.deaths.tank, 1)
		expect.equal(#log.members, 3)
	end)

	t.test("el resumen lleva una línea por miembro", function()
		local log = FightLog.new(10)
		FightLog.Attack(log, "tank")
		FightLog.Heal(log, "healer", 40)
		local text = FightLog.Summary(log, 30, "muerto", function(who)
			return who
		end)
		local lines = string.split(text, "\n")
		expect.equal(#lines, 3)
		expect.truthy(string.find(lines[1], "20.0 s", 1, true))
		expect.truthy(string.find(lines[2], "tank: ataques 1 (100%)", 1, true))
		expect.truthy(string.find(lines[3], "curado 40 (2.0/s)", 1, true))
	end)
end
