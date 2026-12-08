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
local World = require(RS.Shared.Data.World)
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

-- Subidas: PathfindingService no sabe del límite de pendiente (World.MaxSlope)
-- y traza la subida derecho por la ladera (la cima de las Ruinas). Para subir
-- más de CLIMB studs se va por los caminos tallados de la zona (`Roads`, en
-- curva como en el terreno): desde el que llega a la altura de `goal` se
-- buscan hacia abajo los que empalman, hasta el que sale de la altura actual.
local CLIMB = 5
local function climbRoads(from: Vector3, goal: Vector3): { { Vector3 } }?
	for _, zone in { World.Shadowwood, World.RedSands } do
		local origin = zone.Origin
		if math.abs(goal.X - origin.X) > zone.Half or math.abs(goal.Z - origin.Z) > zone.Half then
			continue
		end
		-- Alturas del suelo, no de los puntos: la raíz de un mob grande (el
		-- Escorpión Rey) queda 6 studs sobre la cima y no empalmaba con su camino.
		local low = zone.GroundAt(from.X - origin.X, from.Z - origin.Z)
		local high = zone.GroundAt(goal.X - origin.X, goal.Z - origin.Z)
		-- Cada camino en el sentido en que sube (la avenida de la Ciudad
		-- Enterrada está escrita bajando: sirve para salir de la hondonada).
		local roads = {}
		for _, road in zone.Roads do
			if road[1][3] > road[#road][3] then
				local reversed = {}
				for i = #road, 1, -1 do
					table.insert(reversed, road[i])
				end
				road = reversed
			end
			table.insert(roads, road)
		end
		local chain = {}
		local reach, at = high, Vector2.new(goal.X - origin.X, goal.Z - origin.Z)
		while reach > low + CLIMB / 2 do
			local best, bestDistance = nil, math.huge
			for _, road in roads do
				local top, bottom = road[#road], road[1]
				local d = (Vector2.new(top[1], top[2]) - at).Magnitude
				if bottom[3] < top[3] and math.abs(top[3] - reach) <= 4 and d < bestDistance then
					best, bestDistance = road, d
				end
			end
			if not best or table.find(chain, best) then
				break
			end
			table.insert(chain, 1, best)
			reach, at = best[1][3], Vector2.new(best[1][1], best[1][2])
		end
		if #chain == 0 then
			return nil
		end
		local out = {}
		for _, road in chain do
			local points = {}
			for _, point in World.Curve(road, 6) do
				table.insert(points, zone.At(point[1], point[2]))
			end
			table.insert(out, points)
		end
		return out
	end
	return nil
end

-- Sigue `waypoints` hasta `distance` studs de `goal`. Salta si se traba.
local function follow(
	waypoints: { Vector3 },
	goal: Vector3,
	distance: number,
	interrupt: (() -> any)?,
	deadline: number
): any
	local humanoid, root = parts()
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
		if os.clock() > deadline then
			steer = nil
			return "Stuck"
		end
		task.wait(0.1)
	end
end

-- Camino de PathfindingService hasta `goal` (en línea recta si no hay).
local function pathTo(from: Vector3, goal: Vector3, near: boolean?): { Vector3 }
	local waypoints = { goal }
	if near or Fighter.FlatDistance(goal, from) > 30 then
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			-- Sin saltos en el plan: con ellos manda a trepar paredes del relieve
			-- en vez de ir por el camino que sube. Si se traba, igual salta.
			AgentCanJump = false,
			WaypointSpacing = 8,
		})
		-- Si la meta es una pieza (un farol, un altar) no hay camino hasta ella:
		-- entonces, hasta 6 studs antes, del lado de donde viene.
		local toward = ((from - goal) * Vector3.new(1, 0, 1)).Unit * 6
		local ok = false
		for _, target in { goal, goal + toward } do
			ok = pcall(function()
				path:ComputeAsync(from, target + Vector3.new(0, 3, 0))
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				break
			end
		end
		if ok and path.Status == Enum.PathStatus.Success then
			waypoints = {}
			for _, waypoint in path:GetWaypoints() do
				table.insert(waypoints, waypoint.Position)
			end
			table.insert(waypoints, goal)
		end
	end
	return waypoints
end

-- Camina hasta `distance` studs de `goal`: por los caminos que suben si tiene
-- que subir y después con PathfindingService. Salta si se traba.
-- `interrupt` se mira en cada paso: si devuelve algo, corta y lo devuelve.
-- Devuelve "Arrived", "Dead", "Stuck" o lo que dio `interrupt`.
function Fighter.WalkTo(goal: Vector3, distance: number, interrupt: (() -> any)?, giveUp: number?): any
	local humanoid, root = parts()
	if not humanoid or not root or humanoid.Health <= 0 then
		return "Dead"
	end
	local deadline = os.clock() + (giveUp or 120)
	if goal.Y - root.Position.Y > CLIMB and Fighter.FlatDistance(goal, root.Position) > 30 then
		for _, road in climbRoads(root.Position, goal) or {} do
			local result = follow(pathTo(root.Position, road[1]), road[1], 6, interrupt, deadline)
			if result ~= "Arrived" then
				return result
			end
			result = follow(road, road[#road], 4, interrupt, deadline)
			if result ~= "Arrived" then
				return result
			end
			_, root = parts()
		end
	end
	return follow(pathTo(root.Position, goal), goal, distance, interrupt, deadline)
end

-- Hacia `goal` derecho; si lleva 1,5 s sin moverse (una empalizada, una
-- carpa), salta y da la vuelta por un camino de PathfindingService hasta
-- llegar a su final. Se llama en cada paso con el mismo `state` (una tabla vacía al empezar).
function Fighter.SteerAround(goal: Vector3, state: { [string]: any })
	local humanoid, root = parts()
	if not humanoid or not root then
		return
	end
	local now = os.clock()
	if not state.Last or (root.Position - state.Last).Magnitude > 1.5 then
		state.Last, state.Moved = root.Position, now
	elseif now - state.Moved > 1.5 then
		state.Moved = now
		humanoid.Jump = true
		state.Detour, state.Index = pathTo(root.Position, goal, true), 1
	end
	local detour = state.Detour
	if detour then
		while state.Index < #detour and Fighter.FlatDistance(detour[state.Index], root.Position) < 3 do
			state.Index += 1
		end
		if state.Index >= #detour then
			state.Detour = nil
		else
			steer = detour[state.Index]
			return
		end
	end
	steer = goal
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
		local around = {}
		while Fighter.Alive(target) and os.clock() - began < (limit or 90) do
			local humanoid, root = parts()
			if not humanoid or not root or humanoid.Health <= 0 then
				break
			end
			Run.Heartbeat:Wait()
			local at = target:GetPivot().Position
			local d = Fighter.FlatDistance(at, root.Position) - (target:GetAttribute("HitRadius") or 2)
			if d > plan[1] + 1 then
				Fighter.SteerAround(at, around)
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
