--!strict
-- Pruebas de Data/Music: cada lugar con música, ambiente y detalles bien armados.

local Music = require(script.Parent.Music)
local Tutorial = require(script.Parent.Tutorial)
local World = require(script.Parent.World)

return function(t: any)
	local expect = t.expect

	t.test("los detalles tienen sonido, alcance si suenan en un punto y subárea que existe", function()
		for _, track in Music.Places do
			for _, detail in track.Details do
				expect.truthy(string.match(detail.Sound, "^rbxassetid://%d+$") ~= nil)
				expect.truthy(detail.Volume > 0 and detail.Volume <= 1)
				if detail.At then
					expect.truthy(#detail.At > 0)
					expect.truthy(detail.Range ~= nil and detail.Range > 0)
				end
				if detail.Every then
					expect.truthy(detail.Every[1] > 0 and detail.Every[2] >= detail.Every[1])
				end
				if detail.Subarea then
					expect.truthy(World.Subareas[detail.Subarea] ~= nil)
				end
			end
		end
	end)

	t.test("el molino y el pozo suenan dentro de su subárea y los portales solo si existe su zona", function()
		local mill = Music.Places.Shadowwood.Details[1].At :: { Vector3 }
		local well = Music.Places.RedSands.Details[1].At :: { Vector3 }
		expect.equal((World.SubareaAt(mill[1]) :: any).Id, "MillClearing")
		expect.equal((World.SubareaAt(well[1]) :: any).Id, "SaltOasis")
		local built = 0
		for _, portalDef in World.CityDef.Portals do
			if World.PortalBuilt(portalDef) then
				built += 1
			end
		end
		expect.equal(#(Music.Places.City.Details[1].At :: { Vector3 }), built)
	end)

	t.test("el barco del tutorial tiene música, olas y detalles sin punto fijo", function()
		local ship = Music.Places[Tutorial.Zone]
		expect.truthy(ship ~= nil)
		expect.equal(ship.Music, Music.Places.City.Music)
		expect.truthy(#ship.Details > 0)
		for _, detail in ship.Details do
			expect.truthy(detail.At == nil and detail.Subarea == nil)
		end
	end)
end
