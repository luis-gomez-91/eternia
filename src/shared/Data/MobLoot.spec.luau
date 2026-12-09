--!strict
-- Pruebas de Data/MobLoot (PLAN.md, "Botín por mob").

local ItemIcons = require(script.Parent.ItemIcons)
local Locale = require(script.Parent.Parent.Locale)
local MobLoot = require(script.Parent.MobLoot)
local MobRanks = require(script.Parent.MobRanks)
local Mobs = require(script.Parent.Mobs)

return function(t: any)
	local expect = t.expect

	t.test("cada mob común tiene botín; jefes, invocaciones y tutorial, no", function()
		for _, def in Mobs.Mobs do
			if MobRanks.Eligible(def) then
				expect.truthy(#MobLoot.Lines(def, "Normal") > 0)
			end
		end
		for _, id in { "DeckGoblin", "RootTotem", "EggSac", "BroodSpider", "KragKing", "WarBanner" } do
			expect.equal(#MobLoot.Lines(Mobs.Mobs[id], "Normal"), 0)
		end
	end)

	t.test("cada material tiene nombre e ícono", function()
		for _, id in MobLoot.MaterialOrder do
			expect.truthy(Locale.Has(`Material.{id}`))
			expect.truthy(string.match(ItemIcons.Material[id] or "", "^rbxassetid://%d+$"))
		end
		expect.truthy(string.match(ItemIcons.Insignias, "^rbxassetid://%d+$"))
	end)

	t.test("la columna sale del rango o de ser élite", function()
		expect.equal(MobLoot.TierOf(Mobs.Mobs.GreyWolf), "Normal")
		expect.equal(MobLoot.TierOf(Mobs.Mobs.GreyWolf, "Legendary"), "Legendary")
		expect.equal(MobLoot.TierOf(Mobs.Mobs.GreyFang), "Epic")
		expect.equal(MobLoot.TierOf(Mobs.Mobs.GoblinForeman), "Rare")
		expect.equal(MobLoot.TierOf(Mobs.Mobs.BanditDrummer), "Rare")
	end)

	t.test("el sorteo respeta las probabilidades de cada línea", function()
		local rng = Random.new(11)
		for _, tier in { "Normal", "Rare", "Epic", "Legendary" } :: { MobLoot.Tier } do
			local count: { [string]: number } = {}
			local total = 10000
			for _ = 1, total do
				local drops = MobLoot.Roll(Mobs.Mobs.GreyWolf, tier, 5, false, rng)
				if drops.Gold > 0 then
					count.Gold = (count.Gold or 0) + 1
				end
				for _, list in { drops.Gear :: { string }, drops.Materials } do
					for _, id in list do
						count[id] = (count[id] or 0) + 1
					end
				end
			end
			for _, line in MobLoot.Lines(Mobs.Mobs.GreyWolf, tier) do
				expect.truthy(math.abs((count[line.Id] or 0) / total - line.Chance) < 0.02)
			end
			expect.equal(count.Legendary, nil) -- los mobs del mundo nunca dan Legendario
		end
	end)

	t.test("el élite da su Raro seguro solo la primera muerte del día", function()
		local function rareChance(repeated: boolean): number
			for _, line in MobLoot.Lines(Mobs.Mobs.GreyFang, "Epic", repeated) do
				if line.Id == "Rare" then
					return line.Chance
				end
			end
			return 0
		end
		expect.equal(rareChance(false), 1)
		expect.equal(rareChance(true), 0.3)
	end)
end
