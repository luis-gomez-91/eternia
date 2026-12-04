--!strict
-- Pruebas de Data/Uniques (fichas/objetos/OBJETOS.md, "Únicos de jefes").

local Classes = require(script.Parent.Classes)
local Dungeons = require(script.Parent.Dungeons)
local ItemIcons = require(script.Parent.ItemIcons)
local Items = require(script.Parent.Items)
local Locale = require(script.Parent.Parent.Locale)
local Uniques = require(script.Parent.Uniques)

return function(t: any)
	local expect = t.expect

	t.test("22 únicos por mazmorra: 7, 7 y 8 por jefe", function()
		expect.equal(#Uniques.List, 44)
		for _, bossId in { "GrunonHunter", "BroodMother", "SandGuardian", "MummyPriestess" } do
			expect.equal(#Uniques.OfBoss[bossId], 7)
		end
		expect.equal(#Uniques.OfBoss.KragKing, 8)
		expect.equal(#Uniques.OfBoss.Pharaoh, 8)
	end)

	t.test("cada uno tiene nombre e ícono propios", function()
		for _, def in Uniques.List do
			expect.truthy(Locale.Has(`Item.Unique.{def.Id}`))
			expect.truthy(ItemIcons.Unique[def.Id])
		end
	end)

	t.test("cada clase tiene algo en cada jefe y puede usarlo", function()
		for classId in Classes do
			for _, list in Uniques.OfBoss do
				local count = 0
				for _, def in list do
					local item = Uniques.Make(def, classId, "Rare", 10)
					if item then
						count += 1
						expect.truthy(Items.FitsClass(item, classId))
						expect.equal(Items.NameOf(item), Locale.T(`Item.Unique.{def.Id}`))
						expect.equal(ItemIcons.Of(item), ItemIcons.Unique[def.Id])
					end
				end
				expect.truthy(count > 0)
			end
		end
	end)

	t.test("el arma cae en la versión de la clase", function()
		local staff = Uniques.ById.KragStaff
		local warlock = Uniques.Make(staff, "Warlock", "Rare", 10) :: Items.Item
		expect.equal(warlock.Weapon, "Staff")
		expect.equal(warlock.Class, "Warlock")
		expect.truthy(Items.IsTwoHand(warlock))
		expect.equal((Uniques.Make(staff, "Mage", "Rare", 10) :: Items.Item).Weapon, nil)
		expect.equal(Uniques.Make(staff, "Warrior", "Rare", 10), nil)
	end)

	t.test("cae con la probabilidad y la rareza de cada modo", function()
		local rng = Random.new(5)
		for _, mode in { "Normal", "Hard" } :: { Dungeons.Mode } do
			local drops, own = 0, 0
			for _ = 1, 4000 do
				local item = Uniques.Roll("KragKing", mode, 10, "Ranger", rng)
				if item then
					drops += 1
					own += if Items.FitsClass(item, "Ranger") then 1 else 0
					expect.truthy(Uniques.Rarities[mode][item.Rarity])
				end
			end
			expect.truthy(math.abs(drops / 4000 - Uniques.DropChance[mode]) < 0.04)
			expect.truthy(own / drops > 0.78)
		end
		expect.equal(Uniques.Roll("GreyWolf", "Normal", 10, "Ranger", rng), nil)
	end)

	t.test("la tienda pide nivel, clase, Insignias y lugar", function()
		local bow = Uniques.ById.KragBow
		expect.equal(Uniques.BuyError(bow, "Normal", "Ranger", 10, 100, 0), nil)
		expect.equal(Uniques.BuyError(bow, "Hard", "Ranger", 9, 500, 0), "Level")
		expect.equal(Uniques.BuyError(bow, "Normal", "Mage", 10, 100, 0), "Class")
		expect.equal(Uniques.BuyError(bow, "Normal", "Ranger", 10, 99, 0), "Insignias")
		expect.equal(Uniques.BuyError(bow, "Normal", "Ranger", 10, 100, Items.InventorySize), "Full")
	end)

	t.test("la pieza de la tienda no pasa el nivel del jugador", function()
		local bow = Uniques.ById.KragBow
		expect.equal((Uniques.ShopItem(bow, "Normal", "Ranger", 8) :: Items.Item).Level, 8)
		expect.equal((Uniques.ShopItem(bow, "Normal", "Ranger", 50) :: Items.Item).Level, 10)
		local epic = Uniques.ShopItem(bow, "Hard", "Ranger", 50) :: Items.Item
		expect.equal(epic.Level, 12)
		expect.equal(epic.Rarity, "Epic")
	end)

	t.test("las armas del jefe final tienen efecto, con su texto completo", function()
		local count = 0
		for _, def in Uniques.List do
			local weapon = def.Slot == "MainHand" and (def.Boss == "KragKing" or def.Boss == "Pharaoh")
			expect.equal(Uniques.Effects[def.Id] ~= nil, weapon)
			for classId in def.Classes or {} do
				local text = Uniques.EffectText(Uniques.Make(def, classId, "Rare", 10) :: Items.Item)
				expect.equal(text ~= nil, weapon)
				if text then
					count += 1
					expect.truthy(Locale.Has(`Item.Effect.{def.Id}`))
					expect.falsy(string.find(text, "[{}]"))
				end
			end
		end
		expect.equal(count, 14)
	end)

	t.test("solo actúa el arma puesta", function()
		local bow = Uniques.Make(Uniques.ById.KragBow, "Ranger", "Rare", 10) :: Items.Item
		local seal = Uniques.Make(Uniques.ById.KragSeal, "Ranger", "Rare", 10) :: Items.Item
		expect.equal(Uniques.EffectOf({ seal, bow }), "KragBow")
		expect.equal(Uniques.EffectOf({ seal }), nil)
		expect.equal(Uniques.EffectOf({}), nil)
	end)
end
