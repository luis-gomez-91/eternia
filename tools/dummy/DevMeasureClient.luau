-- Medidor del muñeco (solo para desarrollo, fuera del juego): rotación por
-- especialización contra el muñeco de práctica. Ver tools/dummy/README.md.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local Abilities = require(RS.Shared.Data.Abilities)
local Gear = require(RS.Shared.Data.Gear)
local Loadout = require(RS.Shared.Loadout)
local Passives = require(RS.Shared.Data.Passives)
local Use = RS.Remotes.UseAbility
local Start = RS.Remotes.StartCast
local Measure = RS:WaitForChild("DevMeasure")

-- Por especialización: distancia, 3 pasivas en rango 5 y activas por prioridad.
local S = {
	["Warrior.Arms"] = {
		5,
		{ "DeepWounds", "CrushingBlow", "Precision" },
		{ "BattleShout", "Whirlwind", "Execute!", "Charge", "MortalStrike", "Cleave", "Execute" },
	},
	["Warrior.Fury"] = {
		5,
		{ "Enrage", "Frenzy", "Relentless" },
		{ "BattleShout", "Recklessness", "HeroicLeap", "Bloodthirst", "Charge", "Cleave" },
	},
	["Warrior.Guardian"] = {
		5,
		{ "Block", "IronSkin", "Revenge" },
		{ "BattleShout", "ShieldSlam", "Charge", "Cleave" },
	},
	["Paladin.Protection"] = {
		5,
		{ "HallowedGround", "FaithShield", "RighteousHand" },
		{ "Judgment", "HolyShield", "Consecration", "HolyStrike" },
	},
	["Paladin.Holy"] = {
		5,
		{ "InfusionOfLight", "RadiantLight", "JudgmentOfLight" },
		{ "BeaconOfLight", "Consecration", "HolyStrike" },
	},
	["Paladin.Retribution"] = {
		5,
		{ "SealOfRighteousness", "ArtOfWar", "Zeal" },
		{ "HammerOfWrath", "Verdict", "Consecration", "DivineStorm", "HolyStrike" },
	},
	["Ranger.Marksman"] = {
		30,
		{ "CarefulAim", "Sniper", "Lethality" },
		{ "Trueshot", "RapidFire", "AimedShot", "PowerShot", "ArrowRain" },
	},
	["Ranger.Beasts"] = {
		30,
		{ "PackLeader", "WildBond", "Coordination" },
		{ "CallBeast", "BestialWrath", "KillCommand", "PowerShot", "ArrowRain" },
	},
	["Ranger.Trapper"] = {
		30,
		{ "ToxicArrows", "Toxins", "SharpTraps" },
		{ "PoisonBomb", "Net", "FrostTrap", "PowerShot", "ArrowRain" },
	},
	["Mage.Fire"] = {
		10,
		{ "Ignition", "RisingHeat", "Pyromaniac" },
		{ "MeteorShower", "Fireball", "FlameWall", "ArcaneOrb" },
	},
	["Mage.Frost"] = { 10, { "Shatter", "BitingCold", "Frostbite" }, { "IceLance", "Blizzard", "ArcaneOrb" } },
	["Mage.Arcane"] = {
		20,
		{ "Clearcasting", "ArcaneSurge", "ArcaneMastery" },
		{ "ArcanePower", "ArcaneMissiles", "ArcaneBlast" },
	},
	["Priest.Light"] = { 8, { "HolyFire", "BlindingLight", "Prayer" }, { "Smite", "HolyNova" } },
	["Priest.Discipline"] = {
		8,
		{ "BorrowedTime", "Contrition", "Grace" },
		{ "Atonement", "Penance", "Smite", "LightShield", "HolyNova" },
	},
	["Priest.Shadow"] = {
		8,
		{ "DarkThoughts", "Despair", "Agony" },
		{ "Shadowform", "ShadowPain", "MindFlay", "Smite", "HolyNova" },
	},
	["Warlock.Curses"] = {
		20,
		{ "Malignancy", "SoulSiphon", "Torment" },
		{ "SoulHarvest", "Corruption", "CurseOfWeakness", "DrainLife", "SeedOfCorruption", "ShadowBlast" },
	},
	["Warlock.Summoning"] = {
		20,
		{ "DemonicMastery", "FelPact", "Demonfire" },
		{ "SummonGuardian", "SummonImp", "Offering", "Corruption", "ShadowBlast", "DrainLife" },
	},
	["Warlock.Chaos"] = {
		20,
		{ "ChaoticEnergy", "Conflagration", "Ruin" },
		{ "Immolate", "RainOfFire", "ChaosBolt", "Corruption", "DrainLife" },
	},
}
-- Recurso por segundo (para guardar lo que cuesta una activa de más prioridad).
local INCOME = { Warrior = 8, Paladin = 14, Ranger = 11, Mage = 7, Priest = 8, Warlock = 8 }
-- No se repiten antes de que termine su efecto.
local EFFECT = { ShadowPain = 11, Corruption = 6, CurseOfWeakness = 12, Immolate = 6, LightShield = 6 }
local SUMMON = { CallBeast = "Beast", SummonImp = "Imp", SummonGuardian = "Guardian" }

local function attr(name)
	return player:GetAttribute(name)
end
local function hasPet(kind)
	local pets = workspace:FindFirstChild("Pets")
	return pets ~= nil and pets:FindFirstChild(`{kind}_{player.UserId}`) ~= nil
end

local function run(spec, empty)
	local class = string.split(spec, ".")[1]
	local plan = S[spec]
	RS.Remotes.SelectClass:FireServer(if class == "Mage" then "Priest" else "Mage")
	task.wait(1)
	RS.Remotes.SelectClass:FireServer(class)
	task.wait(1)
	local ranks = {}
	for slot = 1, 6 do
		local id = Loadout.AbilityAt(class, spec, 50, slot)
		if id then
			ranks[id] = 2
		end
	end
	for _, id in plan[2] do
		ranks[id] = 5
	end
	local stats = Measure:InvokeServer(spec, ranks, plan[1], empty)
	local dummy
	repeat
		task.wait(0.5)
		dummy = workspace.Enemies:FindFirstChild("TrainingDummy")
	until dummy and dummy:GetAttribute("Health") == dummy:GetAttribute("MaxHealth")
	task.wait(1)
	local haste = stats[3]
	local basic = Loadout.BasicAttack(player)
	local ready, effect, used = {}, {}, {}
	local gcd, busy, nextSwing, swing = 0, 0, 0, 0
	local pending
	local began = os.clock()
	local frames = 0
	-- Segundos libres (sin GCD ni canalización) con alguna activa lista que no
	-- se pudo pagar: el tiempo que se pasa con el ataque básico por falta de recurso.
	local starved, last = 0, os.clock()
	local function fire(id, def)
		local now = os.clock()
		Use:FireServer(id, dummy)
		ready[id] = now + Gear.Hasted(def.Cooldown, haste) + 0.02
		gcd = now + Abilities.GlobalCooldown
		effect[id] = now + (EFFECT[id] or 0)
		used[id] = (used[id] or 0) + 1
		if def.Channel then
			busy = now + Gear.Hasted(def.Channel, haste) + 0.1
		end
	end
	while not attr("PracticeKill") and os.clock() - began < 260 do
		Run.Heartbeat:Wait()
		frames += 1
		local now = os.clock()
		local dt = now - last
		last = now
		if now < busy then
			continue
		end
		if pending then
			local id = pending
			pending = nil
			fire(id, Abilities.Actives[id])
			continue
		end
		if now >= gcd then
			local resource = attr("Resource")
			local charges = if (attr("ArcaneChargesUntil") or 0) > workspace:GetServerTimeNow()
				then attr("ArcaneCharges") or 0
				else 0
			local low = dummy:GetAttribute("Health") / dummy:GetAttribute("MaxHealth")
			local reserve = {}
			local fired, short = false, false
			for _, name in plan[3] do
				local id = string.gsub(name, "!", "")
				local def = Abilities.Actives[id]
				local cost = Abilities.CostOf(def, charges, attr("Clearcasting") == true)
				if attr("FreeNext") == id then
					cost = 0
				end
				local wait = math.max(0, (ready[id] or 0) - now, (effect[id] or 0) - now)
				if SUMMON[id] and hasPet(SUMMON[id]) then
					continue
				end
				if name == "Execute!" and low >= def.ExecuteBelow then
					continue
				end
				if id == "ArcaneMissiles" and wait == 0 then
					local goal = if resource / attr("MaxResource") > 0.6 then 4 else 2
					if charges < goal and not (attr("Clearcasting") and charges >= 2) then
						continue
					end
				end
				if wait == 0 then
					local ok = resource >= cost
					short = short or not ok
					for _, r in reserve do
						if resource - cost + INCOME[class] * r[2] < r[1] then
							ok = false
						end
					end
					if ok then
						if def.CastTime and attr("InstantNext") ~= id then
							Start:FireServer(id, dummy)
							busy = now + Gear.Hasted(def.CastTime, haste)
							pending = id
						else
							fire(id, def)
						end
						fired = true
						break
					end
				end
				if wait < 4 and cost > 0 and id ~= "ArcaneBlast" then
					table.insert(reserve, { cost, wait })
				end
			end
			if short and not fired then
				starved += dt
			end
		end
		if os.clock() >= busy and not pending and now >= nextSwing then
			Use:FireServer("BasicAttack", dummy)
			swing = if now - nextSwing > basic.ComboReset then 1 else swing % #basic.Hits + 1
			local recovery = Gear.Hasted(basic.Hits[swing].Recovery, haste)
			if class == "Warrior" then
				recovery *= 1 - Passives.Value("Frenzy", "Speed", Loadout.PlayerRank(player, "Frenzy"))
			end
			if (attr("HasteUntil") or 0) > workspace:GetServerTimeNow() then
				recovery *= 1 - attr("Haste")
			end
			-- Sin acumular el retraso de los fotogramas.
			nextSwing = (if now - nextSwing < 0.06 then nextSwing else now) + recovery
			used.Basic = (used.Basic or 0) + 1
		end
	end
	local seconds = attr("PracticeKill")
	local list = {}
	for id, count in used do
		table.insert(list, `{id} {count}`)
	end
	table.sort(list)
	local max = dummy:GetAttribute("MaxHealth")
	return string.format(
		"%s %.1f s %d/s sin recurso %.1f s (%d%%) fps %d crit %.1f cel %.1f | %s",
		spec,
		seconds or -1,
		max / (seconds or math.huge),
		starved,
		100 * starved / (os.clock() - began),
		frames / (os.clock() - began),
		stats[2],
		stats[3],
		table.concat(list, ", ")
	)
end

_G.MeasureSpecs = S
_G.MeasureLog = {}
-- Con empty, el Maná empieza en 0: mide el gasto sostenido de una pelea larga.
_G.MeasureRun = function(list, times, empty)
	_G.MeasureDone = false
	task.spawn(function()
		for _ = 1, times or 1 do
			for _, spec in list do
				local ok, text = pcall(run, spec, empty)
				text = if ok then text else `{spec} error: {text}`
				table.insert(_G.MeasureLog, text)
				print("[Medida]", text)
				task.wait(7)
			end
		end
		_G.MeasureDone = true
		print("[Medida] FIN")
	end)
end
return "ok"
