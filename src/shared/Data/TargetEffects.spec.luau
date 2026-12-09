--!strict
-- Pruebas de Data/TargetEffects (mismo formato que Party.spec).

local TargetEffects = require(script.Parent.TargetEffects)

return function(t: any)
	local expect = t.expect

	t.test("cada efecto del marco tiene el ícono de una habilidad", function()
		for _, list in { TargetEffects.Enemy, TargetEffects.Ally } do
			for _, def in list do
				expect.truthy(string.find(TargetEffects.Icon(def), "^rbxassetid://%d+$") ~= nil)
			end
		end
	end)

	t.test("un atributo no se repite en la misma lista", function()
		for _, list in { TargetEffects.Enemy, TargetEffects.Ally } do
			local seen = {}
			for _, def in list do
				expect.equal(seen[def.Attribute], nil)
				seen[def.Attribute] = true
			end
		end
	end)
end
