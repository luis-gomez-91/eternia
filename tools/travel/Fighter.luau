-- Lo común de los pilotos de tools/travel (TravelClient y PlayClient): empujar
-- al personaje hacia un punto, caminar con PathfindingService y pelear con una
-- rotación por prioridad. Ver tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local player = game:GetService("Players").LocalPlayer
local Abilities = require(RS.Shared.Data.Abilities)
local Gear = require(RS.Shared.Data.Gear)
local Loadout = require(RS.Shared.Loadout)
local Use = RS.Remotes.UseAbility
local Start = RS.Remotes.StartCast

local Fighter = {}

Fighter.FLAT = Vector3.new(1, 0, 1)
local FLAT = Fighter.FLAT

-- Por clase: distancia a la que pelea y activas por prioridad ("!" = solo para
-- rematar). Las que todavía no tiene en la barra se saltan. La definitiva se
-- usa aparte, en cuanto está cargada.
Fighter.Plans = {
	Warrior = { 4, { "BattleShout", "Whirlwind", "Execute!", "MortalStrike", "Cleave", "Execute" } },
	Mage = { 25, { "Fireball", "FlameWall", "ArcaneOrb" } },
}

function Fighter.FlatDistance(a: Vector3, b: Vector3): number
	return ((a - b) * FLAT).Magnitude
end

function Fighter.Alive(mob: Instance): boolean
	return mob.Parent ~= nil and (mob:GetAttribute("Health") or 0) > 0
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

function Fighter.Steer(point: Vector3?)
	steer = point
end

local function parts()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, root
end

-- Camina hasta `distance` studs de `goal` siguiendo un camino de
-- PathfindingService (en línea recta si no hay camino). Salta si se traba.
-- `interrupt` se mira en cada paso: si devuelve algo, corta y lo devuelve.
-- Devuelve "Arrived", "Dead", "Stuck" o lo que dio `interrupt`.
function Fighter.WalkTo(goal: Vector3, distance: number, interrupt: (() -> any)?, giveUp: number?): any
	local humanoid, root = parts()
	if not humanoid or not root or humanoid.Health <= 0 then
		return "Dead"
	end
	local waypoints = { goal }
	if Fighter.FlatDistance(goal, root.Position) > 30 then
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			-- Sin saltos en el plan: con ellos manda a trepar paredes del relieve
			-- (la cima de las Ruinas) en vez de ir por el camino que sube. Si se
			-- traba, igual salta.
			AgentCanJump = false,
			WaypointSpacing = 8,
		})
		local ok = pcall(function()
			path:ComputeAsync(root.Position, goal + Vector3.new(0, 3, 0))
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = {}
			for _, waypoint in path:GetWaypoints() do
				table.insert(waypoints, waypoint.Position)
			end
			table.insert(waypoints, goal)
		end
	end
	local began = os.clock()
	local lastPos, lastMove = root.Position, os.clock()
	local index = 1
	while true do
		humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			steer = nil
			return "Dead"
		end
		if Fighter.FlatDistance(goal, root.Position) <= distance then
			steer = nil
			return "Arrived"
		end
		if interrupt then
			local reason = interrupt()
			if reason then
				steer = nil
				return reason
			end
		end
		-- Siguiente punto del camino (se saltan los que ya quedaron cerca).
		while index < #waypoints and Fighter.FlatDistance(waypoints[index], root.Position) < 4 do
			index += 1
		end
		steer = waypoints[index]
		if (root.Position - lastPos).Magnitude > 1.5 then
			lastPos, lastMove = root.Position, os.clock()
		elseif os.clock() - lastMove > 1.5 then
			humanoid.Jump = true
			lastMove = os.clock()
			-- Trabado en un punto: se prueba el siguiente.
			index = math.min(index + 1, #waypoints)
		end
		if os.clock() - began > (giveUp or 120) then
			steer = nil
			return "Stuck"
		end
		task.wait(0.1)
	end
end

-- Pelea con la rotación de su clase: `Attack(target)` es un tick (se llama en
-- cada cuadro con el objetivo a su alcance).
function Fighter.new(plan)
	local ready, gcd, busy, nextSwing, swing = {}, 0, 0, 0, 0
	local pending
	local fighter = {}

	local function attr(name)
		return player:GetAttribute(name)
	end

	local function fire(id, def, target)
		local now = os.clock()
		Use:FireServer(id, target)
		ready[id] = now + Gear.Hasted(def.Cooldown, attr("StatHaste") or 0) + 0.02
		gcd = now + Abilities.GlobalCooldown
		if def.Channel then
			busy = now + Gear.Hasted(def.Channel, attr("StatHaste") or 0) + 0.1
		end
	end

	function fighter.Attack(target)
		local now = os.clock()
		local haste = attr("StatHaste") or 0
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
			local ultimate = Loadout.PlayerAbilityAt(player, "Ultimate")
			if ultimate and (attr("UltimateCharge") or 0) >= 1 and (ready[ultimate] or 0) <= now then
				fire(ultimate, Abilities.Actives[ultimate], target)
				return
			end
			local resource = attr("Resource") or 0
			local low = target:GetAttribute("Health") / target:GetAttribute("MaxHealth")
			for _, name in plan[2] do
				local id = string.gsub(name, "!", "")
				local def = Abilities.Actives[id]
				if def and id ~= ultimate and Loadout.PlayerSlotOf(player, id) and (ready[id] or 0) <= now then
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
		local basic = Loadout.BasicAttack(player)
		if now >= nextSwing then
			Use:FireServer("BasicAttack", target)
			swing = if now - nextSwing > basic.ComboReset then 1 else swing % #basic.Hits + 1
			local recovery = Gear.Hasted(basic.Hits[swing].Recovery, haste)
			nextSwing = (if now - nextSwing < 0.06 then nextSwing else now) + recovery
		end
	end

	-- Pelea contra `target` hasta que muera, muera el jugador o pasen `limit`
	-- segundos: se acerca a su alcance, lo mira y ataca. `others` (opcional)
	-- da otro objetivo cuando el actual muere en medio de la pelea.
	function fighter.Fight(target, limit: number?)
		local began = os.clock()
		while Fighter.Alive(target) and os.clock() - began < (limit or 90) do
			local humanoid, root = parts()
			if not humanoid or not root or humanoid.Health <= 0 then
				break
			end
			Run.Heartbeat:Wait()
			local at = target:GetPivot().Position
			local d = Fighter.FlatDistance(at, root.Position) - (target:GetAttribute("HitRadius") or 2)
			if d > plan[1] + 1 then
				steer = at
			else
				steer = nil
				local look = Vector3.new(at.X, root.Position.Y, at.Z)
				if Fighter.FlatDistance(look, root.Position) > 0.5 then
					root.CFrame = CFrame.lookAt(root.Position, look)
				end
			end
			fighter.Attack(target)
		end
		steer = nil
		return os.clock() - began
	end

	return fighter
end

return Fighter
