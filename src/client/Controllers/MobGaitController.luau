--!strict
-- Paso y gestos de los mobs sin rig R15 (lobo, araña, escorpión, escarabajo,
-- gólem y los de cajas): no hay animación que reproducir. El cuerpo cuelga de la
-- raíz por un Motor6D "BodyMotor" y aquí se le mueve el Transform cada frame:
-- al caminar sube y baja y se balancea según la velocidad, quieto respira, y
-- encima van los gestos de aviso, ataque, golpe recibido y muerte
-- (Data/MobMotions, `Play`). Los de rig propio mueven además cada parte (patas,
-- cola, tenazas, cabeza) con Data/CreatureRigs; el paso de las patas sale de la
-- distancia recorrida, para que no patinen. En los mobs con rig R15 (sin `Gait`), `Play` hace
-- el mismo gesto con su pose (Data/Poses, por el Poser); quieto y caminar los
-- reproduce el servidor (server/Mobs/Bodies).
-- Todo visual; el cuerpo lo arma el servidor (server/Mobs/Bodies, atributo `Gait`).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CreatureRigs = require(ReplicatedStorage.Shared.Data.CreatureRigs)
local MobMotions = require(ReplicatedStorage.Shared.Data.MobMotions)
local Poser = require(script.Parent.Parent.Feedback.Poser)

-- Por tipo de paso: pasos por stud recorrido, alto del rebote (fracción del
-- tamaño del cuerpo), balanceo de lado y cabeceo (radianes) y respiración.
local GAITS = {
	Quad = { stride = 0.9, bob = 0.035, roll = 0.05, pitch = 0.03, breath = 0.012 },
	Spider = { stride = 1.3, bob = 0.025, roll = 0.04, pitch = 0.02, breath = 0.01 },
	Heavy = { stride = 0.45, bob = 0.03, roll = 0.07, pitch = 0.02, breath = 0.01 },
	Scorpion = { stride = 1.1, bob = 0.015, roll = 0.025, pitch = 0.015, breath = 0.01 },
	Scarab = { stride = 1.3, bob = 0.02, roll = 0.04, pitch = 0.02, breath = 0.01 },
	Golem = { stride = 0.45, bob = 0.02, roll = 0.04, pitch = 0.015, breath = 0.008 },
	-- Saco, raíz o vasija: no camina.
	Still = { stride = 0, bob = 0, roll = 0, pitch = 0, breath = 0.008 },
}
local MOVING_SPEED = 0.5
local BREATH_SPEED = 2
-- Más lejos que esto de la cámara solo se mueve el cuerpo, no las partes.
local LIMB_DISTANCE = 220
-- Alto que sube el pie al volver adelante (fracción de su alcance).
local FOOT_LIFT = 0.12
local SWEEP_LIFT = 14 -- grados

type Limb = {
	name: string,
	motor: Motor6D,
	leg: CreatureRigs.Leg?,
	reach: number, -- de la articulación al pie
	side: number, -- 1 derecha, -1 izquierda
}

type Walker = {
	model: Model,
	root: BasePart,
	motor: Motor6D,
	motion: { name: string, def: MobMotions.Motion, windUp: number, start: number }?,
	height: number,
	gait: typeof(GAITS.Quad),
	rig: CreatureRigs.Rig?,
	limbs: { Limb },
	cycle: number, -- ciclos de paso andados (patas)
	phase: number,
	offset: number,
}

local walkers: { [Model]: Walker } = {}

local MobGaitController = {}

local function add(model: Model)
	if walkers[model] or not model:IsA("Model") then
		return
	end
	local gaitName = model:GetAttribute("Gait")
	local gait = if type(gaitName) == "string" then GAITS[gaitName] else nil
	if not gait then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local motor = model:FindFirstChild("BodyMotor", true)
	if not (root and root:IsA("BasePart") and motor and motor:IsA("Motor6D")) then
		return
	end
	local rig = CreatureRigs.Rigs[gaitName :: string]
	local limbs: { Limb } = {}
	if rig then
		for _, joint in model:GetDescendants() do
			local part = if joint:IsA("Motor6D") then joint.Part1 else nil
			if not (joint:IsA("Motor6D") and part) or joint == motor then
				continue
			end
			local leg = rig.Legs[joint.Name]
			local at = joint.C1.Position -- la articulación, en la pieza
			local reach = 0
			if leg then
				reach = if leg.Style == "Pendulum" then at.Y + part.Size.Y / 2 else math.abs(at.X) + part.Size.X / 2
			end
			table.insert(limbs, {
				name = joint.Name,
				motor = joint,
				leg = leg,
				reach = reach,
				side = if string.find(joint.Name, "Left") then -1 else 1,
			})
		end
	end
	walkers[model] = {
		rig = rig,
		limbs = limbs,
		cycle = 0,
		model = model,
		root = root,
		motor = motor,
		motion = nil,
		height = model:GetExtentsSize().Y,
		gait = gait,
		phase = 0,
		offset = math.random() * math.pi * 2, -- que no respiren todos a la vez
	}
	model.Destroying:Once(function()
		walkers[model] = nil
	end)
end

-- Muertos con rig: su pose de muerte no se reemplaza.
local fallen: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Gesto encima del paso. `windUp` es lo que dura el aviso del ataque (el golpe
-- cae al terminar). Con rig R15, la pose del gesto o `pose`, si el ataque
-- nombra la suya. La muerte no se reemplaza; los gestos `Soft` no cortan otro.
function MobGaitController.Play(model: Model, motionName: string?, windUp: number?, pose: string?)
	add(model)
	local walker = walkers[model]
	local def = if motionName then MobMotions.Motions[motionName] else nil
	if not walker then
		local poseId = pose or (if motionName then MobMotions.RigPoses[motionName] else nil)
		if not poseId or fallen[model] or (def and def.Soft and Poser.IsPlaying(model)) then
			return
		end
		Poser.PlayTimed(model, poseId, windUp or 0)
		if def and def.Hold then
			fallen[model] = true
		end
		return
	end
	if not def or (walker.motion and (walker.motion.def.Hold or def.Soft)) then
		return
	end
	walker.motion = { name = motionName :: string, def = def, windUp = windUp or 0, start = os.clock() }
end

-- ¿Tiene cuerpo sin rig? (los de rig hacen sus gestos con poses)
function MobGaitController.HasGait(model: Model): boolean
	add(model)
	return walkers[model] ~= nil
end

-- Corta el gesto (canalización interrumpida).
function MobGaitController.Stop(model: Model)
	local walker = walkers[model]
	if walker and walker.motion and not walker.motion.def.Hold then
		walker.motion = nil
	elseif not walker and not fallen[model] then
		Poser.Stop(model)
	end
end

-- Mueve las partes del rig: paso, vaivén quieto y el gesto en curso. Devuelve si
-- las partes ya terminaron su gesto.
local function moveLimbs(walker: Walker, speed: number, dt: number, now: number): boolean
	local rig = walker.rig
	if not rig then
		return true
	end
	local gesture = walker.motion
	local parts = if gesture then rig.Gestures[gesture.name] else nil
	local dead = gesture ~= nil and gesture.def.Hold == true
	local moving = speed > MOVING_SPEED and not dead

	if moving then
		-- Todas las patas comparten ciclo: se toma la primera para medirlo.
		for _, limb in walker.limbs do
			local leg = limb.leg
			if leg and limb.reach > 0 then
				local distance = CreatureRigs.CycleDistance(limb.reach, leg.Swing)
				walker.cycle += math.min(speed / distance, CreatureRigs.MaxCycleRate) * dt
				break
			end
		end
	end

	local finished = true
	for _, limb in walker.limbs do
		local pitch, yaw, roll, lift = 0, 0, 0, 0
		local leg = limb.leg
		if moving and leg then
			local angle, raised = CreatureRigs.Step(walker.cycle + leg.Phase, leg.Swing)
			if leg.Style == "Pendulum" then
				pitch = angle
				lift = raised * FOOT_LIFT * limb.reach
			else
				yaw = angle * limb.side
				roll = raised * SWEEP_LIFT * limb.side
			end
		end
		local idle = rig.Idle[limb.name]
		if idle and not dead then
			local wave = math.sin(now * idle.Speed * math.pi * 2 + walker.offset)
			pitch += (idle.Pitch or 0) * wave
			yaw += (idle.Yaw or 0) * wave
			roll += (idle.Roll or 0) * wave
		end
		local part = if parts then parts[limb.name] else nil
		if part and gesture then
			local offset, done = MobMotions.Sample(part, gesture.windUp, now - gesture.start)
			pitch += offset.Pitch
			yaw += offset.Yaw
			roll += offset.Roll
			finished = finished and done
		end
		limb.motor.Transform = CFrame.new(0, lift, 0)
			* CFrame.Angles(0, math.rad(yaw), 0)
			* CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
	end
	return finished
end

local function watch(tag: string)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance :: Model)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
		add(instance :: Model)
	end)
end

function MobGaitController.Start(_self: any)
	watch("Enemy")
	watch("Creature") -- compañeros: solo caminan y respiran

	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		for model, walker in walkers do
			if not model.Parent then
				walkers[model] = nil
				continue
			end
			local velocity = walker.root.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			local gait = walker.gait
			local lift, roll, pitch = 0, 0, 0
			if speed > MOVING_SPEED and walker.rig then
				-- Con patas propias el cuerpo va a su ritmo y no cabecea: moverlo
				-- de más arrastraría el pie apoyado.
				local step = math.sin(walker.cycle * math.pi * 2)
				lift = math.abs(step) * gait.bob * walker.height * 0.5
				roll = step * gait.roll * 0.25
			elseif speed > MOVING_SPEED then
				walker.phase += dt * speed * gait.stride
				local step = math.sin(walker.phase * math.pi)
				lift = math.abs(step) * gait.bob * walker.height
				roll = step * gait.roll
				pitch = math.cos(walker.phase * math.pi * 2) * gait.pitch
			else
				lift = math.sin(now * BREATH_SPEED + walker.offset) * gait.breath * walker.height
			end
			local pose = CFrame.new(0, lift, 0) * CFrame.Angles(pitch, 0, roll)
			local camera = workspace.CurrentCamera
			local near = camera and (walker.root.Position - camera.CFrame.Position).Magnitude <= LIMB_DISTANCE
			local limbsDone = if near then moveLimbs(walker, speed, dt, now) else true
			local motion = walker.motion
			if motion then
				local offset, done = MobMotions.Sample(motion.def, motion.windUp, now - motion.start)
				if motion.def.Hold then
					pose = CFrame.identity -- muerto: ya no respira
				end
				pose = CFrame.new(0, offset.Y * walker.height, offset.Z * walker.height)
					* CFrame.Angles(0, math.rad(offset.Yaw), 0)
					* CFrame.Angles(math.rad(offset.Pitch), 0, math.rad(offset.Roll))
					* pose
				if done and limbsDone then
					walker.motion = nil
				end
			end
			walker.motor.Transform = pose
		end
	end)
end

return MobGaitController
