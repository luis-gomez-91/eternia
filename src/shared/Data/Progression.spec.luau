--!strict
-- Pruebas de Data/Progression (mismo formato que Mobs/Threat.spec): escala de
-- los mobs por nivel, XP por nivel y color de dificultad.

local Progression = require(script.Parent.Progression)

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return function(t: any)
	local expect = t.expect

	t.test("en su nivel base el mob no cambia", function()
		expect.equal(Progression.MobScale(4, 4), 1)
	end)

	t.test("la vida y el daño suben 12% por nivel, compuesto", function()
		expect.truthy(near(Progression.MobScale(1, 2), 1.12))
		expect.truthy(near(Progression.MobScale(1, 3), 1.12 * 1.12))
		expect.truthy(near(Progression.MobScale(3, 1), 1 / (1.12 * 1.12)))
	end)

	t.test("la XP de un mob común sigue 15 + 4 × nivel", function()
		expect.equal(Progression.MobXp(23, 2, 2), 23)
		expect.equal(Progression.MobXp(23, 2, 9), 51)
		expect.equal(Progression.MobXp(27, 3, 1), 19)
	end)

	t.test("la XP de un jefe escala en la misma proporción", function()
		expect.equal(Progression.MobXp(150, 5, 5), 150)
		expect.equal(Progression.MobXp(150, 5, 6), math.round(150 * 39 / 35))
	end)

	t.test("un mob gris no da XP", function()
		expect.equal(Progression.KillXp(23, 2, 7), 0)
		expect.equal(Progression.KillXp(23, 2, 6), 23)
	end)

	t.test("colores de dificultad por diferencia de nivel", function()
		expect.equal(Progression.Difficulty(1, 6), "Gray")
		expect.equal(Progression.Difficulty(2, 6), "Green")
		expect.equal(Progression.Difficulty(3, 6), "Green")
		expect.equal(Progression.Difficulty(4, 6), "Yellow")
		expect.equal(Progression.Difficulty(6, 6), "Yellow")
		expect.equal(Progression.Difficulty(8, 6), "Yellow")
		expect.equal(Progression.Difficulty(9, 6), "Orange")
		expect.equal(Progression.Difficulty(10, 6), "Orange")
		expect.equal(Progression.Difficulty(11, 6), "Red")
	end)

	t.test("gris y sin XP coinciden", function()
		for gap = -8, 8 do
			local gray = Progression.Difficulty(10 + gap, 10) == "Gray"
			expect.equal(gray, Progression.KillXp(20, 10 + gap, 10) == 0)
		end
	end)
end
