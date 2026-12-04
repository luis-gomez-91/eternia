--!strict
-- Pruebas de Data/Maps: lo que se marca cae dentro de la imagen de su zona.

local Maps = require(script.Parent.Maps)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

return function(t: any)
	local expect = t.expect

	local function inside(zone: string, position: Vector3): boolean
		local at = Maps.ToImage(Maps.Zones[zone], position)
		return at.X > 0 and at.X < 1 and at.Y > 0 and at.Y < 1
	end

	t.test("cada zona tiene su mapa y sus puntos caen dentro", function()
		for zone in World.Zones do
			expect.truthy(Maps.Zones[zone] ~= nil)
		end
		for zone in Maps.Zones do
			local points = Maps.Points(zone)
			expect.truthy(#points > 0)
			for _, point in points do
				expect.truthy(inside(zone, point.Position))
			end
		end
	end)

	t.test("cada objetivo de cada encargo tiene adónde ir", function()
		for _, def in Quests.List do
			for step = 1, #def.Objectives + 1 do
				expect.truthy(#Maps.QuestTargets(def, { Step = step, Count = 0 }) > 0)
			end
		end
	end)

	t.test("un altar ya activado deja de marcarse", function()
		for _, def in Quests.List do
			local points = def.Objectives[1].Points
			if points then
				local left = Maps.QuestTargets(def, { Step = 1, Count = 1, Marks = { ["1"] = true } })
				expect.equal(#left, #points - 1)
			end
		end
	end)
end
