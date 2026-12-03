--!strict
-- Pruebas de Data/MobMotions (mismo formato que Mobs/Threat.spec).

local MobMotions = require(script.Parent.MobMotions)
local Mobs = require(script.Parent.Mobs)
local Poses = require(script.Parent.Poses)

return function(t: any)
	local expect = t.expect

	t.test("cada ataque de mob tiene su movimiento y su pose existe", function()
		for id, attack in Mobs.Attacks do
			local name = MobMotions.ForAttack(id, attack.Kind)
			expect.truthy(name and MobMotions.Motions[name])
			if attack.Pose then
				expect.truthy(Poses[attack.Pose])
			end
		end
		for id in MobMotions.ByAttack do
			expect.truthy(Mobs.Attacks[id])
		end
	end)

	t.test("las claves van en orden y el aviso no pasa de 1", function()
		for _, motion in MobMotions.Motions do
			for _, keys in { motion.Wind, motion.After } do
				local previous = 0
				for _, key in keys do
					expect.truthy(key.T > previous)
					previous = key.T
				end
			end
			for _, key in motion.Wind do
				expect.truthy(key.T <= 1)
			end
		end
	end)

	t.test("empieza quieto, carga en el aviso y vuelve a cero", function()
		local lunge = MobMotions.Motions.Lunge
		local start = MobMotions.Sample(lunge, 1, 0)
		expect.equal(start.Pitch, 0)
		local charged = MobMotions.Sample(lunge, 1, 0.78)
		expect.truthy(math.abs(charged.Pitch - 20) < 1e-6)
		-- El golpe llega justo al terminar el aviso (cuando pega el servidor).
		local hit = MobMotions.Sample(lunge, 1, 1)
		expect.equal(hit.Pitch, -18)
		local finish, done = MobMotions.Sample(lunge, 1, 2)
		expect.equal(finish.Pitch, 0)
		expect.truthy(done)
	end)

	t.test("la muerte se queda volcada", function()
		local offset, done = MobMotions.Sample(MobMotions.Motions.Death, 0, 10)
		expect.equal(offset.Roll, 85)
		expect.falsy(done)
	end)

	t.test("cada gesto tiene su pose de rig y las de ataque marcan el golpe", function()
		for name, motion in MobMotions.Motions do
			local poseId = MobMotions.RigPoses[name]
			if name == "Wobble" then
				continue -- sacos y vasijas: no tienen rig
			end
			local pose = poseId and Poses[poseId]
			expect.truthy(pose)
			if pose and #motion.Wind > 0 then
				-- El golpe cae dentro de la pose, después de la preparación.
				expect.truthy(pose.Strike and pose.Strike > 0 and pose.Strike < pose.Duration)
			end
			if pose and motion.Hold then
				expect.truthy(pose.Hold)
			end
		end
	end)
end
