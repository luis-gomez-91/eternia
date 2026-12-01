--!strict
-- Pruebas de Data/ZoneEvents: datos del evento del Bosque Sombrío y las reglas
-- de medallas, nivel de los mobs y oleadas.

local Mobs = require(script.Parent.Mobs)
local World = require(script.Parent.World)
local ZoneEvents = require(script.Parent.ZoneEvents)

return function(t: any)
	local expect = t.expect
	local invasion = ZoneEvents.ById.GoblinInvasion

	t.test("la invasión goblin sale cada 30 min, dura 5 y ataca el molino", function()
		expect.equal(invasion.Interval, 1800)
		expect.equal(invasion.Duration, 300)
		expect.equal(invasion.Warning, 30)
		expect.equal(invasion.Target, World.Shadowwood.Mill)
		expect.truthy(World.Zones[invasion.Zone] ~= nil)
		expect.truthy(World.Subareas[invasion.Subarea] ~= nil)
		expect.equal(#invasion.Waves, 3)
		for _, wave in invasion.Waves do
			expect.truthy(wave.At < invasion.Duration)
			for _, group in wave.Mobs do
				expect.truthy(Mobs.Mobs[group.Mob] ~= nil)
			end
		end
		-- Con la tercera oleada llega el Portaestandarte, que pone el estandarte.
		local last = invasion.Waves[3].Mobs
		expect.equal(last[#last].Mob, "GoblinStandardBearer")
		expect.truthy(Mobs.Mobs[invasion.BannerMob].Aura ~= nil)
	end)

	t.test("medallas: bronce desde 10%, plata desde 40% y oro desde 70% si se salvó", function()
		expect.equal(ZoneEvents.Tier(100, 100, true), "Gold")
		expect.equal(ZoneEvents.Tier(70, 100, true), "Gold")
		expect.equal(ZoneEvents.Tier(100, 100, false), "Silver")
		expect.equal(ZoneEvents.Tier(69, 100, true), "Silver")
		expect.equal(ZoneEvents.Tier(40, 100, true), "Silver")
		expect.equal(ZoneEvents.Tier(39, 100, true), "Bronze")
		expect.equal(ZoneEvents.Tier(10, 100, false), "Bronze")
		expect.equal(ZoneEvents.Tier(9, 100, true), nil)
		expect.equal(ZoneEvents.Tier(0, 100, true), nil)
		-- La recompensa sube con la medalla.
		local r = invasion.Rewards
		expect.truthy(r.Bronze.Xp < r.Silver.Xp and r.Silver.Xp < r.Gold.Xp)
		expect.equal(r.Gold.Xp, 500)
	end)

	t.test("los goblins salen al nivel del mejor jugador, entre 3 y 10", function()
		expect.equal(ZoneEvents.MobLevel(invasion, {}), 3)
		expect.equal(ZoneEvents.MobLevel(invasion, { 1, 2 }), 3)
		expect.equal(ZoneEvents.MobLevel(invasion, { 2, 6, 4 }), 6)
		expect.equal(ZoneEvents.MobLevel(invasion, { 25 }), 10)
	end)

	t.test("cada oleada sale una sola vez", function()
		expect.equal(table.concat(ZoneEvents.WavesBetween(invasion, -1, 0), ","), "1")
		expect.equal(#ZoneEvents.WavesBetween(invasion, 0, 69), 0)
		expect.equal(table.concat(ZoneEvents.WavesBetween(invasion, 69, 71), ","), "2")
		expect.equal(table.concat(ZoneEvents.WavesBetween(invasion, 0, 300), ","), "2,3")
	end)
end
