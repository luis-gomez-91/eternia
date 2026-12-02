--!strict
-- Buscador de grupo del tablón (Data/Finder, ficha de la Vigía Sela): cola por
-- rol para una mazmorra y modo, bono al rol que falta y 15 minutos de espera
-- para volver a la cola si se abandona una partida del buscador.
--
-- Producción: la cola vive en MemoryStore para que se junten jugadores de
-- varios servidores del mundo. Cada servidor mantiene las entradas de sus
-- jugadores; el servidor de menor JobId entre los que esperan arma los grupos,
-- reserva el servidor de la mazmorra y deja a cada jugador su aviso de
-- partida (con el código de acceso); cada servidor lleva a los suyos.
-- Studio (donde MemoryStore y TeleportService no sirven): la cola es una tabla
-- local y la partida se arma en el mismo servidor.
--
-- El servidor valida todo: nivel, historia, espera por abandono y que no esté
-- ya en una partida. El cliente solo pide ("Join", "Leave", "Status") y dibuja
-- lo que llega por FinderSync.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Finder = require(ReplicatedStorage.Shared.Data.Finder)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ServerRole = require(script.Parent.Parent.ServerRole)
local DataService = require(script.Parent.DataService)
local DungeonService = require(script.Parent.DungeonService)

local STUDIO = RunService:IsStudio()
local POLL = 3 -- segundos entre revisiones de la cola
local ENTRY_TTL = 120 -- una entrada que su servidor no renueva se borra sola
local REFRESH = 30
local MATCH_TTL = 120
local TRAVEL_DELAY = 3 -- aviso antes de viajar
-- En Studio se prueba solo y rápido.
local FILL_WAIT = if STUDIO then 3 else Finder.FillWait
local MIN_NORMAL = if STUDIO then 1 else Finder.MinNormal

type Queued = {
	dungeon: string,
	mode: Dungeons.Mode,
	role: Finder.Role,
	at: number,
	bonus: boolean,
	refreshedAt: number,
	traveling: boolean,
}

type Match = { Code: string, Dungeon: string, Mode: string, Bonus: boolean }

local FinderService = {}

local queued: { [Player]: Queued } = {}
local syncRemote: RemoteEvent
local noticeRemote: RemoteEvent

-- Cola (local en Studio, MemoryStore en producción) ------------------------------

local localQueues: { [string]: { [number]: Finder.Entry } } = {}
local localMatches: { [number]: Match } = {}

local function queueKey(dungeon: string, mode: string): string
	return `{dungeon}:{mode}`
end

local function entryKey(key: string, id: number): string
	return `{key}:{id}`
end

local function sortedMap(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap("FinderQueue")
end

local function list(key: string): { Finder.Entry }
	local result: { Finder.Entry } = {}
	if STUDIO then
		for _, entry in localQueues[key] or {} do
			table.insert(result, entry)
		end
		return result
	end
	local ok, items = pcall(function()
		-- ":" va antes que ";": todas las claves de esta cola.
		return sortedMap():GetRangeAsync(Enum.SortDirection.Ascending, 50, `{key}:`, `{key};`)
	end)
	if ok and items then
		for _, item in items do
			table.insert(result, item.value :: Finder.Entry)
		end
	end
	return result
end

local function put(key: string, entry: Finder.Entry)
	if STUDIO then
		localQueues[key] = localQueues[key] or {}
		(localQueues[key] :: any)[entry.Id] = entry
		return
	end
	local ok, err = pcall(function()
		sortedMap():SetAsync(entryKey(key, entry.Id), entry, ENTRY_TTL)
	end)
	if not ok then
		warn(`[FinderService] No se pudo anotar en la cola: {err}`)
	end
end

local function remove(key: string, id: number)
	if STUDIO then
		if localQueues[key] then
			(localQueues[key] :: any)[id] = nil
		end
		return
	end
	pcall(function()
		sortedMap():RemoveAsync(entryKey(key, id))
	end)
end

local function postMatch(id: number, match: Match)
	if STUDIO then
		localMatches[id] = match
		return
	end
	pcall(function()
		MemoryStoreService:GetHashMap("FinderMatches"):SetAsync(tostring(id), match, MATCH_TTL)
	end)
end

local function takeMatch(id: number): Match?
	if STUDIO then
		local match = localMatches[id]
		localMatches[id] = nil
		return match
	end
	local map = MemoryStoreService:GetHashMap("FinderMatches")
	local ok, value = pcall(map.GetAsync, map, tostring(id))
	if ok and typeof(value) == "table" then
		pcall(map.RemoveAsync, map, tostring(id))
		return value :: Match
	end
	return nil
end

-- Estado hacia el cliente ----------------------------------------------------------

local function banLeft(player: Player): number
	local data = DataService.Get(player)
	return if data then Finder.Remaining(data.FinderBan, os.time()) else 0
end

local function status(player: Player): { [string]: any }
	local entry = queued[player]
	local result: { [string]: any } =
		{ Queued = entry ~= nil, BanLeft = banLeft(player), Role = Finder.RoleOf(player:GetAttribute("Spec")) }
	if entry then
		result.Dungeon = entry.dungeon
		result.Mode = entry.mode
		result.Role = entry.role
		result.Since = entry.at
		result.Bonus = entry.bonus
		result.Traveling = entry.traveling
		local entries = list(queueKey(entry.dungeon, entry.mode))
		result.Counts = Finder.Counts(entries)
	end
	return result
end

local function push(player: Player)
	if player.Parent then
		syncRemote:FireClient(player, status(player))
	end
end

local function notify(player: Player, key: string, args: { [string]: any }?)
	if player.Parent then
		noticeRemote:FireClient(player, key, args)
	end
end

-- Entrar y salir ---------------------------------------------------------------------

local function leaveQueue(player: Player)
	local entry = queued[player]
	if not entry then
		return
	end
	queued[player] = nil
	task.spawn(remove, queueKey(entry.dungeon, entry.mode), player.UserId)
	push(player)
end

-- Devuelve si entró a la cola o, si no, el motivo (clave Finder.Error.<motivo>).
local function join(player: Player, dungeonId: unknown, mode: unknown): (boolean, string?)
	local def = if typeof(dungeonId) == "string" then Dungeons.ById[dungeonId] else nil
	if not def or not Dungeons.IsMode(mode) then
		return false, "Invalid"
	end
	local chosen = mode :: Dungeons.Mode
	local data = DataService.Get(player)
	if not data then
		return false, "Invalid"
	end
	if queued[player] then
		return false, "Queued"
	end
	if DungeonService.Busy(player) then
		return false, "Busy"
	end
	if data.Level < Finder.MinLevel then
		return false, "Level"
	end
	if Finder.Remaining(data.FinderBan, os.time()) > 0 then
		return false, "Banned"
	end
	local reason = Dungeons.EntryError(def, chosen, { { Level = data.Level, Done = data.Quests.Done } }, 1)
	if reason then
		return false, if reason == "Level" then "ModeLevel" else reason
	end
	local key = queueKey(def.Id, chosen)
	local role = Finder.RoleOf(player:GetAttribute("Spec"))
	local entries = list(key)
	local now = os.time()
	local entry: Queued = {
		dungeon = def.Id,
		mode = chosen,
		role = role,
		at = now,
		bonus = Finder.Scarce(entries, role),
		refreshedAt = os.clock(),
		traveling = false,
	}
	queued[player] = entry
	task.spawn(put, key, { Id = player.UserId, Role = role, At = now, Job = game.JobId, Bonus = entry.bonus })
	push(player)
	return true, nil
end

-- Armar grupos y llevarlos -------------------------------------------------------------

local function travel(player: Player, match: Match)
	local entry = queued[player]
	if not entry or entry.traveling then
		return
	end
	entry.traveling = true
	push(player)
	notify(player, "Finder.Found")
	task.delay(TRAVEL_DELAY, function()
		queued[player] = nil
		if player.Parent then
			DungeonService.TravelOne(player, match.Code)
			push(player)
		end
	end)
end

-- Arma los grupos de una cola si este servidor es el que los arma.
local function matchQueue(key: string, dungeonId: string, mode: Dungeons.Mode)
	local entries = list(key)
	if Finder.Matcher(entries) ~= game.JobId and not STUDIO then
		return
	end
	local group = Finder.Pick(entries, os.time(), mode, FILL_WAIT, MIN_NORMAL)
	if not group then
		return
	end
	local def = Dungeons.ById[dungeonId]
	local ids, bonus = {}, {}
	for _, entry in group do
		table.insert(ids, entry.Id)
		if entry.Bonus then
			table.insert(bonus, entry.Id)
		end
		remove(key, entry.Id)
	end
	if STUDIO then
		local players: { Player } = {}
		for _, id in ids do
			local member = Players:GetPlayerByUserId(id)
			if member and queued[member] then
				queued[member] = nil
				table.insert(players, member)
			end
		end
		if #players > 0 then
			for _, member in players do
				notify(member, "Finder.Found")
				push(member)
			end
			DungeonService.LaunchLocal(def, mode, players, bonus)
		end
		return
	end
	local code = DungeonService.Reserve(def, mode, ids, bonus)
	if not code then
		-- No se pudo reservar: vuelven a la cola con su hora de llegada.
		for _, entry in group do
			put(key, entry)
		end
		return
	end
	for _, entry in group do
		postMatch(entry.Id, { Code = code, Dungeon = dungeonId, Mode = mode, Bonus = entry.Bonus })
	end
end

local function poll()
	local keys: { [string]: { dungeon: string, mode: Dungeons.Mode } } = {}
	for player, entry in queued do
		if not entry.traveling and DungeonService.Busy(player) then
			-- Entró a una partida por la puerta: deja la cola.
			leaveQueue(player)
		elseif not entry.traveling then
			keys[queueKey(entry.dungeon, entry.mode)] = { dungeon = entry.dungeon, mode = entry.mode }
			-- Renueva su entrada para que no caduque mientras espera.
			if not STUDIO and os.clock() - entry.refreshedAt >= REFRESH then
				entry.refreshedAt = os.clock()
				task.spawn(put, queueKey(entry.dungeon, entry.mode), {
					Id = player.UserId,
					Role = entry.role,
					At = entry.at,
					Job = game.JobId,
					Bonus = entry.bonus,
				})
			end
			local match = takeMatch(player.UserId)
			if match then
				travel(player, match)
			end
		end
	end
	for key, info in keys do
		task.spawn(matchQueue, key, info.dungeon, info.mode)
	end
	for player, entry in queued do
		if not entry.traveling then
			push(player)
		end
	end
end

function FinderService:Start()
	if ServerRole.Dungeon then
		return
	end
	syncRemote = Remotes.Event("FinderSync")
	noticeRemote = Remotes.Event("ZoneNotice")

	Remotes.OnServerInvoke("FinderAction", function(player, action, dungeon, mode)
		if action == "Join" then
			return join(player, dungeon, mode)
		elseif action == "Leave" then
			local entry = queued[player]
			if entry and not entry.traveling then
				leaveQueue(player)
			end
			return true, nil
		elseif action == "Status" then
			return true, status(player)
		end
		return false, "Invalid"
	end)
	Players.PlayerRemoving:Connect(function(player)
		local entry = queued[player]
		if entry and not entry.traveling then
			task.spawn(remove, queueKey(entry.dungeon, entry.mode), player.UserId)
		end
		queued[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(POLL)
			local ok, err = pcall(poll)
			if not ok then
				warn(`[FinderService] {err}`)
			end
		end
	end)
end

return FinderService
