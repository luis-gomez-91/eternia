--!strict
-- IA de mobs y jefes (Fase 0), toda en el servidor:
--   Quieto: patrulla cerca de su sitio y busca jugadores a su distancia de detección.
--   Persigue: se acerca (o mantiene distancia, si es a distancia) y usa el primer
--     ataque listo de su lista. Al recibir daño también entra en pelea.
--   Ataca: se queda quieto, avisa con una zona roja en el suelo (remoto MobCue) y
--     al terminar el aviso aplica el daño en esa zona. Después queda quieto un rato.
--   Vuelve: si se aleja demasiado de su sitio o pierde a todos, vuelve corriendo,
--     inmune (atributo Evading), y recupera la vida al llegar.
--   Muere: desaparece y reaparece en su sitio a los `RespawnTime` segundos.
-- Los sitios salen de Data/World, cada uno con el nivel del mob: la vida, el
-- daño crecen con la curva de poder (Progression.PowerScale) y la XP con MobXp.
-- Los jefes además cambian de fase según su vida (Data/Mobs, Phases).
-- Auras (tótem del chamán, estandarte): curan a los mobs de su familia cerca
-- y, si tienen duración, desaparecen solas. Los élites (Colmillo Gris) llevan
-- el atributo Elite (barra de vida en el cliente) y avisan al aparecer
-- (MobService.OnSpawned); la primera muerte del día de cada jugador le da una
-- pieza Rara segura (perfil, Daily).
-- Amenaza: cada enemigo tiene su tabla (Mobs/Threat, reglas en Data/Threat). El
-- daño y las curaciones a quienes pelean con él suman amenaza, y persigue al
-- que más tiene; cambia de objetivo solo si otro lo supera por un margen.
-- Rangos (Data/MobRanks): un mob común puede reaparecer Raro; el Épico y el
-- Legendario los pone ZoneService con MobService.Promote.
-- Ver las fichas en docs/fichas/mobs y docs/fichas/jefes.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Items = require(ReplicatedStorage.Shared.Data.Items)
local Loadout = require(ReplicatedStorage.Shared.Loadout)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local MobLoot = require(ReplicatedStorage.Shared.Data.MobLoot)
local MobRanks = require(ReplicatedStorage.Shared.Data.MobRanks)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local World = require(ReplicatedStorage.Shared.Data.World)
local ThreatData = require(ReplicatedStorage.Shared.Data.Threat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Bodies = require(script.Parent.Parent.Mobs.Bodies)
local Status = require(script.Parent.Parent.Combat.Status)
local FightLog = require(script.Parent.Parent.Mobs.FightLog)
local RankAura = require(script.Parent.Parent.Mobs.RankAura)
local Threat = require(script.Parent.Parent.Mobs.Threat)
local ArenaService = require(script.Parent.ArenaService)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local HazardService = require(script.Parent.HazardService)
local InventoryService = require(script.Parent.InventoryService)
local PartyService = require(script.Parent.PartyService)
local ServerRole = require(script.Parent.Parent.ServerRole)

type MobDef = MobData.MobDef
type AttackDef = MobData.AttackDef

local TICK = 0.1
local FLAT = Vector3.new(1, 0, 1)
-- Diferencia de altura máxima para detectar o golpear a un jugador.
local MAX_HEIGHT_DIFF = 8
-- Medio ancho de un personaje: cuenta como golpeado si su borde toca la zona.
local PLAYER_RADIUS = 1.2
-- Se acerca hasta esta fracción del alcance de su ataque más corto.
local APPROACH = 0.8
-- Al volver: corre más rápido y, si en este tiempo no llegó, aparece en su sitio.
local RETURN_SPEED = 1.6
local RETURN_TIMEOUT = 10
local HOME_RADIUS = 2.5
-- Más abajo que esto de su sitio, el mob cayó bajo el suelo (el de una cueva es
-- una capa fina) y vuelve a aparecer en su sitio: el límite se mide en plano y no
-- lo notaba, y su sala no se limpiaba. Más que el alto de una meseta, para no
-- reiniciar al que baja de ella persiguiendo.
local FALL_DEPTH = 150
-- Un jugador más lejos que esto (más allá del límite del mob) deja de ser su objetivo.
local TARGET_LEASH_MARGIN = 10
-- Los que pelean de lejos (KeepDistance) no retroceden más allá de esta parte
-- de su límite: si no, un tank pegado los arrastra fuera de su sala y se reinician.
local KITE_LEASH = 0.4
-- Lo que queda el cuerpo antes de desaparecer.
local DEATH_LINGER = 1.2
local SUMMON_DISTANCE = 8
-- Un tótem o estandarte queda a esta distancia del objetivo del que lo pone.
local SUMMON_NEAR_TARGET = 6
-- Retraso medio del primer ataque al entrar en pelea (entre 0,5 y 1,5 veces esto).
local FIRST_ATTACK_DELAY = 0.8
-- Trabado: si quiere avanzar y en este tiempo se movió menos que esto, busca
-- una ruta con PathfindingService y la sigue un rato (solo cuando hace falta).
local STUCK_TIME = 0.8
local STUCK_DISTANCE = 1
local PATH_DURATION = 4
local WAYPOINT_REACHED = 2.5
local AGENT_HEIGHT = 5
-- Al ir hacia su sitio sin pelear (los del evento caminan hacia el molino):
-- más lejos que esto de su sitio, camina hacia él.
local HOME_DRIFT = 4
-- Empuje del Temblor: algo hacia arriba para que se note.
-- Difícil: segundos que una Raíz viva puede quedar sola antes de curarse entera.
local ROOT_HEAL_AFTER = 10
-- Difícil: segundos que un sacerdote puede sobrevivir al otro antes de que este se reviva.
local HEALER_REVIVE_AFTER = 10
local KNOCKBACK_LIFT = 0.35
local DAY = 24 * 60 * 60
-- Escudo que absorbe: burbuja dorada alrededor del mob.
-- Vínculo de ankh: cuánto dura y cuánto daño recibe de menos la sacerdotisa.
local LINK_SECONDS = 15
local LINK_HEAL = 0.05
local LINK_REDUCTION = 0.5
local SHIELD_COLOR = Color3.fromRGB(255, 215, 110)
-- Capullo de la Madre Araña: de qué tamaño envuelve al jugador.
local COCOON_SIZE = 6.5
-- Blast del escudo que se disuelve: a quién llega.
local BLAST_RANGE = 80
-- Golpe cuerpo a cuerpo (Melee): margen sobre el alcance del ataque cuando
-- sale el golpe, para que no falle por un paso de diferencia.
local MELEE_LEEWAY = 1.5
-- Hechizo con barra: segundos sin lanzar otro tras interrumpirlo (sin `Lockout`).
local CAST_LOCKOUT = 4
-- Jefes en difícil: cuánto varían las esperas de sus ataques (±15%) y la pausa
-- entre un ataque y el que encadena (`Combo`).
local HARD_JITTER = 0.15
local COMBO_GAP = 0.25
-- Al terminar la barra, el hechizo sale si el objetivo está a este múltiplo
-- del alcance o menos (y a la vista).
local CAST_RANGE_SLACK = 1.25
-- Espina que sigue al objetivo: a esta distancia le pega; se pierde a los
-- tantos segundos (si el objetivo se teletransporta lejos).
local HOMING_REACH = 1.5
local HOMING_LIFE = 4
type State = "Idle" | "Chase" | "Attack" | "Return" | "Dead"

-- Mobs de una mazmorra (DungeonService): vida y daño escalados por el grupo y
-- el modo. Con `Recipients`, su muerte da XP (× `Xp`), botín (`Loot` en vez
-- del suyo) y cuenta para los encargos a quienes devuelva; sin eso (los que
-- llama un jefe), nada.
export type Scaling = {
	Health: number,
	Damage: number,
	Hard: boolean?, -- modo difícil: mecánicas extra de los jefes
	Players: number?, -- tamaño del grupo (con 1, los ayudantes de fase salen en menos cantidad)
	Xp: number?,
	Loot: Items.LootTable?,
	Recipients: (() -> { [Player]: true })?,
}

type Mob = {
	def: MobDef,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	home: Vector3,
	rank: MobRanks.Rank?, -- con rango, `def` es su copia con los rasgos
	spawn: World.SpawnDef?, -- nil en los ayudantes que llama un jefe (no reaparecen)
	scaling: Scaling?, -- mobs de mazmorra (y los que llaman)
	level: number, -- el del sitio (o el base si no tiene); de él salen los tres de abajo
	maxHealth: number,
	damageScale: number, -- escala por nivel × DamageScale del mob
	-- Lo que deja en el suelo (charcos, cepos) va por esto: en difícil, un jefe
	-- pega con su HardDamage pero sus charcos siguen con el multiplicador del modo.
	groundFactor: number,
	xp: number,
	state: State,
	target: Player?,
	readyAt: { [string]: number },
	token: number, -- cambia al morir o volver: cancela el ataque en curso
	nextPatrol: number,
	returnStarted: number,
	phase: number,
	adds: { Mob },
	-- Escudo de fase (PhaseDef.Shield): las raíces que hay que romper; con la
	-- última, aturdido hasta `stunUntil` y con más daño recibido.
	shield: { roots: { Mob }, stun: number, vulnerable: number, firstDeath: number? }?,
	stunUntil: number?,
	attackers: { [Player]: true }, -- los que le hicieron daño: se llevan la XP al matarlo
	expiresAt: number?, -- auras con duración: desaparece a esta hora (os.clock)
	threat: Threat.Table,
	log: FightLog.Log?, -- jefes: registro de la pelea en curso
	-- Ruta para rodear obstáculos (nil si va derecho).
	path: { PathWaypoint }?,
	pathIndex: number,
	pathUntil: number,
	pathing: boolean, -- calculando una ruta
	lastCheckPos: Vector3,
	lastCheckAt: number,
	hard: boolean,
	players: number,
	-- Escudo que absorbe daño (atributos ShieldHP, ShieldMax y ShieldUntil para el cliente).
	absorb: { spec: MobData.ShieldDef, expires: number }?,
	bubble: BasePart?,
	-- Curación canalizada en curso: el daño que lleva y cuánto la corta.
	channel: { token: number, damage: number, limit: number, lockout: number }?,
	cast: { token: number, lockout: number }?, -- hechizo con barra en curso
	-- Actitud y pasivas (BESTIARIO.md): neutral solo en el mundo abierto.
	neutral: boolean,
	enraged: boolean, -- Furia encendida en esta pelea
	fled: boolean, -- ya huyó en esta pelea
	fleeUntil: number?, -- huyendo hasta esta hora (os.clock)
	-- Ayudantes que lo curan mientras viven (PhaseDef.Healers).
	healers: { def: MobData.HealersDef, slots: { { mob: Mob?, offset: Vector3 } }, firstDeath: number? }?,
	-- Vínculo de ankh: una momia unida a él que le da DamageReduction.
	link: { add: Mob, expires: number }?,
}

local MobService = {}

local mobs: { [Model]: Mob } = {}
local rng = Random.new()
-- Jugadores envenenados (pasiva Venom): uno por personaje, el último que pegó.
local venoms: { [Model]: { mob: Mob, dps: number, ends: number, nextTick: number } } = {}
type KillListener = (player: Player, mobId: string, subarea: string?, xp: number) -> ()
local killListeners: { KillListener } = {}
type SpawnListener = (model: Model, def: MobDef, spawn: World.SpawnDef?) -> ()
local spawnListeners: { SpawnListener } = {}
-- Resumen de la última pelea contra un jefe (herramienta BossTrial).
local lastSummary = ""
-- La prueba de jefe está puesta: el jefe de la arena no reaparece.
local trialActive = false
local folder: Folder
local cueRemote: RemoteEvent
local knockbackRemote: RemoteEvent

local function flatDistance(a: Vector3, b: Vector3): number
	return ((a - b) * FLAT).Magnitude
end

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function cue(mob: Mob, event: string, data: { [string]: any }?)
	cueRemote:FireAllClients(mob.model, event, data)
end

-- Barra de hechizo o de curación canalizada en la placa del mob (el cliente la
-- dibuja con estos atributos, también para quien llega a mitad). Sin
-- `attackId`, la quita.
local function showCast(mob: Mob, attackId: string?, duration: number?)
	local now = workspace:GetServerTimeNow()
	mob.model:SetAttribute("CastAttack", attackId)
	mob.model:SetAttribute("CastStart", if attackId then now else nil)
	mob.model:SetAttribute("CastEnd", if attackId and duration then now + duration else nil)
end

local function currentPhase(mob: Mob): MobData.PhaseDef?
	local phases = mob.def.Phases
	return if phases then phases[mob.phase] else nil
end

-- Jefe en difícil (PLAN.md, "Daño de los jefes"): las reglas de abajo solo valen ahí.
local function hardBoss(mob: Mob): boolean
	return mob.hard and mob.def.Boss == true
end

-- El ataque que usa de verdad: un jefe en difícil cambia los que tienen
-- `HardAs` (zonas con forma en vez de círculos o rectángulos).
local function actualId(mob: Mob, id: string): string
	local swap = MobData.Attacks[id].HardAs
	return if swap and hardBoss(mob) then swap else id
end

local function currentAttacks(mob: Mob): { string }
	local phase = currentPhase(mob)
	if not phase then
		return mob.def.Attacks
	end
	-- En difícil suma los ataques extra de la fase y cambia los que tienen `HardAs`.
	if mob.hard and (phase.HardAttacks or mob.def.Boss) then
		local list = table.clone(phase.Attacks)
		table.move(phase.HardAttacks or {}, 1, #(phase.HardAttacks or {}), #list + 1, list)
		for index, id in list do
			list[index] = actualId(mob, id)
		end
		return list
	end
	return phase.Attacks
end

local function setSpeed(mob: Mob, base: number)
	local phase = currentPhase(mob)
	-- Ralentizado o congelado (Combat/Status) se mueve más lento o nada.
	local status = Status.SpeedFactor(mob.model)
	local fury = if mob.enraged then 1 + MobData.PassiveRules.Enrage.Speed else 1
	mob.humanoid.WalkSpeed = base
		* (if phase and phase.SpeedMultiplier then phase.SpeedMultiplier else 1)
		* status
		* fury
end

local function stop(mob: Mob)
	mob.humanoid:MoveTo(mob.root.Position)
	-- Quieto a propósito: no cuenta como trabado al volver a moverse.
	mob.path = nil
	mob.lastCheckPos = mob.root.Position
	mob.lastCheckAt = os.clock()
end

local function computePath(mob: Mob, goal: Vector3)
	mob.pathing = true
	-- La ruta sirve si sigue en el mismo estado: persiguiendo, o volviendo a su
	-- sitio (los del evento caminan al molino en Idle y se trababan en un árbol).
	local state = mob.state
	task.spawn(function()
		-- Un jefe no salta: con su cadera alta subía a la cima de un muro de la
		-- sala (Krag) y quedaba fuera del alcance de todos.
		local path = PathfindingService:CreatePath({
			AgentRadius = mob.def.HitRadius,
			AgentHeight = AGENT_HEIGHT,
			AgentCanJump = not mob.def.Boss,
		})
		local ok = pcall(function()
			path:ComputeAsync(mob.root.Position, goal)
		end)
		mob.pathing = false
		if ok and path.Status == Enum.PathStatus.Success and mob.state == state then
			mob.path = path:GetWaypoints()
			mob.pathIndex = 2 -- el 1 es donde está
			mob.pathUntil = os.clock() + PATH_DURATION
		end
	end)
end

-- Camina hacia `goal`; si se traba, sigue una ruta que rodea el obstáculo.
local function moveToward(mob: Mob, goal: Vector3, now: number)
	local position = mob.root.Position
	local path = mob.path
	if path and now < mob.pathUntil then
		local waypoint = path[mob.pathIndex]
		if waypoint and flatDistance(position, waypoint.Position) <= WAYPOINT_REACHED then
			mob.pathIndex += 1
			waypoint = path[mob.pathIndex]
		end
		if waypoint then
			if waypoint.Action == Enum.PathWaypointAction.Jump then
				mob.humanoid.Jump = true
			end
			mob.humanoid:MoveTo(waypoint.Position)
			return
		end
	end
	mob.path = nil
	mob.humanoid:MoveTo(goal)
	if now - mob.lastCheckAt >= STUCK_TIME then
		local moved = flatDistance(position, mob.lastCheckPos)
		mob.lastCheckPos = position
		mob.lastCheckAt = now
		if moved < STUCK_DISTANCE and not mob.pathing then
			computePath(mob, goal)
		end
	end
end

local function face(mob: Mob, point: Vector3)
	local position = mob.root.Position
	local flat = Vector3.new(point.X, position.Y, point.Z)
	if (flat - position).Magnitude > 1e-3 then
		mob.root.CFrame = CFrame.lookAt(position, flat)
	end
end

-- Personajes vivos con su raíz, cerca de la altura de `origin`.
local function charactersNear(origin: Vector3): { { character: Model, root: BasePart } }
	local result = {}
	for _, player in Players:GetPlayers() do
		local root = aliveRoot(player)
		if root and math.abs(root.Position.Y - origin.Y) <= MAX_HEIGHT_DIFF then
			table.insert(result, { character = player.Character :: Model, root = root })
		end
	end
	return result
end

-- El jugador vivo más cerca del mob, dentro de su distancia de detección.
local function findTarget(mob: Mob): Player?
	-- Neutral: no busca a nadie; pelea solo con quien le pega (y su grupo).
	if mob.neutral then
		return nil
	end
	local best: Player? = nil
	local bestDistance = mob.def.AggroRange
	local position = mob.root.Position
	for _, player in Players:GetPlayers() do
		local root = aliveRoot(player)
		if root and math.abs(root.Position.Y - position.Y) <= MAX_HEIGHT_DIFF then
			local distance = flatDistance(root.Position, position)
			if distance <= bestDistance then
				best = player
				bestDistance = distance
			end
		end
	end
	return best
end

-- Multiplicador de amenaza del jugador (tanks: Data/Threat).
local function threatMultiplier(player: Player): number
	return Loadout.ThreatMultiplier(player)
end

local function hasPassive(mob: Mob, passive: MobData.MobPassive): boolean
	return table.find(mob.def.Passives or {}, passive) ~= nil
end

-- A quién persigue (o nil). El cliente lo ve en el atributo TargetId (UserId)
-- para el "objetivo del objetivo" del marco del objetivo.
local function setTarget(mob: Mob, player: Player?)
	mob.target = player
	mob.model:SetAttribute("TargetId", if player then player.UserId else nil)
end

local function aggro(mob: Mob, player: Player)
	if not Threat.Has(mob.threat, player) then
		Threat.Add(mob.threat, player, ThreatData.OnDetect)
	end
	if mob.state ~= "Idle" then
		return
	end
	mob.state = "Chase"
	setTarget(mob, player)
	-- La ruta hacia su sitio (Idle) no sirve para perseguir.
	mob.path = nil
	mob.model:SetAttribute("InCombat", true)
	if mob.def.Boss then
		mob.log = FightLog.new(os.clock())
	end
	-- Un respiro al azar antes del primer ataque, para que un grupo no pegue a la vez.
	local now = os.clock()
	for _, id in currentAttacks(mob) do
		local opening = MobData.Attacks[id].Opening or 0
		mob.readyAt[id] = math.max(mob.readyAt[id] or 0, now + opening + FIRST_ATTACK_DELAY * (0.5 + math.random()))
	end
	setSpeed(mob, mob.def.WalkSpeed)
	cue(mob, "Aggro")
	-- Los del mismo campamento se suman. Un neutral solo trae a los de su
	-- especie si tiene Manada; hostiles y neutrales no se mezclan.
	local pack = hasPassive(mob, "Pack")
	for _, other in mobs do
		if
			other ~= mob
			and other.state == "Idle"
			and not other.def.Boss
			and other.neutral == mob.neutral
			and (not mob.neutral or (pack and other.def.Id == mob.def.Id))
			and flatDistance(other.root.Position, mob.root.Position) <= mob.def.LinkRange
		then
			aggro(other, player)
		end
	end
end

-- Provocar (Warrior Guardián): el mob pasa a perseguir a `player` con más
-- amenaza que nadie (lo justo para que otro tenga que superarlo por el margen
-- de cambio). Devuelve true si es un mob que se puede provocar.
function MobService.Taunt(model: Model, player: Player): boolean
	local mob = mobs[model]
	if not mob or mob.state == "Dead" or mob.state == "Return" then
		return false
	end
	local top = 0
	for _, value in mob.threat.values do
		top = math.max(top, value)
	end
	local current = Threat.Get(mob.threat, player)
	Threat.Add(mob.threat, player, math.max(0, top * ThreatData.SwitchMargin - current) + ThreatData.OnDetect)
	aggro(mob, player)
	setTarget(mob, player)
	return true
end

-- Nombre, rama y recurso de un jugador para el resumen de la pelea.
local function describeMember(player: any): string
	local spec = player:GetAttribute("Spec") or player:GetAttribute("Class") or "?"
	local resource = player:GetAttribute("Resource")
	return `{player.Name} {spec} (recurso {if typeof(resource) == "number" then math.floor(resource) else "?"})`
end

-- Cierra el registro de la pelea de un jefe y lo anota en la consola.
local function finishLog(mob: Mob, result: string)
	local log = mob.log
	if not log then
		return
	end
	mob.log = nil
	lastSummary = `[Jefe] {mob.def.Id} {FightLog.Summary(log, os.clock(), result, describeMember)}`
	print(lastSummary)
end

local function despawn(mob: Mob)
	mob.state = "Dead"
	mob.token += 1
	HazardService.ClearGroup(mob.model)
	mobs[mob.model] = nil
	mob.model:Destroy()
end

local function clearAbsorb(mob: Mob)
	mob.absorb = nil
	mob.model:SetAttribute("ShieldHP", nil)
	mob.model:SetAttribute("ShieldMax", nil)
	mob.model:SetAttribute("ShieldUntil", nil)
	local bubble = mob.bubble
	if bubble then
		mob.bubble = nil
		bubble:Destroy()
	end
end

local function startReturn(mob: Mob)
	finishLog(mob, "reinicio")
	HazardService.ClearGroup(mob.model)
	mob.state = "Return"
	setTarget(mob, nil)
	Threat.Clear(mob.threat)
	mob.token += 1
	mob.returnStarted = os.clock()
	mob.model:SetAttribute("Evading", true)
	mob.model:SetAttribute("InCombat", false)
	mob.shield = nil
	mob.stunUntil = nil
	mob.channel = nil
	mob.fleeUntil = nil
	mob.fled = false
	mob.cast = nil
	showCast(mob, nil)
	if mob.enraged then
		mob.enraged = false
		mob.model:SetAttribute("Enraged", nil)
	end
	mob.healers = nil
	mob.link = nil
	clearAbsorb(mob)
	mob.model:SetAttribute("DamageReduction", nil)
	mob.model:SetAttribute("Shielded", nil)
	mob.model:SetAttribute("DamageTakenMult", nil)
	Status.Clear(mob.model)
	mob.root.Anchored = false
	mob.humanoid.AutoRotate = true
	if mob.def.Phases then
		mob.phase = 1
	end
	for _, add in mob.adds do
		if add.state ~= "Dead" then
			despawn(add)
		end
	end
	table.clear(mob.adds)
	setSpeed(mob, mob.def.WalkSpeed * RETURN_SPEED)
	mob.humanoid:MoveTo(mob.home)
end

-- Personajes cuyo borde toca un rectángulo que sale de `origin` hacia `direction`.
local function inRect(origin: Vector3, direction: Vector3, length: number, width: number): { Model }
	local hits = {}
	for _, entry in charactersNear(origin) do
		local offset = (entry.root.Position - origin) * FLAT
		local along = offset:Dot(direction)
		local side = (offset - direction * along).Magnitude
		if along >= -PLAYER_RADIUS and along <= length + PLAYER_RADIUS and side <= width / 2 + PLAYER_RADIUS then
			table.insert(hits, entry.character)
		end
	end
	return hits
end

local function inCircle(center: Vector3, radius: number): { Model }
	local hits = {}
	for _, entry in charactersNear(center) do
		if flatDistance(entry.root.Position, center) <= radius + PLAYER_RADIUS then
			table.insert(hits, entry.character)
		end
	end
	return hits
end

local spawnMob: (
	def: MobDef,
	position: Vector3,
	spawn: World.SpawnDef?,
	level: number?,
	scaling: Scaling?,
	rank: MobRanks.Rank?,
	traits: { MobRanks.Trait }?
) -> Mob

-- El jugador dueño de un personaje (para los avisos que van solo a él).
local function playerOf(character: Model): Player?
	return Players:GetPlayerFromCharacter(character)
end

-- Multiplicador de daño del modo de mazmorra: el del modo, o el del jefe en
-- difícil (`HardDamage`, PLAN.md "Daño de los jefes").
local function modeDamage(def: MobDef, scaling: Scaling?): number
	if not scaling then
		return 1
	end
	return if scaling.Hard and def.HardDamage then def.HardDamage else scaling.Damage
end

-- Daño del ataque del mob: según su nivel y su DamageScale, y menos si está
-- debilitado (Maldición de debilidad).
local function damageOf(mob: Mob, attack: AttackDef): number
	local boost = mob.model:GetAttribute("BoostAmount")
	local boostUntil = mob.model:GetAttribute("BoostUntil")
	local factor = if typeof(boost) == "number"
			and typeof(boostUntil) == "number"
			and boostUntil > os.clock()
		then 1 + boost
		else 1
	local fury = if mob.enraged then 1 + MobData.PassiveRules.Enrage.Damage else 1
	return attack.Damage * mob.damageScale * Status.DamageFactor(mob.model) * factor * fury
end

-- Nivel que cuenta para la diferencia de nivel (en las mazmorras no se aplica).
local function gapLevel(mob: Mob): number?
	return if mob.scaling then nil else mob.level
end

-- Daña a un jugador con la diferencia de nivel (no en mazmorras). `attacker`: el
-- mob, si pega cuerpo a cuerpo.
local function hurt(mob: Mob, character: Model, amount: number, impact: string?, attacker: Model?): number
	local player = playerOf(character)
	local level = gapLevel(mob)
	if player and level then
		amount *= Progression.DamageTakenScale(level, Progression.LevelOf(player))
	end
	return DamageService.DamagePlayer(character, amount, impact, attacker)
end

-- Segundos de aviso del ataque: en difícil, más cortos (Data/Mobs.HardWindUp).
local function windUpOf(mob: Mob, attack: AttackDef, windUp: number?): number
	if hardBoss(mob) then
		return MobData.HardWindUp(attack, windUp)
	end
	return windUp or attack.WindUp
end

-- Golpe de una zona que se esquiva. En difícil, con `HardPercent`, quita esa
-- fracción de la vida máxima de quien lo recibe: se compensa la armadura (el
-- equipo no lo cambia) y siguen valiendo las defensas (Muro de escudo...).
local function strike(mob: Mob, attack: AttackDef, character: Model, damage: number, attacker: Model?): number
	local percent = attack.HardPercent
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if percent and humanoid and hardBoss(mob) then
		local player = playerOf(character)
		local armor = player and player:GetAttribute("StatArmor")
		local kept = if typeof(armor) == "number" then math.max(0.05, 1 - armor) else 1
		damage = percent * humanoid.MaxHealth / kept
	end
	return hurt(mob, character, damage, attack.Impact, attacker)
end

-- Veneno (pasiva): el golpe básico deja daño en el tiempo; otro golpe lo renueva.
local function envenom(mob: Mob, attack: AttackDef, character: Model, damage: number)
	if attack.Cast or not hasPassive(mob, "Venom") then
		return
	end
	local rules = MobData.PassiveRules.Venom
	local now = os.clock()
	local current = venoms[character]
	venoms[character] = {
		mob = mob,
		dps = damage * rules.Fraction,
		ends = now + rules.Duration,
		-- Renovarlo no retrasa el próximo pulso.
		nextTick = if current then current.nextTick else now + 1,
	}
end

local function updateVenoms(now: number)
	for character, venom in venoms do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not humanoid or humanoid.Health <= 0 or now > venom.ends + TICK then
			venoms[character] = nil
		elseif now >= venom.nextTick then
			venom.nextTick += 1
			hurt(venom.mob, character, venom.dps, "Venom")
		end
	end
end

-- Estallido (pasiva): al morir deja un charco que avisa antes de hacer daño.
local function burst(mob: Mob)
	local rules = MobData.PassiveRules.Burst
	HazardService.Add({
		Kind = "Pool",
		Position = mob.root.Position,
		Radius = rules.Radius,
		Arm = rules.Warn,
		Life = rules.Life,
		Dps = rules.Dps * mob.damageScale,
		Impact = "Fire",
		Color = Color3.fromRGB(255, 120, 40),
		Level = gapLevel(mob),
	})
end

-- Proyectil recto: daña al primer jugador que cruza y se detiene. `damage` se
-- fija al disparar (el proyectil sigue aunque el mob muera).
local spawnHealer: (mob: Mob, healers: MobData.HealersDef, offset: Vector3) -> Mob
local cocoonPlayer: (character: Model, root: BasePart, health: number, duration: number) -> ()

local function flyBolt(mob: Mob, attack: AttackDef, data: { [string]: any }, damage: number)
	local scale = mob.damageScale
	local pull = attack.Pull
	local origin: Vector3 = data.Origin
	local direction: Vector3 = data.Direction
	local length: number = data.Length
	local halfWidth = (attack.Width or 2) / 2 + PLAYER_RADIUS
	local travelled = 0
	local struck: { [Model]: boolean } = {}
	local stopped = false
	while travelled < length and not stopped do
		local dt = RunService.Heartbeat:Wait()
		local previous = travelled
		travelled = math.min(length, travelled + (attack.Speed :: number) * dt)
		for _, entry in charactersNear(origin) do
			local offset = (entry.root.Position - origin) * FLAT
			local along = offset:Dot(direction)
			local side = (offset - direction * along).Magnitude
			if
				not struck[entry.character]
				and along >= previous - PLAYER_RADIUS
				and along <= travelled + PLAYER_RADIUS
				and side <= halfWidth
			then
				struck[entry.character] = true
				local dealt = strike(mob, attack, entry.character, damage)
				-- Capullo (Madre Araña): envuelve al que toca.
				if attack.Cocoon and dealt > 0 then
					cocoonPlayer(entry.character, entry.root, attack.Cocoon.Health * scale, attack.Cocoon.Duration)
				end
				-- Ralentiza (Espina negra): el cliente lee SlowUntil del personaje.
				local slow = attack.Slow
				if slow and dealt > 0 then
					Status.Slow(entry.character, slow.Amount, slow.Duration)
				end
				-- Arrastra hacia el mob (el Arpón): el personaje es del cliente.
				local player = playerOf(entry.character)
				if pull and dealt > 0 and player then
					local toward = (origin - entry.root.Position) * FLAT
					if toward.Magnitude > 1e-3 then
						knockbackRemote:FireClient(
							player,
							toward.Unit * pull + Vector3.new(0, pull * KNOCKBACK_LIFT, 0)
						)
					end
				end
				-- El virote pesado atraviesa; los demás se detienen en el primero.
				if not attack.Pierce then
					stopped = true
					break
				end
			end
		end
	end
	-- Nube que queda donde termina (el aguijón del Escorpión Rey).
	local cloud = attack.Cloud
	if cloud then
		HazardService.Add({
			Kind = "Pool",
			Position = origin + direction * travelled,
			Radius = cloud.Radius,
			Life = cloud.Life,
			Dps = cloud.Dps * scale,
			Impact = attack.Impact,
			Color = cloud.Color or Color3.fromRGB(150, 220, 60),
			Group = mob.model,
			Level = gapLevel(mob),
		})
	end
end

-- Espina que sigue al objetivo (al estilo WoW): le pega siempre que llegue;
-- solo se pierde si el objetivo muere, se va o se aleja demasiado tiempo.
local function flyHoming(mob: Mob, attack: AttackDef, origin: Vector3, character: Model, damage: number)
	local position = origin
	local started = os.clock()
	while os.clock() - started < HOMING_LIFE do
		local dt = RunService.Heartbeat:Wait()
		local root = character.Parent and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local offset = root.Position - position
		local step = (attack.Speed :: number) * dt
		if offset.Magnitude <= step + HOMING_REACH then
			local dealt = hurt(mob, character, damage, attack.Impact)
			local slow = attack.Slow
			if slow and dealt > 0 then
				Status.Slow(character, slow.Amount, slow.Duration)
			end
			if dealt > 0 then
				envenom(mob, attack, character, damage)
			end
			return
		end
		position += offset.Unit * step
	end
end

-- Embestida: el mob recorre la línea y daña una vez a cada jugador que atraviesa.
local function charge(mob: Mob, attack: AttackDef, data: { [string]: any }, token: number)
	local origin: Vector3 = data.Origin
	local direction: Vector3 = data.Direction
	local length: number = data.Length
	local reach = (attack.Width or 4) / 2 + PLAYER_RADIUS
	local start = CFrame.lookAt(origin, origin + direction)
	local hit: { [Model]: boolean } = {}
	local travelled = 0
	mob.root.Anchored = true
	while travelled < length and mob.token == token do
		local dt = RunService.Heartbeat:Wait()
		travelled = math.min(length, travelled + (attack.Speed :: number) * dt)
		mob.root.CFrame = start + direction * travelled
		for _, entry in charactersNear(mob.root.Position) do
			if not hit[entry.character] and flatDistance(entry.root.Position, mob.root.Position) <= reach then
				hit[entry.character] = true
				strike(mob, attack, entry.character, damageOf(mob, attack), mob.model)
			end
		end
	end
	if mob.state ~= "Dead" then
		mob.root.Anchored = false
	end
end

-- Pone el escudo (DamageService.Apply lo gasta antes que la vida) con su
-- burbuja dorada. Sustituye al que ya tenga.
local function giveShield(target: Mob, spec: MobData.ShieldDef)
	local percent = if target.hard and spec.HardPercent then spec.HardPercent else spec.Percent
	local amount = math.max(1, math.round(target.maxHealth * percent))
	clearAbsorb(target)
	local forever = spec.Duration == math.huge
	target.absorb = { spec = spec, expires = if forever then math.huge else os.clock() + spec.Duration }
	target.model:SetAttribute("ShieldHP", amount)
	target.model:SetAttribute("ShieldMax", amount)
	if not forever then
		target.model:SetAttribute("ShieldUntil", workspace:GetServerTimeNow() + spec.Duration)
	end
	local box, size = target.model:GetBoundingBox()
	local bubble = Instance.new("Part")
	bubble.Name = "ShieldBubble"
	-- Ovalada, a la medida del cuerpo: una bola tapaba la cámara en los largos (lobos).
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = bubble
	bubble.Size = size * 1.25
	bubble.CFrame = box
	bubble.Color = SHIELD_COLOR
	bubble.Material = Enum.Material.Neon
	bubble.Transparency = 0.75
	bubble.CanCollide = false
	bubble.CanQuery = false
	bubble.CanTouch = false
	bubble.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target.root
	weld.Part1 = bubble
	weld.Parent = bubble
	bubble.Parent = target.model
	target.bubble = bubble
end

-- Escala de un ayudante de mazmorra: la del jefe, sin recompensa.
local function minionScaling(mob: Mob): Scaling?
	local scaling = mob.scaling
	if not scaling then
		return nil
	end
	return { Health = scaling.Health, Damage = scaling.Damage, Hard = scaling.Hard, Players = scaling.Players }
end

-- Rayo dorado entre dos cuerpos (sanadores y vínculo): se va con ellos.
local function beamBetween(from: BasePart, to: BasePart): Beam
	local a = Instance.new("Attachment")
	local b = Instance.new("Attachment")
	a.Parent = from
	b.Parent = to
	local beam = Instance.new("Beam")
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.Color = ColorSequence.new(SHIELD_COLOR)
	beam.LightEmission = 1
	beam.Width0 = 0.7
	beam.Width1 = 0.7
	beam.FaceCamera = true
	beam.Parent = from
	return beam
end

local function healMob(mob: Mob, fraction: number)
	local health = mob.model:GetAttribute("Health")
	if typeof(health) == "number" and health > 0 then
		mob.model:SetAttribute("Health", math.min(mob.maxHealth, health + mob.maxHealth * fraction))
	end
end

-- Cuántos más puede llamar sin pasar su `Max` de vivos (sin `Max`, `Count`).
local function summonRoom(mob: Mob, summonDef: any): number
	local max = summonDef.Max
	if not max then
		return summonDef.Count
	end
	local id = if summonDef.Kin then mob.def.Id else summonDef.Mob
	local alive = 0
	for _, add in mob.adds do
		if add.state ~= "Dead" and add.def.Id == id then
			alive += 1
		end
	end
	return math.min(summonDef.Count, max - alive)
end

local function summon(mob: Mob, attack: AttackDef)
	local summonDef = attack.Summon
	if not summonDef then
		return
	end
	local first: Mob? = nil
	local def = MobData.Mobs[if summonDef.Kin then mob.def.Id else summonDef.Mob :: string]
	local level = summonDef.Level or (if summonDef.MatchLevel then mob.level else nil)
	local forward = mob.root.CFrame.LookVector * FLAT
	for i = 1, summonRoom(mob, summonDef) do
		local position
		if summonDef.Count == 1 then
			-- Uno solo (tótem, estandarte): entre el mob y su objetivo, cerca de
			-- la pelea, para que su aro cubra a los que pegan cuerpo a cuerpo.
			local target = mob.target
			local targetRoot = target and aliveRoot(target)
			local reach = if targetRoot
				then math.clamp(flatDistance(mob.root.Position, targetRoot.Position) - SUMMON_NEAR_TARGET, 3, 12)
				else mob.def.HitRadius + 3
			position = mob.root.Position + forward.Unit * reach
		else
			local angle = (i / summonDef.Count) * 2 * math.pi + math.random() * 0.5
			position = mob.root.Position + Vector3.new(math.sin(angle), 0, math.cos(angle)) * SUMMON_DISTANCE
		end
		-- Los ayudantes de un jefe de mazmorra tienen su escala, sin recompensa.
		local add = spawnMob(def, position, nil, level, minionScaling(mob))
		if summonDef.Shield then
			giveShield(add, { Percent = summonDef.Shield, Duration = math.huge, Target = "Self" })
		end
		-- Lo que llama un mob del evento también es del evento (puntos).
		add.model:SetAttribute("Event", mob.model:GetAttribute("Event"))
		table.insert(mob.adds, add)
		first = first or add
		local target = mob.target
		if target and def.AggroRange > 0 then
			aggro(add, target)
		end
	end
	-- Vínculo de ankh (difícil): la sacerdotisa queda unida a la primera que
	-- llama y recibe la mitad del daño hasta que muera, o 15 s (atributo
	-- `Linked` en la momia).
	if attack.Link and mob.hard and first and not mob.link then
		mob.link = { add = first, expires = os.clock() + LINK_SECONDS }
		mob.model:SetAttribute("DamageReduction", LINK_REDUCTION)
		first.model:SetAttribute("Linked", true)
		beamBetween(mob.root, first.root)
	end
end

-- Ayudante suelto (sin recompensa) de un ataque que no es Summon (la Plaga).
-- Con `life`, se va a esos segundos si sigue vivo (los escarabajos se entierran).
local function spawnMinion(mob: Mob, mobId: string, level: number?, position: Vector3, life: number?)
	local def = MobData.Mobs[mobId]
	local add = spawnMob(def, position, nil, level or mob.level, minionScaling(mob))
	add.model:SetAttribute("Event", mob.model:GetAttribute("Event"))
	table.insert(mob.adds, add)
	local target = mob.target
	if target and def.AggroRange > 0 then
		aggro(add, target)
	end
	if life then
		task.delay(life, function()
			if add.state ~= "Dead" then
				despawn(add)
			end
		end)
	end
end

-- ¿Ya tiene vivos los `Max` ayudantes que deja llamar este ataque?
local function summonFull(mob: Mob, attack: AttackDef): boolean
	local summonDef = attack.Summon
	local max = summonDef and summonDef.Max
	return max ~= nil and summonRoom(mob, summonDef :: any) <= 0
end

-- Si una posición está dentro de alguno de los círculos seguros.
local function inSafe(safe: { Vector3 }, radius: number, position: Vector3): boolean
	for _, center in safe do
		if flatDistance(center, position) <= radius then
			return true
		end
	end
	return false
end

-- Círculos seguros de un Slam: dentro de la zona, sin tocarse entre sí.
local function pickSafe(origin: Vector3, zoneRadius: number, safe: { Count: number, Radius: number }): { Vector3 }
	local positions: { Vector3 } = {}
	for _ = 1, safe.Count do
		local spot = origin
		for _ = 1, 30 do
			local angle = math.random() * 2 * math.pi
			local distance = math.sqrt(math.random()) * math.max(0, zoneRadius - safe.Radius)
			spot = origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * distance
			local free = true
			for _, other in positions do
				if flatDistance(other, spot) < safe.Radius * 2 + 1 then
					free = false
					break
				end
			end
			if free then
				break
			end
		end
		table.insert(positions, spot)
	end
	return positions
end

-- Escudo que absorbe daño ----------------------------------------------------

-- Corta lo que hace (ataque, canalización) y lo deja en pelea.
local function interrupt(mob: Mob)
	if mob.state ~= "Chase" and mob.state ~= "Attack" then
		return
	end
	mob.token += 1
	mob.channel = nil
	mob.cast = nil
	showCast(mob, nil)
	mob.humanoid.AutoRotate = true
	mob.state = "Chase"
	stop(mob)
end

-- Aliado con el que lo cura o lo escuda un mob: misma familia, vivo, cerca.
local function allies(mob: Mob, radius: number): { Mob }
	local list = {}
	local family = mob.def.Family
	if not family then
		return list
	end
	for _, other in mobs do
		if
			other ~= mob
			and other.state ~= "Dead"
			and other.state ~= "Return"
			and other.def.Family == family
			and flatDistance(other.root.Position, mob.root.Position) <= radius
		then
			table.insert(list, other)
		end
	end
	return list
end

local function applyShield(mob: Mob, attack: AttackDef)
	local spec = attack.ShieldOf :: MobData.ShieldDef
	if spec.Target == "Self" then
		giveShield(mob, spec)
		return
	end
	-- Aliado de menos vida (en fracción) sin escudo.
	local best: Mob? = nil
	local bestFraction = math.huge
	for _, other in allies(mob, spec.Range or 20) do
		local health = other.model:GetAttribute("Health")
		if typeof(health) == "number" and not other.absorb then
			local fraction = health / other.maxHealth
			if fraction < bestFraction then
				best, bestFraction = other, fraction
			end
		end
	end
	if best then
		giveShield(best, spec)
	end
end

-- Estalla el escudo del Guardián que no se rompió (difícil).
local function blast(mob: Mob, spec: { Damage: number, Knockback: number? })
	for _, entry in charactersNear(mob.root.Position) do
		if flatDistance(entry.root.Position, mob.root.Position) <= BLAST_RANGE then
			local dealt = hurt(mob, entry.character, spec.Damage * mob.damageScale, "Heavy", mob.model)
			local player = playerOf(entry.character)
			local push = spec.Knockback
			if push and dealt > 0 and player then
				local away = (entry.root.Position - mob.root.Position) * FLAT
				local direction = if away.Magnitude > 1e-3 then away.Unit else FLAT
				knockbackRemote:FireClient(player, direction * push + Vector3.new(0, push * KNOCKBACK_LIFT, 0))
			end
		end
	end
end

-- Curación canalizada que se corta ------------------------------------------

local function cutChannel(mob: Mob)
	local channel = mob.channel
	if not channel then
		return
	end
	interrupt(mob)
	mob.stunUntil = os.clock() + channel.lockout
	cue(mob, "Interrupted")
end

-- Pasivas que se encienden con la vida (BESTIARIO.md): Furia y Huida, una
-- vez por pelea.
local function checkPassives(mob: Mob, attacker: Player?)
	if mob.state ~= "Chase" and mob.state ~= "Attack" then
		return
	end
	local health = mob.model:GetAttribute("Health")
	if typeof(health) ~= "number" or health <= 0 then
		return
	end
	local fraction = health / mob.maxHealth
	local rules = MobData.PassiveRules
	if not mob.enraged and fraction <= rules.Enrage.Below and hasPassive(mob, "Enrage") then
		mob.enraged = true
		mob.model:SetAttribute("Enraged", true)
		cue(mob, "Enrage")
	end
	if not mob.fled and fraction <= rules.Flee.Below and hasPassive(mob, "Flee") then
		mob.fled = true
		interrupt(mob)
		mob.fleeUntil = os.clock() + rules.Flee.Duration
		cue(mob, "Flee")
		-- Avisa a los de su campamento, que se suman a la pelea.
		local target = mob.target or attacker
		if target then
			for _, other in mobs do
				if
					other ~= mob
					and other.state == "Idle"
					and not other.def.Boss
					and other.neutral == mob.neutral
					and flatDistance(other.root.Position, mob.root.Position) <= rules.Flee.Call
				then
					aggro(other, target)
				end
			end
		end
	end
end

-- Corta el hechizo con barra: no lanza otro con barra durante su `Lockout`
-- (sigue persiguiendo y pegando de cerca).
local function cutCast(mob: Mob): boolean
	local cast = mob.cast
	if not cast then
		return false
	end
	interrupt(mob)
	local silenced = os.clock() + cast.lockout
	for _, id in currentAttacks(mob) do
		if MobData.Attacks[id].Cast then
			mob.readyAt[id] = math.max(mob.readyAt[id] or 0, silenced)
		end
	end
	cue(mob, "Interrupted")
	return true
end

local function finishChannel(mob: Mob, attack: AttackDef)
	local spec = attack.Channel :: MobData.ChannelDef
	mob.channel = nil
	showCast(mob, nil)
	if spec.Self then
		healMob(mob, spec.Self)
	end
	local lowest: Mob? = nil
	local lowestFraction = math.huge
	for _, other in allies(mob, spec.Radius or 20) do
		if spec.Allies then
			healMob(other, spec.Allies)
		end
		local health = other.model:GetAttribute("Health")
		if typeof(health) == "number" and health / other.maxHealth < lowestFraction then
			lowest, lowestFraction = other, health / other.maxHealth
		end
	end
	if spec.Lowest and lowest then
		healMob(lowest, spec.Lowest)
	end
	cue(mob, "Healed")
end

-- Marcas sobre jugadores ------------------------------------------------------

-- Elige a quién marcar (al azar o al de más vida) entre los que están cerca.
local function pickMarked(mob: Mob, attack: AttackDef): { Model }
	local spec = attack.Mark :: MobData.MarkDef
	local pool = {}
	for _, entry in charactersNear(mob.root.Position) do
		if flatDistance(entry.root.Position, mob.root.Position) <= attack.Range then
			table.insert(pool, entry.character)
		end
	end
	if spec.Pick == "Healthiest" then
		table.sort(pool, function(a, b)
			local ha = a:FindFirstChildOfClass("Humanoid")
			local hb = b:FindFirstChildOfClass("Humanoid")
			return (ha and ha.Health or 0) > (hb and hb.Health or 0)
		end)
	else
		for i = #pool, 2, -1 do
			local j = math.random(i)
			pool[i], pool[j] = pool[j], pool[i]
		end
	end
	local chosen = {}
	for i = 1, math.min(spec.Count, #pool) do
		table.insert(chosen, pool[i])
	end
	return chosen
end

-- Ayudante que cura al jefe (sacerdotes de Ankhamon): sale con su escudo y su rayo.
spawnHealer = function(mob: Mob, healers: MobData.HealersDef, offset: Vector3): Mob
	local def = MobData.Mobs[healers.Mob]
	local add = spawnMob(def, mob.home + offset, nil, healers.Level, minionScaling(mob))
	add.model:SetAttribute("Event", mob.model:GetAttribute("Event"))
	table.insert(mob.adds, add)
	if healers.Shield then
		giveShield(add, { Percent = healers.Shield, Duration = math.huge, Target = "Self" })
	end
	beamBetween(add.root, mob.root)
	if mob.target then
		aggro(add, mob.target)
	end
	return add
end

-- Capullo de la Madre Araña ----------------------------------------------------

type Cocoon = { character: Model, model: Model, expires: number }
local cocoons: { Cocoon } = {}

cocoonPlayer = function(character: Model, root: BasePart, health: number, duration: number)
	local now = os.clock()
	for _, existing in cocoons do
		if existing.character == character and existing.expires > now then
			return
		end
	end
	local model = Instance.new("Model")
	model.Name = "Cocoon"
	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.one * COCOON_SIZE
	shell.CFrame = root.CFrame
	shell.Color = Color3.fromRGB(235, 235, 240)
	shell.Material = Enum.Material.Fabric
	shell.Transparency = 0.3
	shell.Anchored = true
	shell.CanCollide = false
	shell.Parent = model
	model.PrimaryPart = shell
	model:SetAttribute("MobId", "Cocoon")
	model:SetAttribute("NameKey", "Mob.Cocoon")
	model:SetAttribute("Surface", "Flesh")
	model:SetAttribute("Level", 1)
	model:SetAttribute("MaxHealth", math.max(1, math.round(health)))
	model:SetAttribute("Health", math.max(1, math.round(health)))
	model:SetAttribute("HitRadius", COCOON_SIZE / 2)
	model:SetAttribute("Boss", false)
	model:SetAttribute("Elite", false)
	model:SetAttribute("InCombat", true)
	CollectionService:AddTag(model, "Enemy")
	model.Parent = folder
	character:SetAttribute("CocoonUntil", workspace:GetServerTimeNow() + duration)
	Status.Slow(character, 1, duration)
	table.insert(cocoons, { character = character, model = model, expires = now + duration })
end

-- Suelta al jugador del capullo: se rompió, se acabó el tiempo o murió.
local function freeCocoon(entry: Cocoon)
	entry.character:SetAttribute("CocoonUntil", nil)
	entry.character:SetAttribute("SlowUntil", nil)
	entry.character:SetAttribute("SlowAmount", nil)
	entry.model:Destroy()
end

local function updateCocoons(now: number)
	for i = #cocoons, 1, -1 do
		local entry = cocoons[i]
		local health = entry.model:GetAttribute("Health")
		local humanoid = entry.character:FindFirstChildOfClass("Humanoid")
		local alive = humanoid ~= nil and humanoid.Health > 0 and entry.character.Parent ~= nil
		if not alive or now >= entry.expires or typeof(health) ~= "number" or health <= 0 then
			table.remove(cocoons, i)
			freeCocoon(entry)
		else
			local root = entry.character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and entry.model.PrimaryPart then
				entry.model.PrimaryPart.CFrame = root.CFrame
			end
		end
	end
end

-- Aplica el daño del ataque en la zona que se avisó.
local function resolve(mob: Mob, attack: AttackDef, data: { [string]: any }, token: number)
	local kind = attack.Kind
	if kind == "Melee" then
		-- Pega si el objetivo sigue a su alcance (sin zona: no se esquiva).
		local character = data.Target :: Model?
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			character
			and root
			and root:IsA("BasePart")
			and flatDistance(root.Position, mob.root.Position) - mob.def.HitRadius
				<= attack.Range + PLAYER_RADIUS + MELEE_LEEWAY
		then
			local damage = damageOf(mob, attack)
			if hurt(mob, character, damage, attack.Impact, mob.model) > 0 then
				envenom(mob, attack, character, damage)
			end
		end
	elseif kind == "Swing" then
		local struck = inRect(data.Origin, data.Direction, data.Length, attack.Width :: number)
		local whiff = attack.Whiff
		if whiff and #struck == 0 then
			-- Nadie en el cono: la sala entera lo siente.
			for _, character in inCircle(data.Origin, whiff.Radius) do
				hurt(mob, character, whiff.Damage * mob.damageScale, attack.Impact, mob.model)
			end
		end
		for _, character in struck do
			local dealt = strike(mob, attack, character, damageOf(mob, attack), mob.model)
			-- Aguijón del escorpión: ralentiza al que golpea.
			local slow = attack.Slow
			if slow and dealt > 0 then
				Status.Slow(character, slow.Amount, slow.Duration)
			end
		end
	elseif kind == "Slam" then
		if attack.Suicide then
			-- Revienta: muere al soltar el golpe (sin XP ni botín).
			mob.model:SetAttribute("Health", 0)
		end
		local safe = data.Safe :: { Vector3 }?
		local hole = data.Hole :: number?
		for _, character in inCircle(data.Origin, attack.Radius :: number) do
			local root = character:FindFirstChild("HumanoidRootPart")
			if safe and root and root:IsA("BasePart") and inSafe(safe, (attack.Safe :: any).Radius, root.Position) then
				continue
			end
			-- Anillo: dentro del hueco no pega (cuenta el centro del personaje).
			if hole and root and root:IsA("BasePart") and flatDistance(root.Position, data.Origin) <= hole then
				continue
			end
			local dealt = strike(mob, attack, character, damageOf(mob, attack))
			local push = attack.Knockback
			local player = playerOf(character)
			if push and dealt > 0 and player and root and root:IsA("BasePart") then
				-- El personaje es del cliente: el empuje lo aplica él.
				local away = (root.Position - data.Origin) * FLAT
				local direction = if away.Magnitude > 1e-3 then away.Unit else mob.root.CFrame.LookVector * FLAT
				knockbackRemote:FireClient(player, direction * push + Vector3.new(0, push * KNOCKBACK_LIFT, 0))
			end
		end
	elseif kind == "Barrage" then
		local hit: { [Model]: boolean } = {}
		local damage = damageOf(mob, attack)
		for _, position in data.Positions :: { Vector3 } do
			for _, character in inCircle(position, attack.Radius :: number) do
				if not hit[character] then
					hit[character] = true
					local dealt = strike(mob, attack, character, damage)
					if attack.Root and dealt > 0 then
						Status.Slow(character, 1, attack.Root)
					end
				end
			end
			-- De cada círculo sale un ayudante (la Plaga de escarabajos).
			local spawnSpec = attack.Spawn
			if spawnSpec then
				spawnMinion(mob, spawnSpec.Mob, spawnSpec.Level, position, spawnSpec.Life)
			end
			-- Lo que se queda en el suelo: cepos y charcos.
			local linger = attack.Linger
			if linger then
				local ground = mob.groundFactor
				local scale = (if attack.Damage > 0 then damage / attack.Damage else 1) * ground
				HazardService.Add({
					Kind = linger.Kind,
					Position = position,
					Radius = attack.Radius,
					Arm = linger.Arm,
					Life = linger.Life,
					Damage = damage * ground,
					Dps = if linger.Dps then linger.Dps * scale else nil,
					Root = attack.Root,
					Impact = attack.Impact,
					Color = linger.Color,
					Group = mob.model,
					Source = mob.model,
					Level = gapLevel(mob),
					Mobs = linger.Mobs,
					Merge = if mob.hard then linger.Merge else nil,
				})
			end
		end
	elseif kind == "Bolt" and attack.Homing then
		-- Sigue aunque el mob muera.
		task.spawn(flyHoming, mob, attack, data.Origin, data.Target, damageOf(mob, attack))
	elseif kind == "Bolt" then
		-- Sigue aunque el mob muera.
		task.spawn(flyBolt, mob, attack, data, damageOf(mob, attack))
	elseif kind == "Charge" then
		charge(mob, attack, data, token)
	elseif kind == "Summon" then
		summon(mob, attack)
	elseif kind == "Shield" then
		applyShield(mob, attack)
	elseif kind == "Channel" then
		if mob.channel and mob.channel.token == token then
			finishChannel(mob, attack)
		end
	elseif kind == "Wall" then
		local spec = attack.Wall :: { Span: number, Gap: number }
		local center: Vector3 = data.Center
		local along: Vector3 = data.Along
		local normal: Vector3 = data.Direction
		local thickness = attack.Width :: number
		local damage = damageOf(mob, attack)
		for _, entry in charactersNear(center) do
			local offset = (entry.root.Position - center) * FLAT
			local a = offset:Dot(along)
			local d = offset:Dot(normal)
			if
				math.abs(d) <= thickness / 2 + PLAYER_RADIUS
				and math.abs(a) <= spec.Span / 2 + PLAYER_RADIUS
				and math.abs(a - data.GapOffset) > spec.Gap / 2
			then
				local dealt = strike(mob, attack, entry.character, damage, mob.model)
				local player = playerOf(entry.character)
				local push = attack.Knockback
				if push and dealt > 0 and player then
					knockbackRemote:FireClient(player, normal * push + Vector3.new(0, push * KNOCKBACK_LIFT, 0))
				end
			end
		end
	elseif kind == "Cone" or kind == "Stripes" then
		local damage = damageOf(mob, attack)
		for _, entry in charactersNear(data.Origin) do
			local point = entry.root.Position
			local struck = if kind == "Cone"
				then Shapes.InCone(data.Origin, data.Direction, data.Length, data.Angle, point, PLAYER_RADIUS)
				else Shapes.InStripes(data :: any, point, PLAYER_RADIUS)
			if struck then
				strike(mob, attack, entry.character, damage, mob.model)
			end
		end
	elseif kind == "Mark" then
		local spec = attack.Mark :: MobData.MarkDef
		local damage = damageOf(mob, attack)
		local marked: { [Model]: boolean } = {}
		for _, character in data.Marked :: { Model } do
			marked[character] = true
		end
		for _, character in data.Marked :: { Model } do
			local root = character:FindFirstChild("HumanoidRootPart")
			character:SetAttribute("MarkUntil", nil)
			if not root or not root:IsA("BasePart") then
				continue
			end
			local center = root.Position
			if damage > 0 then
				for _, victim in inCircle(center, attack.Radius :: number) do
					if not (spec.SafeMarked and marked[victim]) then
						strike(mob, attack, victim, damage, mob.model)
					end
				end
			end
			-- Charco o cepo que queda donde estaba la marca.
			local linger = attack.Linger
			if linger then
				local ground = mob.groundFactor
				local scale = (if attack.Damage > 0 then damage / attack.Damage else mob.damageScale) * ground
				HazardService.Add({
					Kind = linger.Kind,
					Position = center,
					Radius = attack.Radius,
					Arm = linger.Arm,
					Life = linger.Life,
					Damage = if linger.Kind == "Trap" then (linger.Dps or 0) * scale else damage * ground,
					Dps = if linger.Dps and linger.Kind == "Pool" then linger.Dps * scale else nil,
					Root = attack.Root,
					Impact = attack.Impact,
					Color = linger.Color,
					Group = mob.model,
					Source = mob.model,
					Level = gapLevel(mob),
					Mobs = linger.Mobs,
					MobRoot = linger.MobRoot,
				})
			end
		end
	end
end

-- Dónde cae el ataque, calculado al empezar el aviso (no sigue al jugador).
-- `wave` y `previous`: número de golpe seguido (Repeat) y dónde cayó el anterior.
local function geometry(
	mob: Mob,
	attack: AttackDef,
	targetRoot: BasePart,
	wave: number?,
	previous: { [string]: any }?
): { [string]: any }
	local origin = mob.root.Position
	local direction = (targetRoot.Position - origin) * FLAT
	if direction.Magnitude < 1e-3 then
		direction = mob.root.CFrame.LookVector * FLAT
	end
	direction = direction.Unit
	local data: { [string]: any } = {
		Attack = attack.Id,
		Origin = origin,
		Direction = direction,
		WindUp = windUpOf(mob, attack),
	}
	local kind = attack.Kind
	if kind == "Melee" or (kind == "Bolt" and attack.Homing) then
		-- Va al objetivo, no a un lugar: sin zona en el suelo.
		data.Target = targetRoot.Parent
	elseif kind == "Swing" then
		data.Length = attack.Length
	elseif kind == "Bolt" then
		data.Length = ArenaService.FreeDistance(origin, direction, attack.Length :: number)
	elseif kind == "Charge" then
		local free = ArenaService.FreeDistance(origin, direction, attack.Length :: number)
		data.Length = math.max(0, free - mob.def.HitRadius)
	elseif kind == "Slam" then
		data.Radius = attack.Radius
		if attack.AtHome then
			-- El suelo se achica hacia el sitio del jefe (su trono), no donde pelea.
			data.Origin = mob.home * FLAT + Vector3.new(0, origin.Y, 0)
		end
		local holes = attack.Holes
		data.Hole = if holes then holes[math.clamp(wave or 1, 1, #holes)] else attack.Hole
		if attack.Safe then
			data.Safe = pickSafe(origin, attack.Radius :: number, attack.Safe)
		end
	elseif kind == "Cone" then
		data.Length = attack.Length
		data.Angle = attack.Angle
	elseif kind == "Stripes" then
		local spec = attack.Stripes :: { Count: number, Lane: number }
		data.Count = spec.Count
		data.Lane = spec.Lane
		data.Width = attack.Width
		data.Length = attack.Length
		if previous and previous.Offset then
			-- La tanda siguiente cae sobre los pasillos de la anterior, en el mismo lugar.
			data.Origin = previous.Origin
			data.Direction = previous.Direction
			data.Offset = Shapes.NextOffset(previous :: any)
		else
			-- Pasillos corridos al azar: no caen siempre en el mismo lugar.
			data.Offset = (math.random() - 0.5) * (spec.Lane + (attack.Width :: number))
		end
	elseif kind == "Wall" then
		-- Banda que cruza la sala a la altura del objetivo, con un hueco que no
		-- cae justo sobre él (hay que moverse).
		local spec = attack.Wall :: { Span: number, Gap: number }
		local center = targetRoot.Position * FLAT + Vector3.new(0, origin.Y, 0)
		local along = direction:Cross(Vector3.yAxis)
		local limit = spec.Span / 2 - spec.Gap / 2 - 1
		local reach = math.random() * (limit - spec.Gap / 2 - 2) + spec.Gap / 2 + 2
		data.Center = center
		data.Along = along
		data.GapOffset = if math.random() < 0.5 then -reach else reach
		data.Span = spec.Span
		data.Gap = spec.Gap
		data.Width = attack.Width
		data.Origin = center
	elseif kind == "Mark" then
		local marked = pickMarked(mob, attack)
		data.Marked = marked
		data.Radius = attack.Radius
		local until_ = workspace:GetServerTimeNow() + data.WindUp
		for _, character in marked do
			character:SetAttribute("MarkUntil", until_)
		end
	elseif kind == "Barrage" then
		local positions: { Vector3 } = {}
		local spread = attack.Spread or 20
		if attack.Ring then
			-- Anillo parejo alrededor del mob, con un giro al azar.
			local count = attack.Extra or 6
			local turn = math.random() * 2 * math.pi
			for index = 1, count do
				local angle = turn + (index - 1) / count * 2 * math.pi
				table.insert(positions, origin + Vector3.new(math.sin(angle), 0, math.cos(angle)) * spread)
			end
		else
			for _, entry in charactersNear(origin) do
				if flatDistance(entry.root.Position, origin) <= attack.Range then
					table.insert(positions, entry.root.Position * FLAT + Vector3.new(0, origin.Y, 0))
				end
			end
			local center = if attack.AroundTarget
				then targetRoot.Position * FLAT + Vector3.new(0, origin.Y, 0)
				else mob.home
			for _ = 1, attack.Extra or 0 do
				local angle = math.random() * 2 * math.pi
				local distance = math.sqrt(math.random()) * spread
				table.insert(positions, center + Vector3.new(math.sin(angle), 0, math.cos(angle)) * distance)
			end
		end
		data.Positions = positions
		data.Radius = attack.Radius
	end
	return data
end

-- ¿El objetivo sigue a tiro al terminar la barra? A su alcance (con margen) y
-- sin una pared en medio.
local function canLand(mob: Mob, attack: AttackDef, targetRoot: BasePart): boolean
	local origin = mob.root.Position
	local offset = (targetRoot.Position - origin) * FLAT
	local distance = offset.Magnitude
	if distance - mob.def.HitRadius > attack.Range * CAST_RANGE_SLACK then
		return false
	end
	if distance < 1e-3 then
		return true
	end
	return ArenaService.FreeDistance(origin, offset.Unit, distance) >= distance - PLAYER_RADIUS
end

-- Apunta el ataque y manda el aviso (la zona roja, si tiene). Devuelve dónde cae.
local function aim(
	mob: Mob,
	attack: AttackDef,
	targetRoot: BasePart?,
	token: number,
	aimed: boolean?
): { [string]: any }
	local data: { [string]: any } = { Attack = attack.Id }
	if targetRoot and attack.Kind ~= "Summon" then
		if mob.log and mob.target then
			FightLog.Attack(mob.log, mob.target)
		end
		data = geometry(mob, attack, targetRoot)
		-- Va a otro que no es su objetivo (Aim): el tank no lo perdió.
		data.Aimed = aimed or nil
		face(mob, data.Origin + data.Direction)
		cue(mob, "Warn", data)
		local channel = attack.Channel
		if channel then
			mob.channel =
				{ token = token, damage = 0, limit = mob.maxHealth * channel.Interrupt, lockout = channel.Lockout }
			showCast(mob, attack.Id, attack.WindUp)
		end
	elseif attack.Kind == "Summon" then
		-- Sin zona roja; el cliente igual oye y ve la señal al soltarlo.
		if targetRoot then
			face(mob, targetRoot.Position)
		end
		data.Origin = mob.root.Position
		data.Direction = mob.root.CFrame.LookVector * FLAT
		if attack.WindUp > 0 then
			data.WindUp = attack.WindUp
			cue(mob, "Warn", data)
		end
	end
	return data
end

-- En difícil, a quién apunta un ataque con `Aim` (entre los que están a su
-- alcance): devuelve esa raíz y si es otro que su objetivo.
local function aimTarget(mob: Mob, attack: AttackDef, targetRoot: BasePart?): (BasePart?, boolean)
	local how = attack.Aim
	if not how or not targetRoot or not hardBoss(mob) then
		return targetRoot, false
	end
	local origin = mob.root.Position
	local pool = {}
	for _, entry in charactersNear(origin) do
		if flatDistance(entry.root.Position, origin) - mob.def.HitRadius <= attack.Range then
			table.insert(pool, entry)
		end
	end
	local chosen: BasePart? = nil
	if how == "Healer" then
		for _, entry in pool do
			local player = playerOf(entry.character)
			if player and Loadout.RoleOf(player) == "Healer" then
				chosen = entry.root
				break
			end
		end
	elseif how == "Random" and #pool > 0 then
		chosen = pool[math.random(#pool)].root
	end
	-- El más lejano (y el sanador, si no hay ninguno a tiro).
	if not chosen and how ~= "Random" then
		local far = -1
		for _, entry in pool do
			local distance = flatDistance(entry.root.Position, origin)
			if distance > far then
				chosen, far = entry.root, distance
			end
		end
	end
	if not chosen then
		return targetRoot, false
	end
	return chosen, chosen ~= targetRoot
end

-- `combo`: lo encadena otro ataque (apunta a su objetivo, sin `Aim`).
local function startAttack(mob: Mob, attack: AttackDef, targetRoot: BasePart?, combo: boolean?)
	mob.state = "Attack"
	local token = mob.token
	local phase = currentPhase(mob)
	local cooldownMultiplier = if phase and phase.CooldownMultiplier then phase.CooldownMultiplier else 1
	local jitter = 1
	if hardBoss(mob) then
		-- Difícil: la última fase ataca más seguido y las esperas varían un poco.
		-- Solo los ataques que pegan: llamar ayudantes, canalizar una curación o
		-- escudarse siguen con su espera (si no, la Sacerdotisa tenía la Corte y
		-- su vínculo casi siempre puestos y la pelea no avanzaba).
		local hits = attack.Kind ~= "Summon" and attack.Kind ~= "Channel" and attack.Kind ~= "Shield"
		if hits and phase and phase.HardCooldown then
			cooldownMultiplier = phase.HardCooldown
		end
		jitter = 1 - HARD_JITTER + 2 * HARD_JITTER * math.random()
	end
	mob.readyAt[attack.Id] = os.clock() + attack.Cooldown * cooldownMultiplier * jitter
	local aimed = false
	if not combo then
		targetRoot, aimed = aimTarget(mob, attack, targetRoot)
	end
	stop(mob)
	mob.humanoid.AutoRotate = false

	local castTime = attack.Cast
	local data: { [string]: any } = { Attack = attack.Id }
	if castTime then
		-- Barra de lanzamiento: sin zona; el ataque se apunta al terminarla.
		mob.cast = { token = token, lockout = attack.Lockout or CAST_LOCKOUT }
		showCast(mob, attack.Id, castTime)
		if targetRoot then
			face(mob, targetRoot.Position)
		end
		cue(mob, "Cast", { Attack = attack.Id, Duration = castTime })
	else
		data = aim(mob, attack, targetRoot, token, aimed)
	end

	task.spawn(function()
		if castTime then
			-- Sigue mirando al objetivo mientras lanza.
			local finish = os.clock() + castTime
			while os.clock() < finish do
				task.wait(TICK)
				if mob.token ~= token then
					return
				end
				local root = mob.target and aliveRoot(mob.target)
				if root then
					face(mob, root.Position)
				end
			end
			mob.cast = nil
			showCast(mob, nil)
			local target = mob.target
			local root = target and aliveRoot(target)
			if attack.Kind ~= "Summon" and not (root and canLand(mob, attack, root)) then
				-- Se fue de su alcance o de su vista: el hechizo no sale.
				cue(mob, "Interrupted", { Fizzle = true })
				mob.humanoid.AutoRotate = true
				if mob.state == "Attack" then
					mob.state = "Chase"
				end
				return
			end
			data = aim(mob, attack, root, token)
		end
		local windUp = windUpOf(mob, attack)
		if windUp > 0 then
			task.wait(windUp)
		end
		if mob.token ~= token then
			return
		end
		cue(mob, "Release", data)
		resolve(mob, attack, data, token)
		-- Embestidas seguidas: cada una apunta de nuevo al objetivo.
		local repeats = if hardBoss(mob) and attack.HardRepeat then attack.HardRepeat else attack.Repeat
		local last = data
		for wave = 2, repeats or 1 do
			local target = mob.target
			local root = target and aliveRoot(target)
			if mob.token ~= token or not root then
				break
			end
			local again = geometry(mob, attack, root, wave, last)
			last = again
			again.WindUp = windUpOf(mob, attack, attack.RepeatWindUp)
			face(mob, again.Origin + again.Direction)
			cue(mob, "Warn", again)
			task.wait(again.WindUp)
			if mob.token ~= token then
				return
			end
			cue(mob, "Release", again)
			resolve(mob, attack, again, token)
		end
		-- Combo (difícil): enseguida otro ataque hacia donde fue el objetivo,
		-- si ese ya está listo (no se encadena cada vez).
		-- Solo si es de la fase en que está (Pisotón → Torbellino del Guardián
		-- recién en la fase 2).
		local follow = attack.Combo and actualId(mob, attack.Combo)
		if
			follow
			and hardBoss(mob)
			and os.clock() >= (mob.readyAt[follow] or 0)
			and table.find(currentAttacks(mob), follow)
		then
			task.wait(COMBO_GAP)
			local root = mob.target and aliveRoot(mob.target)
			if mob.token ~= token then
				return
			end
			if root then
				startAttack(mob, MobData.Attacks[follow], root, true)
				return
			end
		end
		task.wait(attack.Recovery)
		if mob.token ~= token then
			return
		end
		mob.humanoid.AutoRotate = true
		if mob.state == "Attack" then
			mob.state = "Chase"
		end
	end)
end

-- Jefe: pasa a la siguiente fase si su vida bajó del umbral. Ruge inmune un momento.
local function checkPhase(mob: Mob): boolean
	local phases = mob.def.Phases
	local nextPhase = phases and phases[mob.phase + 1]
	if not nextPhase then
		return false
	end
	local health = mob.model:GetAttribute("Health") :: number
	if health / mob.maxHealth >= nextPhase.Below then
		return false
	end
	mob.phase += 1
	mob.state = "Attack"
	local token = mob.token
	stop(mob)
	setSpeed(mob, mob.def.WalkSpeed)
	mob.model:SetAttribute("Evading", true)
	cue(mob, "Phase", { Phase = mob.phase, Cue = nextPhase.Cue })
	task.spawn(function()
		task.wait(nextPhase.Pause or 0)
		if mob.token ~= token then
			return
		end
		local target = mob.target
		local targetRoot = target and aliveRoot(target)
		-- Se esconde y vuelve del otro lado de su objetivo.
		if nextPhase.Relocate and targetRoot then
			local from = (mob.root.Position - targetRoot.Position) * FLAT
			local back = if from.Magnitude > 1e-3 then -from.Unit else -mob.root.CFrame.LookVector * FLAT
			local free = ArenaService.FreeDistance(targetRoot.Position, back, nextPhase.Relocate)
			local spot = targetRoot.Position * FLAT + back * math.max(free, 4)
			mob.root.CFrame = CFrame.lookAt(
				Vector3.new(spot.X, mob.root.Position.Y, spot.Z),
				Vector3.new(targetRoot.Position.X, mob.root.Position.Y, targetRoot.Position.Z)
			)
		end
		mob.model:SetAttribute("Evading", false)
		mob.state = "Chase"
		local shield = nextPhase.Shield
		if shield then
			-- Inmune hasta romper las raíces vivas (con la escala de la mazmorra).
			local roots: { Mob } = {}
			for _, offset in shield.Offsets do
				local scaling = mob.scaling
				local root = spawnMob(
					MobData.Mobs[shield.Mob],
					mob.home + offset,
					nil,
					shield.Level,
					if scaling then { Health = scaling.Health, Damage = scaling.Damage } else nil
				)
				root.model:SetAttribute("Event", mob.model:GetAttribute("Event"))
				table.insert(mob.adds, root)
				table.insert(roots, root)
				if targetRoot then
					aggro(root, mob.target :: Player)
				end
			end
			mob.shield = { roots = roots, stun = shield.Stun, vulnerable = shield.Vulnerable }
			mob.model:SetAttribute("Evading", true)
			mob.model:SetAttribute("Shielded", true)
		end
		if nextPhase.Absorb then
			giveShield(mob, nextPhase.Absorb)
		end
		local healers = nextPhase.Healers
		if healers then
			local offsets = healers.Offsets
			local count = if mob.players <= 1 and healers.Solo then healers.Solo else #offsets
			local slots = {}
			for index = 1, count do
				local offset = offsets[index]
				table.insert(slots, { mob = spawnHealer(mob, healers, offset), offset = offset })
			end
			mob.healers = { def = healers, slots = slots }
		end
		if nextPhase.OnEnter then
			startAttack(mob, MobData.Attacks[nextPhase.OnEnter], targetRoot)
		end
	end)
	return true
end

-- Hasta dónde se acerca antes de atacar.
local function approachRange(mob: Mob): number
	local best: number? = nil
	for _, id in currentAttacks(mob) do
		local attack = MobData.Attacks[id]
		if attack.Kind ~= "Summon" then
			if best == nil then
				best = attack.Range
			elseif mob.def.KeepDistance then
				best = math.max(best, attack.Range)
			else
				best = math.min(best, attack.Range)
			end
		end
	end
	return (best or 4) * APPROACH
end

local function updateIdle(mob: Mob, now: number)
	-- Un jefe espera quieto hasta que alguien lo ataca (DamageService.OnDamaged).
	local target = if mob.def.Boss then nil else findTarget(mob)
	if target then
		aggro(mob, target)
		return
	end
	-- Lejos de su sitio sin pelear (los del evento, al salir): camina hacia él.
	if mob.def.WalkSpeed > 0 and flatDistance(mob.root.Position, mob.home) > mob.def.PatrolRadius + HOME_DRIFT then
		setSpeed(mob, mob.def.WalkSpeed)
		moveToward(mob, mob.home, now)
		return
	end
	if mob.def.PatrolRadius > 0 and now >= mob.nextPatrol then
		mob.nextPatrol = now + 4 + math.random() * 3
		local angle = math.random() * 2 * math.pi
		local distance = math.random() * mob.def.PatrolRadius
		setSpeed(mob, mob.def.PatrolSpeed)
		mob.humanoid:MoveTo(mob.home + Vector3.new(math.sin(angle), 0, math.cos(angle)) * distance)
	end
end

local function updateChase(mob: Mob, now: number)
	if checkPhase(mob) then
		return
	end
	-- Aturdido al romper el escudo: quieto y vulnerable hasta `stunUntil`.
	local stunUntil = mob.stunUntil
	if stunUntil then
		if now < stunUntil then
			setSpeed(mob, 0)
			stop(mob)
			return
		end
		mob.stunUntil = nil
		mob.model:SetAttribute("DamageTakenMult", nil)
	end
	-- Congelado: quieto y sin empezar ataques hasta que se descongele.
	if Status.IsFrozen(mob.model) then
		setSpeed(mob, 0)
		stop(mob)
		return
	end
	-- Huida: corre lejos de su objetivo sin atacar.
	local fleeUntil = mob.fleeUntil
	if fleeUntil then
		local fleeFrom = mob.target and aliveRoot(mob.target)
		if now < fleeUntil and fleeFrom then
			local away = (mob.root.Position - fleeFrom.Position) * FLAT
			if away.Magnitude > 1e-3 then
				setSpeed(mob, mob.def.WalkSpeed)
				mob.humanoid:MoveTo(mob.root.Position + away.Unit * 8)
			end
			return
		end
		mob.fleeUntil = nil
	end
	local target = mob.target
	local targetRoot = target and aliveRoot(target)
	local position = mob.root.Position
	if flatDistance(position, mob.home) > mob.def.LeashRange then
		startReturn(mob)
		return
	end
	-- Objetivo: el de más amenaza que siga vivo y cerca; los que se fueron del
	-- juego o murieron salen de la tabla.
	for who in mob.threat.values do
		if who.Parent ~= Players or not aliveRoot(who) then
			Threat.Remove(mob.threat, who)
		end
	end
	local leash = mob.def.LeashRange + TARGET_LEASH_MARGIN
	-- Margen para quitarle el objetivo al actual: chico cuerpo a cuerpo (desde
	-- el borde del enemigo) y mayor a distancia (Data/Threat).
	local function switchMargin(who: Player): number
		local root = aliveRoot(who)
		local reach = ThreatData.MeleeRange + mob.def.HitRadius
		if root and flatDistance(root.Position, position) <= reach then
			return ThreatData.SwitchMargin
		end
		return ThreatData.RangedSwitchMargin
	end
	local best = Threat.Top(mob.threat, target, switchMargin, function(who)
		local root = aliveRoot(who)
		return root ~= nil and flatDistance(root.Position, mob.home) <= leash
	end)
	if not best then
		-- Nadie en la tabla: busca a otro cerca; si no hay nadie, vuelve.
		best = findTarget(mob)
		if best then
			Threat.Add(mob.threat, best, ThreatData.OnDetect)
		end
	end
	if best ~= target then
		target = best
		targetRoot = best and aliveRoot(best)
		setTarget(mob, best)
	end
	if not targetRoot then
		startReturn(mob)
		return
	end
	local goal = (targetRoot :: BasePart).Position
	local edge = flatDistance(position, goal) - mob.def.HitRadius

	-- El primero listo de su lista; un jefe en difícil elige al azar entre
	-- las mecánicas listas y usa el golpe básico (sin zona) si no hay ninguna.
	local hard = hardBoss(mob)
	local mechanics: { AttackDef } = {}
	local basic: AttackDef? = nil
	for _, id in currentAttacks(mob) do
		local attack = MobData.Attacks[id]
		if
			now >= (mob.readyAt[id] or 0)
			and edge <= attack.Range
			and edge >= (attack.MinRange or -math.huge)
			and not summonFull(mob, attack)
		then
			if not hard then
				startAttack(mob, attack, targetRoot)
				return
			elseif attack.Kind == "Melee" or attack.Homing then
				basic = basic or attack
			else
				table.insert(mechanics, attack)
			end
		end
	end
	if #mechanics > 0 then
		startAttack(mob, mechanics[math.random(#mechanics)], targetRoot)
		return
	elseif basic then
		startAttack(mob, basic, targetRoot)
		return
	end

	-- Los que no se mueven (tótems, canopes) solo atacan o reciben golpes.
	if mob.def.WalkSpeed <= 0 then
		return
	end

	setSpeed(mob, mob.def.WalkSpeed)
	local away = (position - goal) * FLAT
	local retreat = if away.Magnitude > 1e-3 then position + away.Unit * 6 else nil
	if
		mob.def.KeepDistance
		and edge < mob.def.KeepDistance
		and retreat
		and flatDistance(retreat, mob.home) <= mob.def.LeashRange * KITE_LEASH
	then
		mob.humanoid:MoveTo(retreat)
	elseif edge > approachRange(mob) then
		moveToward(mob, goal, now)
	else
		stop(mob)
		face(mob, goal)
	end
end

local function updateReturn(mob: Mob, now: number)
	local fell = mob.root.Position.Y < mob.home.Y - FALL_DEPTH
	local arrived = not fell and flatDistance(mob.root.Position, mob.home) <= HOME_RADIUS
	if not arrived and not fell and now - mob.returnStarted < RETURN_TIMEOUT then
		mob.humanoid:MoveTo(mob.home)
		return
	end
	if not arrived then
		-- A la altura de su sitio (home ya lleva la de la raíz sobre el suelo):
		-- con la altura de donde estaba, uno del campamento del rellano que
		-- había bajado persiguiendo aparecía dentro del Terrain y caía del mapa.
		mob.root.CFrame = CFrame.new(mob.home)
	end
	mob.model:SetAttribute("Health", mob.maxHealth)
	mob.model:SetAttribute("Evading", false)
	mob.attackers = {} -- volvió con la vida llena: la pelea empieza de cero
	mob.state = "Idle"
	mob.nextPatrol = now + 2
	setSpeed(mob, mob.def.PatrolSpeed)
end

-- XP y botín personales: cada jugador que le hizo daño y sigue en el juego, y
-- sus compañeros de grupo cerca (PartyService.KillRecipients), recibe la XP
-- completa según su nivel, sortea su propio botín y la muerte le cuenta para
-- sus encargos (MobService.OnKilled). En una mazmorra los elige la partida
-- (Scaling.Recipients). Los mobs sin sitio ni partida (ayudantes de un jefe,
-- emboscadas de una escolta) no dan nada, salvo los cabecillas del evento de
-- zona. La muerte también queda contada en el perfil (Kills).
local function awardRewards(mob: Mob)
	local spawn = mob.spawn
	local scaling = mob.scaling
	local recipients: { [Player]: true }
	if spawn or (not scaling and MobLoot.EventLeaders[mob.def.Id]) then
		recipients = PartyService.KillRecipients(mob.attackers, mob.root.Position)
	elseif scaling and scaling.Recipients then
		recipients = scaling.Recipients()
	else
		return
	end
	local subarea = spawn and World.SubareaOfSpawn[spawn]
	local lootOverride = scaling and scaling.Loot
	local hard = scaling ~= nil and scaling.Hard == true
	for player in recipients do
		local data = player.Parent and DataService.Get(player)
		if data then
			local xp = Progression.KillXp(mob.xp, mob.level, data.Level)
			DataService.AddXP(player, xp)
			DataService.CountKill(player, mob.def.Id, mob.rank or "Normal")
			-- Élite con nombre: pieza Rara segura la primera muerte del día.
			local repeated = false
			if mob.def.Elite then
				local today = math.floor(os.time() / DAY)
				repeated = data.Daily[mob.def.Id] == today
				data.Daily[mob.def.Id] = today
			end
			InventoryService.RollLoot(
				player,
				mob.def,
				mob.level,
				mob.rank,
				repeated,
				lootOverride,
				hard,
				mob.root.Position
			)
			for _, listener in killListeners do
				task.spawn(listener, player, mob.def.Id, subarea, xp)
			end
		end
	end
end

-- Hay un mob vivo de ese sitio (la herramienta BossTrial pudo ponerlo antes
-- de que venciera la reaparición).
local function spawnOccupied(spawn: World.SpawnDef): boolean
	for _, other in mobs do
		if other.spawn == spawn and other.state ~= "Dead" then
			return true
		end
	end
	return false
end

local function onDeath(mob: Mob)
	finishLog(mob, "muerto")
	mob.state = "Dead"
	showCast(mob, nil)
	HazardService.ClearGroup(mob.model)
	if hasPassive(mob, "Burst") then
		burst(mob)
	end
	-- Al final del cuadro: el que dio el golpe final ya quedó anotado.
	task.defer(awardRewards, mob)
	mob.token += 1
	setTarget(mob, nil)
	Threat.Clear(mob.threat)
	mob.model:SetAttribute("InCombat", false)
	mob.root.Anchored = true
	cue(mob, "Death")
	for _, add in mob.adds do
		if add.state ~= "Dead" then
			add.model:SetAttribute("Health", 0)
		end
	end
	task.delay(DEATH_LINGER, function()
		mobs[mob.model] = nil
		mob.model:Destroy()
	end)
	local spawn = mob.spawn
	if spawn then
		task.delay(mob.def.RespawnTime, function()
			if not (trialActive and mob.def.Boss) and not spawnOccupied(spawn) then
				-- El de siempre (no la copia con rasgos), a veces Raro.
				local def = MobData.Mobs[spawn.Mob]
				spawnMob(def, spawn.Position, spawn, nil, nil, MobRanks.RollRespawn(def, rng))
			end
		end)
	end
end

spawnMob = function(
	def: MobDef,
	position: Vector3,
	spawn: World.SpawnDef?,
	levelOverride: number?,
	scaling: Scaling?,
	rank: MobRanks.Rank?,
	rankTraits: { MobRanks.Trait }?
): Mob
	local rankDef = if rank then MobRanks.Ranks[rank] else nil
	local traits: { MobRanks.Trait } = {}
	if rank then
		traits = rankTraits or MobRanks.RollTraits(def, rank, rng)
		def = MobRanks.Apply(def, rank, traits)
	end
	local level = if spawn then spawn.Level else levelOverride or def.Level
	local power = Progression.PowerScale(level)
	local maxHealth = math.round(
		MobData.BaseHealth(def)
			* power
			* (if scaling then scaling.Health else 1)
			* (if rankDef then rankDef.Health else 1)
	)
	-- Sobre el suelo real del lugar (partes altas o hundidas de la zona, mazmorras).
	local ground = Vector3.new(position.X, ArenaService.GroundBelow(position), position.Z)
	local body = Bodies.Build(def.Body, CFrame.lookAt(ground, ground + Vector3.new(0, 0, 1)), rankDef and rankDef.Scale)
	local model = body.model
	model.Name = def.Id
	-- Las paredes del relieve no se suben (World.MaxSlope, igual que los jugadores).
	body.humanoid.MaxSlopeAngle = World.MaxSlope
	model:SetAttribute("MobId", def.Id)
	-- El cliente arma el nombre en su idioma: Mob.<Id> y el nivel.
	model:SetAttribute("NameKey", `Mob.{def.Id}`)
	model:SetAttribute("Surface", def.Surface or "Flesh")
	model:SetAttribute("Level", level)
	model:SetAttribute("GapLevel", if scaling then nil else level)
	model:SetAttribute("MaxHealth", maxHealth)
	model:SetAttribute("Health", maxHealth)
	model:SetAttribute("HitRadius", def.HitRadius)
	model:SetAttribute("Boss", def.Boss == true)
	model:SetAttribute("Elite", def.Elite == true)
	model:SetAttribute("InCombat", false)
	if rankDef then
		-- El cliente pinta la placa con el color del rango y dice sus rasgos.
		model:SetAttribute("Rank", rank)
		model:SetAttribute("Traits", table.concat(traits, ","))
		if rankDef.Aura then
			RankAura.Attach(body.root, rankDef.Color, rankDef.Scale)
		end
	end
	if def.Boss and scaling then
		-- Con la luz baja de las cuevas, un jefe de textura oscura (Krag) quedaba
		-- como una sombra: una luz suave sin sombras lo deja ver entero.
		local fill = Instance.new("PointLight")
		fill.Name = "BossLight"
		fill.Color = Color3.fromRGB(255, 236, 214)
		fill.Brightness = 0.9
		fill.Range = math.max(model:GetExtentsSize().Magnitude, 14)
		fill.Shadows = false
		fill.Parent = body.root
	end
	CollectionService:AddTag(model, "Enemy")

	local mob: Mob = {
		def = def,
		model = model,
		root = body.root,
		humanoid = body.humanoid,
		home = ground + Vector3.new(0, body.root.Position.Y - ground.Y, 0),
		rank = rank,
		spawn = spawn,
		scaling = scaling,
		level = level,
		maxHealth = maxHealth,
		groundFactor = if scaling then scaling.Damage / modeDamage(def, scaling) else 1,
		damageScale = power * MobData.BaseDamage(def) * modeDamage(def, scaling) * (if rankDef
			then rankDef.Damage
			else 1),
		xp = math.round(
			Progression.MobXp(def.XP, def.Level, level)
				* (if scaling then scaling.Xp or 1 else 1)
				* (if rankDef then rankDef.Xp else 1)
		),
		state = "Idle",
		target = nil,
		readyAt = {},
		token = 0,
		nextPatrol = os.clock() + math.random() * 3,
		returnStarted = 0,
		phase = 1,
		adds = {},
		attackers = {},
		threat = Threat.new(),
		path = nil,
		pathIndex = 1,
		pathUntil = 0,
		pathing = false,
		lastCheckPos = body.root.Position,
		lastCheckAt = os.clock(),
		hard = scaling ~= nil and scaling.Hard == true,
		players = if scaling and scaling.Players then scaling.Players else 1,
		neutral = def.Neutral == true and scaling == nil,
		enraged = false,
		fled = false,
	}
	-- Barra amarilla en el cliente; Piel dura la lee DamageService.
	model:SetAttribute("Neutral", mob.neutral)
	if table.find(def.Passives or {}, "Tough") then
		model:SetAttribute("Toughness", MobData.PassiveRules.Tough.Reduction)
	end
	mob.humanoid.WalkSpeed = def.PatrolSpeed
	if def.SpawnShield then
		giveShield(mob, def.SpawnShield)
	end
	local aura = def.Aura
	if aura then
		-- Aro morado de la zona en el suelo: hasta dónde cura (no verde menta,
		-- que es la curación de los jugadores).
		local ring = Instance.new("Part")
		ring.Name = "AuraRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.15, aura.Radius * 2, aura.Radius * 2)
		ring.CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = if aura.Boost then Color3.fromRGB(235, 150, 50) else Color3.fromRGB(140, 70, 200)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.75
		ring.CanCollide = false
		ring.CanTouch = false
		ring.CanQuery = false
		ring.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body.root
		weld.Part1 = ring
		weld.Parent = ring
		ring.Parent = model
		if aura.Duration then
			mob.expiresAt = os.clock() + aura.Duration
		end
	end
	model.Parent = folder
	body.root:SetNetworkOwner(nil)
	mobs[model] = mob
	for _, listener in spawnListeners do
		task.spawn(listener, model, def, spawn)
	end

	model:GetAttributeChangedSignal("Health"):Connect(function()
		local health = model:GetAttribute("Health")
		if mob.state ~= "Dead" and typeof(health) == "number" and health <= 0 then
			onDeath(mob)
		end
	end)
	return mob
end

-- Solo en Studio: prueba de jefe de la Fase 2 (PLAN.md). Desde la barra de
-- comandos del servidor, ServerStorage.BossTrial:Invoke(acción):
--   "Spawn": quita al jefe de la arena y pone al Ogro de la Prueba (nivel 50).
--     Con un número, su daño (no el de sus ayudantes) se multiplica por él,
--     para buscar el número bueno sin reiniciar el Play.
--   "Report": resumen de la última pelea contra un jefe (también va a la consola).
--   "Restore": quita al de la prueba y vuelve a poner al jefe de la arena.
-- Todos los sitios de mobs del mundo (Data/World).
local function allSpawns(): { World.SpawnDef }
	local list = {}
	for _, subarea in World.Subareas do
		table.move(subarea.Spawns, 1, #subarea.Spawns, #list + 1, list)
	end
	return list
end

local function createTrialTool()
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "BossTrial"
	bindable.OnInvoke = function(action: string, damage: number?, level: number?): any
		if action == "Report" then
			return lastSummary
		end
		if action ~= "Spawn" and action ~= "Restore" then
			return nil
		end
		for _, mob in mobs do
			if mob.def.Boss then
				finishLog(mob, "quitado")
				for _, add in mob.adds do
					if add.state ~= "Dead" then
						despawn(add)
					end
				end
				despawn(mob)
			end
		end
		trialActive = action == "Spawn"
		if trialActive then
			-- Con `level`, el ogro pelea en ese nivel (prueba de un grupo de nivel bajo).
			local ogre = spawnMob(MobData.Mobs.TrialOgre, ArenaService.BossCenter, nil, level)
			if typeof(damage) == "number" then
				ogre.damageScale *= damage -- solo el ogro, no los goblins que llama
			end
			return "TrialOgre"
		end
		for _, spawn in allSpawns() do
			if MobData.Mobs[spawn.Mob].Boss and not spawnOccupied(spawn) then
				spawnMob(MobData.Mobs[spawn.Mob], spawn.Position, spawn)
			end
		end
		return "ClearingOgre"
	end
	bindable.Parent = ServerStorage
end

-- Avisa por cada jugador que gana la muerte de un mob con sitio (los mismos
-- que se llevan la XP, con sus compañeros de grupo cerca) o de mazmorra, con
-- la subárea del sitio (nil en una mazmorra) y la XP que le dio.
function MobService.OnKilled(listener: KillListener)
	table.insert(killListeners, listener)
end

-- Pone un mob suelto (sin sitio: no reaparece ni da XP, botín ni encargos) de
-- `level`, que sale a perseguir a `target` si lo hay. Con `home`, ese pasa a
-- ser su sitio y camina hacia él (los del evento van al molino). Lo usan las
-- emboscadas de las escoltas y las raíces (QuestService) y el evento (ZoneService).
function MobService.SpawnLoose(mobId: string, level: number, position: Vector3, target: Player?, home: Vector3?): Model
	local mob = spawnMob(MobData.Mobs[mobId], position, nil, level)
	if home then
		mob.home = Vector3.new(home.X, mob.home.Y, home.Z)
	end
	if target then
		aggro(mob, target)
	end
	return mob.model
end

-- Pone un mob de mazmorra de `level` con su escala (DungeonService): no
-- reaparece; su muerte la ganan los de `scaling.Recipients`.
function MobService.SpawnDungeon(mobId: string, level: number, position: Vector3, scaling: Scaling): Model
	return spawnMob(MobData.Mobs[mobId], position, nil, level, scaling).model
end

-- Cambia un mob común quieto de `zone` por uno de su sitio con `rank` (el Épico
-- y el Legendario de ZoneService), sin jugadores cerca para que nadie lo vea
-- saltar. Devuelve el mob nuevo y su sitio, o nil si no hay ninguno libre.
function MobService.Promote(zone: string, rank: MobRanks.Rank): (Model?, World.SpawnDef?)
	local roots: { BasePart } = {}
	for _, player in Players:GetPlayers() do
		local root = aliveRoot(player)
		if root then
			table.insert(roots, root)
		end
	end
	local free: { Mob } = {}
	for _, mob in mobs do
		local subarea = mob.spawn and World.Subareas[World.SubareaOfSpawn[mob.spawn]]
		if subarea and subarea.Zone == zone and mob.state == "Idle" and not mob.rank and MobRanks.Eligible(mob.def) then
			local clear = true
			for _, root in roots do
				clear = clear and flatDistance(root.Position, mob.root.Position) >= MobRanks.Timer.Clear
			end
			if clear then
				table.insert(free, mob)
			end
		end
	end
	if #free == 0 then
		return nil, nil
	end
	local chosen = free[rng:NextInteger(1, #free)]
	local spawn = chosen.spawn :: World.SpawnDef
	despawn(chosen)
	return spawnMob(MobData.Mobs[spawn.Mob], spawn.Position, spawn, nil, nil, rank).model, spawn
end

-- Solo en Studio: ServerStorage.MobRank:Invoke(mobId, rango, rasgos?) cambia el
-- primer mob vivo de ese Id (o ese modelo, si se da un Model) por uno con rango
-- ("Rare", "Epic", "Legendary"; nil: Normal) y, si se dan, esos rasgos
-- ({ "Venom", "Burst" }). Devuelve el modelo nuevo.
local function createRankTool()
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "MobRank"
	bindable.OnInvoke = function(which: string | Model, rank: MobRanks.Rank?, traits: { MobRanks.Trait }?): Model?
		for _, mob in mobs do
			local spawn = mob.spawn
			if spawn and (mob.def.Id == which or mob.model == which) and mob.state ~= "Dead" then
				despawn(mob)
				return spawnMob(MobData.Mobs[mob.def.Id], spawn.Position, spawn, nil, nil, rank, traits).model
			end
		end
		return nil
	end
	bindable.Parent = ServerStorage
end

-- Avisa cada vez que aparece un mob (con su sitio, o nil si es suelto).
function MobService.OnSpawned(listener: SpawnListener)
	table.insert(spawnListeners, listener)
end

-- Si el mob sigue vivo (false si murió o ya no está).
-- Habilidad que interrumpe (Data/Abilities, `Interrupt`): corta el hechizo
-- con barra o la curación canalizada del mob. Devuelve si cortó algo.
function MobService.Interrupt(model: Model): boolean
	local mob = mobs[model]
	if not mob or mob.state == "Dead" then
		return false
	end
	if mob.channel then
		cutChannel(mob)
		return true
	end
	return cutCast(mob)
end

function MobService.IsAlive(model: Model): boolean
	local mob = mobs[model]
	return mob ~= nil and mob.state ~= "Dead"
end

-- Quita un mob sin que muera (sin XP ni reaparición).
function MobService.Remove(model: Model)
	local mob = mobs[model]
	if mob then
		despawn(mob)
	end
end

-- Aura: cura a los de su familia cerca; con duración, se va sola (sin botín).
-- Escudo de fase: cuando cae la última raíz viva, el jefe deja de ser inmune,
-- corta lo que hacía y queda aturdido y más vulnerable un rato.
local function updateShield(mob: Mob, now: number)
	local shield = mob.shield :: { roots: { Mob }, stun: number, vulnerable: number, firstDeath: number? }
	local standing = 0
	for _, root in shield.roots do
		if root.state ~= "Dead" then
			standing += 1
		end
	end
	if standing > 0 then
		-- Difícil: una Raíz que queda sola más de 10 s se cura entera; hay que repartirse.
		if mob.hard and standing < #shield.roots then
			shield.firstDeath = shield.firstDeath or now
			if now - (shield.firstDeath :: number) > ROOT_HEAL_AFTER then
				shield.firstDeath = now
				for _, root in shield.roots do
					if root.state ~= "Dead" then
						root.model:SetAttribute("Health", root.model:GetAttribute("MaxHealth"))
					end
				end
			end
		end
		return
	end
	mob.shield = nil
	mob.model:SetAttribute("Evading", false)
	mob.model:SetAttribute("Shielded", nil)
	mob.model:SetAttribute("DamageTakenMult", shield.vulnerable)
	mob.stunUntil = now + shield.stun
	mob.token += 1 -- corta el ataque en curso
	mob.humanoid.AutoRotate = true
	mob.state = "Chase"
	stop(mob)
end

local function updateAura(mob: Mob, now: number)
	local aura = mob.def.Aura :: MobData.AuraDef
	if mob.expiresAt and now >= mob.expiresAt then
		despawn(mob)
		return
	end
	local center = mob.root.Position
	for _, other in mobs do
		if
			other ~= mob
			and other.state ~= "Dead"
			and other.def.Family == aura.Family
			and flatDistance(other.root.Position, center) <= aura.Radius
		then
			local health = other.model:GetAttribute("Health")
			-- A los jefes no: un 4% de su vida por segundo es demasiado, y mientras
			-- son inmunes (escudo de Krag) el grupo no puede devolvérselo. Los que
			-- curan a un jefe son los `Healers` de su fase.
			if
				aura.Heal > 0
				and not other.def.Boss
				and typeof(health) == "number"
				and health > 0
				and health < other.maxHealth
			then
				other.model:SetAttribute(
					"Health",
					math.min(other.maxHealth, health + other.maxHealth * aura.Heal * TICK)
				)
			end
			-- Tambor de guerra: más daño a los de la familia mientras estén cerca.
			if aura.Boost then
				other.model:SetAttribute("BoostAmount", aura.Boost)
				other.model:SetAttribute("BoostUntil", now + TICK * 3)
			end
		end
	end
end

-- Escudo que absorbe: se rompe (aturde y deja vulnerable) o se acaba (cura y
-- estalla); el escudo de un aliado solo desaparece.
local function updateAbsorb(mob: Mob, now: number)
	local absorb = mob.absorb
	if not absorb then
		return
	end
	local hp = mob.model:GetAttribute("ShieldHP")
	local broken = typeof(hp) ~= "number" or hp <= 0
	local expired = now >= absorb.expires
	if not (broken or expired) then
		return
	end
	local spec = absorb.spec
	clearAbsorb(mob)
	if broken then
		if spec.BreakCue then
			cue(mob, "ShieldBroken", { Cue = spec.BreakCue })
		end
		if spec.Stun then
			mob.stunUntil = now + spec.Stun
			mob.model:SetAttribute("DamageTakenMult", spec.Vulnerable)
			interrupt(mob)
		end
	else
		if spec.Heal then
			healMob(mob, spec.Heal)
		end
		if spec.Blast and mob.hard then
			blast(mob, spec.Blast)
		end
	end
end

-- Cosas que corren cada tick además de la IA: escudo, canalización, ayudantes
-- que curan y vínculo de ankh.
local function updateExtras(mob: Mob, now: number)
	updateAbsorb(mob, now)
	if mob.channel and Status.IsFrozen(mob.model) then
		cutChannel(mob)
	end
	if mob.cast and Status.IsFrozen(mob.model) then
		cutCast(mob)
	end
	local healers = mob.healers
	if healers then
		local alive, dead = 0, 0
		for _, slot in healers.slots do
			local add = slot.mob
			if add and add.state ~= "Dead" then
				alive += 1
				healMob(mob, healers.def.Heal * TICK)
			else
				dead += 1
			end
		end
		-- Difícil: si el otro sacerdote vive más de 10 s después de la muerte del
		-- primero, el caído se revive (hay que matarlos casi a la vez).
		if mob.hard and alive > 0 and dead > 0 and #healers.slots > 1 then
			healers.firstDeath = healers.firstDeath or now
			if now - (healers.firstDeath :: number) > HEALER_REVIVE_AFTER then
				healers.firstDeath = nil
				for _, slot in healers.slots do
					if not slot.mob or slot.mob.state == "Dead" then
						slot.mob = spawnHealer(mob, healers.def, slot.offset)
					end
				end
			end
		else
			healers.firstDeath = nil
		end
	end
	-- Si el vínculo dura todo su tiempo, la momia se disuelve y la sacerdotisa
	-- se cura (ficha de la Sacerdotisa Momia).
	local link = mob.link
	if link and (link.add.state == "Dead" or now >= link.expires) then
		mob.link = nil
		mob.model:SetAttribute("DamageReduction", nil)
		if link.add.state ~= "Dead" then
			despawn(link.add)
			healMob(mob, LINK_HEAL)
		end
	end
end

local updaters: { [State]: (Mob, number) -> () } = {
	Idle = updateIdle,
	Chase = updateChase,
	Return = updateReturn,
}

function MobService:Start()
	cueRemote = Remotes.Event("MobCue")
	knockbackRemote = Remotes.Event("Knockback")
	HazardService.SetMobSource(function(position, radius)
		local found = {}
		for model, mob in mobs do
			if mob.state ~= "Dead" and flatDistance(mob.root.Position, position) <= radius then
				table.insert(found, model)
			end
		end
		return found
	end)
	local existing = workspace:FindFirstChild("Enemies")
	folder = if existing and existing:IsA("Folder") then existing else Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace

	DamageService.OnDamaged(function(target, dealt, source, threat)
		local mob = mobs[target]
		if mob and source then
			mob.attackers[source] = true
			if mob.log then
				FightLog.Damage(mob.log, source, dealt)
			end
			Threat.Add(mob.threat, source, dealt * ThreatData.PerDamage * threatMultiplier(source) * threat)
			if mob.state == "Idle" then
				aggro(mob, source)
			end
		end
		local channel = mob and mob.channel
		if mob and channel then
			channel.damage += dealt
			if channel.damage >= channel.limit then
				cutChannel(mob)
			end
		end
		if mob then
			checkPassives(mob, source)
		end
	end)

	-- Curar a alguien que pelea con un enemigo da amenaza al que cura en ese enemigo.
	DamageService.OnHealed(function(character, healed, source)
		local healedPlayer = Players:GetPlayerFromCharacter(character)
		if not source or not healedPlayer then
			return
		end
		for _, mob in mobs do
			if (mob.state == "Chase" or mob.state == "Attack") and Threat.Has(mob.threat, healedPlayer) then
				Threat.Add(mob.threat, source, healed * ThreatData.PerHeal * threatMultiplier(source))
				if mob.log then
					FightLog.Heal(mob.log, source, healed)
				end
			end
		end
	end)

	-- Registro de jefes: daño recibido y muertes de los que pelean con él.
	DamageService.OnPlayerHurt(function(character, amount)
		local player = Players:GetPlayerFromCharacter(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not player then
			return
		end
		for _, mob in mobs do
			local log = mob.log
			if log and Threat.Has(mob.threat, player) then
				FightLog.Hurt(log, player, amount)
				if humanoid and humanoid.Health <= 0 then
					FightLog.Death(log, player)
				end
			end
		end
	end)

	if RunService:IsStudio() then
		createTrialTool()
		createRankTool()
	end

	-- En un servidor de mazmorra solo están los mobs de la partida.
	if not ServerRole.Dungeon then
		for _, spawn in allSpawns() do
			spawnMob(MobData.Mobs[spawn.Mob], spawn.Position, spawn)
		end
	end

	while true do
		task.wait(TICK)
		local now = os.clock()
		local list: { Mob } = {}
		for _, mob in mobs do
			table.insert(list, mob)
		end
		updateCocoons(now)
		updateVenoms(now)
		for _, mob in list do
			if mob.def.Aura and mob.state ~= "Dead" then
				pcall(updateAura, mob, now)
			end
			if mob.shield and mob.state ~= "Dead" then
				updateShield(mob, now)
			end
			if mob.state ~= "Dead" then
				pcall(updateExtras, mob, now)
			end
			-- Cayó bajo el suelo: vuelve a su sitio en cualquier estado (antes de
			-- que Roblox le borre la raíz por la altura de caída).
			if mob.state ~= "Dead" and mob.state ~= "Return" and mob.root.Position.Y < mob.home.Y - FALL_DEPTH then
				startReturn(mob)
			end
			local update = updaters[mob.state]
			if update and mob.model.Parent then
				local ok, err = pcall(update, mob, now)
				if not ok then
					warn(`[MobService] {mob.def.Id}: {err}`)
				end
			end
		end
	end
end

return MobService
