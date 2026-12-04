--!strict
-- Pruebas de Data/Stances y de las reglas de armas de una y dos manos.

local AbilityData = require(script.Parent.Abilities)
local Classes = require(script.Parent.Classes)
local GearLooks = require(script.Parent.GearLooks)
local Items = require(script.Parent.Items)
local Poses = require(script.Parent.Poses)
local Stances = require(script.Parent.Stances)

local function item(slot: string, weapon: string?, class: string?): any
	return { Id = slot, Slot = slot, Rarity = "Common", Level = 1, Class = class or "Warrior", Weapon = weapon }
end

return function(t: any)
	local expect = t.expect
	local sword, greatsword, shield = item("MainHand"), item("MainHand", "Greatsword"), item("OffHand")
	local second = Items.ToOffHand(sword)

	t.test("la postura sale de lo puesto y solo la tiene el Warrior", function()
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ greatsword })), "TwoHand")
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword, shield })), "Shield")
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword })), nil)
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword, second })), "Dual")
		expect.falsy(Stances.HasShield(GearLooks.Describe({ sword, second })))
		expect.equal(Stances.Of("Paladin", GearLooks.Describe({ shield })), nil)
		expect.truthy(Stances.HasShield(GearLooks.Describe({ sword, shield })))
		expect.falsy(Stances.HasShield(GearLooks.Describe({ greatsword })))
		expect.falsy(Stances.HasShield(nil))
		expect.equal(Stances.Of("Warrior", nil), nil)
	end)

	t.test("las poses y los ataques de cada postura existen", function()
		for _, def in Stances.Defs do
			for _, pose in def.Poses do
				expect.truthy(Poses[pose])
			end
		end
		for _, class in Classes do
			for stance, ability in class.StanceAttacks or {} do
				expect.truthy(Stances.Defs[stance])
				expect.truthy(AbilityData.Abilities[ability])
			end
		end
	end)

	t.test("cada estilo pega a su ritmo, con el mismo daño por segundo", function()
		local function rate(id: string): (number, number)
			local damage, time = 0, 0
			for _, hit in AbilityData.Abilities[id].Hits do
				damage += hit.Damage
				time += hit.Recovery
			end
			return damage / time, time
		end
		local one, oneTime = rate("WarriorCombo")
		local two, twoTime = rate("WarriorGreatCombo")
		expect.truthy(math.abs(two / one - 1) < 0.02)
		expect.truthy(twoTime > oneTime)
		local dual = rate("WarriorDualCombo")
		expect.truthy(math.abs(dual / one - 1) < 0.02)
		local hits = AbilityData.Abilities
		expect.truthy(hits.WarriorDualCombo.Hits[1].Recovery < hits.WarriorCombo.Hits[1].Recovery)
	end)

	t.test("un arma de dos manos saca la secundaria, y al revés", function()
		expect.truthy(Items.IsTwoHand(greatsword) and not Items.IsTwoHand(sword))
		expect.truthy(Items.IsTwoHand(item("MainHand", nil, "Mage")))
		local both = { MainHand = sword, OffHand = shield }
		expect.equal(Items.Displaced(greatsword, both), shield)
		expect.equal(Items.Displaced(sword, both), nil)
		expect.equal(Items.Displaced(shield, { MainHand = greatsword }), greatsword)
		-- La mochila llena no deja: salen dos y entra uno.
		expect.equal(Items.BagAfterEquip(greatsword, 40, both), 41)
		expect.equal(Items.BagAfterEquip(shield, 40, { MainHand = greatsword }), 40)
		expect.equal(Items.BagAfterEquip(sword, 40, both), 40)
	end)

	t.test("una espada va en la secundaria y vuelve a la mochila igual que salió", function()
		expect.truthy(Items.CanOffHand(sword))
		expect.falsy(Items.CanOffHand(greatsword) or Items.CanOffHand(shield))
		expect.falsy(
			Items.CanOffHand(item("MainHand", nil, "Paladin")) or Items.CanOffHand(item("MainHand", nil, "Mage"))
		)
		expect.equal(second.Slot, "OffHand")
		expect.equal(second.Id, sword.Id)
		local back = Items.ToBag(second)
		expect.equal(back.Slot, "MainHand")
		expect.equal(back.Weapon, nil)
		expect.equal(Items.ToBag(shield), shield)
		expect.equal(Items.ToBag(greatsword), greatsword)
		expect.truthy(Items.FitsClass(second, "Warrior") and not Items.FitsClass(second, "Paladin"))
		expect.equal(Items.Displaced(second, { MainHand = greatsword }), greatsword)
		expect.equal(Items.Displaced(greatsword, { MainHand = sword, OffHand = second }), second)
	end)

	t.test("la segunda arma da Crítico y Celeridad, y menos stat principal", function()
		local level = 1
		local dual = Items.TotalStats(level, "Warrior", { sword, second })
		local two = Items.TotalStats(level, "Warrior", { greatsword })
		expect.equal(dual.Crit, two.Crit + 2)
		expect.equal(dual.Haste, two.Haste + 2)
		expect.truthy(dual.Main < two.Main)
		expect.equal(dual.Armor, two.Armor)
	end)

	t.test("el mandoble tiene el Poder de la espada y el escudo juntos", function()
		expect.equal(Items.TotalPower({ greatsword }), Items.TotalPower({ sword, shield }))
	end)

	t.test("al Warrior le caen espadas y mandobles", function()
		local rng, found = Random.new(1), { Sword = 0, Greatsword = 0 }
		for _ = 1, 200 do
			local loot = { Chance = 1, Rarities = { Common = 1 }, Slots = { MainHand = 1 } } :: any
			local drop = Items.Roll(loot, 1, "Warrior", rng)
			if drop.Class == "Warrior" then
				found[drop.Weapon or "Sword"] += 1
			else
				expect.equal(drop.Weapon, nil)
			end
		end
		expect.truthy(found.Sword > 50 and found.Greatsword > 50)
	end)
end
