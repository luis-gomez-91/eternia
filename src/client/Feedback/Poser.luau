--!strict
-- Reproduce las poses provisorias de Data/Poses sobre cualquier personaje R15.
-- Cada frame, en PreSimulation (después de que el Animator escribe), multiplica
-- el giro de la pose sobre el Transform de cada articulación. Funciona con
-- AnimationConstraint (rig nuevo) y con Motor6D.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Poses = require(ReplicatedStorage.Shared.Data.Poses)

type Joint = AnimationConstraint | Motor6D

-- Pista de una articulación: momentos y giros (radianes), con 0 al principio y al
-- final (o la última clave, si la pose se queda). La bajada del cuerpo (`Sink`)
-- va en su propia pista, SINK, con el valor en X, y se aplica a "Root".
type Track = { times: { number }, angles: { Vector3 } }

local SINK = "@Sink"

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
	-- Si el Animator no escribió este frame (p. ej. está lejos y se salta frames),
	-- se reusa la base anterior para no sumar el giro dos veces.
	lastBase: { [Joint]: CFrame },
	lastWritten: { [Joint]: CFrame },
}

local Poser = {}

local trackCache: { [string]: { [string]: Track } } = {}
local playing: { [Model]: Playing } = {}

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
	local previous = playing[character]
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
		lastBase = if previous then previous.lastBase else {},
		lastWritten = if previous then previous.lastWritten else {},
	}
	return true
end

-- Empieza una pose en el personaje. Reemplaza la que estuviera sonando.
function Poser.Play(character: Model, poseId: string, speed: number?)
	start(character, poseId, speed or 1)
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

local function apply(entry: Playing, t: number)
	if entry.hold then
		t = math.min(t, entry.duration)
	end
	for jointName, joint in entry.joints do
		if not joint.Parent then
			continue
		end
		local current = joint.Transform
		-- El Transform vuelve redondeado: se compara con margen, o una pose
		-- que se queda (muerte) se sumaría a sí misma cada frame.
		local last = entry.lastWritten[joint]
		local base = if last and current:FuzzyEq(last, 1e-3) then entry.lastBase[joint] else current
		local track = entry.tracks[jointName]
		local inside = t < entry.duration or entry.hold
		local angles = if track and inside then sample(track, t) else Vector3.zero
		local sinkTrack = if jointName == "Root" then entry.tracks[SINK] else nil
		local sink = if sinkTrack and inside then sample(sinkTrack, t).X else 0
		local written = CFrame.new(0, -sink * entry.hip, 0) * CFrame.Angles(angles.X, angles.Y, angles.Z) * base
		joint.Transform = written
		entry.lastBase[joint] = base
		entry.lastWritten[joint] = written
	end
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for character, entry in playing do
		if not character.Parent then
			playing[character] = nil
			continue
		end
		local t = poseTime(entry, now - entry.start)
		apply(entry, t)
		if t >= entry.duration and not entry.hold then
			playing[character] = nil -- el último frame ya dejó todo en 0
		end
	end
end)

return Poser
