-- Prueba de jefe de mazmorra (solo para desarrollo, fuera del juego), parte del
-- servidor. Se pega en execute_luau del servidor de Play, con
-- _G.TrialDungeon = { Id = "BlackrootDen", Level = 12 } antes (o
-- "ForgottenTomb" y 22). Guarda una copia de cada perfil en ServerStorage
-- (TrialBackup_<nombre>: copiarla afuera), pone el nivel, la rama de
-- _G.TrialRoles (en el orden de los nombres), equipo Raro de ese nivel y los
-- puntos de rama repartidos (activas a rango 2 y lo que sobre en las pasivas),
-- y arma la partida en difícil con los 3 (o en el modo de _G.TrialDungeon.Mode,
-- por ejemplo "Normal"). Ver README.md.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Loadout = require(RS.Shared.Loadout)
local Dungeons = require(RS.Shared.Data.Dungeons)
local MobData = require(RS.Shared.Data.Mobs)

local CONFIG = _G.TrialDungeon or { Id = "BlackrootDen", Level = 12 }
local LEVEL = CONFIG.Level
local ROLES = _G.TrialRoles or { "Warrior.Guardian", "Priest.Light", "Mage.Fire" }
local WEAPONS = {
	["Warrior.Guardian"] = { nil, "Shield" },
	["Paladin.Protection"] = { nil, "Shield" },
	["Paladin.Holy"] = { nil, "Shield" },
}
local ARMOR =
	{ Warrior = "Plate", Paladin = "Plate", Ranger = "Leather", Mage = "Cloth", Priest = "Cloth", Warlock = "Cloth" }

local function sorted(): { Player }
	local players = Players:GetPlayers()
	table.sort(players, function(a, b)
		return a.Name < b.Name
	end)
	return players
end

local group = {}
for i, player in sorted() do
	local spec = ROLES[i]
	if not spec then
		continue
	end
	table.insert(group, player)
	local class = string.split(spec, ".")[1]
	local backupName = "TrialBackup_" .. player.Name
	if not SS:FindFirstChild(backupName) then
		local v = Instance.new("StringValue")
		v.Name = backupName
		v.Value = Http:JSONEncode(SS.DevData:Invoke("Snapshot", player))
		v.Parent = SS
	end
	local data = SS.DevData:Invoke("Snapshot", player)
	data.Level = LEVEL
	data.XP = 0
	data.Class = class
	data.Specs[class] = spec
	local own = WEAPONS[spec] or {}
	local equipped = {}
	local function add(slot, weapon)
		local item = { Id = Http:GenerateGUID(false), Slot = slot, Rarity = "Rare", Level = LEVEL }
		if slot == "MainHand" or slot == "OffHand" then
			item.Class = class
			if weapon ~= "Shield" then
				item.Weapon = weapon
			end
		elseif slot ~= "Amulet" then
			item.Armor = ARMOR[class]
		end
		equipped[slot] = item
	end
	add("MainHand", own[1])
	if own[2] then
		add("OffHand", own[2])
	end
	for _, slot in { "Helmet", "Shoulders", "Chest", "Gloves", "Boots", "Amulet" } do
		add(slot)
	end
	data.Equipped = equipped
	-- Puntos de rama: primero las activas a rango 2, después las pasivas.
	local ranks = {}
	for _, kind in { "Active", "Passive" } do
		for _, entry in Loadout.Rankables(class, spec, LEVEL) do
			local cap = if kind == "Active" then 2 else entry.Max
			while
				entry.Kind == kind
				and (ranks[entry.Id] or entry.Min) < cap
				and Loadout.CanRaise(class, spec, LEVEL, ranks, entry.Id)
			do
				ranks[entry.Id] = (ranks[entry.Id] or entry.Min) + 1
			end
		end
	end
	data.Ranks[spec] = ranks
	SS.DevData:Invoke("Restore", player, data)
end

task.wait(2) -- que reaparezcan con el perfil nuevo
SS.Dungeon:Invoke("Start", group, CONFIG.Mode or "Hard", CONFIG.Id)

-- Salas de jefe de la mazmorra, en orden (1, 2 y 3 = su índice de sala).
local bossRooms = {}
for index, room in Dungeons.ById[CONFIG.Id].Rooms do
	if room.Boss then
		table.insert(bossRooms, { index = index, mob = room.Spawns[1].Mob })
	end
end
_G.TrialBossRooms = bossRooms

-- Pone al grupo a 22 studs del jefe, en la dirección más cercana a +Z sin nada
-- en el medio (rayos de 28 studs): los pilotos caminan en línea recta y detrás
-- de un pilar el tank no llega (en la sala de Gruñón quedaba trabado y sin pegar).
local function placeInSight(name: string)
	local b = workspace.Enemies[name].HumanoidRootPart.Position
	local params = RaycastParams.new()
	local ignore: { Instance } = { workspace.Enemies }
	for _, player in group do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.FilterType = Enum.RaycastFilterType.Exclude
	local best, bestScore = Vector3.new(0, 0, 1), math.huge
	for angle = 0, 345, 15 do
		local dir = Vector3.new(math.sin(math.rad(angle)), 0, math.cos(math.rad(angle)))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local clear = true
		for _, offset in { -5, 0, 5 } do
			if workspace:Raycast(b + Vector3.new(0, 1, 0) + side * offset, dir * 28, params) then
				clear = false
				break
			end
		end
		local score = math.min(angle, 360 - angle)
		if clear and score < bestScore then
			best, bestScore = dir, score
		end
	end
	local side = Vector3.new(-best.Z, 0, best.X)
	for i, player in group do
		player.Character:PivotTo(CFrame.lookAt(b + best * 22 + side * (i - 2) * 4, b))
	end
end

-- Vuelve a poner al jefe número `n` (1 a 3), lleva al grupo a la entrada de
-- su sala, llena vida y recurso y registra la vida y el maná más bajos. Con
-- `damage`, el daño de sus ataques se multiplica por él (con el atributo
-- BoostAmount; los charcos que deja no cambian), para buscar su HardDamage
-- sin reiniciar el Play: el número bueno es HardDamage × damage.
_G.TrialStage = function(n: number, damage: number?)
	local boss = bossRooms[n]
	_G.TrialBoss = boss.mob
	for _, conn in _G.TrialConns or {} do
		conn:Disconnect()
	end
	_G.TrialConns = {}
	_G.TrialStats = {}
	_G.TrialOn = false
	for _, player in group do
		if not player.Character or player.Character:FindFirstChildOfClass("Humanoid").Health <= 0 then
			player:LoadCharacter()
			task.wait(1)
		end
	end
	SS.Dungeon:Invoke("Respawn", group[1], boss.index)
	if damage then
		local model = workspace.Enemies:FindFirstChild(boss.mob)
		model:SetAttribute("BoostAmount", damage - 1)
		model:SetAttribute("BoostUntil", math.huge)
	end
	for i, player in group do
		SS.Dungeon:Invoke("Goto", player, boss.index)
		local char = player.Character
		char:PivotTo(char:GetPivot() + Vector3.new((i - 2) * 4, 0, 0))
		local hum = char:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth
		local mana = player:GetAttribute("ResourceKind") == "Mana"
		player:SetAttribute("Resource", if mana then player:GetAttribute("MaxResource") else 0)
		player:SetAttribute("UltimateCharge", 0)
		local s = { min = 1, minRes = math.huge, below50 = 0, deaths = 0 }
		_G.TrialStats[player.Name] = s
		-- Cada personaje (también el que reaparece) cuenta una sola muerte.
		local function watch(character: Model)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			local low, dead = false, false
			table.insert(
				_G.TrialConns,
				humanoid.HealthChanged:Connect(function(h)
					if not _G.TrialOn then
						return
					end
					local f = h / humanoid.MaxHealth
					s.min = math.min(s.min, math.max(f, 0))
					if h <= 0 and not dead then
						dead = true
						s.deaths += 1
					end
					if f < 0.5 and not low then
						low = true
						s.below50 += 1
					elseif f > 0.7 then
						low = false
					end
				end)
			)
		end
		watch(char)
		table.insert(_G.TrialConns, player.CharacterAdded:Connect(watch))
		table.insert(
			_G.TrialConns,
			player:GetAttributeChangedSignal("Resource"):Connect(function()
				if _G.TrialOn and mana then
					s.minRes = math.min(s.minRes, player:GetAttribute("Resource"))
				end
			end)
		)
	end
	placeInSight(boss.mob)
	return boss.mob
end

-- Espera a que muera el jefe, se reinicie (cayó el grupo) o pasen `limit`
-- segundos; en ese caso lo quita, para tener el resumen de lo peleado (los
-- jefes de la Tumba en difícil para 3 duran varios minutos). Devuelve el
-- estado de cada uno y el resumen del jefe.
-- Muestras cada 0,5 s de la pelea en curso (para _G.TrialTimeline).
local function sample(model: Model)
	local samples = {}
	_G.TrialSamples = samples
	task.spawn(function()
		local began = os.clock()
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		local last = root.Position
		while _G.TrialOn and model.Parent and root.Parent do
			task.wait(0.5)
			local s = {
				t = os.clock() - began,
				hp = (model:GetAttribute("Health") or 0) / (model:GetAttribute("MaxHealth") or 1),
				move = ((root.Position - last) * Vector3.new(1, 0, 1)).Magnitude,
				shield = model:GetAttribute("Shielded") == true or model:GetAttribute("ShieldHP") ~= nil,
				reduced = model:GetAttribute("DamageReduction") ~= nil,
				cast = model:GetAttribute("CastAttack") ~= nil,
				adds = 0,
				d = {},
			}
			last = root.Position
			-- Ayudantes: los enemigos vivos a menos de 70 studs del jefe.
			for _, other in workspace.Enemies:GetChildren() do
				local r = other:FindFirstChild("HumanoidRootPart") :: BasePart?
				if
					other ~= model
					and r
					and (other:GetAttribute("Health") or 0) > 0
					and (r.Position - root.Position).Magnitude < 70
				then
					s.adds += 1
				end
			end
			for _, p in group do
				local c = p.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				s.d[p.Name] = if h
						and h.Health > 0
						and r
					then ((r.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude
					else -1
			end
			table.insert(samples, s)
		end
	end)
end

-- En qué se fue el tiempo de la última pelea, por tramos de 10 s: vida del
-- jefe, y cuántas de las 20 muestras de cada tramo el jefe caminó, tuvo
-- escudo o inmunidad, recibió menos daño (vínculo), canalizó, el tank estuvo
-- a más de 8 studs, el daño a más de 16, y muertos y ayudantes vivos. Con
-- `from`, solo desde ese segundo (una respuesta larga del MCP se corta).
_G.TrialTimeline = function(from: number?): string
	local s = _G.TrialSamples or {}
	local lines = {}
	local i = 1
	while i <= #s do
		local a = s[i]
		local j = i
		local count = { move = 0, shield = 0, reduced = 0, cast = 0, tank = 0, dps = 0, dead = 0, adds = 0 }
		while j <= #s and s[j].t < a.t + 10 do
			local x = s[j]
			local tank, dps = x.d[group[1].Name] or -1, x.d[group[3] and group[3].Name or ""] or -1
			count.move += if x.move > 0.75 then 1 else 0
			count.shield += if x.shield then 1 else 0
			count.reduced += if x.reduced then 1 else 0
			count.cast += if x.cast then 1 else 0
			count.tank += if tank > 8 then 1 else 0
			count.dps += if dps > 16 then 1 else 0
			for _, v in x.d do
				count.dead += if v < 0 then 1 else 0
			end
			count.adds = math.max(count.adds, x.adds)
			j += 1
		end
		local b = s[j - 1]
		if a.t < (from or 0) then
			i = j
			continue
		end
		table.insert(
			lines,
			string.format(
				"%3d s vida %3.0f→%3.0f%% · camina %d · escudo %d · vínculo %d · canaliza %d · tank lejos %d · daño lejos %d · muertos %d · ayudantes %d",
				a.t,
				a.hp * 100,
				b.hp * 100,
				count.move,
				count.shield,
				count.reduced,
				count.cast,
				count.tank,
				count.dps,
				count.dead,
				count.adds
			)
		)
		i = j
	end
	return table.concat(lines, "\n")
end

_G.TrialFight = function(limit: number?)
	local model = workspace.Enemies:FindFirstChild(_G.TrialBoss)
	local before = SS.BossTrial:Invoke("Report")
	_G.TrialOn = true
	sample(model)
	local began = os.clock()
	while os.clock() - began < (limit or 300) do
		task.wait(1)
		if not model.Parent or (model:GetAttribute("Health") or 1) <= 0 then
			break
		end
		if SS.BossTrial:Invoke("Report") ~= before then
			break
		end
	end
	_G.TrialOn = false
	if model.Parent and (model:GetAttribute("Health") or 0) > 0 and SS.BossTrial:Invoke("Report") == before then
		SS.BossTrial:Invoke("Restore") -- quita a los jefes y cierra su resumen
	end
	task.wait(1.5)
	local lines = { string.format("%s en %.0f s", _G.TrialBoss, os.clock() - began) }
	for _, p in group do
		local s = _G.TrialStats[p.Name]
		table.insert(
			lines,
			string.format(
				"%s %s vida mínima %.0f%% · bajo 50%% %d veces · muertes %d · maná mínimo %s",
				p.Name,
				p:GetAttribute("Spec") or "?",
				s.min * 100,
				s.below50,
				s.deaths,
				tostring(s.minRes)
			)
		)
	end
	return table.concat(lines, "\n") .. "\n" .. SS.BossTrial:Invoke("Report")
end

-- Para el MCP (una llamada no puede esperar toda la pelea): arranca la pelea
-- del jefe `n` en segundo plano; el resultado queda en _G.TrialOut.
_G.TrialStart = function(n: number, limit: number?, damage: number?)
	_G.TrialOut = nil
	local boss = _G.TrialStage(n, damage)
	task.spawn(function()
		_G.TrialOut = _G.TrialFight(limit)
	end)
	return boss
end

-- Partida nueva para volver a pelear: quita a los jefes de la vieja, levanta a
-- los muertos y arma otra (al morir el final, la partida se cierra). Después,
-- `_G.Pilot.Start()` en cada cliente y `_G.TrialStart(n)`.
_G.TrialReset = function()
	-- Los jefes y los ayudantes que curan (sacerdotes y ankh del Faraón): si
	-- quedaban de la partida vieja, el piloto iba a pegarles a ellos.
	local names = {}
	for _, room in bossRooms do
		names[room.mob] = true
		for _, phase in MobData.Mobs[room.mob].Phases or {} do
			if phase.Healers then
				names[phase.Healers.Mob] = true
			end
		end
	end
	for _, model in workspace.Enemies:GetChildren() do
		if names[model.Name] then
			model:Destroy()
		end
	end
	for _, player in group do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			player:LoadCharacter()
		end
	end
	task.wait(1)
	SS.Dungeon:Invoke("Start", group, CONFIG.Mode or "Hard", CONFIG.Id)
	task.wait(2)
end

-- Golpes grandes de la pelea (cada bajada de 10% o más de la vida de un
-- jugador), con el segundo, quién, cuánto, la vida del jefe y la distancia al
-- jefe: dice qué fase castiga a quién. Llamarlo justo después de
-- _G.TrialStart(n); el registro queda en _G.TrialHitLog.
_G.TrialHits = function(bossName: string)
	local log = {}
	_G.TrialHitLog = log
	for _, conn in _G.TrialHitConns or {} do
		conn:Disconnect()
	end
	_G.TrialHitConns = {}
	local began = os.clock()
	local function watch(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		local last = humanoid.Health
		table.insert(
			_G.TrialHitConns,
			humanoid.HealthChanged:Connect(function(health)
				local drop = (last - health) / humanoid.MaxHealth
				last = health
				if drop < 0.1 then
					return
				end
				local boss = workspace.Enemies:FindFirstChild(bossName)
				local fraction = if boss
					then (boss:GetAttribute("Health") or 0) / (boss:GetAttribute("MaxHealth") or 1)
					else -1
				local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local bossRoot = boss and boss:FindFirstChild("HumanoidRootPart") :: BasePart?
				local distance = if root and bossRoot
					then ((root.Position - bossRoot.Position) * Vector3.new(1, 0, 1)).Magnitude
					else -1
				table.insert(
					log,
					string.format(
						"%3.0fs %s -%2.0f%% →%2.0f%% jefe %2.0f%% a %2.0f",
						os.clock() - began,
						player.Name,
						drop * 100,
						health / humanoid.MaxHealth * 100,
						fraction * 100,
						distance
					)
				)
			end)
		)
	end
	for _, player in group do
		if player.Character then
			watch(player, player.Character)
		end
		table.insert(
			_G.TrialHitConns,
			player.CharacterAdded:Connect(function(character)
				watch(player, character)
			end)
		)
	end
end

return "listo"
