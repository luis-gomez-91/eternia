--!strict
-- Pruebas de Data/Mobs: plantillas y golpe básico (PLAN.md, "Curva de poder").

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
end
