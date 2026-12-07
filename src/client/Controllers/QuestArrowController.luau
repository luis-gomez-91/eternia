--!strict
-- Flecha de la misión seguida y aviso del "!" cercano (PLAN.md, "Mapa y avisos
-- en pantalla"):
--   * Flecha en pantalla hacia el objetivo más cercano de la misión seguida
--     (QuestController.Tracked, objetivos de Maps.QuestTargets), solo en la zona
--     de esa misión: si el objetivo se ve, un rombo dorado sobre él con la
--     distancia; si no, una flecha en el borde de la pantalla que apunta hacia
--     él. Se esconde al llegar y con un panel o un diálogo abierto.
--   * `Point` la lleva a un lugar fijo en vez de la misión (el tutorial la usa
--     para mostrar a Hilda antes de aceptar).
--   * Aviso: quien pasa un minuto en una zona sin ninguna misión aceptada y con
--     un "!" cerca (un NPC con una historia para darle o un tablón con
--     encargos nuevos) ve un texto que le explica el "!" y la flecha hacia él.
--     No se repite hasta pasados unos minutos. Nunca durante el tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Maps = require(ReplicatedStorage.Shared.Data.Maps)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local World = require(ReplicatedStorage.Shared.Data.World)
local FeedbackController = require(script.Parent.FeedbackController)
local QuestController = require(script.Parent.QuestController)

local TOUCH = UserInputService.TouchEnabled
local GOLD = Color3.fromRGB(255, 220, 90)
local TEXT = Color3.fromRGB(240, 235, 225)
-- Ancho máximo (de un lado) del anillo de la flecha fuera de pantalla.
local RING_WIDTH = 320
-- En táctil, lo que ocupan a la izquierda el panel del tutorial o del diálogo
-- y a la derecha el arco de botones (la flecha fuera de pantalla va entre ellos).
local TOUCH_LEFT = 250
local TOUCH_RIGHT = 340
-- Margen del borde de la pantalla para el rombo (en táctil, más: los botones).
local EDGE_MARGIN = if TOUCH then 70 else 48
-- Altura sobre el objetivo donde va el rombo.
local MARK_HEIGHT = 6
-- A esta distancia (horizontal) se da por llegado y la flecha se esconde.
local ARRIVED = 9
-- Cada cuánto se vuelve a elegir el objetivo más cercano.
local RETARGET = 0.5

-- Aviso del "!": segundos sin misión, distancia al "!", cuánto dura el aviso y
-- cuánto espera antes de poder repetirse.
local NUDGE_AFTER = 60
local NUDGE_RANGE = 90
local NUDGE_HOLD = 20
local NUDGE_COOLDOWN = 300

local player = Players.LocalPlayer

local QuestArrowController = {}

local gui: ScreenGui
local mark: Frame -- rombo sobre el objetivo, con la distancia
local markDistance: TextLabel
local arrow: Frame -- flecha del borde, con la distancia
local arrowGlyph: TextLabel
local arrowDistance: TextLabel
local hintLabel: TextLabel

local fixedPoint: Vector3? = nil
local nudgePoint: Vector3? = nil
local nudgeUntil = 0

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function zone(): string?
	local value = player:GetAttribute("Zone")
	return if typeof(value) == "string" then value else nil
end

-- Lleva la flecha a `position` en vez de a la misión seguida (nil: la misión).
function QuestArrowController.Point(position: Vector3?)
	fixedPoint = position
end

-- Objetivo más cercano de la misión seguida, si está en esta zona.
local function trackedTarget(from: Vector3): Vector3?
	local id = QuestController.Tracked()
	local def = id and Quests.ById[id]
	local progress = id and QuestController.State().Active[id]
	if not def or not progress then
		return nil
	end
	local subarea = World.Subareas[def.Subarea]
	if not subarea or subarea.Zone ~= zone() then
		return nil
	end
	local best, distance = nil, math.huge
	for _, target in Maps.QuestTargets(def, progress) do
		local away = ((target - from) * Vector3.new(1, 0, 1)).Magnitude
		if away < distance then
			best, distance = target, away
		end
	end
	return best
end

-- Interfaz ---------------------------------------------------------------------

local function outlined(parent: Instance, text: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = size
	l.TextColor3 = GOLD
	l.TextStrokeTransparency = 0.1
	l.Text = text
	l.Parent = parent
	return l
end

local function holder(name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(60, 60)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = gui
	return frame
end

local function buildUi()
	gui = Instance.new("ScreenGui")
	gui.Name = "QuestArrow"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- Encima del panel del tutorial, que puede quedar sobre el objetivo.
	gui.DisplayOrder = 6

	mark = holder("Mark")
	local diamond = outlined(mark, "◆", 30)
	diamond.Size = UDim2.fromOffset(60, 30)
	markDistance = outlined(mark, "", 13)
	markDistance.TextColor3 = TEXT
	markDistance.Font = Enum.Font.GothamBold
	markDistance.Position = UDim2.fromOffset(0, 28)
	markDistance.Size = UDim2.fromOffset(60, 16)

	arrow = holder("Arrow")
	arrowGlyph = outlined(arrow, "▲", if TOUCH then 34 else 40)
	arrowGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
	arrowGlyph.Position = UDim2.fromScale(0.5, 0.5)
	arrowGlyph.Size = UDim2.fromOffset(40, 40)
	arrowDistance = outlined(arrow, "", 13)
	arrowDistance.TextColor3 = TEXT
	arrowDistance.Font = Enum.Font.GothamBold
	arrowDistance.AnchorPoint = Vector2.new(0.5, 0)
	arrowDistance.Position = UDim2.new(0.5, 0, 1, -6)
	arrowDistance.Size = UDim2.fromOffset(60, 16)

	hintLabel = Instance.new("TextLabel")
	hintLabel.Name = "Hint"
	hintLabel.AnchorPoint = Vector2.new(0.5, 0)
	-- En táctil, corrido a la izquierda: centrado tapaba las activas de la derecha.
	hintLabel.Position = UDim2.fromScale(if TOUCH then 0.4 else 0.5, if TOUCH then 0.3 else 0.22)
	hintLabel.Size = UDim2.fromScale(if TOUCH then 0.38 else 0.5, 0)
	hintLabel.AutomaticSize = Enum.AutomaticSize.Y
	hintLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	hintLabel.BackgroundTransparency = 0.25
	hintLabel.Font = Enum.Font.GothamBold
	hintLabel.TextSize = if TOUCH then 14 else 17
	hintLabel.TextColor3 = TEXT
	hintLabel.TextWrapped = true
	hintLabel.Visible = false
	hintLabel.Parent = gui
	Instance.new("UICorner", hintLabel).CornerRadius = UDim.new(0, 8)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 8)
	end
	padding.Parent = hintLabel
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Transparency = 0.4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = hintLabel

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function distanceText(studs: number): string
	return Locale.T("Quest.Distance", { distance = math.round(studs) })
end

-- Dibuja la flecha (o el rombo) hacia `target`; nil la esconde.
local function draw(target: Vector3?, from: Vector3?)
	local camera = workspace.CurrentCamera
	local away = if target and from then ((target - from) * Vector3.new(1, 0, 1)).Magnitude else 0
	if not target or not from or not camera or away < ARRIVED or player:GetAttribute("OpenPanel") ~= nil then
		mark.Visible = false
		arrow.Visible = false
		return
	end
	local viewport = camera.ViewportSize
	local point, inFront = camera:WorldToViewportPoint(target + Vector3.new(0, MARK_HEIGHT, 0))
	local onScreen = inFront
		and point.X > EDGE_MARGIN
		and point.X < viewport.X - EDGE_MARGIN
		and point.Y > EDGE_MARGIN
		and point.Y < viewport.Y - EDGE_MARGIN
	if onScreen then
		mark.Visible = true
		arrow.Visible = false
		mark.Position = UDim2.fromOffset(point.X, point.Y)
		markDistance.Text = distanceText(away)
		return
	end
	-- Fuera de la pantalla: en un anillo alrededor del centro (lejos del
	-- minimapa, la lista y los botones), girada según la cámara: arriba es
	-- hacia donde mira la cámara.
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local right = camera.CFrame.RightVector * Vector3.new(1, 0, 1)
	local toTarget = (target - from) * Vector3.new(1, 0, 1)
	local angle = math.atan2(toTarget:Dot(right.Unit), toTarget:Dot(look.Unit))
	-- Un poco arriba del centro: por abajo quedan la barra de vida y las habilidades.
	local radius = Vector2.new(math.min(viewport.X * 0.3, RING_WIDTH), viewport.Y * 0.24)
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.44)
	local below = radius.Y -- medio alto de la mitad de abajo
	if TOUCH then
		-- En táctil, en el hueco entre el panel de la izquierda (tutorial o
		-- diálogo) y el arco de botones, que se mide desde el borde derecho: en
		-- el anillo del medio caía sobre el botón de esquivar. Abajo, más corto:
		-- ahí sale el botón de hablar.
		local fromX, toX = TOUCH_LEFT, viewport.X - TOUCH_RIGHT
		radius = Vector2.new(math.clamp((toX - fromX) / 2 - 8, 30, RING_WIDTH), viewport.Y * 0.2)
		center = Vector2.new((fromX + toX) / 2, viewport.Y * 0.44)
		below = viewport.Y * 0.14
	end
	local up = math.cos(angle)
	local at = center + Vector2.new(math.sin(angle) * radius.X, -up * (if up >= 0 then radius.Y else below))
	arrow.Visible = true
	mark.Visible = false
	arrow.Position = UDim2.fromOffset(at.X, at.Y)
	arrowGlyph.Rotation = math.deg(angle)
	arrowDistance.Text = distanceText(away)
end

-- Aviso del "!" -------------------------------------------------------------------

-- El "!" más cercano a `from` en la zona (historia para dar o tablón con algo
-- nuevo), con el texto del aviso.
local function nearestOffer(from: Vector3): (Vector3?, string?)
	local state = QuestController.State()
	local level = Progression.LevelOf(player)
	local best: Vector3?, text: string?, distance = nil, nil, NUDGE_RANGE
	local function consider(position: Vector3, key: string, args: { [string]: any }?)
		local away = ((position - from) * Vector3.new(1, 0, 1)).Magnitude
		if away < distance then
			best, text, distance = position, Locale.T(key, args), away
		end
	end
	for id, def in Npcs.ById do
		local _, status = Quests.PendingForNpc(id, state, level)
		if status == "Available" then
			consider(def.Position, "Quest.NudgeNpc", { npc = Locale.T(`Npc.{id}`) })
		end
	end
	local zoneDef = World.Zones[zone() or ""]
	for _, subarea in if zoneDef then zoneDef.Subareas else {} do
		local _, status = Quests.PendingForBoard(subarea.Id, state, level)
		if status == "Available" then
			consider(subarea.Board, "Quest.NudgeBoard")
		end
	end
	return best, text
end

local idleSince: number? = nil
local lastNudge = -math.huge

local function hasQuest(): boolean
	return next(QuestController.State().Active) ~= nil
end

local function endNudge()
	nudgePoint = nil
	hintLabel.Visible = false
end

local function checkNudge(from: Vector3?)
	local now = os.clock()
	if nudgePoint and (now > nudgeUntil or hasQuest()) then
		endNudge()
	end
	local tutorial = player:GetAttribute("TutorialStep")
	local inZone = World.Zones[zone() or ""] ~= nil
	local offer, text = nil, nil
	if from and inZone and not hasQuest() and (tutorial == nil or tutorial == "Done") then
		offer, text = nearestOffer(from)
	end
	if not offer then
		idleSince = nil
		return
	end
	idleSince = idleSince or now
	if nudgePoint == nil and now - (idleSince :: number) >= NUDGE_AFTER and now - lastNudge >= NUDGE_COOLDOWN then
		lastNudge = now
		nudgePoint = offer
		nudgeUntil = now + NUDGE_HOLD
		hintLabel.Text = text :: string
		hintLabel.Visible = true
		FeedbackController.PlayUi("QuestReady")
	end
end

function QuestArrowController:Start()
	buildUi()

	local target: Vector3? = nil
	local lastPick = 0
	RunService.RenderStepped:Connect(function()
		local from = rootPosition()
		local now = os.clock()
		if now - lastPick >= RETARGET then
			lastPick = now
			checkNudge(from)
			target = fixedPoint or nudgePoint or (if from then trackedTarget(from) else nil)
		end
		draw(target, from)
	end)
	-- Se cambia de misión seguida o de objetivo: se vuelve a elegir enseguida.
	QuestController.OnChanged(function()
		lastPick = 0
	end)
end

return QuestArrowController
