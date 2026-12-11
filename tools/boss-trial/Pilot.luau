-- Prueba de jefe (solo para desarrollo, fuera del juego): piloto de un cliente
-- según su rama (tank, sanador o daño) contra el Ogro de la Prueba (o el jefe
-- de _G.PilotBoss, el Id del mob). Se pega en
-- execute_luau de cada cliente; _G.Pilot.Start() espera al jefe y pelea hasta
-- que muere, y deja en _G.PilotResult los usos de cada activa. El tank se
-- pega al ogro, el sanador se queda a _G.HealerDistance (22) detrás del tank
-- y el daño, al costado. Sí corta las canalizaciones del jefe con la activa
-- que interrumpe de su clase.
--
-- Esquive: sin `_G.PilotDodge` no esquiva (el peor caso). Con
-- `_G.PilotDodge = true`, como un jugador normal: ve la zona roja, reacciona
-- entre 0,4 y 0,6 s después (`_G.PilotReaction = { 0.4, 0.6 }`), a veces no
-- la ve (`_G.PilotMiss`, 15%), sale caminando al lugar seguro más cercano o
-- con el dash si caminando no llega. El tank recibe el Golpe aplastante de
-- Krag (los golpes con `Whiff` son para él). Ver tools/boss-trial/README.md.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Paths = game:GetService("PathfindingService")
local player = Players.LocalPlayer
local Abilities = require(RS.Shared.Data.Abilities)
local Gear = require(RS.Shared.Data.Gear)
local Loadout = require(RS.Shared.Loadout)
local Use = RS.Remotes.UseAbility
local Start = RS.Remotes.StartCast
local MobData = require(RS.Shared.Data.Mobs)
local Shapes = require(RS.Shared.Shapes)
local DODGE = Abilities.Dodge
local Dash =
	require(player:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Util"):WaitForChild("Dash"))

local function attr(name)
	return player:GetAttribute(name)
end

-- Rotación de daño por rama (del medidor del muñeco) y distancia al jefe.
local DPS = {
	["Mage.Fire"] = { 10, { "Fireball", "FlameWall", "ArcaneOrb" } },
	["Warrior.Guardian"] = { 4, { "BattleShout", "ShieldSlam", "Charge", "Cleave" } },
	["Paladin.Protection"] = { 4, { "Judgment", "HolyShield", "Consecration", "HolyStrike" } },
	["Priest.Light"] = { 0, { "Smite" } },
	["Paladin.Holy"] = { 4, { "Consecration", "HolyStrike" } },
	["Priest.Discipline"] = { 0, { "Atonement", "Penance", "Smite" } },
}
-- Ayudantes que hay que romper primero (escudo de Krag, sanadores del Faraón):
-- el daño va hacia ellos y el sanador les tira lo que le sobra; el tank sigue con
-- el jefe.
local PRIORITY = { LivingRoot = true, MummyPriest = true, StoneAnkh = true }
-- Activa de cada clase que corta una canalización o un hechizo (`Interrupt`):
-- se usa primero cuando el jefe tiene la barra de hechizo (atributo CastAttack).
local KICKS = {
	Warrior = "Charge",
	Paladin = "HolyStrike",
	Ranger = "PowerShot",
	Mage = "ArcaneOrb",
	Priest = "Smite",
	Warlock = "ShadowBlast",
}
local TANKS = { ["Warrior.Guardian"] = true, ["Paladin.Protection"] = true }
local HEALERS = { ["Priest.Light"] = true, ["Paladin.Holy"] = true, ["Priest.Discipline"] = true }

local function alive(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

local function allies()
	local list = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			table.insert(list, { p = p, f = hum.Health / hum.MaxHealth, root = root })
		end
	end
	return list
end

local function tankChar()
	for _, p in Players:GetPlayers() do
		if TANKS[p:GetAttribute("Spec")] and alive(p.Character) then
			return p.Character
		end
	end
	return nil
end

-- ¿Hay alguien de daño en el grupo? (en normal de a 2, tank y sanador solos)
local function hasDamage()
	for _, p in Players:GetPlayers() do
		local spec = p:GetAttribute("Spec")
		if spec and not TANKS[spec] and not HEALERS[spec] then
			return true
		end
	end
	return false
end

-- El ayudante de PRIORITY vivo (a menos de 80 studs) con más vida: así caen
-- casi a la vez, como piden los sacerdotes del Faraón y las raíces de Krag.
local function priorityAdd(from)
	local best, bestFraction = nil, -1
	for _, model in workspace.Enemies:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local health = model:GetAttribute("Health") or 0
		if PRIORITY[model.Name] and root and health > 0 and (root.Position - from).Magnitude < 80 then
			local fraction = health / (model:GetAttribute("MaxHealth") or health)
			if fraction > bestFraction then
				best, bestFraction = model, fraction
			end
		end
	end
	return best
end

-- La momia unida a la Sacerdotisa por el Vínculo de ankh (atributo Linked):
-- mientras viva, la sacerdotisa recibe la mitad del daño.
local function linkedAdd(from)
	for _, model in workspace.Enemies:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if
			model:GetAttribute("Linked")
			and root
			and (model:GetAttribute("Health") or 0) > 0
			and (root.Position - from).Magnitude < 80
		then
			return model
		end
	end
	return nil
end

-- Ayudantes que llama el jefe y que el daño mata cuando están junto al tank
-- (la Corte de Krag y de la Sacerdotisa, los escarabajos): el de menos vida.
local ADDS = { GoblinRaider = true, GoblinShaman = true, Mummy = true, Beetle = true, BroodSpider = true }
local function courtAdd(near)
	local best, bestHealth = nil, math.huge
	for _, model in workspace.Enemies:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local health = model:GetAttribute("Health") or 0
		if
			ADDS[model.Name]
			and root
			and health > 0
			and ((root.Position - near) * Vector3.new(1, 0, 1)).Magnitude < 20
		then
			if health < bestHealth then
				best, bestHealth = model, health
			end
		end
	end
	return best
end

-- Mientras el jefe es inmune (escudo de raíces de Krag), el tank junta a los
-- ayudantes que llama: el más cercano que no sea el jefe ni uno de PRIORITY.
local function nearestAdd(from, boss)
	local best, bestDistance = nil, 40
	for _, model in workspace.Enemies:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if model ~= boss and not PRIORITY[model.Name] and root and (model:GetAttribute("Health") or 0) > 0 then
			local distance = (root.Position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best
end

-- A quién apuntó el último ataque del jefe (por su aviso): el tank usa Provocar
-- si el jefe se va con otro.
local lastAim = { who = nil, at = 0 }
-- Esquive (con _G.PilotDodge): zonas rojas vistas que siguen activas.
local FLAT = Vector3.new(1, 0, 1)
local MARGIN = 1.5 -- radio del personaje y algo más
local dangers = {}
local dodge = { goal = nil, until_ = 0, dashes = {} }
local dodgeLog = { Seen = 0, Missed = 0, Moved = 0, Dashed = 0 }
_G.PilotDodgeLog = dodgeLog

local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- ¿El punto (plano) cae dentro de la zona? `pad` agranda la zona.
local function inside(danger, point, pad)
	local kind = danger.kind
	local p = point * FLAT
	if kind == "Rect" then
		local offset = p - danger.origin * FLAT
		local along = offset:Dot(danger.dir)
		local side = (offset - danger.dir * along).Magnitude
		return along >= -pad and along <= danger.length + pad and side <= danger.width / 2 + pad
	elseif kind == "Circles" then
		for _, c in danger.centers do
			if (p - c * FLAT).Magnitude <= danger.radius + pad then
				-- Dentro de un círculo seguro (Corona de Krag) no pega.
				for _, safe in danger.safe or {} do
					if (p - safe * FLAT).Magnitude <= danger.safeRadius - pad then
						return false
					end
				end
				return true
			end
		end
		return false
	elseif kind == "Wall" then
		local offset = p - danger.center * FLAT
		local a = offset:Dot(danger.along)
		local d = offset:Dot(danger.normal)
		return math.abs(d) <= danger.width / 2 + pad
			and math.abs(a) <= danger.span / 2 + pad
			and math.abs(a - danger.gapOffset) > danger.gap / 2 - pad
	elseif kind == "Ring" then
		return Shapes.InRing(danger.center, danger.hole, danger.radius, point, pad)
	elseif kind == "Cone" then
		return Shapes.InCone(danger.origin, danger.dir, danger.length, danger.angle, point, pad)
	elseif kind == "Stripes" then
		return Shapes.InStripes(danger.stripes, point, pad)
	elseif kind == "Marks" then
		-- Marcas: lejos de los marcados (y, si uno está marcado, de los demás).
		for _, character in danger.marked do
			local r = character:FindFirstChild("HumanoidRootPart")
			if character == player.Character then
				for _, other in Players:GetPlayers() do
					local o = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
					if o and ((o.Position - point) * FLAT).Magnitude <= danger.radius + pad then
						return true
					end
				end
			elseif r and ((r.Position - point) * FLAT).Magnitude <= danger.radius + pad then
				return true
			end
		end
		return false
	end
	return false
end

-- Charcos, cepos y franjas que quedan en el suelo (workspace.Hazards): con
-- `_G.PilotDodge`, salen de ellos y no se paran encima.
local function inHazard(point, pad)
	local folder = _G.PilotDodge and workspace:FindFirstChild("Hazards")
	if not folder then
		return false
	end
	for _, part in folder:GetChildren() do
		if part:IsA("Part") then
			if part.Shape == Enum.PartType.Cylinder then
				if ((part.Position - point) * FLAT).Magnitude <= part.Size.Y / 2 + pad then
					return true
				end
			else
				local local_ = part.CFrame:PointToObjectSpace(point)
				if math.abs(local_.X) <= part.Size.X / 2 + pad and math.abs(local_.Z) <= part.Size.Z / 2 + pad then
					return true
				end
			end
		end
	end
	return false
end

-- El punto más cercano a `point` (anillos de 3 a 15 studs) fuera de los charcos.
local function safeNear(point)
	if not inHazard(point, MARGIN) then
		return point
	end
	for _, distance in { 3, 5, 7, 9, 12, 15 } do
		for step = 0, 11 do
			local angle = step / 12 * 2 * math.pi
			local q = point + Vector3.new(math.sin(angle), 0, math.cos(angle)) * distance
			if not inHazard(q, MARGIN) then
				return q
			end
		end
	end
	return nil
end

local function unsafe(point, pad)
	if inHazard(point, pad) then
		return true
	end
	local now = os.clock()
	for _, danger in dangers do
		if danger.ends > now and inside(danger, point, pad) then
			return true
		end
	end
	return false
end

local function buildDanger(data, attack)
	local kind = attack.Kind
	local windUp = data.WindUp or attack.WindUp
	local danger
	if kind == "Swing" or kind == "Charge" or (kind == "Bolt" and not attack.Homing) then
		danger = {
			kind = "Rect",
			origin = data.Origin,
			dir = (data.Direction * FLAT).Unit,
			length = data.Length or attack.Length or 10,
			width = attack.Width or 4,
		}
		if kind == "Bolt" then
			windUp += (data.Length or 0) / (attack.Speed or 60)
		end
	elseif kind == "Slam" and data.Hole then
		danger = { kind = "Ring", center = data.Origin, hole = data.Hole, radius = data.Radius }
	elseif kind == "Cone" then
		danger = {
			kind = "Cone",
			origin = data.Origin,
			dir = (data.Direction * FLAT).Unit,
			length = data.Length,
			angle = data.Angle,
		}
	elseif kind == "Stripes" then
		danger = { kind = "Stripes", stripes = data }
	elseif kind == "Slam" then
		danger = {
			kind = "Circles",
			centers = { data.Origin },
			radius = data.Radius or attack.Radius,
			safe = data.Safe,
			safeRadius = attack.Safe and attack.Safe.Radius or 0,
		}
	elseif kind == "Barrage" then
		danger = { kind = "Circles", centers = data.Positions or {}, radius = attack.Radius }
	elseif kind == "Wall" then
		danger = {
			kind = "Wall",
			center = data.Center,
			along = data.Along,
			normal = data.Direction,
			width = data.Width,
			span = data.Span,
			gap = data.Gap,
			gapOffset = data.GapOffset,
		}
	elseif kind == "Mark" then
		danger = { kind = "Marks", marked = data.Marked or {}, radius = data.Radius or attack.Radius }
	end
	if danger then
		danger.ends = os.clock() + windUp + 0.15
	end
	return danger
end

-- El lugar seguro más cercano (sin pared en medio).
local function escapePoint(root)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace.Enemies }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local origin = root.Position
	local best, bestDistance = nil, math.huge
	for _, distance in { 3, 5, 7, 9, 12, 15, 18, 22, 26, 30, 36 } do
		for step = 0, 15 do
			local angle = step / 16 * 2 * math.pi
			local offset = Vector3.new(math.sin(angle), 0, math.cos(angle)) * distance
			local point = origin + offset
			if not unsafe(point, MARGIN) and not workspace:Raycast(origin, offset, params) then
				if distance < bestDistance then
					best, bestDistance = point, distance
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

local function tryDash(root, goal)
	local now = os.clock()
	local free = 0
	for i = #dodge.dashes, 1, -1 do
		if now - dodge.dashes[i] >= DODGE.Recharge then
			table.remove(dodge.dashes, i)
		end
	end
	free = DODGE.Charges - #dodge.dashes
	if free <= 0 then
		return false
	end
	table.insert(dodge.dashes, now)
	RS.Remotes.Dodge:FireServer()
	Dash.Start(root, goal - root.Position, DODGE.Distance / DODGE.Duration, DODGE.Duration)
	return true
end

local function react(danger)
	local root = myRoot()
	local hum = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or danger.ends <= os.clock() then
		return
	end
	if not unsafe(root.Position, MARGIN) then
		return
	end
	local goal = escapePoint(root)
	if not goal then
		return
	end
	local distance = ((goal - root.Position) * FLAT).Magnitude
	local left = danger.ends - 0.15 - os.clock()
	dodge.goal = goal
	dodge.until_ = math.max(dodge.until_, danger.ends)
	dodgeLog.Moved += 1
	hum.AutoRotate = true
	hum:MoveTo(goal)
	-- Caminando no llega: dash hacia el lugar seguro.
	if distance > hum.WalkSpeed * left * 0.85 and tryDash(root, goal) then
		dodgeLog.Dashed += 1
	end
end

-- Al volver a cargar el piloto, los avisos del anterior dejan de escucharse.
for _, conn in _G.PilotConns or {} do
	conn:Disconnect()
end
if _G.Pilot and _G.Pilot.Stop then
	_G.Pilot.Stop()
end
_G.PilotConns = {}

table.insert(
	_G.PilotConns,
	RS.Remotes.MobCue.OnClientEvent:Connect(function(model, event, data)
		if not _G.PilotDodge or event ~= "Warn" or type(data) ~= "table" or not model then
			return
		end
		local attack = MobData.Attacks[data.Attack]
		local root = myRoot()
		local mobRoot = model:FindFirstChild("HumanoidRootPart")
		if not attack or not root or not mobRoot or (mobRoot.Position - root.Position).Magnitude > 80 then
			return
		end
		-- El tank recibe el Golpe aplastante (si nadie lo recibe, sacude la sala).
		if attack.Whiff and TANKS[player:GetAttribute("Spec")] then
			return
		end
		local danger = buildDanger(data, attack)
		if not danger then
			return
		end
		dodgeLog.Seen += 1
		if math.random() < (_G.PilotMiss or 0.15) then
			dodgeLog.Missed += 1
			return
		end
		table.insert(dangers, danger)
		local reaction = _G.PilotReaction or { 0.4, 0.6 }
		task.delay(reaction[1] + math.random() * (reaction[2] - reaction[1]), react, danger)
		-- Las viejas se borran.
		local now = os.clock()
		for i = #dangers, 1, -1 do
			if dangers[i].ends < now then
				table.remove(dangers, i)
			end
		end
	end)
)

table.insert(
	_G.PilotConns,
	RS.Remotes.MobCue.OnClientEvent:Connect(function(model, event, data)
		if event ~= "Warn" or not model or model.Name ~= (_G.PilotBoss or "TrialOgre") then
			return
		end
		-- Un ataque que el jefe apunta a otro a propósito (Aim) no es perder al tank.
		if type(data) == "table" and data.Aimed then
			return
		end
		if type(data) ~= "table" or not data.Origin or not data.Direction or data.Direction.Magnitude < 1e-3 then
			return
		end
		local direction = data.Direction.Unit
		local best, bestOff = nil, 4
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r then
				local offset = r.Position - data.Origin
				local along = offset:Dot(direction)
				local off = (offset - direction * along).Magnitude
				if along > 0 and off < bestOff then
					best, bestOff = p, off
				end
			end
		end
		lastAim.who, lastAim.at = best, os.clock()
	end)
)

-- Cada Start() sube la generación: los bucles de un Start anterior terminan.
-- (Va antes de walkBack: declarada después, ahí era una global nil y nunca caminaba.)
local generation = 0

-- Al reaparecer en el punto de control, vuelve caminando a la sala del jefe
-- con PathfindingService (en línea recta se traba en las paredes). Llega a
-- 30 studs del jefe o se rinde a los 90 s.
local function walkBack(boss, gen)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local started = os.clock()
	local function bossPos()
		local b = boss:FindFirstChild("HumanoidRootPart")
		return b and b.Position
	end
	local function near()
		local b = bossPos()
		return not b or ((b - root.Position) * FLAT).Magnitude < 30
	end
	if not hum or not root or near() then
		return false
	end
	hum.AutoRotate = true
	while gen == generation and hum.Health > 0 and boss.Parent and not near() and os.clock() - started < 90 do
		-- El jefe puede desaparecer en medio (_G.TrialStage lo vuelve a poner):
		-- MoveTo(nil) cortaba el piloto con error.
		local goal = bossPos()
		if not goal then
			break
		end
		local path = Paths:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
		local ok = pcall(path.ComputeAsync, path, root.Position, goal)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			-- Sin camino: un tramo en línea recta y probar de nuevo.
			hum:MoveTo(goal)
			task.wait(1)
			continue
		end
		local points = path:GetWaypoints()
		-- Sigue el camino unos 4 s y lo vuelve a calcular (el jefe se mueve).
		local leg = os.clock()
		for i = 2, #points do
			local wp = points[i]
			if wp.Action == Enum.PathWaypointAction.Jump then
				hum.Jump = true
			end
			hum:MoveTo(wp.Position)
			local t = os.clock()
			while ((wp.Position - root.Position) * FLAT).Magnitude > 2.5 and os.clock() - t < 2 do
				task.wait(0.05)
				if gen ~= generation or hum.Health <= 0 then
					return true
				end
			end
			if near() or os.clock() - leg > 4 then
				break
			end
		end
	end
	hum:MoveTo(root.Position)
	_G.PilotWalkBack = (_G.PilotWalkBack or 0) + 1
	_G.PilotWalkBackTime = os.clock() - started
	return true
end

local function run(gen)
	-- Al reaparecer o cambiar de clase, Spec tarda un momento.
	while not attr("Spec") and gen == generation do
		task.wait(0.2)
	end
	local spec = attr("Spec")
	if not spec then
		return
	end
	local class = string.split(spec, ".")[1]
	local role = if TANKS[spec] then "Tank" elseif HEALERS[spec] then "Healer" else "Damage"
	local plan = DPS[spec]
	local log = {}
	_G.PilotLog = log
	local boss
	repeat
		task.wait(0.2)
		boss = workspace.Enemies:FindFirstChild(_G.PilotBoss or "TrialOgre")
	until (boss and (boss:GetAttribute("Health") or 1) > 0) or gen ~= generation
	if gen ~= generation then
		return
	end
	-- Al empezar, el daño y el sanador dejan que el tank tome al jefe.
	if not walkBack(boss, gen) and role ~= "Tank" then
		task.wait(3)
	end
	local char = player.Character
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char.HumanoidRootPart
	local haste = attr("StatHaste") or 0
	local basic = Loadout.BasicAttack(player)
	local ready, effect = {}, {}
	local gcd, busy, nextSwing, swing = 0, 0, 0, 0
	local pending, pendingTarget
	local lastMove = 0
	local poolSince
	local function fire(id, target)
		local def = Abilities.Actives[id]
		local now = os.clock()
		Use:FireServer(id, target)
		ready[id] = now + Gear.Hasted(def.Cooldown or 0, haste) + 0.05
		gcd = now + Abilities.GlobalCooldown
		log[id] = (log[id] or 0) + 1
		if def.Channel then
			busy = now + Gear.Hasted(def.Channel, haste) + 0.1
		end
	end
	local function canUse(id)
		local def = Abilities.Actives[id]
		-- Solo las que tiene en la barra (en las mazmorras, con menos nivel, faltan).
		if not def or not Loadout.PlayerSlotOf(player, id) then
			return false
		end
		local now = os.clock()
		if (ready[id] or 0) > now or (effect[id] or 0) > now then
			return false
		end
		local cost = Abilities.CostOf(def, 0, attr("Clearcasting") == true)
		if attr("FreeNext") == id then
			cost = 0
		end
		return (attr("Resource") or 0) >= cost
	end
	local function cast(id, target)
		local def = Abilities.Actives[id]
		if def.CastTime and attr("InstantNext") ~= id then
			Start:FireServer(id, target)
			busy = os.clock() + Gear.Hasted(def.CastTime, haste)
			pending, pendingTarget = id, target
		else
			fire(id, target)
		end
	end
	local function ultimate()
		local id = Loadout.PlayerAbilityAt(player, "Ultimate")
		if id and (attr("UltimateCharge") or 0) >= 1 then
			Use:FireServer(id, boss)
			log[id] = (log[id] or 0) + 1
			return true
		end
		return false
	end
	while boss.Parent and (boss:GetAttribute("Health") or 1) > 0 and hum.Health > 0 and gen == generation do
		Run.Heartbeat:Wait()
		local now = os.clock()
		local bossRoot = boss:FindFirstChild("HumanoidRootPart")
		if not bossRoot then
			break
		end
		-- A quién se le pega: el jefe, o el ayudante que hay que romper primero.
		local foe = boss
		-- Sin nadie de daño (normal de a 2), mientras el jefe tiene un escudo que
		-- absorbe (Sol eterno del Faraón) los dos le pegan a él: si no se rompe,
		-- al vencer lo cura.
		local breakShield = boss:GetAttribute("ShieldHP") ~= nil and not hasDamage()
		if role == "Damage" then
			local tank = tankChar()
			local near = if tank and tank:FindFirstChild("HumanoidRootPart")
				then tank.HumanoidRootPart.Position
				else root.Position
			foe = priorityAdd(root.Position) or linkedAdd(root.Position) or courtAdd(near) or boss
		elseif role == "Healer" then
			foe = (not breakShield and (priorityAdd(root.Position) or linkedAdd(root.Position))) or boss
		elseif not hasDamage() and not breakShield and priorityAdd(root.Position) then
			-- Sin nadie de daño en el grupo (normal de a 2), el tank rompe las raíces
			-- de Krag y los sacerdotes del Faraón (si no, curan más de lo que pega).
			foe = priorityAdd(root.Position)
		elseif boss:GetAttribute("Shielded") then
			foe = nearestAdd(root.Position, boss) or boss
		end
		local foeRoot = foe:FindFirstChild("HumanoidRootPart") or bossRoot
		-- El sanador se ubica según el jefe (cerca del tank) aunque le pegue a otro.
		local bpos = if foe == boss or role == "Healer" then bossRoot.Position else foeRoot.Position
		-- Parado en un charco: sale tras el tiempo de reacción (el tank también, y el
		-- jefe lo sigue fuera del charco).
		if now >= dodge.until_ and inHazard(root.Position, 0.5) then
			poolSince = poolSince or now
			if now - poolSince > 0.5 then
				poolSince = nil
				local goal = escapePoint(root)
				if goal then
					dodge.goal = goal
					-- Envuelto en el capullo la velocidad es 0: sin tope quedaba quieto para siempre.
					local walk = ((goal - root.Position) * FLAT).Magnitude / math.max(hum.WalkSpeed, 8)
					dodge.until_ = now + math.min(walk + 0.3, 2.5)
				end
			end
		else
			poolSince = nil
		end
		-- Posición (mientras esquiva, va al lugar seguro).
		if now < dodge.until_ and dodge.goal then
			if now - lastMove > 0.15 then
				lastMove = now
				hum.AutoRotate = true
				hum:MoveTo(dodge.goal)
			end
		elseif now - lastMove > 0.15 then
			lastMove = now
			local want
			local flat = Vector3.new(1, 0, 1)
			if role == "Tank" then
				local d = ((root.Position - bpos) * flat)
				want = if d.Magnitude > 4.5 then bpos + d.Unit * 3.5 else nil
			else
				local tank = tankChar()
				local troot = tank and tank:FindFirstChild("HumanoidRootPart")
				if troot then
					local back = ((troot.Position - bpos) * flat)
					back = if back.Magnitude > 0.1 then back.Unit else Vector3.new(1, 0, 0)
					local side = Vector3.new(-back.Z, 0, back.X)
					if role == "Healer" then
						-- En diagonal detrás del tank, del otro lado que el daño: en
						-- fila, lo que el jefe le tira al sanador (Arpón al más
						-- lejano) choca con el tank.
						local dist = if plan[1] > 0 then plan[1] else (_G.HealerDistance or 22)
						want = bpos + (back * 0.6 - side * 0.8).Unit * dist
					else
						want = bpos + (side * 0.8 + back * 0.6).Unit * plan[1]
					end
				end
			end
			-- No se para en un charco: va al punto libre más cercano a su lugar (quedarse
			-- quieto lejos deja al tank fuera del alcance de las curas).
			if want then
				want = safeNear(want)
			end
			-- Girar con CFrame corta la caminata: solo se gira quieto.
			if want and ((want - root.Position) * flat).Magnitude > 1.5 then
				hum.AutoRotate = true
				hum:MoveTo(want)
			else
				hum.AutoRotate = false
				hum:MoveTo(root.Position)
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(bpos.X, root.Position.Y, bpos.Z))
			end
		end
		-- El jefe espera hasta que alguien lo ataca: empieza el tank.
		if role ~= "Tank" and not boss:GetAttribute("InCombat") then
			continue
		end
		if now < busy then
			continue
		end
		if pending then
			local id = pending
			pending = nil
			fire(id, pendingTarget)
			continue
		end
		if now >= gcd then
			local done = false
			local hp = hum.Health / hum.MaxHealth
			local kick = KICKS[class]
			if boss:GetAttribute("CastAttack") and kick and canUse(kick) then
				cast(kick, boss)
				log.Kick = (log.Kick or 0) + 1
				done = true
			elseif role == "Tank" then
				local lost = lastAim.who ~= nil and lastAim.who ~= player and now - lastAim.at < 3
				if lost and canUse("Taunt") then
					fire("Taunt", boss)
					lastAim.who = nil
					done = true
				elseif hp < 0.35 and ultimate() then
					done = true
				elseif hp < 0.5 and canUse("ShieldWall") then
					fire("ShieldWall", boss)
					done = true
				elseif hp < 0.5 and canUse("HolyShield") and spec == "Paladin.Protection" then
					fire("HolyShield", boss)
					done = true
				end
			elseif role == "Healer" then
				local list = allies()
				local min, hurt80, hurt50 = 1, 0, 0
				for _, a in list do
					min = math.min(min, a.f)
					hurt80 += if a.f < 0.8 then 1 else 0
					hurt50 += if a.f < 0.5 then 1 else 0
				end
				local order = {}
				if spec == "Priest.Light" then
					if hurt50 >= 2 or min < 0.25 then
						table.insert(order, "!ult")
					end
					if min < 0.55 then
						table.insert(order, "HolyWord")
					end
					if hurt80 >= 2 or min < 0.6 then
						table.insert(order, "CircleOfHealing")
					end
					if min < 0.75 then
						table.insert(order, "Heal")
					end
					if min < 0.92 then
						table.insert(order, "Renew")
					end
				elseif spec == "Paladin.Holy" then
					if hurt50 >= 2 or min < 0.25 then
						table.insert(order, "!ult")
					end
					if min < 0.3 then
						table.insert(order, "LayOnHands")
					end
					table.insert(order, "BeaconOfLight")
					if min < 0.6 then
						table.insert(order, "HolyLight")
					end
					if min < 0.8 then
						table.insert(order, "HealingLight")
					end
				end
				for _, id in order do
					if id == "!ult" then
						if ultimate() then
							done = true
							break
						end
					elseif canUse(id) then
						cast(id, foe)
						if id == "Renew" then
							effect[id] = now + 6
						elseif id == "BeaconOfLight" then
							effect[id] = now + 10
						end
						done = true
						break
					end
				end
			end
			if not done then
				-- Daño: el sanador solo si le sobra más del 60% de maná.
				local spare = role ~= "Healer"
					or attr("ResourceKind") ~= "Mana"
					or (attr("Resource") or 0) / (attr("MaxResource") or 1) > 0.6
				if spare then
					for _, id in plan[2] do
						if canUse(id) then
							cast(id, foe)
							if id == "BattleShout" then
								effect[id] = now + 8
							end
							break
						end
					end
				end
			end
		end
		if os.clock() >= busy and not pending and now >= nextSwing then
			Use:FireServer("BasicAttack", foe)
			swing = if now - nextSwing > basic.ComboReset then 1 else swing % #basic.Hits + 1
			local recovery = Gear.Hasted(basic.Hits[swing].Recovery, haste)
			nextSwing = (if now - nextSwing < 0.06 then nextSwing else now) + recovery
			log.Basic = (log.Basic or 0) + 1
		end
	end
	hum.AutoRotate = true
	hum:MoveTo(root.Position)
	local parts = {}
	for id, n in log do
		table.insert(parts, `{id} {n}`)
	end
	table.sort(parts)
	local dodged = if _G.PilotDodge
		then ` | zonas {dodgeLog.Seen}, no vistas {dodgeLog.Missed}, salió {dodgeLog.Moved} (dash {dodgeLog.Dashed})`
		else ""
	_G.PilotResult = `{spec}: {table.concat(parts, ", ")} | vida {math.floor(hum.Health)}{dodged}`
	print("[Piloto]", _G.PilotResult)
end

_G.Pilot = {
	Start = function()
		_G.PilotResult = nil
		generation += 1
		local gen = generation
		dodgeLog.Seen, dodgeLog.Missed, dodgeLog.Moved, dodgeLog.Dashed = 0, 0, 0, 0
		task.spawn(function()
			-- Si muere, vuelve a la pelea al reaparecer (mientras el jefe viva).
			repeat
				local ok, err = pcall(run, gen)
				if not ok then
					_G.PilotResult = "error: " .. tostring(err)
					warn("[Piloto]", err)
					return
				end
				-- Si _G.TrialStage acaba de cambiar al jefe por otro, tarda un momento
				-- (con 3 s, el tank a veces se rendía y el jefe quedaba sin tank).
				local boss, bossAlive
				for _ = 1, 50 do
					boss = workspace.Enemies:FindFirstChild(_G.PilotBoss or "TrialOgre")
					bossAlive = boss and (boss:GetAttribute("Health") or 0) > 0
					if bossAlive or gen ~= generation then
						break
					end
					task.wait(0.2)
				end
				if bossAlive then
					repeat
						task.wait(1)
						local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					until (hum and hum.Health > 0) or gen ~= generation
				end
			until not bossAlive or gen ~= generation
		end)
	end,
	Stop = function()
		generation += 1
	end,
	SelectClass = function(class)
		RS.Remotes.SelectClass:FireServer(if class == "Mage" then "Priest" else "Mage")
		task.wait(1)
		RS.Remotes.SelectClass:FireServer(class)
	end,
}
return "ok"
