--!strict
-- Grupos (PLAN.md, "Social y grupos" y "Reglas de grupo"; ficha de la
-- Ciudadela, "Grupo"). Reglas puras: el servidor (PartyService) guarda los
-- grupos y las usa; las pruebas están en Party.spec.
--   * Hasta 4 jugadores. Invita y expulsa el líder; cualquiera sale cuando quiere.
--     Si sale el líder, lo pasa a ser el que entró primero; un grupo de 1 se deshace.
--   * Matar en grupo: cada compañero cerca del mob recibe la XP completa (según
--     su nivel), su propio botín y la muerte para sus encargos.
--   * Si el líder cruza un portal, los demás pueden seguirlo un rato.
-- Los miembros se nombran por UserId.

local Party = {}

Party.MaxSize = 4
-- Segundos para aceptar una invitación.
Party.InviteTime = 30
-- Segundos para seguir al líder después de que cruzó un portal.
Party.FollowTime = 30
-- Distancia al mob para que un compañero que no le pegó gane su muerte.
Party.ShareRadius = 100

export type Party = {
	Leader: number,
	Members: { number }, -- en orden de llegada; el líder también está
}

export type InviteError = "Self" | "NotLeader" | "Full" | "InParty"

function Party.New(leader: number): Party
	return { Leader = leader, Members = { leader } }
end

function Party.Has(party: Party, id: number): boolean
	return table.find(party.Members, id) ~= nil
end

-- Por qué `from` (en `fromParty`, o sin grupo) no puede invitar a `to` (en
-- `toParty`, o sin grupo); nil si puede.
function Party.InviteError(fromParty: Party?, toParty: Party?, from: number, to: number): InviteError?
	if from == to then
		return "Self"
	end
	if toParty then
		return "InParty"
	end
	if fromParty then
		if fromParty.Leader ~= from then
			return "NotLeader"
		end
		if #fromParty.Members >= Party.MaxSize then
			return "Full"
		end
	end
	return nil
end

function Party.Add(party: Party, id: number)
	if not Party.Has(party, id) and #party.Members < Party.MaxSize then
		table.insert(party.Members, id)
	end
end

-- Saca a `id`. Si era el líder, lo pasa al que entró primero. Devuelve true
-- si el grupo quedó con menos de 2 y se deshace.
function Party.Remove(party: Party, id: number): boolean
	local index = table.find(party.Members, id)
	if index then
		table.remove(party.Members, index)
	end
	if party.Leader == id and party.Members[1] then
		party.Leader = party.Members[1]
	end
	return #party.Members < 2
end

-- Pasa el liderazgo a `id` si está en el grupo.
function Party.Promote(party: Party, id: number): boolean
	if not Party.Has(party, id) or party.Leader == id then
		return false
	end
	party.Leader = id
	return true
end

-- Quiénes ganan la muerte de un mob: los que le pegaron (`attackers`) y sus
-- compañeros de grupo que cumplen `near` (cerca del mob y vivos, lo decide el
-- servidor). `partyOf` da el grupo de cada uno (nil si no tiene).
function Party.KillRecipients(
	attackers: { [number]: true },
	partyOf: (number) -> Party?,
	near: (number) -> boolean
): { [number]: true }
	local recipients: { [number]: true } = {}
	for id in attackers do
		recipients[id] = true
		local party = partyOf(id)
		if party then
			for _, member in party.Members do
				if not recipients[member] and near(member) then
					recipients[member] = true
				end
			end
		end
	end
	return recipients
end

return Party
