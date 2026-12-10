-- Prueba de jefe (solo para desarrollo, fuera del juego), parte del servidor.
-- Se pega en execute_luau del servidor de Play. Guarda una copia de cada perfil
-- en ServerStorage (TrialBackup_<nombre>, se pierde al parar el Play: copiarla
-- afuera antes), pone nivel 50 (o _G.TrialLevel), la rama de _G.TrialRoles (en
-- el orden de los nombres de los jugadores), equipo Raro de ese nivel, activas
-- en rango 2 y 3 pasivas en rango 5 (en otro nivel, los puntos de rama
-- repartidos como en Dungeon.luau), y deja las funciones de la pelea. Ver README.md.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Loadout = require(RS.Shared.Loadout)
local World = require(RS.Shared.Data.World)

local LEVEL = _G.TrialLevel or 50
local ROLES = _G.TrialRoles or { "Warrior.Guardian", "Priest.Light", "Mage.Fire" }
local WEAPONS = {
	["Warrior.Guardian"] = { nil, "Shield" },
	["Paladin.Protection"] = { nil, "Shield" },
	["Paladin.Holy"] = { nil, "Shield" },
}
local ARMOR =
	{ Warrior = "Plate", Paladin = "Plate", Ranger = "Leather", Mage = "Cloth", Priest = "Cloth", Warlock = "Cloth" }
local PASSIVES = {
	["Warrior.Guardian"] = { "Block", "IronSkin", "Revenge" },
	["Paladin.Protection"] = { "HallowedGround", "FaithShield", "RighteousHand" },
	["Paladin.Holy"] = { "InfusionOfLight", "RadiantLight", "JudgmentOfLight" },
	["Priest.Light"] = { "HolyFire", "BlindingLight", "Prayer" },
	["Priest.Discipline"] = { "BorrowedTime", "Contrition", "Grace" },
	["Mage.Fire"] = { "Ignition", "RisingHeat", "Pyromaniac" },
}

local function sorted(): { Player }
	local players = Players:GetPlayers()
	table.sort(players, function(a, b)
		return a.Name < b.Name
	end)
	return players
end

for i, player in sorted() do
	local spec = ROLES[i]
	if not spec then
		continue
	end
	local class = string.split(spec, ".")[1]
	local backupName = "TrialBackup_" .. player.Name
	if not SS:FindFirstChild(backupName) then
		local v = Instance.new("StringValue")
		v.Name = backupName
		v.Value = Http:JSONEncode(SS.DevData:Invoke("Snapshot", player))
		v.Parent = SS
	end
	local data = SS.DevData:Invoke("Snapshot", player)
	data.Level = LEVEL
	data.XP = 0
	data.Class = class
	data.Specs[class] = spec
	local own = WEAPONS[spec] or {}
	local equipped = {}
	local function add(slot, weapon)
		local item = { Id = Http:GenerateGUID(false), Slot = slot, Rarity = "Rare", Level = LEVEL }
		if slot == "MainHand" or slot == "OffHand" then
			item.Class = class
			if weapon ~= "Shield" then
				item.Weapon = weapon
			end
		elseif slot ~= "Amulet" then
			item.Armor = ARMOR[class]
		end
		equipped[slot] = item
	end
	add("MainHand", own[1])
	if own[2] then
		add("OffHand", own[2])
	end
	for _, slot in { "Helmet", "Shoulders", "Chest", "Gloves", "Boots", "Amulet" } do
		add(slot)
	end
	data.Equipped = equipped
	local ranks = {}
	if LEVEL == 50 then
		for slot = 1, 6 do
			local id = Loadout.AbilityAt(class, spec, 50, slot)
			if id then
				ranks[id] = 2
			end
		end
		for _, id in PASSIVES[spec] do
			ranks[id] = 5
		end
	else
		-- Puntos de rama: primero las activas a rango 2, después las pasivas.
		for _, kind in { "Active", "Passive" } do
			for _, entry in Loadout.Rankables(class, spec, LEVEL) do
				local cap = if kind == "Active" then 2 else entry.Max
				while
					entry.Kind == kind
					and (ranks[entry.Id] or entry.Min) < cap
					and Loadout.CanRaise(class, spec, LEVEL, ranks, entry.Id)
				do
					ranks[entry.Id] = (ranks[entry.Id] or entry.Min) + 1
				end
			end
		end
	end
	data.Ranks[spec] = ranks
	SS.DevData:Invoke("Restore", player, data)
end

local center = World.Shadowwood.OgreClearing
local zone = (World.SubareaAt(center) :: any).Zone

-- Quita al ogro, llena vida y recurso y pone al grupo a `base` studs al este
-- del claro (a menos de unos 25, o lo arrastran más allá de su límite de 38 y
-- se reinicia; el ogro espera hasta que el tank le pega). Registra la vida
-- y el maná más bajos de cada uno.
_G.TrialStage = function(base: number)
	SS.BossTrial:Invoke("Restore")
	for _, conn in _G.TrialConns or {} do
		conn:Disconnect()
	end
	_G.TrialConns = {}
	_G.TrialStats = {}
	_G.TrialOn = false
	for i, player in sorted() do
		player:SetAttribute("Zone", zone)
		local char = player.Character
		local hum = char:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		local mana = player:GetAttribute("ResourceKind") == "Mana"
		player:SetAttribute("Resource", if mana then player:GetAttribute("MaxResource") else 0)
		player:SetAttribute("UltimateCharge", 0)
		local at = center + Vector3.new(base + (i - 1) * 4, 0, (i - 2) * 4)
		at = Vector3.new(at.X, World.GroundHeight(at) + 4, at.Z)
		char:PivotTo(CFrame.lookAt(at, Vector3.new(center.X, at.Y, center.Z)))
		local s = { min = 1, minRes = math.huge, below50 = 0 }
		_G.TrialStats[player.Name] = s
		local low = false
		table.insert(
			_G.TrialConns,
			hum.HealthChanged:Connect(function(h)
				if not _G.TrialOn then
					return
				end
				local f = h / hum.MaxHealth
				s.min = math.min(s.min, f)
				if f < 0.5 and not low then
					low = true
					s.below50 += 1
				elseif f > 0.7 then
					low = false
				end
			end)
		)
		table.insert(
			_G.TrialConns,
			player:GetAttributeChangedSignal("Resource"):Connect(function()
				if _G.TrialOn and mana then
					s.minRes = math.min(s.minRes, player:GetAttribute("Resource"))
				end
			end)
		)
	end
	return "listo"
end

-- Pone al ogro (con `damage`, su daño se multiplica) y espera a que termine la
-- pelea o pasen `limit` segundos. Devuelve el estado y el resumen del jefe.
_G.TrialFight = function(damage: number?, limit: number?)
	SS.BossTrial:Invoke("Spawn", damage, if LEVEL == 50 then nil else LEVEL)
	_G.TrialOn = true
	local began = os.clock()
	while os.clock() - began < (limit or 150) do
		task.wait(1)
		if not workspace.Enemies:FindFirstChild("TrialOgre") then
			break
		end
	end
	_G.TrialOn = false
	local lines = {}
	for _, p in sorted() do
		local s = _G.TrialStats[p.Name]
		table.insert(
			lines,
			string.format(
				"%s vida mínima %.0f%% · bajo 50%% %d veces · maná mínimo %s",
				p.Name,
				s.min * 100,
				s.below50,
				tostring(s.minRes)
			)
		)
	end
	return table.concat(lines, "\n") .. "\n" .. SS.BossTrial:Invoke("Report")
end

return "listo"
