--!strict
-- Pruebas de Data/Party (mismo formato que Mobs/Threat.spec).

local Party = require(script.Parent.Party)

return function(t: any)
	local expect = t.expect

	t.test("cualquiera sin grupo puede invitar a otro sin grupo", function()
		expect.equal(Party.InviteError(nil, nil, 1, 2), nil)
	end)

	t.test("no se invita a uno mismo ni a alguien que ya tiene grupo", function()
		expect.equal(Party.InviteError(nil, nil, 1, 1), "Self")
		expect.equal(Party.InviteError(nil, Party.New(3), 1, 2), "InParty")
	end)

	t.test("solo el líder invita y el grupo llega hasta 4", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		expect.equal(Party.InviteError(party, nil, 2, 5), "NotLeader")
		expect.equal(Party.InviteError(party, nil, 1, 5), nil)
		Party.Add(party, 3)
		Party.Add(party, 4)
		expect.equal(Party.InviteError(party, nil, 1, 5), "Full")
		Party.Add(party, 5)
		expect.equal(#party.Members, Party.MaxSize)
	end)

	t.test("no se agrega dos veces al mismo", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		Party.Add(party, 2)
		expect.equal(#party.Members, 2)
	end)

	t.test("si sale el líder, lo pasa al que entró primero", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		Party.Add(party, 3)
		expect.falsy(Party.Remove(party, 1))
		expect.equal(party.Leader, 2)
		expect.equal(#party.Members, 2)
	end)

	t.test("un grupo que queda de 1 se deshace", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		expect.truthy(Party.Remove(party, 2))
		expect.equal(party.Leader, 1)
	end)

	t.test("el liderazgo pasa solo a un miembro", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		expect.falsy(Party.Promote(party, 9))
		expect.falsy(Party.Promote(party, 1))
		expect.truthy(Party.Promote(party, 2))
		expect.equal(party.Leader, 2)
	end)

	t.test("la muerte de un mob la ganan los que pegaron y sus compañeros cerca", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		Party.Add(party, 3)
		local function partyOf(id: number): Party.Party?
			return if Party.Has(party, id) then party else nil
		end
		-- 3 está lejos; 7 pegó sin grupo.
		local recipients = Party.KillRecipients({ [1] = true, [7] = true }, partyOf, function(id)
			return id ~= 3
		end)
		expect.truthy(recipients[1])
		expect.truthy(recipients[2])
		expect.falsy(recipients[3])
		expect.truthy(recipients[7])
	end)

	t.test("quien pegó gana la muerte aunque esté lejos", function()
		local party = Party.New(1)
		Party.Add(party, 2)
		local recipients = Party.KillRecipients({ [2] = true }, function()
			return party
		end, function()
			return false
		end)
		expect.truthy(recipients[2])
		expect.falsy(recipients[1])
	end)
end
