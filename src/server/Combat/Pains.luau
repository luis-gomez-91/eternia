--!strict
-- Dolor sombrío del Sacerdote de Sombra: daño en el tiempo que deja al enemigo
-- "dolorido" para sus pasivas (Desesperación pega más, Pensamientos oscuros
-- devuelve maná, Agonía lo renueva). Uno por enemigo y por jugador (ver
-- Ticking). El atributo PainedUntil del enemigo (hora del servidor) es para
-- que el cliente lo tiña.

local Ticking = require(script.Parent.Ticking)

local tracker = Ticking.new("PainedUntil")

return table.freeze({
	-- Deja el Dolor sombrío en el enemigo: `ticks` pulsos de `damage` cada `interval` s.
	Apply = tracker.Apply,
	-- Si el enemigo tiene el Dolor sombrío de este jugador.
	IsPained = tracker.IsActive,
})
