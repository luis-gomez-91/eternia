--!strict
-- Pruebas de Data/TestShortcut: solo vale en Pruebas y para el dueño, y sus
-- historias existen.

local Quests = require(script.Parent.Quests)
local TestShortcut = require(script.Parent.TestShortcut)

return function(t: any)
	local expect = t.expect

	t.test("solo vale en el place de Pruebas y para el dueño", function()
		expect.equal(TestShortcut.Applies(TestShortcut.PlaceId, TestShortcut.OwnerUserId), TestShortcut.Enabled)
		expect.equal(TestShortcut.Applies(108125709288531, TestShortcut.OwnerUserId), false)
		expect.equal(TestShortcut.Applies(81544283091377, TestShortcut.OwnerUserId), false)
		expect.equal(TestShortcut.Applies(TestShortcut.PlaceId, 1234), false)
	end)

	t.test("las historias existen y ninguna se repite", function()
		local seen: { [string]: boolean } = {}
		for _, id in TestShortcut.Done do
			expect.equal(Quests.ById[id] ~= nil, true)
			expect.equal(seen[id], nil)
			seen[id] = true
		end
	end)
end
