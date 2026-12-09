--!strict
-- Lo de cada zona que no son mobs ni encargos (fichas/zonas/bosque-sombrio.md):
--   * Élites: al aparecer uno con sitio, aviso a los jugadores de su zona.
--   * Rangos (Data/MobRanks): un Épico por zona con su espera; a veces sale un
--     Legendario en su lugar, con aviso a toda la zona.
--   * Cofres escondidos (World.Chests): prompt en la tapa; cada uno se abre
--     una vez por cuenta (perfil, Chests) y da su oro. El cliente lo apaga para
--     quien ya lo abrió o no cumple `Requires` (ChestSync).
--   * Eventos de zona (Data/ZoneEvents): cada `Interval` avisa, salen las
--     oleadas hacia el objetivo (el molino) y al terminar reparte las medallas
--     por participación. El estado va en atributos de
--     ReplicatedStorage.ZoneEvents.<Id> (llega aunque el objetivo no esté
--     cargado por el streaming) para el panel del cliente (ZoneController):
--     Zone, State ("Warning" o "Active"), At (hora del servidor en que empieza
--     o termina), Health, MaxHealth, Wave y Waves.
-- Solo en Studio: ServerStorage.ZoneEvent:Invoke("Start" | "Now" | "Stop" | "Waves")
-- adelanta el evento (con o sin el aviso), lo corta o suelta todas las oleadas;
-- "Rank" adelanta el Épico (o Legendario) de cada zona.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local MobRanks = require(ReplicatedStorage.Shared.Data.MobRanks)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local World = require(ReplicatedStorage.Shared.Data.World)
local ZoneEvents = require(ReplicatedStorage.Shared.Data.ZoneEvents)
local ArenaService = require(script.Parent.ArenaService)
local HazardService = require(script.Parent.HazardService)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local MobService = require(script.Parent.MobService)
local ServerRole = require(script.Parent.Parent.ServerRole)

local FLAT = Vector3.new(1, 0, 1)
local TICK = 0.5
local CHEST_DISTANCE = 8
local CHEST_SLACK = 4
-- Jugadores a esta distancia del objetivo cuentan para el nivel de los mobs
-- y para los puntos de curación.
local EVENT_AREA = 150
-- Los goblins se juntan de este lado del molino (hacia el bosque).
local SIEGE_SPREAD = 8
-- Botín del cofre del evento cuando toca una pieza.
local EVENT_LOOT = { Chance = 1, Rarities = { Common = 50, Rare = 50 } }

local ZoneService = {}

local noticeRemote: RemoteEvent
local chestRemote: RemoteEvent
local rng = Random.new()

type Run = {
	def: ZoneEvents.EventDef,
	status: Configuration, -- atributos que lee el cliente
	phase: "Idle" | "Warning" | "Active",
	nextAt: number, -- os.clock en que empieza el próximo
	startedAt: number,
	elapsed: number,
	healths: { number }, -- vida de cada objetivo (uno, o las 3 carretas)
	nextGust: number,
	level: number,
	mobs: { Model },
	scores: { [Player]: number },
}
local runs: { Run } = {}

-- Épico (o Legendario) de cada zona: el que está vivo o cuándo sale el próximo.
type RankClock = { model: Model?, nextAt: number }
local rankClocks: { [string]: RankClock } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Aviso a un jugador: `keys` son argumentos que el cliente traduce (Mob.<Id>...).
local function notify(player: Player, key: string, args: { [string]: any }?, keys: { [string]: string }?)
	noticeRemote:FireClient(player, key, args or {}, keys or {})
end

local function notifyZone(zone: string, key: string, args: { [string]: any }?, keys: { [string]: string }?)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Zone") == zone then
			notify(player, key, args, keys)
		end
	end
end

-- Cofres -------------------------------------------------------------------

local function syncChests(player: Player)
	local data = DataService.Get(player)
	if data then
		chestRemote:FireClient(player, data.Chests)
	end
end

local function countOpened(chests: { [string]: boolean }): number
	local count = 0
	for id in chests do
		if World.Chests[id] then
			count += 1
		end
	end
	return count
end

local function openChest(player: Player, chestDef: World.ChestDef)
	local data = DataService.Get(player)
	local root = rootOf(player)
	if not data or not root or data.Chests[chestDef.Id] then
		return
	end
	if chestDef.Requires and not data.Quests.Done[chestDef.Requires] then
		return
	end
	local lid = ArenaService.Chests[chestDef.Id]
	if ((root.Position - lid.Position) * FLAT).Magnitude > CHEST_DISTANCE + CHEST_SLACK then
		return
	end
	data.Chests[chestDef.Id] = true
	DataService.AddGold(player, chestDef.Gold)
	local total = 0
	for _ in World.Chests do
		total += 1
	end
	notify(player, "Chest.Opened", { gold = chestDef.Gold, found = countOpened(data.Chests), total = total })
	syncChests(player)
end

local function buildChestPrompts()
	for id, lid in ArenaService.Chests do
		local chestDef = World.Chests[id]
		local prompt = Instance.new("ProximityPrompt")
		-- El cliente pone el texto en su idioma y lo apaga si ya lo abrió.
		prompt:SetAttribute("TextKey", "Chest.Prompt")
		prompt:SetAttribute("ObjectKey", "Chest.Object")
		prompt.ActionText = ""
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = CHEST_DISTANCE
		prompt.RequiresLineOfSight = false
		prompt.Parent = lid
		prompt.Triggered:Connect(function(player)
			openChest(player, chestDef)
		end)
	end
end

-- Eventos de zona ------------------------------------------------------------

local function targetsOf(def: ZoneEvents.EventDef): { Vector3 }
	return def.Targets or { def.Target }
end

-- Vida total de los objetivos que quedan.
local function totalHealth(run: Run): number
	local total = 0
	for _, health in run.healths do
		total += math.max(0, health)
	end
	return total
end

local function freshHealths(def: ZoneEvents.EventDef): { number }
	local list = {}
	for _ = 1, #targetsOf(def) do
		table.insert(list, def.TargetHealth)
	end
	return list
end

local function setState(run: Run, state: string?, at: number?)
	local status = run.status
	status:SetAttribute("Zone", run.def.Zone)
	status:SetAttribute("State", state)
	status:SetAttribute("At", at)
	status:SetAttribute("Health", math.ceil(totalHealth(run)))
	status:SetAttribute("MaxHealth", run.def.TargetHealth * #targetsOf(run.def))
	status:SetAttribute("Waves", #run.def.Waves)
end

-- Jugadores de la zona del evento cerca del objetivo.
local function playersNear(run: Run): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if
			root
			and player:GetAttribute("Zone") == run.def.Zone
			and ((root.Position - run.def.Target) * FLAT).Magnitude <= EVENT_AREA
		then
			table.insert(list, player)
		end
	end
	return list
end

local function spawnWave(run: Run, index: number)
	local def = run.def
	local wave = def.Waves[index]
	local n = 0
	for _, group in wave.Mobs do
		for _ = 1, group.Count do
			n += 1
			local from = def.Spawns[(n - 1) % #def.Spawns + 1]
				+ Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
			-- Cada uno va a un objetivo en pie (por turno entre los que quedan).
			local alive = {}
			for slot, standing in targetsOf(def) do
				if run.healths[slot] > 0 then
					table.insert(alive, standing)
				end
			end
			local target = if #alive > 0 then alive[(n - 1) % #alive + 1] else def.Target
			local spread = if #targetsOf(def) > 1 then SIEGE_SPREAD * 0.5 else SIEGE_SPREAD
			local toward = ((from - target) * FLAT).Unit
			local home = target
				+ toward * (spread + rng:NextNumber(0, 4))
				+ toward:Cross(Vector3.yAxis) * rng:NextNumber(-spread, spread)
			local model = MobService.SpawnLoose(group.Mob, run.level, from, nil, home)
			model:SetAttribute("Event", def.Id)
			table.insert(run.mobs, model)
		end
	end
	run.status:SetAttribute("Wave", index)
end

-- Una franja de arena cruza el oasis de lado a lado (ráfaga de la tormenta):
-- avisa, y al llenarse hace daño y empuja a lo largo de su dirección.
local function gust(run: Run)
	local spec = run.def.Gust
	if not spec then
		return
	end
	local center = run.def.Target
	local z = center.Z + rng:NextNumber(-spec.Depth, spec.Depth) * 0.6
	local forward = if rng:NextInteger(0, 1) == 0 then 1 else -1
	local scale = Progression.PowerScale(run.level)
	-- El cliente suena la ráfaga al cambiar este contador (ZoneController).
	run.status:SetAttribute("Gusts", (run.status:GetAttribute("Gusts") or 0) + 1)
	HazardService.Add({
		Kind = "Strip",
		Position = Vector3.new(center.X, center.Y, z),
		Direction = Vector3.xAxis * forward,
		Length = spec.Length,
		Width = spec.Width,
		Arm = spec.Warn,
		Life = 1,
		Damage = spec.Damage * scale,
		Push = spec.Push,
		Level = run.level,
		Impact = "Heavy",
		Group = run.status,
	})
end

local function startEvent(run: Run)
	local def = run.def
	local levels = {}
	for _, player in playersNear(run) do
		local level = player:GetAttribute("Level")
		if typeof(level) == "number" then
			table.insert(levels, level)
		end
	end
	run.phase = "Active"
	run.startedAt = os.clock()
	run.elapsed = 0
	run.level = ZoneEvents.MobLevel(def, levels)
	run.healths = freshHealths(def)
	run.nextGust = if def.Gust then def.Gust.Interval else math.huge
	run.mobs = {}
	run.scores = {}
	setState(run, "Active", workspace:GetServerTimeNow() + def.Duration)
	notifyZone(def.Zone, `Event.{def.Id}.Start`)
	for _, index in ZoneEvents.WavesBetween(def, -1, 0) do
		spawnWave(run, index)
	end
end

local function rewardPlayers(run: Run, saved: boolean)
	local best = 0
	for _, score in run.scores do
		best = math.max(best, score)
	end
	for player, score in run.scores do
		if player.Parent == Players then
			local tier = ZoneEvents.Tier(score, best, saved)
			if tier then
				local reward = run.def.Rewards[tier]
				local xp = ZoneEvents.RewardXp(run.def, tier)
				DataService.AddXP(player, xp)
				DataService.AddGold(player, reward.Gold)
				if rng:NextNumber() < reward.ItemChance then
					InventoryService.RollLootFrom(player, EVENT_LOOT, run.level, run.def.Id)
				end
				notify(player, "Event.Reward", { xp = xp, gold = reward.Gold }, { tier = `Event.Tier.{tier}` })
			else
				notify(player, "Event.NoReward")
			end
		end
	end
end

local function finishEvent(run: Run, saved: boolean)
	for _, model in run.mobs do
		MobService.Remove(model)
	end
	run.mobs = {}
	notifyZone(run.def.Zone, `Event.{run.def.Id}.{if saved then "Saved" else "Lost"}`)
	rewardPlayers(run, saved)
	run.scores = {}
	run.phase = "Idle"
	run.nextAt = os.clock() + run.def.Interval
	setState(run, nil, nil)
	run.status:SetAttribute("Wave", nil)
end

local function stepEvent(run: Run, dt: number)
	local def = run.def
	local before = run.elapsed
	run.elapsed = os.clock() - run.startedAt
	for _, index in ZoneEvents.WavesBetween(def, before, run.elapsed) do
		spawnWave(run, index)
	end
	for i = #run.mobs, 1, -1 do
		if not MobService.IsAlive(run.mobs[i]) then
			table.remove(run.mobs, i)
		end
	end
	-- Asedio: cada mob del evento junto a un objetivo le quita vida.
	for _, model in run.mobs do
		local root = model.PrimaryPart
		if root then
			for index, target in targetsOf(def) do
				if run.healths[index] > 0 and ((root.Position - target) * FLAT).Magnitude <= def.SiegeRange then
					run.healths[index] -= def.SiegeDamage * dt
				end
			end
		end
	end
	if def.Gust and run.elapsed >= run.nextGust then
		run.nextGust += def.Gust.Interval
		gust(run)
	end
	local health = totalHealth(run)
	run.status:SetAttribute("Health", math.ceil(health))
	local lastWave = def.Waves[#def.Waves].At
	if health <= 0 or run.elapsed >= def.Duration then
		finishEvent(run, false)
	elseif run.elapsed >= lastWave and #run.mobs == 0 then
		finishEvent(run, true)
	end
end

local function stepRun(run: Run, dt: number)
	local now = os.clock()
	if run.phase == "Idle" and now >= run.nextAt - run.def.Warning then
		run.phase = "Warning"
		local startsIn = math.max(0, run.nextAt - now)
		setState(run, "Warning", workspace:GetServerTimeNow() + startsIn)
		notifyZone(run.def.Zone, `Event.{run.def.Id}.Warning`, { seconds = math.ceil(startsIn) })
	elseif run.phase == "Warning" and now >= run.nextAt then
		startEvent(run)
	elseif run.phase == "Active" then
		stepEvent(run, dt)
	end
end

local function addScore(run: Run, player: Player, points: number)
	if run.phase == "Active" and points > 0 then
		run.scores[player] = (run.scores[player] or 0) + points
	end
end

local function watchScores()
	DamageService.OnDamaged(function(target, dealt, source)
		local eventId = target:GetAttribute("Event")
		if not source or typeof(eventId) ~= "string" then
			return
		end
		for _, run in runs do
			if run.def.Id == eventId then
				local isBanner = target:GetAttribute("MobId") == run.def.BannerMob
				addScore(run, source, if isBanner then run.def.Points.BannerHit else dealt * run.def.Points.Damage)
			end
		end
	end)
	DamageService.OnHealed(function(character, healed, source)
		local healedPlayer = Players:GetPlayerFromCharacter(character)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not source or healedPlayer == source or not root or not root:IsA("BasePart") then
			return
		end
		for _, run in runs do
			if ((root.Position - run.def.Target) * FLAT).Magnitude <= EVENT_AREA then
				addScore(run, source, healed * run.def.Points.Heal)
			end
		end
	end)
end

local function createDevTool()
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "ZoneEvent"
	bindable.OnInvoke = function(action: string): any
		if action == "Rank" then
			for _, clock in rankClocks do
				clock.nextAt = 0
			end
		end
		for _, run in runs do
			if action == "Start" and run.phase == "Idle" then
				run.nextAt = os.clock() + run.def.Warning
			elseif action == "Now" and run.phase ~= "Active" then
				run.nextAt = os.clock()
				run.phase = "Warning"
			elseif action == "Stop" and run.phase == "Active" then
				finishEvent(run, false)
			elseif action == "Waves" and run.phase == "Active" then
				-- Las oleadas que faltan, de golpe (para probar la última).
				for index = (run.status:GetAttribute("Wave") or 0) + 1, #run.def.Waves do
					spawnWave(run, index)
				end
			end
		end
		return action
	end
	bindable.Parent = ServerStorage
end

-- Élites ---------------------------------------------------------------------

local function onSpawned(_model: Model, def: any, spawn: World.SpawnDef?)
	if not def.Elite or not spawn then
		return
	end
	local subareaId = World.SubareaOfSpawn[spawn]
	local subarea = subareaId and World.Subareas[subareaId]
	if subarea then
		notifyZone(subarea.Zone, "Elite.Spawned", nil, { name = `Mob.{def.Id}`, subarea = `Subarea.{subarea.Id}` })
	end
end

-- Rangos con espera ------------------------------------------------------------

local function stepRank(zone: string, clock: RankClock, now: number)
	local timer = MobRanks.Timer
	if clock.model then
		if not MobService.IsAlive(clock.model) then
			clock.model = nil
			clock.nextAt = now + timer.Interval
		end
		return
	end
	if now < clock.nextAt then
		return
	end
	local rank: MobRanks.Rank = if rng:NextNumber() < timer.Legendary then "Legendary" else "Epic"
	local model, spawn = MobService.Promote(zone, rank)
	if not model or not spawn then
		clock.nextAt = now + 10 -- no hay ninguno libre: prueba otra vez en un rato
		return
	end
	clock.model = model
	if rank == "Legendary" then
		notifyZone(
			zone,
			"MobRank.Spawned",
			nil,
			{ name = `Mob.{spawn.Mob}`, subarea = `Subarea.{World.SubareaOfSpawn[spawn]}` }
		)
	end
end

function ZoneService:Start()
	noticeRemote = Remotes.Event("ZoneNotice")
	chestRemote = Remotes.Event("ChestSync")

	buildChestPrompts()
	DataService.OnLoaded(syncChests)

	MobService.OnSpawned(onSpawned)

	local statusFolder = Instance.new("Folder")
	statusFolder.Name = "ZoneEvents"
	statusFolder.Parent = ReplicatedStorage
	-- En un servidor de mazmorra no hay eventos de zona.
	for _, def in if ServerRole.Dungeon then {} else ZoneEvents.List do
		local status = Instance.new("Configuration")
		status.Name = def.Id
		status.Parent = statusFolder
		table.insert(runs, {
			def = def,
			status = status,
			phase = "Idle",
			nextAt = os.clock() + def.Interval,
			startedAt = 0,
			elapsed = 0,
			healths = freshHealths(def),
			nextGust = math.huge,
			level = def.MinLevel,
			mobs = {},
			scores = {},
		})
	end
	if not ServerRole.Dungeon then
		for zone in World.Zones do
			rankClocks[zone] = { nextAt = os.clock() + MobRanks.Timer.First }
		end
	end
	watchScores()
	if RunService:IsStudio() then
		createDevTool()
	end

	while true do
		local dt = task.wait(TICK)
		for zone, clock in rankClocks do
			stepRank(zone, clock, os.clock())
		end
		for _, run in runs do
			local ok, err = pcall(stepRun, run, dt)
			if not ok then
				warn(`[ZoneService] {run.def.Id}: {err}`)
			end
		end
	end
end

return ZoneService
