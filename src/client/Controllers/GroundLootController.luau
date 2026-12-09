--!strict
-- Botín en el suelo (PLAN.md, "Equipo, loot y herrero"): el equipo sale volando
-- del mob, cae con un haz del color de su rareza (más alto desde Épico) y, al
-- recogerlo, vuela al jugador. Todo es local: lo dibuja solo el cliente de su
-- dueño (y, desde Épico, el de los jugadores cercanos, con el haz tenue y un
-- aviso). El servidor decide cuándo se recoge (LootDrop, LootDropEnd).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(ReplicatedStorage.Shared.Data.Items)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local InventoryController = require(script.Parent.InventoryController)

local ARC_HEIGHT = 5 -- lo que sube al salir del mob
local GEM_SIZE = 1.1
local GEM_LIFT = 1.4 -- altura de la gema sobre el suelo
local BEAM_HEIGHT = 7
local NOTABLE_BEAM_HEIGHT = 18 -- desde Épico
local PICKUP_TIME = 0.35 -- lo que tarda en volar al jugador
local SPIN = 2 -- radianes por segundo que gira la gema

local player = Players.LocalPlayer

type Shown = {
	model: Model,
	gem: Part,
	from: Vector3,
	spot: Vector3,
	start: number,
	mine: boolean,
	leaving: { start: number, from: Vector3 }?,
}

local GroundLootController = {}

local shown: { [string]: Shown } = {}
local folder: Folder

local function part(name: string, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic -- Neon lava los colores (el naranja se ve amarillo)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function build(id: string, item: Items.Item, from: Vector3, spot: Vector3, mine: boolean): Shown
	local color = Items.Rarities[item.Rarity].Color
	local notable = Items.Notable(item)
	local model = Instance.new("Model")
	model.Name = `Loot_{id}`

	-- El haz: de la tierra hacia arriba, apagándose; aparece al caer.
	local base = part("Base", Vector3.new(0.2, 0.2, 0.2), color)
	base.Transparency = 1
	base.CFrame = CFrame.new(spot)
	base.Parent = model
	local bottom = Instance.new("Attachment")
	bottom.Parent = base
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, if notable then NOTABLE_BEAM_HEIGHT else BEAM_HEIGHT, 0)
	top.Parent = base
	local beam = Instance.new("Beam")
	beam.Attachment0 = bottom
	beam.Attachment1 = top
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = 0.4
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Width0 = if notable then 1.2 else 0.8
	beam.Width1 = 0.2
	local strength = if mine then 0.15 else 0.6
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, strength),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Enabled = false
	beam.Parent = base

	local gem = part("Gem", Vector3.one * GEM_SIZE, color)
	gem.Reflectance = 0.15
	gem.CFrame = CFrame.new(from)
	gem.Transparency = if mine then 0 else 0.5
	gem.Parent = model
	if notable and mine then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = gem
	end
	model.Parent = folder
	return { model = model, gem = gem, from = from, spot = spot, start = os.clock(), mine = mine }
end

local function onDrop(id: unknown, item: unknown, from: unknown, spot: unknown, ownerId: unknown)
	if
		typeof(id) ~= "string"
		or typeof(item) ~= "table"
		or typeof(from) ~= "Vector3"
		or typeof(spot) ~= "Vector3"
		or shown[id]
	then
		return
	end
	local loot = item :: Items.Item
	local mine = ownerId == player.UserId
	shown[id] = build(id, loot, from, spot, mine)
	if not mine then
		local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
		if owner then
			InventoryController.Toast(
				Locale.T("Loot.Watch", { player = owner.DisplayName, item = InventoryController.ItemText(loot) })
			)
		end
	end
end

local function onEnd(id: unknown, picked: unknown)
	local entry = if typeof(id) == "string" then shown[id] else nil
	if not entry then
		return
	end
	if picked == true and entry.mine then
		entry.leaving = { start = os.clock(), from = entry.gem.Position }
		local base = entry.model:FindFirstChild("Base")
		local beam = base and base:FindFirstChildOfClass("Beam")
		if beam then
			beam.Enabled = false
		end
		return
	end
	shown[id :: string] = nil
	entry.model:Destroy()
end

local function step()
	local now = os.clock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for id, entry in shown do
		local leaving = entry.leaving
		if leaving then
			-- Vuela al jugador y se achica.
			local t = math.min(1, (now - leaving.start) / PICKUP_TIME)
			local target = if root and root:IsA("BasePart") then root.Position else leaving.from
			entry.gem.CFrame = CFrame.new(leaving.from:Lerp(target, t * t))
			entry.gem.Size = Vector3.one * GEM_SIZE * (1 - 0.7 * t)
			if t >= 1 then
				shown[id] = nil
				entry.model:Destroy()
			end
			continue
		end
		local t = (now - entry.start) / Items.DropFlight
		local spin = CFrame.Angles(0, now * SPIN, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45))
		if t < 1 then
			-- En arco desde el mob.
			local ground = entry.spot + Vector3.new(0, GEM_LIFT, 0)
			local position = entry.from:Lerp(ground, t) + Vector3.new(0, ARC_HEIGHT * 4 * t * (1 - t), 0)
			entry.gem.CFrame = CFrame.new(position) * spin
		else
			local bob = math.sin(now * 2.5) * 0.25
			entry.gem.CFrame = CFrame.new(entry.spot + Vector3.new(0, GEM_LIFT + bob, 0)) * spin
			local base = entry.model:FindFirstChild("Base")
			local beam = base and base:FindFirstChildOfClass("Beam")
			if beam and not beam.Enabled then
				beam.Enabled = true
			end
		end
	end
end

function GroundLootController:Start()
	folder = Instance.new("Folder")
	folder.Name = "GroundLoot"
	folder.Parent = workspace
	Remotes.Event("LootDrop").OnClientEvent:Connect(onDrop)
	Remotes.Event("LootDropEnd").OnClientEvent:Connect(onEnd)
	RunService.RenderStepped:Connect(step)
end

return GroundLootController
