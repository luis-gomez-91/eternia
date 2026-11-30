--!strict
-- Efectos visuales provisorios hechos con piezas simples (sin texturas ni assets).
-- Son solo del cliente: cada cliente dibuja los suyos y los de los demás.
-- Cada tipo de Data/Feedback (EffectKind) tiene aquí su constructor. En modo de
-- gráficos bajos (Feedback/Quality) llevan menos piezas, sin luces ni estelas.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Feedback = require(ReplicatedStorage.Shared.Data.Feedback)
local Quality = require(script.Parent.Quality)

-- Contexto de una señal: quién la hace, dónde y contra quién.
export type Context = {
	character: Model?, -- el que la hace (o el objetivo, en efectos AtTarget)
	origin: CFrame, -- centro del personaje mirando al frente (sin inclinación)
	caster: Model?, -- el que la hace, siempre (para los rayos)
	target: Model?, -- enemigo al que apunta, si hay
	others: boolean?, -- es de otro jugador (en gráficos bajos se dibuja menos)
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Targeting = require(ReplicatedStorage.Shared.Targeting)

local SLASH_SEGMENTS = 12
local SLASH_SWEEP_TIME = 0.08 -- lo que tarda el arco en dibujarse
local SLASH_FADE_TIME = 0.22
local RING_SEGMENTS = 24
local RAIN_INTERVAL = 0.035

local folder = Instance.new("Folder")
folder.Name = "CombatEffects"
folder.Parent = workspace

local Effects = {}

local function newPart(color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function fade(instance: Instance, time: number, goal: { [string]: any })
	TweenService:Create(instance, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- Arco de tajo: cinta de segmentos que aparece en orden y se desvanece.
local function slash(def: Feedback.EffectDef, ctx: Context)
	local radius = def.Size or 6
	local span = math.rad(def.Span or 140)
	local sweep = def.Sweep or 1
	local center = ctx.origin * CFrame.new(0, def.Height or 0.3, 0) * CFrame.Angles(0, 0, math.rad(def.Roll or 0))

	local segments = Quality.Pieces(SLASH_SEGMENTS)
	local step = span / segments
	local chord = 2 * radius * math.sin(step / 2) * 1.15 -- un poco más largo para que no queden huecos
	for i = 0, segments - 1 do
		-- Ángulo 0 al frente y positivo a la derecha; con sweep 1 empieza a la derecha.
		-- Con Roll 90 la derecha queda arriba: el arco baja.
		local angle = sweep * (span / 2 - (i + 0.5) * step)
		local position = Vector3.new(math.sin(angle) * radius, 0, -math.cos(angle) * radius)
		local tangent = Vector3.new(math.cos(angle), 0, math.sin(angle)) * -sweep
		-- Más ancho en el centro del recorrido y fino en las puntas.
		local progress = (i + 0.5) / segments
		local width = 0.25 + 0.9 * math.sin(progress * math.pi)

		local part = newPart(def.Color)
		part.Size = Vector3.new(width, 0.08, chord)
		part.CFrame = center * CFrame.lookAt(position, position + tangent)
		part.Transparency = 1
		part.Parent = folder

		task.delay(progress * SLASH_SWEEP_TIME, function()
			part.Transparency = 0.15
			fade(part, SLASH_FADE_TIME, { Transparency = 1, Size = Vector3.new(width * 0.3, 0.05, chord) })
		end)
		Debris:AddItem(part, SLASH_SWEEP_TIME + SLASH_FADE_TIME + 0.05)
	end
end

-- Onda en el suelo: anillo de segmentos que se abre y se desvanece.
local function ring(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 0.4
	local radius = (def.Size or 10) / 2
	local startRadius = 1
	local center = ctx.origin * CFrame.new(0, def.Height or (if def.Ground then 0.15 else -2.8), 0)
	local segments = Quality.Pieces(RING_SEGMENTS)
	local step = 2 * math.pi / segments
	local function chordAt(r: number): number
		return 2 * r * math.sin(step / 2) * 1.1
	end
	for i = 0, segments - 1 do
		local angle = i * step
		local direction = Vector3.new(math.sin(angle), 0, -math.cos(angle))
		local tangent = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local part = newPart(def.Color)
		part.Size = Vector3.new(0.9, 0.12, chordAt(startRadius))
		part.CFrame = center * CFrame.lookAt(direction * startRadius, direction * startRadius + tangent)
		part.Transparency = 0.1
		part.Parent = folder
		fade(part, duration, {
			CFrame = center * CFrame.lookAt(direction * radius, direction * radius + tangent),
			Size = Vector3.new(0.3, 0.05, chordAt(radius)),
			Transparency = 1,
		})
		Debris:AddItem(part, duration + 0.05)
	end
end

-- Estela que sigue al personaje mientras dura.
local function trail(def: Feedback.EffectDef, ctx: Context)
	if Quality.IsLow() and not Quality.Low.Trails then
		return
	end
	local character = ctx.character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local duration = def.Duration or 0.3
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 1.4, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -1.6, 0)
	bottom.Parent = root

	local effect = Instance.new("Trail")
	effect.Attachment0 = top
	effect.Attachment1 = bottom
	effect.Color = ColorSequence.new(def.Color)
	effect.LightEmission = 1
	effect.Lifetime = 0.25
	effect.Transparency = NumberSequence.new(0.35, 1)
	effect.WidthScale = NumberSequence.new(1, 0.2)
	effect.Parent = root

	task.delay(duration, function()
		effect.Enabled = false
	end)
	for _, instance in { effect, top, bottom } :: { Instance } do
		Debris:AddItem(instance, duration + effect.Lifetime + 0.05)
	end
end

-- Brillo sobre el personaje mientras dura un efecto (p. ej. el Grito de batalla).
local auras: { [Model]: Highlight } = {}

local function aura(def: Feedback.EffectDef, ctx: Context)
	local character = ctx.character
	if not character then
		return
	end
	local previous = auras[character]
	if previous then
		previous:Destroy()
	end
	local duration = def.Duration or 1
	local highlight = Instance.new("Highlight")
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = def.Color
	highlight.OutlineColor = def.Color
	highlight.FillTransparency = 0.5
	highlight.OutlineTransparency = 0.1
	highlight.Parent = character
	auras[character] = highlight

	-- Destello fuerte al empezar; después queda un brillo suave.
	fade(highlight, 0.4, { FillTransparency = 0.88, OutlineTransparency = 0.45 })
	task.delay(math.max(duration - 0.3, 0), function()
		if auras[character] == highlight then
			fade(highlight, 0.3, { FillTransparency = 1, OutlineTransparency = 1 })
		end
	end)
	task.delay(duration, function()
		if auras[character] == highlight then
			auras[character] = nil
		end
		highlight:Destroy()
	end)
end

-- Apaga el brillo del personaje antes de tiempo (carga cancelada).
function Effects.ClearAura(character: Model)
	local highlight = auras[character]
	if highlight then
		auras[character] = nil
		highlight:Destroy()
	end
end

-- Chispa de impacto: destello y esquirlas que salen en todas direcciones.
local function spark(def: Feedback.EffectDef, ctx: Context)
	local scale = def.Size or 1
	local position = ctx.origin.Position

	local flash = newPart(def.Color)
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one * 0.6 * scale
	flash.CFrame = CFrame.new(position)
	flash.Transparency = 0.1
	flash.Parent = folder
	fade(flash, 0.12, { Size = Vector3.one * 2.6 * scale, Transparency = 1 })
	Debris:AddItem(flash, 0.15)

	for _ = 1, Quality.Pieces(math.round(5 * scale)) do
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		if direction.Magnitude < 1e-3 then
			direction = Vector3.yAxis
		end
		direction = direction.Unit
		local shard = newPart(def.Color)
		shard.Size = Vector3.new(0.12, 0.12, 0.7) * scale
		shard.CFrame = CFrame.lookAt(position, position + direction)
		shard.Parent = folder
		local travel = (1.8 + math.random() * 1.4) * scale
		fade(shard, 0.2, {
			CFrame = shard.CFrame + direction * travel,
			Size = Vector3.new(0.02, 0.02, 0.1),
			Transparency = 1,
		})
		Debris:AddItem(shard, 0.25)
	end
end

-- Punto del suelo bajo `position` (sin contar personajes, enemigos ni efectos).
function Effects.Ground(position: Vector3): Vector3
	local exclude: { Instance } = { folder }
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(exclude, enemies)
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(exclude, other.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else position - Vector3.new(0, 3, 0)
end

-- Posición de una parte del personaje (la mano que lanza), o delante del pecho.
function Effects.PartPosition(character: Model?, partName: string?): Vector3?
	if not character then
		return nil
	end
	local part = partName and character:FindFirstChild(partName)
	if part and part:IsA("BasePart") then
		return part.Position
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return (root.CFrame * CFrame.new(0, 0.5, -1.5)).Position
	end
	return nil
end

-- Columna de luz que baja del cielo al punto y se adelgaza.
local function column(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 0.5
	local height = def.Size or 14
	local base = ctx.origin.Position
	local function piece(width: number, transparency: number, color: Color3): Part
		local part = newPart(color)
		part.Shape = Enum.PartType.Cylinder
		-- El eje del cilindro es X: se gira para que quede vertical.
		part.CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		part.Size = Vector3.new(height, width, width)
		part.Transparency = transparency
		part.Parent = folder
		fade(part, duration, { Size = Vector3.new(height, width * 0.15, width * 0.15), Transparency = 1 })
		Debris:AddItem(part, duration + 0.05)
		return part
	end
	if not Quality.IsLow() then
		piece(3.2, 0.45, def.Color) -- halo exterior
	end
	piece(1.2, 0.05, Color3.new(1, 1, 1):Lerp(def.Color, 0.3))
end

-- Esfera que se expande y se desvanece (explosiones, novas, parpadeo).
local function burst(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 0.35
	local size = def.Size or 6
	local center = ctx.origin.Position + Vector3.new(0, def.Height or 0, 0)
	local low = Quality.IsLow()
	for i, settings in { { 0.15, 1 }, { 0.6, 1.25 } } do
		if low and i == 2 then
			break -- la segunda esfera es adorno
		end
		local part = newPart(if i == 1 then def.Color else Color3.new(1, 1, 1):Lerp(def.Color, 0.5))
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * math.min(1.2, size * 0.2)
		part.CFrame = CFrame.new(center)
		part.Transparency = settings[1]
		part.Parent = folder
		fade(
			part,
			duration * settings[2],
			{ Size = Vector3.one * size * (if i == 1 then 1 else 0.6), Transparency = 1 }
		)
		Debris:AddItem(part, duration * settings[2] + 0.05)
	end
	if low and not Quality.Low.Lights then
		return
	end
	local light = Instance.new("PointLight")
	light.Color = def.Color
	light.Range = size * 0.9
	light.Brightness = 1.5
	local holder = newPart(def.Color)
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.1
	holder.CFrame = CFrame.new(center)
	light.Parent = holder
	holder.Parent = folder
	fade(light, duration, { Brightness = 0 })
	Debris:AddItem(holder, duration + 0.05)
end

-- Círculo en el suelo que dura y late (Consagración).
local function field(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 3
	local size = def.Size or 16
	local disc = newPart(def.Color)
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.12, size, size)
	disc.CFrame = CFrame.new(ctx.origin.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Transparency = 0.6
	disc.Parent = folder
	if Quality.IsLow() then
		-- Sin latido (no se actualiza en cada frame).
		task.delay(duration, function()
			fade(disc, 0.3, { Transparency = 1 })
			Debris:AddItem(disc, 0.35)
		end)
		return
	end
	local start = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t >= duration or not disc.Parent then
			connection:Disconnect()
			fade(disc, 0.3, { Transparency = 1 })
			Debris:AddItem(disc, 0.35)
			return
		end
		disc.Transparency = 0.62 + 0.12 * math.sin(t * 6)
	end)
end

-- Flechas que caen al azar dentro del círculo mientras dura.
local function rain(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 1
	local radius = (def.Size or 16) / 2
	local base = ctx.origin.Position
	local interval = if Quality.IsLow() then Quality.Low.RainInterval else RAIN_INTERVAL
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < duration do
			local angle = math.random() * 2 * math.pi
			local r = radius * math.sqrt(math.random())
			local landing = base + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			local top = landing + Vector3.new(-3, 22, -3)
			local arrow = newPart(def.Color)
			arrow.Size = Vector3.new(0.12, 0.12, 2.6)
			arrow.CFrame = CFrame.lookAt(top, landing)
			arrow.Transparency = 0.1
			arrow.Parent = folder
			local fall = 0.22
			TweenService:Create(arrow, TweenInfo.new(fall, Enum.EasingStyle.Linear), {
				CFrame = CFrame.lookAt(landing, landing + (landing - top).Unit),
			}):Play()
			task.delay(fall, function()
				fade(arrow, 0.25, { Transparency = 1 })
			end)
			Debris:AddItem(arrow, fall + 0.3)
			task.wait(interval)
		end
	end)
end

-- Minas que estallan al azar dentro del círculo mientras dura (Campo minado):
-- `Count` explosiones repartidas en `Duration`.
local function mines(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 1.5
	local radius = (def.Size or 16) / 2
	local count = def.Count or 6
	local base = ctx.origin.Position
	task.spawn(function()
		for _ = 1, count do
			local angle = math.random() * 2 * math.pi
			local r = radius * math.sqrt(math.random())
			local spot = base + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			burst({ Kind = "Burst", Color = def.Color, Duration = 0.35, Size = 5 } :: Feedback.EffectDef, {
				character = ctx.character,
				caster = ctx.caster,
				target = ctx.target,
				origin = CFrame.new(spot + Vector3.new(0, 1, 0)),
				others = ctx.others,
			})
			task.wait(duration / count)
		end
	end)
end

-- Bestias que cruzan el círculo corriendo en carriles paralelos (Estampida):
-- `Count` siluetas de bloques, una tras otra, durante `Duration`.
local function stampede(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 1.5
	local radius = (def.Size or 20) / 2
	local count = def.Count or 6
	local base = ctx.origin.Position
	-- Cruzan de izquierda a derecha vistas desde el que la lanza.
	local look = ctx.origin.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local side = look:Cross(Vector3.yAxis)
	local run = 0.6
	task.spawn(function()
		for i = 1, count do
			local lane = ((i - 0.5) / count * 2 - 1) * radius * 0.8
			local from = base + look * lane - side * (radius + 6) + Vector3.new(0, 1.6, 0)
			local to = base + look * lane + side * (radius + 6) + Vector3.new(0, 1.6, 0)
			local beast = newPart(def.Color)
			beast.Size = Vector3.new(1.6, 1.6, 3.4)
			beast.CFrame = CFrame.lookAt(from, to)
			beast.Transparency = 0.05
			beast.Parent = folder
			local head = newPart(def.Color:Lerp(Color3.new(0, 0, 0), 0.25))
			head.Size = Vector3.new(1.2, 1.1, 1.3)
			head.CFrame = beast.CFrame * CFrame.new(0, 0.5, -2.1)
			head.Transparency = 0.05
			head.Parent = folder
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = beast
			weld.Part1 = head
			weld.Parent = head
			head.Anchored = false
			TweenService:Create(beast, TweenInfo.new(run, Enum.EasingStyle.Linear), {
				CFrame = CFrame.lookAt(to, to + (to - from).Unit),
			}):Play()
			task.delay(run, function()
				fade(beast, 0.15, { Transparency = 1 })
				fade(head, 0.15, { Transparency = 1 })
			end)
			Debris:AddItem(beast, run + 0.2)
			Debris:AddItem(head, run + 0.2)
			task.wait(duration / count)
		end
	end)
end

-- Rayo de la mano del que lanza al objetivo mientras dura.
local function beam(def: Feedback.EffectDef, ctx: Context)
	local caster = ctx.caster
	local target = ctx.target
	local handName = def.From or "RightHand"
	local hand = caster and caster:FindFirstChild(handName)
	local targetPart = target and (target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart"))
	if not hand or not hand:IsA("BasePart") or not targetPart then
		return
	end
	local duration = def.Duration or 0.3
	local a0 = Instance.new("Attachment")
	a0.Parent = hand
	local a1 = Instance.new("Attachment")
	a1.Parent = targetPart
	local effect = Instance.new("Beam")
	effect.Attachment0 = a0
	effect.Attachment1 = a1
	effect.FaceCamera = true
	effect.LightEmission = 1
	effect.LightInfluence = 0
	effect.Segments = 1
	effect.Width0 = 0.5
	effect.Width1 = 0.8
	effect.Color = ColorSequence.new(def.Color, def.EndColor or def.Color)
	effect.Parent = a0
	local start = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t >= duration or not a0.Parent or not a1.Parent then
			connection:Disconnect()
			a0:Destroy()
			a1:Destroy()
			return
		end
		-- Late un poco y se apaga al final.
		local fadeOut = math.clamp((duration - t) / 0.12, 0, 1)
		local pulse = 0.15 + 0.15 * math.sin(t * 30)
		effect.Transparency = NumberSequence.new(1 - fadeOut * (1 - pulse))
	end)
end

-- Muro de llamas: fila de lenguas de fuego de través, delante del personaje,
-- que tiemblan mientras dura.
local function wall(def: Feedback.EffectDef, ctx: Context)
	local duration = def.Duration or 3
	local length = def.Length or 20
	local height = def.Size or 6
	local count = Quality.Pieces(10)
	local center = ctx.origin * CFrame.new(0, 0, -(def.Forward or 6))
	local flames: { Part } = {}
	for i = 1, count do
		local flame = newPart(if i % 2 == 0 then def.Color else Color3.new(1, 0.85, 0.4))
		local x = (i - 0.5) / count * length - length / 2
		flame.Size = Vector3.new(length / count * 0.9, height, 0.8)
		flame.CFrame = center * CFrame.new(x, height / 2, 0)
		flame.Transparency = 0.35
		flame.Parent = folder
		table.insert(flames, flame)
	end
	local start = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t >= duration then
			connection:Disconnect()
			for _, flame in flames do
				fade(flame, 0.3, { Transparency = 1, Size = flame.Size * Vector3.new(1, 0.2, 1) })
				Debris:AddItem(flame, 0.35)
			end
			return
		end
		if Quality.IsLow() then
			return -- sin temblor (no se actualiza en cada frame)
		end
		for i, flame in flames do
			local scale = 0.75 + 0.25 * math.sin(t * 9 + i * 1.7)
			local x = (i - 0.5) / count * length - length / 2
			flame.Size = Vector3.new(flame.Size.X, height * scale, flame.Size.Z)
			flame.CFrame = center * CFrame.new(x, height * scale / 2, 0)
		end
	end)
end

-- Alas de luz pegadas a la espalda (Ira vengadora): 3 plumas por lado en
-- abanico, que aparecen, laten suave y se apagan al terminar.
local WING_FEATHERS = 3
local function wings(def: Feedback.EffectDef, ctx: Context)
	local character = ctx.character
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local duration = def.Duration or 1
	local length = def.Size or 5
	local feathers = math.max(2, Quality.Pieces(WING_FEATHERS))
	local parts: { BasePart } = {}
	for _, side in { 1, -1 } do
		for i = 1, feathers do
			local feather = newPart(def.Color)
			feather.Anchored = false
			feather.Massless = true
			local size = length * (1 - (i - 1) * 0.2)
			-- Plana de frente: la cara ancha se ve desde atrás (la cámara de juego).
			feather.Size = Vector3.new(size * 0.3, size, 0.15)
			-- Abanico hacia arriba y afuera, un poco hacia atrás.
			local spread = math.rad(35 + (i - 1) * 22)
			local offset = CFrame.new(side * 0.4, torso.Size.Y * 0.25, torso.Size.Z / 2 + 0.25)
				* CFrame.Angles(math.rad(-12), 0, -side * spread)
				* CFrame.new(0, size / 2, 0)
			feather.CFrame = torso.CFrame * offset
			feather.Transparency = 1
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = torso
			weld.Part1 = feather
			weld.Parent = feather
			feather.Parent = folder
			table.insert(parts, feather)
		end
	end
	for _, feather in parts do
		fade(feather, 0.3, { Transparency = 0.35 })
	end
	task.delay(math.max(duration - 0.4, 0), function()
		for _, feather in parts do
			if feather.Parent then
				fade(feather, 0.4, { Transparency = 1 })
			end
		end
	end)
	for _, feather in parts do
		Debris:AddItem(feather, duration + 0.05)
	end
end

local builders: { [Feedback.EffectKind]: (Feedback.EffectDef, Context) -> () } = {
	Wings = wings,
	Wall = wall,
	Slash = slash,
	Ring = ring,
	Trail = trail,
	Aura = aura,
	Spark = spark,
	Column = column,
	Burst = burst,
	Field = field,
	Rain = rain,
	Beam = beam,
	Mines = mines,
	Stampede = stampede,
}

local function build(def: Feedback.EffectDef, ctx: Context)
	local builder = builders[def.Kind]
	if not builder then
		warn(`[Effects] Tipo de efecto desconocido: {def.Kind}`)
		return
	end
	if ctx.others and Quality.IsLow() and Quality.Low.OthersSkip[def.Kind] then
		return
	end
	if def.Ground then
		-- Se calcula al dibujarse: el objetivo pudo moverse durante el retraso.
		local position = ctx.origin.Position
		if def.AtTarget and ctx.target and ctx.target.Parent then
			position = ctx.target:GetPivot().Position
		end
		local ground = Effects.Ground(position)
		ctx = {
			character = ctx.character,
			caster = ctx.caster,
			target = ctx.target,
			origin = CFrame.new(ground) * ctx.origin.Rotation,
			others = ctx.others,
		}
	end
	builder(def, ctx)
end

function Effects.Play(def: Feedback.EffectDef, ctx: Context)
	if def.Delay and def.Delay > 0 then
		task.delay(def.Delay, build, def, ctx)
	else
		build(def, ctx)
	end
end

-- Proyectil desde la mano hasta el objetivo (lo sigue si se mueve) o recto hacia
-- adelante. Llama a `onArrive` con el punto de llegada si alcanzó a un objetivo.
function Effects.Projectile(def: Feedback.ProjectileDef, ctx: Context, onArrive: ((Vector3) -> ())?)
	local start = Effects.PartPosition(ctx.caster, def.From or "RightHand")
	if not start then
		return
	end
	local target = ctx.target
	local forward = ctx.origin.LookVector
	local maxDistance = def.Distance or 45

	local part = newPart(def.Color)
	if def.Shape == "Orb" then
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * def.Size
		if not Quality.IsLow() or Quality.Low.Lights then
			local light = Instance.new("PointLight")
			light.Color = def.Color
			light.Range = 2 + def.Size * 2
			light.Brightness = 1
			light.Parent = part
		end
	else
		part.Size = Vector3.new(0.14, 0.14, 1.6 * def.Size)
	end
	part.CFrame = CFrame.lookAt(start, start + forward)
	part.Parent = folder

	local a0 = Instance.new("Attachment")
	a0.Position = if def.Shape == "Orb" then Vector3.new(0, def.Size * 0.3, 0) else Vector3.new(0, 0.07, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = -a0.Position
	a1.Parent = part
	local streak = Instance.new("Trail")
	streak.Attachment0 = a0
	streak.Attachment1 = a1
	streak.Color = ColorSequence.new(def.Color)
	streak.LightEmission = 1
	streak.Lifetime = if def.Shape == "Orb" then 0.25 else 0.12
	streak.Transparency = NumberSequence.new(0.2, 1)
	streak.WidthScale = NumberSequence.new(1, 0)
	streak.Parent = part

	local travelled = 0
	local position = start
	local connection
	local function finish(arrived: boolean)
		connection:Disconnect()
		part.Transparency = 1
		streak.Enabled = false
		Debris:AddItem(part, streak.Lifetime + 0.05)
		if arrived and onArrive then
			onArrive(position)
		end
	end
	connection = RunService.RenderStepped:Connect(function(dt)
		local step = def.Speed * dt
		if target then
			if not target.Parent then
				finish(false)
				return
			end
			local goal = target:GetPivot().Position
			local offset = goal - position
			local remaining = offset.Magnitude - Targeting.Radius(target) * 0.6
			if remaining <= step then
				position = goal - offset.Unit * Targeting.Radius(target) * 0.6
				finish(true)
				return
			end
			position += offset.Unit * step
			part.CFrame = CFrame.lookAt(position, goal)
		else
			position += forward * step
			travelled += step
			part.CFrame = CFrame.lookAt(position, position + forward)
			if travelled >= maxDistance then
				finish(false)
			end
		end
	end)
end

return Effects
