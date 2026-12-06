--!strict
-- Mazmorras en el cliente (el servidor, DungeonService, valida todo):
--   * Puerta de la mazmorra (etiqueta "DungeonDoor"): su prompt abre el
--     diálogo con normal y difícil (nivel de cada uno; difícil pide grupo de 4)
--     y entra con el remoto DungeonAction. Si no se puede, el diálogo dice por qué.
--   * Panel de la partida (DungeonSync): el nombre y, debajo, modo, jefes
--     derrotados y tiempo. En PC a la derecha, a media altura (donde va el del evento de
--     zona, que en una mazmorra no hay); en táctil arriba a la izquierda,
--     angosto para no tapar los marcos del grupo.
--   * Cofre personal (etiqueta "DungeonChest"): el texto del prompt en su
--     idioma y apagado cuando ya lo abrió.
-- Los avisos (punto de control, reja, final, cofre) llegan por ZoneNotice
-- (ZoneController).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FeedbackController = require(script.Parent.FeedbackController)
local Dialogue = require(script.Parent.Parent.Util.Dialogue)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local ACCENT = Color3.fromRGB(200, 150, 255) -- morado de la zona, aclarado para leerse
local PANEL_WIDTH = if TOUCH then 140 else 240

local player = Players.LocalPlayer

type State = {
	Dungeon: string,
	Mode: string,
	Bosses: number,
	BossTotal: number,
	StartedAt: number,
	FinishedAt: number?,
	ChestOpened: boolean,
	Cleared: { string }?, -- Id de las salas limpias (para el mapa)
	Origin: Vector3?, -- origen de la partida en el mundo
}

local DungeonController = {}

-- Luz de cada mazmorra (solo en este cliente: el resto del servidor no cambia).
-- La Guarida es una cueva oscura donde se lee el camino por las antorchas y los
-- cristales; la Tumba, una cripta de luz cálida y baja.
local MOODS = {
	-- Desde que es una cueva cerrada (6 dic 2026) no entra el cielo: más ambiente.
	BlackrootDen = {
		Ambient = Color3.fromRGB(84, 70, 104),
		OutdoorAmbient = Color3.fromRGB(84, 70, 104),
		Brightness = 0.4,
		FogColor = Color3.fromRGB(18, 12, 28),
		FogDensity = 0.3,
		Haze = 1.6,
	},
	ForgottenTomb = {
		Ambient = Color3.fromRGB(62, 48, 38),
		OutdoorAmbient = Color3.fromRGB(62, 48, 38),
		Brightness = 0.6,
		FogColor = Color3.fromRGB(46, 32, 20),
		FogDensity = 0.3,
		Haze = 1.2,
	},
}
local moodTween: Tween? = nil
local moodAtmosphere: Atmosphere? = nil
local moodSaved: { [string]: any }? = nil
local moodActive: string? = nil

local function setMood(id: string?)
	if id == moodActive then
		return
	end
	moodActive = id
	if moodTween then
		moodTween:Cancel()
		moodTween = nil
	end
	local mood = id and MOODS[id]
	local info = TweenInfo.new(1.5)
	if mood then
		if not moodSaved then
			local existing = Lighting:FindFirstChildOfClass("Atmosphere")
			moodSaved = {
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				Brightness = Lighting.Brightness,
				Existing = existing,
				ExistingDensity = existing and existing.Density,
				ExistingColor = existing and existing.Color,
				ExistingDecay = existing and existing.Decay,
				ExistingHaze = existing and existing.Haze,
			}
			if existing then
				moodAtmosphere = existing
			else
				local atmosphere = Instance.new("Atmosphere")
				atmosphere.Density = 0
				atmosphere.Offset = 0
				atmosphere.Name = "DungeonMood"
				atmosphere.Parent = Lighting
				moodAtmosphere = atmosphere
			end
		end
		local atmosphere = moodAtmosphere :: Atmosphere
		atmosphere.Color = mood.FogColor
		atmosphere.Decay = mood.FogColor
		atmosphere.Haze = mood.Haze
		local tween = TweenService:Create(Lighting, info, {
			Ambient = mood.Ambient,
			OutdoorAmbient = mood.OutdoorAmbient,
			Brightness = mood.Brightness,
		})
		tween:Play()
		moodTween = tween
		TweenService:Create(atmosphere, info, { Density = mood.FogDensity }):Play()
	elseif moodSaved then
		local saved = moodSaved
		moodSaved = nil
		local atmosphere = moodAtmosphere
		moodAtmosphere = nil
		local tween = TweenService:Create(Lighting, info, {
			Ambient = saved.Ambient,
			OutdoorAmbient = saved.OutdoorAmbient,
			Brightness = saved.Brightness,
		})
		tween:Play()
		moodTween = tween
		if atmosphere then
			local existing = saved.Existing
			if existing then
				TweenService:Create(atmosphere, info, {
					Density = saved.ExistingDensity,
					Color = saved.ExistingColor,
					Decay = saved.ExistingDecay,
					Haze = saved.ExistingHaze,
				}):Play()
			else
				local fade = TweenService:Create(atmosphere, info, { Density = 0 })
				fade.Completed:Once(function()
					atmosphere:Destroy()
				end)
				fade:Play()
			end
		end
	end
end

local state: State? = nil
local changed = Instance.new("BindableEvent")
local panel: Frame
local title: TextLabel
local info: TextLabel

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Puerta ------------------------------------------------------------------------

local showDoor: (def: Dungeons.DungeonDef, text: string?) -> ()

local function enter(def: Dungeons.DungeonDef, mode: Dungeons.Mode)
	FeedbackController.PlayUi("Click")
	local ok, reason, name = Remotes.Function("DungeonAction"):InvokeServer("Start", mode)
	if ok == true then
		Dialogue.Close()
		return
	end
	local key = if typeof(reason) == "string" then `Dungeon.Error.{reason}` else "Dungeon.Error.Invalid"
	local args: { [string]: any } = {
		name = if typeof(name) == "string" then name else "",
		level = def.MinLevel[mode],
		players = Dungeons.HardPlayers,
	}
	showDoor(def, Locale.T(key, args))
end

showDoor = function(def: Dungeons.DungeonDef, text: string?)
	local name = Locale.T(`Dungeon.{def.Id}`)
	local body = text
		or Locale.T("Dungeon.Door", {
			normal = def.MinLevel.Normal,
			hard = def.MinLevel.Hard,
			players = Dungeons.HardPlayers,
		})
	Dialogue.Show(name, body, {
		{
			Text = Locale.T(
				"Dungeon.EnterMode",
				{ mode = Locale.T("Dungeon.Mode.Normal"), level = def.MinLevel.Normal }
			),
			OnClick = function()
				enter(def, "Normal")
			end,
		},
		{
			Text = Locale.T("Dungeon.EnterMode", { mode = Locale.T("Dungeon.Mode.Hard"), level = def.MinLevel.Hard }),
			OnClick = function()
				enter(def, "Hard")
			end,
		},
		{
			Text = Locale.T("Dungeon.Leave"),
			OnClick = function()
				Dialogue.Close()
			end,
		},
	})
end

local function addDoor(door: Instance)
	local id = door:GetAttribute("Dungeon")
	local def = if typeof(id) == "string" then Dungeons.ById[id] else nil
	if not def or not door:IsA("BasePart") then
		return
	end
	local function setup(prompt: ProximityPrompt)
		prompt.ActionText = Locale.T("Dungeon.Prompt")
		prompt.ObjectText = Locale.T(`Dungeon.{def.Id}`)
		prompt.Triggered:Connect(function()
			Dialogue.Open(door)
			showDoor(def)
		end)
	end
	local prompt = door:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		setup(prompt)
	else
		door.ChildAdded:Connect(function(child)
			if child:IsA("ProximityPrompt") then
				setup(child)
			end
		end)
	end
end

-- Cofre personal ----------------------------------------------------------------

local function paintChest(lid: Instance)
	local prompt = lid:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		return
	end
	prompt.ActionText = Locale.T("Chest.Prompt")
	prompt.ObjectText = Locale.T("Dungeon.ChestObject")
	prompt.Enabled = state ~= nil and state.FinishedAt ~= nil and not state.ChestOpened
end

local function paintChests()
	for _, lid in CollectionService:GetTagged("DungeonChest") do
		paintChest(lid)
	end
end

local function paintShortcut(door: Instance)
	local prompt = door:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = Locale.T("Dungeon.ShortcutPrompt")
		prompt.ObjectText = Locale.T("Dungeon.ShortcutObject")
	end
end

local function addShortcut(door: Instance)
	paintShortcut(door)
	door.ChildAdded:Connect(function()
		paintShortcut(door)
	end)
end

-- Cofre de una sala opcional: el servidor dice si ya lo abrió.
local function paintSideChest(lid: Instance)
	local prompt = lid:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.ActionText = Locale.T("Chest.Prompt")
		prompt.ObjectText = Locale.T("Dungeon.SideChestObject")
	end
end

local function addSideChest(lid: Instance)
	paintSideChest(lid)
	lid.ChildAdded:Connect(function()
		paintSideChest(lid)
	end)
end

local function addChest(lid: Instance)
	paintChest(lid)
	-- El prompt puede llegar después que la tapa.
	lid.ChildAdded:Connect(function()
		paintChest(lid)
	end)
end

-- Panel -------------------------------------------------------------------------

local function refresh()
	local current = state
	panel.Visible = current ~= nil
	setMood(current and current.Dungeon or nil)
	if not current then
		return
	end
	title.Text = Locale.T(`Dungeon.{current.Dungeon}`)
	info.TextColor3 = if current.FinishedAt then ACCENT else TEXT
	paintChests()
end

local function onSync(value: unknown)
	if typeof(value) == "table" and typeof((value :: any).Dungeon) == "string" then
		state = value :: any
	else
		state = nil
	end
	refresh()
	changed:Fire()
end

local function buildUi()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Dungeon"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "RunPanel"
	panel.AnchorPoint = if TOUCH then Vector2.new(0, 0) else Vector2.new(1, 0)
	panel.Position = if TOUCH then UDim2.fromOffset(12, 4) else UDim2.new(1, -12, 0, 70) -- donde afuera va el minimapa (o debajo, si hay)
	panel.Size = UDim2.fromOffset(PANEL_WIDTH, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = DARK
	panel.BackgroundTransparency = 0.35
	panel.Visible = false
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, if TOUCH then 5 else 8)
	end
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = panel

	local function label(order: number, size: number, color: Color3, font: Enum.Font): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Font = font
		l.TextSize = size
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = panel
		return l
	end
	title = label(1, if TOUCH then 13 else 16, ACCENT, Enum.Font.GothamBold)
	info = label(2, if TOUCH then 12 else 14, TEXT, Enum.Font.Gotham)

	-- En PC, la lista de encargos se corre debajo del panel (QuestController).
	local function shareHeight()
		player:SetAttribute("RunPanelHeight", if panel.Visible and not TOUCH then panel.AbsoluteSize.Y + 8 else 0)
	end
	-- En PC, debajo del minimapa (en las mazmorras de cueva hay mapa).
	local function placePanel()
		if not TOUCH then
			local minimap = player:GetAttribute("MinimapHeight")
			panel.Position = UDim2.new(1, -12, 0, 70 + (if typeof(minimap) == "number" then minimap else 0))
		end
	end
	placePanel()
	player:GetAttributeChangedSignal("MinimapHeight"):Connect(placePanel)
	panel:GetPropertyChangedSignal("Visible"):Connect(shareHeight)
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(shareHeight)
end

function DungeonController:Start()
	buildUi()
	Remotes.Event("DungeonSync").OnClientEvent:Connect(onSync)

	for _, door in CollectionService:GetTagged("DungeonDoor") do
		addDoor(door)
	end
	CollectionService:GetInstanceAddedSignal("DungeonDoor"):Connect(addDoor)
	-- El cofre aparece al final (y con streaming puede llegar después).
	CollectionService:GetInstanceAddedSignal("DungeonChest"):Connect(addChest)
	CollectionService:GetInstanceAddedSignal("DungeonShortcut"):Connect(addShortcut)
	CollectionService:GetInstanceAddedSignal("DungeonSideChest"):Connect(addSideChest)
	for _, door in CollectionService:GetTagged("DungeonShortcut") do
		addShortcut(door)
	end

	RunService.Heartbeat:Connect(function()
		local current = state
		if current then
			local ends = current.FinishedAt or workspace:GetServerTimeNow()
			-- Modo, jefes y tiempo en una línea (en táctil el panel va sobre otros botones).
			info.Text = `{Locale.T(`Dungeon.Mode.{current.Mode}`)} · {Locale.T(
				"Dungeon.Bosses",
				{ done = current.Bosses, total = current.BossTotal }
			)} · {clock(ends - current.StartedAt)}`
		end
	end)
end

-- Id de la mazmorra en que está el jugador, o nil (MusicController).
function DungeonController.CurrentDungeon(): string?
	return state and state.Dungeon or nil
end

-- Origen de la partida en el mundo (MapController).
function DungeonController.Origin(): Vector3?
	return state and state.Origin or nil
end

-- Salas limpias de la partida, por Id (MapController).
function DungeonController.Cleared(): { [string]: boolean }
	local list = {}
	for _, id in state and state.Cleared or {} do
		list[id] = true
	end
	return list
end

-- Llama a `callback` cada vez que llega la partida (MapController).
function DungeonController.OnChanged(callback: () -> ())
	changed.Event:Connect(callback)
end

return DungeonController
