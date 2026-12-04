--!strict
-- Pruebas de Data/Stances y de las reglas de armas de una y dos manos.

local AbilityData = require(script.Parent.Abilities)
local Classes = require(script.Parent.Classes)
local Gear = require(script.Parent.Gear)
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

	t.test("la postura sale de lo puesto", function()
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ greatsword })), "TwoHand")
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword, shield })), "Shield")
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword })), nil)
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ sword, second })), "Dual")
		expect.falsy(Stances.HasShield(GearLooks.Describe({ sword, second })))
		expect.equal(Stances.Of("Paladin", GearLooks.Describe({ item("MainHand", nil, "Paladin") })), nil)
		expect.equal(Stances.Of("Paladin", GearLooks.Describe({ item("MainHand", nil, "Paladin"), shield })), "Shield")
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

	t.test("la ballesta dispara más lento, con el mismo daño y Energía por segundo que el arco", function()
		local bow, crossbow = AbilityData.Abilities.RangerShot, AbilityData.Abilities.CrossbowShot
		local bowHit, hit = bow.Hits[1], crossbow.Hits[1]
		expect.truthy(hit.Recovery > bowHit.Recovery)
		expect.truthy(math.abs((hit.Damage / hit.Recovery) / (bowHit.Damage / bowHit.Recovery) - 1) < 0.02)
		expect.truthy(
			math.abs((crossbow.ResourcePerHit / hit.Recovery) / (bow.ResourcePerHit / bowHit.Recovery) - 1) < 0.02
		)
	end)

	t.test("la ballesta del Ranger y el bastón del Brujo son de dos manos", function()
		local crossbow, staff = item("MainHand", "Crossbow", "Ranger"), item("MainHand", "Staff", "Warlock")
		expect.truthy(Items.IsTwoHand(crossbow) and Items.IsTwoHand(staff))
		expect.equal(Stances.Of("Ranger", GearLooks.Describe({ crossbow })), "Crossbow")
		expect.equal(Stances.Of("Ranger", GearLooks.Describe({ item("MainHand", nil, "Ranger") })), nil)
		expect.equal(Stances.Of("Warlock", GearLooks.Describe({ staff })), "Staff")
		expect.equal(GearLooks.Held(GearLooks.Describe({ crossbow }))[1].Model, "CrossbowWeapon1")
		expect.equal(GearLooks.Held(GearLooks.Describe({ staff }))[1].Model, "StaffWeapon1")
	end)

	t.test("el martillo del Paladín es de dos manos, con su postura y su golpe", function()
		local hammer = item("MainHand", "Hammer", "Paladin")
		expect.truthy(Items.IsTwoHand(hammer))
		expect.equal(Stances.Of("Paladin", GearLooks.Describe({ hammer })), "Hammer")
		expect.equal(GearLooks.Held(GearLooks.Describe({ hammer }))[1].Model, "HammerWeapon1")
		expect.equal(Items.Displaced(hammer, { MainHand = item("MainHand", nil, "Paladin"), OffHand = shield }), shield)
		local mace, two = AbilityData.Abilities.PaladinCombo, AbilityData.Abilities.PaladinHammerCombo
		local function sum(def: any, field: string): number
			local total = 0
			for _, hit in def.Hits do
				total += hit[field]
			end
			return total
		end
		local maceTime, twoTime = sum(mace, "Recovery"), sum(two, "Recovery")
		expect.truthy(twoTime > maceTime)
		expect.truthy(math.abs((sum(two, "Damage") / twoTime) / (sum(mace, "Damage") / maceTime) - 1) < 0.02)
		expect.truthy(math.abs((two.ResourcePerHit / twoTime) / (mace.ResourcePerHit / maceTime) - 1) < 0.02)
	end)

	t.test("el hacha del Warrior va en cualquier mano y la grande, en las dos", function()
		local axe, greatAxe = item("MainHand", "Axe"), item("MainHand", "GreatAxe")
		expect.truthy(Items.CanOffHand(axe) and Items.IsTwoHand(greatAxe))
		expect.falsy(Items.CanOffHand(greatAxe))
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ greatAxe })), "TwoHand")
		expect.equal(Stances.Of("Warrior", GearLooks.Describe({ axe, shield })), "Shield")
		-- En la secundaria sigue siendo un hacha, y vuelve igual a la mochila.
		local off = Items.ToOffHand(axe)
		expect.equal(off.Weapon, "Axe")
		expect.equal(Items.ToBag(off).Weapon, "Axe")
		expect.equal(Items.ToBag(off).Slot, "MainHand")
		expect.truthy(Items.FitsClass(off, "Warrior") and not Items.FitsClass(off, "Paladin"))
		local look = GearLooks.Describe({ sword, off })
		expect.equal(Stances.Of("Warrior", look), "Dual")
		local held = GearLooks.Held(look)
		expect.equal(held[1].Model, "WarriorWeapon1")
		expect.equal(held[2].Model, "AxeWeapon1")
		expect.equal(held[2].Hand, "LeftHand")
	end)

	t.test("cada tipo de arma da su Crítico, su Celeridad o su Aguante", function()
		for classId in Classes do
			local bare = Items.TotalStats(1, classId, {})
			for _, weapon in { false, table.unpack(Items.ClassWeapons[classId] or {}) } :: { any } do
				local piece = item("MainHand", weapon or nil, classId)
				expect.truthy(Gear.WeaponBonus[weapon or classId])
				local with = Items.TotalStats(1, classId, { piece })
				expect.truthy(with.Crit > bare.Crit or with.Haste > bare.Haste or with.Stamina > bare.Stamina)
			end
		end
		local bow = Items.TotalStats(1, "Ranger", { item("MainHand", nil, "Ranger") })
		local crossbow = Items.TotalStats(1, "Ranger", { item("MainHand", "Crossbow", "Ranger") })
		expect.equal(bow.Haste, crossbow.Haste + 2)
		expect.equal(crossbow.Crit, bow.Crit + 2)
		expect.equal(bow.Main, crossbow.Main)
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
		-- El mandoble da Crítico y la espada principal, Celeridad.
		expect.equal(dual.Crit, two.Crit)
		expect.equal(dual.Haste, two.Haste + 4)
		expect.truthy(dual.Main < two.Main)
		expect.equal(dual.Armor, two.Armor)
	end)

	t.test("los hechiceros llevan libro u orbe con un arma de una mano", function()
		local staff, wand = item("MainHand", nil, "Mage"), item("MainHand", "Wand", "Mage")
		local book, orb = item("OffHand", "Book", "Mage"), item("OffHand", "Orb", "Mage")
		expect.truthy(Items.IsTwoHand(staff) and not Items.IsTwoHand(wand))
		expect.falsy(Items.IsTwoHand(item("MainHand", nil, "Warlock")))
		expect.equal(Items.Displaced(staff, { MainHand = wand, OffHand = book }), book)
		expect.equal(Items.Displaced(book, { MainHand = staff }), staff)
		expect.equal(Items.ToBag(book), book)
		expect.truthy(Items.FitsClass(book, "Priest") and Items.FitsClass(book, "Warlock"))
		expect.falsy(Items.FitsClass(orb, "Priest") or Items.FitsClass(book, "Paladin"))
		expect.falsy(Items.IsShield(book) or Items.CanOffHand(wand))
		local look = GearLooks.Describe({ wand, orb })
		expect.equal(Stances.Of("Mage", look), "Focus")
		expect.equal(Stances.Of("Mage", GearLooks.Describe({ staff })), "Staff")
		expect.falsy(Stances.HasShield(look))
		local held = GearLooks.Held(look)
		expect.equal(held[1].Model, "WarlockWeapon1")
		expect.equal(held[2].Model, "Orb1")
		expect.equal(held[2].Hand, "LeftHand")
	end)

	t.test("el libro da Celeridad, el orbe Crítico, y los dos menos Intelecto que el bastón", function()
		local wand = item("MainHand", "Wand", "Mage")
		local two = Items.TotalStats(1, "Mage", { item("MainHand", nil, "Mage") })
		local book = Items.TotalStats(1, "Mage", { wand, item("OffHand", "Book", "Mage") })
		local orb = Items.TotalStats(1, "Mage", { wand, item("OffHand", "Orb", "Mage") })
		-- El bastón da Celeridad y la varita, Crítico.
		expect.equal(book.Haste, two.Haste)
		expect.equal(book.Crit, two.Crit + 2)
		expect.equal(orb.Crit, two.Crit + 4)
		expect.equal(orb.Haste, two.Haste - 2)
		expect.truthy(book.Main < two.Main and orb.Main == book.Main)
	end)

	t.test("a cada clase le cae solo la secundaria que usa", function()
		local rng = Random.new(2)
		local loot = { Chance = 1, Rarities = { Common = 1 }, Slots = { OffHand = 1 } } :: any
		for classId in Classes do
			for _ = 1, 50 do
				local drop = Items.Roll(loot, 1, classId, rng)
				expect.truthy(Items.FitsClass(drop, drop.Class :: string))
				expect.equal(drop.Slot, if drop.Class == "Ranger" then "MainHand" else "OffHand")
			end
		end
	end)

	t.test("el mandoble tiene el Poder de la espada y el escudo juntos", function()
		expect.equal(Items.TotalPower({ greatsword }), Items.TotalPower({ sword, shield }))
	end)

	t.test("a cada clase le caen todas sus armas por igual", function()
		local rng, loot = Random.new(1), { Chance = 1, Rarities = { Common = 1 }, Slots = { MainHand = 1 } } :: any
		for classId, weapons in Items.ClassWeapons do
			local found, total = {}, 0
			for _ = 1, 400 do
				local drop = Items.Roll(loot, 1, classId, rng)
				if drop.Class == classId then
					local id = drop.Weapon or classId
					found[id] = (found[id] or 0) + 1
					total += 1
				end
			end
			for _, id in { classId, table.unpack(weapons) } do
				expect.truthy((found[id] or 0) > total / (#weapons + 1) * 0.6)
			end
		end
	end)
end
