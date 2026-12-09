-- Medidor de la vuelta por mob, parte del cliente: busca el mob más cercano de
-- la subárea, camina hasta él, lo mata con una rotación por prioridad y, si
-- quedó con poca vida, descansa. Anota caminata, pelea y descanso de cada mob.
-- Ver tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Mobs = require(RS.Shared.Data.Mobs).Mobs
local World = require(RS.Shared.Data.World)
local Fighter = require(script.Parent.Fighter)
local Travel = RS:WaitForChild("DevTravel")

-- Oro y materiales de los mobs (LootExtras), contados por subárea.
local loot = { gold = 0, main = 0, scarce = 0, gear = 0 }
local MobLoot = require(RS.Shared.Data.MobLoot)
local SCARCE = {}
for _, m in MobLoot.Materials do
	SCARCE[m.Scarce] = true
end
RS:WaitForChild("Remotes"):WaitForChild("LootExtras").OnClientEvent:Connect(function(gold, materials)
	loot.gold += gold
	for _, id in materials do
		if SCARCE[id] then
			loot.scarce += 1
		else
			loot.main += 1
		end
	end
end)
RS.Remotes:WaitForChild("LootDrop").OnClientEvent:Connect(function(_, _, _, _, owner)
	if owner == player.UserId then
		loot.gear += 1
	end
end)

-- Resultado en el atributo "TravelOut" del jugador (JSON: Log con el resumen
-- de cada subárea, Detail con cada mob y Done), para leerlo desde el MCP.
local out = { Log = {}, Detail = {}, Done = false }
local function publish()
	player:SetAttribute("TravelOut", game:GetService("HttpService"):JSONEncode(out))
end

local alive, flatDistance = Fighter.Alive, Fighter.FlatDistance
-- Se descansa al terminar un mob con menos de esta vida, hasta `REST_TO`.
local REST_BELOW, REST_TO = 0.5, 0.95

local function attr(name)
	return player:GetAttribute(name)
end

-- Mobs comunes vivos de la subárea (sin jefes ni élites).
local function candidates(subarea)
	local list = {}
	for _, mob in workspace.Enemies:GetChildren() do
		local def = Mobs[mob:GetAttribute("MobId") or ""]
		if def and not def.Boss and def.Template ~= "Elite" and alive(mob) then
			local here = World.SubareaAt(mob:GetPivot().Position)
			if here and here.Id == subarea then
				table.insert(list, mob)
			end
		end
	end
	return list
end

local function pickTarget(subarea, root, skip)
	-- Primero el que ya nos está pegando; si no, el más cercano.
	local best, bestDistance = nil, math.huge
	for _, mob in candidates(subarea) do
		if not skip[mob] then
			local d = flatDistance(mob:GetPivot().Position, root.Position)
			if mob:GetAttribute("InCombat") and d < 20 then
				d -= 1000
			end
			if d < bestDistance then
				best, bestDistance = mob, d
			end
		end
	end
	return best
end

local function run(subarea: string, level: number, kills: number, limit: number)
	local class = attr("Class")
	local plan = Fighter.Plans[class]
	local setup = Travel:InvokeServer(level, subarea)
	task.wait(2)
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")
	local fighter = Fighter.new(plan)
	local log = {}
	local skip = {}
	local deaths = 0
	-- Tiempo trabado contra el escenario hasta rendirse con un mob (no cuenta).
	local stuck, stuckTotal = 0, 0
	local began = os.clock()
	loot.gold, loot.main, loot.scarce, loot.gear = 0, 0, 0, 0
	local xpStart, levelStart = attr("XP"), attr("Level")
	local walkFrom = os.clock()

	while #log < kills and os.clock() - began < limit do
		if humanoid.Health <= 0 then
			deaths += 1
			Fighter.Steer(nil)
			character = player.CharacterAdded:Wait()
			task.wait(2)
			humanoid = character:WaitForChild("Humanoid")
			root = character:WaitForChild("HumanoidRootPart")
			walkFrom = os.clock()
			continue
		end
		local target = pickTarget(subarea, root, skip)
		if not target then
			task.wait(0.5)
			continue
		end
		-- Caminata hasta su alcance (se rinde a los 30 s y busca otro).
		local seekStart = os.clock()
		local lastPos, lastMove = root.Position, os.clock()
		local reached = false
		while alive(target) and humanoid.Health > 0 and os.clock() - seekStart < 30 do
			local d = flatDistance(target:GetPivot().Position, root.Position) - (target:GetAttribute("HitRadius") or 2)
			if d <= plan[1] then
				reached = true
				break
			end
			Fighter.Steer(target:GetPivot().Position)
			if (root.Position - lastPos).Magnitude > 1.5 then
				lastPos, lastMove = root.Position, os.clock()
			elseif os.clock() - lastMove > 1.5 then
				humanoid.Jump = true
				lastMove = os.clock()
			end
			task.wait(0.1)
		end
		if not reached then
			if alive(target) and humanoid.Health > 0 then
				skip[target] = true
				stuck += os.clock() - seekStart
			end
			continue
		end
		Fighter.Steer(nil)
		-- Pelea.
		local fightStart = os.clock()
		local healthStart = humanoid.Health / humanoid.MaxHealth
		fighter.Fight(target, 90)
		if humanoid.Health <= 0 then
			continue
		end
		local fightEnd = os.clock()
		local healthEnd = humanoid.Health / humanoid.MaxHealth
		-- Descanso.
		local restStart = os.clock()
		if healthEnd < REST_BELOW then
			while humanoid.Health > 0 and humanoid.Health / humanoid.MaxHealth < REST_TO do
				task.wait(0.25)
			end
		end
		local entry = {
			mob = `{target:GetAttribute("MobId")} {target:GetAttribute("Level")}`,
			walk = fightStart - walkFrom - stuck,
			stuck = stuck,
			fight = fightEnd - fightStart,
			rest = os.clock() - restStart,
			lost = healthStart - healthEnd,
		}
		table.insert(log, entry)
		local line = string.format(
			"%s %s: camina %.1f (trabado %.0f), pelea %.1f, descansa %.1f, pierde %d%%",
			subarea,
			entry.mob,
			entry.walk,
			entry.stuck,
			entry.fight,
			entry.rest,
			entry.lost * 100
		)
		table.insert(out.Detail, line)
		print("[Vuelta]", line)
		publish()
		stuckTotal += stuck
		stuck = 0
		walkFrom = os.clock()
	end
	local total = os.clock() - began - stuckTotal - stuck
	local sum = { walk = 0, fight = 0, rest = 0 }
	for _, e in log do
		sum.walk += e.walk
		sum.fight += e.fight
		sum.rest += e.rest
	end
	local n = math.max(#log, 1)
	local xp = (attr("XP") - xpStart)
	if attr("Level") ~= levelStart then
		xp = -1 -- subió de nivel: la XP no se puede restar así
	end
	return string.format(
		"%s %s nivel %d (vida %d, stat %d): %d mobs en %.0f s = %.1f s por mob (camina %.1f, pelea %.1f, descansa %.1f), muertes %d, XP %d, trabado %.0f s sin contar; oro %d (%.0f/h), materiales %d + %d escasos (%.0f + %.0f/h), equipo %d",
		subarea,
		class,
		setup[1],
		setup[3],
		setup[2],
		#log,
		total,
		total / n,
		sum.walk / n,
		sum.fight / n,
		sum.rest / n,
		deaths,
		xp,
		stuckTotal + stuck,
		loot.gold,
		loot.gold * 3600 / total,
		loot.main,
		loot.scarce,
		loot.main * 3600 / total,
		loot.scarce * 3600 / total,
		loot.gear
	)
end

local Pilot = {}

function Pilot.Run(list, kills, limit)
	out.Done = false
	publish()
	for _, job in list do
		local ok, text = pcall(run, job[1], job[2], kills or 15, limit or 420)
		Fighter.Steer(nil)
		text = if ok then text else `{job[1]} error: {text}`
		table.insert(out.Log, text)
		print("[Vuelta]", text)
		publish()
	end
	out.Done = true
	publish()
	print("[Vuelta] FIN")
end

return Pilot
