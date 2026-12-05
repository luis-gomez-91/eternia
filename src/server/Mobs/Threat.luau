--!strict
-- Tabla de amenaza de un enemigo: cuánto lo provocó cada jugador.
-- Módulo puro (sin servicios ni tiempo) para poder probarlo solo; las reglas
-- de cuánta amenaza da cada cosa están en Data/Threat.

local Threat = {}

export type Table = {
	values: { [any]: number },
}

function Threat.new(): Table
	return { values = {} }
end

-- Suma amenaza a `who`. Cantidades no positivas no cuentan, pero igual lo
-- anotan en la tabla con lo que ya tenía (entró a la pelea).
function Threat.Add(threat: Table, who: any, amount: number)
	threat.values[who] = (threat.values[who] or 0) + math.max(amount, 0)
end

function Threat.Get(threat: Table, who: any): number
	return threat.values[who] or 0
end

function Threat.Has(threat: Table, who: any): boolean
	return threat.values[who] ~= nil
end

function Threat.Remove(threat: Table, who: any)
	threat.values[who] = nil
end

function Threat.Clear(threat: Table)
	table.clear(threat.values)
end

-- A quién perseguir: el que más amenaza tiene entre los que `valid` acepta.
-- Si `current` sigue siendo válido, solo se cambia cuando otro lo supera en
-- `margin` veces (por ejemplo 1,1 = 10% más). `margin` puede ser una función
-- que da el margen de quien quiere quitarle el objetivo (más a distancia).
-- nil si no queda nadie válido.
function Threat.Top(threat: Table, current: any?, margin: number | (any) -> number, valid: (any) -> boolean): any?
	local best: any? = nil
	local bestValue = -math.huge
	for who, value in threat.values do
		if value > bestValue and valid(who) then
			best = who
			bestValue = value
		end
	end
	if current ~= nil and best ~= current and threat.values[current] ~= nil and valid(current) then
		local needed = if type(margin) == "function" then margin(best) else margin
		if bestValue <= threat.values[current] * needed then
			return current
		end
	end
	return best
end

return Threat
