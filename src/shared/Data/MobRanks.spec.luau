--!strict
-- Pruebas de Data/MobRanks (PLAN.md, "Rangos de los mobs").

local MobRanks = require(script.Parent.MobRanks)
local Mobs = require(script.Parent.Mobs)

return function(t: any)
	local expect = t.expect

	t.test("solo los mobs comunes pueden tener rango", function()
		for _, id in { "GoblinRaider", "GreyWolf", "VenomSpider", "MossGuardian", "Bandit", "Mummy" } do
			expect.truthy(MobRanks.Eligible(Mobs.Mobs[id]))
		end
		-- Élites (con nombre o de plantilla), jefes, objetos y ayudantes.
		for _, id in { "GreyFang", "GoblinForeman", "BanditChief", "ClearingOgre", "RootTotem", "BroodSpider" } do
			expect.falsy(MobRanks.Eligible(Mobs.Mobs[id]))
		end
	end)

	t.test("reaparece Raro cerca de 1 de cada 15 veces", function()
		local rng = Random.new(7)
		local rares = 0
		for _ = 1, 15000 do
			if MobRanks.RollRespawn(Mobs.Mobs.GreyWolf, rng) == "Rare" then
				rares += 1
			end
		end
		expect.truthy(rares > 850 and rares < 1150)
		for _ = 1, 200 do
			expect.equal(MobRanks.RollRespawn(Mobs.Mobs.GreyFang, rng), nil)
		end
	end)

	t.test("cada rango da sus rasgos, sin repetir ni los que el mob ya tiene", function()
		local rng = Random.new(3)
		local counts = { Rare = 1, Epic = 2, Legendary = 3 }
		for rank, count in counts do
			for _ = 1, 100 do
				local traits = MobRanks.RollTraits(Mobs.Mobs.MossGuardian, rank :: any, rng)
				expect.equal(#traits, count)
				local seen = {}
				for _, trait in traits do
					expect.equal(seen[trait], nil)
					seen[trait] = true
				end
				expect.equal(seen.Tough, nil) -- ya tiene Piel dura
			end
		end
	end)

	t.test("el rango suma pasivas, ataques y velocidad sin tocar el mob original", function()
		local wolf = Mobs.Mobs.GreyWolf
		local ranked = MobRanks.Apply(wolf, "Epic", { "Swift", "Venom", "Shield" })
		expect.truthy(table.find(ranked.Passives or {}, "Venom"))
		expect.truthy(table.find(ranked.Passives or {}, "Pack")) -- conserva las suyas
		expect.truthy(table.find(ranked.Attacks, "RankShield"))
		expect.truthy(table.find(ranked.Attacks, "RankQuake"))
		expect.truthy(table.find(ranked.Attacks, "WolfBite"))
		expect.truthy(ranked.WalkSpeed > wolf.WalkSpeed)
		expect.equal(#wolf.Attacks, 2)
		expect.equal(#(wolf.Passives or {}), 1)
	end)

	t.test("los ataques de rango existen y no alejan a los tiradores", function()
		local known = {}
		for _, rankDef in MobRanks.Ranks do
			table.move(rankDef.Attacks, 1, #rankDef.Attacks, #known + 1, known)
		end
		for _, trait in MobRanks.Traits do
			if trait.Attack then
				table.insert(known, trait.Attack)
			end
		end
		for _, id in known do
			local attack = Mobs.Attacks[id]
			expect.truthy(attack)
			-- Los tiradores se acercan hasta su ataque más largo (26 o más).
			expect.truthy(attack.Kind == "Summon" or attack.Range < 26)
		end
	end)
end
