-- Medidor del muñeco, parte del servidor: nivel 50, equipo Raro de nivel 50 por
-- especialización y un solo muñeco. Ver tools/dummy/README.md.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players"):GetPlayers()[1]
local Items = require(RS.Shared.Data.Items)
local GearLooks = require(RS.Shared.Data.GearLooks)
local World = require(RS.Shared.Data.World)

if not SS:FindFirstChild("MeasureBackup") then
	local v = Instance.new("StringValue")
	v.Name = "MeasureBackup"
	v.Value = Http:JSONEncode(SS.DevData:Invoke("Snapshot", player))
	v.Parent = SS
end
SS.DevData:Invoke("SetLevel", player, 50)

-- Un solo muñeco.
local spot = World.CityDef.Dummies[1]
for _, d in workspace.Enemies:GetChildren() do
	if d.Name == "TrainingDummy" and ((d:GetPivot().Position - spot) * Vector3.new(1, 0, 1)).Magnitude > 3 then
		d.Parent = nil
	end
end

local WEAPONS = {
	["Warrior.Arms"] = { "Greatsword" },
	["Warrior.Fury"] = { nil, "Warrior" },
	["Warrior.Guardian"] = { nil, "Shield" },
	["Paladin.Protection"] = { nil, "Shield" },
	["Paladin.Holy"] = { nil, "Shield" },
	["Paladin.Retribution"] = { "Hammer" },
	["Warlock.Curses"] = { nil, "Orb" },
	["Warlock.Summoning"] = { nil, "Orb" },
	["Warlock.Chaos"] = { nil, "Orb" },
}
local ARMOR =
	{ Warrior = "Plate", Paladin = "Plate", Ranger = "Leather", Mage = "Cloth", Priest = "Cloth", Warlock = "Cloth" }

local remote = RS:FindFirstChild("DevMeasure") or Instance.new("RemoteFunction")
remote.Name = "DevMeasure"
remote.OnServerInvoke = function(p, spec, ranks, distance, empty)
	local class = string.split(spec, ".")[1]
	local own = WEAPONS[spec] or {}
	local list = {}
	local function add(slot, weapon)
		local item = { Id = slot, Slot = slot, Rarity = "Rare", Level = 50 }
		if slot == "MainHand" or slot == "OffHand" then
			item.Class = class
			if weapon ~= "Shield" then
				item.Weapon = weapon
			end
		elseif slot ~= "Amulet" then
			item.Armor = ARMOR[class]
		end
		table.insert(list, item)
	end
	add("MainHand", own[1])
	if own[2] then
		add("OffHand", own[2])
	end
	for _, slot in { "Helmet", "Shoulders", "Chest", "Gloves", "Boots", "Amulet" } do
		add(slot)
	end
	local stats = Items.TotalStats(50, class, list)
	p:SetAttribute("Spec", spec)
	p:SetAttribute("Ranks", Http:JSONEncode(ranks))
	p:SetAttribute("StatMain", stats.Main)
	p:SetAttribute("StatCrit", stats.Crit)
	p:SetAttribute("StatHaste", stats.Haste)
	p:SetAttribute("GearLook", GearLooks.Describe(list))
	p:SetAttribute("WeaponEffect", nil)
	p:SetAttribute("Zone", "Measure")
	p:SetAttribute("PracticeKill", nil)
	if p:GetAttribute("ResourceKind") == "Mana" then
		p:SetAttribute("Resource", if empty then 0 else p:GetAttribute("MaxResource"))
	end
	local char = p.Character
	local at = spot + Vector3.new(-distance, char:GetPivot().Position.Y - spot.Y, 0)
	char:PivotTo(CFrame.lookAt(at, Vector3.new(spot.X, at.Y, spot.Z)))
	return { stats.Main, stats.Crit, stats.Haste, p:GetAttribute("MaxResource") }
end
remote.Parent = RS
local n = 0
for _, d in workspace.Enemies:GetChildren() do
	if d.Name == "TrainingDummy" then
		n += 1
	end
end
return `{n} {workspace.Enemies.TrainingDummy:GetAttribute("MaxHealth")} {player:GetAttribute("Level")} {player.Character:GetPivot().Position}`
