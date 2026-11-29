--!strict
-- Opciones del jugador en el cliente: qué tecla tiene cada acción, modo de
-- gráficos y volumen por grupo de sonido. Llegan del perfil (SettingsSync) y se
-- guardan en el servidor un segundo después del último cambio (SaveSettings).
--
-- Los controladores preguntan con SettingsController.Pressed(input, "Dodge") en
-- vez de comparar con una tecla fija. Mientras el menú espera una tecla nueva,
-- ninguna acción responde.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Settings = require(ReplicatedStorage.Shared.Data.Settings)

local SAVE_DELAY = 1

local player = Players.LocalPlayer

local SettingsController = {}

local current: Settings.PlayerSettings = Settings.Default()
local capturing = false
local saveToken = 0
local listeners: { () -> () } = {}

local function apply()
	-- Feedback/Quality lee este atributo (sin él, automático).
	player:SetAttribute("GraphicsMode", if current.Graphics == "Auto" then nil else current.Graphics)
	for group, volume in current.Volumes do
		local soundGroup = SoundService:FindFirstChild(group)
		if soundGroup and soundGroup:IsA("SoundGroup") then
			soundGroup.Volume = volume
		end
	end
	for _, listener in listeners do
		task.spawn(listener)
	end
end

local function scheduleSave()
	saveToken += 1
	local token = saveToken
	task.delay(SAVE_DELAY, function()
		if token == saveToken then
			Remotes.Event("SaveSettings"):FireServer(current)
		end
	end)
end

-- Copia de las opciones actuales (para editarlas y pasarlas a Set).
function SettingsController.Get(): Settings.PlayerSettings
	return Settings.Sanitize(current)
end

-- Cambia las opciones: se aplican ya y se guardan al rato.
function SettingsController.Set(settings: Settings.PlayerSettings)
	current = Settings.Sanitize(settings)
	apply()
	scheduleSave()
end

-- Avisa cada vez que cambian las opciones (para redibujar teclas en la barra).
function SettingsController.OnChanged(listener: () -> ())
	table.insert(listeners, listener)
end

function SettingsController.KeyOf(actionId: string): Enum.KeyCode?
	return Settings.KeyOf(current, actionId)
end

-- Si `input` es la tecla de la acción.
function SettingsController.Pressed(input: InputObject, actionId: string): boolean
	if capturing or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return false
	end
	local keyCode = Settings.KeyOf(current, actionId)
	return keyCode ~= nil and input.KeyCode == keyCode
end

-- Texto corto de una tecla para mostrar ("1", "Q"), según el teclado del jugador.
function SettingsController.KeyLabel(keyCode: Enum.KeyCode?): string
	if not keyCode then
		return "-"
	end
	local text = UserInputService:GetStringForKeyCode(keyCode)
	if text ~= "" and text ~= " " then
		return string.upper(text)
	end
	return keyCode.Name
end

-- Texto de la tecla de una acción.
function SettingsController.ActionLabel(actionId: string): string
	return SettingsController.KeyLabel(Settings.KeyOf(current, actionId))
end

-- El menú está esperando una tecla nueva: las acciones no responden.
function SettingsController.SetCapturing(value: boolean)
	capturing = value
end

function SettingsController:Start()
	Remotes.Event("SettingsSync").OnClientEvent:Connect(function(saved: unknown)
		current = Settings.Sanitize(saved)
		apply()
	end)
	apply()
	Remotes.Event("RequestSettings"):FireServer()
end

return SettingsController
