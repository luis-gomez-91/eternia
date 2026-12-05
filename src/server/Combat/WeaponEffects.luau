--!strict
-- Efecto propio del arma única que lleva el jugador (Uniques.Effects): lo que se
-- acumula en la pelea y sus cuentas. CombatService lo aplica al pegar, curar y
-- gastar. Cambiar de arma empieza de cero.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)

type EffectDef = Uniques.EffectDef

export type State = {
	hits: number, -- golpes básicos desde la última vez que actuó
	discount: number, -- fracción que se descuenta de la próxima activa
	armed: { [string]: boolean }, -- activas usadas que todavía no golpearon
	stacks: number,
	stacksUntil: number,
	shownAt: number, -- último aviso en pantalla del daño extra
}

local WeaponEffects = {}

function WeaponEffects.new(): State
	return { hits = 0, discount = 0, armed = {}, stacks = 0, stacksUntil = 0, shownAt = -math.huge }
end

-- Cuenta un golpe básico que acertó; true si a este le toca el efecto.
function WeaponEffects.BasicHit(effect: EffectDef?, state: State): boolean
	if not effect or not effect.Every then
		return false
	end
	state.hits += 1
	if state.hits < effect.Every then
		return false
	end
	state.hits = 0
	return true
end

-- Golpe de la activa `abilityId`: suma una acumulación por uso, aunque le pegue a varios.
-- Devuelve cuántas lleva, o nil si este golpe no sumó.
function WeaponEffects.ActiveHit(effect: EffectDef?, state: State, abilityId: string, now: number): number?
	if not effect or not effect.Stack or not state.armed[abilityId] then
		return nil
	end
	state.armed[abilityId] = nil
	local current = if now < state.stacksUntil then state.stacks else 0
	state.stacks = math.min(current + 1, effect.Max :: number)
	state.stacksUntil = now + (effect.Duration :: number)
	return state.stacks
end

-- Multiplicador de daño contra un enemigo con esa fracción de vida, con o sin escudo.
function WeaponEffects.Damage(effect: EffectDef?, state: State, health: number, shielded: boolean, now: number): number
	if not effect then
		return 1
	end
	local bonus = 0
	if effect.Below and health < effect.Below then
		bonus += effect.Damage :: number
	end
	if effect.Shielded and shielded then
		bonus += effect.Shielded
	end
	if effect.Stack and now < state.stacksUntil then
		bonus += effect.Stack * state.stacks
	end
	return 1 + bonus
end

return WeaponEffects
