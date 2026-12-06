--!strict
-- Pruebas de Data/Tutorial: el orden de los pasos, que nada salte un paso, los
-- goblins que tiene que haber vivos y el plano del barco y del recorrido.

local Mobs = require(script.Parent.Mobs)
local Progression = require(script.Parent.Progression)
local Quests = require(script.Parent.Quests)
local Tutorial = require(script.Parent.Tutorial)
local World = require(script.Parent.World)

return function(t: any)
	local expect = t.expect

	local function flat(v: Vector3): Vector3
		return v * Vector3.new(1, 0, 1)
	end

	t.test("el camino completo pasa por todos los pasos en orden", function()
		local progress = Tutorial.New()
		local seen = { progress.Step }
		local function apply(event: Tutorial.Event)
			if Tutorial.Apply(progress, event) then
				table.insert(seen, progress.Step)
			end
		end
		apply({ Kind = "ChooseClass" })
		apply({ Kind = "Moved", Distance = 15 })
		apply({ Kind = "Kill" })
		apply({ Kind = "Dodge" })
		apply({ Kind = "Active" })
		apply({ Kind = "Kill" })
		apply({ Kind = "Ultimate" })
		apply({ Kind = "Kill" })
		apply({ Kind = "Arrive", Stop = "Smith" })
		apply({ Kind = "Arrive", Stop = "Board" })
		apply({ Kind = "Arrive", Stop = "Portal" })
		apply({ Kind = "Zone", Zone = "City" })
		apply({ Kind = "Zone", Zone = Tutorial.QuestZone })
		apply({ Kind = "Quest", Status = "Available" })
		apply({ Kind = "Quest", Status = "Active" })
		apply({ Kind = "Quest", Status = "Active" })
		apply({ Kind = "Quest", Status = "Ready" })
		apply({ Kind = "Quest", Status = "Done" })
		expect.equal(table.concat(seen, ","), table.concat(Tutorial.Steps, ","))
		expect.equal(progress.Kills, 3)
	end)

	t.test("lo que no toca no hace avanzar", function()
		local progress = Tutorial.New()
		expect.falsy(Tutorial.Apply(progress, { Kind = "Dodge" }))
		expect.falsy(Tutorial.Apply(progress, { Kind = "Arrive", Stop = "Portal" }))
		expect.equal(progress.Step, "Class")
		Tutorial.Apply(progress, { Kind = "ChooseClass" })
		expect.falsy(Tutorial.Apply(progress, { Kind = "Moved", Distance = Tutorial.MoveDistance - 1 }))
		expect.truthy(Tutorial.Apply(progress, { Kind = "Moved", Distance = Tutorial.MoveDistance }))
		-- Esquivar antes de tiempo no cuenta para el paso de esquivar.
		expect.falsy(Tutorial.Apply(progress, { Kind = "Dodge" }))
		expect.equal(progress.Step, "Attack")
		-- En el recorrido, solo la parada que sigue.
		progress.Step = "Board"
		expect.falsy(Tutorial.Apply(progress, { Kind = "Arrive", Stop = "Portal" }))
		expect.falsy(Tutorial.Apply(progress, { Kind = "Arrive", Stop = "Smith" }))
		expect.truthy(Tutorial.Apply(progress, { Kind = "Arrive", Stop = "Board" }))
	end)

	t.test("las habilidades piden la activa, la definitiva y los 3 goblins", function()
		local progress = Tutorial.New()
		progress.Step = "Abilities"
		progress.Kills = 1
		expect.equal(Tutorial.MobsWanted(progress), 2)
		-- Mata a los dos que faltan sin usar habilidades: sigue uno vivo para probarlas.
		Tutorial.Apply(progress, { Kind = "Kill" })
		expect.falsy(Tutorial.Apply(progress, { Kind = "Kill" }))
		expect.equal(Tutorial.MobsWanted(progress), 1)
		expect.falsy(Tutorial.Apply(progress, { Kind = "Ultimate" }))
		expect.equal(Tutorial.MobsWanted(progress), 1)
		expect.truthy(Tutorial.Apply(progress, { Kind = "Active" }))
		expect.equal(progress.Step, "Smith")
		expect.equal(Tutorial.MobsWanted(progress), 0)
	end)

	t.test("goblins vivos por paso: 1 para atacar, 1 para esquivar y ninguno fuera del barco", function()
		local progress = Tutorial.New()
		expect.equal(Tutorial.MobsWanted(progress), 0)
		progress.Step = "Attack"
		expect.equal(Tutorial.MobsWanted(progress), 1)
		progress.Step = "Dodge"
		expect.equal(Tutorial.MobsWanted(progress), 1)
		for _, step in { "Smith", "Board", "Portal", "Travel", "Accept", "Hunt", "TurnIn", "Done" } :: { Tutorial.Step } do
			progress.Step = step
			expect.equal(Tutorial.MobsWanted(progress), 0)
		end
	end)

	t.test("con el tutorial, los lobos y la primera misión se llega justo al nivel 2", function()
		local quest = Quests.ById[Tutorial.Quest]
		expect.equal(quest.Giver, Tutorial.QuestNpc)
		expect.equal(quest.TurnIn, Tutorial.QuestNpc)
		expect.equal(quest.MinLevel, 1)
		expect.equal(World.Subareas[quest.Subarea].Zone, Tutorial.QuestZone)
		local wolves = quest.Objectives[1]
		local wolf = Mobs.Mobs[wolves.Mob :: string]
		local need = Progression.XpToNext(1)
		-- Lobos de nivel 1 (los más baratos) y, antes de entregar, de nivel 2.
		local cheap = wolves.Count * Progression.MobXp(wolf.XP, wolf.Level, 1)
		local dear = wolves.Count * Progression.MobXp(wolf.XP, wolf.Level, 2)
		expect.truthy(Tutorial.XP + cheap + Quests.XpOf(quest) >= need)
		-- Sin entregarla todavía no sube (le quedan unos cuantos lobos de margen).
		expect.truthy(Tutorial.XP + dear * 2 < need)
	end)

	t.test("el barco queda en el mar, fuera de la terraza y cerca del muelle", function()
		local city = World.CityDef
		local ship = Tutorial.Ship
		expect.truthy(Mobs.Mobs[Tutorial.Mob] ~= nil)
		expect.truthy(ship.Center.Z - ship.Length / 2 > city.Dock.Z)
		expect.truthy(ship.Center.Z - ship.Length / 2 - city.Dock.Z < 80)
		local points = { ship.Spawn, ship.Mara }
		for _, group in { ship.MobSpawns.Bow, ship.MobSpawns.Stern } do
			expect.equal(#group, Tutorial.Goblins)
			table.move(group, 1, #group, #points + 1, points)
		end
		for _, point in points do
			local offset = point - ship.Center
			expect.truthy(math.abs(offset.X) < ship.Width / 2 - 2)
			expect.truthy(math.abs(offset.Z) < ship.Length / 2 - 2)
		end
		-- En el barco se pelea (no es la ciudad).
		expect.truthy(World.CombatAllowed(Tutorial.Zone, ship.Center))
	end)

	t.test("los goblins esperan en la otra punta del barco, fuera de su distancia de detección", function()
		local ship = Tutorial.Ship
		local aggro = Mobs.Mobs[Tutorial.Mob].AggroRange
		-- Al empezar (en la popa), en la proa; desde la proa, en la popa.
		expect.equal(Tutorial.SpawnsFor(ship.Spawn), ship.MobSpawns.Bow)
		expect.equal(Tutorial.SpawnsFor(ship.MobSpawns.Bow[1]), ship.MobSpawns.Stern)
		for _, from in { ship.Spawn, ship.MobSpawns.Bow[1], ship.MobSpawns.Stern[1] } do
			for _, point in Tutorial.SpawnsFor(from) do
				expect.truthy(flat(point - from).Magnitude > aggro * 2)
			end
		end
		-- Desde donde termina el paso de moverse (unos studs hacia la proa), tampoco lo ven.
		for _, point in ship.MobSpawns.Bow do
			expect.truthy(flat(point - ship.Spawn).Magnitude - Tutorial.MoveDistance > aggro)
		end
	end)

	t.test("las paradas del recorrido están en la terraza y la última frente al portal del Bosque", function()
		local city = World.CityDef
		expect.equal(#Tutorial.Stops, 3)
		for _, stop in Tutorial.Stops do
			expect.truthy(flat(stop.Position - city.Center).Magnitude < city.Radius - 5)
			expect.truthy(#stop.Path > 0)
			-- Mara se queda a un costado, sin tapar la parada.
			local last = stop.Path[#stop.Path]
			expect.truthy(flat(last - stop.Position).Magnitude > 3)
			expect.truthy(flat(last - stop.Position).Magnitude < Tutorial.ArriveRadius)
		end
		local portal = city.Portals[1]
		expect.equal(portal.Zone, "Shadowwood")
		expect.truthy(flat(Tutorial.StopOf.Portal.Position - portal.Position).Magnitude < Tutorial.ArriveRadius)
		expect.falsy(World.CombatAllowed(World.City, Tutorial.StopOf.Smith.Position))
	end)

	t.test("cada texto del tutorial está en Eternia.csv, en inglés y en español", function()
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
		for step, key in Tutorial.Objective do
			has(key)
			if Tutorial.TouchObjective[step] then
				has(`{key}.Touch`)
			end
		end
		for _, key in Tutorial.MaraLine do
			has(`Npc.CaptainMara.{key}`)
		end
		for _, key in Tutorial.HildaLine do
			has(`Npc.{Tutorial.QuestNpc}.{key}`)
		end
		for _, stop in Tutorial.Stops do
			has(`Npc.CaptainMara.{stop.Line}`)
		end
		for _, key in
			{
				"Tutorial.Skip",
				"Tutorial.Goblins",
				"Tutorial.Done",
				"Tutorial.Docking",
				"Tutorial.ClassHint",
				`Mob.{Tutorial.Mob}`,
			}
		do
			has(key)
		end
		for _, role in { "Tank", "Healer", "Damage", "Support" } do
			has(`Role.{role}`)
		end
	end)
end
