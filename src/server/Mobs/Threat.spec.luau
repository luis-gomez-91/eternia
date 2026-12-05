--!strict
-- Pruebas de Mobs/Threat. Devuelve una función que recibe `t` con
-- t.test(nombre, fn) y t.expect (equal, truthy, falsy). Se corren en Studio con
-- un ejecutor simple (ver ESTADO.md, registro del 28 nov 2026).

local Threat = require(script.Parent.Threat)

local function always(_who: any): boolean
	return true
end

return function(t: any)
	local expect = t.expect

	-- Sin nadie en la tabla no hay objetivo.
	t.test("una tabla vacía no da objetivo", function()
		local threat = Threat.new()
		expect.equal(Threat.Top(threat, nil, 1.1, always), nil)
	end)

	-- La amenaza se acumula por jugador.
	t.test("suma la amenaza de cada golpe", function()
		local threat = Threat.new()
		Threat.Add(threat, "a", 10)
		Threat.Add(threat, "a", 5)
		expect.equal(Threat.Get(threat, "a"), 15)
	end)

	-- Una cantidad negativa no resta, pero deja al jugador en la pelea.
	t.test("una cantidad negativa no resta y anota al jugador", function()
		local threat = Threat.new()
		Threat.Add(threat, "a", 10)
		Threat.Add(threat, "a", -50)
		Threat.Add(threat, "b", -1)
		expect.equal(Threat.Get(threat, "a"), 10)
		expect.truthy(Threat.Has(threat, "b"))
	end)

	-- Sin objetivo actual, va al que más amenaza tiene.
	t.test("elige al de más amenaza", function()
		local threat = Threat.new()
		Threat.Add(threat, "a", 10)
		Threat.Add(threat, "b", 30)
		Threat.Add(threat, "c", 20)
		expect.equal(Threat.Top(threat, nil, 1.1, always), "b")
	end)

	-- Con el margen de 10%, uno apenas por encima no le quita el objetivo al actual.
	t.test("no cambia de objetivo si el otro no supera el margen", function()
		local threat = Threat.new()
		Threat.Add(threat, "tank", 100)
		Threat.Add(threat, "dps", 105)
		expect.equal(Threat.Top(threat, "tank", 1.1, always), "tank")
	end)

	-- Pasado el margen, cambia al que más tiene.
	t.test("cambia de objetivo cuando el otro supera el margen", function()
		local threat = Threat.new()
		Threat.Add(threat, "tank", 100)
		Threat.Add(threat, "dps", 111)
		expect.equal(Threat.Top(threat, "tank", 1.1, always), "dps")
	end)

	-- Los que no son válidos (muertos, lejos) no se eligen aunque tengan más.
	t.test("salta a los que no son válidos", function()
		local threat = Threat.new()
		Threat.Add(threat, "muerto", 500)
		Threat.Add(threat, "vivo", 10)
		local top = Threat.Top(threat, nil, 1.1, function(who)
			return who ~= "muerto"
		end)
		expect.equal(top, "vivo")
	end)

	-- Si el objetivo actual deja de ser válido, va al siguiente aunque no pase el margen.
	t.test("deja al objetivo actual si ya no es válido", function()
		local threat = Threat.new()
		Threat.Add(threat, "tank", 100)
		Threat.Add(threat, "dps", 50)
		local top = Threat.Top(threat, "tank", 1.1, function(who)
			return who ~= "tank"
		end)
		expect.equal(top, "dps")
	end)

	-- Un objetivo actual que no está en la tabla no se mantiene.
	t.test("un objetivo actual fuera de la tabla no se mantiene", function()
		local threat = Threat.new()
		Threat.Add(threat, "b", 1)
		expect.equal(Threat.Top(threat, "a", 1.1, always), "b")
	end)

	-- Quitar y limpiar sacan a los jugadores de la tabla.
	t.test("quitar y limpiar vacían la tabla", function()
		local threat = Threat.new()
		Threat.Add(threat, "a", 10)
		Threat.Add(threat, "b", 10)
		Threat.Remove(threat, "a")
		expect.falsy(Threat.Has(threat, "a"))
		Threat.Clear(threat)
		expect.equal(Threat.Top(threat, nil, 1.1, always), nil)
	end)

	-- El margen puede depender de quién quiere quitarle el objetivo (a distancia, 30%).
	t.test("el margen por jugador pide más a distancia", function()
		local threat = Threat.new()
		Threat.Add(threat, "tank", 100)
		Threat.Add(threat, "mago", 120)
		local function margin(who: any): number
			return if who == "mago" then 1.3 else 1.1
		end
		expect.equal(Threat.Top(threat, "tank", margin, always), "tank")
		Threat.Add(threat, "mago", 11)
		expect.equal(Threat.Top(threat, "tank", margin, always), "mago")
	end)

	-- Cuerpo a cuerpo sigue con el margen chico aunque el de distancia sea mayor.
	t.test("cuerpo a cuerpo cambia con el margen chico", function()
		local threat = Threat.new()
		Threat.Add(threat, "tank", 100)
		Threat.Add(threat, "picaro", 115)
		local function margin(who: any): number
			return if who == "picaro" then 1.1 else 1.3
		end
		expect.equal(Threat.Top(threat, "tank", margin, always), "picaro")
	end)
end
