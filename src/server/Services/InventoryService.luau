--!strict
-- Inventario, equipo y stats del jugador (PLAN.md, "Equipo, loot y herrero").
--
-- El inventario y lo equipado viven en el perfil (DataService). Equipar mueve el
-- ítem de la mochila a su ranura (y lo que había, a la mochila). Solo se equipa
-- lo que la clase puede usar y con nivel suficiente; si después se cambia de
-- clase, lo que no le sirve queda puesto pero no suma stats.
--
-- Las stats (Daño, Vida, Crítico) y el Poder de equipo se publican como
-- atributos del jugador (StatDamage, StatHealth, StatCrit, GearPower); la vida
-- máxima del personaje sale de StatHealth. El cliente recibe el inventario
-- completo por InventorySync tras cada cambio.
--
-- Loot personal: al morir un mob, cada jugador que le pegó sortea su propio
-- botín (Data/Mobs.Loot) y le llega directo a la mochila, con un aviso.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Data.Items)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local InventoryService = {}

local rng = Random.new()
local syncRemote: RemoteEvent
local lootRemote: RemoteEvent

local function classOf(player: Player): string
	local classId = player:GetAttribute("Class")
	return if typeof(classId) == "string" then classId else ""
end

-- Ítems puestos que suman stats con la clase actual.
local function activeEquipped(player: Player, data: DataService.PlayerData): { Items.Item }
	local list = {}
	local classId = classOf(player)
	for _, item in data.Equipped do
		if Items.FitsClass(item, classId) then
			table.insert(list, item)
		end
	end
	return list
end

local function applyHealth(player: Player, maxHealth: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.MaxHealth == maxHealth then
		return
	end
	-- Conserva la fracción de vida: cambiar de equipo no cura ni hiere.
	local fraction = if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
	humanoid.MaxHealth = maxHealth
	if humanoid.Health > 0 then
		humanoid.Health = math.max(1, maxHealth * fraction)
	end
end

-- Recalcula stats y poder, y los publica.
function InventoryService.Refresh(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local equipped = activeEquipped(player, data)
	local stats = Items.TotalStats(data.Level, equipped)
	player:SetAttribute("StatDamage", stats.Damage)
	player:SetAttribute("StatHealth", stats.Health)
	player:SetAttribute("StatCrit", stats.Crit)
	player:SetAttribute("GearPower", Items.TotalPower(equipped))
	applyHealth(player, stats.Health)
end

local function sync(player: Player)
	local data = DataService.Get(player)
	if data then
		syncRemote:FireClient(player, data.Inventory, data.Equipped)
	end
end

local function changed(player: Player)
	InventoryService.Refresh(player)
	sync(player)
end

-- Mete un ítem en la mochila. Devuelve false si está llena.
function InventoryService.Give(player: Player, item: Items.Item): boolean
	local data = DataService.Get(player)
	if not data or #data.Inventory >= Items.InventorySize then
		return false
	end
	item.Id = HttpService:GenerateGUID(false)
	table.insert(data.Inventory, item)
	sync(player)
	return true
end

-- Sortea el botín personal de un mob para un jugador.
function InventoryService.RollLoot(player: Player, mob: MobData.MobDef)
	local loot = mob.Loot
	local data = DataService.Get(player)
	if not loot or not data or rng:NextNumber() >= loot.Chance then
		return
	end
	local level = math.max(1, math.min(mob.Level, data.Level))
	local item = Items.Roll(loot, level, data.Class, rng)
	local given = InventoryService.Give(player, item)
	lootRemote:FireClient(player, item, given)
end

local function equip(player: Player, itemId: unknown)
	local data = DataService.Get(player)
	if not data or typeof(itemId) ~= "string" then
		return
	end
	local index: number? = nil
	for i, item in data.Inventory do
		if item.Id == itemId then
			index = i
			break
		end
	end
	if not index then
		return
	end
	local item = data.Inventory[index]
	if not Items.FitsClass(item, classOf(player)) or Progression.LevelOf(player) < item.Level then
		return
	end
	local previous = data.Equipped[item.Slot]
	if previous then
		data.Inventory[index] = previous -- queda en el mismo lugar de la mochila
	else
		table.remove(data.Inventory, index)
	end
	data.Equipped[item.Slot] = item
	changed(player)
end

local function unequip(player: Player, slot: unknown)
	local data = DataService.Get(player)
	if not data or typeof(slot) ~= "string" then
		return
	end
	local item = data.Equipped[slot]
	if not item or #data.Inventory >= Items.InventorySize then
		return
	end
	data.Equipped[slot] = nil
	table.insert(data.Inventory, item)
	changed(player)
end

function InventoryService:Start()
	syncRemote = Remotes.Event("InventorySync")
	lootRemote = Remotes.Event("LootReceived")

	DataService.OnLoaded(function(player)
		changed(player)
		-- Nivel y clase cambian stats; un personaje nuevo necesita su vida máxima.
		player:GetAttributeChangedSignal("Level"):Connect(function()
			InventoryService.Refresh(player)
		end)
		player:GetAttributeChangedSignal("Class"):Connect(function()
			InventoryService.Refresh(player)
		end)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			local health = player:GetAttribute("StatHealth")
			if humanoid and humanoid:IsA("Humanoid") and typeof(health) == "number" then
				humanoid.MaxHealth = health
				humanoid.Health = health
			end
		end)
	end)
	-- El cliente lo pide al arrancar, por si el primer envío llegó antes que él.
	Remotes.OnServerEvent("RequestInventory", sync)

	Remotes.OnServerEvent("EquipItem", equip)
	Remotes.OnServerEvent("UnequipItem", unequip)
end

return InventoryService
