--!strict
-- Estados de control sobre enemigos (Mage de Escarcha, Ranger Trampero y
-- Brujo de Maldiciones): ralentizar, congelar, enredar y debilitar.
-- Viven en atributos del modelo para que el cliente los dibuje y los mobs los
-- lean sin depender de este módulo:
--   SlowUntil / SlowAmount: hora del servidor en que se acaba y cuánto frena
--     (0,3 = 30% más lento). Un ralentizado más débil no pisa a uno más fuerte.
--   FrozenUntil: hora del servidor en que se descongela. Congelado no se mueve
--     ni empieza ataques (el que ya estaba cargando sale igual).
--   RootedUntil: enredado (la Red del Trampero): no se mueve, pero sí ataca.
--     A los jefes no los enreda: los ralentiza a la mitad.
--   WeakenedUntil / WeakenAmount: debilitado (Maldición de debilidad): hace
--     menos daño (0,2 = 20% menos), también los jefes. Uno más débil no pisa
--     a uno más fuerte. WeakenMisery: daño extra que recibe de todos mientras
--     dura (Miseria, del Brujo que lo debilitó).
-- Jefes (atributo Boss): se congelan un tercio del tiempo y después quedan
-- inmunes al congelamiento unos segundos (FreezeImmuneUntil), para que no se
-- los pueda tener quietos encadenando congelamientos.

local Status = {}

local BOSS_FREEZE_FRACTION = 1 / 3
local BOSS_FREEZE_IMMUNITY = 10

local function now(): number
	return workspace:GetServerTimeNow()
end

local function untilOf(target: Instance, attribute: string): number
	local value = target:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

function Status.IsFrozen(target: Instance): boolean
	return untilOf(target, "FrozenUntil") > now()
end

function Status.IsSlowed(target: Instance): boolean
	return untilOf(target, "SlowUntil") > now()
end

-- Ralentizado o congelado (para las pasivas que pegan más a enemigos con frío).
function Status.IsChilled(target: Instance): boolean
	return Status.IsFrozen(target) or Status.IsSlowed(target)
end

function Status.IsRooted(target: Instance): boolean
	return untilOf(target, "RootedUntil") > now()
end

-- Fracción de su velocidad con que se mueve ahora (0 congelado o enredado, 1 normal).
function Status.SpeedFactor(target: Instance): number
	if Status.IsFrozen(target) or Status.IsRooted(target) then
		return 0
	end
	if Status.IsSlowed(target) then
		local amount = target:GetAttribute("SlowAmount")
		return 1 - math.clamp(if typeof(amount) == "number" then amount else 0, 0, 1)
	end
	return 1
end

-- Ralentiza `amount` (0 a 1) durante `seconds`.
function Status.Slow(target: Instance, amount: number, seconds: number)
	if amount <= 0 or seconds <= 0 then
		return
	end
	local t = now()
	local current = target:GetAttribute("SlowAmount")
	local active = Status.IsSlowed(target)
	if active and typeof(current) == "number" and current > amount then
		return -- ya tiene uno más fuerte
	end
	target:SetAttribute("SlowAmount", amount)
	target:SetAttribute("SlowUntil", math.max(t + seconds, if active then untilOf(target, "SlowUntil") else 0))
end

-- Congela `seconds`. Devuelve true si quedó congelado.
function Status.Freeze(target: Instance, seconds: number): boolean
	if seconds <= 0 then
		return false
	end
	local t = now()
	if target:GetAttribute("Boss") then
		if untilOf(target, "FreezeImmuneUntil") > t then
			return false
		end
		seconds *= BOSS_FREEZE_FRACTION
		target:SetAttribute("FreezeImmuneUntil", t + seconds + BOSS_FREEZE_IMMUNITY)
	end
	target:SetAttribute("FrozenUntil", math.max(t + seconds, untilOf(target, "FrozenUntil")))
	return true
end

-- Ralentizado a la mitad que dejan los enredos en los jefes.
local BOSS_ROOT_SLOW = 0.5

-- Enreda `seconds` (a los jefes, los ralentiza).
function Status.Root(target: Instance, seconds: number)
	if seconds <= 0 then
		return
	end
	if target:GetAttribute("Boss") then
		Status.Slow(target, BOSS_ROOT_SLOW, seconds)
		return
	end
	target:SetAttribute("RootedUntil", math.max(now() + seconds, untilOf(target, "RootedUntil")))
end

function Status.IsWeakened(target: Instance): boolean
	return untilOf(target, "WeakenedUntil") > now()
end

-- Debilita `amount` (0 a 1) durante `seconds`; `misery`: daño extra que recibe
-- de todos mientras dura.
function Status.Weaken(target: Instance, amount: number, seconds: number, misery: number?)
	if amount <= 0 or seconds <= 0 then
		return
	end
	local current = target:GetAttribute("WeakenAmount")
	local active = Status.IsWeakened(target)
	if not (active and typeof(current) == "number" and current > amount) then
		target:SetAttribute("WeakenAmount", amount)
	end
	if misery and misery > 0 then
		local shown = target:GetAttribute("WeakenMisery")
		if not active or typeof(shown) ~= "number" or misery >= shown then
			target:SetAttribute("WeakenMisery", misery)
		end
	elseif not active then
		target:SetAttribute("WeakenMisery", nil)
	end
	target:SetAttribute("WeakenedUntil", math.max(now() + seconds, untilOf(target, "WeakenedUntil")))
end

-- Fracción de su daño que hace ahora (1 normal, 0,8 con 20% de debilidad).
function Status.DamageFactor(target: Instance): number
	if not Status.IsWeakened(target) then
		return 1
	end
	local amount = target:GetAttribute("WeakenAmount")
	return 1 - math.clamp(if typeof(amount) == "number" then amount else 0, 0, 0.9)
end

-- Daño extra que recibe de todos (Miseria) mientras está debilitado.
function Status.Misery(target: Instance): number
	if not Status.IsWeakened(target) then
		return 0
	end
	local misery = target:GetAttribute("WeakenMisery")
	return if typeof(misery) == "number" then misery else 0
end

-- Quita todo (el mob vuelve a su sitio o reaparece).
function Status.Clear(target: Instance)
	target:SetAttribute("SlowUntil", nil)
	target:SetAttribute("SlowAmount", nil)
	target:SetAttribute("FrozenUntil", nil)
	target:SetAttribute("FreezeImmuneUntil", nil)
	target:SetAttribute("RootedUntil", nil)
	target:SetAttribute("PoisonedUntil", nil)
	target:SetAttribute("BurningUntil", nil)
	target:SetAttribute("PainedUntil", nil)
	target:SetAttribute("CorruptedUntil", nil)
	target:SetAttribute("WeakenedUntil", nil)
	target:SetAttribute("WeakenAmount", nil)
	target:SetAttribute("WeakenMisery", nil)
end

return Status
