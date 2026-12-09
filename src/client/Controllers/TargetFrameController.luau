--!strict
-- Marco del objetivo: barra ancha arriba al centro, algo a la izquierda (arriba
-- a la izquierda están los botones de Roblox y el diálogo de los NPC). Muestra
-- el enemigo fijado (TargetController.Get) o, si hay uno elegido en el marco de
-- grupo, el aliado al que van las curas (TargetController.AllyPlayer).
--   * Retrato (una copia del modelo en un ViewportFrame) con el nivel en una
--     ficha del color de dificultad; en táctil no hay retrato y el nivel va
--     junto al nombre.
--   * Nombre, rango y rasgos (o élite, jefe, la clase de un aliado) con el
--     color del rango; vida con rastro y escudo, en números y porcentaje.
--   * Barra de hechizo (CastAttack, CastStart y CastEnd del mob) y efectos
--     (Data/TargetEffects) con la cuenta de los segundos.
--   * Objetivo del objetivo: a quién persigue el enemigo (atributo TargetId
--     que publica MobService), chico a la derecha.
-- Todo es visual: la vida y los estados los decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Locale = require(ReplicatedStorage.Shared.Locale)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local MobRanks = require(ReplicatedStorage.Shared.Data.MobRanks)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local TargetEffects = require(ReplicatedStorage.Shared.Data.TargetEffects)
local UiIcons = require(ReplicatedStorage.Shared.Data.UiIcons)
local QuestController = require(script.Parent.QuestController)
local TargetController = require(script.Parent.TargetController)

local TOUCH = UserInputService.TouchEnabled

-- Medidas en píxeles (en táctil, versión compacta sin retrato).
local WIDTH = if TOUCH then 210 else 300
local PORTRAIT = if TOUCH then 0 else 56
local NAME_HEIGHT = if TOUCH then 16 else 17
local BAR_HEIGHT = if TOUCH then 15 else 18
local CAST_HEIGHT = if TOUCH then 9 else 12
local EFFECT = if TOUCH then 18 else 22
-- En táctil caben menos, para dejar a su derecha el objetivo del objetivo.
local MAX_EFFECTS = if TOUCH then 4 else 8
local GAP = 3
local PAD = 6
local TOT_WIDTH = if TOUCH then 96 else 130
-- Arriba de todo; lo que antes iba ahí (barra del jefe, buscador, tutorial y,
-- en táctil, los paneles de la izquierda) baja a TargetFrameController.Bottom.
local TOP = if TOUCH then 4 else 8
local LEFT_SHIFT = -90 -- PC: desde el centro de la pantalla
-- Táctil: el borde derecho, a la izquierda de la lista de misiones (que va
-- junto a la fila de botones de arriba a la derecha).
local TOUCH_RIGHT = UiIcons.MenuMargin
	+ #UiIcons.MenuOrder * (UiIcons.MenuSize + UiIcons.MenuGap)
	+ QuestController.TrackerWidth
	+ 8
-- El rastro claro baja después de esta pausa, a esta velocidad (fracción por segundo).
local TRAIL_DELAY = 0.35
local TRAIL_SPEED = 1.2

-- Colores de GUIA-VISUAL.md ("Enemigos" e "Interfaz"), los mismos de la placa.
local PANEL = Color3.fromRGB(24, 20, 20)
local BAR_BACK = Color3.fromRGB(40, 32, 30)
local OUTLINE = Color3.fromRGB(10, 8, 8)
local TEXT = Color3.fromRGB(240, 235, 225)
local MUTED = Color3.fromRGB(175, 168, 158)
local HOSTILE = Color3.fromRGB(205, 48, 44)
local NEUTRAL = Color3.fromRGB(232, 186, 38)
local FRIENDLY = Color3.fromRGB(90, 200, 90)
local TRAIL = Color3.fromRGB(255, 235, 215)
local ABSORB = Color3.fromRGB(255, 215, 110)
local ELITE = Color3.fromRGB(255, 200, 80)
local CAST_COLOR = Color3.fromRGB(255, 150, 40)
local CHANNEL_COLOR = Color3.fromRGB(120, 230, 140)

local player = Players.LocalPlayer

local TargetFrameController = {}

-- Alto del marco sin los efectos (la barra de hechizo cabe junto al retrato).
local BODY = math.max(PORTRAIT, NAME_HEIGHT + BAR_HEIGHT + CAST_HEIGHT + 2 * GAP)

-- Primera fila libre debajo del marco (y de su fila de efectos), para lo que
-- también va arriba al centro.
TargetFrameController.Bottom = TOP + BODY + GAP + EFFECT + 8

type Subject = { model: Model, ally: Player? }

local function corner(parent: Instance, radius: number)
	Instance.new("UICorner", parent).CornerRadius = UDim.new(0, radius)
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local ui = Instance.new("UIStroke")
	ui.Color = color
	ui.Thickness = thickness
	ui.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ui.Parent = parent
	return ui
end

local function text(parent: Instance, size: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = TEXT
	label.TextStrokeTransparency = 0.5
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

local function bar(parent: Instance, height: number): Frame
	local back = Instance.new("Frame")
	back.BackgroundColor3 = BAR_BACK
	back.BorderSizePixel = 0
	back.Size = UDim2.new(1, 0, 0, height)
	back.ClipsDescendants = true
	corner(back, 4)
	stroke(back, OUTLINE, 1)
	back.Parent = parent
	return back
end

local function fill(parent: Instance, color: Color3, z: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	corner(frame, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	gradient.Parent = frame
	frame.Parent = parent
	return frame
end

local function number(model: Instance, attribute: string): number?
	local value = model:GetAttribute(attribute)
	return if typeof(value) == "number" then value else nil
end

-- Vida y vida máxima: atributos del mob o el Humanoid del jugador.
local function healthOf(subject: Subject): (number, number)
	if subject.ally then
		local humanoid = subject.model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			return humanoid.Health, humanoid.MaxHealth
		end
		return 0, 0
	end
	return number(subject.model, "Health") or 0, number(subject.model, "MaxHealth") or 0
end

-- Copia quieta del modelo para el retrato, sin scripts, sonidos ni efectos.
-- Los personajes no son Archivable: se permite un momento para copiarlos.
local function copyOf(model: Model): Model?
	local archivable = model.Archivable
	model.Archivable = true
	local ok, copy = pcall(model.Clone, model)
	model.Archivable = archivable
	if not ok or not copy then
		return nil
	end
	for _, item in copy:GetDescendants() do
		if
			item:IsA("LuaSourceContainer")
			or item:IsA("Sound")
			or item:IsA("ParticleEmitter")
			or item:IsA("Highlight")
			or item:IsA("BillboardGui")
			or item:IsA("Beam")
			or item:IsA("Trail")
			or item:IsA("ProximityPrompt")
		then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	return copy
end

-- Cámara del retrato: la cabeza de frente si tiene, o el modelo entero en
-- tres cuartos (lobos, arañas, gólems).
local function aimPortrait(camera: Camera, copy: Model)
	local pivot = copy:GetPivot()
	local look = (pivot.LookVector * Vector3.new(1, 0, 1)).Unit
	if look ~= look then
		look = Vector3.new(0, 0, -1)
	end
	local head = copy:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		-- Por el alto: las orejas de los goblins hacen la cabeza muy ancha.
		local size = head.Size.Y
		local focus = head.Position - Vector3.new(0, size * 0.15, 0)
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt(focus + look * size * 3.2 + Vector3.new(0, size * 0.4, 0), focus)
		return
	end
	local box, extents = copy:GetBoundingBox()
	local side = CFrame.Angles(0, math.rad(35), 0):VectorToWorldSpace(look)
	local radius = extents.Magnitude / 2
	local focus = box.Position + Vector3.new(0, extents.Y * 0.1, 0)
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(focus + side * radius * 2.2 + Vector3.new(0, radius * 0.4, 0), focus)
end

function TargetFrameController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TargetFrame"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Marco principal --------------------------------------------------------
	local main = Instance.new("Frame")
	main.Name = "Main"
	main.AnchorPoint = if TOUCH then Vector2.new(1, 0) else Vector2.new(0.5, 0)
	main.Position = if TOUCH then UDim2.new(1, -TOUCH_RIGHT, 0, TOP) else UDim2.new(0.5, LEFT_SHIFT, 0, TOP)
	-- En táctil se angosta si la pantalla no da (hasta 12 del borde izquierdo).
	main.Size = if TOUCH then UDim2.new(1, -TOUCH_RIGHT - 12, 0, 0) else UDim2.fromOffset(WIDTH, 0)
	main.AutomaticSize = Enum.AutomaticSize.Y
	main.BackgroundTransparency = 1
	main.Visible = false
	main.Parent = gui
	local widthLimit = Instance.new("UISizeConstraint")
	widthLimit.MaxSize = Vector2.new(WIDTH, math.huge)
	widthLimit.Parent = main

	local viewport: ViewportFrame? = nil
	local portraitStroke: UIStroke? = nil
	local badge: Frame? = nil
	local badgeStroke: UIStroke? = nil
	local badgeLabel: TextLabel? = nil
	if PORTRAIT > 0 then
		local box = Instance.new("Frame")
		box.Name = "Portrait"
		box.Size = UDim2.fromOffset(PORTRAIT, PORTRAIT)
		box.BackgroundColor3 = PANEL
		box.BackgroundTransparency = 0.1
		corner(box, PORTRAIT // 2)
		portraitStroke = stroke(box, OUTLINE, 2)
		box.Parent = main

		local view = Instance.new("ViewportFrame")
		view.BackgroundTransparency = 1
		view.Size = UDim2.fromScale(1, 1)
		view.Ambient = Color3.fromRGB(170, 165, 160)
		view.LightColor = Color3.fromRGB(255, 245, 230)
		view.LightDirection = Vector3.new(-1, -1, -1)
		corner(view, PORTRAIT // 2)
		view.Parent = box
		viewport = view

		-- Nivel en una ficha redonda abajo a la izquierda del retrato.
		local chip = Instance.new("Frame")
		chip.AnchorPoint = Vector2.new(0, 1)
		chip.Position = UDim2.new(0, -4, 1, 4)
		chip.Size = UDim2.fromOffset(24, 24)
		chip.BackgroundColor3 = PANEL
		chip.ZIndex = 3
		corner(chip, 12)
		badgeStroke = stroke(chip, TEXT, 1.5)
		chip.Parent = box
		local chipLabel = text(chip, 12, Enum.Font.GothamBlack)
		chipLabel.Size = UDim2.fromScale(1, 1)
		chipLabel.TextXAlignment = Enum.TextXAlignment.Center
		chipLabel.ZIndex = 4
		badge = chip
		badgeLabel = chipLabel
	end

	-- Columna de la derecha: nombre, vida, hechizo y efectos.
	local column = Instance.new("Frame")
	column.Name = "Bars"
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromOffset(if PORTRAIT > 0 then PORTRAIT + PAD else 0, 0)
	column.Size = UDim2.new(1, -(if PORTRAIT > 0 then PORTRAIT + PAD else 0), 0, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.Parent = main
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = column

	local header = Instance.new("Frame")
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, NAME_HEIGHT)
	header.LayoutOrder = 1
	header.Parent = column
	-- El nombre mide lo que su texto (hasta el 60%) y el rango llena el resto,
	-- cortado si no cabe.
	local headerList = Instance.new("UIListLayout")
	headerList.FillDirection = Enum.FillDirection.Horizontal
	headerList.Padding = UDim.new(0, 6)
	headerList.SortOrder = Enum.SortOrder.LayoutOrder
	headerList.Parent = header
	local nameLabel = text(header, if TOUCH then 14 else 15, Enum.Font.GothamBold)
	nameLabel.Size = UDim2.fromScale(0, 1)
	nameLabel.AutomaticSize = Enum.AutomaticSize.X
	nameLabel.LayoutOrder = 1
	local nameLimit = Instance.new("UISizeConstraint")
	nameLimit.MaxSize = Vector2.new((WIDTH - PORTRAIT - PAD) * 0.6, math.huge)
	nameLimit.Parent = nameLabel
	local rankLabel = text(header, 12, Enum.Font.GothamMedium)
	rankLabel.Size = UDim2.fromScale(0, 1)
	rankLabel.LayoutOrder = 2
	rankLabel.TextXAlignment = Enum.TextXAlignment.Right
	local rankFlex = Instance.new("UIFlexItem")
	rankFlex.FlexMode = Enum.UIFlexMode.Fill
	rankFlex.Parent = rankLabel

	local health = bar(column, BAR_HEIGHT)
	health.Name = "Health"
	health.LayoutOrder = 2
	local healthStroke = health:FindFirstChildOfClass("UIStroke") :: UIStroke
	local trail = fill(health, TRAIL, 1)
	trail.BackgroundTransparency = 0.25
	local healthFill = fill(health, HOSTILE, 2)
	local absorb = Instance.new("Frame")
	absorb.AnchorPoint = Vector2.new(0, 1)
	absorb.Position = UDim2.fromScale(0, 1)
	absorb.Size = UDim2.fromScale(0, 0.35)
	absorb.BackgroundColor3 = ABSORB
	absorb.BorderSizePixel = 0
	absorb.ZIndex = 3
	absorb.Parent = health
	local healthText = text(health, 12, Enum.Font.GothamBold)
	healthText.Position = UDim2.fromOffset(6, 0)
	healthText.Size = UDim2.new(1, -12, 1, 0)
	healthText.ZIndex = 4
	local percentText = text(health, 12, Enum.Font.GothamBold)
	percentText.Position = UDim2.fromOffset(6, 0)
	percentText.Size = UDim2.new(1, -12, 1, 0)
	percentText.TextXAlignment = Enum.TextXAlignment.Right
	percentText.ZIndex = 4

	local cast = bar(column, CAST_HEIGHT)
	cast.Name = "Cast"
	cast.LayoutOrder = 3
	cast.Visible = false
	local castFill = fill(cast, CAST_COLOR, 2)
	local castText = text(cast, if TOUCH then 9 else 10, Enum.Font.GothamBold)
	castText.Size = UDim2.fromScale(1, 1)
	castText.TextXAlignment = Enum.TextXAlignment.Center
	castText.ZIndex = 3

	-- Efectos: debajo del marco entero (también del retrato).
	local effects = Instance.new("Frame")
	effects.Name = "Effects"
	effects.BackgroundTransparency = 1
	effects.Position = UDim2.fromOffset(if PORTRAIT > 0 then PORTRAIT + PAD else 0, BODY + GAP)
	effects.Size = UDim2.new(1, 0, 0, EFFECT)
	effects.Parent = main
	local effectList = Instance.new("UIListLayout")
	effectList.FillDirection = Enum.FillDirection.Horizontal
	effectList.Padding = UDim.new(0, 3)
	effectList.SortOrder = Enum.SortOrder.LayoutOrder
	effectList.Parent = effects

	type Chip = { frame: Frame, icon: ImageLabel, edge: UIStroke, timer: TextLabel }
	local chips: { Chip } = {}
	for i = 1, MAX_EFFECTS do
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromOffset(EFFECT, EFFECT)
		frame.BackgroundColor3 = PANEL
		frame.LayoutOrder = i
		frame.Visible = false
		corner(frame, 4)
		local edge = stroke(frame, TEXT, 1.5)
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromScale(1, 1)
		corner(icon, 4)
		icon.Parent = frame
		local timer = text(frame, if TOUCH then 9 else 10, Enum.Font.GothamBlack)
		timer.AnchorPoint = Vector2.new(1, 1)
		timer.Position = UDim2.new(1, 2, 1, 3)
		timer.Size = UDim2.fromScale(1, 0.6)
		timer.TextXAlignment = Enum.TextXAlignment.Right
		timer.TextStrokeTransparency = 0
		timer.ZIndex = 2
		frame.Parent = effects
		chips[i] = { frame = frame, icon = icon, edge = edge, timer = timer }
	end

	-- Objetivo del objetivo --------------------------------------------------
	local tot = Instance.new("Frame")
	tot.Name = "TargetOfTarget"
	-- PC: a la derecha de la barra de vida; táctil: en la fila de los efectos, a la derecha.
	tot.AnchorPoint = if TOUCH then Vector2.new(1, 0) else Vector2.zero
	tot.Position = if TOUCH then UDim2.new(1, 0, 0, BODY + GAP) else UDim2.new(1, PAD, 0, NAME_HEIGHT + GAP)
	tot.Size = UDim2.fromOffset(TOT_WIDTH, 0)
	tot.AutomaticSize = Enum.AutomaticSize.Y
	tot.BackgroundTransparency = 1
	tot.Visible = false
	tot.Parent = main
	local totList = Instance.new("UIListLayout")
	totList.Padding = UDim.new(0, 2)
	totList.SortOrder = Enum.SortOrder.LayoutOrder
	totList.Parent = tot
	local totName = text(tot, 12, Enum.Font.GothamBold)
	totName.Size = UDim2.new(1, 0, 0, 14)
	totName.LayoutOrder = 1
	local totBar = bar(tot, if TOUCH then 6 else 8)
	totBar.LayoutOrder = 2
	local totFill = fill(totBar, FRIENDLY, 2)

	-- Estado -----------------------------------------------------------------
	local shown: Model? = nil
	local portraitCopy: Model? = nil
	local trailFraction = 1
	local lastDrop = 0

	local function setPortrait(model: Model?)
		if portraitCopy then
			portraitCopy:Destroy()
			portraitCopy = nil
		end
		local view = viewport
		if not view or not model then
			return
		end
		local copy = copyOf(model)
		if not copy then
			return
		end
		local camera = view.CurrentCamera or Instance.new("Camera")
		camera.Parent = view
		view.CurrentCamera = camera
		copy:PivotTo(model:GetPivot())
		copy.Parent = view
		aimPortrait(camera, copy)
		portraitCopy = copy
	end

	-- Lo que no cambia mientras sea el mismo: nombre, rango y colores.
	local function describe(subject: Subject)
		local model = subject.model
		local accent: Color3? = nil
		if subject.ally then
			local other = subject.ally :: Player
			local classId = other:GetAttribute("Class")
			local classDef = if typeof(classId) == "string" then Classes[classId] else nil
			accent = if classDef then classDef.Color else nil
			nameLabel.Text = other.DisplayName
			rankLabel.Text = if typeof(classId) == "string" then Locale.T(`Class.{classId}`) else ""
			healthFill.BackgroundColor3 = FRIENDLY
		else
			local rank = model:GetAttribute("Rank")
			local rankDef = if typeof(rank) == "string" then MobRanks.Ranks[rank :: MobRanks.Rank] else nil
			local words: { string } = {}
			if rankDef then
				accent = rankDef.Color
				table.insert(words, Locale.T(`Item.Rarity.{rank}`))
				local traits = model:GetAttribute("Traits")
				for trait in string.gmatch(if typeof(traits) == "string" then traits else "", "[^,]+") do
					table.insert(words, Locale.T(`MobTrait.{trait}`))
				end
			elseif model:GetAttribute("Boss") == true then
				accent = ELITE
				table.insert(words, Locale.T("TargetFrame.Boss"))
			elseif model:GetAttribute("Elite") == true then
				accent = ELITE
				table.insert(words, Locale.T("TargetFrame.Elite"))
			end
			nameLabel.Text = Locale.EnemyName(model, false)
			rankLabel.Text = table.concat(words, " · ")
		end
		-- Aclarado: el morado del Épico se lee oscuro sobre el fondo.
		local light = if accent then accent:Lerp(Color3.new(1, 1, 1), 0.3) else TEXT
		nameLabel.TextColor3 = light
		rankLabel.TextColor3 = light
		healthStroke.Color = accent or OUTLINE
		if portraitStroke then
			portraitStroke.Color = accent or MUTED
		end
		setPortrait(model)
		trailFraction = 1
	end

	local function paintEffects(subject: Subject, now: number)
		local defs = if subject.ally then TargetEffects.Ally else TargetEffects.Enemy
		local used = 0
		for _, def in defs do
			local value = subject.model:GetAttribute(def.Attribute)
			local active = if def.Kind == "Until"
				then typeof(value) == "number" and value > now
				elseif def.Kind == "Flag" then value == true
				else typeof(value) == "number" and value > 0
			-- Un escudo de jugador vale solo si le queda algo (atributo Shield).
			if active and subject.ally and def.Attribute == "ShieldUntil" then
				local left = number(subject.model, "Shield")
				active = left ~= nil and left > 0
			end
			if not active or used >= MAX_EFFECTS then
				continue
			end
			used += 1
			local chip = chips[used]
			chip.frame.Visible = true
			chip.icon.Image = TargetEffects.Icon(def)
			chip.edge.Color = def.Color
			chip.edge.Thickness = if def.Debuff then 1.5 else 2.5
			chip.timer.Text = if def.Kind == "Until" then tostring(math.ceil((value :: number) - now)) else ""
		end
		for i = used + 1, MAX_EFFECTS do
			chips[i].frame.Visible = false
		end
		effects.Visible = used > 0
	end

	local function paintTargetOfTarget(subject: Subject)
		local id = if subject.ally then nil else subject.model:GetAttribute("TargetId")
		local other = if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
		local character = other and other.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not other or not humanoid then
			tot.Visible = false
			return
		end
		tot.Visible = true
		local classId = other:GetAttribute("Class")
		local classDef = if typeof(classId) == "string" then Classes[classId] else nil
		totName.Text = if other == player then Locale.T("TargetFrame.You") else other.DisplayName
		totName.TextColor3 = if classDef then classDef.Color:Lerp(Color3.new(1, 1, 1), 0.3) else TEXT
		local fraction = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
		totFill.Size = UDim2.fromScale(fraction, 1)
	end

	local function paint(subject: Subject, dt: number)
		local model = subject.model
		local now = workspace:GetServerTimeNow()

		local hp, maxHp = healthOf(subject)
		local fraction = if maxHp > 0 then math.clamp(hp / maxHp, 0, 1) else 0
		healthFill.Size = UDim2.fromScale(fraction, 1)
		if fraction < trailFraction then
			if os.clock() - lastDrop > TRAIL_DELAY then
				trailFraction = math.max(fraction, trailFraction - TRAIL_SPEED * dt)
			end
		else
			trailFraction = fraction
			lastDrop = os.clock()
		end
		trail.Size = UDim2.fromScale(trailFraction, 1)
		if hp <= 0 then
			healthText.Text = Locale.T("Party.Dead")
			percentText.Text = ""
		else
			healthText.Text = `{Locale.Number(math.ceil(hp))} / {Locale.Number(math.floor(maxHp))}`
			percentText.Text = `{math.ceil(fraction * 100)}%`
		end
		if not subject.ally then
			healthFill.BackgroundColor3 = if model:GetAttribute("Neutral") == true then NEUTRAL else HOSTILE
			local shieldHp, shieldMax = number(model, "ShieldHP"), number(model, "ShieldMax")
			absorb.Size = UDim2.fromScale(
				if shieldHp and shieldMax and shieldMax > 0 then math.clamp(shieldHp / shieldMax, 0, 1) else 0,
				0.35
			)
		else
			absorb.Size = UDim2.fromScale(0, 0.35)
		end

		-- Nivel y su color de dificultad.
		local level = if subject.ally then Progression.LevelOf(subject.ally :: Player) else number(model, "Level")
		local levelColor = if level and not subject.ally
			then Progression.DifficultyColors[Progression.Difficulty(level, Progression.LevelOf(player))]
			else TEXT
		if badgeLabel and badgeStroke and badge then
			badge.Visible = level ~= nil
			badgeLabel.Text = if level then tostring(level) else ""
			badgeLabel.TextColor3 = levelColor
			badgeStroke.Color = levelColor
		elseif level then
			-- Compacta: el nivel delante del nombre, con su color.
			local hex = levelColor:ToHex()
			nameLabel.RichText = true
			local name = if subject.ally then (subject.ally :: Player).DisplayName else Locale.EnemyName(model, false)
			nameLabel.Text = `<font color="#{hex}">{level}</font>  {name}`
		end

		-- Hechizo en curso.
		local castStart, castEnd = number(model, "CastStart"), number(model, "CastEnd")
		local attackId = model:GetAttribute("CastAttack")
		local attack = if typeof(attackId) == "string" then MobData.Attacks[attackId] else nil
		local casting = not subject.ally
			and castStart ~= nil
			and castEnd ~= nil
			and castEnd > castStart
			and attack ~= nil
		cast.Visible = casting
		if casting and attack then
			local progress = (now - (castStart :: number)) / ((castEnd :: number) - (castStart :: number))
			castFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
			castFill.BackgroundColor3 = if attack.Kind == "Channel" then CHANNEL_COLOR else CAST_COLOR
			local key = `MobSpell.{attack.Id}`
			castText.Text = if Locale.Has(key) then Locale.T(key) else Locale.T("Cast.Interrupt")
		end

		paintEffects(subject, now)
		paintTargetOfTarget(subject)
	end

	local function current(): Subject?
		local ally = TargetController.AllyPlayer()
		if ally then
			local character = ally.Character
			return if character then { model = character, ally = ally } else nil
		end
		local enemy = TargetController.Get()
		return if enemy then { model = enemy } else nil
	end

	RunService.RenderStepped:Connect(function(dt)
		local subject = current()
		if not subject then
			if shown then
				shown = nil
				setPortrait(nil)
			end
			main.Visible = false
			return
		end
		if subject.model ~= shown then
			shown = subject.model
			describe(subject)
		end
		main.Visible = true
		paint(subject, dt)
	end)
end

return TargetFrameController
