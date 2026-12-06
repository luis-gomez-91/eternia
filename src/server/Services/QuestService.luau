--!strict
-- Encargos e historia (reglas y datos en Data/Quests). Todo se valida aquí:
-- el cliente solo pide aceptar o entregar (QuestAction) y recibe el estado
-- completo (QuestSync) tras cada cambio.
--
--   * Aceptar y entregar: junto al NPC que lo da o lo recibe (historias) o
--     junto al tablón de su subárea (encargos). Entregar da la XP y el oro.
--   * Matar y recolectar: MobService avisa cada muerte que gana el jugador.
--   * Altares: puntos con un ProximityPrompt de mantener (Points del objetivo);
--     cuentan solo si el jugador no recibió daño mientras canalizaba.
--   * Escolta: la carreta de inicio tiene un ProximityPrompt; al usarlo sale
--     una carreta propia del jugador que avanza por la ruta mientras él esté
--     cerca y no queden mobs de la emboscada. Se corta si se aleja demasiado,
--     muere o se va; se vuelve a empezar desde la carreta de inicio.
-- Avisos que no salen del estado (escolta cortada) van por QuestNotice.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local World = require(ReplicatedStorage.Shared.Data.World)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local MobService = require(script.Parent.MobService)

local FLAT = Vector3.new(1, 0, 1)
local FLOOR_TOP = 0.1
local PROMPT_DISTANCE = 10
-- Margen sobre la distancia del prompt (latencia y el ancho del personaje).
local PROMPT_SLACK = 4
-- Las emboscadas salen a este costado de la ruta, un poco adelante.
local AMBUSH_SIDE = 14
local AMBUSH_AHEAD = 8

local LANTERN_OFF = Color3.fromRGB(90, 80, 70)
local CART_WOOD = Color3.fromRGB(140, 100, 60)

local QuestService = {}

local rng = Random.new()
local syncRemote: RemoteEvent
local noticeRemote: RemoteEvent
local folder: Folder

-- Cuándo empezó a mantener el prompt de un altar y cuándo recibió daño.
local holdStarted: { [Player]: number } = {}
local lastHurt: { [Player]: number } = {}

type Escort = {
	player: Player,
	questId: string,
	route: { Vector3 },
	ambushes: { [number]: { Mob: string, Level: number, Count: number } },
	cart: Model,
	position: Vector3,
	next: number, -- índice del punto de la ruta hacia el que va
	mobs: { Model },
}
local escorts: { [Player]: Escort } = {}

local function sync(player: Player)
	local data = DataService.Get(player)
	if data then
		syncRemote:FireClient(player, data.Quests)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function near(player: Player, point: Vector3, distance: number): boolean
	local root = rootOf(player)
	return root ~= nil and ((root.Position - point) * FLAT).Magnitude <= distance
end

-- Dónde se acepta o entrega: el NPC (historias) o el tablón de su subárea.
local function placeFor(def: Quests.QuestDef, npcId: string?): Vector3?
	if def.Kind == "Task" then
		return World.Subareas[def.Subarea].Board
	end
	local npc = npcId and Npcs.ById[npcId]
	return npc and npc.Position or nil
end

local function accept(player: Player, id: string): boolean
	local data = DataService.Get(player)
	local def = Quests.ById[id]
	local place = def and placeFor(def, def.Giver)
	if not data or not def or not place or not near(player, place, Quests.TalkDistance) then
		return false
	end
	if not Quests.Accept(data.Quests, id, data.Level) then
		return false
	end
	sync(player)
	return true
end

local function turnIn(player: Player, id: string): boolean
	local data = DataService.Get(player)
	local def = Quests.ById[id]
	local place = def and placeFor(def, def.TurnIn)
	if not data or not def or not place or not near(player, place, Quests.TalkDistance) then
		return false
	end
	if not Quests.TurnIn(data.Quests, id) then
		return false
	end
	DataService.AddGold(player, def.Gold)
	DataService.AddXP(player, Quests.XpOf(def))
	sync(player)
	return true
end

-- Altares ---------------------------------------------------------------

local function prompt(parent: Instance, actionKey: string, hold: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	-- El cliente pone el texto en el idioma del jugador (atributo TextKey) y
	-- lo apaga para quien no tiene el encargo.
	p:SetAttribute("TextKey", actionKey)
	p.ActionText = ""
	p.HoldDuration = hold
	p.MaxActivationDistance = PROMPT_DISTANCE
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

-- Base de cada tipo de punto (farol, altar de piedra o raíz negra) y la
-- acción del prompt. La pieza "Lamp" la enciende el cliente para quien ya lo
-- activó (Marks del encargo).
local ALTAR_PROMPTS = {
	Lantern = "Quest.Prompt.Altar",
	Altar = "Quest.Prompt.Activate",
	Root = "Quest.Prompt.Purify",
	Seal = "Quest.Prompt.Break",
}

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = parent
	return p
end

local function buildAltarBase(kind: string, point: Vector3): (BasePart, BasePart)
	local ground = point + Vector3.new(0, FLOOR_TOP, 0)
	if kind == "Altar" then
		local stone = Color3.fromRGB(125, 130, 118)
		local base = part("Altar", Vector3.new(3, 2.6, 3), CFrame.new(ground + Vector3.new(0, 1.3, 0)), stone, folder)
		local lamp =
			part("Lamp", Vector3.new(1.3, 1.3, 1.3), CFrame.new(ground + Vector3.new(0, 3.3, 0)), LANTERN_OFF, base)
		lamp.Shape = Enum.PartType.Ball
		lamp.CanCollide = false
		return base, lamp
	elseif kind == "Seal" then
		-- Sello de arena: losa turquesa en el suelo con un disco que brilla.
		local slab = part(
			"Seal",
			Vector3.new(6, 0.6, 6),
			CFrame.new(ground + Vector3.new(0, 0.3, 0)),
			Color3.fromRGB(190, 160, 115),
			folder
		)
		local lamp = part(
			"Lamp",
			Vector3.new(0.3, 4, 4),
			CFrame.new(ground + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			LANTERN_OFF,
			slab
		)
		lamp.Shape = Enum.PartType.Cylinder
		lamp.CanCollide = false
		return slab, lamp
	elseif kind == "Root" then
		local root = Color3.fromRGB(45, 30, 55)
		local base =
			part("BlackRoot", Vector3.new(2.4, 5, 2.4), CFrame.new(ground + Vector3.new(0, 2.5, 0)), root, folder)
		for i = 0, 2 do
			local angle = i * 2 * math.pi / 3
			part(
				"Tendril",
				Vector3.new(0.8, 5, 0.8),
				CFrame.new(ground + Vector3.new(math.sin(angle) * 1.8, 1.5, math.cos(angle) * 1.8))
					* CFrame.Angles(math.cos(angle) * 0.7, 0, -math.sin(angle) * 0.7),
				root,
				base
			).CanCollide =
				false
		end
		-- Late en morado hasta que se purifica.
		local lamp = part(
			"Lamp",
			Vector3.new(1, 1.6, 1),
			CFrame.new(ground + Vector3.new(0, 4.2, -1.25)),
			Color3.fromRGB(140, 70, 200),
			base
		)
		lamp.Material = Enum.Material.Neon
		lamp.CanCollide = false
		return base, lamp
	end
	local post = part(
		"Lantern",
		Vector3.new(0.6, 6, 0.6),
		CFrame.new(ground + Vector3.new(0, 3, 0)),
		Color3.fromRGB(100, 70, 40),
		folder
	)
	post.Material = Enum.Material.Wood
	local lamp =
		part("Lamp", Vector3.new(1.4, 1.6, 1.4), CFrame.new(ground + Vector3.new(0, 6.6, 0)), LANTERN_OFF, post)
	lamp.CanCollide = false
	return post, lamp
end

-- Mobs que despierta un punto al activarlo (raíces negras), alrededor del punto.
local function wake(player: Player, objective: Quests.ObjectiveDef, point: Vector3)
	local spec = objective.Wake
	if not spec then
		return
	end
	for i = 1, spec.Count do
		local angle = (i / spec.Count) * 2 * math.pi
		local position = point + Vector3.new(math.sin(angle), 0, math.cos(angle)) * 7
		MobService.SpawnLoose(spec.Mob, spec.Level, position, player)
	end
	noticeRemote:FireClient(player, "Quest.RootsAwaken")
end

local function buildAltar(def: Quests.QuestDef, objective: Quests.ObjectiveDef, index: number, point: Vector3)
	local kind = objective.Prop or "Lantern"
	local post, lamp = buildAltarBase(kind, point)
	lamp:SetAttribute("Quest", def.Id)
	lamp:SetAttribute("Point", index)
	local p = prompt(post, ALTAR_PROMPTS[kind], objective.Channel or 0)
	p:SetAttribute("Quest", def.Id)
	p:SetAttribute("Point", index)

	p.PromptButtonHoldBegan:Connect(function(player)
		holdStarted[player] = os.clock()
	end)
	p.Triggered:Connect(function(player)
		local data = DataService.Get(player)
		local started = holdStarted[player]
		holdStarted[player] = nil
		-- Recibir daño mientras canalizaba lo corta (el cliente también suelta).
		if not data or not started or (lastHurt[player] or -math.huge) >= started then
			return
		end
		if not near(player, point, PROMPT_DISTANCE + PROMPT_SLACK) then
			return
		end
		if Quests.MarkAltar(data.Quests, def.Id, index) then
			sync(player)
			wake(player, objective, point)
		end
	end)
end

-- Escolta ---------------------------------------------------------------

local function buildCart(at: CFrame, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local bed = Instance.new("Part")
	bed.Name = "Bed"
	bed.Size = Vector3.new(4, 1.6, 6)
	bed.CFrame = at * CFrame.new(0, FLOOR_TOP + 2.2, 0)
	bed.Color = CART_WOOD
	bed.Material = Enum.Material.Wood
	bed.Anchored = true
	bed.Parent = model
	model.PrimaryPart = bed
	local sacks = Instance.new("Part")
	sacks.Name = "Sacks"
	sacks.Size = Vector3.new(3.4, 1.4, 4.6)
	sacks.CFrame = bed.CFrame * CFrame.new(0, 1.5, 0)
	sacks.Color = Color3.fromRGB(235, 225, 200)
	sacks.Material = Enum.Material.Fabric
	sacks.Anchored = true
	sacks.Parent = model
	for _, x in { -2.3, 2.3 } do
		for _, z in { -1.8, 1.8 } do
			local wheel = Instance.new("Part")
			wheel.Name = "Wheel"
			wheel.Shape = Enum.PartType.Cylinder
			wheel.Size = Vector3.new(0.5, 2.2, 2.2)
			wheel.CFrame = at * CFrame.new(x, FLOOR_TOP + 1.1, z)
			wheel.Color = Color3.fromRGB(80, 60, 40)
			wheel.Anchored = true
			wheel.CanCollide = false
			wheel.Parent = model
		end
	end
	model.Parent = folder
	return model
end

local function facing(from: Vector3, to: Vector3): CFrame
	local flatTo = Vector3.new(to.X, from.Y, to.Z)
	if (flatTo - from).Magnitude < 1e-3 then
		return CFrame.new(from)
	end
	return CFrame.lookAt(from, flatTo)
end

local function endEscort(escort: Escort, failed: boolean)
	if escorts[escort.player] ~= escort then
		return
	end
	escorts[escort.player] = nil
	for _, mob in escort.mobs do
		MobService.Remove(mob)
	end
	escort.cart:Destroy()
	if failed and escort.player.Parent then
		noticeRemote:FireClient(escort.player, "Quest.EscortFailed")
	end
end

local function spawnAmbush(escort: Escort, ambush: { Mob: string, Level: number, Count: number }, at: Vector3)
	local ahead = escort.route[escort.next + 1] or at
	local forward = if (ahead - at).Magnitude > 1e-3 then ((ahead - at) * FLAT).Unit else Vector3.zAxis
	local side = forward:Cross(Vector3.yAxis)
	for i = 1, ambush.Count do
		local sign = if i % 2 == 0 then -1 else 1
		local position = at + forward * AMBUSH_AHEAD + side * sign * (AMBUSH_SIDE + i)
		table.insert(escort.mobs, MobService.SpawnLoose(ambush.Mob, ambush.Level, position, escort.player))
	end
	noticeRemote:FireClient(escort.player, "Quest.Ambush")
end

local function stepEscort(escort: Escort, dt: number)
	local player = escort.player
	local data = DataService.Get(player)
	local def = Quests.ById[escort.questId]
	local objective = if data and def then Quests.Current(def, data.Quests) else nil
	local root = rootOf(player)
	if
		not player.Parent
		or not objective
		or objective.Kind ~= "Escort"
		or not root
		or ((root.Position - escort.position) * FLAT).Magnitude > Quests.EscortLeash
	then
		endEscort(escort, true)
		return
	end
	for i = #escort.mobs, 1, -1 do
		if not MobService.IsAlive(escort.mobs[i]) then
			table.remove(escort.mobs, i)
		end
	end
	if #escort.mobs > 0 or ((root.Position - escort.position) * FLAT).Magnitude > Quests.EscortRange then
		return
	end
	local goal = escort.route[escort.next]
	local toGoal = (goal - escort.position) * FLAT
	local step = Quests.EscortSpeed * dt
	if toGoal.Magnitude <= step then
		escort.position = goal
		local ambush = escort.ambushes[escort.next]
		escort.next += 1
		if escort.next > #escort.route then
			endEscort(escort, false)
			if data and Quests.CompleteEscort(data.Quests, escort.questId) then
				sync(player)
			end
			return
		end
		if ambush then
			spawnAmbush(escort, ambush, goal)
		end
	else
		escort.position += toGoal.Unit * step
	end
	escort.cart:PivotTo(facing(escort.position, escort.route[escort.next]))
end

local function startEscort(player: Player, def: Quests.QuestDef, objective: Quests.ObjectiveDef)
	local data = DataService.Get(player)
	local current = if data then Quests.Current(def, data.Quests) else nil
	local route = objective.Route :: { Vector3 }
	if escorts[player] or current ~= objective or not near(player, route[1], PROMPT_DISTANCE + PROMPT_SLACK) then
		return
	end
	local cart = buildCart(facing(route[1], route[2]), `Cart_{player.UserId}`)
	cart:SetAttribute("Owner", player.UserId)
	escorts[player] = {
		player = player,
		questId = def.Id,
		route = route,
		ambushes = objective.Ambushes or {},
		cart = cart,
		position = route[1],
		next = 2,
		mobs = {},
	}
	noticeRemote:FireClient(player, "Quest.EscortStarted")
end

local function buildEscortStart(def: Quests.QuestDef, objective: Quests.ObjectiveDef)
	local route = objective.Route :: { Vector3 }
	-- La carreta de inicio queda siempre en su lugar; la que avanza es propia.
	local cart = buildCart(facing(route[1], route[2]), "CartStart")
	local p = prompt(cart.PrimaryPart :: BasePart, "Quest.Prompt.Escort", 0)
	p:SetAttribute("Quest", def.Id)
	p.Triggered:Connect(function(player)
		startEscort(player, def, objective)
	end)
end

local function buildObjects()
	for _, def in Quests.List do
		for _, objective in def.Objectives do
			if objective.Kind == "Altar" then
				for index, point in objective.Points :: { Vector3 } do
					buildAltar(def, objective, index, point)
				end
			elseif objective.Kind == "Escort" then
				buildEscortStart(def, objective)
			end
		end
	end
end

function QuestService:Start()
	syncRemote = Remotes.Event("QuestSync")
	noticeRemote = Remotes.Event("QuestNotice")
	folder = Instance.new("Folder")
	folder.Name = "QuestObjects"
	folder.Parent = workspace
	buildObjects()

	DataService.OnLoaded(sync)
	Remotes.OnServerEvent("RequestQuests", sync)
	Remotes.OnServerInvoke("QuestAction", function(player, action, id)
		if typeof(id) ~= "string" then
			return false
		end
		if action == "Accept" then
			return accept(player, id)
		elseif action == "TurnIn" then
			return turnIn(player, id)
		end
		return false
	end)

	MobService.OnKilled(function(player, mobId, subarea)
		local data = DataService.Get(player)
		if data and #Quests.OnKill(data.Quests, mobId, subarea, function()
			return rng:NextNumber()
		end) > 0 then
			sync(player)
		end
	end)

	DamageService.OnPlayerHurt(function(character)
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			lastHurt[player] = os.clock()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		holdStarted[player] = nil
		lastHurt[player] = nil
		local escort = escorts[player]
		if escort then
			endEscort(escort, false)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, escort in escorts do
			stepEscort(escort, dt)
		end
	end)
end

return QuestService
