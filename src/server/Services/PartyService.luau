--!strict
-- Grupos en el servidor (reglas en Data/Party):
--   * Remoto PartyAction: Invite (UserId), Accept, Decline, Leave, Kick
--     (UserId), Promote (UserId) y Follow. Devuelve true, o false y el motivo
--     (clave de Party.Error.<motivo>).
--   * PartySync manda a cada miembro su grupo ({ Leader, Members } por UserId,
--     o nil) tras cada cambio; PartyNotice avisa invitaciones, rechazos,
--     expulsiones y que el líder cruzó un portal.
--   * Vida de los compañeros: atributos PartyHealth y PartyMaxHealth del jugador
--     mientras está en un grupo (el personaje de un compañero lejano puede no
--     estar en el cliente, porque el place usa streaming).
--   * Si el líder cruza un portal, los miembros que no están en esa zona pueden
--     seguirlo (Follow) durante Party.FollowTime segundos.
--   * MobService pide a PartyService quiénes ganan cada muerte (KillRecipients).
--   * En un servidor de mazmorra el grupo se rearma al llegar (Regroup).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Party = require(ReplicatedStorage.Shared.Data.Party)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpecService = require(script.Parent.SpecService)
local WorldService = require(script.Parent.WorldService)

local HEALTH_TICK = 0.25

type Invite = { from: Player, expires: number }
type Follow = { zone: string, expires: number }

local PartyService = {}

local parties: { [Player]: Party.Party } = {}
local invites: { [Player]: Invite } = {}
local follows: { [Player]: Follow } = {}

local function playerOf(id: number): Player?
	return Players:GetPlayerByUserId(id)
end

local function sync(party: Party.Party)
	for _, id in party.Members do
		local member = playerOf(id)
		if member then
			Remotes.Event("PartySync"):FireClient(member, party)
		end
	end
end

local function clearHealth(player: Player)
	player:SetAttribute("PartyHealth", nil)
	player:SetAttribute("PartyMaxHealth", nil)
end

-- Deja a `player` sin grupo (sale, lo expulsan o se desconecta).
local function remove(player: Player)
	local party = parties[player]
	if not party then
		return
	end
	parties[player] = nil
	follows[player] = nil
	clearHealth(player)
	if player.Parent then
		Remotes.Event("PartySync"):FireClient(player, nil)
	end
	if Party.Remove(party, player.UserId) then
		for _, id in party.Members do
			local member = playerOf(id)
			if member then
				parties[member] = nil
				follows[member] = nil
				clearHealth(member)
				Remotes.Event("PartySync"):FireClient(member, nil)
			end
		end
	else
		sync(party)
	end
end

local function leaderOf(player: Player): Party.Party?
	local party = parties[player]
	return if party and party.Leader == player.UserId then party else nil
end

-- Miembro `target` (UserId) del grupo que lidera `player`.
local function memberOf(player: Player, target: unknown): (Party.Party?, Player?)
	local party = leaderOf(player)
	if not party or typeof(target) ~= "number" or not Party.Has(party, target) or target == player.UserId then
		return nil, nil
	end
	return party, playerOf(target)
end

local function invite(player: Player, target: unknown): (boolean, string?)
	local to = typeof(target) == "number" and playerOf(target)
	if not to then
		return false, "Gone"
	end
	local reason = Party.InviteError(parties[player], parties[to], player.UserId, to.UserId)
	if reason then
		return false, reason
	end
	local pending = invites[to]
	if pending and pending.from ~= player and pending.expires > os.clock() then
		return false, "Busy"
	end
	invites[to] = { from = player, expires = os.clock() + Party.InviteTime }
	Remotes.Event("PartyNotice")
		:FireClient(to, "Invite", { From = player.UserId, Expires = workspace:GetServerTimeNow() + Party.InviteTime })
	return true
end

local function accept(player: Player): (boolean, string?)
	local pending = invites[player]
	invites[player] = nil
	if not pending or pending.expires < os.clock() or not pending.from.Parent then
		return false, "Expired"
	end
	local from = pending.from
	local reason = Party.InviteError(parties[from], parties[player], from.UserId, player.UserId)
	if reason then
		return false, reason
	end
	local party = parties[from]
	if not party then
		party = Party.New(from.UserId)
		parties[from] = party
	end
	Party.Add(party, player.UserId)
	parties[player] = party
	sync(party)
	return true
end

local function decline(player: Player): (boolean, string?)
	local pending = invites[player]
	invites[player] = nil
	if pending and pending.from.Parent then
		Remotes.Event("PartyNotice"):FireClient(pending.from, "Declined", { By = player.UserId })
	end
	return true
end

local function kick(player: Player, target: unknown): (boolean, string?)
	local party, member = memberOf(player, target)
	if not party or not member then
		return false, "NotLeader"
	end
	remove(member)
	Remotes.Event("PartyNotice"):FireClient(member, "Kicked", { By = player.UserId })
	return true
end

local function promote(player: Player, target: unknown): (boolean, string?)
	local party = memberOf(player, target)
	if not party or not Party.Promote(party, target :: number) then
		return false, "NotLeader"
	end
	sync(party)
	return true
end

local function follow(player: Player): (boolean, string?)
	local offer = follows[player]
	if not offer or offer.expires < os.clock() or not parties[player] then
		follows[player] = nil
		return false, "Expired"
	end
	if SpecService.InCombat(player) then
		return false, "InCombat"
	end
	if not WorldService.EnterZone(player, offer.zone) then
		return false, "Level"
	end
	follows[player] = nil
	return true
end

local ACTIONS: { [string]: (Player, unknown) -> (boolean, string?) } = {
	Invite = invite,
	Accept = accept,
	Decline = decline,
	Leave = function(player)
		if not parties[player] then
			return false, "NoParty"
		end
		remove(player)
		return true
	end,
	Kick = kick,
	Promote = promote,
	Follow = follow,
}

-- Rearma en un servidor de mazmorra el grupo con que se entró: `player` acaba
-- de llegar y `memberIds` es el grupo entero (UserId, con `leaderId`). Se suma
-- al grupo de los compañeros que ya llegaron, o lo empieza con el primero que
-- encuentre; el líder vuelve a serlo al llegar.
function PartyService.Regroup(player: Player, leaderId: number, memberIds: { number })
	if parties[player] then
		return
	end
	local party: Party.Party? = nil
	for _, id in memberIds do
		local member = playerOf(id)
		if member and member ~= player then
			party = parties[member]
			if not party then
				party = Party.New(member.UserId)
				parties[member] = party
			end
			break
		end
	end
	if not party then
		return -- todavía no llegó nadie más
	end
	Party.Add(party, player.UserId)
	parties[player] = party
	if Party.Has(party, leaderId) then
		Party.Promote(party, leaderId)
	end
	sync(party)
end

-- Grupo de `player` (nil si no tiene).
function PartyService.Get(player: Player): Party.Party?
	return parties[player]
end

-- Quiénes ganan la muerte de un mob en `at`: los que le pegaron y sus
-- compañeros vivos a Party.ShareRadius o menos.
function PartyService.KillRecipients(attackers: { [Player]: true }, at: Vector3): { [Player]: true }
	local ids: { [number]: true } = {}
	for player in attackers do
		ids[player.UserId] = true
	end
	local recipients = Party.KillRecipients(ids, function(id)
		local member = playerOf(id)
		return member and parties[member]
	end, function(id)
		local member = playerOf(id)
		local character = member and member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return humanoid ~= nil
			and humanoid.Health > 0
			and root ~= nil
			and root:IsA("BasePart")
			and (root.Position - at).Magnitude <= Party.ShareRadius
	end)
	local result: { [Player]: true } = {}
	for id in recipients do
		local member = playerOf(id)
		if member then
			result[member] = true
		end
	end
	return result
end

function PartyService:Start()
	Remotes.OnServerInvoke("PartyAction", function(player, action, target)
		local handler = typeof(action) == "string" and ACTIONS[action]
		if not handler then
			return false, "Invalid"
		end
		return handler(player, target)
	end)

	-- El líder cruzó un portal: los que no están en esa zona pueden seguirlo.
	WorldService.OnPortal(function(player, zone)
		local party = leaderOf(player)
		if not party then
			return
		end
		for _, id in party.Members do
			local member = playerOf(id)
			if member and member ~= player and member:GetAttribute("Zone") ~= zone then
				follows[member] = { zone = zone, expires = os.clock() + Party.FollowTime }
				Remotes.Event("PartyNotice"):FireClient(member, "Follow", {
					Leader = player.UserId,
					Zone = zone,
					Expires = workspace:GetServerTimeNow() + Party.FollowTime,
				})
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		remove(player)
		invites[player] = nil
		for target, pending in invites do
			if pending.from == player then
				invites[target] = nil
			end
		end
	end)

	-- Vida de los miembros de un grupo, para los marcos de los compañeros.
	while true do
		task.wait(HEALTH_TICK)
		for player in parties do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local health = if humanoid then math.ceil(math.max(0, humanoid.Health)) else 0
			local max = if humanoid then math.ceil(humanoid.MaxHealth) else 0
			if player:GetAttribute("PartyHealth") ~= health then
				player:SetAttribute("PartyHealth", health)
			end
			if player:GetAttribute("PartyMaxHealth") ~= max then
				player:SetAttribute("PartyMaxHealth", max)
			end
		end
	end
end

return PartyService
