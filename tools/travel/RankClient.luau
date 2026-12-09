-- Pelea de rangos (Data/MobRanks): pone el nivel y el set Común de la subárea
-- (DevTravel), cambia un mob por uno con rango (DevRank) y lo pelea con la
-- rotación de Fighter hasta matarlo o morir `Tries` veces. Anota el tiempo,
-- la vida perdida y las muertes. Ver tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local Fighter = require(script.Parent.Fighter)
local Travel = RS:WaitForChild("DevTravel")
local Rank = RS:WaitForChild("DevRank")

local out = { Log = {}, Done = false }
local function publish()
	player:SetAttribute("RankOut", Http:JSONEncode(out))
end

local alive, flatDistance = Fighter.Alive, Fighter.FlatDistance

-- Mobs vivos en pelea a menos de 30 studs (los que llamó o los de su grupo).
local function nearbyFoes(root)
	local list = {}
	for _, mob in workspace.Enemies:GetChildren() do
		if
			alive(mob)
			and mob:GetAttribute("InCombat")
			and flatDistance(mob:GetPivot().Position, root.Position) < 30
		then
			table.insert(list, mob)
		end
	end
	return list
end

-- Un trabajo: { subárea, nivel, mob, rango (o "Normal"), rasgos? }.
local function run(job, tries: number)
	local subarea, level, mobId, rank, traits = job[1], job[2], job[3], job[4], job[5]
	local fighter = Fighter.new(Fighter.Plans[player:GetAttribute("Class")])
	local setup = Travel:InvokeServer(level, subarea)
	task.wait(2)
	local at: Vector3? = Rank:InvokeServer(mobId, if rank == "Normal" then nil else rank, traits)
	if not at then
		return `{subarea} {mobId} {rank}: no hay mob`
	end
	-- Se camina hasta ahí para que llegue el modelo (streaming) y se toma el
	-- más cercano de ese Id y ese rango.
	Fighter.WalkTo(at, 25, nil, 90)
	local target: Model? = nil
	local deadline = os.clock() + 10
	while not target and os.clock() < deadline do
		local bestDistance = 30
		for _, mob in workspace.Enemies:GetChildren() do
			local d = flatDistance(mob:GetPivot().Position, at)
			if
				mob:GetAttribute("MobId") == mobId
				and (mob:GetAttribute("Rank") or "Normal") == rank
				and alive(mob)
				and d < bestDistance
			then
				target, bestDistance = mob, d
			end
		end
		task.wait(0.2)
	end
	if not target then
		return `{subarea} {mobId} {rank}: no llegó el mob`
	end
	local label = `{mobId} {target:GetAttribute("Level")} {rank} [{target:GetAttribute("Traits") or ""}]`
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local deaths, lost, fightTime, adds = 0, 0, 0, 0
	local lowest, mobLowest = 1, 1
	local seen = {}
	local healthConn
	local function watch()
		local last = humanoid.Health
		healthConn = humanoid.HealthChanged:Connect(function(h)
			if h < last then
				lost += (last - h) / humanoid.MaxHealth
			end
			last = h
			lowest = math.min(lowest, h / humanoid.MaxHealth)
		end)
	end
	watch()
	local giveUp = os.clock() + 600
	while alive(target) and deaths < tries and os.clock() < giveUp do
		local root = character:WaitForChild("HumanoidRootPart")
		-- Cerca se acerca la pelea misma (rodea lo que la traba).
		if flatDistance(target:GetPivot().Position, root.Position) > 40 then
			Fighter.WalkTo(target:GetPivot().Position, 30, nil, 90)
		end
		local began = os.clock()
		if humanoid.Health > 0 then
			-- Lo más bajo que llegó su vida (se cura si el jugador muere).
			local mobConn = target:GetAttributeChangedSignal("Health"):Connect(function()
				mobLowest = math.min(mobLowest, (target:GetAttribute("Health") or 0) / target:GetAttribute("MaxHealth"))
			end)
			fighter.Fight(target, 240)
			mobConn:Disconnect()
			-- Lo que quedó en pelea alrededor (lo que llamó, su grupo).
			while humanoid.Health > 0 do
				local foes = nearbyFoes(root)
				if #foes == 0 then
					break
				end
				for _, foe in foes do
					if not seen[foe] and foe ~= target then
						seen[foe] = true
						adds += 1
					end
				end
				fighter.Fight(foes[1], 60)
			end
		end
		fightTime += os.clock() - began
		if humanoid.Health <= 0 then
			deaths += 1
			healthConn:Disconnect()
			Fighter.Steer(nil)
			character = player.CharacterAdded:Wait()
			task.wait(2)
			humanoid = character:WaitForChild("Humanoid")
			watch()
		end
	end
	healthConn:Disconnect()
	Fighter.Steer(nil)
	local left = if alive(target) then target:GetAttribute("Health") / target:GetAttribute("MaxHealth") else 0
	return string.format(
		"%s %s (Warrior %d, vida %d): %s en %.0f s de pelea, vida perdida %d%% (mínimo %d%%), muertes %d, otros mobs %d, al mob le queda %d%% (lo más bajo, %d%%)",
		subarea,
		label,
		setup[1],
		setup[3],
		if left == 0 then "muerto" else "vivo",
		fightTime,
		lost * 100,
		lowest * 100,
		deaths,
		adds,
		left * 100,
		mobLowest * 100
	)
end

local Pilot = {}

function Pilot.Run(list, tries)
	out.Done = false
	publish()
	for _, job in list do
		local ok, text = pcall(run, job, tries or 3)
		Fighter.Steer(nil)
		text = if ok then text else `{job[1]} {job[3]} {job[4]} error: {text}`
		table.insert(out.Log, text)
		print("[Rango]", text)
		publish()
	end
	out.Done = true
	publish()
	print("[Rango] FIN")
end

return Pilot
