--!strict
-- Brazos que sostienen un arma de dos manos: a partir de dónde está la
-- empuñadura y hacia dónde apunta la hoja, calcula el giro de hombro, codo y
-- muñeca de los dos brazos. Trabaja en el espacio del torso, con los marcos de
-- las articulaciones (sirve para Motor6D y AnimationConstraint).

type Joint = AnimationConstraint | Motor6D

local ArmReach = {}

-- Hacia dónde apunta el codo derecho: afuera, abajo y un poco atrás.
local POLE = Vector3.new(1, -0.9, 0.4)
local MIRROR = Vector3.new(-1, 1, 1)
-- Por dónde pasa el arma respecto del centro de la mano (GRIP_OFFSET de WeaponService).
local PALM = Vector3.new(0, -0.15, 0)

local function frames(joint: Joint): (CFrame?, CFrame?)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	local a, b = joint.Attachment0, joint.Attachment1
	return a and a.CFrame, b and b.CFrame
end

-- Marco con Y a lo largo del hueso y X como eje del codo.
local function boneFrame(along: Vector3, hinge: Vector3): CFrame
	local x = (hinge - along * hinge:Dot(along)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, along, x:Cross(along))
end

type Arm = { s0: CFrame, s1: CFrame, e0: CFrame, e1: CFrame, w0: CFrame, w1: CFrame, reach: number, pole: Vector3 }

local function armOf(joints: { [string]: Joint }, side: string): Arm?
	local shoulder, elbow, wrist = joints[`{side}Shoulder`], joints[`{side}Elbow`], joints[`{side}Wrist`]
	if not (shoulder and elbow and wrist) then
		return nil
	end
	local s0, s1 = frames(shoulder)
	local e0, e1 = frames(elbow)
	local w0, w1 = frames(wrist)
	if not (s0 and s1 and e0 and e1 and w0 and w1) then
		return nil
	end
	return {
		s0 = s0,
		s1 = s1,
		e0 = e0,
		e1 = e1,
		w0 = w0,
		w1 = w1,
		reach = (e0.Position - s1.Position).Magnitude + (w0.Position - e1.Position).Magnitude,
		pole = if side == "Right" then POLE else POLE * MIRROR,
	}
end

-- Giros del brazo para llevar la mano a `hand`, y dónde quedó de verdad (si no
-- alcanza, lo más cerca que puede).
local function solve(arm: Arm, hand: CFrame): (CFrame, CFrame, CFrame, CFrame)
	local upperBone = arm.e0.Position - arm.s1.Position
	local lowerBone = arm.w0.Position - arm.e1.Position
	local a, b = upperBone.Magnitude, lowerBone.Magnitude
	local toWrist = (hand * arm.w1).Position - arm.s0.Position
	local direction = if toWrist.Magnitude > 1e-3 then toWrist.Unit else -Vector3.yAxis
	local distance = math.clamp(toWrist.Magnitude, math.abs(a - b) + 0.05, a + b - 0.01)

	-- Codo: ley de cosenos, hacia el lado del polo.
	local side = arm.pole - direction * arm.pole:Dot(direction)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.yAxis
	local cos = math.clamp((a * a + distance * distance - b * b) / (2 * a * distance), -1, 1)
	local elbowPoint = direction * (a * cos) + side * (a * math.sqrt(1 - cos * cos))
	local upper = elbowPoint.Unit
	local lower = (direction * distance - elbowPoint).Unit
	local hinge = upper:Cross(lower)
	hinge = if hinge.Magnitude > 1e-3 then hinge.Unit else side:Cross(direction)

	local upperTurn = boneFrame(upper, hinge) * boneFrame(upperBone.Unit, Vector3.xAxis):Inverse()
	local lowerTurn = boneFrame(lower, hinge) * boneFrame(lowerBone.Unit, Vector3.xAxis):Inverse()
	local wristAt = arm.s0.Position + direction * distance
	local reached = hand.Rotation + (wristAt - hand.Rotation * arm.w1.Position)
	return arm.s0.Rotation:Inverse() * upperTurn * arm.s1.Rotation,
		arm.e0.Rotation:Inverse() * upperTurn:Inverse() * lowerTurn * arm.e1.Rotation,
		arm.w0.Rotation:Inverse() * lowerTurn:Inverse() * hand.Rotation * arm.w1.Rotation,
		reached
end

-- Mano con el arma hacia `blade` y el dorso del lado de su hombro.
local function handTurn(blade: Vector3, toShoulder: Vector3): CFrame
	local y = toShoulder - blade * toShoulder:Dot(blade)
	y = if y.Magnitude > 1e-3 then y.Unit else Vector3.xAxis
	return CFrame.fromMatrix(Vector3.zero, y:Cross(-blade), y, -blade)
end

-- `grip`: mano derecha desde el medio de los hombros, en largos de brazo.
-- `aim`: hoja, en radianes (X hacia arriba, Y hacia la izquierda).
-- `spread`: cuántos studs más atrás agarra la izquierda (negativo, adelante).
-- `level`: el arma no se ladea (el dorso de las manos, hacia arriba).
-- Devuelve el giro de cada articulación, o nil si falta alguna.
function ArmReach.Hold(
	joints: { [string]: Joint },
	grip: Vector3,
	aim: Vector3,
	spread: number,
	level: boolean?
): { [string]: CFrame }?
	local right, left = armOf(joints, "Right"), armOf(joints, "Left")
	if not (right and left) then
		return nil
	end
	local middle = (right.s0.Position + left.s0.Position) / 2
	local point = middle + grip * right.reach
	local blade = (CFrame.Angles(0, aim.Y, 0) * CFrame.Angles(aim.X, 0, 0)).LookVector

	local result = {}
	local rightHand = handTurn(blade, if level then Vector3.yAxis else right.s0.Position - point) + point
	local rightAt
	result.RightShoulder, result.RightElbow, result.RightWrist, rightAt = solve(right, rightHand)

	local held = rightAt * PALM - blade * spread
	local leftTurn = handTurn(blade, if level then Vector3.yAxis else left.s0.Position - held)
	result.LeftShoulder, result.LeftElbow, result.LeftWrist = solve(left, leftTurn + (held - leftTurn * PALM))
	return result
end

return ArmReach
