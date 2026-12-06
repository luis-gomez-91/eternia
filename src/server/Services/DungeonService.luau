--!strict
-- Mazmorras (PLAN.md, "Mazmorras y jefes"; datos en Data/Dungeons):
--   * Entrar: el líder del grupo (o alguien solo) junto a la puerta de la
--     mazmorra elige normal o difícil (remoto DungeonAction "Start"). Todo el
--     grupo tiene que estar cerca de la puerta, fuera de combate, con el nivel
--     y la historia que abre la puerta; difícil pide grupo de 4.
--   * Servidor aparte: se reserva un servidor del mismo place
--     (TeleportService:ReserveServer), la partida (mazmorra, modo, líder y
--     miembros) se guarda en MemoryStore con el Id de ese servidor y el grupo
--     viaja junto. El servidor de mazmorra (ServerRole.Dungeon) la lee al
--     arrancar: arma la mazmorra, deja entrar solo a los miembros y rearma el
--     grupo. Los datos no viajan con el jugador (TeleportData pasa por el
--     cliente y se podría cambiar).
--   * En Studio no hay TeleportService: la partida se arma en este mismo
--     servidor, lejos del mundo (Dungeons.Origin), y difícil se puede probar
--     con menos de 4.
--   * La partida: los mobs de cada sala con la vida del grupo y el daño del
--     modo (MobService.SpawnDungeon); su muerte la ganan todos los de la
--     partida. Al limpiar una sala se abre su reja y se prende su punto de
--     control (se reaparece ahí). Si muere todo el grupo, el jefe vuelve con la
--     vida llena (MobService) y los ya derrotados siguen muertos.
--   * Final: al morir el jefe final aparecen el cofre personal (una vez por
--     jugador; la primera victoria del día duplica su oro y la XP de la
--     partida) y el portal de salida. Salir (portal o volver a la ciudad) lleva
--     a la ciudad: a un servidor del mundo o, en Studio, a la plaza.
-- El cliente recibe su partida por DungeonSync y los avisos por ZoneNotice.

local CollectionService = game:GetService("CollectionService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Finder = require(ReplicatedStorage.Shared.Data.Finder)
local Hazards = require(ReplicatedStorage.Shared.Data.Hazards)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local World = require(ReplicatedStorage.Shared.Data.World)
local Build = require(script.Parent.Parent.Dungeon.Build)
local ServerRole = require(script.Parent.Parent.ServerRole)
local ArenaService = require(script.Parent.ArenaService)
local DataService = require(script.Parent.DataService)
local HazardService = require(script.Parent.HazardService)
local InventoryService = require(script.Parent.InventoryService)
local MobService = require(script.Parent.MobService)
local PartyService = require(script.Parent.PartyService)
local SpecService = require(script.Parent.SpecService)
local WorldService = require(script.Parent.WorldService)

local TICK = 0.25
local FLAT = Vector3.new(1, 0, 1)
local DAY = 24 * 60 * 60
local STUDIO = RunService:IsStudio()
local HARD_PLAYERS = if STUDIO then 1 else Dungeons.HardPlayers
-- La partida guardada para el servidor reservado vive esto (s).
local CONFIG_TTL = 60 * 60
local CONFIG_TRIES = 10
local CONFIG_RETRY = 2
local BAN_REFRESH = 30 -- segundos entre renovaciones de la espera por abandono

type Config = {
	Dungeon: string,
	Mode: Dungeons.Mode,
	Leader: number,
	Members: { number },
	Finder: boolean?, -- armada por el buscador de grupo
	Bonus: { number }?, -- los que entraron con el rol que faltaba
}

type Room = {
	models: { Model },
	cleared: boolean,
	nextHazard: number,
	emerged: { [number]: boolean }, -- por índice de `Emerge`
	emerging: number, -- grupos que ya avisaron y todavía no salieron
}

type Run = {
	key: string,
	slot: number,
	def: Dungeons.DungeonDef,
	mode: Dungeons.Mode,
	origin: Vector3,
	built: Build.Built,
	leaderId: number,
	memberIds: { number }, -- los que pueden entrar (el grupo al empezar)
	members: { [Player]: true }, -- los que están ahora
	rooms: { Room },
	cleared: { [number]: boolean },
	bosses: number, -- jefes derrotados
	startedAt: number, -- hora del servidor (GetServerTimeNow)
	finishedAt: number?,
	chestOpened: { [number]: boolean }, -- por UserId
	xp: { [number]: number }, -- XP ganada en la partida, por UserId
	lit: { SpawnLocation }, -- puntos de control prendidos (y la entrada)
	finder: boolean, -- armada por el buscador: abandonarla da espera
	bonus: { [number]: boolean }, -- rol que faltaba: oro y pieza extra en el cofre
	groupSize: number, -- jugadores con que se escalan los mobs
	banAt: number, -- última vez que se renovó la espera por abandono (os.clock)
	sideOpened: { [number]: { [number]: boolean } }, -- cofres de salas opcionales: sala → UserId
}

local DungeonService = {}

local runs: { [Run]: true } = {}
local runOf: { [Player]: Run } = {}
-- Grupos que están viajando a un servidor de mazmorra.
local pending: { [Player]: true } = {}
local doors: { [string]: BasePart } = {}
local noticeRemote: RemoteEvent
local syncRemote: RemoteEvent
local rng = Random.new()
local hosted: Run? = nil -- la partida de este servidor de mazmorra

local function notify(player: Player, key: string, args: { [string]: any }?, keys: { [string]: string }?)
	noticeRemote:FireClient(player, key, args, keys)
end

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function near(player: Player, point: Vector3, distance: number): boolean
	local root = aliveRoot(player)
	return root ~= nil and ((root.Position - point) * FLAT).Magnitude <= distance
end

local function clearedIds(run: Run): { string }
	local ids = {}
	for index in run.cleared do
		table.insert(ids, run.def.Rooms[index].Id)
	end
	return ids
end

local function sync(run: Run, player: Player)
	syncRemote:FireClient(player, {
		Cleared = clearedIds(run),
		Origin = run.origin,
		Dungeon = run.def.Id,
		Mode = run.mode,
		Bosses = run.bosses,
		BossTotal = Dungeons.BossCount(run.def),
		StartedAt = run.startedAt,
		FinishedAt = run.finishedAt,
		ChestOpened = run.chestOpened[player.UserId] == true,
	})
end

local function syncAll(run: Run)
	for member in run.members do
		sync(run, member)
	end
end

-- Punto de reaparición actual: el último punto de control prendido.
local function currentSpawn(run: Run): SpawnLocation
	local index = Dungeons.Checkpoint(run.def, run.cleared)
	return run.built.checkpoints[index] or run.built.entrance
end

local function recipients(run: Run): () -> { [Player]: true }
	return function()
		return table.clone(run.members)
	end
end

-- Mobs de la partida -----------------------------------------------------------

-- Un mob de la partida con la escala de su modo y su grupo.
local function spawnOne(run: Run, room: Dungeons.RoomDef, spawnDef: Dungeons.SpawnDef, position: Vector3): Model
	return MobService.SpawnDungeon(spawnDef.Mob, Dungeons.MobLevel(spawnDef, run.mode), position, {
		Health = Dungeons.HealthScale(run.mode, run.groupSize),
		Damage = Dungeons.DamageScale(run.mode),
		Xp = Dungeons.XpScale(run.mode),
		Hard = run.mode == "Hard",
		Players = run.groupSize,
		Loot = if room.Boss then run.def.BossLoot[run.mode] else nil,
		Recipients = recipients(run),
	})
end

-- Lugar de un punto del marco de la sala (X de lado a lado, -Z al fondo).
local function roomPoint(run: Run, placed: Dungeons.PlacedRoom, offset: Vector3): Vector3
	return run.origin + placed.Frame:PointToWorldSpace(offset)
end

local function spawnRoom(run: Run, placed: Dungeons.PlacedRoom): { Model }
	local models = {}
	for _, spawnDef in Dungeons.SpawnsOf(placed.Room, run.mode) do
		table.insert(models, spawnOne(run, placed.Room, spawnDef, roomPoint(run, placed, spawnDef.Offset)))
	end
	return models
end

local function spawnRooms(run: Run, groupSize: number)
	run.groupSize = groupSize
	for _, placed in Dungeons.Layout(run.def) do
		local models = spawnRoom(run, placed)
		table.insert(run.rooms, { models = models, cleared = false, nextHazard = 0, emerged = {}, emerging = 0 })
	end
end

-- Mobs que salen del suelo o de los sarcófagos al cruzar un punto de la sala:
-- primero un círculo de aviso, después el mob (que cuenta para limpiar la sala).
local function emergeMobs(run: Run, placed: Dungeons.PlacedRoom, room: Room)
	local list = placed.Room.Emerge
	if not list or room.cleared then
		return
	end
	local depth = -1
	for member in run.members do
		local root = aliveRoot(member)
		local inside, fraction = false, 0
		if root then
			inside, fraction = Dungeons.InRoom(placed, root.Position - run.origin)
		end
		if inside then
			depth = math.max(depth, fraction)
		end
	end
	for index, group in list do
		if not room.emerged[index] and depth >= group.At then
			room.emerged[index] = true
			local offsets = table.clone(group.Offsets)
			if run.mode == "Hard" and group.HardOffsets then
				table.move(group.HardOffsets, 1, #group.HardOffsets, #offsets + 1, offsets)
			end
			room.emerging += 1
			local spots: { Vector3 } = {}
			for _, offset in offsets do
				local spot = roomPoint(run, placed, offset)
				table.insert(spots, spot)
				HazardService.Add({
					Kind = "Pool",
					Position = spot,
					Radius = 3,
					Arm = 0,
					Life = group.Warn,
					Dps = 0,
					Color = Color3.fromRGB(205, 160, 90),
					Group = room,
				})
			end
			task.delay(group.Warn, function()
				room.emerging -= 1
				if room.cleared or not runs[run] then
					return
				end
				for _, spot in spots do
					local spawnDef: Dungeons.SpawnDef =
						{ Mob = group.Mob, Level = group.Level, Offset = Vector3.zero, HardOnly = nil }
					table.insert(room.models, spawnOne(run, placed.Room, spawnDef, spot))
				end
			end)
		end
	end
end

-- Quita los mobs que queden en la partida (también los que llamó un jefe).
local function removeMobs(run: Run)
	local enemies = workspace:FindFirstChild("Enemies")
	if not enemies then
		return
	end
	for _, model in enemies:GetChildren() do
		if model:IsA("Model") and math.abs(model:GetPivot().Position.X - run.origin.X) < Dungeons.SlotSpacing / 2 then
			MobService.Remove(model)
		end
	end
end

-- Final: cofre personal y portal de salida ------------------------------------

local leave: (Player) -> ()

local function finalLevel(run: Run): number
	local level = 1
	for _, spawnDef in run.def.Rooms[#run.def.Rooms].Spawns do
		level = math.max(level, Dungeons.MobLevel(spawnDef, run.mode))
	end
	return level
end

-- Daño de los peligros de sala: el del modo, con la curva de poder.
local function hazardScale(run: Run): number
	return Dungeons.DamageScale(run.mode) * Progression.PowerScale(finalLevel(run))
end

local function openChest(run: Run, player: Player, lid: BasePart)
	local data = DataService.Get(player)
	local id = player.UserId
	if
		not data
		or runOf[player] ~= run
		or not run.finishedAt
		or run.chestOpened[id]
		or not near(player, lid.Position, Dungeons.ChestDistance + 2)
	then
		return
	end
	run.chestOpened[id] = true
	local today = math.floor(os.time() / DAY)
	local dailyKey = Dungeons.DailyKey(run.def)
	local first = data.Daily[dailyKey] ~= today
	if first then
		data.Daily[dailyKey] = today
	end
	local reward = Dungeons.ChestReward(run.def, run.mode, first, function()
		return rng:NextNumber()
	end)
	-- Bono del buscador por el rol que faltaba: más oro y una pieza más.
	local gold, itemCount = Finder.BonusReward(reward.Gold, reward.Items, run.bonus[id] == true)
	if run.bonus[id] then
		notify(player, "Finder.BonusReward", { gold = gold - reward.Gold, items = itemCount - reward.Items })
		reward.Gold = gold
	end
	DataService.AddGold(player, reward.Gold)
	local insignias = DataService.AddInsignias(player, Uniques.Insignias[run.mode])
	local level = finalLevel(run)
	for _ = 1, itemCount do
		InventoryService.RollLootFrom(player, run.def.Chest.Loot[run.mode], level, `Dungeon.{run.def.Id}`)
	end
	local bonusXp = if reward.XpBonus then (run.xp[id] or 0) * (Dungeons.FirstWinBonus - 1) else 0
	if bonusXp > 0 then
		DataService.AddXP(player, bonusXp)
	end
	if reward.XpBonus then
		notify(player, "Dungeon.ChestFirst", { gold = reward.Gold, xp = bonusXp, insignias = insignias })
	else
		notify(player, "Dungeon.Chest", { gold = reward.Gold, insignias = insignias })
	end
	sync(run, player)
end

local function finish(run: Run)
	run.finishedAt = workspace:GetServerTimeNow()
	-- Terminada: ya no hay espera por abandono.
	for member in run.members do
		local data = DataService.Get(member)
		if data and run.finder then
			data.FinderBan = 0
		end
	end
	local lid, portal = Build.Finale(run.built)
	CollectionService:AddTag(lid, "DungeonChest")
	local prompt = Instance.new("ProximityPrompt")
	-- El cliente pone el texto en su idioma y lo apaga si ya lo abrió.
	prompt.ActionText = ""
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = Dungeons.ChestDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = lid
	prompt.Triggered:Connect(function(player)
		openChest(run, player, lid)
	end)
	portal.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if player and runOf[player] == run then
			leave(player)
		end
	end)
	local seconds = math.floor(run.finishedAt - run.startedAt)
	for member in run.members do
		notify(member, "Dungeon.Complete", { time = string.format("%d:%02d", seconds // 60, seconds % 60) })
	end
	syncAll(run)
end

-- Salas limpias, rejas y puntos de control ------------------------------------

-- Atajo: una puerta junto a la entrada que lleva al punto de control de la sala.
local function openShortcut(run: Run, index: number)
	local target = run.built.checkpoints[index]
	if not target then
		return
	end
	local door = Instance.new("Part")
	door.Name = "Shortcut"
	door.Anchored = true
	door.CanCollide = false
	door.Size = Vector3.new(6, 9, 1.5)
	door.Material = Enum.Material.Neon
	door.Color = Color3.fromRGB(120, 220, 200)
	door.Transparency = 0.35
	door.CFrame = CFrame.new(run.origin + Vector3.new(-10, 4.5, -3))
	door.Parent = run.built.folder
	CollectionService:AddTag(door, "DungeonShortcut")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "" -- el cliente lo pone en su idioma
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = door
	prompt.Triggered:Connect(function(player)
		local root = aliveRoot(player)
		if root and runOf[player] == run then
			root.CFrame = target.CFrame + Vector3.new(0, 4, 0)
		end
	end)
end

-- Cofre de una sala opcional: cada jugador lo abre una vez (oro y una pieza
-- de la tabla de los jefes).
local function sideChest(run: Run, index: number)
	local at = run.built.sideChests[index]
	if not at then
		return
	end
	local cave = run.def.Cave :: Dungeons.CaveDef
	local lid = Build.SideChest(run.built, at)
	CollectionService:AddTag(lid, "DungeonSideChest")
	local opened: { [number]: boolean } = {}
	run.sideOpened[index] = opened
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "" -- el cliente lo pone en su idioma
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = Dungeons.ChestDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = lid
	prompt.Triggered:Connect(function(player)
		if
			runOf[player] ~= run
			or opened[player.UserId]
			or not near(player, lid.Position, Dungeons.ChestDistance + 2)
		then
			return
		end
		opened[player.UserId] = true
		local gold = cave.SideChestGold * (if run.mode == "Hard" then Dungeons.Hard.Gold else 1)
		DataService.AddGold(player, gold)
		InventoryService.RollLootFrom(player, run.def.BossLoot[run.mode], finalLevel(run), `Dungeon.{run.def.Id}`)
		notify(player, "Dungeon.SideChest", { gold = gold })
	end)
end

local function clearRoom(run: Run, index: number)
	local room = run.def.Rooms[index]
	run.rooms[index].cleared = true
	run.cleared[index] = true
	HazardService.ClearGroup(run.rooms[index]) -- la trampa de la sala se apaga
	local gate = run.built.gates[index]
	if gate then
		Build.Open(gate)
	end
	if room.Boss then
		run.bosses += 1
	end
	if run.def.Shortcut == index then
		openShortcut(run, index)
	end
	if room.Chest then
		sideChest(run, index)
	end
	local checkpoint = run.built.checkpoints[index]
	if checkpoint then
		Build.Light(checkpoint)
		table.insert(run.lit, checkpoint)
		local spawn = currentSpawn(run)
		for member in run.members do
			member.RespawnLocation = spawn
			notify(member, "Dungeon.Checkpoint")
		end
	elseif gate then
		for member in run.members do
			notify(member, "Dungeon.GateOpen")
		end
	end
	if index == #run.def.Rooms then
		finish(run)
	else
		syncAll(run)
	end
end

-- Junto a un punto de control prendido (o la entrada) se recupera vida fuera
-- de combate, como en las fogatas. No cambia el punto de reaparición: ese
-- lo mueve solo limpiar una sala.
local function healAtCheckpoints(run: Run)
	for member in run.members do
		local root = aliveRoot(member)
		local humanoid = member.Character and member.Character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health < humanoid.MaxHealth and not SpecService.InCombat(member) then
			for _, spawn in run.lit do
				if ((root.Position - spawn.Position) * FLAT).Magnitude <= World.CampfireRadius then
					humanoid.Health =
						math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * World.CampfireHeal * TICK)
					break
				end
			end
		end
	end
end

-- Trampas de sala: una tanda de franjas o un charco cada `Interval` segundos
-- mientras haya jugadores dentro y la sala no esté limpia.
local function roomHazards(run: Run, placed: Dungeons.PlacedRoom, room: Room)
	local hazard = placed.Room.Hazard
	if not hazard or room.cleared or os.clock() < room.nextHazard then
		return
	end
	local inside: { Vector3 } = {}
	for member in run.members do
		local root = aliveRoot(member)
		if root and (Dungeons.InRoom(placed, root.Position - run.origin)) then
			table.insert(inside, root.Position)
		end
	end
	if #inside == 0 then
		return
	end
	room.nextHazard = os.clock() + hazard.Interval
	local focus = inside[rng:NextInteger(1, #inside)]
	local frame = placed.Frame + run.origin
	local focusLocal = frame:PointToObjectSpace(focus)
	if hazard.Kind == "Strips" then
		local count = Hazards.StripCount(hazard, run.mode == "Hard")
		local offsets = Hazards.StripOffsets(placed.Room.Length, count, hazard.Width :: number, focusLocal.Z, rng)
		for _, offset in offsets do
			local center = frame:PointToWorldSpace(Vector3.new(0, 0, offset))
			HazardService.Add({
				Kind = "Strip",
				Position = Vector3.new(center.X, focus.Y, center.Z),
				Direction = frame.RightVector,
				Length = placed.Room.Width,
				Width = hazard.Width,
				Arm = hazard.Warn,
				Life = 0,
				Damage = (hazard.Damage :: number) * hazardScale(run),
				Root = hazard.Stun,
				Impact = "Melee",
				Group = room,
			})
		end
	else
		-- Un charco bajo un jugador al azar o en un punto cualquiera de la sala.
		local spot = focus
		if rng:NextNumber() < 0.4 then
			local random = Hazards.RandomSpot(placed.Room.Width, placed.Room.Length, hazard.Radius :: number, rng)
			local point = frame:PointToWorldSpace(Vector3.new(random.X, 0, random.Z))
			spot = Vector3.new(point.X, focus.Y, point.Z)
		end
		HazardService.Add({
			Kind = "Pool",
			Position = spot,
			Radius = hazard.Radius,
			Arm = hazard.Warn,
			Life = hazard.Life :: number,
			Dps = (hazard.Dps :: number) * hazardScale(run),
			Slow = hazard.Slow,
			Impact = if hazard.Sand then "Melee" else "Venom",
			Color = if hazard.Sand then Color3.fromRGB(205, 160, 90) else Color3.fromRGB(150, 90, 210),
			Group = room,
		})
	end
end

-- Mientras la partida del buscador sigue en pie, quien se va (o se desconecta)
-- queda con la espera por abandono: se renueva cada cierto tiempo y se borra al
-- terminar, así no hace falta enterarse de cómo salió.
local function keepBan(run: Run)
	if not run.finder or run.finishedAt or os.clock() - run.banAt < BAN_REFRESH then
		return
	end
	run.banAt = os.clock()
	for member in run.members do
		local data = DataService.Get(member)
		if data then
			data.FinderBan = Finder.BanUntil(os.time())
		end
	end
end

-- Salas con su jefe vivo y en pelea (la puerta de su recámara se cierra).
local function fighting(run: Run): { [string]: boolean }
	local list: { [string]: boolean } = {}
	for index, room in run.rooms do
		if run.def.Rooms[index].Boss and not room.cleared then
			for _, model in room.models do
				if model:GetAttribute("Boss") and model:GetAttribute("InCombat") and MobService.IsAlive(model) then
					list[run.def.Rooms[index].Id] = true
				end
			end
		end
	end
	return list
end

-- Quien está parado en el hueco de una puerta que se cierra pasa al lado de
-- adentro (-Z de la puerta), para no quedar trabado en las raíces.
local function clearDoorway(run: Run, door: Build.Door)
	for member in run.members do
		local root = aliveRoot(member)
		if root then
			local localPoint = door.frame:PointToObjectSpace(root.Position)
			if
				math.abs(localPoint.X) <= door.width / 2 + 5
				and math.abs(localPoint.Z) <= 3.5
				and math.abs(localPoint.Y) <= 12
			then
				root.CFrame = door.frame * CFrame.new(localPoint.X, 3, -5)
			end
		end
	end
end

-- Puertas de la cueva: abiertas o cerradas según las salas limpias y las
-- peleas de jefe en curso.
local function updateDoors(run: Run)
	local cave = run.def.Cave
	if not cave then
		return
	end
	local cleared: { [string]: boolean } = {}
	for index in run.cleared do
		cleared[run.def.Rooms[index].Id] = true
	end
	local busy = fighting(run)
	for _, doorDef in cave.Doors do
		local door = run.built.doors[doorDef.Id]
		local open = Dungeons.DoorOpen(doorDef, cleared, busy)
		if door and door.open ~= open then
			if not open then
				clearDoorway(run, door)
			end
			Build.SetDoor(door, open)
			if open and doorDef.Opens then
				for member in run.members do
					notify(member, "Dungeon.GateOpen")
				end
			end
		end
	end
end

local function step(run: Run)
	keepBan(run)
	updateDoors(run)
	healAtCheckpoints(run)
	for _, placed in Dungeons.Layout(run.def) do
		roomHazards(run, placed, run.rooms[placed.Index])
		emergeMobs(run, placed, run.rooms[placed.Index])
	end
	for index, room in run.rooms do
		-- Con mobs por salir (o avisados) la sala no se limpia todavía.
		local waiting = room.emerging
		for emergeIndex in run.def.Rooms[index].Emerge or {} do
			if not room.emerged[emergeIndex] then
				waiting += 1
			end
		end
		if not room.cleared and waiting == 0 then
			local alive = false
			for _, model in room.models do
				if MobService.IsAlive(model) then
					alive = true
					break
				end
			end
			if not alive then
				clearRoom(run, index)
			end
		end
	end
end

-- Partidas ----------------------------------------------------------------------

local function freeSlot(): number
	local used: { [number]: boolean } = {}
	for run in runs do
		used[run.slot] = true
	end
	local slot = 0
	while used[slot] do
		slot += 1
	end
	return slot
end

local function createRun(def: Dungeons.DungeonDef, mode: Dungeons.Mode, config: Config): Run
	local slot = freeSlot()
	local origin = Dungeons.Origin(slot)
	local run: Run = {
		key = `{def.Id}.{slot}`,
		slot = slot,
		def = def,
		mode = mode,
		origin = origin,
		built = Build.Run(def, origin, workspace),
		leaderId = config.Leader,
		memberIds = config.Members,
		members = {},
		rooms = {},
		cleared = {},
		bosses = 0,
		startedAt = workspace:GetServerTimeNow(),
		chestOpened = {},
		xp = {},
		lit = {},
		finder = config.Finder == true,
		bonus = {},
		groupSize = 1,
		banAt = 0,
		sideOpened = {},
	}
	for _, id in config.Bonus or {} do
		run.bonus[id] = true
	end
	table.insert(run.lit, run.built.entrance)
	runs[run] = true
	spawnRooms(run, #config.Members)
	return run
end

local function destroyRun(run: Run)
	runs[run] = nil
	removeMobs(run)
	for _, room in run.rooms do
		HazardService.ClearGroup(room)
	end
	Build.Destroy(run.built)
end

local function addMember(run: Run, player: Player)
	run.members[player] = true
	runOf[player] = run
	if run.finder and not run.finishedAt then
		local data = DataService.Get(player)
		if data then
			data.FinderBan = Finder.BanUntil(os.time())
		end
	end
	local spawn = currentSpawn(run)
	WorldService.Travel(player, spawn, spawn.Position - Vector3.zAxis)
	sync(run, player)
end

-- Saca a `player` de su partida (salió, se desconectó o viaja a la ciudad).
local function removeMember(player: Player)
	local run = runOf[player]
	if not run then
		return
	end
	runOf[player] = nil
	run.members[player] = nil
	if player.Parent then
		syncRemote:FireClient(player, nil)
	end
	if next(run.members) == nil and not ServerRole.Dungeon then
		destroyRun(run)
	end
end

-- Lleva jugadores de este servidor de mazmorra a un servidor del mundo.
local function sendToWorld(players: { Player })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, players)
	end)
	if not ok then
		warn(`[DungeonService] No se pudo volver al mundo: {err}`)
		for _, player in players do
			notify(player, "Dungeon.Error.Teleport")
		end
	end
end

leave = function(player: Player)
	if not runOf[player] then
		return
	end
	if ServerRole.Dungeon then
		-- Sigue en la partida hasta que salga del servidor (si el viaje falla, puede reintentar).
		task.spawn(sendToWorld, { player })
	else
		removeMember(player)
		WorldService.ToCity(player)
	end
end

-- Entrar desde la puerta ----------------------------------------------------------

local function doorNear(player: Player): (Dungeons.DungeonDef?, BasePart?)
	for id, door in doors do
		if near(player, door.Position, Dungeons.DoorDistance) then
			return Dungeons.ById[id], door
		end
	end
	return nil, nil
end

-- Lleva al grupo a un servidor reservado con su partida.
local function teleportGroup(def: Dungeons.DungeonDef, mode: Dungeons.Mode, leader: Player, group: { Player })
	for _, member in group do
		pending[member] = true
	end
	local ids = {}
	for _, member in group do
		table.insert(ids, member.UserId)
	end
	local ok, err = pcall(function()
		local code, privateId = TeleportService:ReserveServer(game.PlaceId)
		local config: Config = { Dungeon = def.Id, Mode = mode, Leader = leader.UserId, Members = ids }
		MemoryStoreService:GetHashMap("DungeonRuns"):SetAsync(privateId, config, CONFIG_TTL)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		TeleportService:TeleportAsync(game.PlaceId, group, options)
	end)
	if not ok then
		warn(`[DungeonService] No se pudo ir a la mazmorra: {err}`)
		for _, member in group do
			pending[member] = nil
			if member.Parent then
				notify(member, "Dungeon.Error.Teleport")
			end
		end
	end
end

-- El líder pide entrar en `mode`. Devuelve si salió, o false con el motivo
-- (clave Dungeon.Error.<motivo>) y el nombre del que no cumple.
local function start(player: Player, mode: unknown): (boolean, string?, string?)
	local def, door = doorNear(player)
	if not def or not door then
		return false, "Far", nil
	end
	if runOf[player] or pending[player] then
		return false, "Busy", nil
	end
	local party = PartyService.Get(player)
	if party and party.Leader ~= player.UserId then
		return false, "NotLeader", nil
	end
	local group: { Player } = { player }
	if party then
		for _, id in party.Members do
			local member = Players:GetPlayerByUserId(id)
			if member ~= player then
				if not member or not near(member, door.Position, Dungeons.GatherDistance) then
					local name = if member then member.DisplayName else nil
					return false, "Gather", name
				end
				table.insert(group, member)
			end
		end
	end
	local infos: { Dungeons.Member } = {}
	for _, member in group do
		local data = DataService.Get(member)
		if not data or runOf[member] or pending[member] then
			return false, "Busy", member.DisplayName
		end
		if SpecService.InCombat(member) then
			return false, "InCombat", member.DisplayName
		end
		table.insert(infos, { Level = data.Level, Done = data.Quests.Done })
	end
	local reason, index = Dungeons.EntryError(def, mode, infos, HARD_PLAYERS)
	if reason then
		return false, reason, if index then group[index].DisplayName else nil
	end
	local chosen = mode :: Dungeons.Mode
	if STUDIO then
		local ids = {}
		for _, member in group do
			table.insert(ids, member.UserId)
		end
		local run = createRun(def, chosen, { Dungeon = def.Id, Mode = chosen, Leader = player.UserId, Members = ids })
		for _, member in group do
			addMember(run, member)
		end
	else
		task.spawn(teleportGroup, def, chosen, player, group)
	end
	return true, nil, nil
end

local function buildDoorPrompts()
	for id, door in ArenaService.DungeonDoors do
		doors[id] = door
		local prompt = Instance.new("ProximityPrompt")
		-- El cliente pone el texto y abre el diálogo de la puerta (DungeonController).
		prompt.ActionText = ""
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = Dungeons.DoorDistance - 4
		prompt.RequiresLineOfSight = false
		prompt.Parent = door
	end
end

-- Servidor de mazmorra ----------------------------------------------------------

local function readConfig(): Config?
	local map = MemoryStoreService:GetHashMap("DungeonRuns")
	for _ = 1, CONFIG_TRIES do
		local ok, value = pcall(map.GetAsync, map, game.PrivateServerId)
		if ok and typeof(value) == "table" then
			return value :: Config
		end
		task.wait(CONFIG_RETRY)
	end
	return nil
end

local function admit(player: Player)
	local run = hosted
	if not run or runOf[player] then
		return
	end
	if not table.find(run.memberIds, player.UserId) then
		task.spawn(sendToWorld, { player })
		return
	end
	-- WorldService deja a cada uno en la ciudad al entrar: esperar a eso.
	while player.Parent and player:GetAttribute("Zone") == nil do
		task.wait(0.1)
	end
	if player.Parent then
		addMember(run, player)
		PartyService.Regroup(player, run.leaderId, run.memberIds)
	end
end

local function host()
	local config = readConfig()
	local def = config and Dungeons.ById[config.Dungeon]
	if not config or not def or not Dungeons.IsMode(config.Mode) then
		warn("[DungeonService] Servidor reservado sin partida: todos vuelven al mundo")
		Players.PlayerAdded:Connect(function(player)
			sendToWorld({ player })
		end)
		sendToWorld(Players:GetPlayers())
		return
	end
	hosted = createRun(def, config.Mode, config)
	Players.PlayerAdded:Connect(admit)
	for _, player in Players:GetPlayers() do
		task.spawn(admit, player)
	end
end

-- Buscador de grupo (FinderService) ----------------------------------------------

-- Si el jugador ya está en una partida o viajando a una.
function DungeonService.Busy(player: Player): boolean
	return runOf[player] ~= nil or pending[player] ~= nil
end

-- Jugadores que pide difícil (en Studio, 1).
function DungeonService.HardPlayers(): number
	return HARD_PLAYERS
end

-- Studio (TeleportService no anda): arma la partida aquí con los jugadores de
-- este servidor.
function DungeonService.LaunchLocal(
	def: Dungeons.DungeonDef,
	mode: Dungeons.Mode,
	players: { Player },
	bonus: { number }
)
	local ids = {}
	for _, member in players do
		table.insert(ids, member.UserId)
	end
	local run = createRun(
		def,
		mode,
		{ Dungeon = def.Id, Mode = mode, Leader = ids[1], Members = ids, Finder = true, Bonus = bonus }
	)
	for _, member in players do
		addMember(run, member)
	end
end

-- Producción: reserva un servidor con la partida del grupo (que puede estar
-- repartido en varios servidores del mundo) y devuelve su código de acceso.
function DungeonService.Reserve(
	def: Dungeons.DungeonDef,
	mode: Dungeons.Mode,
	ids: { number },
	bonus: { number }
): string?
	local ok, code = pcall(function()
		local access, privateId = TeleportService:ReserveServer(game.PlaceId)
		local config: Config =
			{ Dungeon = def.Id, Mode = mode, Leader = ids[1], Members = ids, Finder = true, Bonus = bonus }
		MemoryStoreService:GetHashMap("DungeonRuns"):SetAsync(privateId, config, CONFIG_TTL)
		return access
	end)
	if not ok then
		warn(`[DungeonService] No se pudo reservar la mazmorra: {code}`)
		return nil
	end
	return code :: string
end

-- Lleva a un jugador de este servidor al servidor reservado.
function DungeonService.TravelOne(player: Player, code: string): boolean
	pending[player] = true
	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		warn(`[DungeonService] No se pudo ir a la mazmorra: {err}`)
		pending[player] = nil
		if player.Parent then
			notify(player, "Dungeon.Error.Teleport")
		end
	end
	return ok
end

function DungeonService:Start()
	noticeRemote = Remotes.Event("ZoneNotice")
	syncRemote = Remotes.Event("DungeonSync")

	Remotes.OnServerInvoke("DungeonAction", function(player, action, mode)
		if action == "Start" then
			return start(player, mode)
		end
		return false, "Invalid", nil
	end)
	WorldService.OnReturn(function(player)
		if runOf[player] then
			leave(player)
			return true
		end
		return false
	end)
	MobService.OnKilled(function(player, _mobId, subarea, xp)
		local run = runOf[player]
		if run and subarea == nil then
			run.xp[player.UserId] = (run.xp[player.UserId] or 0) + xp
		end
	end)
	TeleportService.TeleportInitFailed:Connect(function(player)
		if pending[player] or runOf[player] then
			pending[player] = nil
			notify(player, "Dungeon.Error.Teleport")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
		removeMember(player)
	end)

	if STUDIO and not ServerRole.Dungeon then
		-- Herramienta de pruebas (solo en Studio): Dungeon:Invoke("Start", player,
		-- modo, id) arma la partida (id: BlackrootDen o ForgottenTomb) sin puerta, nivel ni historia
		-- (con una lista de jugadores en vez de uno, para todo el grupo); ("Goto", player,
		-- sala) lleva al jugador al centro de esa sala (1 a N, 0 = entrada); ("Respawn",
		-- player, sala) quita los mobs de la partida, da por limpias las otras salas y
		-- vuelve a poner los de esa (para repetir la pelea de un jefe, tools/boss-trial).
		local bindable = Instance.new("BindableFunction")
		bindable.Name = "Dungeon"
		bindable.OnInvoke = function(action: string, player: Player | { Player }, arg: any, extra: string?): any
			if action == "Start" then
				local group: { Player } = if typeof(player) == "table" then player else { player }
				local def = Dungeons.ById[extra or "BlackrootDen"]
				local mode: Dungeons.Mode = if arg == "Hard" then "Hard" else "Normal"
				local ids = {}
				for _, member in group do
					table.insert(ids, member.UserId)
				end
				local run = createRun(def, mode, { Dungeon = def.Id, Mode = mode, Leader = ids[1], Members = ids })
				for _, member in group do
					addMember(run, member)
				end
				return true
			end
			if typeof(player) ~= "Instance" then
				return nil
			end
			if action == "Respawn" then
				local run = runOf[player]
				if not run then
					return false
				end
				removeMobs(run)
				for _, placed in Dungeons.Layout(run.def) do
					local room = run.rooms[placed.Index]
					HazardService.ClearGroup(room)
					if placed.Index ~= arg then
						room.models = {}
						room.cleared = true
						run.cleared[placed.Index] = true
						local gate = run.built.gates[placed.Index]
						if gate then
							Build.Open(gate)
						end
						continue
					end
					room.cleared = false
					run.cleared[placed.Index] = nil
					room.models = spawnRoom(run, placed)
				end
				return true
			elseif action == "Goto" then
				local run = runOf[player]
				local character = player.Character
				if not run or not character then
					return false
				end
				-- A la entrada de la sala (30 studs del centro hacia +Z, o menos en una
				-- sala corta), mirando al centro.
				if arg == 0 then
					character:PivotTo(run.built.entrance.CFrame + Vector3.new(0, 3.5, 0))
					return true
				end
				local placed = Dungeons.Layout(run.def)[arg]
				local back = math.min(30, placed.Room.Length / 2 - 4)
				local at = roomPoint(run, placed, Vector3.new(0, 4, back))
				local center = run.origin + placed.Frame.Position
				character:PivotTo(CFrame.lookAt(at, Vector3.new(center.X, at.Y, center.Z)))
				return true
			end
			return nil
		end
		bindable.Parent = ServerStorage
	end

	if ServerRole.Dungeon then
		task.spawn(host)
	else
		buildDoorPrompts()
	end

	while true do
		task.wait(TICK)
		for run in runs do
			local ok, err = pcall(step, run)
			if not ok then
				warn(`[DungeonService] {run.key}: {err}`)
			end
		end
	end
end

return DungeonService
