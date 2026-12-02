--!strict
-- Controles táctiles (móvil y tablet): botones en arco alrededor del pulgar
-- derecho. Ataque grande en la esquina, con saltar y las habilidades en un
-- primer arco, y esquivar, definitiva y cambiar de objetivo en un segundo arco.
-- Cada botón llama a la misma función que su tecla en PC, así que las reglas
-- (esperas, recurso, cargas) son las mismas. Reemplaza el botón de salto de
-- Roblox, que quedaba debajo del arco.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local UiIcons = require(ReplicatedStorage.Shared.Data.UiIcons)

local AbilityController = require(script.Parent.AbilityController)
local DodgeController = require(script.Parent.DodgeController)
local InputController = require(script.Parent.InputController)
local TargetController = require(script.Parent.TargetController)

-- Medidas en píxeles para una pantalla de 400 de alto; se escalan con UIScale.
local REFERENCE_HEIGHT = 400
local ATTACK_SIZE = 96
local INNER_SIZE = 54
local OUTER_SIZE = 48
local INNER_RADIUS = 112
local OUTER_RADIUS = 176
-- Centro del botón de ataque, medido desde la esquina inferior derecha.
local CENTER = Vector2.new(-100, -100)
-- Tamaño de un botón mientras se mantiene apretado.
local PRESSED_SCALE = 0.9
-- Dejar el dedo apretado este tiempo en una habilidad muestra su nombre, y al
-- soltar no se usa (los íconos no llevan texto).
local LONG_PRESS = 0.4

local COLORS = {
	Attack = Color3.fromRGB(190, 60, 50),
	Ability = Color3.fromRGB(60, 50, 45),
	Dodge = Color3.fromRGB(40, 110, 170),
	Ultimate = Color3.fromRGB(70, 40, 30),
	Utility = Color3.fromRGB(45, 45, 55),
}
local ULTIMATE_COLOR = Color3.fromRGB(255, 120, 40)
-- Blanco: el botón de esquivar ya es azul y el celeste no se distinguiría.
local DODGE_PIP_COLOR = Color3.new(1, 1, 1)
-- Carga que se está recuperando: azul oscuro, se distingue de la lista.
local DODGE_PIP_CHARGING = Color3.fromRGB(20, 45, 80)

local player = Players.LocalPlayer

local MobileController = {}

-- Posición en el arco: ángulo 0 a la izquierda del ataque y 90 arriba.
local function arc(angle: number, radius: number): Vector2
	local rad = math.rad(angle)
	return CENTER + Vector2.new(-math.cos(rad) * radius, -math.sin(rad) * radius)
end

type Button = { button: TextButton, label: TextLabel, timer: TextLabel, stroke: UIStroke, icon: ImageLabel }

local function makeButton(parent: Instance, name: string, center: Vector2, size: number, color: Color3): Button
	local button = Instance.new("TextButton")
	button.Name = name
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.new(1, center.X, 1, center.Y)
	button.Size = UDim2.fromOffset(size, size)
	button.BackgroundColor3 = color
	button.BackgroundTransparency = 0.15
	button.AutoButtonColor = true
	button.Text = ""
	button.Parent = parent
	Instance.new("UICorner", button).CornerRadius = UDim.new(0.5, 0)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.6
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.86, 0.6)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.Text = ""
	label.Parent = button
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if size >= ATTACK_SIZE then 18 else 12
	limit.Parent = label

	-- Ícono de la habilidad (Data/Abilities, campo Icon); oculto si no tiene.
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	-- Ilustración opaca que llena el botón, recortada en círculo.
	icon.Size = UDim2.fromScale(1, 1)
	icon.ScaleType = Enum.ScaleType.Crop
	icon.Visible = false
	-- Encima del fondo del botón (ZIndexBehavior.Global: con 0 quedaba debajo y se veía
	-- apagado) y debajo de la copia encendida de la definitiva y del tiempo de espera.
	icon.ZIndex = 2
	icon.Parent = button
	Instance.new("UICorner", icon).CornerRadius = UDim.new(0.5, 0)

	-- Segundos de espera, encima de todo.
	local timer = Instance.new("TextLabel")
	timer.BackgroundTransparency = 1
	timer.Size = UDim2.fromScale(1, 1)
	timer.Font = Enum.Font.GothamBlack
	timer.TextSize = 22
	timer.TextColor3 = Color3.new(1, 1, 1)
	timer.TextStrokeTransparency = 0.3
	timer.Text = ""
	timer.ZIndex = 4
	timer.Parent = button

	return { button = button, label = label, timer = timer, stroke = stroke, icon = icon }
end

-- Muestra el ícono si hay; si no, el texto.
local function setIcon(entry: Button, image: string?, text: string)
	entry.icon.Visible = image ~= nil
	entry.icon.Image = image or ""
	entry.label.Text = if image then "" else text
end

-- Botón de acción con glifo plano (atacar, saltar, esquivar, cambiar objetivo): el
-- PNG blanco con transparencia va más chico y centrado sobre el color del botón.
local function setGlyph(entry: Button, image: string, scale: number?, lift: number?)
	entry.icon.Visible = true
	entry.icon.Image = image
	entry.icon.ImageColor3 = Color3.fromRGB(246, 240, 226)
	entry.icon.ScaleType = Enum.ScaleType.Fit
	local size = scale or 0.58
	entry.icon.Size = UDim2.fromScale(size, size)
	-- `lift` sube el glifo (el esquivar deja abajo sitio para los puntos de cargas).
	entry.icon.Position = UDim2.fromScale(0.5, 0.5 - (lift or 0))
	entry.label.Text = ""
end

-- Toque corto: usa la habilidad (al soltar, como Activated). Dedo apretado
-- LONG_PRESS segundos: muestra el nombre arriba del botón y al soltar no la usa.
local function onTapOrHold(entry: Button, bubble: TextLabel, getName: () -> string?, use: () -> ())
	local button = entry.button
	local pressId = 0
	local held = false
	local longPressed = false
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		pressId += 1
		local id = pressId
		held = true
		longPressed = false
		task.delay(LONG_PRESS, function()
			local name = getName()
			if id ~= pressId or not held or not name then
				return
			end
			longPressed = true
			local position = button.Position
			bubble.Text = name
			bubble.Position = position - UDim2.fromOffset(0, button.Size.Y.Offset / 2 + 8)
			bubble.Visible = true
		end)
	end)
	button.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			held = false
			if longPressed then
				bubble.Visible = false
			end
		end
	end)
	-- longPressed se limpia en el próximo toque, así no importa si Activated
	-- llega antes o después de InputEnded.
	button.Activated:Connect(function()
		if not longPressed then
			use()
		end
	end)
end

-- Botón que se mantiene apretado (ataque, saltar): avisa al apretar y al
-- soltar, y se achica mientras está apretado para que se note que tomó el toque.
local function onHold(button: TextButton, callback: (pressed: boolean) -> ())
	local touching = 0
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			touching += 1
			scale.Scale = PRESSED_SCALE
			callback(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			touching = math.max(0, touching - 1)
			if touching == 0 then
				scale.Scale = 1
				callback(false)
			end
		end
	end)
end

-- Salto: al tocar, si está en el suelo, salta en el acto cambiando el estado
-- del Humanoid. Además, mientras el botón siga apretado, Humanoid.Jump queda en
-- true justo después de que el ControlModule de Roblox lo escriba (prioridad
-- Input) en cada fotograma; puesto una sola vez, el ControlModule lo borra.
-- Igual que el botón de Roblox: mantenerlo apretado sigue saltando.
local JUMP_STEP = "EterniaTouchJump"
local jumpHeld = false

local function getHumanoid(): Humanoid?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function setJumpHeld(pressed: boolean)
	jumpHeld = pressed
	if not pressed then
		RunService:UnbindFromRenderStep(JUMP_STEP)
		return
	end
	local humanoid = getHumanoid()
	if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	RunService:BindToRenderStep(JUMP_STEP, Enum.RenderPriority.Input.Value + 1, function()
		local current = getHumanoid()
		if jumpHeld and current then
			current.Jump = true
		end
	end)
end

-- Oculta el botón de salto de Roblox: el nuestro está en el arco.
local function hideDefaultJump()
	local playerGui = player:WaitForChild("PlayerGui")
	local touchGui = playerGui:WaitForChild("TouchGui", 30)
	local frame = touchGui and touchGui:WaitForChild("TouchControlFrame", 10)
	local jumpButton = frame and frame:WaitForChild("JumpButton", 10)
	if jumpButton and jumpButton:IsA("GuiObject") then
		jumpButton.Visible = false
		jumpButton:GetPropertyChangedSignal("Visible"):Connect(function()
			jumpButton.Visible = false
		end)
	end
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MobileControls"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	-- Nombre de la habilidad mientras se deja el dedo apretado.
	local bubble = Instance.new("TextLabel")
	bubble.Name = "NameBubble"
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.AutomaticSize = Enum.AutomaticSize.X
	bubble.Size = UDim2.fromOffset(0, 26)
	bubble.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	bubble.BackgroundTransparency = 0.1
	bubble.Font = Enum.Font.GothamBold
	bubble.TextSize = 14
	bubble.TextColor3 = Color3.new(1, 1, 1)
	bubble.Visible = false
	bubble.ZIndex = 5
	bubble.Parent = holder
	Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 6)
	local bubblePadding = Instance.new("UIPadding")
	bubblePadding.PaddingLeft = UDim.new(0, 8)
	bubblePadding.PaddingRight = UDim.new(0, 8)
	bubblePadding.Parent = bubble

	local function nameOf(slot: number | "Ultimate"): () -> string?
		return function()
			local info = AbilityController.Info(slot)
			return info and info.name
		end
	end

	local attack = makeButton(holder, "Attack", CENTER, ATTACK_SIZE, COLORS.Attack)
	setGlyph(attack, UiIcons.Attack, 0.78)
	onHold(attack.button, InputController.SetAttacking)

	local jumpButton = makeButton(holder, "Jump", arc(0, INNER_RADIUS), INNER_SIZE, COLORS.Utility)
	setGlyph(jumpButton, UiIcons.Jump)
	-- Al tocar, no al soltar: el salto tiene que sentirse inmediato.
	onHold(jumpButton.button, setJumpHeld)

	-- Habilidades 1 a 3 en el primer arco. Las de especialización (4 a 6)
	-- se suman aquí cuando existan.
	local abilities: { [number]: Button } = {}
	for slot, angle in { 28, 56, 84 } do
		local button = makeButton(holder, `Ability{slot}`, arc(angle, INNER_RADIUS), INNER_SIZE, COLORS.Ability)
		onTapOrHold(button, bubble, nameOf(slot), function()
			AbilityController.Use(slot)
		end)
		abilities[slot] = button
	end

	local dodge = makeButton(holder, "Dodge", arc(8, OUTER_RADIUS), OUTER_SIZE, COLORS.Dodge)
	dodge.button.Activated:Connect(DodgeController.Dodge)
	setGlyph(dodge, UiIcons.Dodge, 0.58, 0.09)
	-- Cargas: puntos abajo dentro del botón, sin número.
	local dodgePips: { Frame } = {}
	local pipRow = Instance.new("Frame")
	pipRow.AnchorPoint = Vector2.new(0.5, 1)
	pipRow.Position = UDim2.new(0.5, 0, 1, -6)
	pipRow.Size = UDim2.fromOffset(24, 8)
	pipRow.BackgroundTransparency = 1
	pipRow.ZIndex = 3
	pipRow.Parent = dodge.button
	local pipLayout = Instance.new("UIListLayout")
	pipLayout.FillDirection = Enum.FillDirection.Horizontal
	pipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pipLayout.Padding = UDim.new(0, 4)
	pipLayout.Parent = pipRow
	for i = 1, 2 do
		local pip = Instance.new("Frame")
		pip.LayoutOrder = i
		pip.Size = UDim2.fromOffset(8, 8)
		pip.BackgroundColor3 = DODGE_PIP_COLOR
		pip.ZIndex = 3
		pip.Parent = pipRow
		Instance.new("UICorner", pip).CornerRadius = UDim.new(0.5, 0)
		dodgePips[i] = pip
	end

	local ultimate = makeButton(holder, "Ultimate", arc(42, OUTER_RADIUS), OUTER_SIZE + 6, COLORS.Ultimate)
	ultimate.stroke.Color = ULTIMATE_COLOR
	-- Copia encendida del ícono, recortada desde abajo según la carga (sin %).
	local ultimateSize = OUTER_SIZE + 6
	local litClip = Instance.new("Frame")
	litClip.AnchorPoint = Vector2.new(0, 1)
	litClip.Position = UDim2.fromScale(0, 1)
	litClip.Size = UDim2.fromScale(1, 0)
	litClip.BackgroundTransparency = 1
	litClip.ClipsDescendants = true
	litClip.ZIndex = 3
	litClip.Parent = ultimate.button
	local litIcon = Instance.new("ImageLabel")
	litIcon.AnchorPoint = Vector2.new(0, 1)
	litIcon.Position = UDim2.fromScale(0, 1)
	litIcon.Size = UDim2.fromOffset(ultimateSize, ultimateSize)
	litIcon.BackgroundTransparency = 1
	litIcon.ScaleType = Enum.ScaleType.Crop
	litIcon.ZIndex = 3
	litIcon.Parent = litClip
	Instance.new("UICorner", litIcon).CornerRadius = UDim.new(0.5, 0)
	onTapOrHold(ultimate, bubble, nameOf("Ultimate"), function()
		AbilityController.Use("Ultimate")
	end)

	-- Abajo, junto a Atacar y Saltar: es de lo que más se toca en combate y arriba
	-- quedaba lejos del pulgar.
	local target = makeButton(holder, "Target", arc(-26, INNER_RADIUS + 6), OUTER_SIZE - 4, COLORS.Utility)
	setGlyph(target, UiIcons.SwapTarget)
	target.button.Activated:Connect(TargetController.Switch)

	-- Con la mochila o las opciones abiertas (atributo OpenPanel) los botones de
	-- combate se ocultan: el panel ocupa casi toda la pantalla.
	local function syncPanel()
		holder.Visible = player:GetAttribute("OpenPanel") == nil
	end
	player:GetAttributeChangedSignal("OpenPanel"):Connect(syncPanel)
	syncPanel()

	gui.Parent = player:WaitForChild("PlayerGui")

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			scale.Scale = math.clamp(camera.ViewportSize.Y / REFERENCE_HEIGHT, 0.8, 1.6)
		end

		for slot, button in abilities do
			local info = AbilityController.Info(slot)
			button.button.Visible = info ~= nil
			if info then
				setIcon(button, info.icon, info.name)
				-- Borde con el color de la clase (GUIA-VISUAL.md).
				local classId = player:GetAttribute("Class")
				local class = if typeof(classId) == "string" then Classes[classId] else nil
				button.stroke.Color = if class then class.Color else Color3.new(1, 1, 1)
				button.timer.Text = AbilityController.CooldownText(info)
				local ready = info.remaining <= 0 and info.usable
				-- Apagado en espera o sin recurso, igual que la barra de PC.
				button.icon.ImageTransparency = if ready then 0 else 0.55
				button.button.BackgroundTransparency = if ready then 0.15 else 0.6
				button.stroke.Transparency = if ready then 0.1 else 0.6
				button.label.TextTransparency = if info.remaining >= 1 then 0.6 else 0
			end
		end

		local charges = DodgeController.Charges()
		for i, pip in dodgePips do
			local amount = math.clamp(charges - (i - 1), 0, 1)
			pip.BackgroundColor3 = if amount >= 1 then DODGE_PIP_COLOR else DODGE_PIP_CHARGING
			pip.BackgroundTransparency = 0
		end
		dodge.button.BackgroundTransparency = if charges >= 1 then 0.15 else 0.6

		local info = AbilityController.Info("Ultimate")
		ultimate.button.Visible = info ~= nil
		if info and info.charge then
			local full = info.charge >= 1
			-- Cargando: el ícono apagado y su copia encendida sube con la carga.
			setIcon(ultimate, info.icon, info.name)
			ultimate.icon.ImageTransparency = 0.7
			litClip.Size = UDim2.fromScale(1, info.charge)
			litIcon.Image = info.icon or ""
			litIcon.Visible = info.icon ~= nil
			ultimate.button.BackgroundTransparency = if full then 0.1 else 0.55
			-- Llena: el borde late para avisar que se puede usar.
			ultimate.stroke.Thickness = if full then 3 + math.sin(os.clock() * 6) else 2
			ultimate.stroke.Transparency = if full then 0 else 0.6
		end
	end)
end

function MobileController:Start()
	if not UserInputService.TouchEnabled then
		return
	end
	task.spawn(hideDefaultJump)
	build()
end

return MobileController
