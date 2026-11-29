--!strict
-- Zona de práctica: medidor de daño contra los muñecos (PLAN.md, Fase 2: "cada
-- especialización mata al muñeco dentro del 10% del promedio de su rol").
--
-- Por jugador: el daño a muñecos desde el primer golpe hasta 5 s sin pegar. Se
-- publica en sus atributos para que el cliente lo dibuje (PracticeController):
--   PracticeDamage: daño total de la tanda
--   PracticeStart / PracticeLast: hora del servidor del primer y último golpe
-- Muerte del muñeco: si un jugador lo baja de vida completa a 0 haciendo casi
-- todo el daño, se publica PracticeKill (segundos) y se anota en la consola con
-- la especialización, para juntar los tiempos de cada una.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local DamageService = require(script.Parent.DamageService)

-- Segundos sin pegar para empezar una tanda nueva (igual que la vuelta a vida del muñeco).
local IDLE_RESET = 5
-- Parte del daño que tiene que haber hecho un jugador para que la muerte cuente como suya.
local KILL_SHARE = 0.95

local PracticeService = {}

type Session = { start: number, last: number, damage: number }
type Fight = { start: number, byPlayer: { [Player]: number }, total: number }

local sessions: { [Player]: Session } = {}
local fights: { [Model]: Fight } = {}

local function onDummyHit(dummy: Model, dealt: number, player: Player)
	local now = workspace:GetServerTimeNow()

	local session = sessions[player]
	if not session or now - session.last > IDLE_RESET then
		session = { start = now, last = now, damage = 0 }
		sessions[player] = session
	end
	session.last = now
	session.damage += dealt
	player:SetAttribute("PracticeStart", session.start)
	player:SetAttribute("PracticeLast", session.last)
	player:SetAttribute("PracticeDamage", session.damage)

	-- Pelea del muñeco: empieza con el primer golpe a vida completa.
	local health = dummy:GetAttribute("Health")
	local maxHealth = dummy:GetAttribute("MaxHealth")
	if typeof(health) ~= "number" or typeof(maxHealth) ~= "number" then
		return
	end
	local fight = fights[dummy]
	if not fight or health + dealt >= maxHealth then
		fight = { start = now, byPlayer = {}, total = 0 }
		fights[dummy] = fight
	end
	fight.byPlayer[player] = (fight.byPlayer[player] or 0) + dealt
	fight.total += dealt
	if health > 0 then
		return
	end
	fights[dummy] = nil
	local mine = fight.byPlayer[player] or 0
	if fight.total >= maxHealth and mine >= fight.total * KILL_SHARE then
		local seconds = now - fight.start
		player:SetAttribute("PracticeKill", seconds)
		local spec = player:GetAttribute("Spec") or player:GetAttribute("Class")
		print(
			`[Práctica] {player.Name} {spec} nivel {player:GetAttribute("Level")}: muñeco de {maxHealth} en `
				.. `{string.format("%.1f", seconds)} s ({math.floor(maxHealth / math.max(seconds, 0.1))} de daño/s)`
		)
	end
end

function PracticeService:Start()
	DamageService.OnDamaged(function(target, dealt, source)
		if source and CollectionService:HasTag(target, "TrainingDummy") then
			onDummyHit(target, dealt, source)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		for _, fight in fights do
			fight.byPlayer[player] = nil
		end
	end)
end

return PracticeService
