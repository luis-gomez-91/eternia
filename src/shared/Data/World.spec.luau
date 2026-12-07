--!strict
-- Pruebas de Data/World (mismo formato que Mobs/Threat.spec): que los datos del
-- mundo estén bien armados.

local Locale = require(script.Parent.Parent.Locale)
local MobLoot = require(script.Parent.MobLoot)
local Mobs = require(script.Parent.Mobs)
local Quests = require(script.Parent.Quests)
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
			for _, campfire in subarea.ExtraCampfires or {} do
				inside(campfire)
			end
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

	t.test("cada zona queda lejos de la ciudad y de las otras zonas", function()
		local gap = World.ZoneSpacing
		local city = World.CityDef
		local plans = { World.Shadowwood, World.RedSands }
		-- Distancia de borde a borde entre el cuadrado de una zona y un punto
		-- con su radio (la ciudad) o el cuadrado de otra zona.
		local function apart(plan: any, center: Vector3, half: number): number
			local dx = math.max(0, math.abs(plan.Origin.X - center.X) - plan.Half - half)
			local dz = math.max(0, math.abs(plan.Origin.Z - center.Z) - plan.Half - half)
			return math.sqrt(dx * dx + dz * dz)
		end
		for i, plan in plans do
			expect.truthy(apart(plan, city.Center, city.Radius) >= gap)
			for j = i + 1, #plans do
				expect.truthy(apart(plan, plans[j].Origin, plans[j].Half) >= gap)
			end
			-- La caída se detecta por debajo del agua hundida de la zona.
			expect.truthy(World.FallLimit < plan.WaterBed - 20)
		end
		expect.truthy(World.FallLimit < city.Dock.Y - 20)
	end)

	t.test("nada queda en el agua, salvo el cofre bajo el puente del Bosque", function()
		for zoneId, plan in { Shadowwood = World.Shadowwood, RedSands = World.RedSands } do
			local function dry(point: Vector3)
				expect.falsy(plan.InWater(point, 15))
			end
			for _, subarea in World.Zones[zoneId].Subareas do
				dry(subarea.Campfire)
				dry(subarea.Board)
				for _, campfire in subarea.ExtraCampfires or {} do
					dry(campfire)
				end
				for _, spawn in subarea.Spawns do
					dry(spawn.Position)
				end
				for _, chest in subarea.Chests do
					if chest.Id ~= "UnderBridge" then
						dry(chest.Position)
					end
				end
			end
		end
		expect.truthy(World.Shadowwood.InWater(World.Chests.UnderBridge.Position))
		expect.truthy(World.Shadowwood.InWater(World.Shadowwood.Bridge))
		expect.truthy(World.RedSands.InWater(World.RedSands.Well))
		expect.truthy(World.RedSands.InWater(World.RedSands.SmallOasis))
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
					expect.equal(MobLoot.TierOf(def), "Epic")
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

	t.test("las Arenas Rojas son un mapa abierto con el Oasis de Sal en el medio", function()
		local plan = World.RedSands
		local rs = plan.At
		-- El pueblo (pozo, carretas y fogata del portal) es del Oasis, en el centro.
		expect.equal(World.SubareaAt(plan.Well).Id, "SaltOasis")
		expect.truthy(((plan.Well - plan.Origin) * Vector3.new(1, 0, 1)).Magnitude < 60)
		for _, cart in plan.Carts do
			expect.equal(World.SubareaAt(cart).Id, "SaltOasis")
		end
		-- Las Dunas al oeste y al noroeste, la Ciudad al noreste, y se tocan al norte.
		expect.equal(World.SubareaAt(rs(-300, 0)).Id, "DuneSea")
		expect.equal(World.SubareaAt(rs(250, -250)).Id, "BuriedCity")
		expect.equal(World.SubareaAt(rs(20, -330)).Id, "DuneSea")
		expect.equal(World.SubareaAt(rs(80, -330)).Id, "BuriedCity")
		-- Todo lo que se camina es de alguna subárea; fuera de los bordes, de ninguna.
		for u = -375, 375, 25 do
			for v = -375, 375, 25 do
				local found = World.SubareaAt(rs(u, v))
				expect.truthy(found ~= nil and found.Zone == "RedSands")
			end
		end
		expect.equal(World.SubareaAt(rs(0, 400)), nil)
		-- La dificultad sube al alejarse: la puerta de la Tumba en la Ciudad, el
		-- nido en las Dunas y el escondite de Rashid en el Oasis.
		expect.equal(World.SubareaAt(plan.Gate).Id, "BuriedCity")
		expect.equal(World.SubareaAt(plan.Nest).Id, "DuneSea")
		expect.equal(World.SubareaAt(plan.Hideout).Id, "SaltOasis")
		expect.equal(World.SubareaAt(plan.Cemetery).Id, "DuneSea")
		-- 4 fogatas: una por subárea y la del cementerio.
		local campfires = 0
		for _, subarea in World.Zones.RedSands.Subareas do
			campfires += 1 + #(subarea.ExtraCampfires or {})
		end
		expect.equal(campfires, 4)
		expect.equal(
			#World.Zones.RedSands.Subareas[1].Chests
				+ #World.Zones.RedSands.Subareas[2].Chests
				+ #World.Zones.RedSands.Subareas[3].Chests,
			10
		)
	end)

	t.test("las Arenas tienen la meseta y la hondonada a su altura", function()
		local plan = World.RedSands
		local function near(value: number, target: number)
			expect.truthy(math.abs(value - target) <= 2)
		end
		-- Cima de la meseta (nido), su rellano (fuertes) y el suelo de alrededor.
		near(plan.Nest.Y, plan.Mesa.Peak)
		near(plan.At(-320, -140).Y, plan.Mesa.Shelf)
		near(plan.At(-160, -330).Y, plan.Mesa.Shelf)
		-- Fondo de la hondonada: plaza, barrios y puerta; la fogata 3, en el borde.
		near(plan.GiantObelisk.Y, plan.Basin.Floor)
		near(plan.Gate.Y, plan.Basin.Floor)
		for _, quarter in plan.Quarters do
			near(quarter.Y, plan.Basin.Floor)
		end
		near(World.Subareas.BuriedCity.Campfire.Y, 0)
		near(World.Subareas.SaltOasis.Campfire.Y, 0)
		-- Son otro piso (los mobs y el objetivo no cruzan más de 8 de altura) y
		-- quedan lejos de la caída.
		expect.truthy(plan.Mesa.Shelf >= 10 and plan.Basin.Floor <= -10)
		expect.truthy(plan.Basin.Floor - 1 > World.FallLimit + 20)
		expect.equal(World.GroundHeight(World.Shadowwood.Mill), 0)
	end)

	t.test("el Bosque tiene la Colina del Templo Verde con sus rellanos y su cima", function()
		local plan = World.Shadowwood
		local function near(value: number, target: number)
			expect.truthy(math.abs(value - target) <= 2)
		end
		-- Templo, puerta, altares y guardianes de la cima a 40; campamentos A y B
		-- en los rellanos a 13 y 26; el aserradero (C) al pie.
		near(plan.Temple.Y, 40)
		near(plan.DungeonDoor.Y, 40)
		near(World.Chests.StairTop.Position.Y, 40)
		for _, point in Quests.ById.BlackRoots.Objectives[1].Points :: { Vector3 } do
			near(point.Y, 40)
		end
		near(plan.RuinCamps[1].Y, 13)
		near(plan.RuinCamps[2].Y, 26)
		near(plan.RuinCamps[3].Y, 0)
		-- Pisos distintos: a 10 o más del suelo y entre sí.
		expect.truthy(13 >= 10 and 26 - 13 >= 10 and 40 - 26 >= 10)
		-- El pueblo, las fogatas y el claro del Ogro, en lo llano a ras del suelo.
		near(World.Subareas.MillClearing.Campfire.Y, 0)
		near(World.Subareas.TempleRuins.Campfire.Y, 0)
		near(plan.OgreClearing.Y, 0)
		-- El mirador, otro piso; el río y el lago, hundidos y lejos de la caída.
		expect.truthy(plan.Lookout.Y >= 10)
		near(plan.Bridge.Y, plan.WaterBed)
		near(plan.Lake.Y, plan.WaterBed)
		expect.truthy(plan.WaterBed - 1 > World.FallLimit + 20)
	end)

	t.test("a las alturas y a las hondonadas se llega por sus caminos y no por las paredes", function()
		local walkable = math.tan(math.rad(World.MaxSlope))
		local checked = 0
		for _, plan in { World.Shadowwood, World.RedSands } :: { any } do
			-- Los caminos (en curva, como se tallan) suben o bajan menos de 30°.
			for _, road in plan.Roads do
				local curve = World.Curve(road, 2)
				for i = 2, #curve do
					local p0, p1 = Vector2.new(curve[i - 1][1], curve[i - 1][2]), Vector2.new(curve[i][1], curve[i][2])
					local run = (p1 - p0).Magnitude
					if run > 0.5 then
						local rise = math.abs(plan.GroundAt(p1.X, p1.Y) - plan.GroundAt(p0.X, p0.Y))
						expect.truthy(rise / run <= math.tan(math.rad(30)))
					end
				end
			end
			-- Lejos de los caminos, salir derecho de una altura o de un fondo choca
			-- con una pared más empinada que lo que se sube.
			local function hasWall(center: Vector2, angle: number, reach: number): boolean
				local direction = Vector2.new(math.cos(angle), math.sin(angle))
				for d = 0, reach, 2 do
					local p0, p1 = center + direction * d, center + direction * (d + 2)
					if math.abs(plan.GroundAt(p1.X, p1.Y) - plan.GroundAt(p0.X, p0.Y)) / 2 > walkable then
						return true
					end
				end
				return false
			end
			local function nearRoad(center: Vector2, angle: number, reach: number): boolean
				local direction = Vector2.new(math.cos(angle), math.sin(angle))
				for d = 0, reach, 4 do
					local point = center + direction * d
					for _, road in plan.Roads do
						for i = 2, #road do
							local a, b =
								Vector2.new(road[i - 1][1], road[i - 1][2]), Vector2.new(road[i][1], road[i][2])
							local along = b - a
							local k = math.clamp((point - a):Dot(along) / along:Dot(along), 0, 1)
							if (point - (a + along * k)).Magnitude < 50 then
								return true
							end
						end
					end
				end
				return false
			end
			for _, peak in plan.Peaks do
				for degrees = 0, 345, 15 do
					local angle = math.rad(degrees)
					if not nearRoad(peak.Center, angle, peak.Reach) then
						checked += 1
						expect.truthy(hasWall(peak.Center, angle, peak.Reach))
					end
				end
			end
		end
		expect.truthy(checked >= 25)
	end)

	t.test("fogatas, tablones, sitios, cofres y puntos de encargos están en lo llano", function()
		for zoneId, plan in { Shadowwood = World.Shadowwood, RedSands = World.RedSands } :: { [string]: any } do
			local function level(point: Vector3)
				local u, v = point.X - plan.Origin.X, point.Z - plan.Origin.Z
				local here = plan.GroundAt(u, v)
				for _, offset in { Vector2.new(4, 0), Vector2.new(-4, 0), Vector2.new(0, 4), Vector2.new(0, -4) } do
					expect.truthy(math.abs(plan.GroundAt(u + offset.X, v + offset.Y) - here) <= 2.5)
				end
			end
			for _, subarea in World.Zones[zoneId].Subareas do
				level(subarea.Campfire)
				level(subarea.Board)
				for _, campfire in subarea.ExtraCampfires or {} do
					level(campfire)
				end
				for _, spawn in subarea.Spawns do
					level(spawn.Position)
					expect.truthy(math.abs(spawn.Position.Y - World.GroundHeight(spawn.Position)) < 0.01)
				end
				for _, chest in subarea.Chests do
					if chest.Id ~= "UnderBridge" then
						level(chest.Position)
					end
				end
			end
			for _, def in Quests.List do
				if World.Subareas[def.Subarea].Zone == zoneId then
					for _, objective in def.Objectives do
						for _, point in objective.Points or {} do
							level(point)
						end
					end
				end
			end
		end
	end)
	t.test("subir por los caminos no despierta a un élite (ni por su campamento)", function()
		local checked = 0
		for _, plan in { World.Shadowwood, World.RedSands } :: { any } do
			-- Lo que se camina: cada camino en curva y, entre dos seguidos que
			-- empalman a la misma altura, el cruce derecho por su rellano.
			local path: { Vector2 } = {}
			for index, road in plan.Roads do
				for _, point in World.Curve(road, 2) do
					table.insert(path, Vector2.new(point[1], point[2]))
				end
				local after = plan.Roads[index + 1]
				if after and math.abs(after[1][3] - road[#road][3]) < 1 then
					local a, b = Vector2.new(road[#road][1], road[#road][2]), Vector2.new(after[1][1], after[1][2])
					for step = 0, 10 do
						table.insert(path, a:Lerp(b, step / 10))
					end
				end
			end
			local function away(position: Vector3): number
				local at = Vector2.new(position.X - plan.Origin.X, position.Z - plan.Origin.Z)
				local best = math.huge
				for _, point in path do
					best = math.min(best, (point - at).Magnitude)
				end
				return best
			end
			local hostiles = {}
			for _, subarea in World.Subareas do
				for _, spawn in subarea.Spawns do
					local mob = Mobs.Mobs[spawn.Mob]
					local offset = spawn.Position - plan.Origin
					if
						not mob.Neutral
						and not mob.Boss
						and math.abs(offset.X) <= plan.Half
						and math.abs(offset.Z) <= plan.Half
					then
						table.insert(hostiles, { Spawn = spawn, Mob = mob })
					end
				end
			end
			for _, elite in hostiles do
				if elite.Mob.Template ~= "Elite" then
					continue
				end
				checked += 1
				local own = away(elite.Spawn.Position)
				if own < elite.Mob.AggroRange + 5 then
					error(`{elite.Spawn.Mob}: a {math.round(own)} studs de un camino`)
				end
				-- Uno común que se despierta desde el camino no lo llama.
				for _, other in hostiles do
					local flat = ((other.Spawn.Position - elite.Spawn.Position) * Vector3.new(1, 0, 1)).Magnitude
					if
						other ~= elite
						and away(other.Spawn.Position) < other.Mob.AggroRange + 5
						and flat <= other.Mob.LinkRange + 1
					then
						error(`{elite.Spawn.Mob}: lo llama {other.Spawn.Mob}, a {math.round(flat)} studs`)
					end
				end
			end
		end
		expect.truthy(checked >= 3)
	end)

	t.test("cada fogata de zona tiene su nombre y está en la lista de su zona", function()
		local count = 0
		for id, campfire in World.Campfires do
			count += 1
			expect.truthy(Locale.Has(`Campfire.{id}`))
			expect.truthy(World.Subareas[campfire.Subarea].Zone == campfire.Zone)
			expect.truthy(table.find(World.ZoneCampfires[campfire.Zone], campfire) ~= nil)
		end
		-- 3 del Bosque y 4 de las Arenas (PLAN.md, "Mapas abiertos").
		expect.equal(count, 7)
		expect.equal(#World.ZoneCampfires.Shadowwood, 3)
		expect.equal(#World.ZoneCampfires.RedSands, 4)
		expect.equal(World.ZoneCampfires.Shadowwood[1].Id, "MillClearing")
	end)
end
