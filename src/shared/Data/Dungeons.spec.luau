--!strict
-- Pruebas de Data/Dungeons (mismo formato que Mobs/Threat.spec).

local Dungeons = require(script.Parent.Dungeons)
local Feedback = require(script.Parent.Feedback)
local Mobs = require(script.Parent.Mobs)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

local Den = Dungeons.ById.BlackrootDen

local function member(level: number, done: boolean): Dungeons.Member
	return { Level = level, Done = if done then { [Den.Requires] = true } else {} }
end

return function(t: any)
	local expect = t.expect

	t.test("cada mazmorra tiene zona, historia y mobs que existen", function()
		for _, def in Dungeons.ById do
			expect.truthy(World.Zones[def.Zone])
			expect.truthy(Quests.ById[def.Requires])
			for _, room in def.Rooms do
				expect.truthy(#room.Spawns > 0 or room.Emerge ~= nil)
				for _, spawnDef in room.Spawns do
					expect.truthy(Mobs.Mobs[spawnDef.Mob])
					-- Dentro de la sala, con margen para que no queden en la pared.
					expect.truthy(math.abs(spawnDef.Offset.X) < room.Width / 2 - 2)
					expect.truthy(math.abs(spawnDef.Offset.Z) < room.Length / 2 - 2)
				end
			end
			-- La última sala es la del jefe final.
			expect.truthy(def.Rooms[#def.Rooms].Boss)
		end
	end)

	t.test("la vida sube con el grupo y en difícil; el daño solo en difícil", function()
		expect.equal(Dungeons.HealthScale("Normal", 1), 1)
		expect.equal(Dungeons.HealthScale("Normal", 2), 1.8)
		expect.equal(Dungeons.HealthScale("Normal", 4), 3.2)
		expect.equal(Dungeons.HealthScale("Normal", 9), 3.2)
		expect.equal(Dungeons.HealthScale("Normal", 0), 1)
		expect.equal(math.round(Dungeons.HealthScale("Hard", 4) * 100), 480)
		expect.equal(Dungeons.DamageScale("Normal"), 1)
		expect.equal(Dungeons.DamageScale("Hard"), 1.3)
		expect.equal(Dungeons.XpScale("Hard"), 1.5)
	end)

	t.test("en difícil los mobs suben 2 niveles y aparece el de más", function()
		local palisade = Den.Rooms[1]
		expect.equal(Dungeons.MobLevel(palisade.Spawns[1], "Normal"), 8)
		expect.equal(Dungeons.MobLevel(palisade.Spawns[1], "Hard"), 10)
		expect.equal(#Dungeons.SpawnsOf(palisade, "Hard"), #Dungeons.SpawnsOf(palisade, "Normal") + 2)
	end)

	t.test("entrar pide modo válido, nivel e historia de todo el grupo", function()
		expect.equal(Dungeons.EntryError(Den, "Normal", { member(7, true) }, 4), nil)
		expect.equal(Dungeons.EntryError(Den, "Easy", { member(7, true) }, 4), "Mode")
		local err, index = Dungeons.EntryError(Den, "Normal", { member(9, true), member(6, true) }, 4)
		expect.equal(err, "Level")
		expect.equal(index, 2)
		err, index = Dungeons.EntryError(Den, "Normal", { member(9, true), member(9, false) }, 4)
		expect.equal(err, "Locked")
		expect.equal(index, 2)
	end)

	t.test("difícil pide grupo completo y nivel 10; más de 4 no entran", function()
		local four = { member(10, true), member(10, true), member(10, true), member(10, true) }
		expect.equal(Dungeons.EntryError(Den, "Hard", four, 4), nil)
		expect.equal(Dungeons.EntryError(Den, "Hard", { member(10, true) }, 4), "NeedFull")
		expect.equal(Dungeons.EntryError(Den, "Hard", { member(10, true) }, 1), nil)
		expect.equal(Dungeons.EntryError(Den, "Hard", { member(9, true) }, 1), "Level")
		local five = table.clone(four)
		table.insert(five, member(10, true))
		expect.equal(Dungeons.EntryError(Den, "Normal", five, 4), "TooMany")
	end)

	t.test("las salas van seguidas hacia -Z desde la entrada", function()
		local layout = Dungeons.Layout(Den)
		expect.equal(#layout, #Den.Rooms)
		expect.equal(layout[1].Start, -Den.EntranceLength)
		for i = 2, #layout do
			expect.equal(layout[i].Start, layout[i - 1].End)
		end
		local last = layout[#layout]
		expect.equal(last.Center, (last.Start + last.End) / 2)
	end)

	t.test("se reaparece en el último punto de control prendido", function()
		expect.equal(Dungeons.Checkpoint(Den, {}), 0)
		expect.equal(Dungeons.Checkpoint(Den, { [1] = true }), 0)
		expect.equal(Dungeons.Checkpoint(Den, { [1] = true, [2] = true }), 0)
		expect.equal(Dungeons.Checkpoint(Den, { [1] = true, [2] = true, [3] = true }), 3)
		expect.equal(Dungeons.BossCount(Den), 3)
	end)

	t.test("el cofre: oro doble en difícil y en la primera victoria del día", function()
		local never = function()
			return 1
		end
		local always = function()
			return 0
		end
		local normal = Dungeons.ChestReward(Den, "Normal", false, never)
		expect.equal(normal.Gold, Den.Chest.Gold)
		expect.equal(normal.Items, Den.Chest.Items)
		expect.falsy(normal.XpBonus)
		local hardFirst = Dungeons.ChestReward(Den, "Hard", true, always)
		expect.equal(hardFirst.Gold, Den.Chest.Gold * 4)
		expect.equal(hardFirst.Items, Den.Chest.Items + 1)
		expect.truthy(hardFirst.XpBonus)
	end)

	t.test("las partidas de un mismo servidor no se pisan", function()
		local a, b = Dungeons.Origin(0), Dungeons.Origin(1)
		local widest = 0
		for _, room in Den.Rooms do
			widest = math.max(widest, room.Width)
		end
		expect.truthy((b - a).Magnitude > widest + 100)
		-- Lejos del mundo (el Bosque llega a x = ±71 y la ciudad cerca de x = 0).
		expect.truthy(a.X - widest / 2 > 500)
	end)

	t.test("la Guarida tiene las 7 salas y los 3 jefes de la ficha", function()
		expect.equal(#Den.Rooms, 7)
		expect.equal(Dungeons.BossCount(Den), 3)
		local bosses = {}
		for index, room in Den.Rooms do
			if room.Boss then
				table.insert(bosses, { Index = index, Mob = room.Spawns[1].Mob })
			end
		end
		expect.equal(bosses[1].Index, 3)
		expect.equal(bosses[1].Mob, "GrunonHunter")
		expect.equal(bosses[2].Index, 5)
		expect.equal(bosses[2].Mob, "BroodMother")
		expect.equal(bosses[3].Index, 7)
		expect.equal(bosses[3].Mob, "KragKing")
		-- Puntos de control: tras Gruñón, tras la Madre Araña y antes del trono.
		expect.equal(Dungeons.Checkpoint(Den, { [3] = true }), 3)
		expect.equal(Dungeons.Checkpoint(Den, { [3] = true, [5] = true }), 5)
		expect.equal(Dungeons.Checkpoint(Den, { [3] = true, [5] = true, [6] = true }), 6)
	end)

	t.test("vida y XP de los jefes y de los mobs cuadran con la ficha", function()
		local boss = Mobs.Mobs
		expect.equal(boss.GrunonHunter.MaxHealth, 4000)
		expect.equal(boss.BroodMother.MaxHealth, 3600)
		expect.equal(boss.KragKing.MaxHealth, 4000)
		expect.equal(boss.GrunonHunter.XP + boss.BroodMother.XP + boss.KragKing.XP, 800)
		for _, id in { "GrunonHunter", "BroodMother", "KragKing" } do
			expect.truthy(boss[id].Boss)
			expect.truthy(boss[id].Phases and #(boss[id].Phases :: any) >= 2)
		end
		-- Los ayudantes y los sacos no dan XP.
		expect.equal(boss.BroodSpider.XP, 0)
		expect.equal(boss.EggSac.XP, 0)
	end)

	t.test("la Cría de Araña revienta y muere; nadie más lo hace", function()
		for id, attack in Mobs.Attacks do
			expect.equal(attack.Suicide == true, id == "BroodBurst")
		end
	end)

	t.test("lo que llaman los jefes y los sacos existe", function()
		for _, attack in Mobs.Attacks do
			local summon = attack.Summon
			if summon then
				expect.truthy(summon.Kin or Mobs.Mobs[summon.Mob])
			end
		end
	end)

	t.test("las Cortes tienen tope de vivos y los escarabajos de la Plaga se entierran", function()
		for _, id in { "KragCourtRaiders", "KragCourtShaman", "AnkhCourt" } do
			local summon = Mobs.Attacks[id].Summon :: any
			expect.truthy(summon.Max ~= nil and summon.Max >= summon.Count)
		end
		local spawn = Mobs.Attacks.AnkhPlague.Spawn :: any
		expect.truthy(spawn.Life ~= nil and spawn.Life > 0)
	end)

	t.test("las señales de ataques y mobs existen en Feedback", function()
		local function check(cue: string?)
			if cue then
				expect.truthy(Feedback.Cues[cue])
			end
		end
		for _, attack in Mobs.Attacks do
			check(attack.Cue)
			check(attack.WarnCue)
		end
		for _, mob in Mobs.Mobs do
			check(mob.AggroCue)
			check(mob.DeathCue)
		end
	end)

	t.test("la Tumba del Faraón tiene 7 salas, 3 jefes y puntos de control", function()
		local Tomb = Dungeons.ById.ForgottenTomb
		expect.equal(#Tomb.Rooms, 7)
		expect.equal(Dungeons.BossCount(Tomb), 3)
		expect.equal(Tomb.Zone, "RedSands")
		expect.equal(Tomb.Requires, "KeyOfAnkhamon")
		expect.equal(Dungeons.Checkpoint(Tomb, { [3] = true, [5] = true }), 5)
		expect.equal(Dungeons.Checkpoint(Tomb, { [3] = true }), 3)
	end)

	t.test("los ataques nuevos del motor están completos", function()
		for id, attack in Mobs.Attacks do
			if attack.Kind == "Shield" then
				expect.truthy(attack.ShieldOf)
			elseif attack.Kind == "Channel" then
				expect.truthy(attack.Channel)
				expect.truthy(attack.WindUp > 0)
			elseif attack.Kind == "Wall" then
				local wall = attack.Wall :: { Span: number, Gap: number }
				expect.truthy(wall.Gap < wall.Span)
				expect.truthy(attack.Width)
			elseif attack.Kind == "Mark" then
				expect.truthy(attack.Mark)
				expect.truthy(attack.Radius)
			end
			expect.equal(attack.Id, id)
		end
		-- Los jefes de la Tumba solo usan ataques que existen y sus ayudantes también.
		for _, bossId in { "SandGuardian", "MummyPriestess", "Pharaoh" } do
			local def = Mobs.Mobs[bossId]
			expect.truthy(def.Boss)
			for _, phase in def.Phases :: { Mobs.PhaseDef } do
				for _, id in phase.Attacks do
					expect.truthy(Mobs.Attacks[id])
				end
				for _, id in phase.HardAttacks or {} do
					expect.truthy(Mobs.Attacks[id])
				end
				if phase.Healers then
					expect.truthy(Mobs.Mobs[phase.Healers.Mob])
				end
			end
		end
	end)

	t.test(
		"las salas con mobs que salen del suelo, el atajo y los jefes de difícil apuntan a datos que existen",
		function()
			for _, def in Dungeons.ById do
				if def.Shortcut then
					expect.truthy(def.Rooms[def.Shortcut].Checkpoint)
				end
				for _, room in def.Rooms do
					for _, group in room.Emerge or {} do
						expect.truthy(Mobs.Mobs[group.Mob])
						expect.truthy(group.At > 0 and group.At < 1)
						expect.truthy(#group.Offsets > 0 and group.Warn > 0)
						for _, offset in group.Offsets do
							expect.truthy(math.abs(offset.X) < room.Width / 2 and math.abs(offset.Z) < room.Length / 2)
						end
					end
				end
			end
			-- Los 4 escarabajos del pasillo salen de la arena y las 3 momias, de los sarcófagos.
			local tomb = Dungeons.ById.ForgottenTomb
			local beetles = 0
			for _, group in tomb.Rooms[2].Emerge :: { Dungeons.EmergeDef } do
				beetles += #group.Offsets
			end
			expect.equal(beetles, 4)
			expect.equal(#(tomb.Rooms[6].Emerge :: { Dungeons.EmergeDef })[1].Offsets, 3)
			-- Mecánicas extra de difícil de la Guarida.
			for _, id in { "GrunonPrey", "KragCrush" } do
				expect.truthy(Mobs.Attacks[id])
			end
			expect.truthy(Mobs.Mobs.GrunonHunter.Phases[1].HardAttacks)
			expect.truthy(Mobs.Attacks.KragCrush.Whiff)
			expect.truthy(Mobs.Attacks.BroodSpit.Linger.Merge)
		end
	)
end
