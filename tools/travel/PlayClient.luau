-- Recorrido de una banda con un personaje nuevo, parte del cliente: hace el
-- tutorial (barco, ciudad y la primera misión), y después acepta, cumple y
-- entrega los encargos y las historias de cada subárea en orden (matar,
-- juntar, altares, escoltas, élites y jefes de zona), va a los eventos de zona
-- cuando salen, suma la mazmorra (sin jugarla: su tiempo objetivo y su XP) y,
-- si no queda nada, mata mobs comunes. Se pone el equipo que le cae si es
-- mejor. Anota el tiempo, la XP y los niveles de cada tramo. Ver
-- tools/travel/README.md.
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local Mobs = require(RS.Shared.Data.Mobs).Mobs
local Npcs = require(RS.Shared.Data.Npcs)
local Progression = require(RS.Shared.Data.Progression)
local Quests = require(RS.Shared.Data.Quests)
local Tutorial = require(RS.Shared.Data.Tutorial)
local World = require(RS.Shared.Data.World)
local Gear = require(RS.Shared.Data.Gear)
local Items = require(RS.Shared.Data.Items)
local Dungeons = require(RS.Shared.Data.Dungeons)
local ZoneEvents = require(RS.Shared.Data.ZoneEvents)
local Fighter = require(script.Parent.Fighter)
local Remotes = RS.Remotes
local DevPlay = RS:WaitForChild("DevPlay")

local alive, flatDistance = Fighter.Alive, Fighter.FlatDistance

-- Cada banda: sus subáreas en el orden en que se juegan, su mazmorra y los
-- minutos de una partida en normal (de su ficha) más la espera del grupo, y el
-- nivel en que termina.
local BANDS = {
	Shadowwood = {
		Order = { "MillClearing", "DeepForest", "TempleRuins" },
		Dungeon = "BlackrootDen",
		DungeonMinutes = 15 + 3,
		Top = 10,
	},
	RedSands = {
		Order = { "SaltOasis", "DuneSea", "BuriedCity" },
		Dungeon = "ForgottenTomb",
		DungeonMinutes = 14 + 3,
		Top = 20,
	},
}
local ZONE = "Shadowwood"
local ORDER = BANDS.Shadowwood.Order
-- Se descansa al terminar una pelea con menos de esta vida, hasta `REST_TO`.
local REST_BELOW, REST_TO = 0.5, 0.95
-- A esta distancia se pelea con el mob que nos pega antes de seguir (los tiradores disparan de lejos).
local AGGRO = 35

local out = { Log = {}, Segments = {}, Now = "", Done = false }
local function publish()
	player:SetAttribute("PlayOut", Http:JSONEncode(out))
end

local function attr(name)
	return player:GetAttribute(name)
end

local function parts()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, root
end

local function level(): number
	return attr("Level") or 1
end

-- XP total ganada desde el nivel 1.
local function totalXp(): number
	local total = attr("XP") or 0
	for n = 1, level() - 1 do
		total += Progression.XpToNext(n)
	end
	return total
end

-- Reloj del recorrido: el real más el de la mazmorra, que no se juega.
local began = os.clock()
local virtual = 0
local function now(): number
	return os.clock() - began + virtual
end

local function log(text: string)
	local line = string.format("%5.0f s nivel %d: %s", now(), level(), text)
	table.insert(out.Log, line)
	print("[Banda]", line)
	publish()
end

-- Tramos: tiempo, XP, niveles, muertes y mobs muertos de cada uno.
local segment
local function enter(name: string)
	if segment and segment.Name == name then
		return
	end
	if segment then
		segment.Seconds = math.round(now() - segment.Start)
		segment.Xp = totalXp() - segment.XpStart
		segment.LevelTo = level()
		segment.Start = nil
		segment.XpStart = nil
		table.insert(out.Segments, segment)
	end
	segment = {
		Name = name,
		Start = now(),
		XpStart = totalXp(),
		LevelFrom = level(),
		Kills = 0,
		Deaths = 0,
		QuestXp = 0,
		Quests = 0,
		Stuck = 0,
	}
	out.Now = name
	log(`entra a {name}`)
end

-- Encargos del jugador (QuestSync).
local questState: Quests.State = Quests.NewState()
local questsSynced = false
Remotes.QuestSync.OnClientEvent:Connect(function(state)
	questState = state
	questsSynced = true
end)

-- Equipo: se pone lo que le cae si es mejor (nivel × rareza).
local function score(item): number
	return item.Level * (Gear.RarityMultiplier[item.Rarity] or 1)
end
local inventory, equipped = {}, {}
local function equipBetter()
	local class = attr("Class")
	for _, item in inventory do
		if
			item.Slot ~= "OffHand"
			and Items.FitsClass(item, class)
			and item.Level <= level()
			and score(item) > (if equipped[item.Slot] then score(equipped[item.Slot]) else 0)
		then
			Remotes.EquipItem:FireServer(item.Id)
			log(`se pone {item.Rarity} {item.Slot} de nivel {item.Level}`)
			equipped[item.Slot] = item
		end
	end
end
Remotes.InventorySync.OnClientEvent:Connect(function(newInventory, newEquipped)
	inventory, equipped = newInventory, newEquipped
	task.defer(equipBetter)
end)
player:GetAttributeChangedSignal("Level"):Connect(function()
	log("sube de nivel")
	task.defer(equipBetter)
end)

local fighter

local function mobsWhere(filter: (Model, any) -> boolean): { Model }
	local list = {}
	for _, mob in workspace.Enemies:GetChildren() do
		local def = Mobs[mob:GetAttribute("MobId") or ""]
		if alive(mob) and filter(mob, def) then
			table.insert(list, mob)
		end
	end
	return list
end

local function nearest(list: { Model }, from: Vector3, skip: { [Model]: number }?): Model?
	local best, bestDistance = nil, math.huge
	for _, mob in list do
		if not (skip and (skip[mob] or 0) > os.clock()) then
			local d = flatDistance(mob:GetPivot().Position, from)
			if d < bestDistance then
				best, bestDistance = mob, d
			end
		end
	end
	return best
end

local function subareaOf(point: Vector3): string?
	local here = World.SubareaAt(point)
	return here and here.Id
end

-- El mob que nos está pegando (o el más cercano en combate).
local function aggressor(): Model?
	local _, root = parts()
	if not root then
		return nil
	end
	local list = mobsWhere(function(mob)
		return mob:GetAttribute("InCombat") == true and flatDistance(mob:GetPivot().Position, root.Position) < AGGRO
	end)
	return nearest(list, root.Position)
end

local function eventState(): string?
	local folder = RS:FindFirstChild("ZoneEvents")
	for _, status in if folder then folder:GetChildren() else {} do
		if status:GetAttribute("Zone") == ZONE and status:GetAttribute("State") then
			return status:GetAttribute("State")
		end
	end
	return nil
end

-- Mobs a los que no se pudo llegar: se dejan de lado un rato (hasta esa hora).
local skip: { [Model]: number } = {}

-- Pelea con `target` y descansa si quedó con poca vida.
local function fight(target: Model)
	local humanoid = parts()
	if not humanoid then
		return
	end
	fighter.Fight(target, 120)
	if not alive(target) then
		segment.Kills += 1
	end
	humanoid = parts()
	if humanoid and humanoid.Health > 0 and humanoid.Health / humanoid.MaxHealth < REST_BELOW then
		-- Hasta 60 s: junto a un barrio de la Ciudad Enterrada las momias
		-- reaparecen y lo atacan antes de llegar, y no salía nunca.
		local restEnd = os.clock() + 60
		while humanoid.Health > 0 and humanoid.Health / humanoid.MaxHealth < REST_TO and os.clock() < restEnd do
			local mob = aggressor()
			if mob then
				fighter.Fight(mob, 120)
			end
			task.wait(0.25)
		end
	end
end

local inEvent = false
-- Corta una caminata si nos pegan o si sale un evento.
local function interrupt()
	if aggressor() then
		return "Aggro"
	end
	if not inEvent and eventState() then
		return "Event"
	end
	return nil
end

-- Camina hasta el punto; pelea con lo que lo ataque en el camino.
local function go(point: Vector3, distance: number): string
	for _ = 1, 20 do
		local result = Fighter.WalkTo(point, distance, interrupt, 90)
		if result == "Aggro" then
			local mob = aggressor()
			if mob then
				fight(mob)
			end
		elseif result == "Stuck" then
			segment.Stuck += 90
			log(`trabado yendo a {math.round(point.X)}, {math.round(point.Z)}`)
			return result
		else
			return result
		end
	end
	return "Stuck"
end

-- Hasta el alcance de un mob: de lejos por el camino de PathfindingService y
-- de cerca derecho, porque se mueve (rodeando lo que lo traba; si está más
-- arriba, por el camino que sube). Se rinde a los 25 s de llegar cerca (no
-- cuenta lo trabado): los 25 s no alcanzan para cruzar la zona hasta un jefe.
local function chase(mob: Model): boolean
	local _, start = parts()
	if start and flatDistance(mob:GetPivot().Position, start.Position) > 80 then
		if go(mob:GetPivot().Position, 50) ~= "Arrived" then
			return false
		end
	end
	local chaseStart = os.clock()
	local climbs = 0
	local around = {}
	while alive(mob) and os.clock() - chaseStart < 25 do
		local humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			Fighter.Steer(nil)
			return false
		end
		local at = mob:GetPivot().Position
		local d = flatDistance(at, root.Position) - (mob:GetAttribute("HitRadius") or 2)
		if d <= 5 then
			Fighter.Steer(nil)
			return true
		end
		local other = aggressor()
		if other and other ~= mob then
			Fighter.Steer(nil)
			fight(other)
		elseif at.Y - root.Position.Y > 4 and climbs < 2 then
			climbs += 1
			-- Arriba de un rellano: derecho se queda contra la ladera; WalkTo sube
			-- por el camino. Los 25 s cuentan desde que llega arriba.
			Fighter.WalkTo(at, 5, interrupt, 60)
			chaseStart = os.clock()
		elseif d > 50 then
			Fighter.WalkTo(at, 40, interrupt, 15)
		else
			Fighter.SteerAround(at, around)
			task.wait(0.1)
		end
	end
	Fighter.Steer(nil)
	if alive(mob) then
		segment.Stuck += os.clock() - chaseStart
	end
	return false
end

local function placeOf(def: Quests.QuestDef, npcId: string?): Vector3
	if def.Kind == "Task" then
		return World.Subareas[def.Subarea].Board
	end
	return Npcs.ById[npcId :: string].Position
end

local function questAction(action: string, def: Quests.QuestDef): boolean
	local place = placeOf(def, if action == "Accept" then def.Giver else def.TurnIn)
	if go(place, 8) ~= "Arrived" then
		return false
	end
	local before = totalXp()
	local ok = Remotes.QuestAction:InvokeServer(action, def.Id)
	task.wait(0.5)
	if ok and action == "TurnIn" then
		segment.QuestXp += totalXp() - before
		segment.Quests += 1
	end
	log(`{if action == "Accept" then "acepta" else "entrega"} {def.Id}{if ok then "" else " (no pudo)"}`)
	return ok
end

local function findPrompt(questId: string, point: number?): ProximityPrompt?
	local folder = workspace:FindFirstChild("QuestObjects")
	for _, item in if folder then folder:GetDescendants() else {} do
		if
			item:IsA("ProximityPrompt")
			and item:GetAttribute("Quest") == questId
			and (point == nil or item:GetAttribute("Point") == point)
		then
			return item
		end
	end
	return nil
end

-- Mantiene `prompt` apretado `seconds` con la cámara mirándolo: un
-- ProximityPrompt fuera de la pantalla no se muestra ni se activa (al llegar
-- a un obelisco la cámara quedaba de espaldas).
local function hold(prompt: ProximityPrompt, seconds: number)
	local camera = workspace.CurrentCamera
	local _, root = parts()
	local parent = prompt.Parent
	local saved = camera.CameraType
	if root and parent and parent:IsA("BasePart") then
		camera.CameraType = Enum.CameraType.Scriptable
		local back = ((root.Position - parent.Position) * Vector3.new(1, 0, 1)).Unit * 10
		camera.CFrame = CFrame.lookAt(root.Position + back + Vector3.new(0, 6, 0), parent.Position)
		task.wait(0.3)
	end
	prompt:InputHoldBegin()
	task.wait(seconds)
	prompt:InputHoldEnd()
	camera.CameraType = saved
end

local function altar(def: Quests.QuestDef, objective: Quests.ObjectiveDef, index: number)
	local point = (objective.Points :: { Vector3 })[index]
	-- Dentro del alcance del ProximityPrompt (10 studs): los altares grandes
	-- empujan al personaje y a 4 studs no se llegaba nunca.
	if go(point, 7) ~= "Arrived" then
		return
	end
	local prompt = findPrompt(def.Id, index)
	if not prompt then
		log(`sin el punto {index} de {def.Id}`)
		task.wait(1)
		return
	end
	hold(prompt, (objective.Channel or 0) + 0.3)
	task.wait(0.5)
end

local function escort(def: Quests.QuestDef, objective: Quests.ObjectiveDef)
	local route = objective.Route :: { Vector3 }
	if go(route[1], 5) ~= "Arrived" then
		return
	end
	local prompt = findPrompt(def.Id, nil)
	if not prompt then
		return
	end
	hold(prompt, 0.2)
	local name = `Cart_{player.UserId}`
	local folder = workspace:WaitForChild("QuestObjects")
	local cart = folder:WaitForChild(name, 3)
	if not cart then
		log(`no salió la carreta de {def.Id}`)
		return
	end
	log(`escolta {def.Id}`)
	local steer = {}
	while cart.Parent do
		local humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			Fighter.Steer(nil)
			return
		end
		local at = cart:GetPivot().Position
		local ambush = nearest(
			mobsWhere(function(mob)
				return flatDistance(mob:GetPivot().Position, at) < 40
			end),
			root.Position
		)
		if ambush then
			fight(ambush)
		elseif flatDistance(at, root.Position) > 8 then
			-- Rodeando: derecho se trababa contra un árbol junto al camino.
			Fighter.SteerAround(at, steer)
		else
			Fighter.Steer(nil)
		end
		task.wait(0.1)
	end
	Fighter.Steer(nil)
end

-- Evento de zona: ir a lo que defiende y matar lo del evento hasta que termine.
local events = 0
local function joinEvent()
	events += 1
	local previous = segment.Name
	inEvent = true
	enter(`Evento {events}`)
	-- Lo que defiende el evento (el molino, el pozo de la caravana).
	local mill
	for _, def in ZoneEvents.List do
		if def.Zone == ZONE then
			mill = def.Target
		end
	end
	while eventState() do
		task.wait()
		local humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			-- Reaparece en la fogata: vuelve al molino.
			segment.Deaths += 1
			player.CharacterAdded:Wait()
			task.wait(2)
		elseif flatDistance(mill, root.Position) > 70 then
			go(mill, 30)
		else
			local target = nearest(
				mobsWhere(function(mob)
					return mob:GetAttribute("Event") ~= nil and flatDistance(mob:GetPivot().Position, mill) < 120
				end),
				root.Position
			) or aggressor()
			if target and chase(target) then
				fight(target)
			else
				task.wait(0.5)
			end
		end
	end
	task.wait(2)
	inEvent = false
	enter(previous)
end

-- Tutorial: barco, ciudad y portal (la primera misión la sigue el recorrido).
local function tutorial()
	enter("Tutorial")
	while true do
		local step = attr("TutorialStep")
		local humanoid, root = parts()
		if not step or Tutorial.InClearing[step] or step == "Done" then
			return
		end
		if not humanoid or not root or humanoid.Health <= 0 then
			task.wait(0.5)
		elseif step == "Class" then
			Remotes.SelectClass:FireServer("Warrior")
			task.wait(0.5)
			Remotes.TutorialAction:FireServer("ChooseClass")
			task.wait(1)
		elseif step == "Move" then
			Fighter.Steer(root.Position + root.CFrame.LookVector * 20)
			task.wait(2.5)
			Fighter.Steer(nil)
		elseif Tutorial.OnShip[step] then
			if step == "Dodge" then
				Remotes.Dodge:FireServer()
				task.wait(0.6)
			end
			local target = nearest(
				mobsWhere(function(mob)
					return flatDistance(mob:GetPivot().Position, root.Position) < 80
				end),
				root.Position
			)
			if target then
				fighter.Fight(target, if step == "Attack" then 60 else 2)
			else
				task.wait(0.3)
			end
		elseif step == "Travel" then
			local portal = World.CityDef.Portals[1]
			Fighter.WalkTo(portal.Position, 1, function()
				return if attr("Zone") == ZONE then "In" else nil
			end, 30)
			task.wait(1)
		elseif attr("Zone") ~= Tutorial.Zone then
			local stop = Tutorial.StopOf[step]
			if stop then
				-- Por el camino de Mara (muelle y escalinata), desde su punto más
				-- cercano: derecho al herrero se cae del muelle al mar.
				local from, best = 1, math.huge
				for i, point in stop.Path do
					local distance = flatDistance(point, root.Position)
					if distance < best then
						from, best = i, distance
					end
				end
				for i = from, #stop.Path do
					Fighter.WalkTo(stop.Path[i], 3, nil, 20)
				end
				Fighter.WalkTo(stop.Position, Tutorial.ArriveRadius - 4, nil, 60)
			end
			task.wait(0.3)
		else
			task.wait(0.3)
		end
	end
end

-- Lo próximo que hay para hacer, sin contar eventos ni peleas encima.
type Job = { Kind: string, Def: Quests.QuestDef?, Objective: any?, Index: number?, Mob: Model?, Place: Vector3 }

local current = 1
local function rank(subarea: string?): number
	return subarea and table.find(ORDER, subarea) or 99
end

local function jobs(root: BasePart): ({ Job }, { Job }, boolean)
	local work, talk = {}, {}
	local waiting = false
	for _, def in Quests.List do
		local status = Quests.StatusOf(def, questState, level())
		if status == "Ready" then
			table.insert(talk, { Kind = "TurnIn", Def = def, Place = placeOf(def, def.TurnIn) })
		elseif status == "Available" then
			local place = placeOf(def, def.Giver)
			if rank(subareaOf(place)) <= current then
				table.insert(talk, { Kind = "Accept", Def = def, Place = place })
			end
		elseif status == "Active" then
			local objective, progress = Quests.Current(def, questState)
			if objective and progress then
				if objective.Kind == "Kill" or objective.Kind == "Collect" then
					local target = nearest(
						mobsWhere(function(mob)
							return mob:GetAttribute("MobId") == objective.Mob
								and mob:GetAttribute("Event") == nil
								and (
									objective.Subarea == nil
									or subareaOf(mob:GetPivot().Position) == objective.Subarea
								)
						end),
						root.Position,
						skip
					)
					if target then
						table.insert(work, { Kind = "Mob", Mob = target, Place = target:GetPivot().Position })
					else
						waiting = true
					end
				elseif objective.Kind == "Altar" then
					for index, point in objective.Points do
						if not (progress.Marks and progress.Marks[tostring(index)]) then
							table.insert(
								work,
								{ Kind = "Altar", Def = def, Objective = objective, Index = index, Place = point }
							)
						end
					end
				elseif objective.Kind == "Escort" then
					table.insert(
						work,
						{ Kind = "Escort", Def = def, Objective = objective, Place = objective.Route[1] }
					)
				end
			end
		end
	end
	return work, talk, waiting
end

local function closest(list: { Job }, from: Vector3): (Job?, number)
	local best, bestDistance = nil, math.huge
	for _, job in list do
		local d = flatDistance(job.Place, from)
		if d < bestDistance then
			best, bestDistance = job, d
		end
	end
	return best, bestDistance
end

local function doJob(job: Job)
	out.Doing = string.format(
		"%.0f s %s %s %s a %.0f, %.0f",
		now(),
		job.Kind,
		if job.Def then job.Def.Id else "",
		if job.Mob then tostring(job.Mob:GetAttribute("MobId")) else tostring(job.Index or ""),
		job.Place.X,
		job.Place.Z
	)
	publish()
	if job.Kind == "TurnIn" or job.Kind == "Accept" then
		questAction(job.Kind, job.Def :: Quests.QuestDef)
	elseif job.Kind == "Mob" then
		local mob = job.Mob :: Model
		if chase(mob) then
			fight(mob)
		elseif alive(mob) then
			skip[mob] = os.clock() + 60
		end
	elseif job.Kind == "Altar" then
		altar(job.Def :: Quests.QuestDef, job.Objective, job.Index :: number)
	elseif job.Kind == "Escort" then
		escort(job.Def :: Quests.QuestDef, job.Objective)
	end
end

-- Un mob común (no gris) de la subárea, para cuando no queda otra cosa.
local function grind(subarea: string, root: BasePart)
	local target = nearest(
		mobsWhere(function(mob, def)
			return def ~= nil
				and not def.Boss
				and def.Template ~= "Elite"
				and mob:GetAttribute("Event") == nil
				and Progression.Difficulty(mob:GetAttribute("Level") or 1, level()) ~= "Gray"
				and subareaOf(mob:GetPivot().Position) == subarea
		end),
		root.Position,
		skip
	)
	if target then
		doJob({ Kind = "Mob", Mob = target, Place = target:GetPivot().Position })
	else
		go(World.Subareas[subarea].Campfire, 10)
		task.wait(1)
	end
end

local Play = {}

-- `resume`: sigue con el personaje como está (sin perfil nuevo ni tutorial).
-- `zone`: la banda que se juega (el Bosque si no se dice).
function Play.Run(limitMinutes: number, eventMinutes: { number }, resume: boolean?, zone: string?)
	local class = "Warrior"
	ZONE = zone or "Shadowwood"
	local band = BANDS[ZONE]
	ORDER = band.Order
	local dungeon = Dungeons.ById[band.Dungeon]
	local portal
	for _, def in World.CityDef.Portals do
		if def.Zone == ZONE then
			portal = def
		end
	end
	fighter = Fighter.new(Fighter.Plans[class])
	began = os.clock()
	if not resume then
		DevPlay:InvokeServer("Fresh")
	end
	task.wait(3)
	Remotes.RequestQuests:FireServer()
	Remotes.RequestInventory:FireServer()
	while not questsSynced do
		task.wait(0.2)
	end
	if resume then
		if attr("Zone") ~= ZONE then
			-- Aparece en la ciudad (o en otra zona: vuelve con H): cruza el portal.
			if attr("Zone") ~= World.City then
				Remotes.ReturnToCity:FireServer(true)
				task.wait(World.ReturnChannel + 3)
			end
			Fighter.WalkTo(portal.Position, 1, function()
				return if attr("Zone") == ZONE then "In" else nil
			end, 60)
			task.wait(2)
		end
		for index, id in ORDER do
			if level() >= World.Subareas[id].MinLevel - 1 then
				current = index
			end
		end
		enter(ORDER[current])
	else
		tutorial()
		enter("Primera misión")
	end
	local dungeonDone = false
	local nextEvent = 1
	local deaths = 0
	while level() < band.Top and now() < limitMinutes * 60 do
		task.wait()
		local humanoid, root = parts()
		if not humanoid or not root or humanoid.Health <= 0 then
			deaths += 1
			segment.Deaths += 1
			log("muere")
			Fighter.Steer(nil)
			player.CharacterAdded:Wait()
			task.wait(2)
			continue
		end
		if segment.Name == "Primera misión" and (attr("TutorialStep") or "Done") == "Done" then
			enter(ORDER[current])
		end
		if eventMinutes[nextEvent] and now() >= eventMinutes[nextEvent] * 60 then
			nextEvent += 1
			DevPlay:InvokeServer("Event")
			log("pide un evento")
		end
		if eventState() then
			joinEvent()
			continue
		end
		local mob = aggressor()
		if mob then
			fight(mob)
			continue
		end
		local here = rank(subareaOf(root.Position))
		if here <= #ORDER and level() >= World.Subareas[ORDER[here]].MinLevel - 1 then
			current = math.max(current, here)
		end
		if segment.Name ~= "Primera misión" and not segment.Name:find("Evento") then
			enter(ORDER[current])
		end
		local work, talk, waiting = jobs(root)
		local talkJob, talkDistance = closest(talk, root.Position)
		local workJob = closest(work, root.Position)
		-- selene: allow(if_same_then_else)
		if talkJob and (talkDistance < 60 or not workJob) then
			doJob(talkJob)
		elseif workJob then
			doJob(workJob)
		elseif waiting then
			-- Lo que pide un encargo todavía no reapareció: mobs de la subárea.
			grind(ORDER[current], root)
		elseif not dungeonDone and questState.Done[dungeon.Requires] and level() >= dungeon.MinLevel.Normal then
			dungeonDone = true
			local previous = segment.Name
			enter("Mazmorra")
			local reward = DevPlay:InvokeServer("Dungeon", band.Dungeon)
			virtual += band.DungeonMinutes * 60
			task.wait(1)
			log(`mazmorra: {reward.Mobs} XP de mobs y {reward.Chest} del cofre (con la primera victoria)`)
			enter(previous)
		elseif current < #ORDER and level() >= World.Subareas[ORDER[current + 1]].MinLevel - 1 then
			current += 1
			go(World.Subareas[ORDER[current]].Campfire, 10)
		else
			grind(ORDER[current], root)
		end
	end
	enter("Fin")
	out.Deaths = deaths
	out.Total = math.round(now())
	out.Done = true
	log("FIN")
end

return Play
