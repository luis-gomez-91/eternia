--!strict
-- Tutorial en el cliente (reglas en Data/Tutorial; el servidor, TutorialService,
-- decide cada paso y lo publica en el atributo "TutorialStep"):
--   * Panel de la Capitana Mara arriba al centro: lo que dice, el objetivo del
--     paso (con las teclas asignadas en PC, o los botones en táctil), la cuenta
--     de goblins y el botón para saltar el tutorial.
--   * Selector de clase grande en el centro (paso "Class"): 6 tarjetas con el
--     color y los roles de cada clase; elegir manda SelectClass y avisa al
--     servidor. El selector provisorio de arriba a la izquierda se oculta
--     mientras dura el tutorial (ClassPickerController).
--   * Mara: su cuerpo es el del muelle (ArenaService, etiqueta "Npc"); este
--     cliente lo lleva al barco y lo hace caminar delante del jugador por la
--     ciudad, solo para él (los demás la siguen viendo en el muelle). Espera si
--     el jugador se queda atrás, y al terminar vuelve al muelle. Mientras guía,
--     su "Hablar" está apagado.
--   * Un aro dorado marca la parada a la que hay que llegar (y el portal), y
--     una cortina negra tapa el viaje del barco al muelle.
--   * En los pasos de pelea, los hostiles llevan en el suelo su círculo rojo de
--     detección (los neutrales no) y, en el barco, la flecha dorada lleva al
--     goblin más cercano: esperan quietos y el jugador va a buscarlos.
--   * En el Claro, el panel pasa a Hilda: explica el "!" (aceptar) y el "?"
--     (entregar), con la tecla de hablar en PC o el botón Hablar en táctil; la
--     flecha (QuestArrowController) lleva a Hilda y después sigue la misión.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Locale = require(ReplicatedStorage.Shared.Locale)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Tutorial = require(ReplicatedStorage.Shared.Data.Tutorial)
local World = require(ReplicatedStorage.Shared.Data.World)
local FeedbackController = require(script.Parent.FeedbackController)
local QuestArrowController = require(script.Parent.QuestArrowController)
local QuestController = require(script.Parent.QuestController)
local SettingsController = require(script.Parent.SettingsController)
local TargetFrameController = require(script.Parent.TargetFrameController)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(175, 168, 158)
local GOLD = Color3.fromRGB(255, 205, 60)
local NAME = Color3.fromRGB(255, 225, 150)
local PANEL_WIDTH = if TOUCH then 215 else 460
local MARA = "CaptainMara"
local HILDA = Tutorial.QuestNpc
-- Tecla del "Hablar" de los NPCs (ProximityPrompt, la de siempre de Roblox).
local TALK_KEY = "E"
local WALK_SPEED = 13
-- Mara se para si el jugador queda más lejos que esto y sigue al acercarse.
local WAIT_DISTANCE = 26
-- Segundos que queda el panel (y Mara en el portal) al terminar.
local DONE_HOLD = 6
-- Círculo de detección de los hostiles en los pasos de pelea: hasta qué
-- distancia del jugador se dibuja, cada cuánto se mueve y su color.
local AGGRO_SHOW_RANGE = 90
local AGGRO_TICK = 0.1
local HOSTILE = Color3.fromRGB(230, 60, 50)
-- Animación de caminar R15 de Roblox.
local WALK_ANIMATION = "rbxassetid://507777826"

local player = Players.LocalPlayer

local TutorialController = {}

local gui: ScreenGui
local panel: Frame
local nameLabel: TextLabel
local lineLabel: TextLabel
local objectiveLabel: TextLabel
local countLabel: TextLabel
local skipButton: TextButton
local classPanel: Frame
local curtain: Frame
local ring: BasePart?

-- Mara ------------------------------------------------------------------------

local mara: Model? = nil
local maraHome: CFrame? = nil
local maraHeight = 0 -- del suelo al pivote del modelo
local walkTrack: AnimationTrack? = nil
local walkToken = 0

local function findMara(): Model?
	if mara and mara.Parent then
		return mara
	end
	for _, model in CollectionService:GetTagged("Npc") do
		if model:IsA("Model") and model:GetAttribute("Npc") == MARA then
			mara = model
			maraHome = model:GetPivot()
			maraHeight = model:GetPivot().Position.Y - Npcs.ById[MARA].Position.Y
			return model
		end
	end
	return nil
end

local function setPrompt(enabled: boolean)
	local model = findMara()
	local prompt = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Enabled = enabled
	end
end

local function setWalking(walking: boolean)
	local model = findMara()
	if not model then
		return
	end
	if not walkTrack then
		local animator = model:FindFirstChildWhichIsA("Animator", true)
		if not animator then
			return
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = WALK_ANIMATION
		walkTrack = (animator :: Animator):LoadAnimation(animation)
	end
	local track = walkTrack :: AnimationTrack
	if walking and not track.IsPlaying then
		track:Play(0.2)
	elseif not walking and track.IsPlaying then
		track:Stop(0.2)
	end
end

-- Pone a Mara de pie en `ground` (sobre el suelo) mirando hacia `lookAt`.
local function placeMara(ground: Vector3, lookAt: Vector3)
	local model = findMara()
	if model then
		local position = ground + Vector3.new(0, maraHeight, 0)
		local facing = Vector3.new(lookAt.X, position.Y, lookAt.Z)
		if (facing - position).Magnitude > 0.1 then
			model:PivotTo(CFrame.lookAt(position, facing))
		end
	end
end

local function maraGround(): Vector3?
	local model = findMara()
	return model and model:GetPivot().Position - Vector3.new(0, maraHeight, 0)
end

local function playerPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Camina por `path`; espera al jugador si queda atrás. Otra caminata la corta.
-- `finalLook`: adónde mira al llegar si el jugador no tiene personaje.
local function walk(path: { Vector3 }, finalLook: Vector3)
	walkToken += 1
	local token = walkToken
	task.spawn(function()
		for _, target in path do
			while walkToken == token do
				local from = maraGround()
				if not from then
					return
				end
				local offset = (target - from) * Vector3.new(1, 0, 1)
				local me = playerPosition()
				if me and (me - from).Magnitude > WAIT_DISTANCE then
					setWalking(false)
					placeMara(from, me)
					task.wait(0.2)
					continue
				end
				if offset.Magnitude < 0.3 then
					break
				end
				setWalking(true)
				local dt = RunService.Heartbeat:Wait()
				local stepLength = math.min(offset.Magnitude, WALK_SPEED * dt)
				-- La altura sigue la recta hacia el punto (escalinata del muelle).
				local ratio = stepLength / offset.Magnitude
				local nextGround = from + (target - from) * ratio
				placeMara(nextGround, nextGround + offset)
			end
		end
		if walkToken == token then
			setWalking(false)
			local from = maraGround()
			if from then
				-- Al llegar mira al jugador (si no está, a la parada).
				placeMara(from, playerPosition() or finalLook)
			end
		end
	end)
end

local function sendMaraHome()
	walkToken += 1
	setWalking(false)
	local model = findMara()
	if model and maraHome then
		model:PivotTo(maraHome)
	end
	setPrompt(true)
end

-- Panel ---------------------------------------------------------------------

local function label(parent: Instance, order: number, size: number, color: Color3, font: Enum.Font): TextLabel
	local text = Instance.new("TextLabel")
	text.LayoutOrder = order
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Font = font
	text.TextSize = size
	text.TextColor3 = color
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Text = ""
	text.Parent = parent
	return text
end

local function corner(parent: Instance, radius: number)
	Instance.new("UICorner", parent).CornerRadius = UDim.new(0, radius)
end

local function buildPanel()
	panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- En PC, arriba al centro debajo del marco del objetivo; en táctil, en la
	-- izquierda, debajo del marco del objetivo (el centro queda para la pelea y a la
	-- derecha están el arco de habilidades y los paneles).
	panel.AnchorPoint = if TOUCH then Vector2.zero else Vector2.new(0.5, 0)
	panel.Position = if TOUCH
		then UDim2.fromOffset(8, TargetFrameController.Bottom)
		else UDim2.new(0.5, 0, 0, TargetFrameController.Bottom)
	panel.Size = UDim2.fromOffset(PANEL_WIDTH, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = DARK
	panel.BackgroundTransparency = 0.15
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Transparency = 0.5
	stroke.Parent = panel
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" } do
		(padding :: any)[side] = UDim.new(0, if TOUCH then 8 else 12)
	end
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	nameLabel = label(panel, 1, if TOUCH then 13 else 15, NAME, Enum.Font.GothamBold)
	nameLabel.Text = Locale.T(`Npc.{MARA}`)
	lineLabel = label(panel, 2, if TOUCH then 12 else 16, TEXT, Enum.Font.Gotham)
	objectiveLabel = label(panel, 3, if TOUCH then 13 else 16, GOLD, Enum.Font.GothamBold)
	countLabel = label(panel, 4, if TOUCH then 12 else 14, MUTED, Enum.Font.GothamMedium)

	skipButton = Instance.new("TextButton")
	skipButton.Name = "Skip"
	skipButton.LayoutOrder = 5
	skipButton.AutomaticSize = Enum.AutomaticSize.X
	skipButton.Size = UDim2.fromOffset(0, if TOUCH then 36 else 28)
	skipButton.BackgroundColor3 = Color3.fromRGB(60, 55, 52)
	skipButton.Font = Enum.Font.GothamBold
	skipButton.TextSize = if TOUCH then 14 else 13
	skipButton.TextColor3 = TEXT
	skipButton.Text = Locale.T("Tutorial.Skip")
	skipButton.Parent = panel
	corner(skipButton, 6)
	local skipPadding = Instance.new("UIPadding")
	skipPadding.PaddingLeft = UDim.new(0, 12)
	skipPadding.PaddingRight = UDim.new(0, 12)
	skipPadding.Parent = skipButton
	skipButton.Activated:Connect(function()
		Remotes.Event("TutorialAction"):FireServer("Skip")
	end)
end

-- En PC el panel va arriba al centro; en el Claro y en las peleas, a la
-- izquierda, para no tapar el "!" y el "?" de Hilda ni la flecha sobre el
-- enemigo que se busca. En táctil, siempre a la izquierda.
local function placePanel(step: Tutorial.Step?)
	if TOUCH then
		return
	end
	local left = step ~= nil and (Tutorial.InClearing[step] == true or Tutorial.Fights[step] == true)
	panel.AnchorPoint = if left then Vector2.zero else Vector2.new(0.5, 0)
	panel.Position = if left then UDim2.fromOffset(12, 170) else UDim2.new(0.5, 0, 0, 64)
	panel.Size = UDim2.fromOffset(if left then 340 else PANEL_WIDTH, 0)
end

local function buildClassPanel()
	classPanel = Instance.new("Frame")
	classPanel.Name = "Classes"
	-- En táctil, abajo y angosto (arriba a la izquierda queda el panel de Mara
	-- y a la derecha el botón de atacar); en PC, justo debajo del panel de Mara.
	classPanel.AnchorPoint = if TOUCH then Vector2.new(0.5, 1) else Vector2.new(0.5, 0)
	classPanel.Position = UDim2.new(0.5, 0, 1, -8)
	if not TOUCH then
		local function below()
			classPanel.Position = UDim2.new(0.5, 0, 0, panel.AbsolutePosition.Y + panel.AbsoluteSize.Y + 8)
		end
		panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(below)
		panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(below)
		below()
	end
	classPanel.Size = UDim2.fromOffset(if TOUCH then 340 else 560, 0)
	classPanel.AutomaticSize = Enum.AutomaticSize.Y
	classPanel.BackgroundColor3 = DARK
	classPanel.BackgroundTransparency = 0.1
	classPanel.Visible = false
	classPanel.Parent = gui
	corner(classPanel, 12)
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" } do
		(padding :: any)[side] = UDim.new(0, 12)
	end
	padding.Parent = classPanel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = classPanel

	local title = label(classPanel, 1, if TOUCH then 16 else 20, NAME, Enum.Font.GothamBold)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Text = Locale.T("Tutorial.Class")

	local grid = Instance.new("Frame")
	grid.LayoutOrder = 2
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.fromScale(1, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Parent = classPanel
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(1 / 3, -6, 0, if TOUCH then 48 else 60)
	gridLayout.CellPadding = UDim2.fromOffset(8, 8)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid

	for id, class in Classes do
		local card = Instance.new("TextButton")
		card.Name = id
		card.LayoutOrder = class.Order
		card.BackgroundColor3 = Color3.fromRGB(45, 40, 38)
		card.Text = ""
		card.Parent = grid
		corner(card, 8)
		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 6, 1, -12)
		stripe.Position = UDim2.fromOffset(6, 6)
		stripe.BackgroundColor3 = class.Color
		stripe.BorderSizePixel = 0
		stripe.Parent = card
		corner(stripe, 3)
		local className = Instance.new("TextLabel")
		className.BackgroundTransparency = 1
		className.Position = UDim2.fromOffset(18, 6)
		className.Size = UDim2.new(1, -22, 0.55, -6)
		className.Font = Enum.Font.GothamBold
		className.TextSize = if TOUCH then 15 else 18
		className.TextColor3 = TEXT
		className.TextXAlignment = Enum.TextXAlignment.Left
		className.TextScaled = false
		className.Text = Locale.T(`Class.{id}`)
		className.Parent = card
		local roles = {}
		for _, role in class.Roles do
			table.insert(roles, Locale.T(`Role.{role}`))
		end
		local roleLabel = className:Clone()
		roleLabel.Position = UDim2.new(0, 18, 0.55, 0)
		roleLabel.Size = UDim2.new(1, -22, 0.45, -6)
		roleLabel.Font = Enum.Font.Gotham
		roleLabel.TextColor3 = MUTED
		-- Tres roles no entran en una tarjeta chica: el texto se achica.
		roleLabel.TextScaled = true
		local maxSize = Instance.new("UITextSizeConstraint")
		maxSize.MaxTextSize = if TOUCH then 11 else 13
		maxSize.Parent = roleLabel
		roleLabel.Text = table.concat(roles, " · ")
		roleLabel.Parent = card
		card.Activated:Connect(function()
			Remotes.Event("SelectClass"):FireServer(id)
			Remotes.Event("TutorialAction"):FireServer("ChooseClass")
			FeedbackController.PlayUi("Click")
		end)
	end

	local hint = label(classPanel, 3, if TOUCH then 12 else 14, MUTED, Enum.Font.Gotham)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.Text = Locale.T("Tutorial.ClassHint")
end

local function buildCurtain()
	curtain = Instance.new("Frame")
	curtain.Name = "Curtain"
	curtain.Size = UDim2.fromScale(1, 1)
	curtain.BackgroundColor3 = Color3.new(0, 0, 0)
	curtain.BackgroundTransparency = 1
	curtain.ZIndex = 10
	curtain.Visible = false
	curtain.Parent = gui
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBold
	text.TextSize = 24
	text.TextColor3 = TEXT
	text.TextTransparency = 1
	text.ZIndex = 11
	text.Text = Locale.T("Tutorial.Docking")
	text.Parent = curtain
end

local function fadeCurtain(show: boolean)
	local info = TweenInfo.new(0.5)
	local text = curtain:FindFirstChild("Text") :: TextLabel
	curtain.Visible = true
	TweenService:Create(curtain, info, { BackgroundTransparency = if show then 0 else 1 }):Play()
	local tween = TweenService:Create(text, info, { TextTransparency = if show then 0 else 1 })
	tween:Play()
	if not show then
		tween.Completed:Once(function()
			if curtain.BackgroundTransparency >= 1 then
				curtain.Visible = false
			end
		end)
	end
end

-- Aro de la parada ---------------------------------------------------------

local function setRing(position: Vector3?)
	if ring then
		ring:Destroy()
		ring = nil
	end
	if not position then
		return
	end
	local part = Instance.new("Part")
	part.Name = "TutorialStop"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.2, 8, 8)
	part.CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = GOLD
	part.Transparency = 0.4
	part.Parent = workspace
	ring = part
end

-- Enemigos en los pasos de pelea ---------------------------------------------
-- Los hostiles (barra roja) llevan en el suelo un círculo rojo con su distancia
-- de detección: si el jugador entra, lo atacan. Los neutrales (barra amarilla)
-- no lo llevan: no atacan hasta que se les pega. En el barco, la flecha dorada
-- lleva al goblin más cercano (esperan en la otra punta).

local aggroRings: { [Model]: BasePart } = {}
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function alive(model: Model): boolean
	local health = model:GetAttribute("Health")
	return model.Parent ~= nil and typeof(health) == "number" and health > 0
end

local function dropRing(model: Model)
	local part = aggroRings[model]
	if part then
		part:Destroy()
		aggroRings[model] = nil
	end
end

local function ringFor(model: Model, radius: number): BasePart
	local part = aggroRings[model]
	if part then
		return part
	end
	part = Instance.new("Part")
	part.Name = "TutorialAggro"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.15, radius * 2, radius * 2)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = HOSTILE
	part.Transparency = 0.85
	part.Parent = workspace
	aggroRings[model] = part
	return part
end

-- Suelo bajo `position` (sin contar mobs, personajes ni los círculos).
local function groundBelow(position: Vector3): number
	local ignore: { Instance } = CollectionService:GetTagged("Enemy")
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	for _, part in aggroRings do
		table.insert(ignore, part)
	end
	groundParams.FilterDescendantsInstances = ignore
	-- Desde un poco arriba: el pivote de algunos mobs ya está en el suelo.
	local hit = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), groundParams)
	return if hit then hit.Position.Y else position.Y
end

local function updateFight(step: string?)
	local me = playerPosition()
	local fighting = step ~= nil and Tutorial.Fights[step :: Tutorial.Step] == true
	local seen: { [Model]: boolean } = {}
	local nearest: Vector3? = nil
	local nearestDistance = math.huge
	if fighting and me then
		for _, instance in CollectionService:GetTagged("Enemy") do
			if not instance:IsA("Model") or not alive(instance) then
				continue
			end
			local model = instance :: Model
			local position = model:GetPivot().Position
			local distance = ((position - me) * Vector3.new(1, 0, 1)).Magnitude
			if distance > AGGRO_SHOW_RANGE then
				continue
			end
			if distance < nearestDistance then
				nearest, nearestDistance = position, distance
			end
			local def = MobData.Mobs[model:GetAttribute("MobId") :: string]
			if def and model:GetAttribute("Neutral") ~= true and model:GetAttribute("InCombat") ~= true then
				seen[model] = true
				local part = ringFor(model, def.AggroRange)
				part.CFrame = CFrame.new(position.X, groundBelow(position) + 0.1, position.Z)
					* CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end
	for model in aggroRings do
		if not seen[model] then
			dropRing(model)
		end
	end
	-- En el barco, la flecha va al goblin más cercano (en el Claro sigue la misión).
	if fighting and Tutorial.OnShip[step :: Tutorial.Step] then
		QuestArrowController.Point(nearest)
	end
end

-- Pasos -----------------------------------------------------------------------

local currentStep: string? = nil

local function objectiveText(step: Tutorial.Step): string
	local key = Tutorial.Objective[step]
	if not key then
		return ""
	end
	if TOUCH and Tutorial.TouchObjective[step] then
		return Locale.T(`{key}.Touch`)
	end
	local talk = step == "Accept" or step == "TurnIn"
	return Locale.T(key, {
		key = if talk
			then TALK_KEY
			else SettingsController.ActionLabel(if step == "Dodge" then "Dodge" else "Ability1"),
		ultimate = SettingsController.ActionLabel("Ultimate"),
	})
end

local function refreshCount()
	local step = currentStep
	local kills = player:GetAttribute("TutorialKills")
	local quest = QuestController.State().Active[Tutorial.Quest]
	if step == "Hunt" and quest then
		countLabel.Visible = true
		countLabel.Text = QuestController.GoalText(Quests.ById[Tutorial.Quest], quest)
	elseif step == "Attack" or step == "Dodge" or step == "Abilities" then
		countLabel.Visible = true
		countLabel.Text = Locale.T("Tutorial.Goblins", {
			kills = math.min(if typeof(kills) == "number" then kills else 0, Tutorial.Goblins),
			total = Tutorial.Goblins,
		})
	else
		countLabel.Visible = false
	end
end

-- Lo que dice `npc` (Mara si no se dice), con su nombre en el panel.
local function say(key: string?, npc: string?)
	if key then
		local who = npc or MARA
		nameLabel.Text = Locale.T(`Npc.{who}`)
		lineLabel.Text = Locale.T(`Npc.{who}.{key}`)
	end
end

-- La flecha: a Hilda hasta aceptar la misión; después sigue la misión.
local function pointArrow(step: Tutorial.Step?)
	if step == "Accept" then
		QuestArrowController.Point(Npcs.ById[HILDA].Position)
	else
		QuestArrowController.Point(nil)
	end
	if step == "Hunt" or step == "TurnIn" then
		QuestController.Track(Tutorial.Quest)
	end
end

-- Mara en el barco, junto a la popa, mirando al jugador.
local function maraOnShip()
	setPrompt(false)
	placeMara(Tutorial.Ship.Mara, Tutorial.Ship.Spawn)
end

local function onStep()
	local value = player:GetAttribute("TutorialStep")
	local previous = currentStep
	local step: Tutorial.Step? = if typeof(value) == "string" then value :: Tutorial.Step else nil
	currentStep = step
	pointArrow(step)

	if step == nil then
		-- Lo saltó (o no lo hace).
		panel.Visible = false
		classPanel.Visible = false
		setRing(nil)
		if previous then
			sendMaraHome()
		end
		return
	end

	if step == "Done" then
		if previous == nil then
			return -- ya estaba terminado al entrar
		end
		classPanel.Visible = false
		setRing(nil)
		nameLabel.Text = Locale.T(`Npc.{HILDA}`)
		lineLabel.Text = Locale.T(`Quest.{Tutorial.Quest}.Done`)
		objectiveLabel.Text = Locale.T("Tutorial.Done")
		countLabel.Visible = false
		skipButton.Visible = false
		FeedbackController.PlayUi("QuestComplete")
		task.delay(DONE_HOLD, function()
			if currentStep == "Done" then
				panel.Visible = false
				sendMaraHome()
			end
		end)
		return
	end

	panel.Visible = true
	skipButton.Visible = true
	placePanel(step)
	classPanel.Visible = step == "Class"
	objectiveLabel.Text = objectiveText(step)
	refreshCount()

	local stop = Tutorial.StopOf[step]
	local previousStop = previous and Tutorial.StopOf[previous :: Tutorial.Step]
	if Tutorial.InClearing[step] then
		say(Tutorial.HildaLine[step], HILDA)
		if previous and not Tutorial.InClearing[previous :: Tutorial.Step] then
			-- Cruzó el portal: Mara vuelve al muelle.
			sendMaraHome()
		end
	elseif previousStop then
		-- Llegó a la parada anterior: Mara dice lo suyo y sigue a la próxima.
		say(previousStop.Line)
	else
		say(Tutorial.MaraLine[step])
	end
	if previous ~= nil then
		FeedbackController.PlayUi("QuestReady")
	end

	if Tutorial.OnShip[step] then
		setRing(nil)
		if previous == nil or not Tutorial.OnShip[previous :: Tutorial.Step] then
			maraOnShip()
		end
	elseif step == "Smith" then
		-- "Nada mal": la cortina tapa el viaje y se abre al llegar al muelle.
		setRing(nil)
		task.delay(math.max(0, Tutorial.DockDelay - 0.6), function()
			if currentStep == "Smith" and player:GetAttribute("Zone") == Tutorial.Zone then
				fadeCurtain(true)
			end
		end)
	end
	if stop and player:GetAttribute("Zone") ~= Tutorial.Zone then
		setRing(stop.Position)
		walk(stop.Path, stop.Position)
	elseif step == "Travel" then
		-- El aro, en el portal mismo; Mara se queda donde está.
		setRing(World.CityDef.Portals[1].Position)
	elseif Tutorial.InClearing[step] then
		setRing(nil)
	end
end

-- Al llegar al muelle: se abre la cortina, Mara espera en el muelle y arranca.
local function onZone()
	local zone = player:GetAttribute("Zone")
	if currentStep == nil or currentStep == "Done" then
		return
	end
	if zone == Tutorial.Zone then
		maraOnShip()
	elseif currentStep == "Smith" then
		fadeCurtain(false)
		local model = findMara()
		if model and maraHome then
			model:PivotTo(maraHome)
		end
		local stop = Tutorial.StopOf.Smith
		setRing(stop.Position)
		walk(stop.Path, stop.Position)
	end
end

function TutorialController:Start()
	gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	buildPanel()
	-- Atributo local (no se replica): el selector de clase de prueba se oculta
	-- mientras se ve el panel.
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		player:SetAttribute("TutorialPanel", panel.Visible)
	end)
	buildClassPanel()
	buildCurtain()
	gui.Parent = player:WaitForChild("PlayerGui")

	player:GetAttributeChangedSignal("TutorialStep"):Connect(onStep)
	player:GetAttributeChangedSignal("TutorialKills"):Connect(refreshCount)
	QuestController.OnChanged(refreshCount)
	player:GetAttributeChangedSignal("Zone"):Connect(onZone)
	SettingsController.OnChanged(function()
		if currentStep and currentStep ~= "Done" then
			objectiveLabel.Text = objectiveText(currentStep :: Tutorial.Step)
		end
	end)
	-- Mara llega cuando la arma el servidor: si el tutorial ya empezó, va al barco.
	CollectionService:GetInstanceAddedSignal("Npc"):Connect(function(model)
		if model:GetAttribute("Npc") == MARA and currentStep and Tutorial.OnShip[currentStep :: Tutorial.Step] then
			maraOnShip()
		end
	end)
	onStep()
	task.spawn(function()
		while true do
			task.wait(AGGRO_TICK)
			updateFight(currentStep)
		end
	end)
end

-- El tutorial está en curso (sin terminar ni saltar).
function TutorialController.Active(): boolean
	return currentStep ~= nil and currentStep ~= "Done"
end

return TutorialController
