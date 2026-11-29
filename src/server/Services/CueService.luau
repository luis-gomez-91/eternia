--!strict
-- Avisa a los demás clientes que un jugador hizo un ataque aceptado, para que
-- vean su animación, efectos y sonido. Al que lo hizo no se le manda:
-- su cliente ya lo reprodujo al apretar. `target` es el enemigo al que apunta
-- (proyectiles, rayos, efectos en el objetivo).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Feedback = require(ReplicatedStorage.Shared.Data.Feedback)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CueService = {}

function CueService.Broadcast(player: Player, cueId: string, target: Model?)
	local character = player.Character
	if not character then
		return
	end
	assert(Feedback.Cues[cueId], `Señal desconocida: {cueId}`)
	local remote = Remotes.Event("CombatCue")
	for _, other in Players:GetPlayers() do
		if other ~= player then
			remote:FireClient(other, character, cueId, target)
		end
	end
end

-- Señales que decide el servidor (el cliente no las pudo anticipar, como el
-- suelo que arde o el renacer de Fénix): van a todos, también al que la causa.
function CueService.BroadcastAll(player: Player, cueId: string, target: Model?)
	local character = player.Character
	if not character then
		return
	end
	assert(Feedback.Cues[cueId], `Señal desconocida: {cueId}`)
	Remotes.Event("CombatCue"):FireAllClients(character, cueId, target, true)
end

return CueService
