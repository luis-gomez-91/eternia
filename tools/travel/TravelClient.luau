-- Medidor de la vuelta por mob, parte del cliente: busca el mob más cercano de
-- la subárea, camina hasta él, lo mata con una rotación por prioridad y, si
-- quedó con poca vida, descansa. Anota caminata, pelea y descanso de cada mob.
-- Ver tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local Abilities = require(RS.Shared.Data.Abilities)
local Gear = require(RS.Shared.Data.Gear)
local Mobs = require(RS.Shared.Data.Mobs).Mobs
local World = require(RS.Shared.Data.World)
local Loadout = require(RS.Shared.Loadout)
local Use = RS.Remotes.UseAbility
local Start = RS.Remotes.StartCast
local Travel = RS:WaitForChild("DevTravel")

-- Resultado en el atributo "TravelOut" del jugador (JSON: Log con el resumen
-- de cada subárea, Detail con cada mob y Done), para leerlo desde el MCP.
local out = { Log = {}, Detail = {}, Done = false }
local function publish()
	player:SetAttribute("TravelOut", game:GetService("HttpService"):JSONEncode(out))
end

local FLAT = Vector3.new(1, 0, 1)
-- Por clase: distancia a la que pelea y activas por prioridad ("!" = solo para
-- rematar). Las que todavía no tiene en la barra se saltan.
local PLAN = {
	Warrior = { 4, { "BattleShout", "Whirlwind", "Execute!", "MortalStrike", "Cleave", "Execute" } },
	Mage = { 25, { "Fireball", "FlameWall", "ArcaneOrb" } },
}
-- Se descansa al terminar un mob con menos de esta vida, hasta `REST_TO`.
local REST_BELOW, REST_TO = 0.5, 0.95

local function attr(name)
	return player:GetAttribute(name)
end
local function alive(mob)
	return mob.Parent ~= nil and (mob:GetAttribute("Health") or 0) > 0
end
local function flatDistance(a: Vector3, b: Vector3)
	return ((a - b) * FLAT).Magnitude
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

-- Hacia dónde camina: los controles del juego pisan Humanoid:MoveTo en cada
-- cuadro, así que se empuja con Humanoid:Move después de ellos.
local steer: Vector3? = nil
Run.Heartbeat:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if steer and humanoid and root then
		local offset = (steer - root.Position) * FLAT
		if offset.Magnitude > 0.5 then
			humanoid:Move(offset.Unit, false)
		end
	end
end)

local function run(subarea: string, level: number, kills: number, limit: number)
	local class = attr("Class")
	local plan = PLAN[class]
	local setup = Travel:InvokeServer(level, subarea)
	task.wait(2)
	local character = player.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")
	local haste = attr("StatHaste") or 0
	local basic = Loadout.BasicAttack(player)
	local log = {}
	local skip = {}
	local deaths = 0
	-- Tiempo trabado contra el escenario hasta rendirse con un mob (no cuenta).
	local stuck, stuckTotal = 0, 0
	local began = os.clock()
	local xpStart, levelStart = attr("XP"), attr("Level")
	local walkFrom = os.clock()
	local ready, gcd, busy, nextSwing, swing = {}, 0, 0, 0, 0
	local pending

	local function fire(id, def, target)
		local now = os.clock()
		Use:FireServer(id, target)
		ready[id] = now + Gear.Hasted(def.Cooldown, haste) + 0.02
		gcd = now + Abilities.GlobalCooldown
		if def.Channel then
			busy = now + Gear.Hasted(def.Channel, haste) + 0.1
		end
	end

	-- Un tick de pelea contra `target`.
	local function attack(target)
		local now = os.clock()
		if now < busy then
			return
		end
		if pending then
			local id = pending
			pending = nil
			fire(id, Abilities.Actives[id], target)
			return
		end
		if now >= gcd then
			local resource = attr("Resource") or 0
			local low = target:GetAttribute("Health") / target:GetAttribute("MaxHealth")
			for _, name in plan[2] do
				local id = string.gsub(name, "!", "")
				local def = Abilities.Actives[id]
				if def and Loadout.PlayerSlotOf(player, id) and (ready[id] or 0) <= now then
					local skipIt = name == "Execute!" and low >= (def.ExecuteBelow or 0)
					if not skipIt and resource >= Abilities.CostOf(def, 0, false) then
						if def.CastTime and attr("InstantNext") ~= id then
							Start:FireServer(id, target)
							busy = now + Gear.Hasted(def.CastTime, haste)
							pending = id
						else
							fire(id, def, target)
						end
						return
					end
				end
			end
		end
		if now >= nextSwing then
			Use:FireServer("BasicAttack", target)
			swing = if now - nextSwing > basic.ComboReset then 1 else swing % #basic.Hits + 1
			local recovery = Gear.Hasted(basic.Hits[swing].Recovery, haste)
			nextSwing = (if now - nextSwing < 0.06 then nextSwing else now) + recovery
		end
	end

	while #log < kills and os.clock() - began < limit do
		if humanoid.Health <= 0 then
			deaths += 1
			steer = nil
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
			steer = target:GetPivot().Position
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
		steer = nil
		-- Pelea.
		local fightStart = os.clock()
		local healthStart = humanoid.Health / humanoid.MaxHealth
		while alive(target) and humanoid.Health > 0 and os.clock() - fightStart < 90 do
			Run.Heartbeat:Wait()
			local at = target:GetPivot().Position
			local d = flatDistance(at, root.Position) - (target:GetAttribute("HitRadius") or 2)
			if d > plan[1] + 1 then
				steer = at
			else
				steer = nil
				local look = Vector3.new(at.X, root.Position.Y, at.Z)
				if flatDistance(look, root.Position) > 0.5 then
					root.CFrame = CFrame.lookAt(root.Position, look)
				end
			end
			attack(target)
		end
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
		"%s %s nivel %d (vida %d, stat %d): %d mobs en %.0f s = %.1f s por mob (camina %.1f, pelea %.1f, descansa %.1f), muertes %d, XP %d, trabado %.0f s sin contar",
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
		stuckTotal + stuck
	)
end

local Pilot = {}

function Pilot.Run(list, kills, limit)
	out.Done = false
	publish()
	for _, job in list do
		local ok, text = pcall(run, job[1], job[2], kills or 15, limit or 420)
		steer = nil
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
