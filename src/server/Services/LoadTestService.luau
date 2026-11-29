--!strict
-- Prueba de carga de la Fase 1 (ESTADO.md: 1 hora con varios clientes y bots
-- que simulan 30 jugadores). Solo en Studio.
--
-- Cada bot es un personaje R15 en el servidor que va hacia un mob y le pega con
-- el ataque básico de una clase: el daño pasa por DamageService (los números
-- llegan a los clientes en sus lotes) y la señal del ataque va a todos los
-- clientes por CombatCue, como la de un jugador. Además tiene datos de prueba
-- que ganan XP y botín, guardados en un DataStore aparte ("LoadTest") con más
-- frecuencia que el guardado automático de ProfileStore, y anota el botín en el
-- registro del inventario con un Id negativo. No usa ProfileStore: cada sesión
-- abre una suscripción de MessagingService y el límite por servidor depende de
-- los jugadores reales (5 + 2 por jugador), no de los bots.
-- Los mobs no persiguen a los bots: no son jugadores (el daño sin jugador no da
-- amenaza ni recompensas).
--
-- Mientras corre mide cada 5 s los cuadros del servidor, la memoria, lo que
-- manda por red y los avisos y errores de la consola. Desde la barra de comandos
-- del servidor, en Play:
--   local LoadTest = game.ServerStorage.LoadTest
--   LoadTest:Invoke("Start", 30) -- 30 bots
--   print(LoadTest:Invoke("Report")) -- resumen hasta ahora
--   LoadTest:Invoke("Stop")

local DataStoreService = game:GetService("DataStoreService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Stats = game:GetService("Stats")

local Feedback = require(ReplicatedStorage.Shared.Data.Feedback)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DamageService = require(script.Parent.DamageService)
local InventoryLogService = require(script.Parent.InventoryLogService)

local STORE_NAME = "LoadTest"
local SAMPLE_EVERY = 5
local DATA_EVERY = 20 -- cada cuánto gana XP y botín un bot
local SAVE_EVERY = 60 -- cada cuánto guarda (ProfileStore guarda solo cada 300 s)
local DAMAGE = 3 -- por golpe: los mobs tardan en morir y hay pelea para mirar

-- Ataques básicos que usan los bots, uno por clase.
type BotClass = { Class: string, Cues: { string }, Impact: string, Range: number, Every: number }
local CLASSES: { BotClass } = {
	{
		Class = "Warrior",
		Cues = { "WarriorCombo1", "WarriorCombo2", "WarriorCombo3" },
		Impact = "Melee",
		Range = 5,
		Every = 0.6,
	},
	{ Class = "Paladin", Cues = { "PaladinCombo1", "PaladinCombo2" }, Impact = "Holy", Range = 5, Every = 0.7 },
	{ Class = "Ranger", Cues = { "RangerShot" }, Impact = "Arrow", Range = 24, Every = 0.8 },
	{ Class = "Mage", Cues = { "MagicBolt" }, Impact = "Arcane", Range = 22, Every = 0.9 },
	{ Class = "Priest", Cues = { "LightRay" }, Impact = "Holy", Range = 22, Every = 0.9 },
	{ Class = "Warlock", Cues = { "ShadowBolt" }, Impact = "Shadow", Range = 22, Every = 0.9 },
}

type Bot = {
	index: number,
	userId: number, -- negativo
	class: BotClass,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	target: Model?,
	nextHit: number,
	nextData: number,
	nextSave: number,
	lastPosition: Vector3,
	stuckSince: number,
	combo: number,
	data: { Level: number, XP: number, Inventory: { Items.Item } },
}

type Sample = { time: number, fps: number, worstFrame: number, memory: number, sendKbps: number }

local LoadTestService = {}

local rng = Random.new()
local running = false
local bots: { Bot } = {}
local folder: Folder? = nil
local store: DataStore? = nil
local samples: { Sample } = {}
local startedAt = 0
local warnings = 0
local errors = 0
local firstMessages: { string } = {}
local saves = 0
local saveFailures = 0
local hits = 0
local itemsGiven = 0
local logConnection: RBXScriptConnection? = nil

local function aliveMobs(): { Model }
	local list = {}
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then
		return list
	end
	for _, model in enemies:GetChildren() do
		local health = model:GetAttribute("Health")
		if model:IsA("Model") and typeof(health) == "number" and health > 0 then
			table.insert(list, model)
		end
	end
	return list
end

local function pickTarget(bot: Bot)
	local mobs = aliveMobs()
	-- Repartidos: cada bot prefiere "su" mob, para que no vayan todos al mismo.
	bot.target = if #mobs > 0 then mobs[(bot.index - 1) % #mobs + 1] else nil
end

local function makeBot(index: number): Bot?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn(`[LoadTest] No se pudo crear el bot {index}: {model}`)
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Name = `Bot{index}`
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local angle = index / 30 * math.pi * 2
	model:PivotTo(CFrame.new(math.cos(angle) * 20, 5, -60 + math.sin(angle) * 20))
	model.Parent = folder
	root:SetNetworkOwner(nil)
	return {
		index = index,
		userId = -index,
		class = CLASSES[(index - 1) % #CLASSES + 1],
		model = model,
		humanoid = humanoid,
		root = root,
		target = nil,
		nextHit = 0,
		nextData = os.clock() + rng:NextNumber(0, DATA_EVERY),
		nextSave = os.clock() + rng:NextNumber(0, SAVE_EVERY),
		lastPosition = root.Position,
		stuckSince = os.clock(),
		combo = 0,
		data = { Level = 1, XP = 0, Inventory = {} },
	}
end

local function save(bot: Bot)
	local target = store
	if not target then
		return
	end
	local ok, err = pcall(function()
		target:UpdateAsync(`Bot_{bot.index}`, function()
			return bot.data
		end)
	end)
	if ok then
		saves += 1
	else
		saveFailures += 1
		warn(`[LoadTest] No se pudo guardar el bot {bot.index}: {err}`)
	end
end

-- Lo que hace un jugador con sus datos: XP y botín que entra (y sale si se llena).
local function playData(bot: Bot)
	local data = bot.data
	data.XP += rng:NextInteger(20, 60)
	local loot = MobData.Mobs.GoblinRaider and MobData.Mobs.GoblinRaider.Loot
	if loot then
		local item = Items.Roll(loot, math.max(1, data.Level), bot.class.Class, rng)
		item.Id = `LoadTest-{bot.index}-{itemsGiven}`
		if #data.Inventory >= Items.InventorySize then
			table.remove(data.Inventory, 1)
		end
		table.insert(data.Inventory, item)
		InventoryLogService.RecordUser(bot.userId, "Loot", item, "LoadTest")
		itemsGiven += 1
	end
end

local cueRemote: RemoteEvent

local function step(bot: Bot, now: number)
	if bot.humanoid.Health <= 0 or not bot.model.Parent then
		return
	end
	local target = bot.target
	if not target or not target.Parent or (target:GetAttribute("Health") :: number? or 0) <= 0 then
		pickTarget(bot)
		target = bot.target
	end
	if now >= bot.nextData then
		bot.nextData = now + DATA_EVERY
		playData(bot)
	end
	if now >= bot.nextSave then
		bot.nextSave = now + SAVE_EVERY
		task.spawn(save, bot)
	end
	if not target then
		return
	end
	local goal = target:GetPivot().Position
	local offset = bot.root.Position - goal
	local distance = offset.Magnitude
	-- Caminan en línea recta: si una pared los traba 3 s, se los acerca al mob
	-- (en la prueba importa la carga, no que encuentren el camino).
	if (bot.root.Position - bot.lastPosition).Magnitude > 1 or distance <= bot.class.Range then
		bot.lastPosition = bot.root.Position
		bot.stuckSince = now
	elseif now - bot.stuckSince > 3 then
		local angle = rng:NextNumber(0, math.pi * 2)
		local spot = goal + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (bot.class.Range - 1)
		bot.model:PivotTo(CFrame.new(spot + Vector3.new(0, 3, 0)))
		bot.lastPosition = spot
		bot.stuckSince = now
	end
	if distance > bot.class.Range then
		-- Se acerca hasta quedar a su alcance, del lado en que viene.
		local direction = if distance > 0.1 then offset.Unit else Vector3.xAxis
		bot.humanoid:MoveTo(goal + direction * (bot.class.Range - 1))
		return
	end
	bot.humanoid:MoveTo(bot.root.Position)
	if now < bot.nextHit then
		return
	end
	bot.nextHit = now + bot.class.Every
	bot.combo = bot.combo % #bot.class.Cues + 1
	bot.root.CFrame = CFrame.lookAt(bot.root.Position, Vector3.new(goal.X, bot.root.Position.Y, goal.Z))
	cueRemote:FireAllClients(bot.model, bot.class.Cues[bot.combo], target)
	DamageService.Apply(target, DAMAGE, rng:NextNumber() < 0.1, nil, { Impact = bot.class.Impact })
	hits += 1
end

local function sampleLoop()
	local frames = 0
	local worst = 0
	local windowStart = os.clock()
	local connection = RunService.Heartbeat:Connect(function(dt)
		frames += 1
		worst = math.max(worst, dt)
	end)
	while running do
		task.wait(SAMPLE_EVERY)
		local now = os.clock()
		table.insert(samples, {
			time = now - startedAt,
			fps = frames / (now - windowStart),
			worstFrame = worst,
			memory = Stats:GetTotalMemoryUsageMb(),
			sendKbps = Stats.DataSendKbps,
		})
		frames = 0
		worst = 0
		windowStart = now
	end
	connection:Disconnect()
end

local function report(): string
	if #samples == 0 then
		return if running then "[LoadTest] Corriendo, todavía sin muestras (cada 5 s)" else "[LoadTest] Sin datos"
	end
	local fpsSum, fpsMin, worstFrame, memMax, sendSum, sendMax = 0, math.huge, 0, 0, 0, 0
	for _, s in samples do
		fpsSum += s.fps
		fpsMin = math.min(fpsMin, s.fps)
		worstFrame = math.max(worstFrame, s.worstFrame)
		memMax = math.max(memMax, s.memory)
		sendSum += s.sendKbps
		sendMax = math.max(sendMax, s.sendKbps)
	end
	local last = samples[#samples]
	local lines = {
		`[LoadTest] {math.floor(last.time / 60)} min {math.floor(last.time % 60)} s, {#bots} bots, {#Players:GetPlayers()} jugadores`,
		string.format(
			"Servidor: %.1f cuadros/s de promedio, %.1f el peor tramo de 5 s, cuadro más largo %.0f ms",
			fpsSum / #samples,
			fpsMin,
			worstFrame * 1000
		),
		string.format(
			"Memoria (de todo Studio): %.0f MB al empezar, %.0f ahora, %.0f máximo",
			samples[1].memory,
			last.memory,
			memMax
		),
		string.format("Red (servidor manda): %.0f kbps de promedio, %.0f máximo", sendSum / #samples, sendMax),
		`Golpes de bots: {hits}; botín de prueba: {itemsGiven}; guardados: {saves}, fallidos: {saveFailures}`,
		`Consola: {warnings} avisos, {errors} errores`,
	}
	for _, message in firstMessages do
		table.insert(lines, "  " .. message)
	end
	return table.concat(lines, "\n")
end

local function stop()
	if not running then
		return
	end
	running = false
	if logConnection then
		logConnection:Disconnect()
		logConnection = nil
	end
	for _, bot in bots do
		task.spawn(save, bot)
		InventoryLogService.Release(bot.userId)
		bot.model:Destroy()
	end
	bots = {}
end

local function start(count: number)
	if running then
		return
	end
	running = true
	bots = {}
	samples = {}
	firstMessages = {}
	warnings, errors, saves, saveFailures, hits, itemsGiven = 0, 0, 0, 0, 0, 0
	startedAt = os.clock()
	if not store then
		local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
		store = if ok then result else nil
	end

	local existing = workspace:FindFirstChild("LoadTestBots")
	if existing then
		existing:Destroy()
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = "LoadTestBots"
	newFolder.Parent = workspace
	folder = newFolder

	logConnection = LogService.MessageOut:Connect(function(message, kind)
		if kind == Enum.MessageType.MessageWarning then
			warnings += 1
		elseif kind == Enum.MessageType.MessageError then
			errors += 1
		else
			return
		end
		if #firstMessages < 8 then
			table.insert(firstMessages, string.sub(message, 1, 160))
		end
	end)

	for i = 1, count do
		local bot = makeBot(i)
		if bot then
			table.insert(bots, bot)
		end
	end
	task.spawn(sampleLoop)
	task.spawn(function()
		while running do
			local now = os.clock()
			for _, bot in bots do
				local ok, err = pcall(step, bot, now)
				if not ok then
					warn(`[LoadTest] Bot {bot.index}: {err}`)
				end
			end
			task.wait(0.2)
		end
	end)
end

function LoadTestService:Start()
	if not RunService:IsStudio() then
		return
	end
	for _, class in CLASSES do
		for _, cue in class.Cues do
			assert(Feedback.Cues[cue], `Señal desconocida en LoadTest: {cue}`)
		end
	end
	cueRemote = Remotes.Event("CombatCue")
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "LoadTest"
	bindable.OnInvoke = function(action: string, count: number?): any
		if action == "Start" then
			task.spawn(start, math.clamp(math.floor(count or 30), 1, 60))
			return "[LoadTest] Empezando"
		elseif action == "Stop" then
			local summary = report()
			stop()
			return summary
		elseif action == "Report" then
			return report()
		end
		return nil
	end
	bindable.Parent = ServerStorage
	game:BindToClose(stop)
end

return LoadTestService
