--!strict
-- Atajo de pruebas: en el place de Pruebas, la cuenta del dueño entra con nivel
-- alto y la historia de la mazmorra entregada, para probar el viaje real de la
-- Guarida sin jugar horas. Nunca corre en Desarrollo ni en Producción (se
-- compara con el PlaceId) ni con otra cuenta. Para apagarlo: Enabled = false.

local TestShortcut = {
	Enabled = true,
	PlaceId = 133134043407217, -- Eternia - Pruebas
	OwnerUserId = 7247405010, -- tibu_581
	Level = 10,
	-- Historias entregadas, en orden de dependencia.
	Done = { "SmokeAtTheMill", "TheRoadWarden", "BlackRoots", "BlackrootGate" },
}

-- Si el atajo vale para este jugador en este place.
function TestShortcut.Applies(placeId: number, userId: number): boolean
	return TestShortcut.Enabled and placeId == TestShortcut.PlaceId and userId == TestShortcut.OwnerUserId
end

return TestShortcut
