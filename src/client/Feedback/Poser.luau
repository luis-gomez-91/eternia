--!strict
-- Reproduce las poses provisorias de Data/Poses sobre cualquier personaje R15.
-- Cada frame, en PreSimulation (después de que el Animator escribe), multiplica
-- el giro de la pose sobre el Transform de cada articulación. Funciona con
-- AnimationConstraint (rig nuevo) y con Motor6D.
--
-- Un personaje con postura (Data/Stances) además mantiene los brazos en guardia:
-- la pose los saca de ahí y los devuelve. Con un arma de dos manos, los dos brazos
-- siguen a la empuñadura (ArmReach).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Poses = require(ReplicatedStorage.Shared.Data.Poses)
local Stances = require(ReplicatedStorage.Shared.Data.Stances)
local ArmReach = require(script.Parent.ArmReach)

type Joint = AnimationConstraint | Motor6D

-- Pista de una articulación: momentos y giros (radianes), con 0 al principio y al
-- final (o la última clave, si la pose se queda). La bajada del cuerpo (`Sink`)
-- va en su propia pista, SINK, con el valor en X, y se aplica a "Root".
type Track = { times: { number }, angles: { Vector3 } }

local SINK = "@Sink"
local GRIP = "@Grip"
local BLADE = "@Blade"

type Playing = {
	tracks: { [string]: Track },
	duration: number,
	speed: number,
	start: number,
	-- Ataques de mobs: el tramo hasta `strike` se estira a `windUp` segundos
	-- (el aviso) y el resto va a velocidad normal.
	windUp: number?,
	strike: number,
	hold: boolean,
	hip: number,
	joints: { [string]: Joint },
	own: boolean, -- pose propia de la postura: mueve también lo que ella fija
}

type Standing = {
	def: Stances.StanceDef,
	held: { [string]: CFrame },
	joints: { [string]: Joint },
	humanoid: Humanoid?,
	nextScan: number,
	grip: Vector3, -- con arma de dos manos: empuñadura y hoja en guardia
	blade: Vector3,
}

-- Cuánto de la animación normal (respirar, balancear los brazos) queda en guardia.
local STANCE_SWAY = 0.15
local SCAN_INTERVAL = 0.5
local ARM_JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }

-- Si el Animator no escribió este frame (p. ej. está lejos y se salta frames),
-- se reusa la base anterior para no sumar el giro dos veces.
local lastBase: { [Joint]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local lastWritten: { [Joint]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

local Poser = {}

local trackCache: { [string]: { [string]: Track } } = {}
local playing: { [Model]: Playing } = {}
local standing: { [Model]: Standing } = {}

local function buildTracks(pose: Poses.PoseDef): { [string]: Track }
	local tracks: { [string]: Track } = {}
	local function add(name: string, time: number, value: Vector3)
		local track = tracks[name]
		if not track then
			track = { times = { 0 }, angles = { Vector3.zero } }
			tracks[name] = track
		end
		table.insert(track.times, time)
		table.insert(track.angles, value)
	end
	for _, key in pose.Keys do
		for jointName, angles in key.Joints do
			add(jointName, key.Time, Vector3.new(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3])))
		end
		if key.Sink then
			add(SINK, key.Time, Vector3.new(key.Sink, 0, 0))
		end
		-- Los extremos en 0 no se usan: `holdAt` parte de la guardia y vuelve a ella.
		if key.Grip and key.Blade then
			add(GRIP, key.Time, Vector3.new(key.Grip[1], key.Grip[2], key.Grip[3]))
			add(BLADE, key.Time, Vector3.new(math.rad(key.Blade[1]), math.rad(key.Blade[2]), 0))
		end
	end
	for _, track in tracks do
		table.insert(track.times, pose.Duration)
		table.insert(track.angles, if pose.Hold then track.angles[#track.angles] else Vector3.zero)
	end
	return tracks
end

local function getTracks(poseId: string): { [string]: Track }?
	local cached = trackCache[poseId]
	if cached then
		return cached
	end
	local pose = Poses[poseId]
	if not pose then
		return nil
	end
	local tracks = buildTracks(pose)
	trackCache[poseId] = tracks
	return tracks
end

local function sample(track: Track, t: number): Vector3
	local times = track.times
	for i = 2, #times do
		if t <= times[i] then
			local span = times[i] - times[i - 1]
			local alpha = if span > 0 then (t - times[i - 1]) / span else 1
			-- Suavizado de entrada y salida.
			alpha = alpha * alpha * (3 - 2 * alpha)
			return track.angles[i - 1]:Lerp(track.angles[i], alpha)
		end
	end
	return Vector3.zero
end

local function findJoints(character: Model, tracks: { [string]: Track }): { [string]: Joint }
	local joints: { [string]: Joint } = {}
	for _, descendant in character:GetDescendants() do
		local named = tracks[descendant.Name] or (descendant.Name == "Root" and tracks[SINK])
		if (descendant:IsA("AnimationConstraint") or descendant:IsA("Motor6D")) and named then
			joints[descendant.Name] = descendant :: any
		end
	end
	return joints
end

local function start(character: Model, poseId: string, speed: number, windUp: number?): boolean
	local tracks = getTracks(poseId)
	if not tracks then
		warn(`[Poser] Pose desconocida: {poseId}`)
		return false
	end
	local pose = Poses[poseId]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local stance = standing[character]
	local own = false
	if stance then
		for _, id in stance.def.Poses do
			own = own or id == poseId
		end
	end
	playing[character] = {
		tracks = tracks,
		duration = pose.Duration,
		speed = speed,
		start = os.clock(),
		windUp = windUp,
		strike = pose.Strike or 0,
		hold = pose.Hold == true,
		hip = if humanoid then humanoid.HipHeight else 2,
		joints = findJoints(character, tracks),
		own = own,
	}
	return true
end

-- Empieza una pose en el personaje. Reemplaza la que estuviera sonando. Con
-- postura puede tener su propia versión, por la señal o por la pose.
function Poser.Play(character: Model, poseId: string, speed: number?, cueId: string?)
	local stance = standing[character]
	local own = stance and (stance.def.Poses[cueId or ""] or stance.def.Poses[poseId])
	start(character, own or poseId, speed or 1)
end

-- Pone (o quita, con nil) la postura de un personaje (Data/Stances).
function Poser.SetStance(character: Model, stanceId: string?)
	local def = if stanceId then Stances.Defs[stanceId] else nil
	if not def then
		standing[character] = nil
		return
	end
	local held = {}
	for name, angles in def.Joints do
		held[name] = CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
	end
	local hold = def.Hold
	standing[character] = {
		def = def,
		held = held,
		joints = {},
		humanoid = character:FindFirstChildOfClass("Humanoid"),
		nextScan = 0,
		grip = if hold then Vector3.new(hold.Grip[1], hold.Grip[2], hold.Grip[3]) else Vector3.zero,
		blade = if hold then Vector3.new(math.rad(hold.Blade[1]), math.rad(hold.Blade[2]), 0) else Vector3.zero,
	}
end

-- Pose de un ataque de mob: su `Strike` cae a los `windUp` segundos, cuando
-- pega el servidor; antes se estira o se acorta, después va a ritmo normal.
-- Sin `Strike` (golpe recibido, muerte) corre a velocidad normal.
function Poser.PlayTimed(character: Model, poseId: string, windUp: number)
	start(character, poseId, 1, windUp)
end

-- Corta la pose: las articulaciones vuelven a lo que dice el Animator.
function Poser.Stop(character: Model)
	playing[character] = nil
end

-- ¿Hay una pose en curso? (un golpe recibido no corta un ataque)
function Poser.IsPlaying(character: Model): boolean
	return playing[character] ~= nil
end

-- Momento de la pose a los `elapsed` segundos de empezar.
local function poseTime(entry: Playing, elapsed: number): number
	local windUp = entry.windUp
	if windUp and entry.strike > 0 then
		if elapsed < windUp then
			return elapsed / windUp * entry.strike
		end
		return entry.strike + (elapsed - windUp)
	end
	return elapsed * entry.speed
end

-- Lo que dejó el Animator en la articulación, sin lo que se le sumó aquí.
local function baseOf(joint: Joint): CFrame
	local current = joint.Transform
	-- El Transform vuelve redondeado: se compara con margen, o una pose
	-- que se queda (muerte) se sumaría a sí misma cada frame.
	local last = lastWritten[joint]
	return if last and current:FuzzyEq(last, 1e-3) then lastBase[joint] else current
end

local function write(joint: Joint, base: CFrame, value: CFrame)
	joint.Transform = value
	lastBase[joint] = base
	lastWritten[joint] = value
end

-- Cuánto manda la pose sobre la guardia (0 a 1): todo entre su primera y su
-- última clave.
local function takeover(track: Track, t: number): number
	local times = track.times
	local first, last, finish = times[2], times[#times - 1], times[#times]
	local alpha = 1
	if t < first then
		alpha = t / first
	elseif t > last then
		alpha = if finish > last then (finish - t) / (finish - last) else 0
	end
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

local function apply(entry: Playing, t: number, stance: Standing?)
	if entry.hold then
		t = math.min(t, entry.duration)
	end
	for jointName, joint in entry.joints do
		if not joint.Parent or (stance and stance.held[jointName]) then
			continue
		end
		local base = baseOf(joint)
		local track = entry.tracks[jointName]
		local inside = t < entry.duration or entry.hold
		local angles = if track and inside then sample(track, t) else Vector3.zero
		local sinkTrack = if jointName == "Root" then entry.tracks[SINK] else nil
		local sink = if sinkTrack and inside then sample(sinkTrack, t).X else 0
		write(joint, base, CFrame.new(0, -sink * entry.hip, 0) * CFrame.Angles(angles.X, angles.Y, angles.Z) * base)
	end
end

-- Las articulaciones de la postura: en guardia, o donde las lleve la pose.
local function applyStance(stance: Standing, entry: Playing?, t: number)
	for jointName, held in stance.held do
		local joint = stance.joints[jointName]
		if not joint or not joint.Parent then
			continue
		end
		local base = baseOf(joint)
		local value = held:Lerp(base, STANCE_SWAY)
		local locked = stance.def.Locked
		local track = entry and entry.tracks[jointName]
		if entry and track and t < entry.duration and (entry.own or not (locked and locked[jointName])) then
			local angles = sample(track, t)
			value = CFrame.Angles(angles.X, angles.Y, angles.Z) * value:Lerp(CFrame.identity, takeover(track, t))
		end
		write(joint, base, value)
	end
end

-- Las piezas llegan de a poco y cambian con la apariencia: se buscan cada tanto.
local function scan(character: Model, stance: Standing, now: number)
	if now < stance.nextScan then
		return
	end
	stance.nextScan = now + SCAN_INTERVAL
	stance.humanoid = character:FindFirstChildOfClass("Humanoid")
	for _, name in ARM_JOINTS do
		local joint = stance.joints[name]
		if not joint or not joint:IsDescendantOf(character) then
			local found = character:FindFirstChild(name, true)
			stance.joints[name] = if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint"))
				then found
				else nil :: any
		end
	end
end

-- Trepando, nadando, sentado o muerto, los brazos son de la animación.
local function canStand(stance: Standing): boolean
	local humanoid = stance.humanoid
	if not humanoid or humanoid.Health <= 0 or humanoid.Sit then
		return false
	end
	local state = humanoid:GetState()
	return state ~= Enum.HumanoidStateType.Swimming and state ~= Enum.HumanoidStateType.Climbing
end

-- Valor de la pista en `t`, partiendo de `rest` y volviendo a él al final.
local function holdAt(entry: Playing?, name: string, t: number, rest: Vector3): Vector3
	local track = entry and entry.tracks[name]
	if not entry or not track or t >= entry.duration then
		return rest
	end
	local times, values = track.times, track.angles
	local first, last = 2, #times - 1
	if t < times[first] then
		return rest:Lerp(values[first], takeover(track, t))
	elseif t > times[last] then
		return rest:Lerp(values[last], takeover(track, t))
	end
	return sample(track, t)
end

local function holdWeapon(stance: Standing, entry: Playing?, t: number)
	local hold = stance.def.Hold
	if not hold then
		return
	end
	local grip = holdAt(entry, GRIP, t, stance.grip)
	local blade = holdAt(entry, BLADE, t, stance.blade)
	for name, value in ArmReach.Hold(stance.joints, grip, blade, hold.Spread, hold.Level) or {} do
		local joint = stance.joints[name]
		write(joint, baseOf(joint), value)
	end
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for character, stance in standing do
		if not character.Parent then
			standing[character] = nil
			continue
		end
		scan(character, stance, now)
	end
	for character, entry in playing do
		if not character.Parent then
			playing[character] = nil
			continue
		end
		local stance = standing[character]
		if stance and not canStand(stance) then
			stance = nil :: any
		end
		apply(entry, poseTime(entry, now - entry.start), stance)
	end
	for character, stance in standing do
		if canStand(stance) then
			local entry = playing[character]
			local t = if entry then poseTime(entry, now - entry.start) else 0
			applyStance(stance, entry, t)
			holdWeapon(stance, entry, t)
		end
	end
	for character, entry in playing do
		if poseTime(entry, now - entry.start) >= entry.duration and not entry.hold then
			playing[character] = nil -- el último frame ya dejó todo en 0
		end
	end
end)

return Poser
