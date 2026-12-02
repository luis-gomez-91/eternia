--!strict
-- Buscador de grupo (PLAN.md, "Mazmorras y jefes", Reglas; ficha de la Vigía
-- Sela). Reglas puras: FinderService guarda la cola y las usa; las pruebas
-- están en Finder.spec.
--   * Cola por rol (tank, sanador, daño), por mazmorra y modo. El rol sale de la
--     especialización; "Apoyo" cuenta como daño.
--   * Un grupo ideal es 1 tank, 1 sanador y 2 de daño. Si faltan, el resto se
--     llena por orden de llegada.
--   * Normal arranca con 4 o, pasada la espera de llenado, con los que haya (2 o
--     más); no exige roles. Difícil pide 4 y, salvo que la espera pase de
--     `HardRelax`, un tank y un sanador.
--   * Bono: quien entra a la cola con un rol que falta (tank o sanador) recibe
--     oro extra y una pieza más en el cofre de esa partida.
--   * Abandono: salir de una mazmorra del buscador antes de terminar da 15
--     minutos de espera para volver a la cola.

local Specs = require(script.Parent.Specs)
local Progression = require(script.Parent.Progression)

export type Role = "Tank" | "Healer" | "Damage"

export type Entry = {
	Id: number, -- UserId
	Role: Role,
	At: number, -- hora (os.time) en que entró a la cola
	Job: string, -- servidor donde espera (game.JobId)
	Bonus: boolean, -- el rol faltaba cuando entró
}

local Finder = {}

Finder.Roles = { "Tank", "Healer", "Damage" } :: { Role }
Finder.MinLevel = Progression.SpecLevel
Finder.GroupSize = 4
-- Segundos de espera para que Normal arranque con menos de 4.
Finder.FillWait = 30
Finder.MinNormal = 2
-- Segundos de espera para que Difícil arranque con 4 sin tank o sin sanador.
Finder.HardRelax = 90
-- Espera para volver a la cola tras abandonar.
Finder.AbandonWait = 15 * 60
-- Bono del rol que falta: oro ×, piezas de más en el cofre.
Finder.BonusGold = 1.5
Finder.BonusItems = 1

-- Rol de una especialización (Apoyo cuenta como daño; sin especialización, daño).
function Finder.RoleOf(specId: unknown): Role
	local spec = if typeof(specId) == "string" then Specs.Specs[specId] else nil
	local role = if spec then spec.Role else "Damage"
	if role == "Tank" or role == "Healer" then
		return role
	end
	return "Damage"
end

function Finder.Counts(entries: { Entry }): { [Role]: number }
	local counts: { [Role]: number } = { Tank = 0, Healer = 0, Damage = 0 }
	for _, entry in entries do
		counts[entry.Role] += 1
	end
	return counts
end

-- Si el rol falta en la cola: el tank y el sanador faltan si hay menos que la
-- mitad de los de daño (y siempre si no hay ninguno). Daño nunca falta.
function Finder.Scarce(entries: { Entry }, role: Role): boolean
	if role == "Damage" then
		return false
	end
	local counts = Finder.Counts(entries)
	return counts[role] < math.max(1, math.ceil(counts.Damage / 2))
end

-- Primero que se cumple: el servidor que arma los grupos de una cola, el de menor
-- JobId entre los que tienen gente esperando (así lo decide uno solo).
function Finder.Matcher(entries: { Entry }): string?
	local best: string? = nil
	for _, entry in entries do
		if best == nil or entry.Job < best then
			best = entry.Job
		end
	end
	return best
end

local function byArrival(a: Entry, b: Entry): boolean
	if a.At ~= b.At then
		return a.At < b.At
	end
	return a.Id < b.Id
end

-- Grupo que se puede armar ahora con la cola de una mazmorra y modo, o nil.
-- `fillWait` y `minNormal` se pueden bajar para probar en Studio.
function Finder.Pick(entries: { Entry }, now: number, mode: string, fillWait: number?, minNormal: number?): { Entry }?
	if #entries == 0 then
		return nil
	end
	local sorted = table.clone(entries)
	table.sort(sorted, byArrival)
	-- Primero un tank y un sanador, y después los demás por orden de llegada.
	local ordered: { Entry } = {}
	local used: { [Entry]: boolean } = {}
	for _, role in { "Tank", "Healer" } do
		for _, entry in sorted do
			if entry.Role == role and not used[entry] then
				used[entry] = true
				table.insert(ordered, entry)
				break
			end
		end
	end
	for _, entry in sorted do
		if not used[entry] then
			table.insert(ordered, entry)
		end
	end
	local group: { Entry } = {}
	for index = 1, math.min(Finder.GroupSize, #ordered) do
		group[index] = ordered[index]
	end
	local waited = now - sorted[1].At
	if #group == Finder.GroupSize then
		if mode == "Hard" then
			local counts = Finder.Counts(group)
			if (counts.Tank == 0 or counts.Healer == 0) and waited < Finder.HardRelax then
				return nil
			end
		end
		return group
	end
	if mode ~= "Hard" and #group >= (minNormal or Finder.MinNormal) and waited >= (fillWait or Finder.FillWait) then
		return group
	end
	return nil
end

-- Segundos que faltan para salir de la espera por abandono (0 si ya puede).
function Finder.Remaining(bannedUntil: number, now: number): number
	return math.max(0, math.ceil(bannedUntil - now))
end

-- Fin de la espera si abandona en `now`.
function Finder.BanUntil(now: number): number
	return now + Finder.AbandonWait
end

-- Oro y piezas del cofre con el bono del rol que faltaba.
function Finder.BonusReward(gold: number, items: number, bonus: boolean): (number, number)
	if not bonus then
		return gold, items
	end
	return math.floor(gold * Finder.BonusGold), items + Finder.BonusItems
end

return Finder
