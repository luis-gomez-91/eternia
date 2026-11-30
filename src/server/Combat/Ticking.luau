--!strict
-- Daño en el tiempo con estado (quemaduras y venenos): hay uno por enemigo y
-- por jugador, y aplicar otro lo renueva (queda el daño más alto y los pulsos
-- que falten más largos). Quien lo aplica decide qué hace cada pulso
-- (`onTick`, que devuelve false si ya no hay a quién dañar). Burns y Poisons
-- son dos de estos, para que las pasivas sepan si el enemigo arde o está
-- envenenado por un jugador.

local Ticking = {}

type Entry = {
	ticksLeft: number,
	interval: number,
	damage: number,
	onTick: (damage: number) -> boolean,
}

export type Tracker = {
	Apply: (
		target: Model,
		source: Player,
		damage: number,
		ticks: number,
		interval: number,
		onTick: (damage: number) -> boolean
	) -> (),
	Extend: (target: Model, source: Player, seconds: number) -> (),
	IsActive: (target: Model, source: Player) -> boolean,
}

function Ticking.new(): Tracker
	local entries: { [Model]: { [Player]: Entry } } = {}

	local function run(target: Model, source: Player, entry: Entry)
		while entry.ticksLeft > 0 do
			task.wait(entry.interval)
			local bySource = entries[target]
			if not bySource or bySource[source] ~= entry or not target.Parent then
				return -- lo reemplazó otro o el enemigo ya no está
			end
			entry.ticksLeft -= 1
			if not entry.onTick(entry.damage) then
				break
			end
		end
		local bySource = entries[target]
		if bySource and bySource[source] == entry then
			bySource[source] = nil
			if next(bySource) == nil then
				entries[target] = nil
			end
		end
	end

	-- `ticks` pulsos de `damage` cada `interval` s.
	local function apply(
		target: Model,
		source: Player,
		damage: number,
		ticks: number,
		interval: number,
		onTick: (damage: number) -> boolean
	)
		local bySource = entries[target] or {}
		entries[target] = bySource
		local current = bySource[source]
		local entry: Entry = {
			ticksLeft = math.max(ticks, if current then current.ticksLeft else 0),
			interval = interval,
			damage = math.max(damage, if current then current.damage else 0),
			onTick = onTick,
		}
		bySource[source] = entry
		task.spawn(run, target, source, entry)
	end

	-- Alarga el que ya tiene el enemigo (no hace nada si no tiene).
	local function extend(target: Model, source: Player, seconds: number)
		local entry = entries[target] and entries[target][source]
		if entry then
			entry.ticksLeft += math.floor(seconds / entry.interval + 0.5)
		end
	end

	local function isActive(target: Model, source: Player): boolean
		return entries[target] ~= nil and entries[target][source] ~= nil
	end

	return { Apply = apply, Extend = extend, IsActive = isActive }
end

return Ticking
