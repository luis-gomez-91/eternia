--!strict
-- Pruebas de Data/Quests: que los datos estén bien armados (NPCs, mobs,
-- textos) y las reglas de aceptar, avanzar y entregar.

local Mobs = require(script.Parent.Mobs)
local Npcs = require(script.Parent.Npcs)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

local function always(): number
	return 0
end

local function never(): number
	return 1
end

return function(t: any)
	local expect = t.expect

	t.test("cada encargo apunta a NPCs, mobs y subáreas que existen", function()
		for _, def in Quests.List do
			expect.truthy(World.Subareas[def.Subarea] ~= nil)
			if def.Giver then
				expect.truthy(Npcs.ById[def.Giver] ~= nil)
			end
			if def.TurnIn then
				expect.truthy(Npcs.ById[def.TurnIn] ~= nil)
			end
			if def.Requires then
				expect.truthy(Quests.ById[def.Requires] ~= nil)
			end
			expect.truthy(#def.Objectives > 0)
			for _, objective in def.Objectives do
				expect.truthy(objective.Count > 0)
				if objective.Mob then
					expect.truthy(Mobs.Mobs[objective.Mob] ~= nil)
				end
				if objective.Kind == "Escort" then
					expect.truthy(#(objective.Route :: { Vector3 }) >= 2)
				end
			end
		end
	end)

	t.test("el tablón del Claro tiene 4 encargos y Hilda la primera misión y las historias 1 y 2", function()
		expect.equal(#Quests.ForBoard("MillClearing"), 4)
		local hilda = Quests.ForNpc("MillerHilda")
		expect.equal(#hilda, 3)
		expect.equal(hilda[1].Id, "WolvesAtTheMill")
		expect.equal(hilda[2].Id, "SmokeAtTheMill")
		expect.equal(hilda[3].Id, "TheRoadWarden")
		expect.equal(Quests.ById.SmokeAtTheMill.Requires, "WolvesAtTheMill")
		-- La XP es parte de la banda del 1 al 10 (12.450).
		expect.equal(Quests.XpOf(Quests.ById.SmokeAtTheMill), 185)
		expect.equal(Quests.XpOf(Quests.ById.TheRoadWarden), 375)
		for _, def in Quests.ForBoard("MillClearing") do
			expect.equal(Quests.XpOf(def), 110)
		end
	end)

	t.test("el Bosque Sombrío tiene los 12 encargos y las 4 historias de su ficha", function()
		local share = { MillClearing = 0.009, DeepForest = 0.023, TempleRuins = 0.028 }
		local tasks = 0
		for subarea, reward in share do
			local board = Quests.ForBoard(subarea)
			expect.equal(#board, 4)
			for _, def in board do
				tasks += 1
				expect.equal(def.XpShare, reward)
				expect.truthy(def.MinLevel >= World.Subareas[subarea].MinLevel - 1)
			end
		end
		expect.equal(tasks, 12)
		-- La historia en cadena: Hilda, Nara y Tobías.
		local chain = { "SmokeAtTheMill", "TheRoadWarden", "BlackRoots", "BlackrootGate" }
		local storyShare = { 0.015, 0.03, 0.05, 0.065 }
		for i, id in chain do
			local def = Quests.ById[id]
			expect.equal(def.Kind, "Story")
			expect.equal(def.XpShare, storyShare[i])
			expect.equal(def.Requires, chain[i - 1] or "WolvesAtTheMill")
		end
		expect.equal(Quests.ById.TheRoadWarden.TurnIn, "ScoutNara")
		expect.equal(Quests.ById.BlackRoots.Giver, "ScoutNara")
		expect.equal(Quests.ById.BlackRoots.TurnIn, "HermitTobias")
		expect.equal(Quests.ById.BlackrootGate.Giver, "HermitTobias")
	end)

	t.test("los mobs que piden los encargos viven en su subárea", function()
		for _, def in Quests.List do
			for _, objective in def.Objectives do
				if objective.Mob and objective.Subarea then
					local found = false
					for _, spawn in World.Subareas[objective.Subarea].Spawns do
						if spawn.Mob == objective.Mob then
							found = true
						end
					end
					expect.truthy(found)
				end
				if objective.Wake then
					expect.truthy(Mobs.Mobs[objective.Wake.Mob] ~= nil)
				end
			end
		end
	end)

	t.test("faroles, altares, raíces y escoltas quedan dentro de su subárea y fuera del agua", function()
		local function inside(subarea: string, point: Vector3)
			local found = World.SubareaAt(point)
			expect.equal(found and found.Id, subarea)
			-- Fuera del agua de las zonas (con lo que se hunde de más).
			expect.falsy(World.Shadowwood.InWater(point, 15))
			expect.falsy(World.RedSands.InWater(point, 15))
			-- En lo llano y sobre su suelo.
			for _, plan in { World.Shadowwood, World.RedSands } :: { any } do
				local u, v = point.X - plan.Origin.X, point.Z - plan.Origin.Z
				if math.max(math.abs(u), math.abs(v)) <= plan.Half then
					local here = plan.GroundAt(u, v)
					expect.truthy(math.abs(point.Y - here) < 0.01)
					for _, offset in { Vector2.new(4, 0), Vector2.new(-4, 0), Vector2.new(0, 4), Vector2.new(0, -4) } do
						expect.truthy(math.abs(plan.GroundAt(u + offset.X, v + offset.Y) - here) <= 2.5)
					end
				end
			end
		end
		for _, def in Quests.List do
			for _, objective in def.Objectives do
				for _, point in objective.Points or {} do
					inside(def.Subarea, point)
				end
				for _, point in objective.Route or {} do
					inside(def.Subarea, point)
				end
			end
		end
	end)

	t.test("las escoltas pasan lejos de los mobs hostiles de su subárea (solo pelea la emboscada)", function()
		for _, def in Quests.List do
			for _, objective in def.Objectives do
				local route = objective.Route
				if not route then
					continue
				end
				for _, spawn in World.Subareas[def.Subarea].Spawns do
					local mob = Mobs.Mobs[spawn.Mob]
					if mob.Neutral or mob.Boss or mob.Template == "Elite" then
						continue
					end
					for i = 1, #route - 1 do
						for step = 0, 10 do
							local point = route[i]:Lerp(route[i + 1], step / 10)
							local away = ((point - spawn.Position) * Vector3.new(1, 0, 1)).Magnitude
							if away < mob.AggroRange + 5 then
								error(`{def.Id}: pasa a {math.round(away)} studs de {spawn.Mob}`)
							end
						end
					end
				end
			end
		end
	end)

	t.test("los puntos de las historias quedan fuera de la detección de los mobs hostiles", function()
		for _, def in Quests.List do
			if def.Kind ~= "Story" then
				continue
			end
			for _, objective in def.Objectives do
				for index, point in objective.Points or {} do
					for _, spawn in World.Subareas[def.Subarea].Spawns do
						local mob = Mobs.Mobs[spawn.Mob]
						local away = ((point - spawn.Position) * Vector3.new(1, 0, 1)).Magnitude
						if not mob.Neutral and away < mob.AggroRange then
							error(`{def.Id}: el punto {index} queda a {math.round(away)} studs de {spawn.Mob}`)
						end
					end
				end
			end
		end
	end)

	-- Al doble de su detección: el camino hasta el punto rodea lo que haya
	-- alrededor del élite (el anillo de rocas del nido del Escorpión Rey). No
	-- cuentan los élites que otro encargo de la subárea pide matar (los
	-- Centuriones de los barrios, con un sello cada uno).
	t.test("los puntos de los encargos quedan lejos de los élites (se hacen solos)", function()
		local hunted = {}
		for _, def in Quests.List do
			for _, objective in def.Objectives do
				if def.Kind == "Task" and objective.Kind == "Kill" then
					hunted[`{def.Subarea}.{objective.Mob}`] = true
				end
			end
		end
		for _, def in Quests.List do
			if def.Kind ~= "Task" then
				continue
			end
			for _, objective in def.Objectives do
				for _, point in objective.Points or {} do
					for _, spawn in World.Subareas[def.Subarea].Spawns do
						local mob = Mobs.Mobs[spawn.Mob]
						local away = ((point - spawn.Position) * Vector3.new(1, 0, 1)).Magnitude
						if
							mob.Template == "Elite"
							and not hunted[`{def.Subarea}.{spawn.Mob}`]
							and away < mob.AggroRange * 2
						then
							error(`{def.Id}: un punto queda a {math.round(away)} studs de {spawn.Mob}`)
						end
					end
				end
			end
		end
	end)

	t.test("la historia 4 pide el colmillo del élite y los tótems de los 3 capataces", function()
		local state = Quests.NewState()
		state.Done.BlackRoots = true
		expect.truthy(Quests.Accept(state, "BlackrootGate", 8))
		-- Primero el colmillo: los capataces no cuentan todavía.
		expect.equal(#Quests.OnKill(state, "GoblinForeman", "TempleRuins", always), 0)
		expect.equal(#Quests.OnKill(state, "GreyFang", "DeepForest", always), 1)
		for _ = 1, 3 do
			Quests.OnKill(state, "GoblinForeman", "TempleRuins", always)
		end
		expect.truthy(Quests.TurnIn(state, "BlackrootGate") ~= nil)
	end)

	t.test("se acepta solo con el nivel y la historia anterior", function()
		local state = Quests.NewState()
		-- La 1 pide la primera misión (la del tutorial) entregada.
		expect.falsy(Quests.Accept(state, "SmokeAtTheMill", 2))
		state.Done.WolvesAtTheMill = true
		expect.falsy(Quests.Accept(state, "SmokeAtTheMill", 1))
		expect.equal(Quests.StatusOf(Quests.ById.SmokeAtTheMill, state, 1), "Locked")
		expect.truthy(Quests.Accept(state, "SmokeAtTheMill", 2))
		-- Dos veces no.
		expect.falsy(Quests.Accept(state, "SmokeAtTheMill", 2))
		-- La 2 pide la 1 entregada, aunque haya nivel.
		expect.falsy(Quests.Accept(state, "TheRoadWarden", 10))
		expect.falsy(Quests.Accept(state, "NoExiste", 10))
	end)

	t.test("los objetivos avanzan en orden y solo con los mobs pedidos", function()
		local state = Quests.NewState()
		state.Done.WolvesAtTheMill = true
		Quests.Accept(state, "SmokeAtTheMill", 2)
		-- Otro mob u otra subárea no cuentan.
		expect.equal(#Quests.OnKill(state, "GreyWolf", "MillClearing", always), 0)
		expect.equal(#Quests.OnKill(state, "GoblinRaider", "OtraSubarea", always), 0)
		for _ = 1, 3 do
			Quests.OnKill(state, "GoblinRaider", "MillClearing", always)
		end
		expect.equal(state.Active.SmokeAtTheMill.Step, 1)
		expect.equal(state.Active.SmokeAtTheMill.Count, 3)
		Quests.OnKill(state, "GoblinRaider", "MillClearing", always)
		-- Cuarto goblin: pasa a buscar el mapa, que todavía no se sorteó.
		expect.equal(state.Active.SmokeAtTheMill.Step, 2)
		expect.equal(state.Active.SmokeAtTheMill.Count, 0)
		expect.falsy(Quests.TurnIn(state, "SmokeAtTheMill"))
		Quests.OnKill(state, "GoblinRaider", "MillClearing", always)
		expect.equal(Quests.StatusOf(Quests.ById.SmokeAtTheMill, state, 2), "Ready")
		-- Ya listo: más muertes no cambian nada.
		expect.equal(#Quests.OnKill(state, "GoblinRaider", "MillClearing", always), 0)
		local def = Quests.TurnIn(state, "SmokeAtTheMill")
		expect.truthy(def ~= nil)
		expect.equal(Quests.StatusOf(Quests.ById.SmokeAtTheMill, state, 2), "Done")
		expect.equal(Quests.StatusOf(Quests.ById.TheRoadWarden, state, 4), "Available")
	end)

	t.test("recolectar depende del sorteo", function()
		local state = Quests.NewState()
		Quests.Accept(state, "StolenGrain", 1)
		expect.equal(#Quests.OnKill(state, "GoblinRaider", "MillClearing", never), 0)
		expect.equal(state.Active.StolenGrain.Count, 0)
		local changed = Quests.OnKill(state, "GoblinRaider", "MillClearing", always)
		expect.equal(#changed, 1)
		expect.equal(changed[1], "StolenGrain")
		expect.equal(state.Active.StolenGrain.Count, 1)
	end)

	t.test("una muerte avanza todos los encargos que la piden", function()
		local state = Quests.NewState()
		state.Done.WolvesAtTheMill = true
		Quests.Accept(state, "StolenGrain", 2)
		Quests.Accept(state, "SmokeAtTheMill", 2)
		local changed = Quests.OnKill(state, "GoblinRaider", "MillClearing", always)
		expect.equal(#changed, 2)
	end)

	t.test("cada farol cuenta una vez", function()
		local state = Quests.NewState()
		expect.falsy(Quests.MarkAltar(state, "Scarecrows", 1)) -- sin aceptar
		Quests.Accept(state, "Scarecrows", 1)
		expect.truthy(Quests.MarkAltar(state, "Scarecrows", 1))
		expect.falsy(Quests.MarkAltar(state, "Scarecrows", 1))
		expect.falsy(Quests.MarkAltar(state, "Scarecrows", 9))
		expect.truthy(Quests.MarkAltar(state, "Scarecrows", 3))
		expect.equal(state.Active.Scarecrows.Count, 2)
		expect.truthy(Quests.MarkAltar(state, "Scarecrows", 2))
		expect.equal(Quests.StatusOf(Quests.ById.Scarecrows, state, 1), "Ready")
		-- Un farol no sirve para la escolta ni al revés.
		expect.falsy(Quests.CompleteEscort(state, "Scarecrows"))
	end)

	t.test("la escolta se completa al llegar", function()
		local state = Quests.NewState()
		expect.falsy(Quests.CompleteEscort(state, "TheFlourCart"))
		expect.falsy(Quests.Accept(state, "TheFlourCart", 1)) -- pide nivel 2
		Quests.Accept(state, "TheFlourCart", 2)
		expect.truthy(Quests.CompleteEscort(state, "TheFlourCart"))
		expect.equal(Quests.StatusOf(Quests.ById.TheFlourCart, state, 2), "Ready")
	end)

	t.test("el tablón muestra primero lo que se entrega", function()
		local state = Quests.NewState()
		local def, status = Quests.PendingForBoard("MillClearing", state, 1)
		expect.equal(status, "Available")
		expect.equal(Quests.MarkerOf(status), "Available")
		for _, task in Quests.ForBoard("MillClearing") do
			Quests.Accept(state, task.Id, 2)
		end
		def, status = Quests.PendingForBoard("MillClearing", state, 2)
		expect.equal(status, "Active")
		expect.equal(Quests.MarkerOf(status), nil)
		Quests.CompleteEscort(state, "TheFlourCart")
		def, status = Quests.PendingForBoard("MillClearing", state, 2)
		expect.equal(status, "Ready")
		expect.equal((def :: Quests.QuestDef).Id, "TheFlourCart")
	end)

	t.test("limpiar el estado quita encargos que ya no existen y pasos fuera de rango", function()
		local state: Quests.State = {
			Active = { Viejo = { Step = 1, Count = 2 }, Scarecrows = { Step = 7, Count = 1 } },
			Done = {},
		}
		Quests.Clean(state)
		expect.equal(state.Active.Viejo, nil)
		expect.equal(state.Active.Scarecrows.Step, 2)
		expect.equal(state.Active.Scarecrows.Count, 0)
	end)

	t.test("cada texto de los encargos está en Eternia.csv, en inglés y en español", function()
		local LocalizationService = game:GetService("LocalizationService")
		local entries = {}
		for _, entry in (LocalizationService:FindFirstChild("Eternia") :: LocalizationTable):GetEntries() do
			entries[entry.Key] = entry
		end
		local function has(key: string)
			local entry = entries[key]
			if not entry or entry.Source == "" or (entry.Values.es or "") == "" then
				error(`Falta en Eternia.csv: {key}`)
			end
		end
		for _, key in
			{
				"Quest.BoardSign",
				"Quest.Board",
				"Quest.BoardIntro",
				"Quest.Prompt.Board",
				"Quest.Prompt.Altar",
				"Quest.Prompt.Escort",
				"Quest.Accept",
				"Quest.AcceptNamed",
				"Quest.TurnIn",
				"Quest.Back",
				"Quest.Reward",
				"Quest.ReturnToBoard",
				"Quest.ReturnTo",
				"Quest.Ready",
				"Quest.Accepted",
				"Quest.Completed",
				"Quest.DoneMark",
				"Quest.LockedLevel",
				"Quest.EscortStarted",
				"Quest.EscortFailed",
				"Quest.Ambush",
			}
		do
			has(key)
		end
		for _, def in Quests.List do
			has(`Quest.{def.Id}`)
			has(`Quest.{def.Id}.Offer`)
			if def.Kind == "Story" then
				has(`Quest.{def.Id}.Active`)
				has(`Quest.{def.Id}.Done`)
			end
			for i in def.Objectives do
				has(`Quest.{def.Id}.Goal{i}`)
			end
		end
	end)

	t.test("las Arenas Rojas tienen los 12 encargos y las 4 historias de su ficha", function()
		local share = { SaltOasis = 0.016, DuneSea = 0.024, BuriedCity = 0.02 }
		local tasks = 0
		for subarea, reward in share do
			local board = Quests.ForBoard(subarea)
			expect.equal(#board, 4)
			for _, def in board do
				tasks += 1
				expect.equal(def.XpShare, reward)
			end
		end
		expect.equal(tasks, 12)
		-- La historia da el 16% de la banda del 10 al 20, como el reparto de la ficha.
		local chain = { "ThirstAtTheOasis", "TheRoadCloser", "CityUnderTheSand", "KeyOfAnkhamon" }
		local storyShare = { 0.025, 0.035, 0.045, 0.055 }
		local total = 0
		for i, id in chain do
			local def = Quests.ById[id]
			expect.equal(def.Kind, "Story")
			expect.equal(def.XpShare, storyShare[i])
			total += def.XpShare
			if i > 1 then
				expect.equal(def.Requires, chain[i - 1])
			end
		end
		expect.truthy(math.abs(total - 0.16) < 1e-9)
		expect.equal(Quests.ById.TheRoadCloser.TurnIn, "GuideSafia")
		expect.equal(Quests.ById.CityUnderTheSand.Giver, "GuideSafia")
		expect.equal(Quests.ById.CityUnderTheSand.TurnIn, "ArchaeologistNeith")
		expect.equal(Quests.ById.KeyOfAnkhamon.Giver, "ArchaeologistNeith")
	end)

	t.test("los puntos de los encargos de las Arenas Rojas caen dentro de su plano", function()
		for _, id in { "SignalSmoke", "RouteBeacons", "BreakSeals", "CityUnderTheSand" } do
			for _, objective in Quests.ById[id].Objectives do
				for _, point in objective.Points :: { Vector3 } do
					local offset = point - World.RedSands.Origin
					expect.truthy(math.max(math.abs(offset.X), math.abs(offset.Z)) <= World.RedSands.Walkable)
				end
			end
		end
		expect.equal(Quests.ById.BreakSeals.Objectives[1].Prop, "Seal")
	end)
end
