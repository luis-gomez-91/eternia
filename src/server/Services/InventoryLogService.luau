--!strict
-- Registro de cambios del inventario (PLAN.md, "Respaldo de datos"): cada botín,
-- equipar, quitar y devolución queda anotado, para poder devolver ítems perdidos.
--
-- Vive en un DataStore aparte del perfil ("InventoryLog", clave Player_<UserId>),
-- así un perfil dañado no se lleva su propio registro. Las entradas se juntan en
-- memoria y se guardan cada minuto, al salir el jugador y al cerrar el servidor,
-- con las últimas Log.MaxEntries por jugador. Si guardar falla quedan pendientes
-- para el próximo intento; en Studio sin acceso a las API se queda solo en
-- memoria.
--
-- Para ver lo perdido y devolverlo: ServerStorage.InventoryAdmin (ver
-- InventoryService).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Items = require(game:GetService("ReplicatedStorage").Shared.Data.Items)
local Log = require(ServerScriptService.Server.Inventory.Log)

local STORE_NAME = "InventoryLog"
local FLUSH_EVERY = 60

local InventoryLogService = {}

local store: DataStore? = nil
local storeOff = false -- Studio sin acceso a las API
local pending: { [number]: { Log.Entry } } = {} -- por UserId, sin guardar
local session: { [number]: { Log.Entry } } = {} -- por UserId, todo lo de esta sesión
local saving = 0 -- guardados en curso

local function keyOf(userId: number): string
	return `Player_{userId}`
end

-- Anota un cambio de un ítem del jugador.
function InventoryLogService.Record(player: Player, kind: Log.Kind, item: Items.Item, source: string?)
	InventoryLogService.RecordUser(player.UserId, kind, item, source)
end

-- Igual, por UserId (los bots de la prueba de carga usan Ids negativos).
function InventoryLogService.RecordUser(userId: number, kind: Log.Kind, item: Items.Item, source: string?)
	local entry = Log.Entry(kind, item, source)
	pending[userId] = Log.Append(pending[userId] or {}, { entry })
	session[userId] = Log.Append(session[userId] or {}, { entry })
end

local function flush(userId: number)
	local entries = pending[userId]
	if not entries or #entries == 0 or not store or storeOff then
		return
	end
	pending[userId] = nil
	local target = store
	saving += 1
	local ok, err = pcall(function()
		target:UpdateAsync(keyOf(userId), function(old: { Log.Entry }?)
			return Log.Append(old or {}, entries)
		end)
	end)
	saving -= 1
	if not ok then
		-- Vuelven adelante de lo que se anotó mientras tanto.
		pending[userId] = Log.Append(entries, pending[userId] or {})
		-- En Studio sin acceso a las API se apaga el guardado; un error pasajero
		-- (p. ej. HTTP 500) no, y lo pendiente se reintenta en el próximo guardado.
		local denied = string.find(tostring(err), "403", 1, true) ~= nil
			or string.find(tostring(err), "Studio", 1, true) ~= nil
			or string.find(tostring(err), "publish", 1, true) ~= nil
		if RunService:IsStudio() and denied then
			storeOff = true
			warn(`[InventoryLog] Sin acceso a DataStore en Studio, el registro queda en memoria: {err}`)
		else
			warn(`[InventoryLog] No se pudo guardar el registro de {userId}: {err}`)
		end
	end
end

-- Registro completo de un jugador: lo guardado más lo pendiente. Si no hay
-- DataStore (Studio sin acceso), solo lo de esta sesión.
function InventoryLogService.Read(userId: number): { Log.Entry }
	if not store or storeOff then
		return session[userId] or {}
	end
	local ok, saved = pcall(function()
		return store:GetAsync(keyOf(userId))
	end)
	if not ok then
		warn(`[InventoryLog] No se pudo leer el registro de {userId}: {saved}`)
		return session[userId] or {}
	end
	return Log.Append(saved or {}, pending[userId] or {})
end

-- Guarda lo pendiente de alguien que se fue y suelta su registro de la sesión.
function InventoryLogService.Release(userId: number)
	flush(userId)
	session[userId] = nil
end

function InventoryLogService:Init()
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		storeOff = true
		warn(`[InventoryLog] Sin DataStore, el registro queda en memoria: {result}`)
	end
end

function InventoryLogService:Start()
	Players.PlayerRemoving:Connect(function(player)
		InventoryLogService.Release(player.UserId)
	end)
	game:BindToClose(function()
		for userId in pending do
			task.spawn(flush, userId)
		end
		-- Espera a que terminen (BindToClose da hasta 30 s).
		local deadline = os.clock() + 25
		while saving > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(FLUSH_EVERY)
			for userId in pending do
				task.spawn(flush, userId)
			end
		end
	end)
end

return InventoryLogService
