--!strict
-- NPCs en el cliente (el cuerpo lo arma ArenaService con la etiqueta "Npc";
-- los datos están en Data/Npcs):
--   * Cartel con el nombre (Npc.<Id>) y marcador de encargo sobre la cabeza:
--     "!" dorado si tiene algo nuevo para el jugador y "?" si tiene algo para
--     entregar (Npcs.Marker, según el nivel y la especialización).
--   * Hablar: un ProximityPrompt (E en PC; tocarlo en móvil) abre el diálogo
--     con el saludo que toca, los temas para preguntar, la función del NPC (el
--     Maestro Oren: las especializaciones de la clase y la pantalla de
--     habilidades) y "Adiós". Se cierra al alejarse o al abrir otro panel
--     (atributo OpenPanel del jugador, un panel a la vez).
-- Todo es local: hablar no pasa por el servidor; elegir especialización usa el
-- remoto SelectSpec de siempre, que el servidor valida.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpecData = require(ReplicatedStorage.Shared.Data.Specs)
local FeedbackController = require(script.Parent.FeedbackController)
local SkillsController = require(script.Parent.SkillsController)

local PANEL = Color3.fromRGB(38, 34, 32)
local BUTTON = Color3.fromRGB(58, 50, 45)
local TEXT = Color3.fromRGB(240, 235, 225)
local NAME = Color3.fromRGB(255, 225, 150)
local GOLD = Color3.fromRGB(255, 205, 60)
local SELECTED = Color3.fromRGB(240, 190, 50)
local MARKER_TEXT: { [Npcs.Marker]: string } = { Available = "!", Ready = "?" }

local TOUCH = UserInputService.TouchEnabled
-- Botones de 44 px o más en pantallas táctiles (GUIA-VISUAL-TECNICA.md).
local BUTTON_HEIGHT = if TOUCH then 44 else 34
local PANEL_WIDTH = 460
local TALK_DISTANCE = 10
-- Más lejos que esto del NPC, el diálogo se cierra solo.
local CLOSE_DISTANCE = 16
local NAME_DISTANCE = 60
local FAREWELL_HOLD = 1.2

local player = Players.LocalPlayer

local NpcController = {}

type Shown = {
	model: Model,
	def: Npcs.NpcDef,
	gui: BillboardGui,
	marker: TextLabel,
	prompt: ProximityPrompt,
}

type Ui = {
	panel: Frame,
	name: TextLabel,
	text: TextLabel,
	buttons: Frame,
}

local shown: { [Model]: Shown } = {}
local ui: Ui
-- NPC con el diálogo abierto.
local talking: Shown? = nil

local function context(): Npcs.Context
	local spec = player:GetAttribute("Spec")
	return { Level = Progression.LevelOf(player), Spec = if typeof(spec) == "string" then spec else nil }
end

local function paintMarker(entry: Shown)
	local marker = Npcs.Marker(entry.def, context())
	entry.marker.Text = if marker then MARKER_TEXT[marker] else ""
end

local function newButton(text: string, order: number, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
	b.BackgroundColor3 = BUTTON
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = TEXT
	b.Text = text
	b.Parent = ui.buttons
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.Activated:Connect(onClick)
	return b
end

local closeDialog: (silent: boolean?) -> ()
local render: (lineKey: string?) -> ()

-- Dibuja el diálogo con `lineKey` (o el saludo que toca) y sus botones.
render = function(lineKey: string?)
	local entry = talking
	if not entry then
		return
	end
	local def = entry.def
	local ctx = context()
	ui.name.Text = Locale.T(`Npc.{def.Id}`)
	ui.text.Text = Locale.T(Npcs.LineKey(def, lineKey or Npcs.Greeting(def, ctx).Key))
	for _, child in ui.buttons:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	local order = 0
	for _, topic in Npcs.Topics(def, ctx) do
		order += 1
		newButton(Locale.T(`Npc.Topic.{topic.Key}`), order, function()
			FeedbackController.PlayUi("Click")
			render(topic.Key)
		end)
	end
	if Npcs.ActionFor(def, ctx) == "Specs" then
		local classId = player:GetAttribute("Class")
		for _, spec in if typeof(classId) == "string" then SpecData.ForClass(classId) else {} do
			order += 1
			local b = newButton(Locale.T(`Spec.{spec.Id}`), order, function()
				Remotes.Event("SelectSpec"):FireServer(spec.Id)
			end)
			if spec.Id == ctx.Spec then
				b.BackgroundColor3 = SELECTED
				b.TextColor3 = Color3.new(0.1, 0.08, 0.05)
			end
		end
		order += 1
		newButton(Locale.T("Skills.Toggle"), order, function()
			closeDialog(true)
			SkillsController.Open()
		end)
	end
	order += 1
	newButton(Locale.T("Npc.Bye"), order, function()
		local farewell = def.Farewell
		if not farewell then
			closeDialog()
			return
		end
		render(farewell)
		for _, child in ui.buttons:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		task.delay(FAREWELL_HOLD, function()
			if talking == entry then
				closeDialog()
			end
		end)
	end)
end

-- Con `silent` no suena (al pasar a otro panel, que suena solo).
closeDialog = function(silent: boolean?)
	local entry = talking
	if not entry then
		return
	end
	talking = nil
	entry.prompt.Enabled = true
	ui.panel.Visible = false
	if not silent then
		FeedbackController.PlayUi("Close")
	end
	if player:GetAttribute("OpenPanel") == "Dialogue" then
		player:SetAttribute("OpenPanel", nil)
	end
end

local function openDialog(entry: Shown)
	if talking then
		closeDialog(true)
	end
	talking = entry
	entry.prompt.Enabled = false
	player:SetAttribute("OpenPanel", "Dialogue")
	ui.panel.Visible = true
	FeedbackController.PlayUi("Open")
	render()
end

local function addNpc(instance: Instance)
	if not instance:IsA("Model") or shown[instance] then
		return
	end
	local def = Npcs.ById[instance:GetAttribute("Npc") :: string]
	local head = instance:WaitForChild("Head", 10)
	local root = instance:WaitForChild("HumanoidRootPart", 10)
	if not def or not head or not head:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return
	end
	local name = Locale.T(`Npc.{def.Id}`)

	local gui = Instance.new("BillboardGui")
	gui.Name = "NpcSign"
	gui.Adornee = head
	gui.Size = UDim2.new(4, 70, 2.6, 46)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = NAME_DISTANCE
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
	title.TextColor3 = NAME
	title.TextStrokeTransparency = 0.3
	title.Text = name
	title.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = Locale.T("Npc.Talk")
	prompt.ObjectText = name
	prompt.MaxActivationDistance = TALK_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = root

	local entry: Shown = { model = instance, def = def, gui = gui, marker = marker, prompt = prompt }
	prompt.Triggered:Connect(function()
		openDialog(entry)
	end)
	shown[instance] = entry
	paintMarker(entry)
end

local function removeNpc(instance: Instance)
	local entry = shown[instance :: Model]
	if not entry then
		return
	end
	if talking == entry then
		closeDialog(true)
	end
	entry.gui:Destroy()
	entry.prompt:Destroy()
	shown[instance :: Model] = nil
end

local function buildUi(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "Dialogue"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- En PC abajo al centro, sobre la barra de habilidades; en pantallas
	-- táctiles al centro, lejos del joystick y de los botones del pulgar.
	panel.AnchorPoint = if TOUCH then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1)
	panel.Position = if TOUCH then UDim2.fromScale(0.5, 0.45) else UDim2.new(0.5, 0, 1, -150)
	panel.Size = UDim2.fromScale(0.9, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = PANEL
	panel.BackgroundTransparency = 0.08
	panel.Active = true -- los clics en el panel no llegan al juego
	panel.Visible = false
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(PANEL_WIDTH, math.huge)
	limit.Parent = panel
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 12)
	end
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = panel

	local function text(order: number, size: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = color
		l.Parent = panel
		return l
	end
	local name = text(1, 18, NAME)
	local line = text(2, if TOUCH then 16 else 17, TEXT)
	line.Font = Enum.Font.Gotham

	local buttons = Instance.new("Frame")
	buttons.LayoutOrder = 3
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.fromScale(1, 0)
	buttons.AutomaticSize = Enum.AutomaticSize.Y
	buttons.Parent = panel
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = buttons

	return { panel = panel, name = name, text = line, buttons = buttons }
end

function NpcController:Start()
	ui = buildUi()

	CollectionService:GetInstanceAddedSignal("Npc"):Connect(function(instance)
		task.spawn(addNpc, instance)
	end)
	CollectionService:GetInstanceRemovedSignal("Npc"):Connect(removeNpc)
	for _, instance in CollectionService:GetTagged("Npc") do
		task.spawn(addNpc, instance)
	end

	-- El nivel o la especialización cambian el saludo, el marcador y los botones.
	for _, attribute in { "Level", "Spec", "Class" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			for _, entry in shown do
				paintMarker(entry)
			end
			if talking then
				render()
			end
		end)
	end
	-- Un panel a la vez: si se abre otro, el diálogo se cierra.
	player:GetAttributeChangedSignal("OpenPanel"):Connect(function()
		if talking and player:GetAttribute("OpenPanel") ~= "Dialogue" then
			closeDialog(true)
		end
	end)

	-- Alejarse o morir cierra el diálogo.
	task.spawn(function()
		while true do
			task.wait(0.25)
			local entry = talking
			if entry then
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local npcRoot = entry.model:FindFirstChild("HumanoidRootPart")
				if
					not root
					or not npcRoot
					or ((root :: BasePart).Position - (npcRoot :: BasePart).Position).Magnitude > CLOSE_DISTANCE
				then
					closeDialog()
				end
			end
		end
	end)
end

return NpcController
