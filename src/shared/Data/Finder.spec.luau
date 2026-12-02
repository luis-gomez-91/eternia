--!strict
-- Pruebas de Data/Finder (mismo formato que Mobs/Threat.spec).

local Finder = require(script.Parent.Finder)
local Specs = require(script.Parent.Specs)

local function entry(id: number, role: Finder.Role, at: number, job: string?): Finder.Entry
	return { Id = id, Role = role, At = at, Job = job or "A", Bonus = false }
end

local function roles(group: { Finder.Entry }): string
	local list = {}
	for _, e in group do
		table.insert(list, e.Role:sub(1, 1))
	end
	table.sort(list)
	return table.concat(list)
end

return function(t: any)
	local expect = t.expect

	t.test("el rol sale de la especialización y Apoyo cuenta como daño", function()
		local seen = { Tank = false, Healer = false, Damage = false }
		for id, spec in Specs.Specs do
			local role = Finder.RoleOf(id)
			seen[role] = true
			if spec.Role == "Tank" or spec.Role == "Healer" then
				expect.equal(role, spec.Role)
			else
				expect.equal(role, "Damage")
			end
		end
		expect.truthy(seen.Tank and seen.Healer and seen.Damage)
		expect.equal(Finder.RoleOf(nil), "Damage")
		expect.equal(Finder.RoleOf("NoExiste"), "Damage")
	end)

	t.test("tank y sanador faltan cuando hay pocos frente al daño", function()
		expect.truthy(Finder.Scarce({}, "Tank"))
		expect.truthy(Finder.Scarce({}, "Healer"))
		expect.falsy(Finder.Scarce({}, "Damage"))
		local queue = { entry(1, "Damage", 0), entry(2, "Damage", 0), entry(3, "Tank", 0) }
		expect.falsy(Finder.Scarce(queue, "Tank")) -- 1 tank para 2 de daño: alcanza
		expect.truthy(Finder.Scarce(queue, "Healer"))
		table.insert(queue, entry(4, "Damage", 0))
		expect.truthy(Finder.Scarce(queue, "Tank")) -- 1 tank para 3 de daño: piden 2
	end)

	t.test("arma 1 tank, 1 sanador y 2 de daño aunque lleguen al final", function()
		local queue = {
			entry(1, "Damage", 1),
			entry(2, "Damage", 2),
			entry(3, "Damage", 3),
			entry(4, "Tank", 4),
			entry(5, "Healer", 5),
		}
		local group = Finder.Pick(queue, 6, "Hard")
		expect.truthy(group)
		expect.equal(roles(group :: any), "DDHT")
		expect.equal((group :: any)[3].Id, 1) -- los de daño, por orden de llegada
	end)

	t.test("normal con 4 arranca sin roles; con menos, tras la espera", function()
		local four = { entry(1, "Damage", 0), entry(2, "Damage", 0), entry(3, "Damage", 0), entry(4, "Damage", 0) }
		expect.truthy(Finder.Pick(four, 1, "Normal"))
		local two = { entry(1, "Damage", 0), entry(2, "Tank", 5) }
		expect.falsy(Finder.Pick(two, Finder.FillWait - 1, "Normal"))
		local group = Finder.Pick(two, Finder.FillWait, "Normal")
		expect.truthy(group)
		expect.equal(#(group :: any), 2)
		-- Solo no arranca en producción, y sí en Studio (mínimo 1, espera corta).
		local one = { entry(1, "Damage", 0) }
		expect.falsy(Finder.Pick(one, 100, "Normal"))
		expect.truthy(Finder.Pick(one, 3, "Normal", 3, 1))
	end)

	t.test("difícil pide 4 y tank y sanador, salvo que la espera sea larga", function()
		local queue = { entry(1, "Damage", 0), entry(2, "Damage", 0), entry(3, "Damage", 0), entry(4, "Damage", 0) }
		expect.falsy(Finder.Pick(queue, Finder.HardRelax - 1, "Hard"))
		expect.truthy(Finder.Pick(queue, Finder.HardRelax, "Hard"))
		local three = { entry(1, "Tank", 0), entry(2, "Healer", 0), entry(3, "Damage", 0) }
		expect.falsy(Finder.Pick(three, 1000, "Hard")) -- con menos de 4 nunca
	end)

	t.test("el servidor que arma los grupos es el de menor JobId", function()
		expect.equal(Finder.Matcher({ entry(1, "Damage", 0, "b"), entry(2, "Tank", 0, "a") }), "a")
		expect.equal(Finder.Matcher({}), nil)
	end)

	t.test("la espera por abandonar dura 15 minutos y baja con el tiempo", function()
		local until_ = Finder.BanUntil(1000)
		expect.equal(until_, 1000 + 900)
		expect.equal(Finder.Remaining(until_, 1000), 900)
		expect.equal(Finder.Remaining(until_, 1000 + 899.5), 1)
		expect.equal(Finder.Remaining(until_, 2000), 0)
	end)

	t.test("el bono sube el oro y suma una pieza solo con el rol que faltaba", function()
		local gold, items = Finder.BonusReward(160, 1, true)
		expect.equal(gold, 240)
		expect.equal(items, 2)
		gold, items = Finder.BonusReward(160, 1, false)
		expect.equal(gold, 160)
		expect.equal(items, 1)
	end)
end
