--!strict
-- Venenos del Ranger Trampero: daño en el tiempo que deja al enemigo
-- "envenenado" para sus pasivas (Toxinas pega más, Cosecha tóxica da Energía).
-- Uno por enemigo y por jugador (ver Ticking). El atributo PoisonedUntil del
-- enemigo (hora del servidor) es para que el cliente lo tiña.

local Ticking = require(script.Parent.Ticking)

local tracker = Ticking.new()

local function apply(
	target: Model,
	source: Player,
	damage: number,
	ticks: number,
	interval: number,
	onTick: (damage: number) -> boolean
)
	tracker.Apply(target, source, damage, ticks, interval, onTick)
	local shown = target:GetAttribute("PoisonedUntil")
	local untilTime = workspace:GetServerTimeNow() + ticks * interval
	target:SetAttribute("PoisonedUntil", math.max(untilTime, if typeof(shown) == "number" then shown else 0))
end

return table.freeze({
	-- Envenena al enemigo `ticks` pulsos de `damage` cada `interval` s.
	Apply = apply,
	-- Si el enemigo está envenenado por este jugador.
	IsPoisoned = tracker.IsActive,
})
