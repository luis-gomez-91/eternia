--!strict
-- Bestia del Ranger de Bestias (PLAN.md, "Ranger: sus 3 ramas"): un lobo
-- compañero que sigue al jugador y muerde a lo último que él atacó (lo suelta
-- si el jugador deja de atacar 5 s). Hay una por
-- jugador; Llamar bestia la crea (o la trae de vuelta) y desaparece si el
-- jugador muere, cambia de clase o deja la rama.
--
-- Por ahora no recibe daño ni la atacan los mobs (no lleva la etiqueta Enemy ni
-- es un jugador): es parte del daño del Ranger, no un objetivo más. Si se le da
-- vida, se decide con los jefes de la Fase 3.
--
-- Qué hace cada mordida lo decide CombatService (con las stats y pasivas del
-- dueño) por los ganchos de Pets.Start; aquí solo están el cuerpo y el andar.
-- El atributo HasPet del jugador le dice al cliente que puede usar la Orden de
-- ataque.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Targeting = require(ReplicatedStorage.Shared.Targeting)
local Bodies = require(script.Parent.Parent.Mobs.Bodies)

local Pets = {}

export type Hooks = {
	-- Si el jugador todavía puede tener la bestia (vivo, Ranger de Bestias).
	keep: (player: Player) -> boolean,
	-- Muerde a `enemy`; devuelve los segundos hasta la próxima mordida.
	bite: (player: Player, enemy: Model) -> number,
}

type Pet = {
	owner: Player,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	target: Model?,
	orderedAt: number, -- os.clock() de la última vez que el dueño atacó
	nextBite: number, -- os.clock() de la próxima mordida
}

local THINK_INTERVAL = 0.2
local WALK_SPEED = 26 -- más rápido que el jugador (16) para alcanzarlo
local BITE_REACH = 3 -- studs desde el borde del objetivo
local FOLLOW_OFFSET = CFrame.new(3.5, 0, 3) -- detrás y a la derecha del dueño
local FOLLOW_SLACK = 4 -- no se mueve si ya está así de cerca de su lugar
local TELEPORT_DISTANCE = 60 -- más lejos del dueño, aparece a su lado
local LEASH = 45 -- deja al objetivo si está más lejos que esto del dueño
-- Deja al objetivo si el dueño lleva este tiempo sin atacar: si no, seguiría
-- mordiendo sola (al muñeco, para siempre) y el dueño no saldría de combate.
local IDLE_RELEASE = 5
local SCALE = 0.85

-- Colores de compañero, distintos del lobo gris enemigo: pelaje leonado y
-- collar mostaza del Ranger.
local FUR = Color3.fromRGB(176, 132, 82)
local FUR_DARK = Color3.fromRGB(112, 80, 50)
local DARK_PARTS = {
	Snout = true,
	LeftEar = true,
	RightEar = true,
	Tail = true,
	FrontLeftLeg = true,
	FrontRightLeg = true,
	BackLeftLeg = true,
	BackRightLeg = true,
}

local pets: { [Player]: Pet } = {}
local folder: Folder? = nil

local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local existing = workspace:FindFirstChild("Pets")
	if existing and existing:IsA("Folder") then
		folder = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Pets"
	created.Parent = workspace
	folder = created
	return created
end

local function ownerRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Punto del suelo al lado del dueño, mirando hacia donde mira él.
local function besideOwner(root: BasePart): CFrame
	local flat = root.CFrame * FOLLOW_OFFSET
	local ground = flat.Position - Vector3.new(0, root.Size.Y / 2 + 2, 0)
	return CFrame.lookAt(ground, ground + root.CFrame.LookVector * Vector3.new(1, 0, 1))
end

local function build(player: Player, at: CFrame): Pet
	local body = Bodies.Build("Wolf", at)
	local model = body.model
	model.Name = `Beast_{player.UserId}`
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= body.root and part.Material ~= Enum.Material.Neon then
			part.Color = if DARK_PARTS[part.Name] then FUR_DARK else FUR
		end
	end
	-- Collar mostaza en el cuello.
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local collar = Instance.new("Part")
		collar.Name = "Collar"
		collar.Size = Vector3.new(1.7, 0.35, 0.5)
		collar.CFrame = head.CFrame * CFrame.new(0, -0.55, 0.75)
		collar.Color = Classes.Ranger.Color
		collar.Material = Enum.Material.SmoothPlastic
		collar.CanCollide = false
		collar.CanTouch = false
		collar.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body.root
		weld.Part1 = collar
		weld.Parent = collar
		collar.Parent = model
	end
	body.humanoid.WalkSpeed = WALK_SPEED
	model:SetAttribute("Owner", player.UserId)
	model:ScaleTo(SCALE)
	model.Parent = getFolder()
	-- Para que la mueva el servidor (si no, el cliente más cercano la "posee").
	body.root:SetNetworkOwner(nil)
	return {
		owner = player,
		model = model,
		root = body.root,
		humanoid = body.humanoid,
		target = nil,
		orderedAt = 0,
		nextBite = 0,
	}
end

function Pets.Get(player: Player): Model?
	local pet = pets[player]
	return if pet then pet.model else nil
end

function Pets.Remove(player: Player)
	local pet = pets[player]
	if pet then
		pets[player] = nil
		pet.model:Destroy()
	end
	player:SetAttribute("HasPet", nil)
end

-- Crea la bestia al lado del jugador (o la trae, si ya tiene una). Devuelve su modelo.
function Pets.Summon(player: Player): Model?
	local root = ownerRoot(player)
	if not root then
		return nil
	end
	local pet = pets[player]
	if pet and pet.model.Parent then
		pet.model:PivotTo(besideOwner(root) * CFrame.new(0, pet.root.Size.Y, 0))
		return pet.model
	end
	pet = build(player, besideOwner(root))
	pets[player] = pet
	player:SetAttribute("HasPet", true)
	return pet.model
end

-- La bestia pasa a atacar a `enemy` (lo último que atacó el dueño).
function Pets.SetTarget(player: Player, enemy: Model)
	local pet = pets[player]
	if pet then
		pet.target = enemy
		pet.orderedAt = os.clock()
	end
end

-- Orden de ataque: la bestia salta al lado del objetivo y lo ataca.
function Pets.Leap(player: Player, enemy: Model)
	local pet = pets[player]
	if not pet then
		return
	end
	pet.target = enemy
	pet.orderedAt = os.clock()
	local center = enemy:GetPivot().Position
	local from = pet.root.Position
	local offset = (from - center) * Vector3.new(1, 0, 1)
	local direction = if offset.Magnitude > 0.1 then offset.Unit else Vector3.zAxis
	local spot = center + direction * (Targeting.Radius(enemy) + BITE_REACH - 0.5)
	spot = Vector3.new(spot.X, from.Y, spot.Z)
	pet.model:PivotTo(CFrame.lookAt(spot, Vector3.new(center.X, spot.Y, center.Z)))
end

-- Distancia de la bestia del jugador a un punto (nil si no tiene).
function Pets.DistanceTo(player: Player, position: Vector3): number?
	local pet = pets[player]
	return if pet then ((pet.root.Position - position) * Vector3.new(1, 0, 1)).Magnitude else nil
end

local function think(pet: Pet, hooks: Hooks)
	local player = pet.owner
	local root = ownerRoot(player)
	if not root or not pet.model.Parent or not hooks.keep(player) then
		Pets.Remove(player)
		return
	end
	local position = pet.root.Position
	if ((position - root.Position) * Vector3.new(1, 0, 1)).Magnitude > TELEPORT_DISTANCE then
		pet.model:PivotTo(besideOwner(root) * CFrame.new(0, pet.root.Size.Y, 0))
		pet.target = nil
		return
	end
	local target = pet.target
	if
		target
		and (
			not Targeting.IsAlive(target)
			or os.clock() - pet.orderedAt > IDLE_RELEASE
			or ((target:GetPivot().Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude > LEASH
		)
	then
		pet.target = nil
		target = nil
	end
	if not target then
		local spot = (root.CFrame * FOLLOW_OFFSET).Position
		if ((spot - position) * Vector3.new(1, 0, 1)).Magnitude > FOLLOW_SLACK then
			pet.humanoid:MoveTo(spot)
		end
		return
	end
	local center = target:GetPivot().Position
	local offset = (center - position) * Vector3.new(1, 0, 1)
	local gap = offset.Magnitude - Targeting.Radius(target)
	if gap > BITE_REACH then
		pet.humanoid:MoveTo(center - offset.Unit * (Targeting.Radius(target) + BITE_REACH - 1))
		return
	end
	pet.humanoid:MoveTo(position) -- quieta mientras muerde
	if offset.Magnitude > 0.1 then
		pet.root.CFrame = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
	end
	local now = os.clock()
	if now >= pet.nextBite then
		pet.nextBite = now + hooks.bite(player, target)
	end
end

function Pets.Start(hooks: Hooks)
	Players.PlayerRemoving:Connect(Pets.Remove)
	task.spawn(function()
		while true do
			task.wait(THINK_INTERVAL)
			for _, pet in pets do
				think(pet, hooks)
			end
		end
	end)
end

return Pets
