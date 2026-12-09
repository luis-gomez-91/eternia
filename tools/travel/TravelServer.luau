-- Medidor de la vuelta por mob, parte del servidor: guarda el perfil, pone el
-- nivel, el set Común de ese nivel y lleva al jugador a la fogata de la
-- subárea. Ver tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players"):GetPlayers()[1]
local World = require(RS.Shared.Data.World)
local Progression = require(RS.Shared.Data.Progression)
local Loadout = require(RS.Shared.Loadout)

if not SS:FindFirstChild("TravelBackup") then
	local v = Instance.new("StringValue")
	v.Name = "TravelBackup"
	v.Value = Http:JSONEncode(SS.DevData:Invoke("Snapshot", player))
	v.Parent = SS
end

local ARMOR =
	{ Warrior = "Plate", Paladin = "Plate", Ranger = "Leather", Mage = "Cloth", Priest = "Cloth", Warlock = "Cloth" }

local function commonSet(class: string, level: number)
	local equipped = {}
	for _, slot in { "MainHand", "Helmet", "Shoulders", "Chest", "Gloves", "Boots", "Amulet" } do
		local item: any = { Id = Http:GenerateGUID(false), Slot = slot, Rarity = "Common", Level = level }
		if slot == "MainHand" then
			item.Class = class
		elseif slot ~= "Amulet" then
			item.Armor = ARMOR[class]
		end
		equipped[slot] = item
	end
	return equipped
end

local remote = RS:FindFirstChild("DevTravel") or Instance.new("RemoteFunction")
remote.Name = "DevTravel"
remote.OnServerInvoke = function(p, level: number, subareaId: string)
	local class = p:GetAttribute("Class")
	local copy = SS.DevData:Invoke("Snapshot", p)
	copy.Level = level
	copy.XP = 0
	copy.Equipped = commonSet(class, level)
	-- Los puntos del nivel, repartidos de a uno: primero las activas, después las pasivas.
	local spec = copy.Specs[class]
	if spec and level >= Progression.SpecLevel then
		local ranks = {}
		local list = Loadout.Rankables(class, spec, level)
		local points = Progression.SpecPoints(level)
		while points > 0 do
			local raised = false
			for _, kind in { "Active", "Passive" } do
				for _, entry in list do
					local rank = ranks[entry.Id] or entry.Min
					if points > 0 and entry.Kind == kind and rank < entry.Max then
						ranks[entry.Id] = rank + 1
						points -= 1
						raised = true
					end
				end
				if raised then
					break
				end
			end
			if not raised then
				break
			end
		end
		copy.Ranks[spec] = ranks
	end
	SS.DevData:Invoke("SetLevel", p, if level == 1 then 2 else 1)
	SS.DevData:Invoke("Restore", p, copy)
	local fire = World.Subareas[subareaId].Campfire
	local char = p.Character
	char:PivotTo(CFrame.new(fire + Vector3.new(0, 4, 0)))
	task.wait(1)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	humanoid.Health = humanoid.MaxHealth
	return {
		p:GetAttribute("Level"),
		p:GetAttribute("StatMain"),
		humanoid.MaxHealth,
		p:GetAttribute("Zone"),
		p:GetAttribute("Subarea"),
	}
end
remote.Parent = RS

-- Pelea de rangos (RankClient): cambia el mob de ese Id más cercano al jugador,
-- en su subárea, por uno con rango (nil: Normal) y devuelve dónde quedó.
local rankRemote = RS:FindFirstChild("DevRank") or Instance.new("RemoteFunction")
rankRemote.Name = "DevRank"
rankRemote.OnServerInvoke = function(p, mobId: string, rank: string?, traits: { string }?)
	local at = p.Character:GetPivot().Position
	local subarea = World.SubareaAt(at)
	local best, bestDistance = nil, math.huge
	for _, mob in workspace.Enemies:GetChildren() do
		local here = World.SubareaAt(mob:GetPivot().Position)
		local d = (mob:GetPivot().Position - at).Magnitude
		if
			mob:GetAttribute("MobId") == mobId
			and (mob:GetAttribute("Health") or 0) > 0
			and here
			and subarea
			and here.Id == subarea.Id
			and d < bestDistance
		then
			best, bestDistance = mob, d
		end
	end
	-- La posición: con streaming, el modelo todavía no llegó al cliente.
	local model = best and SS.MobRank:Invoke(best, rank, traits)
	return model and model:GetPivot().Position
end
rankRemote.Parent = RS
return `ok {player.Name} {player:GetAttribute("Level")} {player:GetAttribute("Class")}`
