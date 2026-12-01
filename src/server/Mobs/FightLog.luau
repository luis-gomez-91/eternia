--!strict
-- Registro de una pelea contra un jefe: a quién apuntó cada ataque, daño
-- hecho, recibido y curado y muertes por jugador. Sirve para la prueba de jefe
-- de la Fase 2 (el tank sostiene al jefe y el sanador lo mantiene vivo) y
-- después para revisar jefes. Módulo puro (sin servicios): MobService le pasa
-- los datos y la hora.

local FightLog = {}

export type Log = {
	start: number,
	attacks: { [any]: number }, -- ataques con objetivo, por objetivo
	attackTotal: number,
	swaps: number, -- veces que el ataque fue a otro que el anterior
	lastTarget: any?,
	damage: { [any]: number }, -- daño hecho al jefe
	taken: { [any]: number }, -- daño recibido durante la pelea
	healed: { [any]: number }, -- curación hecha (lo que subió la vida)
	deaths: { [any]: number },
	members: { any }, -- en orden de llegada
}

function FightLog.new(start: number): Log
	return {
		start = start,
		attacks = {},
		attackTotal = 0,
		swaps = 0,
		lastTarget = nil,
		damage = {},
		taken = {},
		healed = {},
		deaths = {},
		members = {},
	}
end

local function join(log: Log, who: any)
	if not table.find(log.members, who) then
		table.insert(log.members, who)
	end
end

local function add(map: { [any]: number }, who: any, amount: number)
	map[who] = (map[who] or 0) + amount
end

-- Un ataque del jefe dirigido a `target` (su objetivo al empezar el aviso).
function FightLog.Attack(log: Log, target: any)
	join(log, target)
	add(log.attacks, target, 1)
	log.attackTotal += 1
	if log.lastTarget ~= nil and log.lastTarget ~= target then
		log.swaps += 1
	end
	log.lastTarget = target
end

function FightLog.Damage(log: Log, who: any, amount: number)
	join(log, who)
	add(log.damage, who, amount)
end

function FightLog.Hurt(log: Log, who: any, amount: number)
	join(log, who)
	add(log.taken, who, amount)
end

function FightLog.Heal(log: Log, who: any, amount: number)
	join(log, who)
	add(log.healed, who, amount)
end

function FightLog.Death(log: Log, who: any)
	join(log, who)
	add(log.deaths, who, 1)
end

-- Parte de los ataques con objetivo que fueron a `who` (0 a 1).
function FightLog.AttackShare(log: Log, who: any): number
	if log.attackTotal == 0 then
		return 0
	end
	return (log.attacks[who] or 0) / log.attackTotal
end

-- Resumen de varias líneas. `result`: cómo terminó ("muerto", "reinicio"...);
-- `describe(who)` da el nombre a mostrar de cada miembro (nombre, rama, recurso).
function FightLog.Summary(log: Log, now: number, result: string, describe: (any) -> string): string
	local seconds = math.max(now - log.start, 0.1)
	local lines = {
		string.format(
			"%s en %.1f s · %d ataques con objetivo, %d cambios de objetivo",
			result,
			seconds,
			log.attackTotal,
			log.swaps
		),
	}
	for _, who in log.members do
		table.insert(
			lines,
			string.format(
				"  %s: ataques %d (%d%%) · daño %d (%d/s) · recibido %d (%.1f/s) · curado %d (%.1f/s) · muertes %d",
				describe(who),
				log.attacks[who] or 0,
				math.round(FightLog.AttackShare(log, who) * 100),
				math.round(log.damage[who] or 0),
				math.round((log.damage[who] or 0) / seconds),
				math.round(log.taken[who] or 0),
				(log.taken[who] or 0) / seconds,
				math.round(log.healed[who] or 0),
				(log.healed[who] or 0) / seconds,
				log.deaths[who] or 0
			)
		)
	end
	return table.concat(lines, "\n")
end

return FightLog
