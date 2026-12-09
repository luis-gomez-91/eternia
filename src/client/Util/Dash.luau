--!strict
-- Mueve al personaje en línea recta a velocidad fija durante un tiempo.
-- Solo horizontal: la vertical queda libre para la gravedad, salvo con
-- `height`, que lo lleva en arco: sube esa altura y baja al terminar.
-- Lo usan esquivar y las habilidades de desplazamiento (Embestida, Fénix).

local RunService = game:GetService("RunService")

local FLAT = Vector3.new(1, 0, 1)

local Dash = {}

-- Devuelve false si no hay dirección válida. `onDone` se llama al terminar.
function Dash.Start(
	root: BasePart,
	direction: Vector3,
	speed: number,
	duration: number,
	onDone: (() -> ())?,
	height: number?
): boolean
	local flat = direction * FLAT
	if flat.Magnitude < 1e-3 or duration <= 0 then
		return false
	end
	flat = flat.Unit

	local attachment = Instance.new("Attachment")
	attachment.Name = "DashAttachment"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "DashVelocity"
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	velocity.PrimaryTangentAxis = Vector3.xAxis
	velocity.SecondaryTangentAxis = Vector3.zAxis
	velocity.PlaneVelocity = Vector2.new(flat.X, flat.Z) * speed
	velocity.MaxForce = math.huge
	velocity.Parent = root

	-- En arco: velocidad vertical de una parábola que vuelve a su altura al final.
	local arc: RBXScriptConnection? = nil
	if height and height > 0 then
		local rise = 4 * height / duration
		local startedAt = os.clock()
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		local function step()
			local t = math.min(os.clock() - startedAt, duration) / duration
			velocity.VectorVelocity = flat * speed + Vector3.new(0, rise * (1 - 2 * t), 0)
		end
		step()
		arc = RunService.Heartbeat:Connect(step)
	end

	task.delay(duration, function()
		if arc then
			arc:Disconnect()
		end
		velocity:Destroy()
		attachment:Destroy()
		-- Frena el arrastre para que no patine al terminar.
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		end
		if onDone then
			onDone()
		end
	end)
	return true
end

return Dash
