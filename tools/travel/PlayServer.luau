-- Recorrido de una banda, parte del servidor: guarda el perfil, lo cambia por
-- uno nuevo (nivel 1, sin equipo ni encargos, con el tutorial por hacer),
-- adelanta los eventos de zona y da la XP de la mazmorra sin jugarla. Ver
-- tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players"):GetPlayers()[1]
local Dungeons = require(RS.Shared.Data.Dungeons)
local Mobs = require(RS.Shared.Data.Mobs).Mobs
local Progression = require(RS.Shared.Data.Progression)
local Quests = require(RS.Shared.Data.Quests)

if not SS:FindFirstChild("PlayBackup") then
	local v = Instance.new("StringValue")
	v.Name = "PlayBackup"
	v.Value = Http:JSONEncode(SS.DevData:Invoke("Snapshot", player))
	v.Parent = SS
end

-- XP que deja una pasada de la mazmorra en normal a un jugador de `level`: la
-- de cada mob (sin los de difícil) y la del cofre, doble con la primera
-- victoria del día.
local function dungeonXp(def, level: number): (number, number)
	local mobs = 0
	for _, room in def.Rooms do
		for _, spawn in room.Spawns or {} do
			local mob = Mobs[spawn.Mob]
			if mob and not spawn.HardOnly then
				local xp = Progression.MobXp(mob.XP, mob.Level, spawn.Level)
				mobs += Progression.KillXp(xp, spawn.Level, level)
			end
		end
	end
	local chest = Dungeons.ChestReward(def, "Normal", true, function()
		return 1
	end).Xp
	return mobs * Dungeons.FirstWinBonus, chest * Dungeons.FirstWinBonus
end

local remote = RS:FindFirstChild("DevPlay") or Instance.new("RemoteFunction")
remote.Name = "DevPlay"
remote.OnServerInvoke = function(p, action: string, arg: any)
	if action == "Fresh" then
		local copy = SS.DevData:Invoke("Snapshot", p)
		copy.Level = 1
		copy.XP = 0
		copy.Class = "Warrior"
		copy.Inventory = {}
		copy.Equipped = {}
		copy.Specs = {}
		copy.Ranks = {}
		copy.Gold = 0
		copy.Insignias = 0
		copy.Quests = Quests.NewState()
		copy.Chests = {}
		copy.Daily = {}
		copy.Materials = {}
		copy.Kills = {}
		copy.Tutorial = false
		copy.FinderBan = 0
		SS.DevData:Invoke("Restore", p, copy)
		return SS.Tutorial:Invoke("Start", p)
	elseif action == "Event" then
		return SS.ZoneEvent:Invoke("Start")
	elseif action == "Dungeon" then
		-- Sin jugarla: el piloto no hace una mazmorra de 5. Da su XP.
		local def = Dungeons.ById[arg]
		local copy = SS.DevData:Invoke("Snapshot", p)
		local mobs, chest = dungeonXp(def, copy.Level)
		local xp = copy.XP + mobs + chest
		while copy.Level < Progression.MaxLevel and xp >= Progression.XpToNext(copy.Level) do
			xp -= Progression.XpToNext(copy.Level)
			copy.Level += 1
		end
		copy.XP = xp
		SS.DevData:Invoke("Restore", p, copy)
		return { Mobs = mobs, Chest = chest, Level = copy.Level }
	end
	return nil
end
remote.Parent = RS
return `ok {player.Name} {player:GetAttribute("Level")} {player:GetAttribute("Class")}`
