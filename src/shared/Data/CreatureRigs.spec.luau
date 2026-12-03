--!strict
-- Pruebas de Data/CreatureRigs (mismo formato que Mobs/Threat.spec).

local CreatureRigs = require(script.Parent.CreatureRigs)
local MobMotions = require(script.Parent.MobMotions)

return function(t: any)
	local expect = t.expect

	t.test("los gestos del rig existen y sus claves van en orden", function()
		for _, rig in CreatureRigs.Rigs do
			for name, parts in rig.Gestures do
				expect.truthy(MobMotions.Motions[name])
				for _, motion in parts do
					for _, keys in { motion.Wind, motion.After } do
						local previous = 0
						for _, key in keys do
							expect.truthy(key.T > previous)
							previous = key.T
						end
					end
					for _, key in motion.Wind do
						expect.truthy(key.T <= 1)
					end
				end
			end
		end
	end)

	t.test("el pie apoyado va hacia atrás lo mismo que avanza el mob", function()
		local reach, swing = 2, 30
		local distance = CreatureRigs.CycleDistance(reach, swing)
		for _, phase in { 0, 0.1, 0.25, 0.4 } do
			local angle = CreatureRigs.Step(phase, swing)
			local foot = reach * math.sin(math.rad(angle))
			-- Pie en el mundo: lo que avanzó el cuerpo más su sitio bajo la cadera.
			expect.truthy(math.abs(phase * distance + foot - reach * math.sin(math.rad(swing))) < 1e-6)
		end
	end)

	t.test("el ciclo es continuo y solo levanta el pie al volver", function()
		for _, edge in { 0.5, 1 } do
			local before = CreatureRigs.Step(edge - 1e-6, 30)
			local after = CreatureRigs.Step(edge + 1e-6, 30)
			expect.truthy(math.abs(before - after) < 0.01)
		end
		local _, grounded = CreatureRigs.Step(0.25, 30)
		local _, lifted = CreatureRigs.Step(0.75, 30)
		expect.equal(grounded, 0)
		expect.truthy(lifted > 0.9)
	end)
end
