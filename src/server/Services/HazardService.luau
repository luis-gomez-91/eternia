--!strict
-- Zonas que se quedan en el suelo (Data/Hazards): cepos, charcos y franjas.
-- Las pone un ataque de mob (`Linger`) o una sala de mazmorra, y este servicio
-- las dibuja (piezas del servidor, que todos ven), cobra el daño y las quita.
-- El servidor decide todo: el cliente solo ve las piezas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hazards = require(ReplicatedStorage.Shared.Data.Hazards)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Status = require(script.Parent.Parent.Combat.Status)
local DamageService = require(script.Parent.DamageService)

export type Spec = {
	Kind: Hazards.Kind,
	Position: Vector3, -- centro (en la altura del que la pone; se pega al suelo)
	Radius: number?, -- Trap, Pool
	Direction: Vector3?, -- Strip: a lo largo (unitaria, en el plano)
	Length: number?, -- Strip
	Width: number?, -- Strip
	Arm: number?, -- segundos de aviso antes de que cobre
	Life: number, -- segundos que dura una vez armada
	Damage: number?, -- golpe del cepo o de la franja
	Dps: number?, -- Pool: daño por segundo
	Slow: number?, -- Pool: fracción de velocidad que quita a los que están dentro (arena movediza)
	Root: number?, -- segundos inmovilizado al que toca (cepo, franja)
	Impact: string?,
	Color: Color3?,
	Group: any?, -- para quitarlas juntas (el jefe que las puso, la sala)
	Level: number?, -- nivel de quien la puso, para la diferencia de nivel (en mazmorras, nil)
	Source: Model?, -- quien las puso (el daño cuenta como suyo)
	Mobs: boolean?, -- el cepo también atrapa mobs (los lobos de Gruñón)
	MobRoot: number?, -- segundos que inmoviliza a un mob
	Push: number?, -- Strip: empuja a los que golpea a lo largo de `Direction` (studs/s)
	Merge: { Radius: number, Life: number }?, -- Pool: al tocar otro charco igual forman uno solo (difícil)
	PushAway: Vector3?, -- Strip: empuja hacia afuera de este punto en vez de a lo largo
}

type Zone = {
	spec: Spec,
	part: BasePart,
	armAt: number,
	endsAt: number,
	armed: boolean,
	nextTick: number,
}

local MAX_HEIGHT_DIFF = 8
local WARN_COLOR = Color3.fromRGB(255, 70, 60)
local TRAP_COLOR = Color3.fromRGB(150, 50, 45)
local POOL_COLOR = Color3.fromRGB(120, 200, 60)

-- Empuje: algo hacia arriba para que se note (igual que en MobService).
local PUSH_LIFT = 0.35

local HazardService = {}

local zones: { [Zone]: true } = {}
local folder: Folder
-- Quién devuelve los mobs vivos cerca (lo pone MobService: este módulo no lo
-- requiere para no hacer un ciclo).
local mobSource: ((position: Vector3, radius: number) -> { Model })? = nil

function HazardService.SetMobSource(source: (position: Vector3, radius: number) -> { Model })
	mobSource = source
end

local function ground(position: Vector3): number
	local params = RaycastParams.new()
	local ignore: { Instance } = { folder }
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(ignore, enemies)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(position + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	return if hit then hit.Position.Y else position.Y - 2.5
end

local function makePart(spec: Spec, y: number): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = WARN_COLOR
	part.Transparency = 0.55
	if spec.Kind == "Strip" then
		local length = spec.Length or 10
		local direction = spec.Direction or Vector3.xAxis
		-- La Z de la pieza va a lo largo de la franja.
		local center = Vector3.new(spec.Position.X, y + 0.12, spec.Position.Z)
		part.Size = Vector3.new(spec.Width or 5, 0.08, length)
		part.CFrame = CFrame.lookAt(center, center + direction)
	else
		local radius = spec.Radius or 3
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.08, radius * 2, radius * 2)
		part.CFrame = CFrame.new(spec.Position.X, y + 0.12, spec.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
	end
	part.Parent = folder
	return part
end

local remove: (zone: Zone) -> ()

function HazardService.Add(spec: Spec)
	local now = os.clock()
	-- Charcos de la Madre Araña en difícil: dos que se tocan forman uno grande.
	if spec.Kind == "Pool" and spec.Merge and spec.Radius then
		for other in zones do
			local otherSpec = other.spec
			if
				otherSpec.Merge
				and otherSpec.Kind == "Pool"
				and otherSpec.Group == spec.Group
				and otherSpec.Radius
				and Hazards.Touching(otherSpec.Position, otherSpec.Radius, spec.Position, spec.Radius)
			then
				remove(other)
				local merge = spec.Merge
				local merged = table.clone(spec)
				merged.Position = (spec.Position + otherSpec.Position) / 2
				merged.Radius = merge.Radius
				merged.Life = merge.Life
				merged.Merge = nil
				merged.Arm = 0
				merged.Color = Color3.fromRGB(70, 150, 40)
				HazardService.Add(merged)
				return
			end
		end
	end
	local arm = spec.Arm or 0
	local y = ground(spec.Position)
	local zone: Zone = {
		spec = spec,
		part = makePart(spec, y),
		armAt = now + arm,
		endsAt = now + arm + spec.Life,
		armed = false,
		nextTick = 0,
	}
	zones[zone] = true
end

remove = function(zone: Zone)
	zones[zone] = nil
	zone.part:Destroy()
end

-- Quita las zonas de un grupo (el jefe murió o reinició, la partida se acabó).
function HazardService.ClearGroup(group: any)
	for zone in zones do
		if zone.spec.Group == group then
			remove(zone)
		end
	end
end

function HazardService.Count(): number
	local count = 0
	for _ in zones do
		count += 1
	end
	return count
end

local function inside(spec: Spec, point: Vector3): boolean
	if spec.Kind == "Strip" then
		return Hazards.InStrip(
			spec.Position,
			spec.Direction or Vector3.xAxis,
			spec.Length or 10,
			spec.Width or 5,
			point
		)
	end
	return Hazards.InCircle(spec.Position, spec.Radius or 3, point)
end

-- Personajes vivos dentro de la zona.
local function victims(spec: Spec): { Model }
	local result = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			character
			and humanoid
			and humanoid.Health > 0
			and root
			and root:IsA("BasePart")
			and math.abs(root.Position.Y - spec.Position.Y) <= MAX_HEIGHT_DIFF
			and inside(spec, root.Position)
		then
			table.insert(result, character)
		end
	end
	return result
end

-- Diferencia de nivel entre quien puso la zona y el jugador.
local function levelScale(spec: Spec, character: Model): number
	local player = Players:GetPlayerFromCharacter(character)
	if not spec.Level or not player then
		return 1
	end
	return Progression.DamageTakenScale(spec.Level, Progression.LevelOf(player))
end

local function hit(spec: Spec, character: Model, amount: number)
	local dealt = 0
	if amount > 0 then
		dealt = DamageService.DamagePlayer(character, amount * levelScale(spec, character), spec.Impact, spec.Source)
	end
	local push = spec.Push
	local player = Players:GetPlayerFromCharacter(character)
	local body = character:FindFirstChild("HumanoidRootPart")
	if push and player and body and body:IsA("BasePart") and (dealt > 0 or amount <= 0) then
		local direction = spec.Direction or Vector3.xAxis
		if spec.PushAway then
			local away = Vector3.new(body.Position.X - spec.PushAway.X, 0, body.Position.Z - spec.PushAway.Z)
			direction = if away.Magnitude > 1e-3 then away.Unit else direction
		end
		Remotes.Event("Knockback"):FireClient(player, direction * push + Vector3.new(0, push * PUSH_LIFT, 0))
	end
	local root = spec.Root
	if root and root > 0 then
		-- Velocidad 0 (el cliente lee SlowUntil y SlowAmount del personaje).
		Status.Slow(character, 1, root)
	end
end

local function arm(zone: Zone)
	zone.armed = true
	local spec = zone.spec
	zone.part.Transparency = 0.45
	if spec.Kind == "Trap" then
		zone.part.Color = spec.Color or TRAP_COLOR
		zone.part.Transparency = 0.6
	elseif spec.Kind == "Pool" then
		zone.part.Color = spec.Color or POOL_COLOR
	else
		-- La franja pega una vez al llenarse y queda a la vista un instante.
		zone.part.Color = Color3.fromRGB(255, 190, 120)
		zone.part.Transparency = 0.3
		for _, character in victims(spec) do
			hit(spec, character, spec.Damage or 0)
		end
		zone.endsAt = os.clock() + Hazards.StripFlash
	end
end

local function trapMobs(spec: Spec): boolean
	if not spec.Mobs or not mobSource then
		return false
	end
	local sprung = false
	for _, model in mobSource(spec.Position, (spec.Radius or 3) + 1) do
		-- Ni el que puso el cepo ni ningún jefe quedan atrapados.
		if model ~= spec.Source and not model:GetAttribute("Boss") then
			Status.Root(model, spec.MobRoot or spec.Root or 2)
			sprung = true
		end
	end
	return sprung
end

local function step(zone: Zone, now: number)
	if now < zone.armAt then
		return
	end
	if not zone.armed then
		arm(zone)
		return
	end
	if now >= zone.endsAt then
		remove(zone)
		return
	end
	local spec = zone.spec
	if spec.Kind == "Trap" then
		local caught = victims(spec)
		local sprung = #caught > 0
		for _, character in caught do
			hit(spec, character, spec.Damage or 0)
		end
		if trapMobs(spec) then
			sprung = true
		end
		if sprung then
			remove(zone)
		end
	elseif spec.Kind == "Pool" and now >= zone.nextTick then
		zone.nextTick = now + Hazards.PoolTick
		for _, character in victims(spec) do
			if (spec.Slow or 0) > 0 then
				-- Un poco más que el intervalo, para que no parpadee al seguir dentro.
				Status.Slow(character, spec.Slow :: number, Hazards.PoolTick + 0.3)
			end
			if (spec.Dps or 0) > 0 then
				local amount = (spec.Dps :: number) * Hazards.PoolTick * levelScale(spec, character)
				DamageService.DamagePlayer(character, amount, spec.Impact, spec.Source)
			end
		end
	end
end

function HazardService:Start()
	local existing = workspace:FindFirstChild("Hazards")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Hazards"
	folder.Parent = workspace

	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulated += dt
		if accumulated < 0.1 then
			return
		end
		accumulated = 0
		local now = os.clock()
		for zone in zones do
			step(zone, now)
		end
	end)
end

return HazardService
