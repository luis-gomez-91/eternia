--!strict
-- Maldiciones del Brujo (PLAN.md, "Brujo: sus 3 ramas"): daño en el tiempo de
-- Corrupción y de Maldición de debilidad. Cada una es una por enemigo y por
-- jugador (ver Ticking) y se lleva aparte, para que las pasivas sepan cuáles
-- tiene el enemigo (Tormento pega más con Corrupción, Sifón de almas cuenta
-- las maldiciones). La debilidad en sí (menos daño del enemigo) está en
-- Combat/Status.

local Ticking = require(script.Parent.Ticking)

export type Kind = "Corruption" | "Weakness"

local trackers: { [Kind]: Ticking.Tracker } = {
	Corruption = Ticking.new("CorruptedUntil"), -- se ve en el marco del objetivo
	Weakness = Ticking.new(),
}

local function apply(
	kind: Kind,
	target: Model,
	source: Player,
	damage: number,
	ticks: number,
	interval: number,
	onTick: (damage: number) -> boolean
)
	trackers[kind].Apply(target, source, damage, ticks, interval, onTick)
end

local function has(kind: Kind, target: Model, source: Player): boolean
	return trackers[kind].IsActive(target, source)
end

-- Cuántas maldiciones de este jugador tiene el enemigo.
local function count(target: Model, source: Player): number
	local total = 0
	for _, tracker in trackers do
		if tracker.IsActive(target, source) then
			total += 1
		end
	end
	return total
end

return table.freeze({
	-- Deja la maldición `kind`: `ticks` pulsos de `damage` cada `interval` s.
	Apply = apply,
	-- Si el enemigo tiene esa maldición de este jugador.
	Has = has,
	Count = count,
})
