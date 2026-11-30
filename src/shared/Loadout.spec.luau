--!strict
-- Pruebas de Shared/Loadout (mismo formato que Mobs/Threat.spec): espacios de
-- la barra, puntos y rangos.

local Loadout = require(script.Parent.Loadout)

return function(t: any)
	local expect = t.expect

	t.test("las activas de clase se desbloquean en los niveles 1, 3 y 6", function()
		expect.equal(Loadout.AbilityAt("Warrior", nil, 1, 1), "Cleave")
		expect.equal(Loadout.AbilityAt("Warrior", nil, 2, 2), nil)
		expect.equal(Loadout.AbilityAt("Warrior", nil, 6, 3), "Charge")
	end)

	t.test("sin especialización la definitiva es la de la clase", function()
		expect.equal(Loadout.AbilityAt("Mage", nil, 50, "Ultimate"), "MeteorShower")
	end)

	t.test("una especialización de otra clase no cuenta", function()
		expect.equal(Loadout.Rankables("Warrior", "Mage.Fire", 20)[1], nil)
	end)

	t.test("los puntos empiezan en el nivel 10 y llegan a 41", function()
		expect.equal(Loadout.FreePoints("Warrior", nil, 9, {}), 0)
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 10, {}), 1)
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 50, {}), 41)
	end)

	t.test("una activa empieza en rango 1 y sube con puntos", function()
		local ranks = {}
		expect.equal(Loadout.Rank("Warrior", "Warrior.Arms", 12, ranks, "Cleave"), 1)
		expect.truthy(Loadout.CanRaise("Warrior", "Warrior.Arms", 12, ranks, "Cleave"))
		ranks.Cleave = 3
		expect.equal(Loadout.FreePoints("Warrior", "Warrior.Arms", 12, ranks), 1)
		ranks.Charge = 2
		expect.falsy(Loadout.CanRaise("Warrior", "Warrior.Arms", 12, ranks, "Cleave"))
	end)

	t.test("no se pasa del rango 5", function()
		expect.falsy(Loadout.CanRaise("Warrior", "Warrior.Arms", 50, { Cleave = 5 }, "Cleave"))
	end)

	t.test("sin especialización no se gastan puntos", function()
		expect.falsy(Loadout.CanRaise("Warrior", nil, 20, {}, "Cleave"))
	end)

	t.test("limpia rangos de habilidades que no tiene o fuera de límite", function()
		local clean = Loadout.Sanitize("Warrior", "Warrior.Arms", 20, { Cleave = 9, Fireball = 3, Charge = 1 })
		expect.equal(clean.Cleave, 5)
		expect.equal(clean.Fireball, nil)
		expect.equal(clean.Charge, nil)
	end)

	t.test("reinicia los rangos si gastan más puntos de los que hay", function()
		local clean = Loadout.Sanitize("Warrior", "Warrior.Arms", 10, { Cleave = 5 })
		expect.equal(clean.Cleave, nil)
	end)

	t.test("cada rango suma 10% de daño", function()
		expect.equal(Loadout.RankMultiplier(1), 1)
		expect.equal(Loadout.RankMultiplier(5), 1.4)
	end)

	t.test("Fuego: activas de especialización en los niveles 10, 20 y 30", function()
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 10, 4), "Fireball")
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 19, 5), nil)
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 30, 6), "MeteorShower")
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 6, 3), "ManaBarrier")
	end)

	t.test("la definitiva provisoria no se repite si ya es activa de la rama", function()
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 29, "Ultimate"), "MeteorShower")
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 30, "Ultimate"), nil)
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Frost", 30, "Ultimate"), "MeteorShower")
		expect.equal(Loadout.AbilityAt("Mage", "Mage.Fire", 50, "Ultimate"), "Phoenix")
	end)

	t.test("las pasivas se desbloquean en rango 0 en los niveles 15, 25, 35 y 40", function()
		expect.equal(Loadout.Rank("Mage", "Mage.Fire", 14, {}, "Ignition"), 0)
		expect.truthy(Loadout.CanRaise("Mage", "Mage.Fire", 15, {}, "Ignition"))
		expect.falsy(Loadout.CanRaise("Mage", "Mage.Fire", 24, {}, "RisingHeat"))
		expect.truthy(Loadout.CanRaise("Mage", "Mage.Fire", 40, {}, "Pyromaniac"))
	end)

	t.test("la definitiva va de 1 a 3", function()
		expect.equal(Loadout.Rank("Mage", "Mage.Fire", 50, {}, "Phoenix"), 1)
		expect.falsy(Loadout.CanRaise("Mage", "Mage.Fire", 50, { Phoenix = 3 }, "Phoenix"))
	end)

	t.test("el rango 5 suma el efecto extra", function()
		local AbilityData = require(script.Parent.Data.Abilities)
		local fireball = AbilityData.Actives.Fireball
		expect.equal(Loadout.WithRank(fireball, 4).Ground, nil)
		expect.truthy(Loadout.WithRank(fireball, 5).Ground)
		expect.equal(Loadout.WithRank(AbilityData.Actives.MeteorShower, 5).Ticks, 4)
	end)

	t.test("Armas: el Torbellino pasa a activa en el 30 y deja libre la definitiva", function()
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Arms", 29, "Ultimate"), "Whirlwind")
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Arms", 30, 6), "Whirlwind")
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Arms", 30, "Ultimate"), nil)
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Fury", 30, "Ultimate"), "Whirlwind")
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Arms", 50, "Ultimate"), "Avatar")
		expect.equal(Loadout.AbilityAt("Warrior", "Warrior.Guardian", 50, "Ultimate"), "Bastion")
	end)

	t.test("el rango sube el crítico extra y la reducción de daño", function()
		local AbilityData = require(script.Parent.Data.Abilities)
		local reckless = Loadout.WithRank(AbilityData.Actives.Recklessness, 3)
		expect.equal(math.floor((reckless.CritBonus :: number) * 1000 + 0.5), 300)
		local wall = Loadout.WithRank(AbilityData.Actives.ShieldWall, 5)
		expect.equal(math.floor((wall.Reduction :: number) * 1000 + 0.5), 560)
		expect.equal(wall.Duration, 12)
	end)

	t.test("Paladín: cada rama llena sus espacios y su definitiva en el 50", function()
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Protection", 30, 6), "DevotionAura")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Holy", 10, 4), "HolyLight")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Retribution", 20, 5), "DivineStorm")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Holy", 49, "Ultimate"), "DawnHammer")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Protection", 50, "Ultimate"), "DivineDefender")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Holy", 50, "Ultimate"), "Dawn")
		expect.equal(Loadout.AbilityAt("Paladin", "Paladin.Retribution", 50, "Ultimate"), "AvengingWrath")
		expect.equal(#Loadout.Tree("Paladin", "Paladin.Retribution"), 11)
	end)

	t.test("el rango sube la curación por daño del Faro y acorta la Luz sagrada en el 5", function()
		local AbilityData = require(script.Parent.Data.Abilities)
		local beacon = Loadout.WithRank(AbilityData.Actives.BeaconOfLight, 3)
		expect.equal(math.floor((beacon.HealShare :: number) * 1000 + 0.5), 720)
		expect.equal(Loadout.WithRank(AbilityData.Actives.HolyLight, 5).CastTime, 0.75)
		-- El escudo del rango 5 también sube con el rango: 0,2 × 1,4.
		local hands = Loadout.WithRank(AbilityData.Actives.LayOnHands, 5)
		expect.equal(math.floor((hands.Absorb :: number) * 1000 + 0.5), 280)
	end)
	t.test("Ranger: cada rama llena sus espacios y su definitiva en el 50", function()
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Marksman", 10, 4), "AimedShot")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Beasts", 30, 6), "KillCommand")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Trapper", 20, 5), "PoisonBomb")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Trapper", 49, "Ultimate"), "Volley")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Marksman", 50, "Ultimate"), "ArrowStorm")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Beasts", 50, "Ultimate"), "Stampede")
		expect.equal(Loadout.AbilityAt("Ranger", "Ranger.Trapper", 50, "Ultimate"), "Minefield")
		expect.equal(#Loadout.Tree("Ranger", "Ranger.Beasts"), 11)
	end)

	t.test("el rango conserva el veneno y cambia lo del rango 5 del Ranger", function()
		local AbilityData = require(script.Parent.Data.Abilities)
		local bomb = Loadout.WithRank(AbilityData.Actives.PoisonBomb, 3)
		expect.equal((bomb.Dot :: any).Poison, true)
		expect.equal(math.floor(((bomb.Dot :: any).Damage :: number) * 10 + 0.5), 60)
		expect.equal(Loadout.WithRank(AbilityData.Actives.AimedShot, 5).CastTime, 0.75)
		expect.equal(Loadout.WithRank(AbilityData.Actives.CallBeast, 5).Interval, 1.2)
		expect.equal(Loadout.WithRank(AbilityData.Actives.RapidFire, 5).Ticks, 8)
	end)
end
