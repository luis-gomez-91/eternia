--!strict
-- Lo de cada zona en el cliente (el servidor, ZoneService, valida todo):
--   * Avisos de la zona (ZoneNotice): el élite apareció, el evento se acerca,
--     empieza o termina, la medalla y lo que dio, los cofres abiertos y los de
--     la mazmorra (punto de control, reja, final y cofre personal) y las
--     fogatas descubiertas (WorldService).
--   * Panel del evento de zona mientras el jugador está en esa zona: nombre,
--     vida del objetivo, oleada y tiempo (ReplicatedStorage.ZoneEvents). En
--     PC a la derecha, a media altura; en táctil en la esquina de arriba a la
--     izquierda (libre: a la derecha están los botones y abajo el selector de
--     clase y el joystick).
--   * Cofres escondidos (etiqueta "HiddenChest"): el texto del prompt en su
--     idioma y apagado para quien ya lo abrió (ChestSync) o no cumple su
--     `Requires`; la tapa abierta se ve gris.
--   * Cortinas de raíces (etiqueta "RootCurtain"): se abren (sin colisión y
--     casi transparentes, solo para este jugador) al entregar su encargo.
--   * Empuje de los ataques de mob (Knockback): el personaje es del cliente.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local World = require(ReplicatedStorage.Shared.Data.World)
local ZoneEvents = require(ReplicatedStorage.Shared.Data.ZoneEvents)
local FeedbackController = require(script.Parent.FeedbackController)
local QuestController = require(script.Parent.QuestController)
local TargetFrameController = require(script.Parent.TargetFrameController)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(175, 168, 158)
local GOLD = Color3.fromRGB(255, 205, 60)
local ACCENT = Color3.fromRGB(200, 150, 255) -- morado de la zona, aclarado para leerse
local TARGET_FILL = Color3.fromRGB(225, 175, 80)
local OPENED = Color3.fromRGB(120, 115, 105)
local NOTICE_HOLD = 4
local KNOCKBACK_TIME = 0.25
local PANEL_WIDTH = if TOUCH then 180 else 240

local player = Players.LocalPlayer

local ZoneController = {}

local opened: { [string]: boolean } = {}
local notice: TextLabel
local panel: Frame
local panelTitle: TextLabel
local panelFill: Frame
local panelHealth: TextLabel
local panelInfo: TextLabel

-- Avisos -----------------------------------------------------------------------

local noticeStamp = 0

local function showNotice(text: string, color: Color3?)
	notice.Text = text
	notice.TextColor3 = color or TEXT
	notice.TextTransparency = 0
	notice.TextStrokeTransparency = 0.3
	local stamp = os.clock()
	noticeStamp = stamp
	task.delay(NOTICE_HOLD, function()
		if noticeStamp == stamp then
			TweenService:Create(notice, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function onNotice(key: unknown, args: unknown, keys: unknown)
	if typeof(key) ~= "string" then
		return
	end
	local values: { [string]: any } = if typeof(args) == "table" then table.clone(args) else {}
	if typeof(keys) == "table" then
		for name, textKey in keys :: { [string]: any } do
			if typeof(textKey) == "string" then
				values[name] = Locale.T(textKey)
			end
		end
	end
	for name, value in values do
		if typeof(value) == "number" then
			values[name] = Locale.Number(value)
		end
	end
	local color = TEXT
	local sound = "Click"
	if key == "Chest.Opened" or key == "Event.Reward" or string.find(key, "^Dungeon%.C[oh]") then
		-- También el final de la mazmorra y su cofre (DungeonService).
		color, sound = GOLD, "QuestComplete"
	elseif
		key == "Elite.Spawned"
		or key == "Campfire.Discovered"
		or key == "MobRank.Spawned"
		or key == "Dungeon.Checkpoint"
		or key == "Dungeon.GateOpen"
		or string.find(key, "%.Warning$")
		or string.find(key, "%.Start$")
	then
		color, sound = ACCENT, "QuestReady"
	elseif string.find(key, "%.Lost$") or key == "Event.NoReward" or string.find(key, "^Dungeon%.Error") then
		color = MUTED
	end
	showNotice(Locale.T(key, values), color)
	FeedbackController.PlayUi(sound)
	-- Cuerno o ráfaga propios del evento al empezar.
	local eventId = string.match(key, "^Event%.(%w+)%.Start$")
	local eventDef = eventId and ZoneEvents.ById[eventId]
	if eventDef then
		FeedbackController.PlayLocal(eventDef.StartCue)
	end
end

-- Panel del evento ---------------------------------------------------------------

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Estado del evento en curso o por empezar en la zona del jugador
-- (ReplicatedStorage.ZoneEvents, de ZoneService).
local function activeEvent(): Configuration?
	local folder = ReplicatedStorage:FindFirstChild("ZoneEvents")
	local zone = player:GetAttribute("Zone")
	for _, status in if folder then folder:GetChildren() else {} do
		if status:IsA("Configuration") and status:GetAttribute("State") and status:GetAttribute("Zone") == zone then
			return status
		end
	end
	return nil
end

-- Ráfagas oídas por evento (el contador "Gusts" de su estado).
local heardGusts: { [string]: number } = {}

local function updatePanel()
	local status = activeEvent()
	if status then
		local gusts = status:GetAttribute("Gusts")
		gusts = if typeof(gusts) == "number" then gusts else 0
		local heard = heardGusts[status.Name]
		local eventDef = ZoneEvents.ById[status.Name]
		if heard and gusts > heard and eventDef and eventDef.GustCue then
			FeedbackController.PlayLocal(eventDef.GustCue)
		end
		heardGusts[status.Name] = gusts
	end
	panel.Visible = status ~= nil
	if not status then
		return
	end
	local state = status:GetAttribute("State")
	local at = status:GetAttribute("At")
	local left = if typeof(at) == "number" then at - workspace:GetServerTimeNow() else 0
	local health = status:GetAttribute("Health")
	local maxHealth = status:GetAttribute("MaxHealth")
	panelTitle.Text = Locale.T(`Event.{status.Name}`)
	if typeof(health) == "number" and typeof(maxHealth) == "number" and maxHealth > 0 then
		panelFill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
		panelHealth.Text = `{Locale.T(`Event.{status.Name}.Target`)} {math.round(100 * health / maxHealth)}%`
	end
	local info
	if state == "Warning" then
		info = Locale.T("Event.StartsIn", { time = clock(left) })
	else
		local wave = status:GetAttribute("Wave")
		local waves = status:GetAttribute("Waves")
		local waveText = if typeof(wave) == "number" and typeof(waves) == "number"
			then Locale.T("Event.Wave", { wave = wave, total = waves })
			else ""
		info = `{waveText} · {clock(left)}`
	end
	-- En táctil, para que el panel ocupe poco alto, solo el tiempo y dentro
	-- de la barra.
	if TOUCH then
		panelHealth.Text ..= ` · {clock(left)}`
	else
		panelInfo.Text = info
	end
end

-- Cofres y cortinas --------------------------------------------------------------

local function chestAvailable(lid: BasePart): boolean
	local id = lid:GetAttribute("Chest")
	local chestDef = if typeof(id) == "string" then World.Chests[id] else nil
	if not chestDef or opened[chestDef.Id] then
		return false
	end
	return chestDef.Requires == nil or QuestController.State().Done[chestDef.Requires] == true
end

local function paintChest(lid: Instance)
	if not lid:IsA("BasePart") then
		return
	end
	local prompt = lid:FindFirstChildOfClass("ProximityPrompt")
	local available = chestAvailable(lid)
	if prompt then
		local key = prompt:GetAttribute("TextKey")
		local objectKey = prompt:GetAttribute("ObjectKey")
		if typeof(key) == "string" then
			prompt.ActionText = Locale.T(key)
		end
		if typeof(objectKey) == "string" then
			prompt.ObjectText = Locale.T(objectKey)
		end
		prompt.Enabled = available
	end
	local id = lid:GetAttribute("Chest")
	if typeof(id) == "string" and opened[id] then
		lid.Color = OPENED
	end
end

local function paintCurtain(curtain: Instance)
	if not curtain:IsA("BasePart") then
		return
	end
	local quest = curtain:GetAttribute("Quest")
	local open = typeof(quest) == "string" and QuestController.State().Done[quest] == true
	curtain.CanCollide = not open
	curtain.Transparency = if open then 0.85 else 0
end

local function paintAll()
	for _, lid in CollectionService:GetTagged("HiddenChest") do
		paintChest(lid)
	end
	for _, curtain in CollectionService:GetTagged("RootCurtain") do
		paintCurtain(curtain)
	end
end

-- Arranque -------------------------------------------------------------------

local function buildUi()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Zone"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	notice = Instance.new("TextLabel")
	notice.Name = "ZoneNotice"
	notice.AnchorPoint = Vector2.new(0.5, 0)
	-- En táctil, debajo del seguimiento de encargos (arriba al centro).
	notice.Position = UDim2.fromScale(0.5, if TOUCH then 0.56 else 0.22)
	notice.Size = UDim2.new(0.8, 0, 0, 28)
	notice.BackgroundTransparency = 1
	notice.Font = Enum.Font.GothamBold
	notice.TextSize = if TOUCH then 17 else 20
	notice.TextWrapped = true
	notice.TextTransparency = 1
	notice.TextStrokeTransparency = 1
	notice.Text = ""
	notice.Parent = gui

	panel = Instance.new("Frame")
	panel.Name = "EventPanel"
	panel.AnchorPoint = if TOUCH then Vector2.new(0, 0) else Vector2.new(1, 0)
	panel.Position = if TOUCH then UDim2.fromOffset(12, TargetFrameController.Bottom) else UDim2.new(1, -174, 0, 110) -- a la izquierda del minimapa, bajo la barra del jefe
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
	layout.Padding = UDim.new(0, 4)
	layout.Parent = panel

	local function label(order: number, size: number, color: Color3, font: Enum.Font): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, size + 4)
		l.Font = font
		l.TextSize = size
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.5
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = panel
		return l
	end
	panelTitle = label(1, if TOUCH then 13 else 16, ACCENT, Enum.Font.GothamBold)
	local back = Instance.new("Frame")
	back.LayoutOrder = 2
	back.Size = UDim2.new(1, 0, 0, if TOUCH then 13 else 16)
	back.BackgroundColor3 = Color3.fromRGB(45, 40, 35)
	back.BorderSizePixel = 0
	back.Parent = panel
	panelFill = Instance.new("Frame")
	panelFill.BackgroundColor3 = TARGET_FILL
	panelFill.BorderSizePixel = 0
	panelFill.Size = UDim2.fromScale(1, 1)
	panelFill.Parent = back
	panelHealth = Instance.new("TextLabel")
	panelHealth.BackgroundTransparency = 1
	panelHealth.Size = UDim2.fromScale(1, 1)
	panelHealth.Font = Enum.Font.GothamBold
	panelHealth.TextSize = 12
	panelHealth.TextColor3 = TEXT
	panelHealth.TextStrokeTransparency = 0.4
	panelHealth.ZIndex = 2
	panelHealth.Parent = back
	panelInfo = label(3, 13, MUTED, Enum.Font.Gotham)
	panelInfo.Visible = not TOUCH
end

-- Empuje: una fuerza corta sobre la raíz (la velocidad sola la anula el
-- control del personaje en el cuadro siguiente).
local function onKnockback(velocity: unknown)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if typeof(velocity) ~= "Vector3" or not root or not root:IsA("BasePart") then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Knockback"
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VectorVelocity = velocity
	push.MaxForce = math.huge
	push.Parent = attachment
	Debris:AddItem(attachment, KNOCKBACK_TIME)
end

function ZoneController:Start()
	buildUi()
	Remotes.Event("ZoneNotice").OnClientEvent:Connect(onNotice)
	Remotes.Event("Knockback").OnClientEvent:Connect(onKnockback)
	Remotes.Event("ChestSync").OnClientEvent:Connect(function(state: unknown)
		opened = if typeof(state) == "table" then state :: { [string]: boolean } else {}
		paintAll()
	end)
	QuestController.OnChanged(paintAll)
	CollectionService:GetInstanceAddedSignal("HiddenChest"):Connect(function(lid)
		task.defer(paintChest, lid)
	end)
	CollectionService:GetInstanceAddedSignal("RootCurtain"):Connect(paintCurtain)
	paintAll()
	task.spawn(function()
		while true do
			task.wait(0.25)
			updatePanel()
		end
	end)
end

return ZoneController
