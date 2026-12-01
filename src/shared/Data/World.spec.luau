--!strict
-- Pruebas de Data/World (mismo formato que Mobs/Threat.spec): que los datos del
-- mundo estén bien armados.

local Mobs = require(script.Parent.Mobs)
local World = require(script.Parent.World)

return function(t: any)
	local expect = t.expect

	t.test("cada sitio usa un mob que existe", function()
		for _, subarea in World.Subareas do
			for _, spawn in subarea.Spawns do
				expect.truthy(Mobs.Mobs[spawn.Mob] ~= nil)
			end
		end
	end)

	t.test("los mobs comunes quedan dentro de la banda de su subárea", function()
		for _, subarea in World.Subareas do
			for _, spawn in subarea.Spawns do
				if not Mobs.Mobs[spawn.Mob].Boss then
					expect.truthy(spawn.Level >= subarea.MinLevel and spawn.Level <= subarea.MaxLevel)
				end
			end
		end
	end)

	t.test("las subáreas caen dentro de los niveles de su zona", function()
		for _, zone in World.Zones do
			for _, subarea in zone.Subareas do
				expect.truthy(subarea.MinLevel >= zone.MinLevel and subarea.MaxLevel <= zone.MaxLevel)
				expect.truthy(subarea.MinLevel <= subarea.MaxLevel)
			end
		end
	end)

	t.test("cada portal de la ciudad lleva a una zona con entrada", function()
		for _, portal in World.CityDef.Portals do
			expect.truthy(World.Entry(portal.Zone) ~= nil)
		end
	end)

	t.test("la entrada del Bosque Sombrío es el Claro del Molino", function()
		local entry = World.Entry("Shadowwood")
		expect.equal(entry and entry.Id, "MillClearing")
		expect.equal(World.Entry("Nowhere"), nil)
	end)
end
