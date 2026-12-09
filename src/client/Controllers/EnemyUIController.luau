--!strict
-- Lo que se ve de los enemigos (tag "Enemy"): placa de vida, números de daño
-- flotantes y un destello al recibir un golpe. Sobre los jugadores: números
-- verdes de curación, rojos de daño recibido y "Esquivado".
-- La barra es roja si el mob es hostil y amarilla si es neutral; un rastro
-- claro muestra lo que se acaba de perder y debajo sale la barra de su hechizo.
-- Solo el objetivo fijado muestra nombre, nivel y vida en números; los demás
-- llevan una barra fina, para que no se tapen cuando hay varios juntos, y solo
-- si están peleando, heridos o lanzando: fuera de combate el escenario se ve limpio.
-- Los mobs con rango (Data/MobRanks) llevan el nombre y el borde de su color, la
-- placa más grande, sus rasgos sobre el nombre y la barra siempre a la vista.
-- Una brasa que late a la derecha de la barra avisa que el enemigo está
-- ardiendo (quemaduras de Fuego, atributo BurningUntil).
-- Todo es visual; la vida real la decide el servidor en los atributos.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local TargetController = require(script.Parent.TargetController)

local MobRanks = require(ReplicatedStorage.Shared.Data.MobRanks)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)

-- Placa del objetivo (nombre, nivel, barra con números y barra de hechizo) y
-- placa compacta del resto (solo las barras). Medidas en píxeles.
local FULL_WIDTH = 160
local COMPACT_WIDTH = 80
local NAME_HEIGHT = 18
local TRAITS_HEIGHT = 14
local FULL_BAR = 14
local COMPACT_BAR = 7
local FULL_CAST = 12
local COMPACT_CAST = 5
local GAP = 3
local BADGE = 20
local FULL_EMBER = 14
local COMPACT_EMBER = 8
local EMBER_PULSE = 4 -- radianes por segundo
local NUMBER_LIFETIME = 0.8
-- El rastro claro baja hasta la vida nueva después de esta pausa.
local TRAIL_DELAY = 0.35
local TRAIL_TIME = 0.4

-- Color de la barra según la actitud (docs/fichas/mobs/BESTIARIO.md): roja si
-- ataca al verte, amarilla si solo pelea cuando le pegas.
local HOSTILE_COLOR = Color3.fromRGB(205, 48, 44)
local NEUTRAL_COLOR = Color3.fromRGB(232, 186, 38)
local TRAIL_COLOR = Color3.fromRGB(255, 235, 215)
local BAR_BACK = Color3.fromRGB(24, 20, 20)
local OUTLINE = Color3.fromRGB(10, 8, 8)
local ELITE_OUTLINE = Color3.fromRGB(255, 200, 80)
local ENRAGED_OUTLINE = Color3.fromRGB(255, 70, 45)
-- Barra de hechizo: naranja si se interrumpe con una activa, verde si es una
-- curación canalizada (se corta pegándole).
local CAST_COLOR = Color3.fromRGB(255, 150, 40)
local CHANNEL_COLOR = Color3.fromRGB(120, 230, 140)
-- Brasa: amarillo arriba y el naranja del fuego del Mage abajo (Data/Feedback).
local EMBER_TOP = Color3.fromRGB(255, 225, 90)
local EMBER_BOTTOM = Color3.fromRGB(255, 120, 35)

-- Color del nivel según el del enemigo y el del jugador
-- (Progression.Difficulty, GUIA-VISUAL.md "Enemigos").
local DIFFICULTY_COLORS: { [Progression.Difficulty]: Color3 } = {
	Gray = Color3.fromRGB(180, 180, 180),
	Green = Color3.fromRGB(140, 210, 75),
	Yellow = Color3.fromRGB(255, 220, 60),
	Orange = Color3.fromRGB(255, 150, 40),
	Red = Color3.fromRGB(255, 70, 60),
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ScreenGui que no se borra al reaparecer: un Folder en PlayerGui se pierde
-- cuando el personaje muere, y con él todas las barras.
local screenFolder = Instance.new("ScreenGui")
screenFolder.Name = "EnemyUI"
screenFolder.ResetOnSpawn = false

local EnemyUIController = {}

type Plate = {
	gui: BillboardGui,
	nameLabel: TextLabel,
	traitsLabel: TextLabel,
	scale: number, -- tamaño según el rango (1 sin rango)
	ranked: boolean,
	badge: Frame,
	badgeStroke: UIStroke,
	levelLabel: TextLabel,
	bar: Frame,
	barStroke: UIStroke,
	fill: Frame,
	hpText: TextLabel,
	cast: Frame,
	castFill: Frame,
	castText: TextLabel,
	ember: Frame,
	full: boolean?,
	casting: boolean?,
}

local plates: { [Model]: Plate } = {}

local function corner(parent: Instance, radius: number)
	local ui = Instance.new("UICorner")
	ui.CornerRadius = UDim.new(0, radius)
	ui.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local ui = Instance.new("UIStroke")
	ui.Color = color
	ui.Thickness = thickness
	ui.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ui.Parent = parent
	return ui
end

-- Barra con fondo, contorno y esquinas redondeadas.
local function barFrame(parent: Instance, name: string): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.BackgroundColor3 = BAR_BACK
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	corner(frame, 4)
	local outline = stroke(frame, OUTLINE, 1.5)
	frame.Parent = parent
	return frame, outline
end

-- Relleno con brillo arriba (degradado claro a oscuro).
local function barFill(parent: Instance, color: Color3, z: number): Frame
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = z
	corner(fill, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	gradient.Parent = fill
	fill.Parent = parent
	return fill
end

-- Acomoda la placa completa (objetivo) o compacta (el resto) y la barra de
-- hechizo si está lanzando.
local function layout(plate: Plate, full: boolean, casting: boolean)
	if plate.full == full and plate.casting == casting then
		return
	end
	plate.full = full
	plate.casting = casting
	local width = math.round((if full then FULL_WIDTH else COMPACT_WIDTH) * plate.scale)
	local barHeight = math.round((if full then FULL_BAR else COMPACT_BAR) * plate.scale)
	local castHeight = if full then FULL_CAST else COMPACT_CAST
	local nameTop = if full and plate.ranked then TRAITS_HEIGHT else 0
	local top = if full then nameTop + NAME_HEIGHT + GAP else 0
	plate.traitsLabel.Visible = full and plate.ranked
	plate.nameLabel.Position = UDim2.fromOffset(0, nameTop)
	plate.nameLabel.Visible = full
	plate.badge.Visible = full
	plate.hpText.Visible = full
	plate.castText.Visible = full
	plate.bar.Position = UDim2.new(0.5, 0, 0, top)
	plate.bar.Size = UDim2.fromOffset(width, barHeight)
	plate.cast.Visible = casting
	plate.cast.Position = UDim2.new(0.5, 0, 0, top + barHeight + GAP)
	plate.cast.Size = UDim2.fromOffset(width, castHeight)
	local ember = if full then FULL_EMBER else COMPACT_EMBER
	plate.ember.Size = UDim2.fromOffset(ember, ember)
	local height = top + barHeight + (if casting then GAP + castHeight else 0)
	-- Margen a los dos lados para que la ficha del nivel quepa a la izquierda
	-- y la barra quede centrada sobre el mob.
	plate.gui.Size = UDim2.fromOffset(width + (BADGE + 8) * 2, height)
end

-- Distancia desde el centro de la parte principal hasta encima del modelo.
local function topOffset(model: Model, primary: BasePart): number
	local cframe, size = model:GetBoundingBox()
	return (cframe.Position.Y + size.Y / 2) - primary.Position.Y
end

local function attachHealthBar(model: Model)
	-- Con streaming el modelo puede llegar antes que sus partes.
	while not model.PrimaryPart and model:IsDescendantOf(workspace) do
		model:GetPropertyChangedSignal("PrimaryPart"):Wait()
	end
	local primary = model.PrimaryPart
	if not primary then
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = model.Name .. "_Health"
	gui.Adornee = primary
	gui.StudsOffsetWorldSpace = Vector3.new(0, topOffset(model, primary) + 1.5, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0

	local elite = model:GetAttribute("Elite") == true
	local rank = model:GetAttribute("Rank")
	local rankDef = if typeof(rank) == "string" then MobRanks.Ranks[rank :: MobRanks.Rank] else nil
	-- Borde (y nombre) del rango o del élite; sin ninguno, el de siempre.
	local accent = if rankDef then rankDef.Color elseif elite then ELITE_OUTLINE else nil
	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, NAME_HEIGHT)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 14
	nameLabel.TextColor3 = if rankDef
		then rankDef.Color:Lerp(Color3.new(1, 1, 1), 0.3) -- aclarado: el morado se lee oscuro
		else accent or Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Text = Locale.EnemyName(model, false)
	nameLabel.Parent = gui

	-- "Raro · Veloz": el rango también en palabras, no solo en el color.
	local traitsLabel = Instance.new("TextLabel")
	traitsLabel.BackgroundTransparency = 1
	traitsLabel.Size = UDim2.new(1, 0, 0, TRAITS_HEIGHT)
	traitsLabel.Font = Enum.Font.GothamMedium
	traitsLabel.TextSize = 11
	traitsLabel.TextColor3 = Color3.new(1, 1, 1)
	traitsLabel.TextStrokeTransparency = 0.4
	traitsLabel.Parent = gui
	if rankDef then
		local words = { Locale.T(`Item.Rarity.{rank}`) }
		local traits = model:GetAttribute("Traits")
		for trait in string.gmatch(if typeof(traits) == "string" then traits else "", "[^,]+") do
			table.insert(words, Locale.T(`MobTrait.{trait}`))
		end
		traitsLabel.Text = table.concat(words, " · ")
	end

	local bar, barStroke = barFrame(gui, "Health")
	if accent then
		barStroke.Color = accent
	end
	-- Rastro claro: lo que se acaba de perder, que baja un momento después.
	local trail = barFill(bar, TRAIL_COLOR, 1)
	trail.BackgroundTransparency = 0.25
	local fill = barFill(bar, if model:GetAttribute("Neutral") == true then NEUTRAL_COLOR else HOSTILE_COLOR, 2)

	-- Escudo que absorbe (dorado, delgado, sobre la barra).
	local absorbBar = Instance.new("Frame")
	absorbBar.AnchorPoint = Vector2.new(0, 1)
	absorbBar.Position = UDim2.fromScale(0, 1)
	absorbBar.BackgroundColor3 = Color3.fromRGB(255, 215, 110)
	absorbBar.BorderSizePixel = 0
	absorbBar.Size = UDim2.fromScale(0, 0.4)
	absorbBar.ZIndex = 3
	absorbBar.Parent = bar

	local hpText = Instance.new("TextLabel")
	hpText.BackgroundTransparency = 1
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 11
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.5
	hpText.ZIndex = 4
	hpText.Parent = bar

	-- Nivel en una ficha a la izquierda de la barra, con el color de dificultad.
	local badge = Instance.new("Frame")
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(0, -4, 0.5, 0)
	badge.Size = UDim2.fromOffset(BADGE, BADGE)
	badge.BackgroundColor3 = BAR_BACK
	badge.BorderSizePixel = 0
	corner(badge, BADGE // 2)
	local badgeStroke = stroke(badge, Color3.new(1, 1, 1), 1.5)
	badge.Parent = bar
	bar.ClipsDescendants = false
	local levelLabel = Instance.new("TextLabel")
	levelLabel.BackgroundTransparency = 1
	levelLabel.Size = UDim2.fromScale(1, 1)
	levelLabel.Font = Enum.Font.GothamBlack
	levelLabel.TextSize = 11
	levelLabel.Parent = badge

	-- Brasa de "ardiendo", a la derecha de la barra.
	local ember = Instance.new("Frame")
	ember.Name = "Burning"
	ember.AnchorPoint = Vector2.new(0, 0.5)
	ember.Position = UDim2.new(1, 4, 0.5, 0)
	ember.BackgroundColor3 = Color3.new(1, 1, 1)
	ember.BorderSizePixel = 0
	ember.Visible = false
	corner(ember, BADGE)
	local emberGradient = Instance.new("UIGradient")
	emberGradient.Rotation = 90
	emberGradient.Color = ColorSequence.new(EMBER_TOP, EMBER_BOTTOM)
	emberGradient.Parent = ember
	stroke(ember, OUTLINE, 1)
	ember.Parent = bar

	local cast = barFrame(gui, "Cast")
	cast.Visible = false
	local castFill = barFill(cast, CAST_COLOR, 2)
	castFill.Size = UDim2.fromScale(0, 1)
	local castText = Instance.new("TextLabel")
	castText.BackgroundTransparency = 1
	castText.Size = UDim2.fromScale(1, 1)
	castText.Font = Enum.Font.GothamBold
	castText.TextSize = 10
	castText.TextColor3 = Color3.new(1, 1, 1)
	castText.TextStrokeTransparency = 0.3
	castText.TextTruncate = Enum.TextTruncate.AtEnd
	castText.ZIndex = 3
	castText.Parent = cast

	local shown = 1
	local trailTween: Tween? = nil
	local function refresh()
		local health = model:GetAttribute("Health")
		local maxHealth = model:GetAttribute("MaxHealth")
		if typeof(health) ~= "number" or typeof(maxHealth) ~= "number" or maxHealth <= 0 then
			return
		end
		local fraction = math.clamp(health / maxHealth, 0, 1)
		fill.Size = UDim2.fromScale(fraction, 1)
		hpText.Text = `{Locale.Number(math.ceil(health))} / {Locale.Number(maxHealth)}`
		if trailTween then
			trailTween:Cancel()
		end
		if fraction < shown then
			trailTween = TweenService:Create(
				trail,
				TweenInfo.new(TRAIL_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, TRAIL_DELAY),
				{ Size = UDim2.fromScale(fraction, 1) }
			);
			(trailTween :: Tween):Play()
		else
			trail.Size = UDim2.fromScale(fraction, 1)
		end
		shown = fraction
	end
	local function refreshAbsorb()
		local hp = model:GetAttribute("ShieldHP")
		local max = model:GetAttribute("ShieldMax")
		absorbBar.Size = UDim2.fromScale(
			if typeof(hp) == "number" and typeof(max) == "number" and max > 0 then math.clamp(hp / max, 0, 1) else 0,
			0.4
		)
	end
	local function refreshCast()
		local attackId = model:GetAttribute("CastAttack")
		local attack = if typeof(attackId) == "string" then MobData.Attacks[attackId] else nil
		if not attack then
			return
		end
		castFill.BackgroundColor3 = if attack.Kind == "Channel" then CHANNEL_COLOR else CAST_COLOR
		local key = `MobSpell.{attack.Id}`
		castText.Text = if Locale.Has(key) then Locale.T(key) else Locale.T("Cast.Interrupt")
	end
	local function refreshFury()
		barStroke.Color = if model:GetAttribute("Enraged") == true then ENRAGED_OUTLINE else accent or OUTLINE
	end
	refresh()
	refreshAbsorb()
	refreshCast()
	model:GetAttributeChangedSignal("Health"):Connect(refresh)
	model:GetAttributeChangedSignal("MaxHealth"):Connect(refresh)
	model:GetAttributeChangedSignal("ShieldHP"):Connect(refreshAbsorb)
	model:GetAttributeChangedSignal("CastAttack"):Connect(refreshCast)
	model:GetAttributeChangedSignal("Enraged"):Connect(refreshFury)
	model:GetAttributeChangedSignal("Neutral"):Connect(function()
		fill.BackgroundColor3 = if model:GetAttribute("Neutral") == true then NEUTRAL_COLOR else HOSTILE_COLOR
	end)

	local plate: Plate = {
		gui = gui,
		nameLabel = nameLabel,
		traitsLabel = traitsLabel,
		scale = if rankDef then rankDef.Scale else 1,
		ranked = rankDef ~= nil,
		badge = badge,
		badgeStroke = badgeStroke,
		levelLabel = levelLabel,
		bar = bar,
		barStroke = barStroke,
		fill = fill,
		hpText = hpText,
		cast = cast,
		castFill = castFill,
		castText = castText,
		ember = ember,
	}
	layout(plate, TargetController.Get() == model, false)
	plates[model] = plate

	gui.Parent = screenFolder
	local function remove()
		gui:Destroy()
		plates[model] = nil
	end
	model.Destroying:Connect(remove)
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			remove()
		end
	end)
end

local HEAL_COLOR = Color3.fromRGB(120, 255, 170)
local INCOMING_COLOR = Color3.fromRGB(255, 70, 60)

type NumberKind = "Hit" | "Tick" | "Heal" | "Incoming" | "Dodged" | "Absorbed"

-- `kind`: "Hit" (golpe), "Tick" (daño en el tiempo, más chico), "Heal" (verde, con +),
-- "Incoming" (daño que recibe un jugador, rojo) o "Dodged" (texto "Esquivado").
local function showNumber(model: Model, amount: number, crit: boolean, kind: NumberKind)
	local primary = model.PrimaryPart
	if not primary then
		return
	end
	local start = Vector3.new((math.random() - 0.5) * 3, topOffset(model, primary) - 0.5, 0)

	local gui = Instance.new("BillboardGui")
	gui.Adornee = primary
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(100, 40)
	gui.StudsOffsetWorldSpace = start
	gui.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = if crit then 30 elseif kind == "Tick" or kind == "Dodged" or kind == "Absorbed" then 16 else 22
	label.TextColor3 = if kind == "Heal"
		then HEAL_COLOR
		elseif kind == "Incoming" then INCOMING_COLOR
		elseif kind == "Dodged" or kind == "Absorbed" then Color3.fromRGB(140, 210, 255)
		elseif crit then Color3.fromRGB(255, 210, 60)
		elseif kind == "Tick" then Color3.fromRGB(215, 190, 255)
		else Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = if kind == "Heal"
		then `+{Locale.Number(math.floor(amount))}`
		elseif kind == "Incoming" then `-{Locale.Number(math.floor(amount))}`
		elseif kind == "Dodged" then Locale.T("Combat.Dodged")
		elseif kind == "Absorbed" then Locale.T("Combat.Absorbed")
		elseif crit then `{Locale.Number(math.floor(amount))}!`
		else Locale.Number(math.floor(amount))
	label.Parent = gui
	gui.Parent = screenFolder

	local info = TweenInfo.new(NUMBER_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = start + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(NUMBER_LIFETIME, gui.Destroy, gui)
end

local flashes: { [Model]: Highlight } = {}

local function flash(model: Model)
	local highlight = flashes[model]
	if not highlight or not highlight.Parent then
		highlight = Instance.new("Highlight")
		highlight.FillColor = Color3.new(1, 1, 1)
		highlight.OutlineTransparency = 1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
		flashes[model] = highlight
		model.Destroying:Connect(function()
			flashes[model] = nil
		end)
	end
	highlight.FillTransparency = 0.35
	TweenService:Create(highlight, TweenInfo.new(0.15), { FillTransparency = 1 }):Play()
end

function EnemyUIController:Start()
	screenFolder.Parent = playerGui

	RunService.Heartbeat:Connect(function()
		local target = TargetController.Get()
		local now = workspace:GetServerTimeNow()
		local myLevel = Progression.LevelOf(player)
		for model, plate in plates do
			local isTarget = model == target
			-- Hechizo en curso: la barra se llena hasta que sale.
			local castStart = model:GetAttribute("CastStart")
			local castEnd = model:GetAttribute("CastEnd")
			local casting = typeof(castStart) == "number" and typeof(castEnd) == "number" and castEnd > castStart
			if casting then
				local progress = (now - (castStart :: number)) / ((castEnd :: number) - (castStart :: number))
				plate.castFill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
			end
			layout(plate, isTarget, casting)
			local burningUntil = model:GetAttribute("BurningUntil")
			local burning = typeof(burningUntil) == "number" and burningUntil > now
			plate.ember.Visible = burning
			if burning then
				plate.ember.BackgroundTransparency = 0.25 + 0.25 * math.sin(now * EMBER_PULSE)
			end
			local health = model:GetAttribute("Health")
			local maxHealth = model:GetAttribute("MaxHealth")
			local hurt = typeof(health) == "number" and typeof(maxHealth) == "number" and health < maxHealth
			plate.gui.Enabled = isTarget or plate.ranked or hurt or casting or model:GetAttribute("InCombat") == true
			local level = model:GetAttribute("Level")
			if plate.gui.Enabled and isTarget and typeof(level) == "number" then
				local color = DIFFICULTY_COLORS[Progression.Difficulty(level, myLevel)]
				plate.levelLabel.Text = tostring(level)
				plate.levelLabel.TextColor3 = color
				plate.badgeStroke.Color = color
			end
		end
	end)

	local function onEnemy(instance: Instance)
		if instance:IsA("Model") then
			task.spawn(attachHealthBar, instance)
		end
	end
	CollectionService:GetInstanceAddedSignal("Enemy"):Connect(onEnemy)
	for _, instance in CollectionService:GetTagged("Enemy") do
		onEnemy(instance)
	end

	Remotes.Event("CombatFeedback").OnClientEvent:Connect(function(batch: unknown)
		if typeof(batch) ~= "table" then
			return
		end
		for _, entry in batch :: { any } do
			local target = entry.Target
			if typeof(target) == "Instance" and target:IsA("Model") and typeof(entry.Amount) == "number" then
				if entry.Heal then
					showNumber(target, entry.Amount, false, "Heal")
				elseif entry.Dodged then
					showNumber(target, 0, false, "Dodged")
				elseif entry.Absorbed then
					showNumber(target, 0, false, "Absorbed")
				elseif entry.Incoming then
					showNumber(target, entry.Amount, false, "Incoming")
				else
					showNumber(target, entry.Amount, entry.Crit == true, if entry.Tick then "Tick" else "Hit")
					flash(target)
				end
			end
		end
	end)
end

return EnemyUIController
