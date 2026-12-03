--!strict
-- Paso y gestos de los mobs con cuerpo sin rig (lobo, araña, escorpión, gólem): no tienen
-- rig R15, así que no hay animación que reproducir. El cuerpo cuelga de la raíz
-- por un Motor6D "BodyMotor" y aquí se le mueve el Transform cada frame:
-- al caminar sube y baja y se balancea según la velocidad, quieto respira, y
-- encima van los gestos de aviso, ataque, golpe recibido y muerte
-- (Data/MobMotions, `Play`). En los mobs con rig R15 (sin `Gait`), `Play` hace
-- el mismo gesto con su pose (Data/Poses, por el Poser); quieto y caminar los
-- reproduce el servidor (server/Mobs/Bodies).
-- Todo visual; el cuerpo lo arma el servidor (server/Mobs/Bodies, atributo `Gait`).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MobMotions = require(ReplicatedStorage.Shared.Data.MobMotions)
local Poser = require(script.Parent.Parent.Feedback.Poser)

-- Por tipo de paso: pasos por stud recorrido, alto del rebote (fracción del
-- tamaño del cuerpo), balanceo de lado y cabeceo (radianes) y respiración.
local GAITS = {
	Quad = { stride = 0.9, bob = 0.035, roll = 0.05, pitch = 0.03, breath = 0.012 },
	Spider = { stride = 1.3, bob = 0.025, roll = 0.04, pitch = 0.02, breath = 0.01 },
	Heavy = { stride = 0.45, bob = 0.03, roll = 0.07, pitch = 0.02, breath = 0.01 },
	-- Saco, raíz o vasija: no camina.
	Still = { stride = 0, bob = 0, roll = 0, pitch = 0, breath = 0.008 },
}
local MOVING_SPEED = 0.5
local BREATH_SPEED = 2

type Walker = {
	model: Model,
	root: BasePart,
	motor: Motor6D,
	motion: { def: MobMotions.Motion, windUp: number, start: number }?,
	height: number,
	gait: typeof(GAITS.Quad),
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
	walkers[model] = {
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
	walker.motion = { def = def, windUp = windUp or 0, start = os.clock() }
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

function MobGaitController.Start(_self: any)
	for _, instance in CollectionService:GetTagged("Enemy") do
		add(instance :: Model)
	end
	CollectionService:GetInstanceAddedSignal("Enemy"):Connect(function(instance)
		add(instance :: Model)
	end)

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
			if speed > MOVING_SPEED then
				walker.phase += dt * speed * gait.stride
				local step = math.sin(walker.phase * math.pi)
				lift = math.abs(step) * gait.bob * walker.height
				roll = step * gait.roll
				pitch = math.cos(walker.phase * math.pi * 2) * gait.pitch
			else
				lift = math.sin(now * BREATH_SPEED + walker.offset) * gait.breath * walker.height
			end
			local pose = CFrame.new(0, lift, 0) * CFrame.Angles(pitch, 0, roll)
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
				if done then
					walker.motion = nil
				end
			end
			walker.motor.Transform = pose
		end
	end)
end

return MobGaitController
