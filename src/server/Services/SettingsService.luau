--!strict
-- Opciones del jugador (teclas, gráficos, volumen): las manda al cliente al
-- cargar su perfil y guarda las que el cliente cambia, validadas con
-- Data/Settings.Sanitize. Las opciones solo afectan a su cliente, pero se
-- guardan en el servidor para que lo sigan a cualquier dispositivo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Settings = require(ReplicatedStorage.Shared.Data.Settings)
local DataService = require(script.Parent.DataService)

local SettingsService = {}

local syncRemote: RemoteEvent

local function sync(player: Player)
	local data = DataService.Get(player)
	if data then
		syncRemote:FireClient(player, data.Settings)
	end
end

function SettingsService:Start()
	syncRemote = Remotes.Event("SettingsSync")

	DataService.OnLoaded(function(player, data)
		-- Perfiles viejos o con datos fuera de regla quedan válidos.
		data.Settings = Settings.Sanitize(data.Settings)
		sync(player)
	end)
	Remotes.OnServerEvent("RequestSettings", sync)
	Remotes.OnServerEvent("SaveSettings", function(player, raw)
		local data = DataService.Get(player)
		if data then
			data.Settings = Settings.Sanitize(raw)
		end
	end)
end

return SettingsService
