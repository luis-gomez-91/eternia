--!strict
-- Pruebas de Data/Settings (mismo formato que Mobs/Threat.spec): validación de
-- lo que manda el cliente e intercambio de teclas.

local Settings = require(script.Parent.Settings)

return function(t: any)
	local expect = t.expect

	t.test("sin datos quedan las opciones por defecto", function()
		local result = Settings.Sanitize(nil)
		expect.equal(result.Keys.Dodge, "Q")
		expect.equal(result.Keys.Ability1, "One")
		expect.equal(result.Graphics, "Auto")
		expect.equal(result.Volumes.Music, 1)
	end)

	t.test("guarda una tecla válida", function()
		local result = Settings.Sanitize({ Keys = { Dodge = "F" } })
		expect.equal(result.Keys.Dodge, "F")
	end)

	t.test("rechaza teclas reservadas o que no existen", function()
		local result = Settings.Sanitize({ Keys = { Dodge = "W", Ultimate = "NoExiste", Inventory = "ButtonX" } })
		expect.equal(result.Keys.Dodge, "Q")
		expect.equal(result.Keys.Ultimate, "R")
		expect.equal(result.Keys.Inventory, "I")
	end)

	t.test("una tecla repetida queda en la primera acción", function()
		-- Q es de Dodge por defecto; Ability1 la pide primero (va antes en la lista).
		local result = Settings.Sanitize({ Keys = { Ability1 = "Q", Dodge = "Q" } })
		expect.equal(result.Keys.Ability1, "Q")
		-- Dodge pierde la Q y su tecla por defecto también es Q: queda sin tecla.
		expect.equal(result.Keys.Dodge, nil)
	end)

	t.test("la acción que pierde su tecla vuelve a la suya por defecto si está libre", function()
		local result = Settings.Sanitize({ Keys = { Ability1 = "R", Ultimate = "R" } })
		expect.equal(result.Keys.Ability1, "R")
		-- La R de Ultimate quedó tomada; su defecto es R: sin tecla.
		expect.equal(result.Keys.Ultimate, nil)
		local other = Settings.Sanitize({ Keys = { Ability1 = "F", Ability2 = "F" } })
		expect.equal(other.Keys.Ability2, "Two")
	end)

	t.test("asignar una tecla usada intercambia", function()
		local settings = Settings.Default()
		Settings.Bind(settings, "Ability1", Enum.KeyCode.Q)
		expect.equal(settings.Keys.Ability1, "Q")
		expect.equal(settings.Keys.Dodge, "One")
	end)

	t.test("gráficos fuera de lista quedan en automático", function()
		expect.equal(Settings.Sanitize({ Graphics = "Ultra" }).Graphics, "Auto")
		expect.equal(Settings.Sanitize({ Graphics = "Low" }).Graphics, "Low")
	end)

	t.test("ocultar el casco solo vale con true", function()
		expect.equal(Settings.Sanitize({}).HideHelmet, false)
		expect.equal(Settings.Sanitize({ HideHelmet = "si" }).HideHelmet, false)
		expect.equal(Settings.Sanitize({ HideHelmet = true }).HideHelmet, true)
	end)

	t.test("el volumen se limita a 0-1 en pasos de 0,1", function()
		local result = Settings.Sanitize({ Volumes = { SFX = 3, Music = -1, Ambience = 0.44, Voice = 0 / 0 } })
		expect.equal(result.Volumes.SFX, 1)
		expect.equal(result.Volumes.Music, 0)
		expect.truthy(math.abs(result.Volumes.Ambience - 0.4) < 1e-9)
		expect.equal(result.Volumes.Voice, 1)
	end)

	t.test("solo se aceptan teclas de teclado", function()
		expect.truthy(Settings.CanBind(Enum.KeyCode.F))
		expect.falsy(Settings.CanBind(Enum.KeyCode.ButtonA))
		expect.falsy(Settings.CanBind(Enum.KeyCode.Escape))
	end)
end
