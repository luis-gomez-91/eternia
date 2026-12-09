--!strict
-- Combate validado en servidor. El cliente solo dice "quiero usar X" (y, si hace
-- falta, a quién); el servidor revisa clase, distancia, ritmo, tiempos de espera
-- y recurso, y aplica el resultado.
--
-- Barra: lo que puede usar cada jugador sale de Shared/Loadout (clase,
-- especialización y nivel). La definitiva se usa con la barra llena
-- (UltimateService) en vez de gastar recurso. El rango de cada activa
-- (SpecService) sube su daño y su curación.
--
-- Recurso: atributos Resource y MaxResource del jugador (Energía o Maná según la
-- clase, ver Data/Classes). La Energía la genera el ataque básico; el Maná se
-- recupera solo y un poco con el ataque básico. Las activas lo gastan.
--
-- Hechizos con carga (CastTime): el cliente avisa al empezar (StartCast) y
-- manda UseAbility al terminar. El servidor revisa que la carga haya durado lo
-- que dice la habilidad y que no haya esquivado en medio; si no, la ignora.
-- Cancelar no cobra nada ni empieza la espera.
--
-- Clase: atributo Class. Mientras no exista la selección de personaje, el
-- jugador la cambia con el selector provisorio (remoto SelectClass).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityData = require(ReplicatedStorage.Shared.Data.Abilities)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local PassiveData = require(ReplicatedStorage.Shared.Data.Passives)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Targeting = require(ReplicatedStorage.Shared.Targeting)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local World = require(ReplicatedStorage.Shared.Data.World)
local CueService = require(script.Parent.CueService)
local DataService = require(script.Parent.DataService)
local DamageService = require(script.Parent.DamageService)
local MobService = require(script.Parent.MobService)
local UltimateService = require(script.Parent.UltimateService)
local Burns = require(script.Parent.Parent.Combat.Burns)
local Curses = require(script.Parent.Parent.Combat.Curses)
local Pains = require(script.Parent.Parent.Combat.Pains)
local Pets = require(script.Parent.Parent.Combat.Pets)
local Poisons = require(script.Parent.Parent.Combat.Poisons)
local Status = require(script.Parent.Parent.Combat.Status)
local Ticking = require(script.Parent.Parent.Combat.Ticking)
local WeaponEffects = require(script.Parent.Parent.Combat.WeaponEffects)

type ActiveDef = AbilityData.ActiveDef

-- Margen para el jitter de red en ritmos y tiempos de espera.
local TIMING_TOLERANCE = 0.1
-- Margen de distancia para objetivos que elige el cliente (se movieron un poco).
local TARGET_RANGE_TOLERANCE = 3
-- Los objetivos que elige el cliente pueden estar en cualquier dirección: el
-- personaje gira hacia ellos en su cliente y ese giro llega después.
local ANY_DIRECTION = -1
-- La Embestida se detiene a esta distancia del borde del objetivo.
local CHARGE_STOP_DISTANCE = 2.5
-- Clase por defecto hasta que exista la selección de personaje.
local DEFAULT_CLASS = "Warrior"
-- Cada cuánto se recupera el Maná.
local REGEN_INTERVAL = 0.5
-- Margen de latencia para el tiempo de carga de un hechizo.
local CAST_TOLERANCE = 0.15
-- El aviso del daño extra de un arma única sale como mucho cada este número de segundos.
local WEAPON_SHOW_INTERVAL = 0.5
-- Atributo del personaje que pone DodgeService: fin de la invulnerabilidad del esquive.
local INVULNERABLE_ATTRIBUTE = "InvulnerableUntil"
-- Sin daño en el plano vertical (muro).
local FLAT = Vector3.new(1, 0, 1)
-- Pulsos que el muro de fuego deja ardiendo a quien lo toca (para Pirómano).
local WALL_BURN_TICKS = 2
-- Trampa de hielo: velocidad a la que vuela hasta el suelo (studs/s), cada
-- cuánto mira si alguien la pisa.
local TRAP_THROW_SPEED = 60
local TRAP_CHECK_INTERVAL = 0.2

type Cast = {
	abilityId: string,
	startedAt: number, -- os.clock() del servidor
	serverStart: number, -- workspace:GetServerTimeNow(), para compararlo con el esquive
	spot: Vector3?, -- dónde se frenó, para los que se lanzan quieto
}

-- Hechizo canalizado en curso: sus pulsos siguen mientras sea el mismo.
type Channel = {
	abilityId: string,
	serverStart: number, -- para compararlo con el esquive
	spot: Vector3?,
}

-- Bono de una activa SelfBuff mientras dura (uno por habilidad, se suman).
-- `healShare`: fracción del daño que cura al aliado más herido (Faro de luz).
-- `haste`: ataque básico más rápido (Tiro certero). `pet`: daño extra de la
-- bestia (Furia salvaje).
type Buff = { untilTime: number, damage: number, crit: number, healShare: number, haste: number, pet: number }

-- Bono que no viene de una activa (Fervor): solo daño.
local function damageBuff(untilTime: number, damage: number): Buff
	return { untilTime = untilTime, damage = damage, crit = 0, healShare = 0, haste = 0, pet = 0 }
end

-- Consagración del jugador (para Suelo bendito): dónde está y hasta cuándo.
type Ground = { center: Vector3, radius: number, untilTime: number }

-- Reducción de daño recibido de una activa Guard (Muro de escudo, Bastión).
type Guard = { untilTime: number, reduction: number }

type PlayerState = {
	comboIndex: number,
	recovery: number, -- espera del último golpe dado: al cambiar de arma, el combo es otro
	lastSwing: number,
	readyAt: { [string]: number }, -- tiempo de espera de cada activa
	globalReadyAt: number,
	buffs: { [string]: Buff }, -- por Id de la activa que lo dio
	noCooldownUntil: number, -- Masacre: activas sin espera hasta este os.clock()
	enrageUntil: number, -- Enfurecer: fin del bono de daño tras un crítico
	cast: Cast?, -- hechizo que está cargando
	channel: Channel?, -- hechizo que está canalizando
	heatStacks: number, -- Calor creciente: aciertos de Bola de fuego sin crítico
	transformUntil: number, -- definitiva Transform (Fénix): fin del bono
	transformBonus: number,
	revive: number?, -- vida con que revive mientras dura la transformación
	revivedAt: number?, -- hora del servidor del último revivir (uno por combate)
	arcaneCharges: number, -- cargas arcanas (Explosión arcana las suma, Misiles las gastan)
	chargesUntil: number, -- os.clock() en que se pierden
	clearcast: boolean, -- Claridad: los próximos Misiles arcanos son gratis
	transformDrain: number, -- Ira vengadora: fracción del daño que cura mientras dura
	freeNext: string?, -- Arte de la guerra: la próxima vez esta activa no cuesta
	instantNext: string?, -- Infusión de luz: la próxima vez esta activa sale sin carga
	consecration: Ground?,
	trap: {}?, -- Trampa de hielo puesta (una por jugador: otra la reemplaza)
	weapon: WeaponEffects.State, -- efecto propio del arma única
}

local CombatService = {}

local states: { [Player]: PlayerState } = {}
-- Quienes escuchan cada activa usada (también la definitiva), CombatService.OnActiveUsed.
local activeListeners: { (Player, string, boolean) -> () } = {}
-- Reducciones de daño activas sobre cada personaje, por Id de la activa.
local guards: { [Model]: { [string]: Guard } } = {}
-- Curaciones en el tiempo (Renovar): una por aliado y por jugador, otra la renueva.
local renews = Ticking.new()

local function getState(player: Player): PlayerState
	local state = states[player]
	if not state then
		state = {
			comboIndex = 0,
			recovery = 0,
			lastSwing = -math.huge,
			readyAt = {},
			globalReadyAt = 0,
			buffs = {},
			noCooldownUntil = 0,
			enrageUntil = 0,
			heatStacks = 0,
			transformUntil = 0,
			transformBonus = 0,
			arcaneCharges = 0,
			chargesUntil = 0,
			clearcast = false,
			transformDrain = 0,
			weapon = WeaponEffects.new(),
		}
		states[player] = state
	end
	return state
end

local function getClass(player: Player): Classes.ClassDef?
	local classId = player:GetAttribute("Class")
	return if typeof(classId) == "string" then Classes[classId] else nil
end

-- Maná máximo según el Intelecto (la Energía no cambia). Conserva la fracción:
-- cambiar de equipo no llena ni vacía la barra.
local function refreshMaxResource(player: Player)
	local class = getClass(player)
	local main = player:GetAttribute("StatMain")
	if not class or class.Resource ~= "Mana" or typeof(main) ~= "number" then
		return
	end
	local old = player:GetAttribute("MaxResource")
	local new = Gear.MaxMana(class.MaxResource, main, Progression.LevelOf(player))
	if typeof(old) ~= "number" or old <= 0 or old == new then
		return
	end
	local fraction = (player:GetAttribute("Resource") :: number) / old
	player:SetAttribute("MaxResource", new)
	player:SetAttribute("Resource", new * fraction)
end

local function setClass(player: Player, classId: string)
	local class = Classes[classId]
	states[player] = nil -- combo, esperas y bonos no pasan de una clase a otra
	player:SetAttribute("ArcaneCharges", nil)
	player:SetAttribute("ArcaneChargesUntil", nil)
	player:SetAttribute("Clearcasting", nil)
	player:SetAttribute("NoCooldownsUntil", nil)
	player:SetAttribute("FreeNext", nil)
	player:SetAttribute("InstantNext", nil)
	player:SetAttribute("NextDiscount", nil)
	player:SetAttribute("HasteUntil", nil)
	player:SetAttribute("Haste", nil)
	Pets.Remove(player)
	player:SetAttribute("Class", classId)
	player:SetAttribute("ResourceKind", class.Resource)
	player:SetAttribute("MaxResource", class.MaxResource)
	player:SetAttribute("Resource", if class.Resource == "Mana" then class.MaxResource else 0)
	refreshMaxResource(player)
end

local function getResource(player: Player): number
	local value = player:GetAttribute("Resource")
	return if typeof(value) == "number" then value else 0
end

local function addResource(player: Player, amount: number)
	local max = player:GetAttribute("MaxResource")
	local cap = if typeof(max) == "number" then max else 0
	player:SetAttribute("Resource", math.clamp(getResource(player) + amount, 0, cap))
end

local function getAliveRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

-- Reglas de la ciudad (World.CombatAllowed): vivo y donde se puede pelear. El
-- cliente ya no lo intenta y muestra el aviso; aquí se descarta sin más.
local function combatAllowed(player: Player): boolean
	local root = getAliveRoot(player)
	return root ~= nil and World.CombatAllowed(player:GetAttribute("Zone"), root.Position)
end

-- Multiplicador de daño por la stat principal (InventoryService: nivel y equipo).
local function statPower(player: Player): number
	local main = player:GetAttribute("StatMain")
	return if typeof(main) == "number" then main / Gear.BaseMain else 1
end

local function hasteOf(player: Player): number
	local value = player:GetAttribute("StatHaste")
	return if typeof(value) == "number" then value else 0
end

-- Probabilidad de crítico por la stat Crítico; sin stats, la base de Data/Abilities.
local function critChance(player: Player): number
	local crit = player:GetAttribute("StatCrit")
	return if typeof(crit) == "number" then crit / 100 else AbilityData.BaseCritChance
end

-- Rango de una pasiva del jugador (0 si no la tiene o está apagada).
local function passive(player: Player, passiveId: string, key: string): number
	return PassiveData.Value(passiveId, key, Loadout.PlayerRank(player, passiveId))
end

-- Cargas arcanas que tiene ahora (se pierden a los AbilityData.ArcaneCharges.Duration s).
local function arcaneCharges(state: PlayerState): number
	if os.clock() >= state.chargesUntil then
		state.arcaneCharges = 0
	end
	return state.arcaneCharges
end

-- Cambia las cargas y las publica para el cliente (puntos sobre el personaje y
-- costo de la Explosión arcana).
local function setArcaneCharges(player: Player, state: PlayerState, count: number)
	local duration = AbilityData.ArcaneCharges.Duration
	state.arcaneCharges = count
	state.chargesUntil = if count > 0 then os.clock() + duration else 0
	player:SetAttribute("ArcaneCharges", if count > 0 then count else nil)
	player:SetAttribute("ArcaneChargesUntil", if count > 0 then workspace:GetServerTimeNow() + duration else nil)
end

local function setClearcast(player: Player, state: PlayerState, on: boolean)
	state.clearcast = on
	player:SetAttribute("Clearcasting", if on then true else nil)
end

-- Costo real de la activa: las cargas arcanas lo suben, Claridad o Arte de
-- la guerra lo anulan y el Bastón del Rey Goblin lo baja.
local function costOf(state: PlayerState, def: ActiveDef): number
	if state.freeNext == def.Id then
		return 0
	end
	return AbilityData.CostOf(def, arcaneCharges(state), state.clearcast) * (1 - state.weapon.discount)
end

-- Efecto propio del arma única que lleva (InventoryService publica cuál es).
local function weaponEffect(player: Player): Uniques.EffectDef?
	local id = player:GetAttribute("WeaponEffect")
	return if typeof(id) == "string" then Uniques.Effects[id] else nil
end

-- Avisa al dueño del arma que su efecto actuó (lo dibuja WeaponEffectController).
local function showWeaponEffect(player: Player, stacks: number?)
	Remotes.Event("WeaponProc"):FireClient(player, player:GetAttribute("WeaponEffect"), stacks)
end

-- Bastón del Rey Goblin: la próxima activa cuesta menos. Se publica para que el
-- cliente la deje usar.
local function setDiscount(player: Player, state: PlayerState, discount: number)
	state.weapon.discount = discount
	player:SetAttribute("NextDiscount", if discount > 0 then discount else nil)
end

-- Arte de la guerra e Infusión de luz: la próxima vez que use `abilityId` sale
-- gratis o sin carga. Se publica para que el cliente lo sepa.
local function setFreeNext(player: Player, state: PlayerState, abilityId: string?)
	state.freeNext = abilityId
	player:SetAttribute("FreeNext", abilityId)
end

local function setInstantNext(player: Player, state: PlayerState, abilityId: string?)
	state.instantNext = abilityId
	player:SetAttribute("InstantNext", abilityId)
end

-- Curación que hace el jugador con sus hechizos: stat principal y Luz radiante.
-- Las curaciones son fracciones de la vida del objetivo, que ya crece con el
-- nivel: aquí solo cuenta lo que el equipo suma sobre la curva.
local function healPower(player: Player): number
	local gear = statPower(player) / Progression.PowerScale(Progression.LevelOf(player))
	return gear * (1 + passive(player, "RadiantLight", "HealBonus"))
end

-- Personaje del aliado más herido (fracción de vida más baja) a menos de
-- `radius` de `position`, contando al jugador; con todos sanos, el propio.
local function mostHurt(player: Player, position: Vector3, radius: number): Model?
	local best: Model? = player.Character
	local bestFraction = math.huge
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not otherRoot or not otherRoot:IsA("BasePart") or not humanoid then
			continue
		end
		if humanoid.Health <= 0 or humanoid.MaxHealth <= 0 then
			continue
		end
		if other ~= player and (otherRoot.Position - position).Magnitude > radius then
			continue
		end
		local fraction = humanoid.Health / humanoid.MaxHealth
		if fraction < bestFraction or (fraction == bestFraction and other ~= player) then
			best, bestFraction = character, fraction
		end
	end
	return best
end

-- Aliado al que va una cura o escudo de un objetivo: el que eligió el jugador
-- en el marco de grupo (`target`, su personaje) si está vivo y a menos de
-- `radius`; si no eligió o no vale, el más herido.
local function chosenAlly(player: Player, position: Vector3, radius: number, target: unknown): Model?
	if typeof(target) == "Instance" and target:IsA("Model") and Players:GetPlayerFromCharacter(target) then
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		local otherRoot = target:FindFirstChild("HumanoidRootPart")
		if
			humanoid
			and humanoid.Health > 0
			and otherRoot
			and otherRoot:IsA("BasePart")
			and (target == player.Character or (otherRoot.Position - position).Magnitude <= radius)
		then
			return target
		end
	end
	return mostHurt(player, position, radius)
end

-- Gracia divina: las curaciones a un aliado con poca vida son más fuertes.
local function graceBonus(player: Player, character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local threshold = PassiveData.Passives.DivineGrace.Threshold :: number
	if humanoid and humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth < threshold then
		return 1 + passive(player, "DivineGrace", "HealBonus")
	end
	return 1
end

-- Escudo de `amount` sobre el personaje; no pisa uno más grande. Devuelve si lo puso.
local function grantAbsorb(character: Model, amount: number, duration: number): boolean
	amount = math.floor(amount + 0.5)
	if amount <= 0 then
		return false
	end
	local current = character:GetAttribute("Shield")
	local untilTime = character:GetAttribute("ShieldUntil")
	local now = workspace:GetServerTimeNow()
	local active = typeof(untilTime) == "number" and untilTime > now and typeof(current) == "number"
	if not active or amount > current then
		character:SetAttribute("Shield", amount)
		character:SetAttribute("ShieldUntil", now + duration)
		return true
	end
	return false
end

-- Escudo sobre el personaje (fracción de su vida); no pisa uno más grande.
local function grantShield(character: Model, fraction: number, duration: number): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and grantAbsorb(character, humanoid.MaxHealth * fraction, duration)
end

-- Curación de una activa. Maza del Faraón: puede dejar una parte como escudo.
local function activeHeal(player: Player, character: Model, amount: number)
	DamageService.Heal(character, math.floor(amount + 0.5), player)
	local effect = weaponEffect(player)
	if effect and effect.Absorb and amount > 0 and math.random() < (effect.Chance :: number) then
		if grantAbsorb(character, amount * effect.Absorb, effect.Duration :: number) then
			showWeaponEffect(player)
		end
	end
end

-- Cura al personaje una fracción de su vida máxima (con healPower y Gracia
-- divina). `fromPassive`: la hace una pasiva, no una activa.
local function healFraction(player: Player, character: Model, fraction: number, fromPassive: boolean?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and fraction > 0 then
		local amount = humanoid.MaxHealth * fraction * healPower(player) * graceBonus(player, character)
		if fromPassive then
			DamageService.Heal(character, math.floor(amount + 0.5), player)
		else
			activeHeal(player, character, amount)
		end
	end
end

-- Fracción de vida que le queda a un objetivo (1 si no se sabe).
local function healthFraction(target: Model): number
	local health = target:GetAttribute("Health")
	local max = target:GetAttribute("MaxHealth")
	if typeof(health) ~= "number" or typeof(max) ~= "number" or max <= 0 then
		return 1
	end
	return health / max
end

-- Multiplicador de daño del jugador contra un objetivo: stats, bonos activos,
-- Pirómano si el objetivo arde por él, Toxinas si está envenenado por él y
-- Francotirador si está lejos.
local function damageMultiplier(player: Player, state: PlayerState, target: Model): number
	local now = os.clock()
	local multiplier = statPower(player)
	for _, buff in state.buffs do
		if now < buff.untilTime then
			multiplier *= 1 + buff.damage
		end
	end
	if now < state.enrageUntil then
		multiplier *= 1 + passive(player, "Enrage", "DamageBonus")
	end
	if now < state.transformUntil then
		multiplier *= 1 + state.transformBonus
	end
	if Burns.IsBurning(target, player) then
		multiplier *= 1 + passive(player, "Pyromaniac", "BurningBonus")
	end
	if Status.IsChilled(target) then
		multiplier *= 1 + passive(player, "BitingCold", "ChilledBonus")
	end
	if Poisons.IsPoisoned(target, player) then
		multiplier *= 1 + passive(player, "Toxins", "PoisonedBonus")
	end
	-- Desesperación: más daño a quien tiene su Dolor sombrío.
	if Pains.IsPained(target, player) then
		multiplier *= 1 + passive(player, "Despair", "PainedBonus")
	end
	-- Tormento: más daño a quien tiene su Corrupción. Conflagración: a quien arde por él.
	if Curses.Has("Corruption", target, player) then
		multiplier *= 1 + passive(player, "Torment", "CorruptedBonus")
	end
	if Burns.IsBurning(target, player) then
		multiplier *= 1 + passive(player, "Conflagration", "BurningBonus")
	end
	-- Mandobles del Rey Goblin y del Faraón, Arco del Faraón.
	local shieldHp = target:GetAttribute("ShieldHP")
	local shielded = typeof(shieldHp) == "number" and shieldHp > 0
	local effect = weaponEffect(player)
	local weaponBonus = WeaponEffects.Damage(effect, state.weapon, healthFraction(target), shielded, now)
	multiplier *= weaponBonus
	-- Las acumulaciones del Mandoble del Faraón se avisan al sumarlas.
	if weaponBonus > 1 and effect and not effect.Stack and now - state.weapon.shownAt >= WEAPON_SHOW_INTERVAL then
		state.weapon.shownAt = now
		showWeaponEffect(player)
	end
	-- Miseria: el enemigo debilitado por un Brujo recibe más daño de todos.
	multiplier *= 1 + Status.Misery(target)
	local sniper = passive(player, "Sniper", "Bonus")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if sniper > 0 and root and root:IsA("BasePart") then
		local distance = ((target:GetPivot().Position - root.Position) * FLAT).Magnitude - Targeting.Radius(target)
		if distance >= (PassiveData.Passives.Sniper.Distance :: number) then
			multiplier *= 1 + sniper
		end
	end
	return multiplier
end

-- Crítico extra de los bonos activos (Furia ciega).
local function buffCrit(state: PlayerState): number
	local now = os.clock()
	local bonus = 0
	for _, buff in state.buffs do
		if now < buff.untilTime then
			bonus += buff.crit
		end
	end
	return bonus
end

-- Daño en el tiempo que no es quemadura (sangrado, sombra): `damage` en cada
-- pulso con la stat Daño. `drain`: fracción de lo hecho que cura al que lo lanza.
-- `scale`: multiplicador de cada pulso en vez de la stat Daño sola (Drenar
-- vida usa todos los bonos de daño).
local function damageOverTime(
	player: Player,
	enemy: Model,
	damage: number,
	ticks: number,
	interval: number,
	impact: string?,
	drain: number?,
	scale: (() -> number)?
)
	task.spawn(function()
		for _ = 1, ticks do
			task.wait(interval)
			if not Targeting.IsAlive(enemy) then
				return
			end
			local amount = math.floor(damage * (if scale then scale() else statPower(player)) + 0.5)
			local dealt = DamageService.Apply(enemy, amount, false, player, { Impact = impact, Tick = true })
			local character = player.Character
			if drain and dealt > 0 and character then
				DamageService.Heal(character, math.floor(dealt * drain + 0.5), player)
			end
		end
	end)
end

-- Imposición de manos y Palabra sagrada en rango 5: segundos que dura su escudo.
local LAY_ON_HANDS_SHIELD = 8

-- Faro de luz: alcance hasta el aliado que cura.
local BEACON_RADIUS = 30

-- Curación por daño (Faro de luz, Expiación, Penitencia, Contrición,
-- Misericordia): `share` del daño hecho cura al aliado más herido, con Luz
-- radiante y Gracia divina (la stat Daño ya está en el daño).
local function shareHeal(player: Player, dealt: number, share: number, fromActive: boolean?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if share <= 0 or dealt <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	local ally = mostHurt(player, root.Position, BEACON_RADIUS)
	if ally then
		local amount = dealt * share * (1 + passive(player, "RadiantLight", "HealBonus")) * graceBonus(player, ally)
		if fromActive then
			activeHeal(player, ally, amount)
		else
			DamageService.Heal(ally, math.floor(amount + 0.5), player)
		end
	end
end

-- Abrazo vampírico: una parte del daño de sombra cura al jugador y a los
-- aliados cercanos.
local function vampiricEmbrace(player: Player, dealt: number)
	local fraction = passive(player, "VampiricEmbrace", "Heal")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if fraction <= 0 or dealt <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	local amount = math.floor(dealt * fraction + 0.5)
	if amount <= 0 then
		return
	end
	local radius = PassiveData.Passives.VampiricEmbrace.Distance :: number
	for _, other in Players:GetPlayers() do
		local otherCharacter = other.Character
		local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
		if otherCharacter and otherRoot and otherRoot:IsA("BasePart") then
			if other == player or (otherRoot.Position - root.Position).Magnitude <= radius then
				DamageService.Heal(otherCharacter, amount, player)
			end
		end
	end
end

-- Corta lo que lanza el enemigo. Bastón del Faraón: hacerlo devuelve maná.
local function interrupt(player: Player, target: Model)
	if not MobService.Interrupt(target) then
		return
	end
	local effect = weaponEffect(player)
	local max = player:GetAttribute("MaxResource")
	if effect and effect.Mana and typeof(max) == "number" then
		addResource(player, max * effect.Mana)
		showWeaponEffect(player)
	end
end

-- Golpe mortal y Ejecutar: más crítico con Precisión.
local PRECISION_ABILITIES = { MortalStrike = true, Execute = true }

-- Trampas afiladas: las trampas y la Red pegan más.
local TRAP_ABILITIES = { FrostTrap = true, PoisonBomb = true, Net = true }

-- Ataque de un compañero (no es una activa: la usan las pasivas que dependen
-- de quién pega). No cambia a quién atacan los compañeros.
local PET_ATTACK = "PetAttack"

-- Multiplicador del daño de un compañero: Líder de la manada (bestia) o
-- Dominio demoníaco (demonios), y Furia salvaje u Ofrenda.
local function petMultiplier(player: Player, state: PlayerState, kind: Pets.Kind): number
	local now = os.clock()
	local mastery = if kind == "Beast"
		then passive(player, "PackLeader", "Bonus")
		else passive(player, "DemonicMastery", "Bonus")
	local multiplier = 1 + mastery
	for _, buff in state.buffs do
		if now < buff.untilTime then
			multiplier *= 1 + buff.pet
		end
	end
	return multiplier
end

-- Daño base con bonos activos, stats y tirada de crítico. `abilityId`: la
-- habilidad que pega (para las pasivas que dependen de cuál es).
local function hit(
	player: Player,
	state: PlayerState,
	target: Model,
	base: number,
	impact: string?,
	abilityId: string?
): number
	local bonus = state.heatStacks * passive(player, "RisingHeat", "CritPerStack")
	-- Fragmentar: la Lanza de hielo es más crítica contra congelados.
	if abilityId == "IceLance" and Status.IsFrozen(target) then
		bonus += passive(player, "Shatter", "CritVsFrozen")
	end
	-- Oleada arcana: crítico por cada carga arcana.
	bonus += arcaneCharges(state) * passive(player, "ArcaneSurge", "CritPerCharge")
	bonus += buffCrit(state)
	if abilityId and PRECISION_ABILITIES[abilityId] then
		bonus += passive(player, "Precision", "Crit")
	end
	-- Puntería: más crítico contra enemigos casi sanos.
	if healthFraction(target) > (PassiveData.Passives.CarefulAim.Threshold :: number) then
		bonus += passive(player, "CarefulAim", "Crit")
	end
	if abilityId and TRAP_ABILITIES[abilityId] then
		base *= 1 + passive(player, "SharpTraps", "Bonus")
	end
	-- Energía caótica: Descarga del caos más crítica.
	if abilityId == "ChaosBolt" then
		bonus += passive(player, "ChaoticEnergy", "Crit")
	end
	-- Los compañeros atacan a lo último que atacó su dueño.
	if abilityId ~= PET_ATTACK then
		Pets.SetTarget(player, target)
	end
	local def = abilityId and AbilityData.Actives[abilityId]
	local crit = math.random() < critChance(player) + bonus
	-- Letalidad y Ruina: los críticos pegan más que el doble.
	local critMultiplier = 2 + passive(player, "Lethality", "CritDamage") + passive(player, "Ruin", "CritDamage")
	local amount = base * damageMultiplier(player, state, target) * (if crit then critMultiplier else 1)
	local dealt = DamageService.Apply(
		target,
		math.floor(amount + 0.5),
		crit,
		player,
		{ Impact = impact, Threat = def and def.Threat }
	)
	if dealt <= 0 then
		return dealt
	end
	if def and def.Interrupt then
		interrupt(player, target)
	end
	local character = player.Character
	local now = os.clock()
	if def then
		local stacks = WeaponEffects.ActiveHit(weaponEffect(player), state.weapon, def.Id, now)
		if stacks then
			showWeaponEffect(player, stacks)
		end
	end
	-- Ira vengadora: cura una parte del daño mientras dura.
	if character and now < state.transformUntil and state.transformDrain > 0 then
		DamageService.Heal(character, math.floor(dealt * state.transformDrain + 0.5), player)
	end
	-- Faro de luz y Expiación: una parte del daño cura al aliado más herido.
	local share = 0
	for _, buff in state.buffs do
		if now < buff.untilTime then
			share += buff.healShare
		end
	end
	shareHeal(player, dealt, share)
	if impact == "Shadow" then
		vampiricEmbrace(player, dealt)
	end
	if crit then
		-- Luz del cruzado: los críticos curan.
		if character then
			healFraction(player, character, passive(player, "CrusaderLight", "Heal"), true)
		end
		-- Táctico: Energía por crítico. Heridas profundas: sangrado.
		-- Enfurecer: más daño unos segundos.
		local energy = passive(player, "Tactician", "Energy")
		if energy > 0 then
			addResource(player, energy)
		end
		local bleed = passive(player, "DeepWounds", "BleedDamage")
		if bleed > 0 then
			local wounds = PassiveData.Passives.DeepWounds
			damageOverTime(player, target, bleed, wounds.Ticks :: number, wounds.Interval :: number)
		end
		if passive(player, "Enrage", "DamageBonus") > 0 then
			local duration = PassiveData.Passives.Enrage.Duration :: number
			state.enrageUntil = os.clock() + duration
			-- Para que el cliente lo dibuje (StatusController).
			if character then
				character:SetAttribute("EnragedUntil", workspace:GetServerTimeNow() + duration)
			end
		end
		-- Ignición: los críticos de fuego alargan la quemadura.
		if impact == "Fire" then
			Burns.Extend(target, player, passive(player, "Ignition", "BurnSeconds"))
		end
		state.heatStacks = 0 -- Calor creciente se reinicia con un crítico
	elseif abilityId == "Fireball" then
		local max = PassiveData.Passives.RisingHeat.MaxStacks or 0
		state.heatStacks = math.min(state.heatStacks + 1, max)
	end
	return dealt
end

-- Un pulso de daño de fuego con las stats del jugador (y Pirómano).
local function fireTick(player: Player, state: PlayerState, enemy: Model, amount: number)
	local total = math.floor(amount * damageMultiplier(player, state, enemy) + 0.5)
	DamageService.Apply(enemy, total, false, player, { Impact = "Fire", Tick = true })
end

-- Quema al enemigo: cada pulso daña con las stats del jugador (y Pirómano).
-- Piroclasmo: cada pulso puede dejar sin carga la próxima Descarga del caos.
local function burn(player: Player, state: PlayerState, enemy: Model, damage: number, ticks: number, interval: number)
	Burns.Apply(enemy, player, damage, ticks, interval, function(amount: number): boolean
		if not Targeting.IsAlive(enemy) then
			return false
		end
		if amount > 0 then
			fireTick(player, state, enemy, amount)
			if state.instantNext ~= "ChaosBolt" and math.random() < passive(player, "Pyroclasm", "Chance") then
				setInstantNext(player, state, "ChaosBolt")
			end
		end
		return true
	end)
end

-- Envenena al enemigo: cada pulso daña con las stats del jugador (y Toxinas);
-- con Cosecha tóxica, cada pulso le da Energía.
local function poison(player: Player, state: PlayerState, enemy: Model, damage: number, ticks: number, interval: number)
	Poisons.Apply(enemy, player, damage, ticks, interval, function(amount: number): boolean
		if not Targeting.IsAlive(enemy) then
			return false
		end
		local total = math.floor(amount * damageMultiplier(player, state, enemy) + 0.5)
		DamageService.Apply(enemy, total, false, player, { Impact = "Venom", Tick = true })
		local energy = passive(player, "ToxicHarvest", "Energy")
		if energy > 0 then
			addResource(player, energy)
		end
		return true
	end)
end

-- Dolor sombrío: cada pulso daña con las stats del jugador (y Desesperación),
-- le devuelve maná con Pensamientos oscuros y cura con Abrazo vampírico.
local function shadowPain(
	player: Player,
	state: PlayerState,
	enemy: Model,
	damage: number,
	ticks: number,
	interval: number
)
	Pains.Apply(enemy, player, damage, ticks, interval, function(amount: number): boolean
		if not Targeting.IsAlive(enemy) then
			return false
		end
		local total = math.floor(amount * damageMultiplier(player, state, enemy) + 0.5)
		local dealt = DamageService.Apply(enemy, total, false, player, { Impact = "Shadow", Tick = true })
		addResource(player, passive(player, "DarkThoughts", "Mana"))
		vampiricEmbrace(player, dealt)
		return true
	end)
end

-- Dolor sombrío del jugador en su rango actual (para Agonía, que lo renueva).
local function renewPain(player: Player, state: PlayerState, enemy: Model)
	local def = Loadout.WithRank(AbilityData.Actives.ShadowPain, Loadout.PlayerRank(player, "ShadowPain"))
	local dot = def.Dot
	if dot then
		shadowPain(player, state, enemy, dot.Damage, dot.Ticks, dot.Interval)
	end
end

-- Maldición del Brujo (Corrupción, Maldición de debilidad): cada pulso daña
-- con todos los bonos de daño del jugador (Tormento, Miseria) y Malignidad.
local function curse(
	player: Player,
	state: PlayerState,
	enemy: Model,
	kind: Curses.Kind,
	damage: number,
	ticks: number,
	interval: number
)
	Curses.Apply(kind, enemy, player, damage, ticks, interval, function(amount: number): boolean
		if not Targeting.IsAlive(enemy) then
			return false
		end
		local bonus = 1 + passive(player, "Malignancy", "Bonus")
		local total = math.floor(amount * damageMultiplier(player, state, enemy) * bonus + 0.5)
		DamageService.Apply(enemy, total, false, player, { Impact = "Shadow", Tick = true })
		return true
	end)
end

-- Control de la habilidad sobre un enemigo golpeado: congela, ralentiza,
-- debilita (Maldición de debilidad, con Miseria), enreda (Red) y, con Congelación, la Lanza de hielo puede congelar a quien ya
-- estaba ralentizado.
local function control(player: Player, enemy: Model, def: ActiveDef)
	if not Targeting.IsAlive(enemy) then
		return
	end
	if def.Id == "IceLance" and Status.IsSlowed(enemy) then
		if math.random() < passive(player, "Frostbite", "FreezeChance") then
			if Status.Freeze(enemy, PassiveData.Passives.Frostbite.Duration :: number) then
				interrupt(player, enemy)
			end
		end
	end
	if def.Freeze and Status.Freeze(enemy, def.Freeze) then
		interrupt(player, enemy) -- congelar también corta los hechizos
	end
	local chill = def.Chill
	if chill then
		Status.Slow(enemy, chill.Amount, chill.Duration)
	end
	if def.Root then
		Status.Root(enemy, def.Root)
	end
	local weaken = def.Weaken
	if weaken then
		Status.Weaken(enemy, weaken.Amount, weaken.Duration, passive(player, "Misery", "Bonus"))
	end
end

-- true si el jugador esquivó después de `since` (hora del servidor).
local function dodgedSince(player: Player, since: number): boolean
	local character = player.Character
	local untilTime = character and character:GetAttribute(INVULNERABLE_ATTRIBUTE)
	return typeof(untilTime) == "number" and untilTime - AbilityData.Dodge.Invulnerable > since
end

-- Hechizos que se lanzan quieto (Rooted): true si se alejó de donde se frenó. El
-- servidor ve al personaje con retraso, así que el lugar se anota un rato después
-- de empezar; hasta entonces no se corta nada.
local ROOTED_SETTLE = 0.75
local ROOTED_TOLERANCE = 6
local function keepSpot(abilityId: string, entry: { spot: Vector3? }, root: BasePart)
	if AbilityData.Actives[abilityId].Rooted then
		task.delay(ROOTED_SETTLE, function()
			entry.spot = root.Position
		end)
	end
end
local function leftSpot(entry: { spot: Vector3? }, root: BasePart): boolean
	return entry.spot ~= nil and (root.Position - entry.spot).Magnitude > ROOTED_TOLERANCE
end

-- Si sigue canalizando `channel`: no lo cortó (otra habilidad, cancelar o
-- esquivar) y sigue vivo.
local function channeling(player: Player, state: PlayerState, channel: Channel?): boolean
	if not channel or state.channel ~= channel then
		return false
	end
	local root = getAliveRoot(player)
	if not root or dodgedSince(player, channel.serverStart) or leftSpot(channel, root) then
		state.channel = nil
		return false
	end
	return true
end

-- Singularidad: acerca al enemigo `studs` hacia `center` (sin pasarse). No mueve
-- a los jefes ni a lo que no camina (muñecos de práctica).
local PULL_STOP = 2
local function pull(enemy: Model, center: Vector3, studs: number)
	if enemy:GetAttribute("Boss") or not enemy:FindFirstChildOfClass("Humanoid") then
		return
	end
	local position = enemy:GetPivot().Position
	local offset = (center - position) * FLAT
	local step = math.min(studs, offset.Magnitude - PULL_STOP)
	if step > 0 then
		enemy:PivotTo(enemy:GetPivot() + offset.Unit * step)
	end
end

-- Cura una fracción de la vida máxima al jugador y a los aliados a menos de
-- `radius`. Devuelve a quiénes curó.
local function healAround(player: Player, root: BasePart, fraction: number, radius: number): { Model }
	local healed: { Model } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not otherRoot or not otherRoot:IsA("BasePart") or not humanoid then
			continue
		end
		if other == player or (otherRoot.Position - root.Position).Magnitude <= radius then
			healFraction(player, character, fraction)
			table.insert(healed, character)
		end
	end
	return healed
end

-- Curación en el tiempo sobre un aliado (Renovar): `fraction` de su vida en
-- cada pulso. Otra del mismo jugador la renueva en vez de sumarse.
local function healOverTime(player: Player, character: Model, fraction: number, ticks: number, interval: number)
	renews.Apply(character, player, fraction, ticks, interval, function(amount: number): boolean
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not humanoid or humanoid.Health <= 0 then
			return false
		end
		healFraction(player, character, amount)
		return true
	end)
end

-- Renovar del jugador en su rango actual sobre un aliado (Plegaria).
local function renew(player: Player, character: Model)
	local def = Loadout.WithRank(AbilityData.Actives.Renew, Loadout.PlayerRank(player, "Renew"))
	healOverTime(player, character, def.Heal :: number, def.Ticks :: number, def.Interval :: number)
	CueService.BroadcastAll(player, "RenewTick", character)
end

-- El objetivo que mandó el cliente si es válido; si no, el primero en el cono.
local function resolveTarget(root: BasePart, range: number, arcDot: number, target: unknown): Model?
	if typeof(target) == "Instance" and Targeting.IsAlive(target) then
		local enemy = target :: Model
		if Targeting.Distance(enemy, root.CFrame, range + TARGET_RANGE_TOLERANCE, ANY_DIRECTION) then
			return enemy
		end
	end
	return Targeting.InCone(root.CFrame, range, arcDot)[1]
end

-- Segundos que tarda un proyectil desde el personaje hasta el borde del objetivo.
local function travelTime(root: BasePart, target: Model, speed: number?): number
	if not speed then
		return 0
	end
	local offset = (target:GetPivot().Position - root.Position) * Vector3.new(1, 0, 1)
	return math.max(0, offset.Magnitude - Targeting.Radius(target)) / speed
end

local function applyDot(player: Player, state: PlayerState, enemy: Model, def: ActiveDef)
	local dot = def.Dot
	if not dot then
		return
	end
	-- Los compañeros también atacan a quien recibe un daño en el tiempo sin golpe
	-- (Corrupción, Drenar vida).
	Pets.SetTarget(player, enemy)
	if dot.Burn then
		burn(player, state, enemy, dot.Damage, dot.Ticks, dot.Interval)
		return
	end
	if dot.Poison then
		poison(player, state, enemy, dot.Damage, dot.Ticks, dot.Interval)
		return
	end
	if dot.Shadow then
		shadowPain(player, state, enemy, dot.Damage, dot.Ticks, dot.Interval)
		return
	end
	if dot.Curse == "Corruption" or dot.Curse == "Weakness" then
		curse(player, state, enemy, dot.Curse, dot.Damage, dot.Ticks, dot.Interval)
		return
	end
	-- Con robo de vida (Drenar vida, Pacto de sombras) cada pulso usa todos los
	-- bonos de daño; Sifón de almas: Drenar vida pega más por cada maldición.
	local scale = nil
	if def.Drain then
		local siphon = if def.Id == "DrainLife" then passive(player, "SoulSiphon", "BonusPerCurse") else 0
		scale = function(): number
			return damageMultiplier(player, state, enemy) * (1 + siphon * Curses.Count(enemy, player))
		end
	end
	damageOverTime(player, enemy, dot.Damage, dot.Ticks, dot.Interval, def.Impact, def.Drain, scale)
end

-- Fracción de vida del jugador (1 si no tiene personaje).
local function ownHealthFraction(player: Player): number
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
end

-- Qué activa llama a cada compañero (su daño y su ritmo suben con su rango),
-- su señal al atacar y su tipo de impacto.
local PET_ATTACKS: { [Pets.Kind]: { Ability: string, Cue: string, Impact: string } } = {
	Beast = { Ability = "CallBeast", Cue = "BeastBite", Impact = "Melee" },
	Imp = { Ability = "SummonImp", Cue = "ImpBolt", Impact = "Fel" },
	Guardian = { Ability = "SummonGuardian", Cue = "GuardianCleave", Impact = "Melee" },
	Colossus = { Ability = "ColossalDemon", Cue = "ColossusSmash", Impact = "Heavy" },
}

-- Ataque de un compañero: daño de su activa en su rango (con `bonus` extra;
-- con Radius, a todos alrededor del objetivo). Vínculo salvaje da Energía por
-- mordida y Pacto vil, maná por golpe de demonio. Devuelve los segundos hasta
-- el próximo ataque.
local function petAttack(player: Player, state: PlayerState, enemy: Model, kind: Pets.Kind, bonus: number?): number
	local attack = PET_ATTACKS[kind]
	local def = Loadout.WithRank(AbilityData.Actives[attack.Ability], Loadout.PlayerRank(player, attack.Ability))
	CueService.BroadcastAll(player, attack.Cue, enemy)
	local damage = (def.Damage :: number) * petMultiplier(player, state, kind) * (1 + (bonus or 0))
	local targets = if def.Radius then Targeting.InRadius(enemy:GetPivot().Position, def.Radius) else { enemy }
	local landed = false
	for _, other in targets do
		if hit(player, state, other, damage, attack.Impact, PET_ATTACK) > 0 then
			landed = true
		end
	end
	if landed then
		local gain = if kind == "Beast"
			then passive(player, "WildBond", "Energy")
			else passive(player, "FelPact", "Mana")
		if gain > 0 then
			addResource(player, gain)
		end
	end
	return def.Interval :: number
end

-- Fuego demoníaco: el diablillo y el guardián atacan al instante, más fuerte.
local function demonfire(player: Player, state: PlayerState, enemy: Model)
	local bonus = passive(player, "Demonfire", "Bonus")
	if bonus <= 0 or not Targeting.IsAlive(enemy) then
		return
	end
	for _, kind in { "Imp", "Guardian" } :: { Pets.Kind } do
		if Pets.Get(player, kind) then
			petAttack(player, state, enemy, kind, bonus)
		end
	end
end

-- Pasivas que dependen de qué activa acertó (Paladín, Ranger de Bestias y Sacerdote).
local function afterStrike(player: Player, state: PlayerState, def: ActiveDef, target: Model, dealt: number)
	local character = player.Character
	if def.Id == "Smite" then
		-- Fuego sagrado: deja al objetivo ardiendo de luz. Contrición: cura al aliado más herido.
		local fire = passive(player, "HolyFire", "DotDamage")
		if fire > 0 and Targeting.IsAlive(target) then
			local holyFire = PassiveData.Passives.HolyFire
			damageOverTime(player, target, fire, holyFire.Ticks :: number, holyFire.Interval :: number, "Holy")
		end
		shareHeal(player, dealt, passive(player, "Contrition", "Share"))
	elseif def.Id == "HolyShield" and character then
		-- Escudo de fe: el Escudo sagrado deja un escudo.
		local faith = PassiveData.Passives.FaithShield
		grantShield(character, passive(player, "FaithShield", "Absorb"), faith.Duration :: number)
	elseif def.Id == "HolyStrike" then
		-- Infusión de luz: la próxima Luz sagrada sale sin carga.
		if math.random() < passive(player, "InfusionOfLight", "Chance") then
			setInstantNext(player, state, "HolyLight")
		end
	elseif def.Id == "Verdict" then
		-- Fervor: más daño unos segundos.
		local bonus = passive(player, "Zeal", "DamageBonus")
		if bonus > 0 then
			local duration = PassiveData.Passives.Zeal.Duration :: number
			state.buffs.Zeal = damageBuff(os.clock() + duration, bonus)
		end
	elseif def.Id == "PowerShot" and Pets.Get(player, "Beast") then
		-- Ataque coordinado: la bestia muerde al instante, más fuerte.
		local bonus = passive(player, "Coordination", "Bonus")
		if bonus > 0 and Targeting.IsAlive(target) then
			Pets.SetTarget(player, target)
			petAttack(player, state, target, "Beast", bonus)
		end
	end
end

-- Celeridad, Frenesí y Tiro certero: el ataque básico es más rápido (espera más
-- corta entre golpes). El cliente lee los mismos bonos (StatHaste y Haste).
local function basicRecovery(player: Player, state: PlayerState, recovery: number): number
	local now = os.clock()
	local haste = 0
	for _, buff in state.buffs do
		if now < buff.untilTime then
			haste += buff.haste
		end
	end
	return Gear.Hasted(recovery, hasteOf(player)) * (1 - passive(player, "Frenzy", "Speed")) * (1 - haste)
end

-- Pasivas del Paladín que se activan con cada golpe del combo que acierta.
local function comboHit(player: Player, state: PlayerState)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	-- Mano justa: se cura a sí mismo. Juicio de luz: cura al aliado más herido.
	healFraction(player, character, passive(player, "RighteousHand", "Heal"), true)
	local heal = passive(player, "JudgmentOfLight", "Heal")
	if heal > 0 then
		local ally = mostHurt(player, root.Position, BEACON_RADIUS)
		if ally then
			healFraction(player, ally, heal, true)
		end
	end
	-- Arte de la guerra: puede dejar gratis el próximo Veredicto.
	if state.freeNext ~= "Verdict" and math.random() < passive(player, "ArtOfWar", "Chance") then
		setFreeNext(player, state, "Verdict")
	end
end

local function basicAttack(player: Player, target: unknown)
	local root = getAliveRoot(player)
	local ability = Loadout.BasicAttack(player)
	if not root or not ability then
		return
	end

	local state = getState(player)
	local now = os.clock()
	local elapsed = now - state.lastSwing
	if elapsed < basicRecovery(player, state, state.recovery) - TIMING_TOLERANCE then
		return -- demasiado pronto: se ignora sin avanzar el combo
	end
	if elapsed > ability.ComboReset then
		state.comboIndex = 0
	end
	state.comboIndex = state.comboIndex % #ability.Hits + 1
	state.lastSwing = now
	state.channel = nil -- atacar corta el canalizado
	local swing = ability.Hits[state.comboIndex]
	state.recovery = swing.Recovery

	-- Un golpe al aire también avanza el combo.
	local enemy: Model?
	if ability.Kind == "Ranged" then
		enemy = resolveTarget(root, ability.Range, ability.ArcDot, target)
	else
		enemy = Targeting.InCone(root.CFrame, ability.Range, ability.ArcDot)[1]
	end
	CueService.Broadcast(player, swing.Cue, enemy)
	if not enemy then
		return
	end
	local hitEnemy = enemy
	-- Golpe aplastante: el último golpe del combo pega más.
	local damage = swing.Damage
	if state.comboIndex == #ability.Hits and #ability.Hits > 1 then
		damage *= 1 + passive(player, "CrushingBlow", "Bonus")
	end
	-- Sello de rectitud: todo el combo pega más. Luz cegadora: el rayo de luz también.
	damage *= 1 + passive(player, "SealOfRighteousness", "Bonus")
	damage *= 1 + passive(player, "BlindingLight", "Bonus")
	task.delay(travelTime(root, hitEnemy, ability.Speed), function()
		local dealt = if Targeting.IsAlive(hitEnemy) then hit(player, state, hitEnemy, damage, ability.Impact) else 0
		if dealt > 0 then
			comboHit(player, state)
			-- Maza del Rey Goblin: escudo. Arco del Rey Goblin: enraíza, salvo a los jefes.
			local effect = weaponEffect(player)
			if effect and WeaponEffects.BasicHit(effect, state.weapon) then
				if effect.Shield and player.Character then
					if grantShield(player.Character, effect.Shield, effect.Duration :: number) then
						showWeaponEffect(player)
					end
				end
				if effect.Root and not hitEnemy:GetAttribute("Boss") then
					Status.Root(hitEnemy, effect.Root)
					showWeaponEffect(player)
				end
			end
			-- Misericordia: el rayo de luz cura al aliado más herido.
			shareHeal(player, dealt, passive(player, "Mercy", "Share"))
			-- Flechas envenenadas: el disparo deja veneno.
			local venom = passive(player, "ToxicArrows", "PoisonDamage")
			if venom > 0 then
				local arrows = PassiveData.Passives.ToxicArrows
				poison(player, state, hitEnemy, venom, arrows.Ticks :: number, arrows.Interval :: number)
			end
			-- Implacable: enfurecido genera más Energía.
			local gain = ability.ResourcePerHit
			if os.clock() < state.enrageUntil then
				gain *= 1 + passive(player, "Relentless", "EnergyBonus")
			end
			addResource(player, gain)
		end
	end)
end

-- Cada tipo de activa: devuelve true si se usó (entonces se cobra y empieza la espera),
-- y el objetivo para que los demás clientes dibujen el efecto.
type Handler = (
	player: Player,
	state: PlayerState,
	root: BasePart,
	def: ActiveDef,
	target: unknown
) -> (boolean, Model?)

local activeHandlers: { [AbilityData.ActiveKind]: Handler } = {
	Cleave = function(player, state, root, def)
		for _, enemy in Targeting.InCone(root.CFrame, def.Range :: number, def.ArcDot :: number) do
			hit(player, state, enemy, def.Damage :: number, def.Impact, def.Id)
		end
		return true -- al aire también gasta: es un golpe que se ve
	end,

	SelfBuff = function(player, state, _root, def)
		local duration = def.Duration :: number
		state.buffs[def.Id] = {
			untilTime = os.clock() + duration,
			damage = def.DamageBonus or 0,
			crit = def.CritBonus or 0,
			healShare = def.HealShare or 0,
			haste = def.BasicHaste or 0,
			pet = def.PetBonus or 0,
		}
		addResource(player, def.EnergyGain or 0)
		-- Tiro certero: el cliente acelera su ataque básico con el mismo bono.
		if def.BasicHaste then
			player:SetAttribute("Haste", def.BasicHaste)
			player:SetAttribute("HasteUntil", workspace:GetServerTimeNow() + duration)
		end
		-- Furia salvaje y Ofrenda: los compañeros brillan mientras dura.
		if def.PetBonus then
			for kind, pet in Pets.All(player) do
				CueService.BroadcastAll(player, if kind == "Beast" then "BeastEmpower" else "DemonEmpower", pet)
			end
		end
		-- Masacre: las activas no tienen espera mientras dura (el cliente lo lee
		-- del atributo para dejarlas usar).
		if def.NoCooldowns then
			state.noCooldownUntil = os.clock() + duration
			state.readyAt = {}
			player:SetAttribute("NoCooldownsUntil", workspace:GetServerTimeNow() + duration)
		end
		return true
	end,

	Charge = function(player, state, root, def, target)
		-- El cliente elige el objetivo y se mueve; el servidor revisa que fuera válido.
		if typeof(target) ~= "Instance" or not Targeting.IsAlive(target) then
			return false
		end
		local enemy = target :: Model
		local dist =
			Targeting.Distance(enemy, root.CFrame, (def.Range :: number) + TARGET_RANGE_TOLERANCE, ANY_DIRECTION)
		if not dist then
			return false
		end
		-- El golpe llega cuando termina el recorrido.
		local travel = math.max(0, dist - Targeting.Radius(enemy) - CHARGE_STOP_DISTANCE)
		task.delay(travel / (def.Speed :: number), function()
			if not Targeting.IsAlive(enemy) then
				return
			end
			-- Salto heroico: al caer golpea a todos alrededor del objetivo.
			if def.Radius then
				for _, other in Targeting.InRadius(enemy:GetPivot().Position, def.Radius) do
					hit(player, state, other, def.Damage :: number, def.Impact, def.Id)
				end
			else
				hit(player, state, enemy, def.Damage :: number, def.Impact, def.Id)
			end
		end)
		return true, enemy
	end,

	Strike = function(player, state, root, def, target)
		local enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return false
		end
		local primary = enemy
		task.delay((def.Delay or 0) + travelTime(root, primary, def.Speed), function()
			if not Targeting.IsAlive(primary) then
				return
			end
			local position = primary:GetPivot().Position
			-- La quemadura va antes del golpe para que un crítico (Ignición) la alargue.
			applyDot(player, state, primary, def)
			if (def.Damage or 0) > 0 then
				-- Ejecutar: pega más a enemigos con poca vida.
				local damage = def.Damage :: number
				if def.ExecuteBelow and healthFraction(primary) < def.ExecuteBelow then
					damage *= 1 + (def.ExecuteBonus or 0)
				end
				local dealt = hit(player, state, primary, damage, def.Impact, def.Id)
				if dealt > 0 then
					afterStrike(player, state, def, primary, dealt)
				end
				local character = player.Character
				if def.Drain and dealt > 0 and character then
					-- Sed insaciable: con poca vida, Sed de sangre cura más.
					local drain = def.Drain
					local insatiable = PassiveData.Passives.Insatiable
					if def.Id == "Bloodthirst" and ownHealthFraction(player) < (insatiable.Threshold :: number) then
						drain *= 1 + passive(player, "Insatiable", "DrainBonus")
					end
					activeHeal(player, character, dealt * drain)
				end
			end
			control(player, primary, def)
			if def.SplashDamage and def.Radius then
				for _, other in Targeting.InRadius(position, def.Radius) do
					if other ~= primary then
						hit(player, state, other, def.SplashDamage, def.Impact)
						control(player, other, def)
					end
				end
			end
			local ground = def.Ground
			if ground then
				CueService.BroadcastAll(player, ground.Cue, primary)
				for _ = 1, ground.Ticks do
					task.wait(ground.Interval)
					for _, other in Targeting.InRadius(position, ground.Radius) do
						-- Daño propio del suelo; además lo deja ardiendo un pulso (Pirómano).
						burn(player, state, other, 0, 1, ground.Interval)
						fireTick(player, state, other, ground.Damage)
					end
				end
			end
		end)
		return true, enemy
	end,

	Line = function(player, state, root, def)
		local origin = root.CFrame
		for _, entry in Targeting.InLine(origin, def.Range :: number, def.Width :: number) do
			task.delay((def.Delay or 0) + entry.along / (def.Speed :: number), function()
				if Targeting.IsAlive(entry.enemy) then
					hit(player, state, entry.enemy, def.Damage :: number, def.Impact, def.Id)
				end
			end)
		end
		return true
	end,

	Area = function(player, state, root, def, target)
		local center: Vector3
		local enemy: Model? = nil
		if def.AtSelf then
			center = root.Position
		else
			enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
			if not enemy then
				return false
			end
			center = enemy:GetPivot().Position
		end
		local ticks = def.Ticks or 1
		-- Suelo bendito: recuerda dónde está la Consagración mientras dura.
		if def.Id == "Consecration" then
			state.consecration = {
				center = center,
				radius = def.Radius :: number,
				untilTime = os.clock() + (def.Delay or 0) + ticks * (def.Interval or 0),
			}
		end
		-- Canalizado: cada pulso sale solo si sigue canalizando el mismo hechizo.
		local channel = if def.Channel then state.channel else nil
		for i = 0, ticks - 1 do
			task.delay((def.Delay or 0) + i * (def.Interval or 0), function()
				if def.Channel and not channeling(player, state, channel) then
					return
				end
				local dealt = 0
				for _, other in Targeting.InRadius(center, def.Radius :: number) do
					if def.Pull then
						pull(other, center, def.Pull)
					end
					dealt += hit(player, state, other, def.Damage :: number, def.Impact, def.Id)
					control(player, other, def)
					applyDot(player, state, other, def)
				end
				-- Fuego demoníaco: la Explosión de sombra hace atacar a los demonios.
				if i == 0 and def.Id == "ShadowBlast" and enemy then
					demonfire(player, state, enemy)
				end
				-- Tormenta divina: cura una parte del daño hecho.
				local character = player.Character
				if def.Drain and dealt > 0 and character then
					activeHeal(player, character, dealt * def.Drain)
				end
				if def.Channel and i == ticks - 1 and state.channel == channel then
					state.channel = nil
				end
				if i == 0 and def.Heal then
					healAround(player, root, def.Heal, def.HealRadius or def.Radius :: number)
				end
			end)
		end
		return true, enemy
	end,

	-- Con Single cura solo al aliado elegido en el marco de grupo, o al más herido (Luz sagrada, Imposición de
	-- manos, Palabra sagrada) y, con Absorb, le deja además un escudo. Con
	-- Ticks cura en el tiempo (Renovar). El aliado se elige al usarla, para
	-- que el efecto se dibuje sobre él.
	Heal = function(player, _state, root, def, target)
		local ally = if def.Single then chosenAlly(player, root.Position, def.Radius or 0, target) else nil
		if def.Single and not ally then
			return false
		end
		task.delay(def.Delay or 0, function()
			if not root.Parent then
				return
			end
			if not ally then
				local healed = healAround(player, root, def.Heal :: number, def.Radius or 0)
				-- Plegaria: la Curación puede dejar Renovar en quienes cura.
				if def.Id == "Heal" and math.random() < passive(player, "Prayer", "Chance") then
					for _, character in healed do
						renew(player, character)
					end
				end
				return
			end
			if def.Ticks then
				healOverTime(player, ally, def.Heal :: number, def.Ticks, def.Interval :: number)
			else
				healFraction(player, ally, def.Heal :: number)
			end
			if def.Absorb then
				grantShield(ally, def.Absorb, LAY_ON_HANDS_SHIELD)
			end
			-- Sabiduría: la Luz sagrada devuelve Energía.
			if def.Id == "HolyLight" then
				addResource(player, passive(player, "Wisdom", "Energy"))
			end
		end)
		return true, ally
	end,

	-- Barrera de maná: escudo propio. Con Single (Escudo de luz), al aliado
	-- elegido o al más herido, con Gracia (absorbe más) y Tiempo prestado (más daño unos segundos).
	Shield = function(player, state, root, def, target)
		local character = root.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not character:IsA("Model") or not humanoid then
			return false
		end
		if not def.Single then
			character:SetAttribute("Shield", math.floor(humanoid.MaxHealth * (def.Absorb :: number) + 0.5))
			character:SetAttribute("ShieldUntil", workspace:GetServerTimeNow() + (def.Duration :: number))
			return true
		end
		local ally = chosenAlly(player, root.Position, def.Radius or 0, target)
		if not ally then
			return false
		end
		local absorb = (def.Absorb :: number) * (1 + passive(player, "Grace", "AbsorbBonus"))
		grantShield(ally, absorb, def.Duration :: number)
		local bonus = passive(player, "BorrowedTime", "DamageBonus")
		if bonus > 0 then
			local duration = PassiveData.Passives.BorrowedTime.Duration :: number
			state.buffs.BorrowedTime = damageBuff(os.clock() + duration, bonus)
		end
		return true, ally
	end,

	Wall = function(player, state, root, def)
		local look = (root.CFrame.LookVector * FLAT).Unit
		local side = look:Cross(Vector3.yAxis)
		local center = root.Position + look * (def.Forward :: number)
		local halfLength = (def.Length :: number) / 2
		local interval = def.Interval :: number
		task.spawn(function()
			for _ = 1, math.floor((def.Duration :: number) / interval) do
				for _, enemy in Targeting.InRadius(center, halfLength + (def.Width :: number)) do
					local offset = (enemy:GetPivot().Position - center) * FLAT
					local radius = Targeting.Radius(enemy)
					if
						math.abs(offset:Dot(side)) <= halfLength + radius
						and math.abs(offset:Dot(look)) <= (def.Width :: number) + radius
					then
						-- Queda ardiendo un momento después de salir (Pirómano).
						burn(player, state, enemy, 0, WALL_BURN_TICKS, interval)
						hit(player, state, enemy, def.Damage :: number, def.Impact, def.Id)
					end
				end
				task.wait(interval)
			end
		end)
		return true
	end,

	Transform = function(_player, state, root, def)
		local duration = def.Duration :: number
		state.transformUntil = os.clock() + duration
		state.transformBonus = def.DamageBonus or 0
		state.transformDrain = def.Drain or 0
		state.revive = def.Revive
		-- Avatar de guerra: el personaje crece mientras dura y después vuelve a su tamaño.
		local character = root.Parent
		if def.Scale and character and character:IsA("Model") and not character:GetAttribute("Transformed") then
			local original = character:GetScale()
			character:SetAttribute("Transformed", true)
			character:ScaleTo(original * def.Scale)
			task.delay(duration, function()
				if character.Parent then
					character:ScaleTo(original)
					character:SetAttribute("Transformed", nil)
				end
			end)
		end
		return true
	end,

	-- Provocar: el objetivo (y en el rango 5, los enemigos cerca de él) pasa a
	-- atacar al jugador. No sirve con lo que no es un mob (muñecos de práctica).
	Taunt = function(player, _state, root, def, target)
		local enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return false
		end
		local taunted = MobService.Taunt(enemy, player)
		if def.Radius then
			for _, other in Targeting.InRadius(enemy:GetPivot().Position, def.Radius) do
				if other ~= enemy and MobService.Taunt(other, player) then
					taunted = true
				end
			end
		end
		return taunted, enemy
	end,

	-- Muro de escudo y Bastión: menos daño recibido mientras dura; con Radius
	-- también para los aliados cercanos.
	Guard = function(player, _state, root, def)
		local untilTime = os.clock() + (def.Duration :: number)
		-- Sin Immune nunca llega al 100% (el rango sube la reducción).
		local reduction = if def.Immune then 1 else math.clamp(def.Reduction :: number, 0, 0.9)
		for _, other in Players:GetPlayers() do
			local character = other.Character
			local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
			if not character or not otherRoot or not otherRoot:IsA("BasePart") then
				continue
			end
			if other == player or (def.Radius and (otherRoot.Position - root.Position).Magnitude <= def.Radius) then
				local list = guards[character] or {}
				list[def.Id] = { untilTime = untilTime, reduction = reduction }
				guards[character] = list
				-- Para que el cliente lo dibuje (StatusController).
				local shown = character:GetAttribute("GuardUntil")
				local guardEnd = workspace:GetServerTimeNow() + (def.Duration :: number)
				character:SetAttribute("GuardUntil", math.max(guardEnd, if typeof(shown) == "number" then shown else 0))
			end
		end
		-- Defensor divino: provoca a todos los enemigos alrededor.
		if def.TauntRadius then
			for _, enemy in Targeting.InRadius(root.Position, def.TauntRadius) do
				MobService.Taunt(enemy, player)
			end
		end
		-- Muro inquebrantable: el Muro de escudo además cura.
		local heal = if def.Id == "ShieldWall" then passive(player, "Unbreakable", "Heal") else 0
		local character = root.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if heal > 0 and character and humanoid then
			DamageService.Heal(character :: Model, math.floor(humanoid.MaxHealth * heal + 0.5), player)
		end
		return true
	end,

	-- Misiles arcanos: un proyectil al objetivo en cada pulso mientras canaliza.
	Barrage = function(player, state, root, def, target)
		local enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return false
		end
		local primary = enemy
		-- Sin Channel (Ráfaga) las flechas salen aunque se mueva o use otra cosa.
		local channel = if def.Channel then state.channel else nil
		local interval = def.Interval :: number
		local ticks = def.Ticks :: number
		for i = 0, ticks - 1 do
			task.delay((def.Delay or 0) + i * interval, function()
				if def.Channel and not channeling(player, state, channel) then
					return
				end
				if not Targeting.IsAlive(primary) then
					return
				end
				local character = player.Character
				local from = character and character:FindFirstChild("HumanoidRootPart")
				if not from or not from:IsA("BasePart") then
					return
				end
				if def.PulseCue then
					CueService.BroadcastAll(player, def.PulseCue, primary)
				end
				task.delay(travelTime(from, primary, def.Speed), function()
					if not Targeting.IsAlive(primary) then
						return
					end
					-- Agonía: Tortura mental renueva el Dolor sombrío (antes del
					-- golpe, para que Desesperación cuente en él).
					if def.Id == "MindFlay" and Pains.IsPained(primary, player) then
						if math.random() < passive(player, "Agony", "Chance") then
							renewPain(player, state, primary)
						end
					end
					local dealt = hit(player, state, primary, def.Damage :: number, def.Impact, def.Id)
					control(player, primary, def)
					-- Penitencia: cada rayo cura al aliado más herido.
					shareHeal(player, dealt, def.HealShare or 0, true)
				end)
				if def.Channel and i == ticks - 1 and state.channel == channel then
					state.channel = nil
				end
			end)
		end
		return true, enemy
	end,

	-- Llamar bestia e invocar demonios: crea al compañero al lado del jugador
	-- o lo trae de vuelta (el Demonio colosal se va a los Duration s).
	Summon = function(player, _state, _root, def)
		local pet = Pets.Summon(player, (def.Pet or "Beast") :: Pets.Kind, def.Duration)
		return pet ~= nil, pet
	end,

	-- Orden de ataque: la bestia salta al objetivo y lo golpea (con el bono de
	-- la bestia); en el rango 5 golpea también a los de alrededor.
	Command = function(player, state, root, def, target)
		if not Pets.Get(player, "Beast") then
			return false
		end
		local enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return false
		end
		local primary = enemy
		Pets.Leap(player, primary, "Beast")
		task.delay(def.Delay or 0, function()
			if not Targeting.IsAlive(primary) then
				return
			end
			local multiplier = petMultiplier(player, state, "Beast")
			local position = primary:GetPivot().Position
			hit(player, state, primary, (def.Damage :: number) * multiplier, def.Impact, def.Id)
			if def.SplashDamage and def.Radius then
				for _, other in Targeting.InRadius(position, def.Radius) do
					if other ~= primary then
						hit(player, state, other, def.SplashDamage * multiplier, def.Impact, def.Id)
					end
				end
			end
		end)
		return true, primary
	end,

	-- Trampa de hielo: cae a los pies del objetivo, se arma y estalla cuando un
	-- enemigo la pisa (contra uno quieto, al armarse). Se ve con una pieza en
	-- el suelo que pone el servidor; una nueva reemplaza a la anterior.
	Trap = function(player, state, root, def, target)
		local enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return false
		end
		local center = enemy:GetPivot().Position
		local token = {}
		state.trap = token
		local marker = Instance.new("Part")
		marker.Name = `Trap_{player.UserId}`
		marker.Shape = Enum.PartType.Cylinder
		marker.Size = Vector3.new(0.25, (def.TriggerRadius :: number) * 2, (def.TriggerRadius :: number) * 2)
		marker.Anchored = true
		marker.CanCollide = false
		marker.CanTouch = false
		marker.CanQuery = false
		marker.Material = Enum.Material.Neon
		marker.Color = Color3.fromRGB(160, 225, 255)
		marker.Transparency = 0.55
		task.delay(travelTime(root, enemy, TRAP_THROW_SPEED), function()
			-- El suelo bajo el objetivo, sin contar personajes, enemigos ni bestias.
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
			local skip: { Instance } = { enemy }
			for _, other in Players:GetPlayers() do
				if other.Character then
					table.insert(skip, other.Character)
				end
			end
			local pets = workspace:FindFirstChild("Pets")
			if pets then
				table.insert(skip, pets)
			end
			params.FilterDescendantsInstances = skip
			local ground = workspace:Raycast(center + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), params)
			local y = if ground then ground.Position.Y else center.Y - 3
			marker.CFrame = CFrame.new(center.X, y + 0.15, center.Z) * CFrame.Angles(0, 0, math.rad(90))
			marker.Parent = workspace
		end)
		task.spawn(function()
			task.wait((def.Delay or 0) + travelTime(root, enemy, TRAP_THROW_SPEED))
			local deadline = os.clock() + (def.Duration :: number)
			while os.clock() < deadline and state.trap == token do
				local stepped = Targeting.InRadius(center, def.TriggerRadius :: number)
				if #stepped > 0 then
					CueService.BroadcastAll(player, "FrostTrapBurst", stepped[1])
					for _, other in Targeting.InRadius(center, def.Radius :: number) do
						hit(player, state, other, def.Damage :: number, def.Impact, def.Id)
						control(player, other, def)
					end
					break
				end
				task.wait(TRAP_CHECK_INTERVAL)
			end
			if state.trap == token then
				state.trap = nil
			end
			marker:Destroy()
		end)
		return true, enemy
	end,

	-- Movimientos: el cliente mueve al personaje (como al esquivar) para que
	-- responda al instante; aquí se cobra y empieza la espera.
	-- Desplazamiento: el Parpadeo deja un escudo.
	Blink = function(player, _state, root)
		local character = root.Parent
		if character and character:IsA("Model") then
			local duration = PassiveData.Passives.Displacement.Duration :: number
			grantShield(character, passive(player, "Displacement", "Absorb"), duration)
		end
		return true
	end,

	-- Disparo en retirada: la Retirada puede dejar sin carga el próximo Disparo apuntado.
	Leap = function(player, state)
		if math.random() < passive(player, "ParthianShot", "Chance") then
			setInstantNext(player, state, "AimedShot")
		end
		return true
	end,
}

-- Revisa que el jugador pueda usar la activa ahora: está en su barra, está vivo, terminó las esperas y tiene recurso o barra llena.
local function checkReady(player: Player, abilityId: string): (ActiveDef?, PlayerState?, BasePart?, boolean)
	local def = AbilityData.Actives[abilityId]
	-- Tiene que estar en su barra: de su clase o especialización y desbloqueada.
	local slot = Loadout.PlayerSlotOf(player, abilityId)
	if not def or not slot or not Loadout.GearAllows(player, def) then
		return nil, nil, nil, false
	end
	-- La definitiva se paga con la barra llena en vez de recurso.
	local isUltimate = slot == "Ultimate"
	local root = getAliveRoot(player)
	if not root then
		return nil, nil, nil, false
	end

	local state = getState(player)
	local now = os.clock()
	if now < state.globalReadyAt - TIMING_TOLERANCE then
		return nil, nil, nil, false
	end
	-- Masacre: sin esperas propias mientras dura (la global sigue).
	if now >= state.noCooldownUntil and now < (state.readyAt[abilityId] or 0) - TIMING_TOLERANCE then
		return nil, nil, nil, false
	end
	if isUltimate then
		if not UltimateService.IsFull(player) then
			return nil, nil, nil, false
		end
	elseif getResource(player) < costOf(state, def) then
		return nil, nil, nil, false
	end
	return def, state, root, isUltimate
end

local function startCast(player: Player, abilityId: string, target: unknown)
	local def, state, root = checkReady(player, abilityId)
	if not def or not state or not root or not def.CastTime then
		return
	end
	local enemy: Model? = nil
	if AbilityData.NeedsTarget(def) then
		enemy = resolveTarget(root, def.Range :: number, def.ArcDot or 0.5, target)
		if not enemy then
			return
		end
	end
	local cast: Cast = { abilityId = abilityId, startedAt = os.clock(), serverStart = workspace:GetServerTimeNow() }
	state.cast = cast
	keepSpot(abilityId, cast, root)
	if def.CastCue then
		CueService.Broadcast(player, def.CastCue, enemy)
	end
end

local function cancelCast(player: Player)
	local state = states[player]
	if state and (state.cast or state.channel) then
		state.cast = nil
		state.channel = nil
		CueService.Broadcast(player, "CastCancel")
	end
end

local function useActive(player: Player, abilityId: string, target: unknown)
	local def, state, root, isUltimate = checkReady(player, abilityId)
	if not def or not state or not root then
		return
	end
	local ranked = Loadout.WithRank(def, Loadout.PlayerRank(player, abilityId))
	-- Infusión de luz: esta vez sale sin carga.
	local instant = ranked.CastTime ~= nil and state.instantNext == abilityId
	if ranked.CastTime and not instant then
		-- Solo vale si cargó todo el tiempo, sin esquivar, este mismo hechizo.
		local cast = state.cast
		state.cast = nil
		if not cast or cast.abilityId ~= abilityId then
			return
		end
		if os.clock() - cast.startedAt < Gear.Hasted(ranked.CastTime :: number, hasteOf(player)) - CAST_TOLERANCE then
			return
		end
		if dodgedSince(player, cast.serverStart) or leftSpot(cast, root) then
			return
		end
	end

	-- Otra activa corta el canalizado en curso; uno nuevo empieza aquí.
	state.channel = nil
	if def.Channel then
		local channel: Channel = { abilityId = abilityId, serverStart = workspace:GetServerTimeNow() }
		state.channel = channel
		keepSpot(abilityId, channel, root)
		-- Celeridad: los mismos pulsos, más seguidos.
		ranked = table.clone(ranked)
		ranked.Delay = Gear.Hasted(ranked.Delay or 0, hasteOf(player))
		ranked.Interval = Gear.Hasted(ranked.Interval :: number, hasteOf(player))
	end
	-- Cargas arcanas: lo que las suma o las gasta pega más con cada una.
	local charges = arcaneCharges(state)
	local cost = costOf(state, def)
	if (def.ChargeGain or def.ChargeConsume) and charges > 0 and ranked.Damage then
		ranked = table.clone(ranked)
		ranked.Damage = (ranked.Damage :: number) * (1 + AbilityData.ArcaneCharges.Damage * charges)
	end
	state.weapon.armed[abilityId] = true
	local used, cueTarget = activeHandlers[def.Kind](player, state, root, ranked, target)
	if not used then
		state.weapon.armed[abilityId] = nil
		state.channel = nil
		return
	end
	if isUltimate then
		UltimateService.Consume(player)
	else
		addResource(player, -cost)
		if cost > 0 and state.weapon.discount > 0 then
			setDiscount(player, state, 0)
		end
		local effect = weaponEffect(player)
		if effect and effect.Discount and math.random() < (effect.Chance :: number) then
			setDiscount(player, state, effect.Discount)
			showWeaponEffect(player)
		end
	end
	for _, listener in activeListeners do
		task.spawn(listener, player, abilityId, isUltimate)
	end
	if state.freeNext == abilityId then
		setFreeNext(player, state, nil)
	end
	if instant then
		setInstantNext(player, state, nil)
	end
	if def.ChargeGain then
		setArcaneCharges(player, state, math.min(charges + def.ChargeGain, AbilityData.ArcaneCharges.Max))
		-- Claridad: puede dejar gratis los próximos Misiles.
		if math.random() < passive(player, "Clearcasting", "Chance") then
			setClearcast(player, state, true)
		end
	elseif def.ChargeConsume then
		setArcaneCharges(player, state, 0)
		if state.clearcast then
			setClearcast(player, state, false)
		end
		-- Maestría arcana: devuelve maná por cada carga gastada.
		local maxResource = player:GetAttribute("MaxResource")
		if charges > 0 and typeof(maxResource) == "number" then
			addResource(player, maxResource * passive(player, "ArcaneMastery", "ManaPerCharge") * charges)
		end
	end
	local now = os.clock()
	state.readyAt[abilityId] = if now < state.noCooldownUntil
		then now
		else now + Gear.Hasted(def.Cooldown, hasteOf(player))
	state.globalReadyAt = now + AbilityData.GlobalCooldown
	CueService.Broadcast(player, def.Cue, cueTarget)
end

-- El Maná se recupera solo; la Energía no. De paso se olvidan las reducciones
-- de daño vencidas o de personajes que ya no están.
local function regenLoop()
	while true do
		task.wait(REGEN_INTERVAL)
		local now = os.clock()
		for character, list in guards do
			for id, guard in list do
				if now >= guard.untilTime then
					list[id] = nil
				end
			end
			if not character.Parent or next(list) == nil then
				guards[character] = nil
			end
		end
		for _, player in Players:GetPlayers() do
			local class = getClass(player)
			if class and class.ResourceRegen > 0 then
				addResource(player, class.MaxResource * class.ResourceRegen * REGEN_INTERVAL)
			end
		end
	end
end

-- Avisa cada activa que el jugador usó de verdad (pasó la validación), con
-- su Id y si fue la definitiva.
function CombatService.OnActiveUsed(listener: (player: Player, abilityId: string, isUltimate: boolean) -> ())
	table.insert(activeListeners, listener)
end

function CombatService:Start()
	local function onPlayer(player: Player)
		setClass(player, DEFAULT_CLASS)
		player:GetAttributeChangedSignal("StatMain"):Connect(function()
			refreshMaxResource(player)
		end)
		-- Cambiar de arma empieza su efecto de cero.
		player:GetAttributeChangedSignal("WeaponEffect"):Connect(function()
			local state = getState(player)
			state.weapon = WeaponEffects.new()
			setDiscount(player, state, 0)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	-- Al cargar sus datos, vuelve con la última clase que eligió.
	DataService.OnLoaded(function(player, data)
		if player:GetAttribute("Class") ~= data.Class then
			setClass(player, data.Class)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	-- Piel de brasas y Armadura de escarcha: quien golpea cuerpo a cuerpo al
	-- jugador se quema o se ralentiza.
	DamageService.OnMeleeHit(function(character, attacker)
		local player = Players:GetPlayerFromCharacter(character)
		if not player or not Targeting.IsAlive(attacker) then
			return
		end
		local damage = passive(player, "EmberSkin", "BurnDamage")
		local def = PassiveData.Passives.EmberSkin
		if damage > 0 then
			burn(player, getState(player), attacker, damage, def.Ticks :: number, def.Interval :: number)
		end
		-- Armadura de escarcha: lo deja más lento.
		local slow = passive(player, "FrostArmor", "Slow")
		if slow > 0 then
			Status.Slow(attacker, slow, PassiveData.Passives.FrostArmor.Duration :: number)
		end
	end)

	-- Daño recibido: Muro de escudo, Bastión, Aura de devoción y Defensor
	-- divino, Piel de hierro, Suelo bendito, Fe inquebrantable y Bloqueo (con
	-- Revancha, que da Energía al bloquear).
	DamageService.AddIncomingModifier(function(character, amount)
		local now = os.clock()
		for _, guard in guards[character] or {} do
			if now < guard.untilTime then
				amount *= 1 - guard.reduction
			end
		end
		local player = Players:GetPlayerFromCharacter(character)
		if not player then
			return amount
		end
		amount *= 1 - passive(player, "IronSkin", "Reduction")
		-- Lealtad: menos daño con la bestia cerca.
		local loyalty = passive(player, "Loyalty", "Reduction")
		local root0 = character:FindFirstChild("HumanoidRootPart")
		if loyalty > 0 and root0 and root0:IsA("BasePart") then
			local distance = Pets.DistanceTo(player, root0.Position, "Beast")
			if distance and distance <= (PassiveData.Passives.Loyalty.Distance :: number) then
				amount *= 1 - loyalty
			end
		end
		-- Guardia demoníaca: menos daño con el guardián cerca.
		local ward = passive(player, "DemonicWard", "Reduction")
		if ward > 0 and root0 and root0:IsA("BasePart") then
			local distance = Pets.DistanceTo(player, root0.Position, "Guardian")
			if distance and distance <= (PassiveData.Passives.DemonicWard.Distance :: number) then
				amount *= 1 - ward
			end
		end
		-- Suelo bendito: menos daño dentro de su Consagración.
		local state = states[player]
		local ground = state and state.consecration
		local root = character:FindFirstChild("HumanoidRootPart")
		if ground and now < ground.untilTime and root and root:IsA("BasePart") then
			if ((root.Position - ground.center) * FLAT).Magnitude <= ground.radius then
				amount *= 1 - passive(player, "HallowedGround", "Reduction")
			end
		end
		-- Fe inquebrantable: menos daño con poca vida.
		local faith = PassiveData.Passives.UnwaveringFaith
		if ownHealthFraction(player) < (faith.Threshold :: number) then
			amount *= 1 - passive(player, "UnwaveringFaith", "Reduction")
		end
		if math.random() < passive(player, "Block", "Chance") then
			amount *= 1 - PassiveData.BlockReduction
			local energy = passive(player, "Revenge", "Energy")
			if energy > 0 then
				addResource(player, energy)
			end
		end
		return amount
	end)

	-- Fénix: un golpe mortal durante la transformación lo revive, una vez por combate.
	DamageService.AddLethalGuard(function(character)
		local player = Players:GetPlayerFromCharacter(character)
		local state = player and states[player]
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not player or not state or not state.revive or not humanoid then
			return false
		end
		if os.clock() >= state.transformUntil then
			return false
		end
		local combatStart = player:GetAttribute("CombatStart")
		if state.revivedAt and typeof(combatStart) == "number" and state.revivedAt >= combatStart then
			return false -- ya revivió en este combate
		end
		state.revivedAt = workspace:GetServerTimeNow()
		humanoid.Health = humanoid.MaxHealth * state.revive
		CueService.BroadcastAll(player, "PhoenixRebirth")
		return true
	end)

	-- Compañeros (bestia del Ranger, demonios del Brujo): se quedan mientras el
	-- jugador vive y tiene en la barra la activa que los llama (el Demonio
	-- colosal, hasta que se le acaba el tiempo); atacan con las stats y pasivas
	-- del dueño.
	-- En la ciudad (salvo en la zona de práctica) se guardan.
	Pets.Start({
		keep = function(player, kind)
			if not combatAllowed(player) then
				return false
			end
			return kind == "Colossus" or Loadout.PlayerSlotOf(player, PET_ATTACKS[kind].Ability) ~= nil
		end,
		attack = function(player, enemy, kind)
			return petAttack(player, getState(player), enemy, kind)
		end,
	})

	Remotes.OnServerEvent("UseAbility", function(player: Player, abilityId: unknown, target: unknown)
		if typeof(abilityId) ~= "string" or not combatAllowed(player) then
			return
		end
		if abilityId == "BasicAttack" then
			basicAttack(player, target)
		else
			useActive(player, abilityId, target)
		end
	end)

	Remotes.OnServerEvent("StartCast", function(player: Player, abilityId: unknown, target: unknown)
		if typeof(abilityId) == "string" and combatAllowed(player) then
			startCast(player, abilityId, target)
		end
	end)

	Remotes.OnServerEvent("CancelCast", cancelCast)

	Remotes.OnServerEvent("SelectClass", function(player: Player, classId: unknown)
		if typeof(classId) == "string" and Classes[classId] and player:GetAttribute("Class") ~= classId then
			setClass(player, classId)
			DataService.SetClass(player, classId)
		end
	end)

	task.spawn(regenLoop)
end

return CombatService
