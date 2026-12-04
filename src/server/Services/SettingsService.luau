--!strict
-- Opciones del jugador (teclas, gráficos, volumen): las manda al cliente al
-- cargar su perfil y guarda las que el cliente cambia, validadas con
-- Data/Settings.Sanitize. Casi todas solo afectan a su cliente, pero se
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

-- Lo que ven los demás: WeaponService lee si oculta el casco.
local function publish(player: Player, settings: Settings.PlayerSettings)
	player:SetAttribute("HideHelmet", if settings.HideHelmet then true else nil)
end

function SettingsService:Start()
	syncRemote = Remotes.Event("SettingsSync")

	DataService.OnLoaded(function(player, data)
		-- Perfiles viejos o con datos fuera de regla quedan válidos.
		data.Settings = Settings.Sanitize(data.Settings)
		publish(player, data.Settings)
		sync(player)
	end)
	Remotes.OnServerEvent("RequestSettings", sync)
	Remotes.OnServerEvent("SaveSettings", function(player, raw)
		local data = DataService.Get(player)
		if data then
			data.Settings = Settings.Sanitize(raw)
			publish(player, data.Settings)
		end
	end)
end

return SettingsService
