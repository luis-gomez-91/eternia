--!strict
-- Venenos del Ranger Trampero: daño en el tiempo que deja al enemigo
-- "envenenado" para sus pasivas (Toxinas pega más, Cosecha tóxica da Energía).
-- Uno por enemigo y por jugador (ver Ticking). El atributo PoisonedUntil del
-- enemigo (hora del servidor) es para que el cliente lo tiña.

local Ticking = require(script.Parent.Ticking)

local tracker = Ticking.new("PoisonedUntil")

return table.freeze({
	-- Envenena al enemigo `ticks` pulsos de `damage` cada `interval` s.
	Apply = tracker.Apply,
	-- Si el enemigo está envenenado por este jugador.
	IsPoisoned = tracker.IsActive,
})
