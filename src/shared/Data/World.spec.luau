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
		expect.equal(#World.PortalsOpenedBetween(1, 9), 0) -- el del Bosque ya estaba abierto
		expect.equal(#World.PortalsOpenedBetween(2, 3), 0)
		-- Se avisa una sola vez, al llegar al nivel del portal.
		expect.equal(table.concat(World.PortalsOpenedBetween(9, 10), ","), "RedSands")
		expect.equal(#World.PortalsOpenedBetween(10, 11), 0)
		expect.equal(table.concat(World.PortalsOpenedBetween(5, 12), ","), "RedSands")
		-- Con un portal nuevo armado (Picos Helados, nivel 20) también.
		local entry = World.Entry("Shadowwood")
		World.Zones.FrozenPeaks = { Id = "FrozenPeaks", MinLevel = 20, MaxLevel = 30, Subareas = { entry :: any } }
		local ok, err = pcall(function()
			expect.equal(table.concat(World.PortalsOpenedBetween(19, 20), ","), "FrozenPeaks")
			expect.equal(#World.PortalsOpenedBetween(20, 21), 0)
		end)
		World.Zones.FrozenPeaks = nil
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
		for id, subarea in World.Subareas do
			local function inside(point: Vector3)
				local found = World.SubareaAt(point)
				expect.equal(found and found.Id, id)
			end
			inside(subarea.Campfire)
			inside(subarea.Board)
			for _, spawn in subarea.Spawns do
				inside(spawn.Position)
			end
			for _, chest in subarea.Chests do
				inside(chest.Position)
			end
		end
	end)

	t.test("el Bosque Sombrío es un mapa abierto con el molino en el medio", function()
		local plan = World.Shadowwood
		local sw = plan.At
		-- El pueblo y el molino son del Claro, cerca del centro.
		expect.equal(World.SubareaAt(plan.Mill).Id, "MillClearing")
		expect.truthy(((plan.Mill - plan.Origin) * Vector3.new(1, 0, 1)).Magnitude < 60)
		-- Las otras dos subáreas quedan a lados distintos (oeste y noreste) y se
		-- tocan entre sí al norte.
		expect.equal(World.SubareaAt(sw(-200, 0)).Id, "DeepForest")
		expect.equal(World.SubareaAt(sw(200, -200)).Id, "TempleRuins")
		expect.equal(World.SubareaAt(sw(-5, -250)).Id, "DeepForest")
		expect.equal(World.SubareaAt(sw(15, -250)).Id, "TempleRuins")
		-- Todo lo que se camina es de alguna subárea; fuera de los bordes, de ninguna.
		for u = -300, 300, 25 do
			for v = -300, 300, 25 do
				local found = World.SubareaAt(sw(u, v))
				expect.truthy(found ~= nil and found.Zone == "Shadowwood")
			end
		end
		expect.equal(World.SubareaAt(sw(0, 340)), nil)
		expect.equal(World.SubareaAt(World.CityDef.Center), nil)
		-- La dificultad sube al alejarse: la puerta de la mazmorra, en las Ruinas.
		expect.equal(World.SubareaAt(plan.DungeonDoor).Id, "TempleRuins")
		expect.equal(World.SubareaAt(plan.Den).Id, "DeepForest")
		expect.equal(World.SubareaAt(plan.OgreClearing).Id, "MillClearing")
	end)

	t.test("el Bosque queda lejos de la ciudad y de las otras zonas", function()
		local plan = World.Shadowwood
		local gap = World.ZoneSpacing
		-- Borde este del Bosque frente al borde oeste de las Arenas Rojas y de la ciudad.
		local east = plan.Origin.X + plan.Half
		expect.truthy(World.RedSands.X - World.RedSands.HalfWidth - east >= gap)
		local city = World.CityDef
		expect.truthy(city.Center.X - city.Radius - east >= gap)
		-- La caída se detecta por debajo del mar de la ciudad y del cauce del río.
		expect.truthy(World.FallLimit < city.Dock.Y - 20)
		expect.truthy(World.FallLimit < plan.WaterBed - 20)
	end)

	t.test("nada del Bosque queda en el agua, salvo el cofre bajo el puente", function()
		local plan = World.Shadowwood
		local function dry(point: Vector3)
			expect.falsy(plan.InWater(point, 15))
		end
		for _, subarea in World.Zones.Shadowwood.Subareas do
			dry(subarea.Campfire)
			dry(subarea.Board)
			for _, spawn in subarea.Spawns do
				dry(spawn.Position)
			end
			for _, chest in subarea.Chests do
				if chest.Id ~= "UnderBridge" then
					dry(chest.Position)
				end
			end
		end
		expect.truthy(plan.InWater(World.Chests.UnderBridge.Position))
		expect.truthy(plan.InWater(plan.Bridge))
	end)

	t.test("hay 10 cofres escondidos por zona con su oro y su encargo, si piden uno", function()
		local count = { Shadowwood = 0, RedSands = 0 }
		local gold = { Shadowwood = { 50, 150 }, RedSands = { 150, 400 } }
		for id, chest in World.Chests do
			local zone = World.Subareas[World.SubareaOfChest[id]].Zone
			count[zone] += 1
			expect.equal(chest.Id, id)
			expect.truthy(chest.Gold >= gold[zone][1] and chest.Gold <= gold[zone][2])
		end
		expect.equal(count.Shadowwood, 10)
		expect.equal(count.RedSands, 10)
		expect.equal(World.Chests.RootChamber.Requires, "PurifyRoots")
		expect.equal(World.Chests.SandCurtain.Requires, "RouteBeacons")
		expect.equal(World.Chests.SealedHall.Requires, "BreakSeals")
	end)

	t.test("el élite aparece una vez, en su guarida, cada 10 minutos", function()
		local found = 0
		for _, subarea in World.Subareas do
			for _, spawn in subarea.Spawns do
				local def = Mobs.Mobs[spawn.Mob]
				if def.Elite then
					found += 1
					local lair = if subarea.Zone == "Shadowwood" then "DeepForest" else "DuneSea"
					expect.equal(subarea.Id, lair)
					expect.equal(
						spawn.Position,
						if subarea.Zone == "Shadowwood" then World.Shadowwood.Den else World.RedSands.Nest
					)
					expect.equal(def.RespawnTime, 600)
					expect.truthy(def.DailyLoot ~= nil)
				end
			end
		end
		expect.equal(found, 2)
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

	t.test("las Arenas Rojas tienen sus 3 subáreas en orden, del 10 al 20", function()
		local zone = World.Zones.RedSands
		local ids = {}
		for i, subarea in zone.Subareas do
			table.insert(ids, subarea.Id)
			if i > 1 then
				expect.equal(subarea.MinLevel, zone.Subareas[i - 1].MaxLevel + 1)
			end
		end
		expect.equal(table.concat(ids, ","), "SaltOasis,DuneSea,BuriedCity")
		expect.equal(zone.Subareas[1].MinLevel, 10)
		expect.equal(zone.Subareas[3].MaxLevel, 20)
		expect.equal(World.Entry("RedSands").Id, "SaltOasis")
	end)

	t.test("los sitios y cofres de las Arenas Rojas quedan dentro de su plano", function()
		local plan = World.RedSands
		for _, subarea in World.Zones.RedSands.Subareas do
			for _, spawn in subarea.Spawns do
				expect.truthy(math.abs(spawn.Position.X - plan.X) <= plan.HalfWidth)
				expect.truthy(spawn.Position.Z < -50 and spawn.Position.Z > plan.CityEnd)
			end
			for _, chest in subarea.Chests do
				expect.truthy(math.abs(chest.Position.X - plan.X) <= plan.HalfWidth)
			end
		end
		expect.equal(
			#World.Zones.RedSands.Subareas[1].Chests
				+ #World.Zones.RedSands.Subareas[2].Chests
				+ #World.Zones.RedSands.Subareas[3].Chests,
			10
		)
	end)
end
