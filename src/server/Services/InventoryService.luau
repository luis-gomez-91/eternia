--!strict
-- Inventario, equipo y stats del jugador (PLAN.md, "Equipo, loot y herrero").
--
-- El inventario y lo equipado viven en el perfil (DataService). Equipar mueve el
-- ítem de la mochila a su ranura (y lo que había, a la mochila). Solo se equipa
-- lo que la clase puede usar y con nivel suficiente; si después se cambia de
-- clase, lo que no le sirve queda puesto pero no suma stats.
--
-- Las stats (Data/Gear) y el Poder de equipo se publican como atributos del
-- jugador (StatMain, StatStamina, StatHealth, StatArmor, StatCrit, StatHaste,
-- GearPower), y el arma única con efecto propio, en WeaponEffect; la vida máxima del personaje sale de StatHealth y la Armadura se
-- descuenta aquí de cada golpe. El cliente recibe el inventario
-- completo por InventorySync tras cada cambio.
--
-- Loot personal: al morir un mob, cada jugador que le pegó sortea su propio
-- botín (Data/MobLoot). El oro y los materiales (perfil, Materials, que se apilan
-- y no ocupan espacio) llegan directo con su aviso; el equipo cae al suelo junto
-- al mob (botín en el suelo, LootDrop): el servidor lo guarda como del jugador y
-- se lo da al pasar cerca o a los pocos segundos (vuela hacia él), sin pulsar
-- nada. Con la mochila llena se queda en el suelo GROUND_TIME segundos y se
-- recoge al pasar cerca con lugar. Solo lo ve su dueño (lo dibuja su cliente,
-- GroundLootController); desde Épico, los jugadores cercanos ven un haz tenue y
-- un aviso. Cofres y recompensas de eventos siguen llegando directo.
--
-- Tirar y candado (ItemAction): cualquier ítem de la mochila se puede tirar (la
-- confirmación desde Raro la pide el cliente); lo puesto no. Un ítem con
-- candado (campo Locked) no se tira, vende ni desmonta.
--
-- Vender (Tendera Lía) y desmontar (Herrero Bruno): junto al NPC, ítems de la
-- mochila (no lo puesto) a cambio de Items.SellValue en oro (remoto SellItems).
--
-- Los únicos de jefes se compran con Insignias junto a la Vigía Sela (BuyUnique).
--
-- Cada cambio queda en el registro del inventario (InventoryLogService), y con
-- él se devuelven los ítems perdidos. Desde la barra de comandos del servidor
-- (un require desde ahí crea otra copia del módulo, sin los datos del juego):
--   local Admin = game.ServerStorage.InventoryAdmin
--   Admin:Invoke("Lost", player)               -- ítems perdidos según el registro
--   Admin:Invoke("Return", player, "<ItemId>") -- lo devuelve a la mochila
--   Admin:Invoke("Log", player)                -- el registro entero
--   Admin:Invoke("Drop", player, "Epic", 6)    -- botín de esa rareza al suelo, a 6 studs adelante

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Gear = require(ReplicatedStorage.Shared.Data.Gear)
local GearLooks = require(ReplicatedStorage.Shared.Data.GearLooks)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local MobData = require(ReplicatedStorage.Shared.Data.Mobs)
local MobLoot = require(ReplicatedStorage.Shared.Data.MobLoot)
local MobRanks = require(ReplicatedStorage.Shared.Data.MobRanks)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local Log = require(script.Parent.Parent.Inventory.Log)
local ArenaService = require(script.Parent.ArenaService)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local InventoryLogService = require(script.Parent.InventoryLogService)

local InventoryService = {}

local rng = Random.new()

-- Botín en el suelo (PLAN.md, "Equipo, loot y herrero").
local LAND_TIME = Items.DropFlight
local PICKUP_RANGE = 8 -- studs (en el plano) para recogerlo al pasar
local PICKUP_HEIGHT = 12 -- diferencia de altura que todavía cuenta como cerca
local FLY_AFTER = 3 -- segundos en el suelo antes de volar solo al jugador
local GROUND_TIME = 120 -- con la mochila llena, lo que espera antes de perderse
local SPREAD_MIN, SPREAD_MAX = 2.5, 5 -- distancia al mob a la que cae
local WATCH_RANGE = 100 -- desde Épico: jugadores a esta distancia lo ven y reciben el aviso
local CHECK_EVERY = 0.2

type Drop = {
	id: string,
	item: Items.Item,
	source: string,
	spot: Vector3,
	landed: number, -- os.clock() en que toca el suelo
	expires: number,
	full: boolean, -- ya se avisó que no entra
	watchers: { Player }, -- otros jugadores que lo ven (desde Épico)
}

local grounded: { [Player]: { Drop } } = {}
local dropRemote: RemoteEvent
local dropEndRemote: RemoteEvent
local syncRemote: RemoteEvent
local lootRemote: RemoteEvent
local extrasRemote: RemoteEvent
local materialsRemote: RemoteEvent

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
	local stats = Items.TotalStats(data.Level, classOf(player), equipped)
	player:SetAttribute("StatMain", stats.Main)
	player:SetAttribute("StatStamina", stats.Stamina)
	player:SetAttribute("StatHealth", stats.Health)
	player:SetAttribute("StatArmor", stats.Armor)
	player:SetAttribute("StatCrit", stats.Crit)
	player:SetAttribute("StatHaste", stats.Haste)
	player:SetAttribute("GearPower", Items.TotalPower(equipped))
	player:SetAttribute("GearLook", GearLooks.Describe(equipped))
	player:SetAttribute("WeaponEffect", Uniques.EffectOf(equipped))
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

-- Mete un ítem nuevo en la mochila y lo anota con su origen. Devuelve false si
-- está llena.
function InventoryService.Give(player: Player, item: Items.Item, source: string?): boolean
	local data = DataService.Get(player)
	if not data or #data.Inventory >= Items.InventorySize then
		return false
	end
	item.Id = HttpService:GenerateGUID(false)
	table.insert(data.Inventory, item)
	InventoryLogService.Record(player, "Loot", item, source)
	sync(player)
	return true
end

-- Le da un ítem de botín con su aviso; `source` queda en el registro. Con la
-- mochila llena se pierde y también se avisa.
local function deliver(player: Player, item: Items.Item, source: string)
	local given = InventoryService.Give(player, item, source)
	if not given then
		item.Id = HttpService:GenerateGUID(false)
		InventoryLogService.Record(player, "Full", item, source)
	end
	lootRemote:FireClient(player, item, given)
end

-- Deja un ítem de botín en el suelo junto a `from` (donde murió el mob), como
-- del jugador. Los cercanos ven los de Épico o más.
local function dropAt(player: Player, item: Items.Item, source: string, from: Vector3)
	local angle = rng:NextNumber(0, 2 * math.pi)
	local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(SPREAD_MIN, SPREAD_MAX)
	local spot = from + offset
	spot = Vector3.new(spot.X, ArenaService.GroundBelow(spot + Vector3.new(0, 4, 0)), spot.Z)
	local now = os.clock()
	local drop: Drop = {
		id = HttpService:GenerateGUID(false),
		item = item,
		source = source,
		spot = spot,
		landed = now + LAND_TIME,
		expires = now + LAND_TIME + GROUND_TIME,
		full = false,
		watchers = {},
	}
	local list = grounded[player] or {}
	grounded[player] = list
	table.insert(list, drop)
	dropRemote:FireClient(player, drop.id, item, from, spot, player.UserId)
	if Items.Notable(item) then
		for _, other in Players:GetPlayers() do
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				other ~= player
				and root
				and root:IsA("BasePart")
				and (root.Position - spot).Magnitude <= WATCH_RANGE
			then
				table.insert(drop.watchers, other)
				dropRemote:FireClient(other, drop.id, item, from, spot, player.UserId)
			end
		end
	end
end

-- Saca el botín del suelo: `picked`, lo recogió (vuela al dueño); si no, se perdió.
local function endDrop(player: Player, drop: Drop, picked: boolean)
	local list = grounded[player]
	local index = list and table.find(list, drop)
	if list and index then
		table.remove(list, index)
	end
	if player.Parent then
		dropEndRemote:FireClient(player, drop.id, picked)
	end
	for _, other in drop.watchers do
		if other.Parent then
			dropEndRemote:FireClient(other, drop.id, picked)
		end
	end
end

-- Revisa el botín en el suelo de cada jugador: lo da si está cerca o pasó el
-- tiempo de vuelo (con lugar en la mochila) y saca lo que venció.
local function checkDrops()
	local now = os.clock()
	for player, list in grounded do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local position = if root and root:IsA("BasePart") then root.Position else nil
		for i = #list, 1, -1 do
			local drop = list[i]
			if now < drop.landed then
				continue
			end
			local near = position ~= nil
				and ((position - drop.spot) * Vector3.new(1, 0, 1)).Magnitude <= PICKUP_RANGE
				and math.abs(position.Y - drop.spot.Y) <= PICKUP_HEIGHT
			-- Con la mochila llena solo se recoge al pasar cerca.
			if near or (not drop.full and now >= drop.landed + FLY_AFTER) then
				if InventoryService.Give(player, drop.item, drop.source) then
					lootRemote:FireClient(player, drop.item, true)
					endDrop(player, drop, true)
				elseif not drop.full then
					drop.full = true
					lootRemote:FireClient(player, drop.item, false, true)
				end
			elseif now >= drop.expires then
				drop.item.Id = HttpService:GenerateGUID(false)
				InventoryLogService.Record(player, "Full", drop.item, drop.source)
				lootRemote:FireClient(player, drop.item, false)
				endDrop(player, drop, false)
			end
		end
	end
end

-- Al salir, lo que quedó en el suelo entra si hay lugar; si no, queda anotado.
local function dropsOnLeave(player: Player)
	local list = grounded[player]
	grounded[player] = nil
	for _, drop in list or {} do
		if not InventoryService.Give(player, drop.item, drop.source) then
			drop.item.Id = HttpService:GenerateGUID(false)
			InventoryLogService.Record(player, "Full", drop.item, drop.source)
		end
		for _, other in drop.watchers do
			if other.Parent then
				dropEndRemote:FireClient(other, drop.id, false)
			end
		end
	end
end

-- Sortea `loot` de `lootLevel` para un jugador (sin pasar su nivel, para que
-- pueda usarlo) y se lo da; `source` queda en el registro del inventario. Con
-- `at` (donde murió el mob) cae al suelo en vez de entrar directo.
function InventoryService.RollLootFrom(
	player: Player,
	loot: Items.LootTable,
	lootLevel: number,
	source: string,
	at: Vector3?
)
	local data = DataService.Get(player)
	if not data or rng:NextNumber() >= loot.Chance then
		return
	end
	local level = math.max(1, math.min(lootLevel, data.Level))
	local item = Items.Roll(loot, level, data.Class, rng)
	if at then
		dropAt(player, item, source, at)
	else
		deliver(player, item, source)
	end
end

-- Sortea el botín personal de un mob de `mobLevel` para un jugador (con
-- `override`, esa tabla en vez de la del mob: las salas de jefe de mazmorra).
-- `repeated`: un élite con nombre que ya le dio su pieza segura hoy. Un jefe de
-- mazmorra puede dar uno de sus únicos en vez de la pieza de la tabla (`hard`: en
-- difícil; Data/Uniques). El equipo cae al suelo en `at`, donde murió el mob.
function InventoryService.RollLoot(
	player: Player,
	mob: MobData.MobDef,
	mobLevel: number,
	rank: MobRanks.Rank?,
	repeated: boolean,
	override: Items.LootTable?,
	hard: boolean?,
	at: Vector3?
)
	local data = DataService.Get(player)
	if not data then
		return
	end
	if override then
		local level = math.max(1, math.min(mobLevel, data.Level))
		local unique = Uniques.Roll(mob.Id, if hard then "Hard" else "Normal", level, data.Class, rng)
		if unique then
			if at then
				dropAt(player, unique, mob.Id, at)
			else
				deliver(player, unique, mob.Id)
			end
			return
		end
	end
	local own = override or mob.Loot
	if own then
		InventoryService.RollLootFrom(player, own, mobLevel, mob.Id, at)
		return
	end
	local drops = MobLoot.Roll(mob, MobLoot.TierOf(mob, rank), mobLevel, repeated, rng)
	if drops.Gold > 0 then
		DataService.AddGold(player, drops.Gold)
	end
	for _, id in drops.Materials do
		data.Materials[id] = (data.Materials[id] or 0) + 1
	end
	if #drops.Materials > 0 then
		materialsRemote:FireClient(player, data.Materials)
	end
	if drops.Gold > 0 or #drops.Materials > 0 then
		extrasRemote:FireClient(player, drops.Gold, drops.Materials)
	end
	for _, rarity in drops.Gear do
		InventoryService.RollLootFrom(player, MobLoot.GearTable(rarity), mobLevel, mob.Id, at)
	end
end

-- `offHand`: el arma de una mano va en la secundaria (solo quien lleva dos armas).
local function equip(player: Player, itemId: unknown, offHand: unknown)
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
	if offHand == true then
		if not Items.CanOffHand(item) then
			return
		end
		item = Items.ToOffHand(item)
	end
	-- Un arma de dos manos y una secundaria no van juntas: la que estaba vuelve a
	-- la mochila, y si no entra, no se equipa.
	local displaced = Items.Displaced(item, data.Equipped)
	if Items.BagAfterEquip(item, #data.Inventory, data.Equipped) > Items.InventorySize then
		return
	end
	local previous = data.Equipped[item.Slot]
	if previous then
		data.Inventory[index] = Items.ToBag(previous) -- queda en el mismo lugar de la mochila
	else
		table.remove(data.Inventory, index)
	end
	if displaced then
		data.Equipped[displaced.Slot] = nil
		table.insert(data.Inventory, Items.ToBag(displaced))
		InventoryLogService.Record(player, "Unequip", displaced)
	end
	data.Equipped[item.Slot] = item
	InventoryLogService.Record(player, "Equip", item)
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
	table.insert(data.Inventory, Items.ToBag(item))
	InventoryLogService.Record(player, "Unequip", item)
	changed(player)
end

-- Escudo básico para quien elige una especialización de tank y no tiene ninguno:
-- sin él no podría usar sus habilidades de escudo. Se lo pone, salvo que lleve
-- un arma de dos manos o dos armas.
function InventoryService.GiveShield(player: Player)
	local data = DataService.Get(player)
	local worn = data and data.Equipped.OffHand
	if not data or (worn and Items.IsShield(worn)) then
		return
	end
	for _, item in data.Inventory do
		if Items.IsShield(item) then
			return
		end
	end
	local shield: Items.Item = { Id = "", Slot = "OffHand", Rarity = "Common", Level = 1, Class = classOf(player) }
	local given = InventoryService.Give(player, shield, "Spec")
	lootRemote:FireClient(player, shield, given)
	local weapon = data.Equipped.MainHand
	local dual = worn and Items.FitsClass(worn, classOf(player))
	if given and not dual and not (weapon and Items.IsTwoHand(weapon)) then
		equip(player, shield.Id, false)
	end
end

-- Arma inicial: una Común de nivel 1, la de siempre de su clase, que Mara le da
-- en el tutorial al elegir clase (o al saltarlo). Se la pone. No hace nada si
-- ya tiene un arma de su clase, puesta o en la mochila.
function InventoryService.GiveStarterWeapon(player: Player)
	local data = DataService.Get(player)
	local classId = classOf(player)
	if not data or classId == "" then
		return
	end
	local worn = data.Equipped.MainHand
	if worn and Items.FitsClass(worn, classId) then
		return
	end
	for _, item in data.Inventory do
		if item.Slot == "MainHand" and Items.FitsClass(item, classId) then
			return
		end
	end
	local weapon: Items.Item = { Id = "", Slot = "MainHand", Rarity = "Common", Level = 1, Class = classId }
	local given = InventoryService.Give(player, weapon, "Tutorial")
	lootRemote:FireClient(player, weapon, given)
	if given then
		equip(player, weapon.Id, false)
	end
end

local function nextTo(player: Player, npc: Npcs.NpcDef): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and ((root.Position - npc.Position) * Vector3.new(1, 0, 1)).Magnitude <= Quests.TalkDistance
end

-- Compra con Insignias un único de jefe junto a `npcId` (que tiene que venderlos).
-- Devuelve si se pudo y el motivo.
local function buyUnique(player: Player, npcId: unknown, uniqueId: unknown, mode: unknown): (boolean, string?)
	local data = DataService.Get(player)
	local npc = if typeof(npcId) == "string" then Npcs.ById[npcId] else nil
	local def = if typeof(uniqueId) == "string" then Uniques.ById[uniqueId] else nil
	if not data or not npc or not npc.Uniques or not def or not Dungeons.IsMode(mode) or not nextTo(player, npc) then
		return false, "Invalid"
	end
	local dungeonMode = mode :: Dungeons.Mode
	local classId = classOf(player)
	local reason = Uniques.BuyError(def, dungeonMode, classId, data.Level, data.Insignias, #data.Inventory)
	local item = Uniques.ShopItem(def, dungeonMode, classId, data.Level)
	if reason or not item then
		return false, reason or "Invalid"
	end
	DataService.AddInsignias(player, -Uniques.Price[dungeonMode])
	deliver(player, item, "Insignias")
	return true, nil
end

-- Vende o desmonta ítems de la mochila junto a `npcId` (su función tiene que
-- ser Sell o Salvage). Devuelve el oro que dio (0 si no pasó nada).
local function sell(player: Player, npcId: unknown, itemIds: unknown): number
	local data = DataService.Get(player)
	local npc = if typeof(npcId) == "string" then Npcs.ById[npcId] else nil
	local action = npc and npc.Action
	if not data or not npc or not action or (action.Kind ~= "Sell" and action.Kind ~= "Salvage") then
		return 0
	end
	if typeof(itemIds) ~= "table" or #itemIds > Items.InventorySize then
		return 0
	end
	if not nextTo(player, npc) then
		return 0
	end
	local wanted: { [string]: boolean } = {}
	for _, id in itemIds do
		if typeof(id) == "string" then
			wanted[id] = true
		end
	end
	local gold = 0
	for i = #data.Inventory, 1, -1 do
		local item = data.Inventory[i]
		if wanted[item.Id] and not item.Locked then
			table.remove(data.Inventory, i)
			gold += Items.SellValue(item)
			InventoryLogService.Record(player, "Removed", item, action.Kind)
		end
	end
	if gold > 0 then
		DataService.AddGold(player, gold)
		sync(player)
	end
	return gold
end

-- Tira un ítem de la mochila (sin candado) o le pone o quita el candado.
-- Devuelve si se pudo.
local function itemAction(player: Player, action: unknown, itemId: unknown, value: unknown): boolean
	local data = DataService.Get(player)
	if not data or typeof(itemId) ~= "string" then
		return false
	end
	for i, item in data.Inventory do
		if item.Id ~= itemId then
			continue
		end
		if action == "Lock" and typeof(value) == "boolean" then
			item.Locked = if value then true else nil
		elseif action == "Discard" and not item.Locked then
			table.remove(data.Inventory, i)
			InventoryLogService.Record(player, "Removed", item, "Discard")
		else
			return false
		end
		sync(player)
		return true
	end
	return false
end

-- Ítems que el registro dice que el jugador ganó y ya no tiene.
function InventoryService.Lost(player: Player): { Items.Item }
	local data = DataService.Get(player)
	if not data then
		return {}
	end
	local entries = InventoryLogService.Read(player.UserId)
	return Log.Missing(entries, Log.Owned(data.Inventory, data.Equipped))
end

-- Devuelve a la mochila un ítem perdido, con el mismo Id. Solo si el registro
-- lo da por perdido (así no se duplica) y si hay lugar.
function InventoryService.Return(player: Player, itemId: string): boolean
	local data = DataService.Get(player)
	if not data or #data.Inventory >= Items.InventorySize then
		return false
	end
	for _, item in InventoryService.Lost(player) do
		if item.Id == itemId then
			item = Gear.Migrate(item :: any) :: any -- registro anterior a las 7 ranuras
			table.insert(data.Inventory, item)
			InventoryLogService.Record(player, "Returned", item, "Return")
			sync(player)
			return true
		end
	end
	return false
end

function InventoryService:Start()
	DamageService.AddIncomingModifier(function(character, amount)
		local player = Players:GetPlayerFromCharacter(character)
		local armor = player and player:GetAttribute("StatArmor")
		return if typeof(armor) == "number" then amount * (1 - armor) else amount
	end)
	syncRemote = Remotes.Event("InventorySync")
	lootRemote = Remotes.Event("LootReceived")
	extrasRemote = Remotes.Event("LootExtras")
	materialsRemote = Remotes.Event("MaterialsSync")
	dropRemote = Remotes.Event("LootDrop")
	dropEndRemote = Remotes.Event("LootDropEnd")
	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			checkDrops()
		end
	end)
	Players.PlayerRemoving:Connect(dropsOnLeave)

	DataService.OnLoaded(function(player, data)
		changed(player)
		materialsRemote:FireClient(player, data.Materials)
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
	Remotes.OnServerEvent("RequestInventory", function(player)
		local data = DataService.Get(player)
		if data then
			sync(player)
			materialsRemote:FireClient(player, data.Materials)
		end
	end)

	-- Herramienta interna: solo se llega desde el servidor (ServerStorage).
	local admin = Instance.new("BindableFunction")
	admin.Name = "InventoryAdmin"
	admin.OnInvoke = function(action: string, player: Player, itemId: string?, ahead: number?): any
		if action == "Drop" and itemId and Items.Rarities[itemId :: any] then
			local data = DataService.Get(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not data or not root or not root:IsA("BasePart") then
				return false
			end
			local item = Items.Roll(MobLoot.GearTable(itemId :: any), data.Level, data.Class, rng)
			dropAt(player, item, "Admin", root.Position + root.CFrame.LookVector * (ahead or 6))
			return true
		elseif action == "Lost" then
			return InventoryService.Lost(player)
		elseif action == "Return" and itemId then
			return InventoryService.Return(player, itemId)
		elseif action == "Log" then
			return InventoryLogService.Read(player.UserId)
		end
		return nil
	end
	admin.Parent = ServerStorage

	Remotes.OnServerInvoke("SellItems", sell)
	Remotes.OnServerInvoke("BuyUnique", buyUnique)
	Remotes.OnServerInvoke("ItemAction", itemAction)
	Remotes.OnServerEvent("EquipItem", equip)
	Remotes.OnServerEvent("UnequipItem", unequip)
end

return InventoryService
