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
		expect.equal(Mobs.BaseHealth(Mobs.Mobs.KragKing), 7500)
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
end
