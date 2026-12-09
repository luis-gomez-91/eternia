--!strict
-- Grupos en el cliente (reglas en Data/Party; el servidor, PartyService,
-- valida todo y manda el grupo por PartySync):
--   * Botón "Grupo" (tecla P por defecto; en PC en la fila de arriba a la
--     derecha, en táctil arriba al centro a la izquierda de "Ciudad") que abre
--     el panel: los miembros (el líder los hace líder o los expulsa), salir del
--     grupo y los demás jugadores del servidor, con los amigos primero, para invitarlos.
--   * Marcos de los compañeros a la izquierda: nombre, nivel, líder y vida
--     (atributos PartyHealth y PartyMaxHealth que publica el servidor). Un clic
--     o toque elige a ese compañero para las curas (TargetController.ToggleAlly)
--     y el marco elegido lleva un borde verde; otro clic lo suelta.
--   * Avisos con botones: invitación (aceptar o rechazar) y el líder cruzó un
--     portal (seguirlo o quedarse), con la cuenta de los segundos que quedan.
--   * Avisos cortos: se unió, salió, nuevo líder, rechazos y errores.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Party = require(ReplicatedStorage.Shared.Data.Party)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FeedbackController = require(script.Parent.FeedbackController)
local SettingsController = require(script.Parent.SettingsController)
local TargetController = require(script.Parent.TargetController)
local TargetFrameController = require(script.Parent.TargetFrameController)
local MenuIcon = require(script.Parent.Parent.Util.MenuIcon)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local PANEL = Color3.fromRGB(38, 34, 32)
local ROW = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(175, 168, 158)
local ACCENT = Color3.fromRGB(240, 190, 50)
local WARN = Color3.fromRGB(255, 140, 120)
local HEALTH = Color3.fromRGB(90, 200, 90)
local HEALTH_LOW = Color3.fromRGB(220, 70, 60)
local CHOSEN = Color3.fromRGB(120, 230, 140) -- borde del compañero elegido para las curas
local PANEL_SIZE = Vector2.new(400, 440)
-- Botones de 44 px o más en pantallas táctiles (GUIA-VISUAL-TECNICA.md).
local ROW_HEIGHT = if TOUCH then 48 else 40
local ROW_BUTTON = Vector2.new(if TOUCH then 96 else 86, if TOUCH then 44 else 30)
local FRAME_SIZE = Vector2.new(170, 36)
local TOAST_HOLD = 2.5
local PANEL_NAME = "Party"

local player = Players.LocalPlayer

local PartyController = {}

local party: Party.Party? = nil
local friends: { [number]: boolean } = {}

type Popup = { kind: string, text: (seconds: number) -> string, expires: number }
local popup: Popup? = nil

local gui: ScreenGui
local toast: TextLabel
local refreshPanel: () -> ()
local refreshFrames: () -> ()

local function corner(parent: Instance, radius: number)
	Instance.new("UICorner", parent).CornerRadius = UDim.new(0, radius)
end

local function label(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color or TEXT
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = text
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, size: number): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = DARK
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = size
	b.TextColor3 = TEXT
	b.Text = text
	b.Parent = parent
	corner(b, 6)
	return b
end

local function nameOf(id: number): string
	local other = Players:GetPlayerByUserId(id)
	return if other then other.DisplayName else "?"
end

local function infoOf(other: Player): string
	local classId = other:GetAttribute("Class")
	return Locale.T("Party.Info", {
		level = Progression.LevelOf(other),
		class = if typeof(classId) == "string" then Locale.T(`Class.{classId}`) else "",
	})
end

local function classColor(other: Player): Color3
	local classId = other:GetAttribute("Class")
	local def = typeof(classId) == "string" and Classes[classId]
	return if def then def.Color else MUTED
end

local function isLeader(): boolean
	return party ~= nil and (party :: Party.Party).Leader == player.UserId
end

-- Avisos ------------------------------------------------------------------

local toastStamp = 0

local function showToast(text: string, color: Color3?)
	toast.Text = text
	toast.TextColor3 = color or TEXT
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.3
	local stamp = os.clock()
	toastStamp = stamp
	task.delay(TOAST_HOLD, function()
		if toastStamp == stamp then
			TweenService:Create(toast, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- Pide una acción al servidor; si no se pudo, avisa el motivo.
local function request(action: string, target: number?): boolean
	local ok, done, reason = pcall(function()
		return Remotes.Function("PartyAction"):InvokeServer(action, target)
	end)
	if ok and done == true then
		return true
	end
	FeedbackController.PlayUi("Error")
	local key = if ok and typeof(reason) == "string" then reason else "Invalid"
	showToast(Locale.T(`Party.Error.{key}`), WARN)
	return false
end

-- Cambios del grupo: quién entró, quién salió y quién lidera.
local function announce(old: Party.Party?, new: Party.Party?)
	if new and not old then
		FeedbackController.PlayUi("Open")
		if new.Leader ~= player.UserId then
			showToast(Locale.T("Party.YouJoined", { name = nameOf(new.Leader) }), ACCENT)
			return
		end
	end
	if old and not new then
		showToast(Locale.T("Party.Disbanded"), MUTED)
		return
	end
	if not new then
		return
	end
	for _, id in new.Members do
		if id ~= player.UserId and not (old and Party.Has(old, id)) then
			showToast(Locale.T("Party.Joined", { name = nameOf(id) }))
		end
	end
	if old then
		for _, id in old.Members do
			if not Party.Has(new, id) then
				showToast(Locale.T("Party.Left", { name = nameOf(id) }), MUTED)
			end
		end
		if old.Leader ~= new.Leader then
			showToast(
				if new.Leader == player.UserId
					then Locale.T("Party.YouLead")
					else Locale.T("Party.NewLeader", { name = nameOf(new.Leader) }),
				ACCENT
			)
		end
	end
end

-- Marcos de los compañeros ------------------------------------------------

local function buildFrames(): Frame
	local list = Instance.new("Frame")
	list.Name = "Members"
	list.BackgroundTransparency = 1
	-- En PC debajo del selector de clase provisorio; en táctil a su derecha y
	-- más chicos, porque debajo está el joystick (y arriba, el marco del objetivo).
	list.Position = if TOUCH
		then UDim2.fromOffset(156, TargetFrameController.Bottom + 56)
		else UDim2.fromOffset(12, 290)
	list.Size = UDim2.fromOffset(FRAME_SIZE.X, 0)
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Parent = gui
	if TOUCH then
		local scale = Instance.new("UIScale")
		scale.Scale = 0.65
		scale.Parent = list
	end
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end

type MemberFrame = { root: Frame, name: TextLabel, fill: Frame, health: TextLabel, chosen: UIStroke, other: Player }

local frames: { MemberFrame } = {}

local function buildMemberFrame(parent: Frame, other: Player, order: number): MemberFrame
	local root = Instance.new("Frame")
	root.LayoutOrder = order
	root.Size = UDim2.fromOffset(FRAME_SIZE.X, FRAME_SIZE.Y)
	root.BackgroundColor3 = DARK
	root.BackgroundTransparency = 0.25
	root.Parent = parent
	corner(root, 6)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 4, 1, 0)
	stripe.BackgroundColor3 = classColor(other)
	stripe.BorderSizePixel = 0
	stripe.Parent = root
	local name = label(root, "", 13)
	name.Position = UDim2.fromOffset(10, 2)
	name.Size = UDim2.new(1, -14, 0, 16)
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(10, 20)
	back.Size = UDim2.new(1, -16, 0, 11)
	back.BackgroundColor3 = Color3.fromRGB(50, 30, 30)
	back.BorderSizePixel = 0
	back.Parent = root
	corner(back, 3)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = HEALTH
	fill.BorderSizePixel = 0
	fill.Parent = back
	corner(fill, 3)
	local health = label(back, "", 10)
	health.Size = UDim2.fromScale(1, 1)
	health.TextXAlignment = Enum.TextXAlignment.Center
	health.TextStrokeTransparency = 0.5
	health.ZIndex = 2
	local chosen = Instance.new("UIStroke")
	chosen.Color = CHOSEN
	chosen.Thickness = 2
	chosen.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	chosen.Enabled = false
	chosen.Parent = root
	-- Todo el marco es el botón para elegirlo.
	local pick = Instance.new("TextButton")
	pick.Name = "Pick"
	pick.BackgroundTransparency = 1
	pick.Text = ""
	pick.Size = UDim2.fromScale(1, 1)
	pick.ZIndex = 3
	pick.Parent = root
	pick.Activated:Connect(function()
		TargetController.ToggleAlly(other)
	end)
	return { root = root, name = name, fill = fill, health = health, chosen = chosen, other = other }
end

local function paintFrame(frame: MemberFrame)
	local other = frame.other
	frame.chosen.Enabled = TargetController.AllyPlayer() == other
	local leader = party ~= nil and (party :: Party.Party).Leader == other.UserId
	frame.name.Text = (if leader then "★ " else "")
		.. other.DisplayName
		.. "  "
		.. Locale.T("Hud.Level", { level = Progression.LevelOf(other) })
	frame.name.TextColor3 = if leader then ACCENT else TEXT
	local health = other:GetAttribute("PartyHealth")
	local max = other:GetAttribute("PartyMaxHealth")
	if typeof(health) ~= "number" or typeof(max) ~= "number" or max <= 0 then
		frame.fill.Size = UDim2.fromScale(0, 1)
		frame.health.Text = ""
		return
	end
	local ratio = math.clamp(health / max, 0, 1)
	frame.fill.Size = UDim2.fromScale(ratio, 1)
	frame.fill.BackgroundColor3 = if ratio < 0.3 then HEALTH_LOW else HEALTH
	frame.health.Text = if health <= 0 then Locale.T("Party.Dead") else `{health}/{max}`
end

-- Panel -------------------------------------------------------------------

local function buildPanel(): (Frame, ScrollingFrame, TextButton)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.05
	panel.Visible = false
	panel.Active = true -- los clics en el panel no llegan al juego
	panel.Parent = gui
	corner(panel, 12)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			return
		end
		if UserInputService.TouchEnabled then
			-- En táctil el panel toma todo el alto y la lista se desliza: los
			-- botones siguen de 44 px o más.
			scale.Scale = 1
			panel.Size = UDim2.fromOffset(math.min(PANEL_SIZE.X, view.X - 24), view.Y - 16)
		else
			scale.Scale = math.min(1, (view.Y - 16) / PANEL_SIZE.Y, (view.X - 24) / PANEL_SIZE.X)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)

	local title = label(panel, Locale.T("Party.Title"), 20)
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.fromOffset(300, 26)

	local close = button(panel, "X", 18)
	close.Name = "Close"
	close.Font = Enum.Font.GothamBlack
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(if TOUCH then 44 else 32, if TOUCH then 44 else 32)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(16, 56)
	list.Size = UDim2.new(1, -24, 1, -66)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = MUTED
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return panel, list, close
end

-- Fila de un jugador: nombre, nivel y clase, y hasta dos botones a la derecha.
local function row(list: ScrollingFrame, order: number, other: Player, actions: { { text: string, run: () -> () } })
	local r = Instance.new("Frame")
	r.LayoutOrder = order
	r.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	r.BackgroundColor3 = ROW
	r.Parent = list
	corner(r, 6)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 4, 1, 0)
	stripe.BackgroundColor3 = classColor(other)
	stripe.BorderSizePixel = 0
	stripe.Parent = r
	local textWidth = -(#actions * (ROW_BUTTON.X + 6) + 16)
	local leader = party ~= nil and (party :: Party.Party).Leader == other.UserId
	local name = label(
		r,
		(if leader then "★ " else "")
			.. other.DisplayName
			.. (if friends[other.UserId] then "  · " .. Locale.T("Party.Friend") else ""),
		14,
		if leader then ACCENT else TEXT
	)
	name.Position = UDim2.fromOffset(12, 3)
	name.Size = UDim2.new(1, textWidth, 0.5, -2)
	local info = label(r, infoOf(other), 12, MUTED)
	info.Font = Enum.Font.Gotham
	info.Position = UDim2.new(0, 12, 0.5, 0)
	info.Size = UDim2.new(1, textWidth, 0.5, -3)
	for i, action in actions do
		local b = button(r, action.text, 13)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -6 - (#actions - i) * (ROW_BUTTON.X + 6), 0.5, 0)
		b.Size = UDim2.fromOffset(ROW_BUTTON.X, ROW_BUTTON.Y)
		b.Activated:Connect(function()
			FeedbackController.PlayUi("Click")
			action.run()
		end)
	end
end

local function heading(list: ScrollingFrame, order: number, text: string, color: Color3?)
	local l = label(list, text, 14, color or MUTED)
	l.LayoutOrder = order
	l.Size = UDim2.new(1, -8, 0, 22)
	l.TextWrapped = true
	l.AutomaticSize = Enum.AutomaticSize.Y
end

local function fillPanel(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local current = party
	if current then
		heading(list, nextOrder(), Locale.T("Party.Members", { count = #current.Members, max = Party.MaxSize }))
		for _, id in current.Members do
			local other = Players:GetPlayerByUserId(id)
			if other then
				local actions = {}
				if isLeader() and other ~= player then
					table.insert(actions, {
						text = Locale.T("Party.Promote"),
						run = function()
							request("Promote", id)
						end,
					})
					table.insert(actions, {
						text = Locale.T("Party.Kick"),
						run = function()
							request("Kick", id)
						end,
					})
				end
				row(list, nextOrder(), other, actions)
			end
		end
		local leave = button(list, Locale.T("Party.Leave"), 14)
		leave.LayoutOrder = nextOrder()
		leave.Size = UDim2.new(1, -8, 0, if TOUCH then 44 else 32)
		leave.TextColor3 = WARN
		leave.Activated:Connect(function()
			FeedbackController.PlayUi("Click")
			request("Leave")
		end)
	else
		heading(list, nextOrder(), Locale.T("Party.Alone"))
	end

	heading(list, nextOrder(), Locale.T("Party.Others"))
	local others = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and not (current and Party.Has(current, other.UserId)) then
			table.insert(others, other)
		end
	end
	table.sort(others, function(a, b)
		if (friends[a.UserId] == true) ~= (friends[b.UserId] == true) then
			return friends[a.UserId] == true
		end
		return a.DisplayName < b.DisplayName
	end)
	if #others == 0 then
		heading(list, nextOrder(), Locale.T("Party.NoOthers"))
	end
	-- Solo invita quien no tiene grupo o lo lidera con lugar libre.
	local canInvite = not current or (isLeader() and #current.Members < Party.MaxSize)
	for _, other in others do
		local actions = {}
		if canInvite then
			table.insert(actions, {
				text = Locale.T("Party.Invite"),
				run = function()
					if request("Invite", other.UserId) then
						showToast(Locale.T("Party.Invited", { name = other.DisplayName }))
					end
				end,
			})
		end
		row(list, nextOrder(), other, actions)
	end
end

-- Aviso con botones (invitación o seguir al líder) ------------------------

local function buildPopup(): (Frame, TextLabel, TextButton, TextButton)
	local frame = Instance.new("Frame")
	frame.Name = "Popup"
	-- En táctil, a media altura y más angosto: arriba están los marcos de los
	-- compañeros y el seguimiento de encargos; corrido a la izquierda para no
	-- tapar los botones de combate.
	frame.AnchorPoint = if TOUCH then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0)
	frame.Position = if TOUCH then UDim2.fromScale(0.38, 0.58) else UDim2.fromScale(0.5, 0.26)
	frame.Size = UDim2.fromOffset(if TOUCH then 290 else 360, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundColor3 = PANEL
	frame.BackgroundTransparency = 0.08
	frame.Active = true
	frame.Visible = false
	frame.Parent = gui
	corner(frame, 10)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 10)
	end
	padding.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = frame
	local text = label(frame, "", 15)
	text.LayoutOrder = 1
	text.Size = UDim2.fromScale(1, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.TextTruncate = Enum.TextTruncate.None
	local buttons = Instance.new("Frame")
	buttons.LayoutOrder = 2
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.new(1, 0, 0, if TOUCH then 44 else 34)
	buttons.Parent = frame
	local yes = button(buttons, "", 15)
	yes.Name = "Yes"
	yes.BackgroundColor3 = ACCENT
	yes.TextColor3 = Color3.new(0.1, 0.08, 0.05)
	yes.Size = UDim2.new(0.5, -4, 1, 0)
	local no = button(buttons, "", 15)
	no.Name = "No"
	no.AnchorPoint = Vector2.new(1, 0)
	no.Position = UDim2.fromScale(1, 0)
	no.Size = UDim2.new(0.5, -4, 1, 0)
	return frame, text, yes, no
end

-- Arranque -----------------------------------------------------------------

local listeners: { () -> () } = {}

-- Avisa cuando cambia el grupo.
function PartyController.OnChanged(listener: () -> ())
	table.insert(listeners, listener)
end

-- Compañeros de grupo (sin el propio jugador), para el mapa.
function PartyController.Mates(): { Player }
	local mates = {}
	for _, id in if party then party.Members else {} do
		local other = Players:GetPlayerByUserId(id)
		if other and other ~= player then
			table.insert(mates, other)
		end
	end
	return mates
end

function PartyController:Start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Party"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	toast = label(gui, "", 20)
	toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toast.Position = UDim2.fromScale(0.5, 0.21)
	toast.Size = UDim2.new(0.9, 0, 0, 28)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.TextTransparency = 1
	toast.TextStrokeTransparency = 1

	-- Botón: en PC a la izquierda de "Ciudad" en la fila de arriba; en táctil
	-- arriba al centro, a la izquierda de "Ciudad" (la columna de la derecha
	-- llega al arco de los botones de combate).
	local toggle = button(gui, "", 15)
	toggle.Name = "Toggle"
	local setHint = MenuIcon.Apply(toggle, "Party", TOUCH)
	local function toggleText()
		setHint(SettingsController.ActionLabel("Party"))
	end
	toggleText()
	SettingsController.OnChanged(toggleText)

	local frameList = buildFrames()
	local panel, list, close = buildPanel()
	local popupFrame, popupText, popupYes, popupNo = buildPopup()

	refreshFrames = function()
		for _, frame in frames do
			frame.root:Destroy()
		end
		table.clear(frames)
		local current = party
		if not current then
			return
		end
		for i, id in current.Members do
			local other = Players:GetPlayerByUserId(id)
			if other and other ~= player then
				table.insert(frames, buildMemberFrame(frameList, other, i))
			end
		end
		for _, frame in frames do
			paintFrame(frame)
		end
	end

	refreshPanel = function()
		if panel.Visible then
			fillPanel(list)
		end
	end

	local function setOpen(open: boolean)
		if open == panel.Visible then
			return
		end
		panel.Visible = open
		if open then
			player:SetAttribute("OpenPanel", PANEL_NAME)
			fillPanel(list)
			FeedbackController.PlayUi("Open")
		else
			if player:GetAttribute("OpenPanel") == PANEL_NAME then
				player:SetAttribute("OpenPanel", nil)
			end
			FeedbackController.PlayUi("Close")
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and SettingsController.Pressed(input, "Party") then
			setOpen(not panel.Visible)
		end
	end)
	-- Un panel a la vez; con cualquiera abierto (también este) el botón se esconde,
	-- como los demás: a la derecha quedaba flotando encima de los paneles.
	player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
		if panel.Visible and player:GetAttribute("OpenPanel") ~= PANEL_NAME then
			panel.Visible = false
		end
		toggle.Visible = player:GetAttribute("OpenPanel") == nil
	end)

	-- Aviso con botones.
	local function answer(yes: boolean)
		local current = popup
		popup = nil
		popupFrame.Visible = false
		if not current then
			return
		end
		FeedbackController.PlayUi("Click")
		if current.kind == "Invite" then
			request(if yes then "Accept" else "Decline")
		elseif yes then
			request("Follow")
		end
	end
	popupYes.Activated:Connect(function()
		answer(true)
	end)
	popupNo.Activated:Connect(function()
		answer(false)
	end)
	local function showPopup(kind: string, expires: number, text: (number) -> string)
		popup = { kind = kind, text = text, expires = expires }
		popupYes.Text = Locale.T(if kind == "Invite" then "Party.Accept" else "Party.Follow")
		popupNo.Text = Locale.T(if kind == "Invite" then "Party.Decline" else "Party.Stay")
		popupFrame.Visible = true
		FeedbackController.PlayUi("Open")
	end

	Remotes.Event("PartySync").OnClientEvent:Connect(function(new: Party.Party?)
		local old = party
		party = new
		announce(old, new)
		refreshFrames()
		refreshPanel()
		for _, listener in listeners do
			listener()
		end
	end)

	Remotes.Event("PartyNotice").OnClientEvent:Connect(function(kind: string, data: { [string]: any })
		if kind == "Invite" then
			local name = nameOf(data.From)
			showPopup("Invite", data.Expires, function(seconds)
				return Locale.T("Party.InviteFrom", { name = name, seconds = seconds })
			end)
		elseif kind == "Follow" then
			local name = nameOf(data.Leader)
			local zone = Locale.T(`Zone.{data.Zone}`)
			showPopup("Follow", data.Expires, function(seconds)
				return Locale.T("Party.FollowOffer", { name = name, zone = zone, seconds = seconds })
			end)
		elseif kind == "Declined" then
			showToast(Locale.T("Party.Declined", { name = nameOf(data.By) }), MUTED)
		elseif kind == "Kicked" then
			showToast(Locale.T("Party.Kicked"), WARN)
		end
	end)

	-- Amigos primero en la lista (IsFriendsWith espera al servicio web).
	local function checkFriend(other: Player)
		if other == player then
			return
		end
		task.spawn(function()
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			friends[other.UserId] = ok and isFriend == true
			refreshPanel()
		end)
	end
	for _, other in Players:GetPlayers() do
		checkFriend(other)
	end
	Players.PlayerAdded:Connect(function(other)
		checkFriend(other)
		refreshPanel()
	end)
	Players.PlayerRemoving:Connect(function(other)
		friends[other.UserId] = nil
		task.defer(refreshPanel)
	end)

	-- Vida y nivel de los compañeros, y la cuenta del aviso.
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulated += dt
		if accumulated < 0.1 then
			return
		end
		accumulated = 0
		for _, frame in frames do
			paintFrame(frame)
		end
		local current = popup
		if current then
			local left = math.ceil(current.expires - workspace:GetServerTimeNow())
			if left <= 0 then
				popup = nil
				popupFrame.Visible = false
			else
				popupText.Text = current.text(left)
			end
		end
	end)
end

return PartyController
