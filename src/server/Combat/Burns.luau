--!strict
-- Quemaduras: daño en el tiempo de fuego que deja al enemigo "ardiendo" para
-- las pasivas de Fuego (Ignición la alarga y Pirómano pega más a quien arde).
-- Hay una quemadura por enemigo y por jugador: aplicar otra la renueva (queda
-- el daño más alto y los pulsos que falten más largos). Quien la aplica decide
-- qué hace cada pulso (`onTick`, que devuelve false si ya no hay a quién dañar).

local Burns = {}

type Burn = {
	ticksLeft: number,
	interval: number,
	damage: number,
	onTick: (damage: number) -> boolean,
}

local burns: { [Model]: { [Player]: Burn } } = {}

local function run(target: Model, source: Player, burn: Burn)
	while burn.ticksLeft > 0 do
		task.wait(burn.interval)
		local bySource = burns[target]
		if not bySource or bySource[source] ~= burn or not target.Parent then
			return -- la reemplazó otra o el enemigo ya no está
		end
		burn.ticksLeft -= 1
		if not burn.onTick(burn.damage) then
			break
		end
	end
	local bySource = burns[target]
	if bySource and bySource[source] == burn then
		bySource[source] = nil
		if next(bySource) == nil then
			burns[target] = nil
		end
	end
end

-- Quema al enemigo `ticks` pulsos de `damage` cada `interval` s.
function Burns.Apply(
	target: Model,
	source: Player,
	damage: number,
	ticks: number,
	interval: number,
	onTick: (damage: number) -> boolean
)
	local bySource = burns[target] or {}
	burns[target] = bySource
	local current = bySource[source]
	local burn: Burn = {
		ticksLeft = math.max(ticks, if current then current.ticksLeft else 0),
		interval = interval,
		damage = math.max(damage, if current then current.damage else 0),
		onTick = onTick,
	}
	bySource[source] = burn
	task.spawn(run, target, source, burn)
end

-- Alarga la quemadura que ya tiene el enemigo (no hace nada si no arde).
function Burns.Extend(target: Model, source: Player, seconds: number)
	local burn = burns[target] and burns[target][source]
	if burn then
		burn.ticksLeft += math.floor(seconds / burn.interval + 0.5)
	end
end

-- Si el enemigo está ardiendo por este jugador.
function Burns.IsBurning(target: Model, source: Player): boolean
	return burns[target] ~= nil and burns[target][source] ~= nil
end

return Burns
