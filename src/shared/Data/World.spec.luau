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

	t.test("la plaza tiene un portal por zona, de nivel 1, 10, 20, 30 y 40", function()
		local levels = {}
		for _, portal in World.CityDef.Portals do
			table.insert(levels, portal.Level)
		end
		expect.equal(table.concat(levels, ","), "1,10,20,30,40")
		for zoneId, zone in World.Zones do
			local found = false
			for _, portal in World.CityDef.Portals do
				if portal.Zone == zoneId then
					found = true
					expect.equal(portal.Level, zone.MinLevel)
				end
			end
			expect.truthy(found)
		end
	end)

	t.test("un portal se abre desde su nivel y solo si la zona existe", function()
		local shadowwood = World.CityDef.Portals[1]
		expect.truthy(World.PortalOpen(shadowwood, 1))
		local soon: World.PortalDef = { Zone = "Nowhere", Level = 1, Accent = Color3.new(), Position = Vector3.zero }
		expect.equal(World.PortalBuilt(soon), false)
		expect.equal(World.PortalOpen(soon, 50), false)
		local locked: World.PortalDef =
			{ Zone = "Shadowwood", Level = 10, Accent = Color3.new(), Position = Vector3.zero }
		expect.equal(World.PortalOpen(locked, 9), false)
		expect.truthy(World.PortalOpen(locked, 10))
	end)

	t.test("el aviso de portal solo sale al cruzar su nivel", function()
		expect.equal(#World.PortalsOpenedBetween(1, 50), 0) -- el del Bosque ya estaba abierto
		expect.equal(#World.PortalsOpenedBetween(2, 3), 0)
		-- Con un portal nuevo armado, se avisa una sola vez al llegar a su nivel.
		local entry = World.Entry("Shadowwood")
		World.Zones.RedSands = { Id = "RedSands", MinLevel = 10, MaxLevel = 20, Subareas = { entry :: any } }
		local ok, err = pcall(function()
			expect.equal(table.concat(World.PortalsOpenedBetween(9, 10), ","), "RedSands")
			expect.equal(#World.PortalsOpenedBetween(10, 11), 0)
			expect.equal(table.concat(World.PortalsOpenedBetween(5, 12), ","), "RedSands")
		end)
		World.Zones.RedSands = nil
		assert(ok, err)
	end)

	t.test("los lugares y los muñecos quedan sobre la terraza", function()
		local city = World.CityDef
		local flat = Vector3.new(1, 0, 1)
		local seen = {}
		for _, place in city.Places do
			expect.equal(seen[place.Id], nil)
			seen[place.Id] = true
			if place.Id ~= "Dock" then
				expect.truthy(((place.Position - city.Center) * flat).Magnitude <= city.Radius - 10)
			end
		end
		for _, id in { "Blacksmith", "Shop", "ClassMaster", "DungeonBoard", "Practice", "Wardrobe", "Dock" } do
			expect.truthy(seen[id])
		end
		expect.equal(#city.Dummies, 3)
		for _, position in city.Dummies do
			expect.truthy(((position - city.Center) * flat).Magnitude <= city.Radius - 10)
		end
		for _, portal in city.Portals do
			expect.truthy(((portal.Position - city.Center) * flat).Magnitude <= city.Radius - 10)
		end
	end)

	t.test("la entrada del Bosque Sombrío es el Claro del Molino", function()
		local entry = World.Entry("Shadowwood")
		expect.equal(entry and entry.Id, "MillClearing")
		expect.equal(World.Entry("Nowhere"), nil)
	end)

	t.test("en la ciudad solo se pelea en la zona de práctica, que cubre los muñecos", function()
		local city = World.CityDef
		local practice = city.Practice
		for _, position in city.Dummies do
			expect.truthy(World.CombatAllowed(World.City, position))
		end
		expect.falsy(World.CombatAllowed(World.City, city.Spawn))
		expect.falsy(World.CombatAllowed(World.City, city.PortalPlaza))
		-- Ningún otro lugar de la ciudad queda dentro de la zona de práctica.
		for _, placeDef in city.Places do
			if placeDef.Id ~= "Practice" then
				expect.falsy(World.CombatAllowed(World.City, placeDef.Position))
			end
		end
		expect.truthy(World.CombatAllowed(World.City, practice.Center))
		-- Fuera de la ciudad se pelea en cualquier lado.
		expect.truthy(World.CombatAllowed("Shadowwood", city.Spawn))
		expect.truthy(World.CombatAllowed(nil, city.Spawn))
	end)

	t.test("el Bosque Sombrío tiene sus 3 subáreas en orden, con bandas seguidas", function()
		local zone = World.Zones.Shadowwood
		local ids = {}
		for i, subarea in zone.Subareas do
			table.insert(ids, subarea.Id)
			if i > 1 then
				expect.equal(subarea.MinLevel, zone.Subareas[i - 1].MaxLevel + 1)
			end
		end
		expect.equal(table.concat(ids, ","), "MillClearing,DeepForest,TempleRuins")
		expect.equal(zone.Subareas[#zone.Subareas].MaxLevel, zone.MaxLevel)
	end)

	t.test("fogatas, tablones, sitios y cofres quedan dentro de su subárea", function()
		local sw = World.Shadowwood
		local bounds = {
			MillClearing = { -49, sw.DeepForestStart },
			DeepForest = { sw.DeepForestStart, sw.RuinsStart },
			TempleRuins = { sw.RuinsStart, sw.RuinsEnd },
		}
		local function inside(id: string, point: Vector3)
			local range = bounds[id]
			expect.truthy(math.abs(point.X) < sw.HalfWidth - 2)
			expect.truthy(point.Z < range[1] and point.Z > range[2])
		end
		for id, subarea in World.Subareas do
			-- La fogata del Claro queda fuera de los muros, donde llega el portal.
			if id ~= "MillClearing" then
				inside(id, subarea.Campfire)
				inside(id, subarea.Board)
			end
			for _, spawn in subarea.Spawns do
				inside(id, spawn.Position)
			end
			for _, chest in subarea.Chests do
				if chest.Id ~= "MillBack" then
					inside(id, chest.Position)
				end
			end
		end
	end)

	t.test("hay 10 cofres escondidos con su oro y su encargo, si piden uno", function()
		local count = 0
		for id, chest in World.Chests do
			count += 1
			expect.equal(chest.Id, id)
			expect.truthy(chest.Gold >= 50 and chest.Gold <= 150)
			expect.truthy(World.SubareaOfChest[id] ~= nil)
		end
		expect.equal(count, 10)
		expect.equal(World.Chests.RootChamber.Requires, "PurifyRoots")
	end)

	t.test("el élite aparece una vez, en su guarida, cada 10 minutos", function()
		local found = 0
		for _, subarea in World.Subareas do
			for _, spawn in subarea.Spawns do
				local def = Mobs.Mobs[spawn.Mob]
				if def.Elite then
					found += 1
					expect.equal(subarea.Id, "DeepForest")
					expect.equal(spawn.Position, World.Shadowwood.Den)
					expect.equal(def.RespawnTime, 600)
					expect.truthy(def.DailyLoot ~= nil)
				end
			end
		end
		expect.equal(found, 1)
	end)

	t.test("las fases del élite bajan en orden y sus llamados existen", function()
		local phases = Mobs.Mobs.GreyFang.Phases :: { any }
		for i = 2, #phases do
			expect.truthy(phases[i].Below < phases[i - 1].Below)
			if phases[i].OnEnter then
				expect.truthy(Mobs.Attacks[phases[i].OnEnter] ~= nil)
			end
		end
		expect.equal(Mobs.Attacks.FangTripleCharge.Repeat, 3)
	end)
end
