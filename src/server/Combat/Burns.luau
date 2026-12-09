--!strict
-- Quemaduras: daño en el tiempo de fuego que deja al enemigo "ardiendo" para
-- las pasivas de Fuego (Ignición la alarga y Pirómano pega más a quien arde).
-- Una por enemigo y por jugador (ver Ticking). El atributo BurningUntil del
-- enemigo (hora del servidor) es para que el cliente lo muestre en su placa.

local Ticking = require(script.Parent.Ticking)

local tracker = Ticking.new("BurningUntil")

return table.freeze({
	-- Quema al enemigo `ticks` pulsos de `damage` cada `interval` s.
	Apply = tracker.Apply,
	-- Alarga la quemadura que ya tiene el enemigo (no hace nada si no arde).
	Extend = tracker.Extend,
	-- Si el enemigo está ardiendo por este jugador.
	IsBurning = tracker.IsActive,
})
