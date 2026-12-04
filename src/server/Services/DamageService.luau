--!strict
-- Aplica daño a cualquier objetivo con atributos Health/MaxHealth (tag "Enemy"),
-- daña y cura a jugadores, y avisa a los clientes en lotes cada 0,1 s, no golpe
-- por golpe. Un enemigo con el atributo Evading (volviendo a su sitio) no recibe daño.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DodgeService = require(script.Parent.DodgeService)

local FLUSH_INTERVAL = 0.1

export type Feedback = {
	Target: Model,
	Amount: number,
	Crit: boolean,
	Source: Player?, -- quién pegó (para la sacudida de cámara de su cliente)
	Impact: string?, -- tipo de impacto que se ve (Data/Feedback.Impacts)
	Tick: boolean?, -- pulso de daño en el tiempo: número chico, sin sonido ni sacudida
	Heal: boolean?, -- curación: número verde sobre el personaje
	Incoming: boolean?, -- daño a un jugador: número rojo sobre el personaje
	Dodged: boolean?, -- el jugador lo esquivó: "Esquivado" en vez de número
}

export type HitOptions = {
	Impact: string?,
	Tick: boolean?,
	Threat: number?, -- multiplica la amenaza de este golpe (Golpe de escudo)
}

local DamageService = {}

local pending: { Feedback } = {}

-- `threat`: multiplicador de amenaza del golpe (1 si no dice otro).
type DamagedListener = (target: Model, dealt: number, source: Player?, threat: number) -> ()
local damagedListeners: { DamagedListener } = {}

-- Avisa cada vez que un enemigo recibe daño (para que los mobs reaccionen).
function DamageService.OnDamaged(listener: DamagedListener)
	table.insert(damagedListeners, listener)
end

type PlayerListener = (character: Model, amount: number, source: Player?) -> ()
local healedListeners: { PlayerListener } = {}
local hurtListeners: { PlayerListener } = {}

-- Avisa cada curación real (lo que subió la vida) con quién curó.
function DamageService.OnHealed(listener: PlayerListener)
	table.insert(healedListeners, listener)
end

-- Avisa cada vez que un jugador recibe daño de un enemigo.
function DamageService.OnPlayerHurt(listener: PlayerListener)
	table.insert(hurtListeners, listener)
end

type MeleeListener = (character: Model, attacker: Model) -> ()
local meleeListeners: { MeleeListener } = {}

-- Avisa cuando un mob golpea cuerpo a cuerpo a un jugador (Piel de brasas).
function DamageService.OnMeleeHit(listener: MeleeListener)
	table.insert(meleeListeners, listener)
end

-- Guardián de muerte: se llama cuando un golpe mataría al personaje; si
-- devuelve true, el golpe no se aplica (quien lo registra decide qué pasa).
type LethalGuard = (character: Model) -> boolean
local lethalGuards: { LethalGuard } = {}

function DamageService.AddLethalGuard(guard: LethalGuard)
	table.insert(lethalGuards, guard)
end

-- Cambian el daño que recibe un jugador antes del escudo (Muro de escudo,
-- Bloqueo): devuelven el daño que queda. `attacker`: el mob, si fue cuerpo a cuerpo.
type IncomingModifier = (character: Model, amount: number, attacker: Model?) -> number
local incomingModifiers: { IncomingModifier } = {}

function DamageService.AddIncomingModifier(modifier: IncomingModifier)
	table.insert(incomingModifiers, modifier)
end

local function notify(listeners: { PlayerListener }, character: Model, amount: number, source: Player?)
	if amount > 0 then
		for _, listener in listeners do
			task.spawn(listener, character, amount, source)
		end
	end
end

-- Devuelve el daño que realmente se aplicó (0 si el objetivo ya no tenía vida).
function DamageService.Apply(
	target: Model,
	amount: number,
	crit: boolean,
	source: Player?,
	options: HitOptions?
): number
	local health = target:GetAttribute("Health")
	if typeof(health) ~= "number" or health <= 0 or amount <= 0 or target:GetAttribute("Evading") then
		return 0
	end
	-- Diferencia de nivel: los mobs del mundo llevan GapLevel (los de mazmorra y
	-- los muñecos, no).
	local gapLevel = target:GetAttribute("GapLevel")
	if source and typeof(gapLevel) == "number" then
		local scale = Progression.DamageDealtScale(gapLevel, Progression.LevelOf(source))
		amount = math.max(1, math.round(amount * scale))
	end
	-- Aturdido o expuesto (Krag sin escudo): recibe más daño.
	local taken = target:GetAttribute("DamageTakenMult")
	if typeof(taken) == "number" then
		amount *= taken
	end
	-- Reducción fija (vínculo de ankh).
	local reduction = target:GetAttribute("DamageReduction")
	if typeof(reduction) == "number" then
		amount *= 1 - reduction
	end
	-- Piel dura (pasiva de mob, BESTIARIO.md).
	local toughness = target:GetAttribute("Toughness")
	if typeof(toughness) == "number" then
		amount *= 1 - toughness
	end
	-- Escudo que absorbe (sacerdotes, Guardián de Arena): se gasta antes que la vida.
	local shieldHp = target:GetAttribute("ShieldHP")
	if typeof(shieldHp) == "number" and shieldHp > 0 then
		local absorbed = math.min(shieldHp, amount)
		target:SetAttribute("ShieldHP", shieldHp - absorbed)
		amount -= absorbed
		if amount <= 0 then
			table.insert(pending, { Target = target, Amount = 0, Crit = false, Source = source, Absorbed = true })
			-- Lo absorbido igual da amenaza.
			for _, listener in damagedListeners do
				task.spawn(listener, target, absorbed, source, options and options.Threat or 1)
			end
			return 0
		end
	end
	local dealt = math.min(health, amount)
	target:SetAttribute("Health", health - dealt)
	local threat = options and options.Threat or 1
	for _, listener in damagedListeners do
		task.spawn(listener, target, dealt, source, threat)
	end
	table.insert(pending, {
		Target = target,
		Amount = amount,
		Crit = crit,
		Source = source,
		Impact = options and options.Impact,
		Tick = options and options.Tick,
	})
	return dealt
end

-- Daña al personaje de un jugador (ataques de mobs y jefes). Durante la ventana
-- de invulnerabilidad del esquive no hace nada y se ve "Esquivado".
-- Devuelve el daño que realmente se aplicó.
-- `attacker`: el mob que pega cuerpo a cuerpo (sin valor en ataques a distancia).
--
-- Reducciones (Muro de escudo, Bastión, Bloqueo): las aplican los modificadores
-- de AddIncomingModifier antes del escudo.
-- Escudo (Barrera de maná): los atributos Shield (lo que queda por absorber) y
-- ShieldUntil (hora del servidor en que se acaba) del personaje se gastan antes
-- que la vida. Si el golpe lo mataría, los guardianes de muerte (Fénix) pueden
-- evitarlo antes de que baje la vida.
function DamageService.DamagePlayer(character: Model, amount: number, impact: string?, attacker: Model?): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or amount <= 0 then
		return 0
	end
	if DodgeService.IsInvulnerable(character) then
		table.insert(pending, { Target = character, Amount = 0, Crit = false, Dodged = true })
		return 0
	end
	-- Dentro del capullo de la Madre Araña no se recibe daño de nada más.
	local cocoonUntil = character:GetAttribute("CocoonUntil")
	if typeof(cocoonUntil) == "number" and workspace:GetServerTimeNow() < cocoonUntil then
		return 0
	end
	if attacker then
		for _, listener in meleeListeners do
			task.spawn(listener, character, attacker)
		end
	end
	for _, modifier in incomingModifiers do
		amount = modifier(character, amount, attacker)
	end
	amount = math.floor(amount + 0.5)
	if amount <= 0 then
		return 0
	end
	local shield = character:GetAttribute("Shield")
	local shieldUntil = character:GetAttribute("ShieldUntil")
	if
		typeof(shield) == "number"
		and shield > 0
		and typeof(shieldUntil) == "number"
		and workspace:GetServerTimeNow() < shieldUntil
	then
		local absorbed = math.min(shield, amount)
		character:SetAttribute("Shield", shield - absorbed)
		amount -= absorbed
		if amount <= 0 then
			table.insert(pending, { Target = character, Amount = 0, Crit = false, Absorbed = true })
			return 0
		end
	end
	if amount >= humanoid.Health then
		for _, guard in lethalGuards do
			if guard(character) then
				return 0
			end
		end
	end
	local dealt = math.min(amount, humanoid.Health)
	humanoid:TakeDamage(amount)
	notify(hurtListeners, character, dealt, nil)
	table.insert(pending, { Target = character, Amount = amount, Crit = false, Impact = impact, Incoming = true })
	return dealt
end

-- Cura al personaje de un jugador. Devuelve cuánto curó de verdad.
-- El número que se ve es el valor completo, aunque esté con la vida llena.
function DamageService.Heal(character: Model, amount: number, source: Player?): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or amount <= 0 then
		return 0
	end
	local healed = math.min(amount, humanoid.MaxHealth - humanoid.Health)
	humanoid.Health += healed
	notify(healedListeners, character, healed, source)
	table.insert(pending, { Target = character, Amount = amount, Crit = false, Source = source, Heal = true })
	return healed
end

function DamageService:Start()
	local feedback = Remotes.Event("CombatFeedback")
	while true do
		task.wait(FLUSH_INTERVAL)
		if #pending > 0 then
			local batch = pending
			pending = {}
			feedback:FireAllClients(batch)
		end
	end
end

return DamageService
