--!strict
-- Pruebas de Combat/WeaponEffects con los efectos de OBJETOS.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local WeaponEffects = require(script.Parent.WeaponEffects)

return function(t: any)
	local expect = t.expect

	local function near(actual: number, expected: number)
		expect.truthy(math.abs(actual - expected) < 1e-6)
	end

	t.test("la maza y el arco de Krag actúan cada 5 y cada 6 golpes", function()
		for id, every in { KragMace = 5, KragBow = 6 } do
			local state = WeaponEffects.new()
			for i = 1, every * 3 do
				expect.equal(WeaponEffects.BasicHit(Uniques.Effects[id], state), i % every == 0)
			end
		end
	end)

	t.test("sin arma única no hay efecto", function()
		local state = WeaponEffects.new()
		state.armed.Cleave = true
		WeaponEffects.ActiveHit(nil, state, "Cleave", 0)
		for _ = 1, 10 do
			expect.falsy(WeaponEffects.BasicHit(nil, state))
		end
		expect.equal(WeaponEffects.Damage(nil, state, 0.1, true, 1), 1)
	end)

	t.test("el mandoble de Krag pega 8% más por debajo del 30% de vida", function()
		local state = WeaponEffects.new()
		local effect = Uniques.Effects.KragGreatsword
		near(WeaponEffects.Damage(effect, state, 0.29, false, 0), 1.08)
		near(WeaponEffects.Damage(effect, state, 0.3, false, 0), 1)
	end)

	t.test("el arco del Faraón pega 20% más a quien tiene escudo", function()
		local state = WeaponEffects.new()
		local effect = Uniques.Effects.PharaohBow
		near(WeaponEffects.Damage(effect, state, 1, true, 0), 1.2)
		near(WeaponEffects.Damage(effect, state, 1, false, 0), 1)
	end)

	t.test("el mandoble del Faraón suma 2% por activa usada, hasta 3, por 6 s", function()
		local state = WeaponEffects.new()
		local effect = Uniques.Effects.PharaohGreatsword
		for use = 1, 5 do
			state.armed.Cleave = true
			-- Un uso que les pega a tres cuenta una vez.
			expect.equal(WeaponEffects.ActiveHit(effect, state, "Cleave", use), math.min(use, 3))
			for _ = 1, 2 do
				expect.equal(WeaponEffects.ActiveHit(effect, state, "Cleave", use), nil)
			end
			near(WeaponEffects.Damage(effect, state, 1, false, use), 1 + 0.02 * math.min(use, 3))
		end
		near(WeaponEffects.Damage(effect, state, 1, false, 10.9), 1.06)
		near(WeaponEffects.Damage(effect, state, 1, false, 11), 1)
		-- Vencidas, empieza otra vez desde una.
		state.armed.Cleave = true
		WeaponEffects.ActiveHit(effect, state, "Cleave", 12)
		near(WeaponEffects.Damage(effect, state, 1, false, 12), 1.02)
	end)
end
