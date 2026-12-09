--!strict
-- Lo que se ve y se oye de los mobs y jefes (remoto MobCue): un "!" al detectar,
-- la zona roja en el suelo mientras avisan un ataque (se llena hasta que pega),
-- el gesto del cuerpo, el aviso de escudos, curaciones e invocaciones (sin rojo:
-- no hacen daño), el ataque al soltarlo, el rugido al cambiar de fase y el
-- cuerpo que cae y se desvanece al morir. También la barra del jefe.
-- Todo es visual: dónde y cuándo pega lo decide el servidor (MobService).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local MobMotions = require(ReplicatedStorage.Shared.Data.MobMotions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
local Effects = require(script.Parent.Parent.Feedback.Effects)
local Locale = require(ReplicatedStorage.Shared.Locale)
local FeedbackController = require(script.Parent.FeedbackController)
local MobGaitController = require(script.Parent.MobGaitController)
local TargetFrameController = require(script.Parent.TargetFrameController)

local TELEGRAPH_COLOR = Color3.fromRGB(255, 45, 35)
-- Furia (pasiva): cartel y brillo rojo.
local ENRAGE_COLOR = Color3.fromRGB(255, 80, 50)
local BOSS_BAR_DISTANCE = 90
-- Se desvanece después de caer: empieza a los DEATH_FADE_DELAY s y termina
-- antes de que el servidor borre el cuerpo (DEATH_LINGER, 1,2 s).
local DEATH_FADE_DELAY = 0.5
local DEATH_FADE = 0.6

local player = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "MobTelegraphs"

local SAFE_COLOR = Color3.fromRGB(90, 220, 200)
-- Avisos de lo que no hace daño: escudo dorado, curación verde, llamada morada.
local SUPPORT_COLORS: { [string]: Color3 } = {
	Shield = Color3.fromRGB(255, 205, 70),
	Channel = Color3.fromRGB(90, 230, 120),
	Summon = Color3.fromRGB(165, 100, 230),
}

local MobFeedbackController = {}

local function flatPart(shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = TELEGRAPH_COLOR
	part.Shape = shape or Enum.PartType.Block
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function linear(instance: Instance, time: number, goal: { [string]: any })
	TweenService:Create(instance, TweenInfo.new(time, Enum.EasingStyle.Linear), goal):Play()
end

local function finish(parts: { Part }, duration: number)
	task.delay(duration, function()
		for _, part in parts do
			TweenService:Create(part, TweenInfo.new(0.15), { Transparency = 1 }):Play()
			Debris:AddItem(part, 0.2)
		end
	end)
end

-- Rectángulo en el suelo desde `origin` hacia `direction`; el relleno avanza
-- desde el mob hasta la punta durante el aviso.
local function rectTelegraph(origin: Vector3, direction: Vector3, length: number, width: number, duration: number)
	if length <= 0 then
		return
	end
	local ground = Effects.Ground(origin)
	local base = CFrame.lookAt(ground, ground + direction)

	local outline = flatPart()
	outline.Size = Vector3.new(width, 0.06, length)
	outline.CFrame = base * CFrame.new(0, 0.12, -length / 2)
	outline.Transparency = 0.7
	outline.Parent = folder

	local fill = flatPart()
	fill.Size = Vector3.new(width, 0.08, 0.05)
	fill.CFrame = base * CFrame.new(0, 0.14, 0)
	fill.Transparency = 0.45
	fill.Parent = folder
	linear(
		fill,
		duration,
		{ Size = Vector3.new(width, 0.08, length), CFrame = base * CFrame.new(0, 0.14, -length / 2) }
	)

	finish({ outline, fill }, duration)
end

-- Círculo en el suelo; el relleno crece desde el centro durante el aviso.
local function circleTelegraph(center: Vector3, radius: number, duration: number, color: Color3?)
	local ground = Effects.Ground(center)
	local flat = CFrame.new(ground) * CFrame.Angles(0, 0, math.rad(90))

	local outline = flatPart(Enum.PartType.Cylinder)
	outline.Size = Vector3.new(0.06, radius * 2, radius * 2)
	outline.CFrame = flat + Vector3.new(0, if color then 0.17 else 0.12, 0)
	outline.Transparency = 0.7
	if color then
		outline.Color = color
	end
	outline.Parent = folder

	local fill = flatPart(Enum.PartType.Cylinder)
	fill.Size = Vector3.new(0.08, 0.2, 0.2)
	fill.CFrame = flat + Vector3.new(0, if color then 0.19 else 0.14, 0)
	fill.Transparency = 0.45
	if color then
		fill.Color = color
	end
	fill.Parent = folder
	linear(fill, duration, { Size = Vector3.new(0.08, radius * 2, radius * 2) })

	finish({ outline, fill }, duration)
end

-- Zonas con forma (jefes en difícil, Shared/Shapes) ----------------------------
-- Se arman con triángulos (dos cuñas cada uno) para que el anillo y el cono
-- sean exactos y parejos. Mientras avisan se encienden poco a poco y una línea
-- marca el tiempo; al caer destellan y la cámara tiembla (FeedbackController).

local SHAPE_SEGMENTS = 48
local SHAPE_THICKNESS = 0.06
-- Transparencia del relleno al empezar y al terminar el aviso.
local SHAPE_START = 0.85
local SHAPE_END = 0.4
-- La línea del tiempo, más clara que la zona.
local SWEEP_COLOR = Color3.fromRGB(255, 210, 120)
-- A esta distancia o menos del centro de la zona, el golpe sacude la cámara.
local QUAKE_DISTANCE = 70

local function wedge(color: Color3): WedgePart
	local part = Instance.new("WedgePart")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = SHAPE_START
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

-- Triángulo a, b, c (ya en el suelo) con dos cuñas.
local function triangle(a: Vector3, b: Vector3, c: Vector3, color: Color3, parts: { BasePart })
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 1e-4 or bc.Magnitude < 1e-4 then
		return
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local first = wedge(color)
	first.Size = Vector3.new(SHAPE_THICKNESS, height, math.abs(ab:Dot(back)))
	first.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
	local second = wedge(color)
	second.Size = Vector3.new(SHAPE_THICKNESS, height, math.abs(ac:Dot(back)))
	second.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	table.insert(parts, first)
	table.insert(parts, second)
end

-- Punto del suelo a `radius` de `center` en el ángulo `angle` (desde +Z).
local function around(center: Vector3, radius: number, angle: number): Vector3
	return center + Vector3.new(math.sin(angle), 0, math.cos(angle)) * radius
end

-- Anillo (o disco, con `hole` 0) entre dos ángulos.
local function annulus(
	center: Vector3,
	hole: number,
	radius: number,
	from: number,
	to: number,
	color: Color3,
	parts: { BasePart }
)
	local steps = math.max(4, math.ceil(SHAPE_SEGMENTS * (to - from) / (2 * math.pi)))
	for index = 0, steps - 1 do
		local a1 = from + (to - from) * index / steps
		local a2 = from + (to - from) * (index + 1) / steps
		local outer1, outer2 = around(center, radius, a1), around(center, radius, a2)
		if hole > 0.05 then
			local inner1, inner2 = around(center, hole, a1), around(center, hole, a2)
			triangle(inner1, outer1, outer2, color, parts)
			triangle(inner1, outer2, inner2, color, parts)
		else
			triangle(center, outer1, outer2, color, parts)
		end
	end
end

-- Corre `step(alpha)` cada cuadro durante `duration` segundos.
local function animate(duration: number, step: (number) -> ())
	local start = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local alpha = math.min(1, (os.clock() - start) / duration)
		step(alpha)
		if alpha >= 1 then
			connection:Disconnect()
		end
	end)
end

-- Se enciende durante el aviso y destella al caer.
local function brighten(parts: { BasePart }, duration: number)
	for _, part in parts do
		linear(part, duration, { Transparency = SHAPE_END })
	end
	task.delay(duration, function()
		for _, part in parts do
			part.Transparency = 0.1
			TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
			Debris:AddItem(part, 0.4)
		end
	end)
end

-- Círculo de bloques finos que se va moviendo de un radio a otro (el tiempo
-- que queda: en el anillo se cierra hacia el hueco seguro).
local function sweepCircle(center: Vector3, from: number, to: number, duration: number)
	local count = 32
	local blocks: { Part } = {}
	for _ = 1, count do
		local part = flatPart()
		part.Color = SWEEP_COLOR
		part.Transparency = 0.25
		part.Parent = folder
		table.insert(blocks, part)
	end
	animate(duration, function(alpha)
		local radius = from + (to - from) * alpha
		local chord = 2 * math.pi * radius / count + 0.1
		for index, part in blocks do
			local angle = (index - 0.5) / count * 2 * math.pi
			local spot = around(center, radius, angle) + Vector3.new(0, 0.2, 0)
			part.Size = Vector3.new(chord, 0.1, 0.5)
			part.CFrame = CFrame.lookAt(spot, center + Vector3.new(0, 0.2, 0))
		end
		if alpha >= 1 then
			for _, part in blocks do
				part:Destroy()
			end
		end
	end)
end

-- Anillo con centro seguro (y el suelo que se achica: uno por golpe, cada vez
-- con menos hueco). El hueco va en turquesa.
local function ringTelegraph(center: Vector3, hole: number, radius: number, duration: number)
	local ground = Effects.Ground(center) + Vector3.new(0, 0.12, 0)
	local parts: { BasePart } = {}
	annulus(ground, hole, radius, 0, 2 * math.pi, TELEGRAPH_COLOR, parts)
	-- Borde del hueco seguro, bien marcado.
	local edge: { BasePart } = {}
	annulus(ground + Vector3.new(0, 0.03, 0), math.max(0, hole - 0.6), hole, 0, 2 * math.pi, SAFE_COLOR, edge)
	brighten(parts, duration)
	for _, part in edge do
		part.Transparency = 0.2
	end
	finish(edge :: any, duration)
	sweepCircle(ground, radius, hole, duration)
end

-- Cono desde el jefe; una aguja barre de un borde al otro mientras avisa.
local function coneTelegraph(origin: Vector3, direction: Vector3, length: number, angle: number, duration: number)
	local ground = Effects.Ground(origin) + Vector3.new(0, 0.12, 0)
	local facing = math.atan2(direction.X, direction.Z)
	local half = math.rad(angle) / 2
	local parts: { BasePart } = {}
	annulus(ground, 0, length, facing - half, facing + half, TELEGRAPH_COLOR, parts)
	brighten(parts, duration)
	local needle = flatPart()
	needle.Color = SWEEP_COLOR
	needle.Transparency = 0.2
	needle.Size = Vector3.new(0.5, 0.1, length)
	needle.Parent = folder
	animate(duration, function(alpha)
		local spot = around(ground, length / 2, facing - half + 2 * half * alpha) + Vector3.new(0, 0.08, 0)
		needle.CFrame = CFrame.lookAt(spot, ground + Vector3.new(0, 0.08, 0))
		if alpha >= 1 then
			needle:Destroy()
		end
	end)
end

-- Franjas con pasillos: cada una se llena desde el centro hacia las puntas.
local function stripesTelegraph(data: { [string]: any }, duration: number)
	local stripes = data :: any
	local direction: Vector3 = stripes.Direction
	local side = Shapes.Side(direction)
	local origin: Vector3 = stripes.Origin
	local parts: { BasePart } = {}
	for _, offset in Shapes.StripeCenters(stripes) do
		local middle = origin + side * offset
		local ground = Effects.Ground(middle) + Vector3.new(0, 0.12, 0)
		local base = CFrame.lookAt(ground, ground + direction)
		local band = flatPart()
		band.Size = Vector3.new(stripes.Width, SHAPE_THICKNESS, stripes.Length)
		band.CFrame = base
		band.Transparency = SHAPE_START
		band.Parent = folder
		table.insert(parts, band)
		-- Bordes claros: los pasillos se ven sin pensar.
		for _, edge in { -1, 1 } do
			local line = flatPart()
			line.Size = Vector3.new(0.35, 0.08, stripes.Length)
			line.CFrame = base * CFrame.new(edge * stripes.Width / 2, 0.02, 0)
			line.Color = SWEEP_COLOR
			line.Transparency = 0.3
			line.Parent = folder
			table.insert(parts, line)
		end
		local fill = flatPart()
		fill.Size = Vector3.new(stripes.Width, 0.08, 0.05)
		fill.CFrame = base * CFrame.new(0, 0.03, 0)
		fill.Transparency = 0.5
		fill.Parent = folder
		linear(fill, duration, { Size = Vector3.new(stripes.Width, 0.08, stripes.Length) })
		table.insert(parts, fill)
	end
	brighten(parts, duration)
end

-- Al caer una zona con forma: la cámara tiembla si el golpe es cerca.
local function quake(center: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and (root.Position - center).Magnitude <= QUAKE_DISTANCE then
		FeedbackController.Shake("Quake")
	end
end

-- El mob brilla mientras avisa (rojo si el ataque hace daño).
local function windUpGlow(mob: Model, duration: number, color: Color3)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.OutlineColor = color
	highlight.FillTransparency = 0.8
	highlight.OutlineTransparency = 0.3
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = mob
	linear(highlight, duration, { FillTransparency = 0.45 })
	task.delay(duration, function()
		TweenService:Create(highlight, TweenInfo.new(0.15), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		Debris:AddItem(highlight, 0.2)
	end)
end

local function exclaim(mob: Model)
	local root = mob.PrimaryPart
	if not root then
		return
	end
	local _, size = mob:GetBoundingBox()
	local gui = Instance.new("BillboardGui")
	gui.Adornee = root
	gui.Size = UDim2.fromOffset(40, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 3.5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 32
	label.TextColor3 = Color3.fromRGB(255, 210, 60)
	label.TextStrokeTransparency = 0.2
	label.Text = "!"
	label.Parent = gui
	gui.Parent = folder
	TweenService:Create(label, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(gui, 1.05)
end

local function overhead(mob: Model, text: string, color: Color3): BillboardGui?
	local root = mob.PrimaryPart
	if not root then
		return nil
	end
	-- A media altura del cuerpo: arriba están el nombre y la barra del jefe.
	local gui = Instance.new("BillboardGui")
	gui.Adornee = root
	gui.Size = UDim2.fromOffset(150, 30)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = BOSS_BAR_DISTANCE
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 20)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 16
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = folder
	return gui
end

-- Hechizo con barra: el gesto de lanzar mientras dura (la barra la dibuja la
-- placa de vida, EnemyUIController, con los atributos Cast* del mob).
local function onCast(mob: Model, data: { [string]: any })
	local attack = MobData.Attacks[data.Attack]
	local duration = data.Duration
	if not attack or typeof(duration) ~= "number" then
		return
	end
	-- Un solo gesto para la barra y el aviso: el golpe cae cuando pega el servidor.
	MobGaitController.Play(mob, MobMotions.ForAttack(attack.Id, attack.Kind), duration + attack.WindUp, attack.Pose)
end

-- Cartel corto sobre el mob (¡Enfurecido!, ¡Huye!).
local function showNotice(mob: Model, text: string, color: Color3)
	local gui = overhead(mob, text, color)
	if gui then
		Debris:AddItem(gui, 1.4)
	end
end

local function onInterrupted(mob: Model, fizzle: boolean)
	MobGaitController.Stop(mob)
	if fizzle then
		-- Se fue de su alcance: sin cartel.
		return
	end
	local gui = overhead(mob, Locale.T("Cast.Interrupted"), Color3.new(1, 1, 1))
	if gui then
		Debris:AddItem(gui, 1.2)
	end
end

-- Señal propia del mob (detectar, morir) según su ficha en Data/Mobs.
local function playOwn(mob: Model, field: "AggroCue" | "DeathCue")
	local id = mob:GetAttribute("MobId")
	local def = if typeof(id) == "string" then MobData.Mobs[id] else nil
	local cueId = def and def[field]
	local root = mob.PrimaryPart
	if not cueId or not root then
		return
	end
	if field == "DeathCue" then
		-- En un punto fijo: el cuerpo desaparece antes de que termine el sonido.
		FeedbackController.PlayAt(root.Position, cueId)
	else
		FeedbackController.PlayFrom(mob, cueId, CFrame.new(root.Position))
	end
end

local function fadeOut(mob: Model)
	local root = mob.PrimaryPart
	MobGaitController.Play(mob, "Death")
	playOwn(mob, "DeathCue")
	for _, part in mob:GetDescendants() do
		if part:IsA("BasePart") and part ~= root then
			TweenService:Create(
				part,
				TweenInfo.new(DEATH_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, DEATH_FADE_DELAY),
				{ Transparency = 1 }
			):Play()
		end
	end
end

-- Banner al centro de la pantalla (cambio de fase del jefe).
local banner: TextLabel

local function showBanner(text: string)
	banner.Text = text
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.3
	banner.Visible = true
	TweenService:Create(banner, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.6), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
end

local function onWarn(mob: Model, data: { [string]: any })
	local attack = MobData.Attacks[data.Attack]
	if not attack then
		return
	end
	local windUp: number = data.WindUp
	local kind = attack.Kind
	if kind == "Melee" or attack.Homing then
		-- Van al objetivo: sin zona ni brillo, solo el gesto (el de lanzar ya
		-- salió con la barra).
		if attack.Cast then
			return
		end
		MobGaitController.Play(mob, MobMotions.ForAttack(attack.Id, kind), windUp, attack.Pose)
		return
	end
	if kind == "Swing" or kind == "Bolt" or kind == "Charge" then
		rectTelegraph(data.Origin, data.Direction, data.Length, attack.Width :: number, windUp)
	elseif kind == "Slam" and data.Hole then
		ringTelegraph(data.Origin, data.Hole, data.Radius, windUp)
	elseif kind == "Cone" then
		coneTelegraph(data.Origin, data.Direction, data.Length, data.Angle, windUp)
	elseif kind == "Stripes" then
		stripesTelegraph(data, windUp)
	elseif kind == "Slam" then
		circleTelegraph(data.Origin, data.Radius, windUp)
		-- Círculos seguros encima del rojo, en turquesa.
		local safe = data.Safe :: { Vector3 }?
		if safe and attack.Safe then
			for _, position in safe do
				circleTelegraph(position, attack.Safe.Radius, windUp, SAFE_COLOR)
			end
		end
	elseif kind == "Barrage" then
		for _, position in data.Positions :: { Vector3 } do
			circleTelegraph(position, data.Radius, windUp)
		end
	elseif kind == "Wall" then
		-- Dos bandas con el hueco entre ellas.
		local center: Vector3 = data.Center
		local along: Vector3 = data.Along
		local half: number = data.Span / 2
		local gapFrom: number = data.GapOffset - data.Gap / 2
		local gapTo: number = data.GapOffset + data.Gap / 2
		local normal: Vector3 = data.Direction
		rectTelegraph(center + along * -half, along, gapFrom + half, data.Width, windUp)
		rectTelegraph(center + along * gapTo, along, half - gapTo, data.Width, windUp)
		-- Hueco seguro en turquesa: una guía corta.
		circleTelegraph(center + along * data.GapOffset + normal * 0, math.min(data.Gap / 2, 3), windUp, SAFE_COLOR)
	elseif kind == "Mark" then
		for _, character in data.Marked :: { Model } do
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				circleTelegraph(root.Position, data.Radius, windUp)
			end
		end
	end
	local support = SUPPORT_COLORS[kind]
	if support then
		-- Aro en el suelo: dónde va a salir la ayuda (no es zona de daño).
		circleTelegraph(data.Origin, 4, windUp, support)
	end
	windUpGlow(mob, windUp, support or TELEGRAPH_COLOR)
	-- Tras una barra el gesto ya viene corriendo (onCast).
	if not attack.Cast then
		MobGaitController.Play(mob, MobMotions.ForAttack(attack.Id, kind), windUp, attack.Pose)
	end
	if attack.WarnCue then
		FeedbackController.PlayFrom(mob, attack.WarnCue, CFrame.lookAt(data.Origin, data.Origin + data.Direction))
	end
end

local function onRelease(mob: Model, data: { [string]: any })
	local attack = MobData.Attacks[data.Attack]
	if not attack or not attack.Cue or not data.Origin then
		return
	end
	if attack.Kind == "Barrage" then
		for _, position in data.Positions :: { Vector3 } do
			FeedbackController.PlayAt(position, attack.Cue)
		end
		return
	end
	if attack.Kind == "Cone" or attack.Kind == "Stripes" or data.Hole then
		quake(data.Origin)
	end
	local origin = CFrame.lookAt(data.Origin, data.Origin + data.Direction)
	if attack.Homing then
		-- La espina sigue al jugador hasta pegarle.
		local target = data.Target
		if typeof(target) == "Instance" and target:IsA("Model") then
			FeedbackController.PlayFrom(mob, attack.Cue, origin, nil, target, attack.Speed)
		end
		return
	end
	FeedbackController.PlayFrom(mob, attack.Cue, origin, if attack.Kind == "Bolt" then data.Length else nil)
end

-- Cambio de fase: la señal de la fase (por defecto el rugido) y, si es un
-- jefe, el aviso de que se enfurece (el élite solo aúlla).
local function onPhase(mob: Model, data: { [string]: any })
	MobGaitController.Play(mob, "Roar", 0.5)
	local root = mob.PrimaryPart
	if root then
		local cueId = if typeof(data.Cue) == "string" then data.Cue else "OgreRoar"
		FeedbackController.PlayFrom(mob, cueId, CFrame.new(root.Position))
	end
	if mob:GetAttribute("Boss") == true then
		showBanner(Locale.T("Boss.Enraged", { name = Locale.EnemyName(mob, false) }))
	end
end

-- Barra del jefe: aparece mientras un jefe (o un élite) cercano está en pelea.
local function bossBar(gui: ScreenGui)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, TargetFrameController.Bottom + 28) -- debajo del marco del objetivo y del buscador
	frame.Size = UDim2.fromOffset(420, 40)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = gui

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 18)
	nameLabel.Font = Enum.Font.GothamBlack
	nameLabel.TextSize = 16
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Parent = frame

	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 20)
	back.Size = UDim2.new(1, 0, 0, 16)
	back.BackgroundColor3 = Color3.fromRGB(25, 20, 20)
	back.BorderSizePixel = 0
	back.Parent = frame

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(190, 40, 35)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = back

	local hpText = Instance.new("TextLabel")
	hpText.BackgroundTransparency = 1
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 12
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.ZIndex = 2
	hpText.Parent = back

	task.spawn(function()
		while true do
			task.wait(0.1)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local shown: Model? = nil
			if root and root:IsA("BasePart") then
				for _, enemy in CollectionService:GetTagged("Enemy") do
					if
						enemy:IsA("Model")
						and (enemy:GetAttribute("Boss") == true or enemy:GetAttribute("Elite") == true)
						and enemy:GetAttribute("InCombat") == true
						and enemy.PrimaryPart
						and (enemy.PrimaryPart.Position - root.Position).Magnitude <= BOSS_BAR_DISTANCE
					then
						shown = enemy
						break
					end
				end
			end
			frame.Visible = shown ~= nil
			if shown then
				local health = shown:GetAttribute("Health")
				local maxHealth = shown:GetAttribute("MaxHealth")
				nameLabel.Text = Locale.EnemyName(shown)
				if typeof(health) == "number" and typeof(maxHealth) == "number" and maxHealth > 0 then
					fill.Size = UDim2.fromScale(math.clamp(health / maxHealth, 0, 1), 1)
					hpText.Text = `{Locale.Number(math.ceil(health))} / {Locale.Number(maxHealth)}`
				end
			end
		end
	end)
end

function MobFeedbackController:Start()
	folder.Parent = workspace

	local gui = Instance.new("ScreenGui")
	gui.Name = "MobUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.3)
	banner.Size = UDim2.fromOffset(600, 50)
	banner.BackgroundTransparency = 1
	banner.Font = Enum.Font.GothamBlack
	banner.TextSize = 34
	banner.TextColor3 = Color3.fromRGB(255, 120, 80)
	banner.Visible = false
	banner.Parent = gui

	bossBar(gui)

	Remotes.Event("MobCue").OnClientEvent:Connect(function(mob: unknown, event: unknown, data: unknown)
		if typeof(mob) ~= "Instance" or not mob:IsA("Model") or typeof(event) ~= "string" then
			return
		end
		local payload = if typeof(data) == "table" then data :: { [string]: any } else {}
		if event == "Aggro" then
			exclaim(mob)
			MobGaitController.Play(mob, "Alert")
			playOwn(mob, "AggroCue")
		elseif event == "Warn" then
			onWarn(mob, payload)
		elseif event == "Release" then
			onRelease(mob, payload)
		elseif event == "Phase" then
			onPhase(mob, payload)
		elseif event == "ShieldBroken" then
			local root = mob.PrimaryPart
			if root and typeof(payload.Cue) == "string" then
				FeedbackController.PlayFrom(mob, payload.Cue, CFrame.new(root.Position))
			end
		elseif event == "Cast" then
			onCast(mob, payload)
		elseif event == "Interrupted" then
			onInterrupted(mob, payload.Fizzle == true)
		elseif event == "Enrage" then
			showNotice(mob, Locale.T("Mob.Enraged"), ENRAGE_COLOR)
			windUpGlow(mob, 0.6, ENRAGE_COLOR)
		elseif event == "Flee" then
			showNotice(mob, Locale.T("Mob.Flees"), Color3.new(1, 1, 1))
		elseif event == "Death" then
			fadeOut(mob)
		end
	end)

	-- Golpe recibido: el mob se echa atrás (sin cortar un ataque en curso).
	Remotes.Event("CombatFeedback").OnClientEvent:Connect(function(batch: unknown)
		if typeof(batch) ~= "table" then
			return
		end
		for _, entry in batch :: { any } do
			local target = entry.Target
			if
				typeof(target) == "Instance"
				and target:IsA("Model")
				and CollectionService:HasTag(target, "Enemy")
				and not (entry.Heal or entry.Dodged or entry.Absorbed or entry.Tick)
			then
				MobGaitController.Play(target, "Hurt")
			end
		end
	end)
end

return MobFeedbackController
