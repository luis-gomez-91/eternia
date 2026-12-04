--!strict
-- Arma y pieza de silueta según la clase (Data/Feedback.Weapons y .Silhouettes):
-- mallas de ServerStorage.Gear o piezas simples provisorias, pegadas al cuerpo
-- para que cada clase se reconozca y sus golpes se entiendan. Se crean en el
-- servidor para que todos las vean.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Sets = require(ReplicatedStorage.Shared.Data.Sets)
local Classes = require(ReplicatedStorage.Shared.Data.Classes)
local GearLooks = require(ReplicatedStorage.Shared.Data.GearLooks)
local Feedback = require(ReplicatedStorage.Shared.Data.Feedback)
local Stances = require(ReplicatedStorage.Shared.Data.Stances)
local ClassBody = require(script.Parent.Parent.Appearance.ClassBody)

local WEAPON_NAME = "ProvisionalWeapon"
local SILHOUETTE_NAME = "ClassSilhouette"
local CLOTHING_NAME = "GearClothing"
-- La empuñadura queda un poco por delante del centro de la mano (-Z es al frente).
local GRIP_OFFSET = CFrame.new(0, -0.15, -0.3)

local WeaponService = {}

-- Color de la rareza: la textura no se tiñe con `Color`, solo con su
-- SurfaceAppearance (viene en la plantilla: en juego no se le puede poner textura).
local function applyTint(part: BasePart, tint: Color3?)
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if tint and surface then
		surface.Color = tint
	end
end

-- Lo que se ve del equipo puesto, sin el casco si el jugador lo oculta.
local function lookOf(player: Player): string
	local look = player:GetAttribute("GearLook")
	local text = if typeof(look) == "string" then look else ""
	return if player:GetAttribute("HideHelmet") then GearLooks.WithoutHelmet(text) else text
end

local function newPiece(def: Feedback.WeaponPart, index: number): BasePart?
	local part: BasePart
	if def.Model then
		local folder = ServerStorage:FindFirstChild("Gear")
		local template = folder and folder:FindFirstChild(def.Model)
		if not (template and template:IsA("BasePart")) then
			warn(`[WeaponService] Falta ServerStorage.Gear.{def.Model}`)
			return nil
		end
		part = template:Clone()
	else
		local block = Instance.new("Part")
		block.Shape = def.Shape or Enum.PartType.Block
		block.Material = def.Material or Enum.Material.SmoothPlastic
		part = block
	end
	part.Name = `Piece{index}`
	if def.Size then
		part.Size = def.Size
	end
	if def.Color then
		part.Color = def.Color
	end
	if def.Material then
		part.Material = def.Material
	end
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

-- Posición de una unión (hombro, cuello...) en el espacio de `part`. Los avatares
-- usan Motor6D; los cuerpos del auto setup de Studio, AnimationConstraint.
local function jointPosition(joint: Instance?, part: BasePart): Vector3?
	if joint and joint:IsA("Motor6D") and joint.Part0 == part then
		return joint.C0.Position
	elseif joint and joint:IsA("AnimationConstraint") then
		local attachment = joint.Attachment0
		if attachment and attachment.Parent == part then
			return attachment.Position
		end
	end
	return nil
end

-- Oculta (o vuelve a mostrar) el pelo y los sombreros del avatar.
local function setHairHidden(character: Model, hidden: boolean)
	for _, accessory in character:GetChildren() do
		if not accessory:IsA("Accessory") then
			continue
		end
		local kind = accessory.AccessoryType
		if kind ~= Enum.AccessoryType.Hair and kind ~= Enum.AccessoryType.Hat then
			continue
		end
		for _, part in accessory:GetDescendants() do
			if part:IsA("BasePart") then
				if hidden and part:GetAttribute("HairTransparency") == nil then
					part:SetAttribute("HairTransparency", part.Transparency)
					part.Transparency = 1
				elseif not hidden and part:GetAttribute("HairTransparency") ~= nil then
					part.Transparency = part:GetAttribute("HairTransparency")
					part:SetAttribute("HairTransparency", nil)
				end
			end
		end
	end
end

-- Ropa en capas: la plantilla de Gear va como accesorio y el motor la adapta al
-- cuerpo. Los cuerpos de un set no tienen jaulas, así que ahí no se pone.
local function wearLayered(character: Model, template: BasePart, tint: Color3?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or character:GetAttribute("ClassBody") ~= nil then
		return
	end
	local accessory = Instance.new("Accessory")
	accessory.Name = CLOTHING_NAME
	accessory.AccessoryType = Enum.AccessoryType.Jacket
	local handle = template:Clone()
	handle.Name = "Handle"
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	applyTint(handle, tint)
	handle.Parent = accessory
	humanoid:AddAccessory(accessory)
end

local function equipSilhouette(character: Model, classId: unknown, look: string)
	local existing = character:FindFirstChild(SILHOUETTE_NAME)
	if existing then
		existing:Destroy()
	end
	local clothing = character:FindFirstChild(CLOTHING_NAME)
	if clothing then
		clothing:Destroy()
	end
	local silhouette = if typeof(classId) == "string" then Feedback.Silhouettes[classId] else nil
	local folder = ServerStorage:FindFirstChild("Gear")
	local hidesHair = false
	-- Lo que se ve del equipo puesto tapa la pieza de silueta de la misma ranura
	-- (GearLooks.Replaces). Una malla que
	-- todavía no está en Gear no tapa nada.
	local worn, covered = GearLooks.Parts(look)
	local defs: { any } = {}
	for _, def in worn do
		if folder and folder:FindFirstChild(def.Model) then
			table.insert(defs, def)
		else
			covered = {}
		end
	end
	local class = if typeof(classId) == "string" then Classes[classId] else nil
	if class and not covered.Chest then
		table.insert(defs, GearLooks.Base(class.Armor))
	end
	for _, def in (silhouette or {}) :: { any } do
		local replaced = false
		for slot in covered do
			local models = GearLooks.Replaces[slot]
			replaced = replaced or (models ~= nil and models[def.Model] == true)
		end
		if not replaced then
			table.insert(defs, def)
		end
	end
	if folder then
		local model = Instance.new("Model")
		model.Name = SILHOUETTE_NAME
		for index, def in defs do
			local part = character:WaitForChild(def.Part, 10)
			local template = folder:FindFirstChild(def.Model)
			if not (part and part:IsA("BasePart")) then
				continue
			end
			if def.Layered then
				if template and template:IsA("BasePart") then
					wearLayered(character, template, def.Tint)
				else
					warn(`[WeaponService] Falta ServerStorage.Gear.{def.Model}`)
				end
				continue
			end
			local pivot = Vector3.zero
			if def.Joint then
				local found = jointPosition(character:FindFirstChild(def.Joint, true), part)
				if not found then
					warn(`[WeaponService] No se encontró la unión {def.Joint}`)
					continue
				end
				pivot = found
			end
			if not (template and template:IsA("BasePart")) then
				warn(`[WeaponService] Falta ServerStorage.Gear.{def.Model}`)
				continue
			end
			local piece = template:Clone()
			piece.Name = `Piece{index}`
			applyTint(piece, def.Tint)
			piece.Size = if def.Fill
				then part.Size * def.Fill
				else template.Size * (def.Width * part.Size.X / template.Size.X)
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			local weld = Instance.new("Weld")
			weld.Part0 = part
			weld.Part1 = piece
			weld.C0 = CFrame.new(pivot + def.Offset * part.Size) * def.Rotation
			weld.Parent = piece
			piece.Parent = model
			hidesHair = hidesHair or def.HidesHair == true
		end
		model.Parent = character
	end
	setHairHidden(character, hidesHair)
end

-- El arma de la clase, o la que está puesta si su malla ya existe en Gear.
local function equipWeapon(player: Player, character: Model)
	local classId = player:GetAttribute("Class")
	local existing = character:FindFirstChild(WEAPON_NAME)
	if existing then
		existing:Destroy()
	end
	local default = if typeof(classId) == "string" then Feedback.Weapons[classId] else nil
	if not default then
		return
	end
	local look = lookOf(player)
	local folder = ServerStorage:FindFirstChild("Gear")
	local parts: { any } = {}
	-- Una pieza puesta tapa lo que la clase lleva en esa mano.
	local covered: { [string]: boolean } = {}
	-- Los cuerpos de los sets no llevan postura (StanceController).
	local stance = if player:GetAttribute("AppearanceSet") == nil then Stances.Of(classId, look) else nil
	local held, slots = GearLooks.Held(look, stance == "Shield" or stance == "Focus" or stance == "Staff")
	for _, def in held do
		if folder and folder:FindFirstChild(def.Model) then
			table.insert(parts, def)
			covered[def.Hand] = true
		end
	end
	-- Con el arma puesta y sin secundaria, esa mano va vacía: el escudo o el
	-- grimorio de siempre harían creer que hay uno.
	if slots.MainHand then
		covered.LeftHand = true
	end
	for _, def in default :: { any } do
		if not covered[def.Hand] then
			table.insert(parts, def)
		end
	end

	-- En un cuerpo en pose T la mano queda girada 90° respecto de la de un avatar
	-- (la izquierda hacia +Z, la derecha hacia -Z); se deshace ese giro.
	local setId = player:GetAttribute("AppearanceSet")
	local set = if typeof(setId) == "string" then Sets[setId] else nil
	local tPose = set ~= nil and set.TPose == true
	local model = Instance.new("Model")
	model.Name = WEAPON_NAME
	for index, def in parts do
		local hand = character:WaitForChild(def.Hand, 10)
		if not hand or not hand:IsA("BasePart") then
			continue
		end
		local piece = newPiece(def, index)
		if not piece then
			continue
		end
		applyTint(piece, def.Tint)
		if def.Length then
			piece.Size *= def.Length / piece.Size.Y
		end
		local joint = Instance.new("Weld")
		joint.Part0 = hand
		joint.Part1 = piece
		local fix = if not tPose
			then CFrame.identity
			elseif def.Hand == "LeftHand" then CFrame.Angles(0, 0, math.rad(-90))
			else CFrame.Angles(0, 0, math.rad(90))
		joint.C0 = fix * GRIP_OFFSET * def.Offset
		joint.Parent = piece
		piece.Parent = model
	end
	model.Parent = character
end

local function equip(player: Player, character: Model)
	local classId = player:GetAttribute("Class")
	-- Primero el cuerpo de la clase: cambia las manos donde va el arma.
	local class = if typeof(classId) == "string" then Classes[classId] else nil
	character:WaitForChild("Humanoid", 10)
	-- Apariencia: "Mi avatar" por defecto; con un set elegido (atributo del
	-- jugador "AppearanceSet", lo pondrá el vestidor), su cuerpo para la armadura de la clase.
	local setId = player:GetAttribute("AppearanceSet")
	local set = if typeof(setId) == "string" then Sets[setId] else nil
	local body = if set and class then set.Bodies[class.Armor] else nil
	if not ClassBody.Apply(character, body) then
		player:LoadCharacter() -- vuelve a entrar por CharacterAdded con el cuerpo nuevo
		return
	end
	equipSilhouette(character, classId, lookOf(player))
	equipWeapon(player, character)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		equip(player, character)
	end)
	player:GetAttributeChangedSignal("Class"):Connect(function()
		if player.Character then
			equip(player, player.Character)
		end
	end)
	local function refreshLook()
		if player.Character then
			equipSilhouette(player.Character, player:GetAttribute("Class"), lookOf(player))
			equipWeapon(player, player.Character)
		end
	end
	player:GetAttributeChangedSignal("GearLook"):Connect(refreshLook)
	player:GetAttributeChangedSignal("HideHelmet"):Connect(refreshLook)
	if player.Character then
		task.spawn(equip, player, player.Character)
	end
end

-- El cliente no ve ServerStorage: se publican las texturas de Gear en
-- un atributo de ReplicatedStorage (GEAR_CONTENT_ATTRIBUTE) para que las precargue
-- y una pieza nueva no se vea gris hasta que baje su textura.
local function publishGearContent()
	local folder = ServerStorage:FindFirstChild("Gear")
	if not folder then
		return
	end
	local ids: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, item in folder:GetDescendants() do
		-- Solo texturas: las mallas subidas como Model fallan al precargarse
		-- sueltas desde el cliente (se ven bien igual, llegan con la pieza).
		if item:IsA("MeshPart") and item.TextureID ~= "" and not seen[item.TextureID] then
			seen[item.TextureID] = true
			table.insert(ids, item.TextureID)
		end
	end
	ReplicatedStorage:SetAttribute(Feedback.GearContentAttribute, table.concat(ids, " "))
end

function WeaponService:Start()
	publishGearContent()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return WeaponService
