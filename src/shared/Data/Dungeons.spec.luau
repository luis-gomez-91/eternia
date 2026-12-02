--!strict
-- Pruebas de Data/Dungeons (mismo formato que Mobs/Threat.spec).

local Dungeons = require(script.Parent.Dungeons)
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
				expect.truthy(#room.Spawns > 0)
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
		expect.equal(#Dungeons.SpawnsOf(palisade, "Hard"), #Dungeons.SpawnsOf(palisade, "Normal") + 1)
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
		expect.equal(Dungeons.Checkpoint(Den, { [1] = true, [2] = true }), 2)
		expect.equal(Dungeons.Checkpoint(Den, { [1] = true, [2] = true, [3] = true }), 3)
		expect.equal(Dungeons.BossCount(Den), 2)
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
end
