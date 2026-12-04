--!strict
-- Opciones del jugador (menú de opciones): teclas, gráficos y volumen. Se
-- guardan en su perfil (DataService) y el servidor las valida con Sanitize
-- antes de guardarlas, así un cliente no puede guardar cualquier cosa.
--
-- Teclas: cada acción tiene su tecla por defecto (PLAN.md, "Controles") y se
-- guardan por nombre de KeyCode ("Q"). El ataque básico va con el clic y el
-- movimiento con las teclas de Roblox: no se reasignan.

export type GraphicsMode = "Auto" | "High" | "Low"

export type PlayerSettings = {
	Keys: { [string]: string }, -- acción → nombre de Enum.KeyCode
	Graphics: GraphicsMode,
	HideHelmet: boolean, -- no mostrar el casco puesto
	FoldQuests: boolean?, -- lista de encargos plegada; sin elegir, plegada solo en táctil
	Volumes: { [string]: number }, -- grupo de sonido (Data/Feedback.SoundGroups) → 0 a 1
}

export type ActionDef = { Id: string, Default: Enum.KeyCode }

-- En el orden del menú. Los nombres salen de la tabla de textos (Action.<Id>).
local ACTIONS: { ActionDef } = {
	{ Id = "Ability1", Default = Enum.KeyCode.One },
	{ Id = "Ability2", Default = Enum.KeyCode.Two },
	{ Id = "Ability3", Default = Enum.KeyCode.Three },
	{ Id = "Ability4", Default = Enum.KeyCode.Four },
	{ Id = "Ability5", Default = Enum.KeyCode.Five },
	{ Id = "Ability6", Default = Enum.KeyCode.Six },
	{ Id = "Ultimate", Default = Enum.KeyCode.R },
	{ Id = "Dodge", Default = Enum.KeyCode.Q },
	{ Id = "SwitchTarget", Default = Enum.KeyCode.T },
	{ Id = "Inventory", Default = Enum.KeyCode.I },
	{ Id = "Skills", Default = Enum.KeyCode.K },
	{ Id = "Options", Default = Enum.KeyCode.O },
	{ Id = "ReturnToCity", Default = Enum.KeyCode.H },
	{ Id = "Party", Default = Enum.KeyCode.P },
	{ Id = "Map", Default = Enum.KeyCode.M },
}

-- Teclas que no se pueden asignar: movimiento, salto, cámara y las de Roblox
-- (menú, chat, lista de jugadores).
local BLOCKED: { [Enum.KeyCode]: boolean } = {
	[Enum.KeyCode.W] = true,
	[Enum.KeyCode.A] = true,
	[Enum.KeyCode.S] = true,
	[Enum.KeyCode.D] = true,
	[Enum.KeyCode.Up] = true,
	[Enum.KeyCode.Down] = true,
	[Enum.KeyCode.Left] = true,
	[Enum.KeyCode.Right] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.Slash] = true,
	[Enum.KeyCode.Tab] = true,
	[Enum.KeyCode.Return] = true,
	[Enum.KeyCode.Backquote] = true,
	[Enum.KeyCode.LeftShift] = true, -- bloqueo de cámara
	[Enum.KeyCode.RightShift] = true,
	[Enum.KeyCode.None] = true,
}

local GRAPHICS_MODES: { GraphicsMode } = { "Auto", "High", "Low" }
local VOLUME_GROUPS = { "SFX", "Music", "Ambience", "Voice" }
local VOLUME_STEP = 0.1

local Settings = {}

Settings.Actions = ACTIONS
Settings.GraphicsModes = GRAPHICS_MODES
Settings.VolumeGroups = VOLUME_GROUPS
Settings.VolumeStep = VOLUME_STEP

local defaultKeys: { [string]: Enum.KeyCode } = {}
for _, action in ACTIONS do
	defaultKeys[action.Id] = action.Default
end

local keyCodes: { [string]: Enum.KeyCode } = {}
for _, keyCode in Enum.KeyCode:GetEnumItems() do
	keyCodes[keyCode.Name] = keyCode
end

-- Si una tecla de teclado se puede asignar a una acción.
function Settings.CanBind(keyCode: Enum.KeyCode): boolean
	if BLOCKED[keyCode] then
		return false
	end
	-- Solo teclado: nada de mando, ratón ni gestos.
	local value = keyCode.Value
	return value > 0 and value < 512
end

function Settings.Default(): PlayerSettings
	local keys = {}
	for _, action in ACTIONS do
		keys[action.Id] = action.Default.Name
	end
	local volumes = {}
	for _, group in VOLUME_GROUPS do
		volumes[group] = 1
	end
	return { Keys = keys, Graphics = "Auto", HideHelmet = false, Volumes = volumes }
end

-- Opciones válidas a partir de lo que mande el cliente (o de un perfil viejo):
-- lo que falte o no valga queda por defecto; una tecla repetida queda solo en la
-- primera acción y la otra vuelve a su tecla por defecto si está libre.
function Settings.Sanitize(raw: unknown): PlayerSettings
	local result = Settings.Default()
	if typeof(raw) ~= "table" then
		return result
	end
	local input = raw :: { [any]: any }

	if typeof(input.Keys) == "table" then
		local used: { [string]: boolean } = {}
		local pending: { ActionDef } = {}
		for _, action in ACTIONS do
			local name = input.Keys[action.Id]
			local keyCode = if typeof(name) == "string" then keyCodes[name] else nil
			if keyCode and Settings.CanBind(keyCode) and not used[keyCode.Name] then
				result.Keys[action.Id] = keyCode.Name
				used[keyCode.Name] = true
			else
				table.insert(pending, action)
			end
		end
		for _, action in pending do
			if used[action.Default.Name] then
				result.Keys[action.Id] = nil -- sin tecla hasta que el jugador le ponga una
			else
				result.Keys[action.Id] = action.Default.Name
				used[action.Default.Name] = true
			end
		end
	end

	if typeof(input.Graphics) == "string" and table.find(GRAPHICS_MODES, input.Graphics :: any) then
		result.Graphics = input.Graphics
	end

	result.HideHelmet = input.HideHelmet == true
	if typeof(input.FoldQuests) == "boolean" then
		result.FoldQuests = input.FoldQuests
	end

	if typeof(input.Volumes) == "table" then
		for _, group in VOLUME_GROUPS do
			local value = input.Volumes[group]
			if typeof(value) == "number" and value == value then
				result.Volumes[group] = math.clamp(math.round(value / VOLUME_STEP) * VOLUME_STEP, 0, 1)
			end
		end
	end
	return result
end

-- Tecla de una acción (nil si quedó sin tecla).
function Settings.KeyOf(settings: PlayerSettings, actionId: string): Enum.KeyCode?
	local name = settings.Keys[actionId]
	if name then
		return keyCodes[name]
	end
	return nil
end

-- Acción que usa esta tecla, si hay.
function Settings.ActionOf(settings: PlayerSettings, keyCode: Enum.KeyCode): string?
	for actionId, name in settings.Keys do
		if name == keyCode.Name then
			return actionId
		end
	end
	return nil
end

-- Asigna `keyCode` a la acción; si otra la usaba, intercambian teclas.
function Settings.Bind(settings: PlayerSettings, actionId: string, keyCode: Enum.KeyCode)
	local other = Settings.ActionOf(settings, keyCode)
	if other and other ~= actionId then
		settings.Keys[other] = settings.Keys[actionId]
	end
	settings.Keys[actionId] = keyCode.Name
end

function Settings.DefaultKey(actionId: string): Enum.KeyCode?
	return defaultKeys[actionId]
end

return Settings
