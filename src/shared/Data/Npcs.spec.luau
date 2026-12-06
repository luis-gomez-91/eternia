--!strict
-- Pruebas de Data/Npcs (mismo formato que Mobs/Threat.spec): que cada NPC esté
-- bien armado y que el diálogo elija el saludo, los temas y la función según el
-- jugador.

local Npcs = require(script.Parent.Npcs)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

return function(t: any)
	local expect = t.expect

	t.test("cada NPC tiene un saludo final sin condición", function()
		for _, def in Npcs.List do
			expect.truthy(#def.Greetings > 0)
			expect.equal(def.Greetings[#def.Greetings].When, nil)
			-- Cualquier jugador recibe un saludo, sin error.
			expect.truthy(Npcs.Greeting(def, { Level = 1 }) ~= nil)
			expect.truthy(Npcs.Greeting(def, { Level = 50, Spec = "Fire" }) ~= nil)
		end
	end)

	t.test("los NPCs de la ciudad están dentro de la terraza y fuera de la zona de práctica", function()
		local city = World.CityDef
		for _, id in { "SmithBruno", "ShopkeeperLia", "MasterOren", "LookoutSela" } do
			local def = Npcs.ById[id]
			expect.truthy(def ~= nil)
			expect.truthy(((def.Position - city.Center) * Vector3.new(1, 0, 1)).Magnitude < city.Radius)
			expect.falsy(World.CombatAllowed(World.City, def.Position))
		end
		-- La Capitana Mara, en el muelle.
		local mara = Npcs.ById.CaptainMara
		expect.truthy((mara.Position - city.Dock).Magnitude < 9)
	end)

	t.test("el Maestro Oren cambia de saludo y de marcador con el nivel y la especialización", function()
		local oren = Npcs.ById.MasterOren
		expect.equal(Npcs.Greeting(oren, { Level = 9 }).Key, "BeforeTen")
		expect.equal(Npcs.Marker(oren, { Level = 9 }), nil)
		expect.equal(Npcs.ActionFor(oren, { Level = 9 }), nil)

		expect.equal(Npcs.Greeting(oren, { Level = 10 }).Key, "ChooseSpec")
		expect.equal(Npcs.Marker(oren, { Level = 10 }), "Available")
		expect.equal(Npcs.ActionFor(oren, { Level = 10 }), "Specs")

		expect.equal(Npcs.Greeting(oren, { Level = 12, Spec = "Fire" }).Key, "Greeting")
		expect.equal(Npcs.Marker(oren, { Level = 12, Spec = "Fire" }), nil)
		expect.equal(Npcs.ActionFor(oren, { Level = 12, Spec = "Fire" }), "Specs")
	end)

	t.test("las condiciones se cumplen solo con todos sus campos", function()
		expect.truthy(Npcs.Matches(nil, { Level = 1 }))
		expect.truthy(Npcs.Matches({ MinLevel = 10, MaxLevel = 20 }, { Level = 15 }))
		expect.falsy(Npcs.Matches({ MinLevel = 10, MaxLevel = 20 }, { Level = 21 }))
		expect.falsy(Npcs.Matches({ MinLevel = 10, NoSpec = true }, { Level = 15, Spec = "Arms" }))
	end)

	t.test("los temas de la Capitana Mara están todos disponibles", function()
		local topics = Npcs.Topics(Npcs.ById.CaptainMara, { Level = 1 })
		expect.equal(#topics, 3)
		expect.equal(#Npcs.Topics(Npcs.ById.SmithBruno, { Level = 1 }), 0)
		expect.equal(Npcs.LineKey(Npcs.ById.CaptainMara, "Greeting"), "Npc.CaptainMara.Greeting")
	end)

	t.test("cada texto de los NPCs está en Eternia.csv, en inglés y en español", function()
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
		has("Npc.Talk")
		has("Npc.Bye")
		for _, def in Npcs.List do
			has(`Npc.{def.Id}`)
			for _, line in def.Greetings do
				has(Npcs.LineKey(def, line.Key))
			end
			for _, topic in def.Topics or {} do
				has(Npcs.LineKey(def, topic.Key))
				has(`Npc.Topic.{topic.Key}`)
			end
			if def.Farewell then
				has(Npcs.LineKey(def, def.Farewell))
			end
			local action = def.Action
			if action and (action.Kind == "Sell" or action.Kind == "Salvage") then
				has(`Npc.Action.{action.Kind}`)
				has(`Npc.{action.Kind}Prompt`)
				has(Npcs.LineKey(def, `Nothing{action.Kind}`))
				has(Npcs.LineKey(def, if action.Kind == "Sell" then "Sold" else "Salvaged"))
			end
		end
		has("Npc.SellItem")
		has("Inventory.Gold")
	end)

	t.test("el herrero desmonta y la tendera compra", function()
		expect.equal(Npcs.ActionFor(Npcs.ById.SmithBruno, { Level = 1 }), "Salvage")
		expect.equal(Npcs.ActionFor(Npcs.ById.ShopkeeperLia, { Level = 1 }), "Sell")
	end)

	t.test("la Molinera Hilda marca sus historias: ! para dar y ? para entregar", function()
		local hilda = Npcs.ById.MillerHilda
		local state = Quests.NewState()
		-- Nivel 1: la primera misión (la del tutorial).
		expect.equal(Npcs.Marker(hilda, { Level = 1, Quests = state }), "Available")
		expect.equal((Npcs.Quest(hilda, { Level = 1, Quests = state })).Id, "WolvesAtTheMill")
		state.Done.WolvesAtTheMill = true
		-- Entregada en el nivel 1: la historia 1 pide nivel 2.
		expect.equal(Npcs.Marker(hilda, { Level = 1, Quests = state }), nil)
		expect.equal(Npcs.Marker(hilda, { Level = 2, Quests = state }), "Available")
		expect.equal((Npcs.Quest(hilda, { Level = 2, Quests = state })).Id, "SmokeAtTheMill")
		-- Aceptada y sin terminar: sin marcador, pero sigue siendo su historia.
		Quests.Accept(state, "SmokeAtTheMill", 2)
		expect.equal(Npcs.Marker(hilda, { Level = 2, Quests = state }), nil)
		local _, status = Npcs.Quest(hilda, { Level = 2, Quests = state })
		expect.equal(status, "Active")
		state.Active.SmokeAtTheMill.Step = 3
		expect.equal(Npcs.Marker(hilda, { Level = 2, Quests = state }), "Ready")
		-- Entregada: la historia 2 recién en el nivel 4.
		Quests.TurnIn(state, "SmokeAtTheMill")
		expect.equal(Npcs.Marker(hilda, { Level = 3, Quests = state }), nil)
		expect.equal(Npcs.Marker(hilda, { Level = 4, Quests = state }), "Available")
		-- Sin estado de encargos (todavía no llegó) se toma como nada aceptado.
		expect.equal(Npcs.Marker(hilda, { Level = 4 }), "Available")
	end)
end
