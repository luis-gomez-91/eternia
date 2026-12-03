--!strict
-- Compañeros que pelean junto al jugador: la bestia del Ranger de Bestias
-- (PLAN.md, "Ranger: sus 3 ramas") y los demonios del Brujo de Invocación
-- ("Brujo: sus 3 ramas"). Siguen al jugador y atacan a lo último que él
-- atacó (lo sueltan si el jugador deja de atacar 5 s). Hay uno de cada tipo
-- por jugador; su activa lo crea (o lo trae de vuelta) y desaparece si el
-- jugador muere, cambia de clase o deja la rama. El Demonio colosal dura solo
-- unos segundos.
--
-- Por ahora no reciben daño ni los atacan los mobs (no llevan la etiqueta
-- Enemy ni son jugadores): son parte del daño de su dueño, no un objetivo más.
-- Si se les da vida, se decide con los jefes de la Fase 3.
--
-- Qué hace cada ataque lo decide CombatService (con las stats y pasivas del
-- dueño) por los ganchos de Pets.Start; aquí solo están el cuerpo y el andar.
-- El atributo HasPet del jugador le dice al cliente que tiene la bestia (para
-- la Orden de ataque).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local Targeting = require(ReplicatedStorage.Shared.Targeting)
local Bodies = require(script.Parent.Parent.Mobs.Bodies)

local Pets = {}

export type Kind = "Beast" | "Imp" | "Guardian" | "Colossus"

export type Hooks = {
	-- Si el jugador todavía puede tener este compañero (vivo, con su activa en la barra).
	keep: (player: Player, kind: Kind) -> boolean,
	-- Ataca a `enemy`; devuelve los segundos hasta el próximo ataque.
	attack: (player: Player, enemy: Model, kind: Kind) -> number,
}

-- Cómo es y cómo se mueve cada tipo.
type KindDef = {
	Body: string, -- Mobs/Bodies
	Scale: number,
	Reach: number, -- studs desde el borde del objetivo a los que ataca (a distancia, el diablillo)
	Follow: CFrame, -- su lugar respecto al dueño cuando no ataca
	Speed: number,
}

local KINDS: { [Kind]: KindDef } = {
	Beast = { Body = "Wolf", Scale = 0.85, Reach = 3, Follow = CFrame.new(3.5, 0, 3), Speed = 26 },
	Imp = { Body = "Imp", Scale = 1, Reach = 22, Follow = CFrame.new(-3.5, 0, 3), Speed = 24 },
	Guardian = { Body = "Felguard", Scale = 1, Reach = 3, Follow = CFrame.new(4, 0, 1.5), Speed = 24 },
	Colossus = { Body = "Felguard", Scale = 1.8, Reach = 6, Follow = CFrame.new(0, 0, 7), Speed = 24 },
}

type Pet = {
	owner: Player,
	kind: Kind,
	def: KindDef,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	target: Model?,
	orderedAt: number, -- os.clock() de la última vez que el dueño atacó
	nextAttack: number, -- os.clock() del próximo ataque
	expiresAt: number?, -- os.clock() en que se va (Demonio colosal)
}

local THINK_INTERVAL = 0.2
local FOLLOW_SLACK = 4 -- no se mueve si ya está así de cerca de su lugar
local TELEPORT_DISTANCE = 60 -- más lejos del dueño, aparece a su lado
local LEASH = 45 -- deja al objetivo si está más lejos que esto del dueño
-- Deja al objetivo si el dueño lleva este tiempo sin atacar: si no, seguiría
-- atacando solo (al muñeco, para siempre) y el dueño no saldría de combate.
local IDLE_RELEASE = 5

-- Colores de la bestia compañera, distintos del lobo gris enemigo: pelaje
-- leonado y collar mostaza del Ranger.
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

local pets: { [Player]: { [Kind]: Pet } } = {}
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

-- Punto del suelo en su lugar junto al dueño, mirando hacia donde mira él.
local function besideOwner(root: BasePart, def: KindDef): CFrame
	local flat = root.CFrame * def.Follow
	local ground = flat.Position - Vector3.new(0, root.Size.Y / 2 + 2, 0)
	return CFrame.lookAt(ground, ground + root.CFrame.LookVector * Vector3.new(1, 0, 1))
end

-- La bestia: pelaje leonado y collar mostaza.
local function dressBeast(model: Model, root: BasePart)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= root and part.Material ~= Enum.Material.Neon then
			part.Color = if DARK_PARTS[part.Name] then FUR_DARK else FUR
		end
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local collar = Instance.new("Part")
		collar.Name = "Collar"
		collar.Size = Vector3.new(head.Size.X * 1.1, head.Size.Y * 0.55, 0.25)
		collar.CFrame = head.CFrame * CFrame.new(0, -head.Size.Y * 0.2, head.Size.Z * 0.5)
		collar.Color = Classes.Ranger.Color
		collar.Material = Enum.Material.SmoothPlastic
		collar.CanCollide = false
		collar.CanTouch = false
		collar.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = collar
		weld.Parent = collar
		collar.Parent = model
	end
end

local function build(player: Player, kind: Kind, at: CFrame): Pet
	local def = KINDS[kind]
	local body = Bodies.Build(def.Body, at)
	local model = body.model
	model.Name = `{kind}_{player.UserId}`
	if kind == "Beast" then
		dressBeast(model, body.root)
	end
	body.humanoid.WalkSpeed = def.Speed
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("PetKind", kind)
	model:ScaleTo(def.Scale)
	CollectionService:AddTag(model, "Creature") -- el cliente le mueve el paso
	model.Parent = getFolder()
	-- Para que lo mueva el servidor (si no, el cliente más cercano lo "posee").
	body.root:SetNetworkOwner(nil)
	return {
		owner = player,
		kind = kind,
		def = def,
		model = model,
		root = body.root,
		humanoid = body.humanoid,
		target = nil,
		orderedAt = 0,
		nextAttack = 0,
	}
end

-- Modelo del compañero de ese tipo (nil si no lo tiene).
function Pets.Get(player: Player, kind: Kind): Model?
	local pet = pets[player] and pets[player][kind]
	return if pet then pet.model else nil
end

-- Todos los compañeros del jugador, con su tipo.
function Pets.All(player: Player): { [Kind]: Model }
	local list: { [Kind]: Model } = {}
	for kind, pet in pets[player] or {} do
		list[kind] = pet.model
	end
	return list
end

-- Quita el compañero de ese tipo, o todos sin `kind`.
function Pets.Remove(player: Player, kind: Kind?)
	local byKind = pets[player]
	if byKind then
		for petKind, pet in byKind do
			if not kind or petKind == kind then
				byKind[petKind] = nil
				pet.model:Destroy()
			end
		end
		if next(byKind) == nil then
			pets[player] = nil
		end
	end
	if not kind or kind == "Beast" then
		player:SetAttribute("HasPet", nil)
	end
end

-- Crea el compañero al lado del jugador (o lo trae, si ya lo tiene). Con
-- `lifetime`, se va a los tantos segundos. Devuelve su modelo.
function Pets.Summon(player: Player, kind: Kind, lifetime: number?): Model?
	local root = ownerRoot(player)
	if not root then
		return nil
	end
	local byKind = pets[player] or {}
	pets[player] = byKind
	local pet = byKind[kind]
	if pet and pet.model.Parent then
		pet.model:PivotTo(besideOwner(root, pet.def) * CFrame.new(0, pet.root.Size.Y, 0))
	else
		pet = build(player, kind, besideOwner(root, KINDS[kind]))
		byKind[kind] = pet
	end
	pet.expiresAt = if lifetime then os.clock() + lifetime else nil
	if kind == "Beast" then
		player:SetAttribute("HasPet", true)
	end
	return pet.model
end

-- Los compañeros pasan a atacar a `enemy` (lo último que atacó el dueño).
function Pets.SetTarget(player: Player, enemy: Model)
	for _, pet in pets[player] or {} do
		pet.target = enemy
		pet.orderedAt = os.clock()
	end
end

-- Orden de ataque: el compañero salta al lado del objetivo y lo ataca.
function Pets.Leap(player: Player, enemy: Model, kind: Kind)
	local pet = pets[player] and pets[player][kind]
	if not pet then
		return
	end
	pet.target = enemy
	pet.orderedAt = os.clock()
	local center = enemy:GetPivot().Position
	local from = pet.root.Position
	local offset = (from - center) * Vector3.new(1, 0, 1)
	local direction = if offset.Magnitude > 0.1 then offset.Unit else Vector3.zAxis
	local spot = center + direction * (Targeting.Radius(enemy) + pet.def.Reach - 0.5)
	spot = Vector3.new(spot.X, from.Y, spot.Z)
	pet.model:PivotTo(CFrame.lookAt(spot, Vector3.new(center.X, spot.Y, center.Z)))
end

-- Distancia del compañero de ese tipo a un punto (nil si no lo tiene).
function Pets.DistanceTo(player: Player, position: Vector3, kind: Kind): number?
	local pet = pets[player] and pets[player][kind]
	return if pet then ((pet.root.Position - position) * Vector3.new(1, 0, 1)).Magnitude else nil
end

local function think(pet: Pet, hooks: Hooks)
	local player = pet.owner
	local root = ownerRoot(player)
	local expired = pet.expiresAt ~= nil and os.clock() >= pet.expiresAt
	if not root or not pet.model.Parent or expired or not hooks.keep(player, pet.kind) then
		Pets.Remove(player, pet.kind)
		return
	end
	local position = pet.root.Position
	if ((position - root.Position) * Vector3.new(1, 0, 1)).Magnitude > TELEPORT_DISTANCE then
		pet.model:PivotTo(besideOwner(root, pet.def) * CFrame.new(0, pet.root.Size.Y, 0))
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
		local spot = (root.CFrame * pet.def.Follow).Position
		if ((spot - position) * Vector3.new(1, 0, 1)).Magnitude > FOLLOW_SLACK then
			pet.humanoid:MoveTo(spot)
		end
		return
	end
	local center = target:GetPivot().Position
	local offset = (center - position) * Vector3.new(1, 0, 1)
	local gap = offset.Magnitude - Targeting.Radius(target)
	local reach = pet.def.Reach
	if gap > reach then
		pet.humanoid:MoveTo(center - offset.Unit * (Targeting.Radius(target) + reach - 1))
		return
	end
	pet.humanoid:MoveTo(position) -- quieto mientras ataca
	if offset.Magnitude > 0.1 then
		pet.root.CFrame = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
	end
	local now = os.clock()
	if now >= pet.nextAttack then
		pet.nextAttack = now + hooks.attack(player, target, pet.kind)
	end
end

function Pets.Start(hooks: Hooks)
	Players.PlayerRemoving:Connect(function(player)
		Pets.Remove(player)
	end)
	task.spawn(function()
		while true do
			task.wait(THINK_INTERVAL)
			for _, byKind in pets do
				for _, pet in byKind do
					think(pet, hooks)
				end
			end
		end
	end)
end

return Pets
