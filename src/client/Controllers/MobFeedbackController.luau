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
local TweenService = game:GetService("TweenService")

local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local MobMotions = require(ReplicatedStorage.Shared.Data.MobMotions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Effects = require(script.Parent.Parent.Feedback.Effects)
local Poser = require(script.Parent.Parent.Feedback.Poser)
local Poses = require(ReplicatedStorage.Shared.Data.Poses)
local Locale = require(ReplicatedStorage.Shared.Locale)
local FeedbackController = require(script.Parent.FeedbackController)
local MobGaitController = require(script.Parent.MobGaitController)

local TELEGRAPH_COLOR = Color3.fromRGB(255, 45, 35)
-- Barra de un hechizo con barra (al estilo WoW): naranja, se interrumpe.
local CAST_COLOR = Color3.fromRGB(255, 150, 40)
local BOSS_BAR_DISTANCE = 90
local DEATH_FADE = 1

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

-- Barra sobre el mob que canaliza: hay que pegarle para cortarlo.
local castBars: { [Model]: BillboardGui } = {}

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

local function clearCastBar(mob: Model)
	local gui = castBars[mob]
	if gui then
		castBars[mob] = nil
		gui:Destroy()
	end
end

local function castBar(mob: Model, duration: number, color: Color3)
	clearCastBar(mob)
	local gui = overhead(mob, Locale.T("Cast.Interrupt"), color)
	if not gui then
		return
	end
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(25, 22)
	back.Size = UDim2.fromOffset(100, 6)
	back.BackgroundColor3 = Color3.fromRGB(25, 20, 20)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = back
	linear(fill, duration, { Size = UDim2.fromScale(1, 1) })
	castBars[mob] = gui
	-- Por si muere o lo aturden antes de terminar.
	task.delay(duration + 0.3, function()
		if castBars[mob] == gui then
			clearCastBar(mob)
		end
	end)
end

-- Hechizo con barra: la barra naranja y el gesto de lanzar mientras dura.
local function onCast(mob: Model, data: { [string]: any })
	local attack = MobData.Attacks[data.Attack]
	local duration = data.Duration
	if not attack or typeof(duration) ~= "number" then
		return
	end
	castBar(mob, duration, CAST_COLOR)
	-- Los mobs sin rig cargan con el cuerpo entero mientras dura la barra.
	local motion = MobMotions.ForAttack(attack.Id, attack.Kind)
	if motion then
		MobGaitController.Play(mob, motion, duration)
	end
	local pose = attack.Pose and Poses[attack.Pose]
	if pose and attack.Pose then
		local strike = pose.Strike or pose.Duration
		Poser.Play(mob, attack.Pose, strike / duration)
	end
end

local function onInterrupted(mob: Model, fizzle: boolean)
	clearCastBar(mob)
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
	clearCastBar(mob)
	MobGaitController.Play(mob, "Death")
	playOwn(mob, "DeathCue")
	for _, part in mob:GetDescendants() do
		if part:IsA("BasePart") and part ~= root then
			TweenService:Create(part, TweenInfo.new(DEATH_FADE), { Transparency = 1 }):Play()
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
		local motion = MobMotions.ForAttack(attack.Id, kind)
		if motion then
			MobGaitController.Play(mob, motion, windUp)
		end
		local pose = attack.Pose and Poses[attack.Pose]
		if pose and attack.Pose then
			local strike = pose.Strike or pose.Duration
			Poser.Play(mob, attack.Pose, if windUp > 0 then strike / windUp else 1)
		end
		return
	end
	if kind == "Swing" or kind == "Bolt" or kind == "Charge" then
		rectTelegraph(data.Origin, data.Direction, data.Length, attack.Width :: number, windUp)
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
		if kind == "Channel" then
			castBar(mob, windUp, support)
		end
	end
	windUpGlow(mob, windUp, support or TELEGRAPH_COLOR)
	local motion = MobMotions.ForAttack(attack.Id, kind)
	if motion then
		MobGaitController.Play(mob, motion, windUp)
	end
	local pose = attack.Pose and Poses[attack.Pose]
	if pose and attack.Pose and not attack.Cast then
		local strike = pose.Strike or pose.Duration
		Poser.Play(mob, attack.Pose, if windUp > 0 then strike / windUp else 1)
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
	local origin = CFrame.lookAt(data.Origin, data.Origin + data.Direction)
	if attack.Homing then
		-- La espina sigue al jugador hasta pegarle.
		local target = data.Target
		if typeof(target) == "Instance" and target:IsA("Model") then
			FeedbackController.PlayFrom(mob, attack.Cue, origin, nil, target)
		end
		return
	end
	FeedbackController.PlayFrom(mob, attack.Cue, origin, if attack.Kind == "Bolt" then data.Length else nil)
end

-- Cambio de fase: la señal de la fase (por defecto el rugido) y, si es un
-- jefe, el aviso de que se enfurece (el élite solo aúlla).
local function onPhase(mob: Model, data: { [string]: any })
	clearCastBar(mob)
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
	frame.Position = UDim2.new(0.5, 0, 0, 56)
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
		elseif event == "Cast" then
			onCast(mob, payload)
		elseif event == "Interrupted" then
			onInterrupted(mob, payload.Fizzle == true)
		elseif event == "Healed" then
			clearCastBar(mob)
		elseif event == "Death" then
			fadeOut(mob)
		end
	end)
end

return MobFeedbackController
