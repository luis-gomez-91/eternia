-- Prueba de jefe (solo para desarrollo, fuera del juego): piloto de un cliente
-- según su rama (tank, sanador o daño) contra el Ogro de la Prueba (o el jefe
-- de _G.PilotBoss, el Id del mob). Se pega en
-- execute_luau de cada cliente; _G.Pilot.Start() espera al jefe y pelea hasta
-- que muere, y deja en _G.PilotResult los usos de cada activa. No esquiva:
-- el tank se pega al ogro, el sanador se queda a _G.HealerDistance (22) detrás
-- del tank y el daño, al costado. Sí corta las canalizaciones del jefe con la
-- activa que interrumpe de su clase. Ver tools/boss-trial/README.md.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Abilities = require(RS.Shared.Data.Abilities)
local Gear = require(RS.Shared.Data.Gear)
local Loadout = require(RS.Shared.Loadout)
local Use = RS.Remotes.UseAbility
local Start = RS.Remotes.StartCast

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
RS.Remotes.MobCue.OnClientEvent:Connect(function(model, event, data)
	if event ~= "Warn" or not model or model.Name ~= (_G.PilotBoss or "TrialOgre") then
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

local function run()
	local spec = attr("Spec")
	local class = string.split(spec, ".")[1]
	local role = if TANKS[spec] then "Tank" elseif HEALERS[spec] then "Healer" else "Damage"
	local plan = DPS[spec]
	local log = {}
	_G.PilotLog = log
	local boss
	repeat
		task.wait(0.2)
		boss = workspace.Enemies:FindFirstChild(_G.PilotBoss or "TrialOgre")
	until boss and (boss:GetAttribute("Health") or 1) > 0
	if role ~= "Tank" then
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
	while boss.Parent and (boss:GetAttribute("Health") or 1) > 0 and hum.Health > 0 do
		Run.Heartbeat:Wait()
		local now = os.clock()
		local bossRoot = boss:FindFirstChild("HumanoidRootPart")
		if not bossRoot then
			break
		end
		-- A quién se le pega: el jefe, o el ayudante que hay que romper primero.
		local foe = boss
		if role ~= "Tank" then
			foe = priorityAdd(root.Position) or boss
		elseif boss:GetAttribute("Shielded") then
			foe = nearestAdd(root.Position, boss) or boss
		end
		local foeRoot = foe:FindFirstChild("HumanoidRootPart") or bossRoot
		-- El sanador se ubica según el jefe (cerca del tank) aunque le pegue a otro.
		local bpos = if foe == boss or role == "Healer" then bossRoot.Position else foeRoot.Position
		-- Posición
		if now - lastMove > 0.15 then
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
					if role == "Healer" then
						local dist = if plan[1] > 0 then plan[1] else (_G.HealerDistance or 22)
						want = bpos + back * dist
					else
						local side = Vector3.new(-back.Z, 0, back.X)
						want = bpos + (side * 0.8 + back * 0.6).Unit * plan[1]
					end
				end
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
	_G.PilotResult = `{spec}: {table.concat(parts, ", ")} | vida {math.floor(hum.Health)}`
	print("[Piloto]", _G.PilotResult)
end

_G.Pilot = {
	Start = function()
		_G.PilotResult = nil
		task.spawn(function()
			-- Si muere, vuelve a la pelea al reaparecer (mientras el jefe viva).
			repeat
				local ok, err = pcall(run)
				if not ok then
					_G.PilotResult = "error: " .. tostring(err)
					warn("[Piloto]", err)
					return
				end
				local boss = workspace.Enemies:FindFirstChild(_G.PilotBoss or "TrialOgre")
				local bossAlive = boss and (boss:GetAttribute("Health") or 0) > 0
				if bossAlive then
					repeat
						task.wait(1)
						local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					until hum and hum.Health > 0
				end
			until not bossAlive
		end)
	end,
	SelectClass = function(class)
		RS.Remotes.SelectClass:FireServer(if class == "Mage" then "Priest" else "Mage")
		task.wait(1)
		RS.Remotes.SelectClass:FireServer(class)
	end,
}
return "ok"
