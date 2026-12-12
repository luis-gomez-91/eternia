--!strict
-- Pruebas de Shared/Targeting: el cambio de objetivo con T.

local Targeting = require(script.Parent.Targeting)

return function(t: any)
	local expect = t.expect

	t.test("cambiar recorre a todos aunque la lista se reordene", function()
		local chosen = {}
		local current = "a"
		local seen = { a = true }
		-- Cada pulsación pone al actual primero y al anterior segundo, como al
		-- girar la cámara hacia el elegido: antes saltaba entre esos dos.
		local orders = { { "a", "b", "c", "d" }, { "b", "a", "c", "d" }, { "c", "b", "a", "d" } }
		for _, order in orders do
			current = Targeting.Next(order, current, chosen) :: string
			seen[current] = true
		end
		expect.equal(seen.b and seen.c and seen.d, true)
	end)

	t.test("al terminar la vuelta empieza otra sin repetir el actual", function()
		local chosen = {}
		local list = { "a", "b", "c" }
		local current = Targeting.Next(list, "a", chosen)
		current = Targeting.Next(list, current, chosen)
		expect.equal(current, "c")
		expect.equal(Targeting.Next(list, current, chosen), "a")
		expect.equal(Targeting.Next(list, "a", chosen), "b")
	end)

	t.test("con uno solo se queda en él, y sin actual elige el mejor", function()
		expect.equal(Targeting.Next({ "a" }, "a", {}), "a")
		expect.equal(Targeting.Next({ "a", "b" }, nil, {}), "a")
		expect.equal(Targeting.Next({}, "a", {}), nil)
	end)
end
