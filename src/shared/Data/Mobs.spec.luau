--!strict
-- Pruebas de Data/Mobs: plantillas y golpe básico (PLAN.md, "Curva de poder").

local Dungeons = require(script.Parent.Dungeons)
local Mobs = require(script.Parent.Mobs)

return function(t: any)
	local expect = t.expect

	t.test("la plantilla da la vida y el daño del mob", function()
		expect.equal(Mobs.BaseHealth(Mobs.Mobs.GoblinRaider), 250)
		expect.equal(Mobs.BaseDamage(Mobs.Mobs.GoblinRaider), 1)
		expect.equal(Mobs.BaseHealth(Mobs.Mobs.GreyFang), 1500)
		expect.equal(Mobs.BaseDamage(Mobs.Mobs.GreyFang), 2)
		-- Sin plantilla, la suya.
		expect.equal(Mobs.BaseHealth(Mobs.Mobs.KragKing), 4000)
	end)

	t.test("el golpe básico cuerpo a cuerpo de los comunes hace 3 por segundo", function()
		for _, id in
			{ "GoblinClub", "WolfBite", "GuardianPunch", "ScorpionClaw", "BanditSlash", "BeetleBite", "MummyPunch" }
		do
			local attack = Mobs.Attacks[id]
			expect.equal(attack.Damage / attack.Cooldown, 3)
		end
	end)

	t.test("en difícil cada jefe de mazmorra tiene un golpe básico sin zona roja", function()
		for _, dungeon in Dungeons.ById do
			for _, room in dungeon.Rooms do
				if not room.Boss then
					continue
				end
				for _, spawnDef in room.Spawns do
					local boss = Mobs.Mobs[spawnDef.Mob]
					expect.truthy(boss.HardDamage)
					for _, phase in boss.Phases or {} do
						local basic = false
						for _, list in { phase.Attacks, phase.HardAttacks or {} } do
							for _, id in list do
								local attack = Mobs.Attacks[id]
								basic = basic or attack.Kind == "Melee" or attack.Homing == true
							end
						end
						expect.truthy(basic)
					end
				end
			end
		end
	end)

	t.test("en difícil los avisos con zona son un 35% más cortos, nunca menos de 0,7 s", function()
		local fall = Mobs.Attacks.BroodFall -- 1,5 s
		expect.equal(Mobs.HardWindUp(fall), 1.5 * 0.65)
		-- 1 s × 0,65 queda en 0,7.
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.GrunonHarpoon), 0.7)
		-- Uno que ya era corto no se alarga.
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.RootLash), 0.7)
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.BroodBurst), 0.7)
		-- Sin zona (golpe básico, lo que sigue al objetivo, llamar), igual que en normal.
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.KragJab), Mobs.Attacks.KragJab.WindUp)
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.BroodFang), Mobs.Attacks.BroodFang.WindUp)
		expect.equal(Mobs.HardWindUp(Mobs.Attacks.BroodCall), Mobs.Attacks.BroodCall.WindUp)
		-- El de las embestidas seguidas también.
		expect.equal(Mobs.HardWindUp(fall, 2), 1.3)
	end)

	t.test("las mecánicas que se esquivan de los jefes de la Guarida pegan en % de la vida", function()
		for _, id in { "GrunonHarpoon", "GrunonTraps", "GrunonRing", "BroodSpit", "BroodRain", "BroodFall" } do
			local percent = Mobs.Attacks[id].HardPercent
			expect.truthy(percent ~= nil and percent > 0 and percent <= 0.6)
		end
		for _, id in { "KragScepter", "KragRoots", "KragWaves", "KragCrown" } do
			expect.truthy(Mobs.Attacks[id].HardPercent ~= nil)
		end
		-- Dos golpes grandes seguidos matan.
		expect.truthy(Mobs.Attacks.BroodFall.HardPercent * 2 > 1)
		expect.truthy(Mobs.Attacks.KragCrown.HardPercent * 2 > 1)
		-- El Golpe aplastante es para que lo reciba el tank: daño fijo.
		expect.equal(Mobs.Attacks.KragCrush.HardPercent, nil)
	end)

	t.test("las mecánicas que se esquivan de los jefes de la Tumba pegan en % de la vida", function()
		for _, id in
			{
				"GuardianSpear",
				"GuardianStomp",
				"GuardianWhirl",
				"GuardianRain",
				"AnkhBolt",
				"AnkhBinding",
				"AnkhPlague",
				"PharaohScepter",
				"PharaohFlail",
				"PharaohOrbs",
				"PharaohWall",
				"PharaohCurse",
			}
		do
			local percent = Mobs.Attacks[id].HardPercent
			expect.truthy(percent ~= nil and percent > 0 and percent <= 0.6)
		end
		-- La Sentencia cae siempre sobre el marcado (el de más vida): daño fijo.
		expect.equal(Mobs.Attacks.PharaohSentence.HardPercent, nil)
		-- La última fase de cada uno ataca más seguido en difícil.
		for _, id in { "SandGuardian", "MummyPriestess", "Pharaoh" } do
			local phases = Mobs.Mobs[id].Phases
			local last = phases[#phases]
			expect.truthy(last.HardCooldown ~= nil and last.HardCooldown < 1)
		end
	end)
	t.test("en difícil cada jefe de la Guarida y la Tumba tiene una zona con forma", function()
		local shaped = 0
		for _, id in { "GrunonHunter", "BroodMother", "KragKing", "SandGuardian", "MummyPriestess", "Pharaoh" } do
			local found = false
			for _, phase in Mobs.Mobs[id].Phases do
				-- La zona reemplaza a otro ataque (`HardAs`) o se suma en difícil.
				local candidates = {}
				for _, attackId in phase.Attacks do
					table.insert(candidates, Mobs.Attacks[attackId].HardAs)
				end
				for _, attackId in phase.HardAttacks or {} do
					table.insert(candidates, attackId)
				end
				for _, attackId in candidates do
					local attack = Mobs.Attacks[attackId]
					if attack and not attack.FullWindUp then
						continue
					end
					if attack then
						found = true
						shaped += 1
						-- Pega en % de la vida, con el aviso entero y su sonido propio.
						expect.truthy(attack.HardPercent ~= nil and attack.HardPercent <= 0.6)
						expect.truthy(attack.FullWindUp)
						expect.truthy(attack.WarnCue ~= nil and attack.WarnCue ~= "BossWarn")
						expect.equal(Mobs.HardWindUp(attack), attack.WindUp)
						local kind = attack.Kind
						expect.truthy(kind == "Cone" or kind == "Stripes" or attack.Hole ~= nil or attack.Holes ~= nil)
					end
				end
			end
			expect.truthy(found)
		end
		expect.truthy(shaped >= 6)
		-- El suelo que se achica: cada golpe con menos hueco.
		local holes = Mobs.Attacks.KragBramble.Holes :: { number }
		for index = 2, #holes do
			expect.truthy(holes[index] < holes[index - 1])
		end
		-- Las franjas siguientes caen sobre los pasillos: pasillo igual al ancho.
		for _, id in { "BroodStrands", "PharaohRays" } do
			local attack = Mobs.Attacks[id]
			expect.equal((attack.Stripes :: any).Lane, attack.Width)
		end
	end)
end
