--!strict
-- Paso de los mobs con cuerpo de una sola malla (lobo, araña, gólem, goblins grandes): no tienen
-- rig R15, así que no hay animación que reproducir. El cuerpo cuelga de la raíz
-- por un Motor6D "BodyMotor" y aquí se le mueve el Transform cada frame:
-- al caminar sube y baja y se balancea según la velocidad, y quieto respira.
-- Todo visual; el cuerpo lo arma el servidor (server/Mobs/Bodies, atributo `Gait`).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

-- Por tipo de paso: pasos por stud recorrido, alto del rebote (fracción del
-- tamaño del cuerpo), balanceo de lado y cabeceo (radianes) y respiración.
local GAITS = {
	Quad = { stride = 0.9, bob = 0.035, roll = 0.05, pitch = 0.03, breath = 0.012 },
	Spider = { stride = 1.3, bob = 0.025, roll = 0.04, pitch = 0.02, breath = 0.01 },
	Biped = { stride = 0.7, bob = 0.03, roll = 0.06, pitch = 0.04, breath = 0.012 },
	Heavy = { stride = 0.45, bob = 0.03, roll = 0.07, pitch = 0.02, breath = 0.01 },
}
local MOVING_SPEED = 0.5
local BREATH_SPEED = 2

type Walker = {
	model: Model,
	root: BasePart,
	motor: Motor6D,
	base: CFrame,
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
		base = CFrame.identity,
		height = model:GetExtentsSize().Y,
		gait = gait,
		phase = 0,
		offset = math.random() * math.pi * 2, -- que no respiren todos a la vez
	}
	model.Destroying:Once(function()
		walkers[model] = nil
	end)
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
			walker.motor.Transform = CFrame.new(0, lift, 0) * CFrame.Angles(pitch, 0, roll)
		end
	end)
end

return MobGaitController
