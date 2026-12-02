--!strict
-- Pruebas de Data/Hazards (mismo formato que Mobs/Threat.spec).

local Dungeons = require(script.Parent.Dungeons)
local Hazards = require(script.Parent.Hazards)
local Mobs = require(script.Parent.Mobs)

return function(t: any)
	local expect = t.expect

	t.test("el círculo cuenta el borde con margen", function()
		local center = Vector3.new(10, 0, 10)
		expect.truthy(Hazards.InCircle(center, 3, Vector3.new(12, 5, 10)))
		expect.truthy(Hazards.InCircle(center, 3, Vector3.new(14, 0, 10))) -- 4 <= 3 + 1,2
		expect.falsy(Hazards.InCircle(center, 3, Vector3.new(15, 0, 10)))
	end)

	t.test("la franja es larga a lo largo y angosta al costado", function()
		local center = Vector3.new(0, 0, 0)
		local along = Vector3.xAxis
		expect.truthy(Hazards.InStrip(center, along, 30, 5, Vector3.new(14, 0, 2)))
		expect.falsy(Hazards.InStrip(center, along, 30, 5, Vector3.new(14, 0, 5)))
		expect.falsy(Hazards.InStrip(center, along, 30, 5, Vector3.new(17, 0, 0)))
	end)

	t.test("las franjas de una tanda no se tocan y la primera busca al jugador", function()
		local rng = Random.new(7)
		for _ = 1, 50 do
			local offsets = Hazards.StripOffsets(72, 3, 5, 10, rng)
			expect.equal(#offsets, 3)
			expect.equal(offsets[1], 10)
			for i = 1, #offsets do
				expect.truthy(math.abs(offsets[i]) <= 72 / 2 - 5)
				for j = i + 1, #offsets do
					expect.truthy(math.abs(offsets[i] - offsets[j]) >= 5 * 1.5)
				end
			end
		end
	end)

	t.test("el foco se mantiene dentro de la sala", function()
		local offsets = Hazards.StripOffsets(72, 1, 5, 500, Random.new(1))
		expect.equal(offsets[1], 72 / 2 - 5)
	end)

	t.test("el túnel pone 3 franjas en difícil y la galería no tiene franjas", function()
		local tunnel, gallery
		for _, room in Dungeons.ById.BlackrootDen.Rooms do
			if room.Id == "RootTunnel" then
				tunnel = room.Hazard
			elseif room.Id == "StatueGallery" then
				gallery = room.Hazard
			end
		end
		expect.truthy(tunnel)
		expect.equal(Hazards.StripCount(tunnel, false), 2)
		expect.equal(Hazards.StripCount(tunnel, true), 3)
		expect.equal(gallery.Kind, "Puddles")
		expect.truthy(gallery.Radius and gallery.Life and gallery.Dps)
	end)

	t.test("los ataques con zona en el suelo tienen duración y su tipo", function()
		local count = 0
		for _, attack in Mobs.Attacks do
			if attack.Linger then
				count += 1
				expect.truthy(attack.Kind == "Barrage" or attack.Kind == "Mark")
				expect.truthy(attack.Linger.Life > 0)
				if attack.Linger.Kind == "Pool" then
					expect.truthy((attack.Linger.Dps or 0) > 0)
				end
			end
			if attack.Ring then
				expect.truthy((attack.Extra or 0) >= 3 and (attack.Spread or 0) > 0)
			end
			if attack.Pull then
				expect.equal(attack.Kind, "Bolt")
			end
		end
		expect.equal(count, 7) -- Cepos, Anillo de cepos, Presa marcada y Escupitajo de la Madre Araña, más 3 charcos de la Tumba y las Arenas Rojas
	end)
	t.test("Krag: el escudo pide raíces que existen y los círculos seguros caben en la Corona", function()
		local phase = Mobs.Mobs.KragKing.Phases[2]
		local shield = phase.Shield
		expect.truthy(shield)
		expect.truthy(Mobs.Mobs[shield.Mob])
		expect.equal(#shield.Offsets, 3)
		expect.truthy(shield.Vulnerable > 1)
		local crown = Mobs.Attacks.KragCrown
		expect.truthy(crown.Safe)
		-- Los 3 círculos juntos no pueden tapar toda la zona.
		expect.truthy(crown.Safe.Count * crown.Safe.Radius ^ 2 < crown.Radius ^ 2)
	end)

	t.test("dos charcos se tocan si la distancia entre centros no pasa la suma de radios", function()
		expect.truthy(Hazards.Touching(Vector3.new(0, 0, 0), 5, Vector3.new(9, 3, 0), 5))
		expect.falsy(Hazards.Touching(Vector3.new(0, 0, 0), 5, Vector3.new(11, 0, 0), 5))
	end)
end
