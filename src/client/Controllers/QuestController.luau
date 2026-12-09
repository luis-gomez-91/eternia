--!strict
-- Encargos e historia en el cliente (reglas en Data/Quests; el servidor,
-- QuestService, valida todo y manda el estado por QuestSync):
--   * Seguimiento en pantalla (en PC a la derecha bajo el minimapa; en táctil
--     arriba, a la izquierda de los botones de menú), que se pliega tocando su
--     título y queda como se dejó (Settings, FoldQuests): cada
--     encargo aceptado con su objetivo en curso ("Lobos Grises 3/6") o a quién
--     entregarlo. Los de historia, en dorado.
--   * Misión seguida (QuestController.Tracked): la que se toca en la lista o,
--     si no, la primera historia aceptada (o el primer encargo). Lleva un ◆
--     en la lista, la flecha en pantalla (QuestArrowController) y su marca
--     propia en el minimapa (MapController).
--   * Avisos al avanzar, al terminar un objetivo, al quedar para entregar y al
--     entregar (+XP y oro); y los de QuestNotice (escolta empezada o cortada).
--   * Tablones (etiqueta "QuestBoard"): cartel, marcador ("!" hay algo nuevo,
--     "?" algo para entregar) y el panel con los encargos de su subárea.
--   * Objetos de encargo (los faroles y la carreta, con ProximityPrompt del
--     servidor): el texto en el idioma del jugador, encendidos solo para quien
--     los necesita ahora, y los faroles prendidos para quien ya los activó.
--     Recibir daño suelta el prompt que se está manteniendo.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UiIcons = require(ReplicatedStorage.Shared.Data.UiIcons)
local Dialogue = require(script.Parent.Parent.Util.Dialogue)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(175, 168, 158)
local STORY = Color3.fromRGB(255, 215, 110)
local DONE = Color3.fromRGB(120, 220, 120)
local GOLD = Color3.fromRGB(255, 205, 60)
local LIT = Color3.fromRGB(255, 190, 90)
local UNLIT = Color3.fromRGB(90, 80, 70)
local ROOT_PULSE = Color3.fromRGB(140, 70, 200)
local PURIFIED = Color3.fromRGB(170, 235, 150)
local MARKER_TEXT = { Available = "!", Ready = "?" }
local TRACKER_WIDTH = if TOUCH then 170 else 240
local TRACKER_FOLDED = 130
local HEADER_HEIGHT = if TOUCH then 44 else 22
-- En PC, debajo del minimapa (o de los botones, donde no hay mapa); en táctil,
-- en la fila de los botones de menú, a su izquierda.
local TRACKER_TOP = 70
local TRACKER_MAX = if TOUCH then 2 else 4
local TOAST_HOLD = 2.5
local BOARD_DISTANCE = 10
local SIGN_DISTANCE = 60

local player = Players.LocalPlayer

local QuestController = {}

-- Ancho de la lista abierta: en táctil, el marco del objetivo va a su izquierda.
QuestController.TrackerWidth = TRACKER_WIDTH

local state: Quests.State = Quests.NewState()
local received = false
local listeners: { () -> () } = {}

type Board = { part: BasePart, subarea: string, marker: TextLabel, prompt: ProximityPrompt }
local boards: { [BasePart]: Board } = {}
-- Tablón con el panel abierto y el encargo elegido en él.
local openBoard: Board? = nil
local boardSelected: string? = nil

local trackerList: Frame
local trackerTitle: TextButton
local toast: TextLabel

local function level(): number
	return Progression.LevelOf(player)
end

-- Misión elegida en la lista (puede ya no estar aceptada).
local chosen: string? = nil

-- Misión seguida: la elegida si sigue aceptada; si no, la primera historia
-- aceptada y, sin historias, el primer encargo (en el orden de los datos).
function QuestController.Tracked(): string?
	if chosen and state.Active[chosen] then
		return chosen
	end
	for _, kind in { "Story", "Task" } do
		for _, def in Quests.List do
			if def.Kind == kind and state.Active[def.Id] then
				return def.Id
			end
		end
	end
	return nil
end

-- Estado de los encargos del jugador (vacío hasta que llega del servidor).
function QuestController.State(): Quests.State
	return state
end

-- Avisa cada vez que cambia el estado (para redibujar marcadores y diálogos).
function QuestController.OnChanged(listener: () -> ())
	table.insert(listeners, listener)
end

-- Pide aceptar o entregar al servidor; devuelve si se pudo.
function QuestController.Request(action: "Accept" | "TurnIn", id: string): boolean
	local ok, result = pcall(function()
		return Remotes.Function("QuestAction"):InvokeServer(action, id)
	end)
	local done = ok and result == true
	if not done then
		FeedbackController.PlayUi("Error")
	end
	return done
end

-- Texto del objetivo en curso ("Lobos Grises: 3/6") o a quién entregarlo.
function QuestController.GoalText(def: Quests.QuestDef, progress: Quests.Progress): string
	local objective = def.Objectives[progress.Step]
	if not objective then
		if def.Kind == "Task" then
			return Locale.T("Quest.ReturnToBoard")
		end
		return Locale.T("Quest.ReturnTo", { npc = Locale.T(`Npc.{def.TurnIn}`) })
	end
	return Locale.T(`Quest.{def.Id}.Goal{progress.Step}`, { done = progress.Count, total = objective.Count })
end

local function rewardText(def: Quests.QuestDef): string
	return Locale.T("Quest.Reward", { xp = Locale.Number(Quests.XpOf(def)), gold = Locale.Number(def.Gold) })
end

-- Avisos ------------------------------------------------------------------

local toastStamp = 0

local function showToast(text: string, color: Color3?, sound: string?)
	-- En PC el panel del tutorial ocupa arriba al centro: el aviso va encima.
	local tutorial = not TOUCH and player:GetAttribute("TutorialPanel") == true
	toast.Position = if tutorial then UDim2.new(0.5, 0, 0, 24) else UDim2.fromScale(0.5, 0.16)
	toast.Text = text
	toast.TextColor3 = color or TEXT
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.3
	if sound then
		FeedbackController.PlayUi(sound)
	end
	local stamp = os.clock()
	toastStamp = stamp
	task.delay(TOAST_HOLD, function()
		if toastStamp == stamp then
			TweenService:Create(toast, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- Compara el estado viejo con el nuevo y avisa lo que cambió.
local function announce(old: Quests.State, new: Quests.State)
	for id, progress in new.Active do
		local def = Quests.ById[id]
		local before = old.Active[id]
		if def and before then
			if progress.Step > #def.Objectives and before.Step <= #def.Objectives then
				showToast(Locale.T("Quest.Ready", { quest = Locale.T(`Quest.{id}`) }), DONE, "QuestReady")
			elseif progress.Step ~= before.Step or progress.Count ~= before.Count then
				-- Al pasar de objetivo se muestra el que se completó.
				local shown = if progress.Step ~= before.Step
					then { Step = before.Step, Count = def.Objectives[before.Step].Count }
					else progress
				showToast(QuestController.GoalText(def, shown :: Quests.Progress), TEXT, "QuestProgress")
			end
		elseif def then
			showToast(Locale.T("Quest.Accepted", { quest = Locale.T(`Quest.{id}`) }), STORY, "Click")
		end
	end
	for id in new.Done do
		local def = Quests.ById[id]
		if def and not old.Done[id] then
			showToast(
				Locale.T("Quest.Completed", { quest = Locale.T(`Quest.{id}`), reward = rewardText(def) }),
				GOLD,
				"QuestComplete"
			)
		end
	end
end

-- Seguimiento en pantalla -----------------------------------------------------

local function folded(): boolean
	local choice = SettingsController.Get().FoldQuests
	return if choice == nil then TOUCH else choice
end

local function renderTracker()
	local fold = folded()
	local active = 0
	for _ in state.Active do
		active += 1
	end
	trackerTitle.Text = `{if fold then "+" else "–"}  {Locale.T("Quest.Tracker", { count = active })}`
	trackerList.Size = UDim2.fromOffset(if fold then TRACKER_FOLDED else TRACKER_WIDTH, 0)
	for _, child in trackerList:GetChildren() do
		if child:IsA("GuiObject") and child ~= trackerTitle then
			child:Destroy()
		end
	end
	local shown = 0
	local tracked = QuestController.Tracked()
	-- La historia primero, después los encargos, en el orden de los datos.
	for _, kind in { "Story", "Task" } do
		for _, def in Quests.List do
			local progress = state.Active[def.Id]
			if not fold and def.Kind == kind and progress and shown < TRACKER_MAX then
				shown += 1
				local entry = Instance.new("TextButton")
				entry.Name = def.Id
				entry.Text = ""
				entry.AutoButtonColor = false
				entry.LayoutOrder = shown
				entry.BackgroundTransparency = 1
				entry.Size = UDim2.fromScale(1, 0)
				entry.AutomaticSize = Enum.AutomaticSize.Y
				entry.Parent = trackerList
				local layout = Instance.new("UIListLayout")
				layout.SortOrder = Enum.SortOrder.LayoutOrder
				layout.Parent = entry
				local function line(order: number, text: string, size: number, color: Color3, font: Enum.Font)
					local l = Instance.new("TextLabel")
					l.LayoutOrder = order
					l.BackgroundTransparency = 1
					l.Size = UDim2.fromScale(1, 0)
					l.AutomaticSize = Enum.AutomaticSize.Y
					l.Font = font
					l.TextSize = size
					l.TextWrapped = true
					l.TextXAlignment = if TOUCH then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right
					l.TextColor3 = color
					l.TextStrokeTransparency = 0.4
					l.Text = text
					l.Parent = entry
				end
				local ready = progress.Step > #def.Objectives
				local nameColor = if def.Kind == "Story" then STORY else TEXT
				local goalColor = if ready then DONE else MUTED
				local name = Locale.T(`Quest.{def.Id}`)
				if def.Id == tracked then
					name = `◆ {name}`
				end
				line(1, name, if TOUCH then 13 else 14, nameColor, Enum.Font.GothamBold)
				line(2, QuestController.GoalText(def, progress), if TOUCH then 12 else 13, goalColor, Enum.Font.Gotham)
				-- Tocarla la vuelve la misión seguida.
				entry.Activated:Connect(function()
					QuestController.Track(def.Id)
				end)
			end
		end
	end
	trackerList.Visible = active > 0 and player:GetAttribute("OpenPanel") == nil
end

-- Tablones -------------------------------------------------------------------

local renderBoard: () -> ()

local function boardButtonText(def: Quests.QuestDef, status: Quests.Status): string
	local name = Locale.T(`Quest.{def.Id}`)
	if status == "Available" then
		return `! {name}`
	elseif status == "Ready" then
		return `? {name}`
	elseif status == "Active" then
		local progress = state.Active[def.Id]
		return `{name} · {QuestController.GoalText(def, progress)}`
	elseif status == "Done" then
		return Locale.T("Quest.DoneMark", { quest = name })
	end
	return Locale.T("Quest.LockedLevel", { quest = name, level = def.MinLevel })
end

renderBoard = function()
	local board = openBoard
	if not board then
		return
	end
	local title = Locale.T("Quest.Board", { subarea = Locale.T(`Subarea.{board.subarea}`) })
	local selected = boardSelected and Quests.ById[boardSelected]
	if selected then
		local status = Quests.StatusOf(selected, state, level())
		local buttons: { Dialogue.Button } = {}
		local name = Locale.T(`Quest.{selected.Id}`)
		local offer = Locale.T(`Quest.{selected.Id}.Offer`)
		local text = `<b>{name}</b>\n{offer}\n<font color="#{GOLD:ToHex()}">{rewardText(selected)}</font>`
		if status == "Available" then
			table.insert(buttons, {
				Text = Locale.T("Quest.Accept"),
				OnClick = function()
					if QuestController.Request("Accept", selected.Id) then
						boardSelected = nil
					end
				end,
			})
		elseif status == "Active" then
			text ..= `\n{QuestController.GoalText(selected, state.Active[selected.Id])}`
		end
		table.insert(buttons, {
			Text = Locale.T("Quest.Back"),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				boardSelected = nil
				renderBoard()
			end,
		})
		Dialogue.Show(title, text, buttons)
		return
	end
	local buttons: { Dialogue.Button } = {}
	for _, def in Quests.ForBoard(board.subarea) do
		local status = Quests.StatusOf(def, state, level())
		table.insert(buttons, {
			Text = boardButtonText(def, status),
			OnClick = function()
				if status == "Ready" then
					QuestController.Request("TurnIn", def.Id)
				elseif status == "Available" or status == "Active" then
					FeedbackController.PlayUi("Click")
					boardSelected = def.Id
					renderBoard()
				else
					FeedbackController.PlayUi("Error")
				end
			end,
		})
	end
	table.insert(buttons, {
		Text = Locale.T("Npc.Bye"),
		OnClick = function()
			Dialogue.Close()
		end,
	})
	Dialogue.Show(title, Locale.T("Quest.BoardIntro"), buttons)
end

local function paintBoard(board: Board)
	local _, status = Quests.PendingForBoard(board.subarea, state, level())
	local marker = Quests.MarkerOf(status)
	board.marker.Text = if marker then MARKER_TEXT[marker] else ""
end

local function addBoard(instance: Instance)
	if not instance:IsA("BasePart") or boards[instance] then
		return
	end
	local subarea = instance:GetAttribute("Subarea")
	if typeof(subarea) ~= "string" then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BoardSign"
	gui.Adornee = instance
	gui.Size = UDim2.new(4, 70, 2.6, 46)
	gui.StudsOffset = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = SIGN_DISTANCE
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local marker = Instance.new("TextLabel")
	marker.BackgroundTransparency = 1
	marker.Size = UDim2.fromScale(1, 0.72)
	marker.Font = Enum.Font.GothamBlack
	marker.TextScaled = true
	marker.TextColor3 = GOLD
	marker.TextStrokeTransparency = 0.2
	marker.Text = ""
	marker.Parent = gui
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0, 0.74)
	title.Size = UDim2.fromScale(1, 0.26)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 225, 150)
	title.TextStrokeTransparency = 0.3
	title.Text = Locale.T("Quest.BoardSign")
	title.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = Locale.T("Quest.Prompt.Board")
	prompt.ObjectText = Locale.T("Quest.BoardSign")
	prompt.MaxActivationDistance = BOARD_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = instance

	local board: Board = { part = instance, subarea = subarea, marker = marker, prompt = prompt }
	prompt.Triggered:Connect(function()
		openBoard = board
		boardSelected = nil
		prompt.Enabled = false
		Dialogue.Open(instance, function()
			if openBoard == board then
				openBoard = nil
			end
			prompt.Enabled = true
		end)
		renderBoard()
	end)
	boards[instance] = board
	paintBoard(board)
end

-- Objetos de encargo (prompts del servidor) ------------------------------------

-- Si el jugador tiene que usar ahora este prompt: su encargo está en ese
-- objetivo y, si es un farol, todavía no lo activó.
local function promptWanted(prompt: ProximityPrompt): boolean
	local def = Quests.ById[prompt:GetAttribute("Quest") :: string]
	if not def then
		return false
	end
	local objective, progress = Quests.Current(def, state)
	if not objective or not progress then
		return false
	end
	local point = prompt:GetAttribute("Point")
	if objective.Kind == "Altar" and typeof(point) == "number" then
		return not (progress.Marks and progress.Marks[tostring(point)])
	end
	return objective.Kind == "Escort"
end

-- Farol prendido para quien ya lo activó (o ya pasó ese objetivo).
local function lampLit(lamp: BasePart): boolean
	local def = Quests.ById[lamp:GetAttribute("Quest") :: string]
	local point = lamp:GetAttribute("Point")
	if not def or typeof(point) ~= "number" then
		return false
	end
	if state.Done[def.Id] then
		return true
	end
	local progress = state.Active[def.Id]
	if not progress then
		return false
	end
	local objective = def.Objectives[progress.Step]
	if not objective or objective.Kind ~= "Altar" then
		return true -- ya pasó el objetivo de los faroles
	end
	return progress.Marks ~= nil and progress.Marks[tostring(point)] == true
end

local function paintObjects()
	local objects = workspace:FindFirstChild("QuestObjects")
	if not objects then
		return
	end
	for _, d in objects:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			local key = d:GetAttribute("TextKey")
			if typeof(key) == "string" and d.ActionText == "" then
				d.ActionText = Locale.T(key)
			end
			d.Enabled = promptWanted(d)
		elseif d:IsA("BasePart") and d.Name == "Lamp" then
			local lit = lampLit(d)
			if d.Parent and d.Parent.Name == "BlackRoot" then
				-- Raíz negra: late en morado hasta que se purifica.
				d.Color = if lit then PURIFIED else ROOT_PULSE
				d.Material = Enum.Material.Neon
			else
				d.Color = if lit then LIT else UNLIT
				d.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
end

-- Recibir daño suelta el prompt que se está manteniendo (el servidor tampoco
-- cuenta un farol si hubo daño mientras se canalizaba).
local function watchDamage(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		if health < last then
			local objects = workspace:FindFirstChild("QuestObjects")
			for _, d in if objects then objects:GetDescendants() else {} do
				if d:IsA("ProximityPrompt") and d.Enabled and d.HoldDuration > 0 then
					d.Enabled = false
					d.Enabled = promptWanted(d)
				end
			end
		end
		last = health
	end)
end

-- Arranque -------------------------------------------------------------------

local function refresh()
	renderTracker()
	for _, board in boards do
		paintBoard(board)
	end
	paintObjects()
	if openBoard then
		renderBoard()
	end
	for _, listener in listeners do
		task.spawn(listener)
	end
end

local function buildUi()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Quests"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	trackerList = Instance.new("Frame")
	trackerList.Name = "Tracker"
	trackerList.AnchorPoint = Vector2.new(1, 0)
	local function place()
		if TOUCH then
			local row = #UiIcons.MenuOrder * (UiIcons.MenuSize + UiIcons.MenuGap)
			trackerList.Position = UDim2.new(1, -UiIcons.MenuMargin - row, 0, UiIcons.MenuMargin)
		else
			local below = 0
			for _, attribute in { "MinimapHeight", "RunPanelHeight" } do
				local height = player:GetAttribute(attribute)
				below += if typeof(height) == "number" then height else 0
			end
			trackerList.Position = UDim2.new(1, -12, 0, TRACKER_TOP + below)
		end
	end
	place()
	player:GetAttributeChangedSignal("MinimapHeight"):Connect(place)
	player:GetAttributeChangedSignal("RunPanelHeight"):Connect(place)
	trackerList.Size = UDim2.fromOffset(TRACKER_WIDTH, 0)
	trackerList.AutomaticSize = Enum.AutomaticSize.Y
	trackerList.BackgroundColor3 = DARK
	trackerList.BackgroundTransparency = 0.45
	trackerList.Visible = false
	trackerList.Parent = gui
	Instance.new("UICorner", trackerList).CornerRadius = UDim.new(0, 8)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		local vertical = side == "PaddingTop" or side == "PaddingBottom"
		(padding :: any)[side] = UDim.new(0, if not vertical then 8 elseif TOUCH then 0 else 4)
	end
	padding.Parent = trackerList

	trackerTitle = Instance.new("TextButton")
	trackerTitle.Name = "Title"
	trackerTitle.LayoutOrder = 0
	trackerTitle.BackgroundTransparency = 1
	trackerTitle.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
	trackerTitle.Font = Enum.Font.GothamBold
	trackerTitle.TextSize = 14
	trackerTitle.TextColor3 = TEXT
	trackerTitle.TextXAlignment = Enum.TextXAlignment.Left
	trackerTitle.Parent = trackerList
	trackerTitle.Activated:Connect(function()
		FeedbackController.PlayUi("Click")
		local settings = SettingsController.Get()
		settings.FoldQuests = not folded()
		SettingsController.Set(settings)
	end)
	SettingsController.OnChanged(renderTracker)
	-- Con un panel o un diálogo abierto se esconde, para no quedar debajo.
	player:GetAttributeChangedSignal("OpenPanel"):Connect(renderTracker)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = trackerList

	toast = Instance.new("TextLabel")
	toast.Name = "QuestToast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.fromScale(0.5, 0.16)
	toast.Size = UDim2.new(0.8, 0, 0, 26)
	toast.BackgroundTransparency = 1
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = if TOUCH then 17 else 19
	toast.TextWrapped = true
	toast.TextTransparency = 1
	toast.TextStrokeTransparency = 1
	toast.Text = ""
	toast.Parent = gui
end

-- Sigue esa misión (si está aceptada).
function QuestController.Track(id: string)
	if state.Active[id] and QuestController.Tracked() ~= id then
		chosen = id
		FeedbackController.PlayUi("Click")
		refresh()
	end
end

function QuestController:Start()
	buildUi()

	Remotes.Event("QuestSync").OnClientEvent:Connect(function(newState: Quests.State)
		local old = state
		state = newState
		if received then
			announce(old, newState)
		end
		received = true
		refresh()
	end)
	Remotes.Event("QuestNotice").OnClientEvent:Connect(function(key: string)
		local failed = key == "Quest.EscortFailed"
		showToast(
			Locale.T(key),
			if failed then Color3.fromRGB(255, 130, 110) else TEXT,
			if failed then "Error" else "Click"
		)
	end)

	CollectionService:GetInstanceAddedSignal("QuestBoard"):Connect(addBoard)
	for _, instance in CollectionService:GetTagged("QuestBoard") do
		addBoard(instance)
	end
	task.spawn(function()
		local objects = workspace:WaitForChild("QuestObjects", 30)
		if objects then
			objects.DescendantAdded:Connect(function()
				task.defer(paintObjects)
			end)
			paintObjects()
		end
	end)

	player:GetAttributeChangedSignal("Level"):Connect(refresh)
	player.CharacterAdded:Connect(watchDamage)
	if player.Character then
		task.spawn(watchDamage, player.Character)
	end

	Remotes.Event("RequestQuests"):FireServer()
end

return QuestController
