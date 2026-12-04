--!strict
-- Especialización y puntos de habilidad (PLAN.md, "Reglas de especialización"
-- y "Puntos"). Se elige desde el nivel 10 y se cambia gratis fuera de combate;
-- cada especialización guarda sus propios rangos. Reiniciar los puntos también
-- es gratis y fuera de combate. Las reglas están en Shared/Loadout.
--
-- Todavía no hay ciudad ni mazmorras (Fase 3): por ahora solo cuenta estar
-- fuera de combate, y la elección es con el selector provisorio, sin la
-- misión del entrenador.
--
-- Publica en el jugador Spec, Ranks y SpecPoints (ver Loadout), CombatUntil
-- (hora del servidor, workspace:GetServerTimeNow, en que sale de combate) y
-- CombatStart (hora en que empezó el combate actual; Fénix revive uno por combate).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpecData = require(ReplicatedStorage.Shared.Data.Specs)
local DamageService = require(script.Parent.DamageService)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

-- Segundos sin hacer ni recibir daño para salir de combate.
local COMBAT_TIMEOUT = 5

local SpecService = {}

local function currentClass(player: Player): string?
	local classId = player:GetAttribute("Class")
	return if typeof(classId) == "string" then classId else nil
end

function SpecService.InCombat(player: Player): boolean
	local untilTime = player:GetAttribute("CombatUntil")
	return typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
end

local function markCombat(player: Player?)
	if player and player.Parent then
		local now = workspace:GetServerTimeNow()
		if not SpecService.InCombat(player) then
			player:SetAttribute("CombatStart", now) -- empieza un combate nuevo
		end
		player:SetAttribute("CombatUntil", now + COMBAT_TIMEOUT)
	end
end

-- Especialización guardada para la clase actual, o nil (también por debajo del
-- nivel 10, que solo pasa al bajar el nivel con la herramienta de desarrollo).
local function currentSpec(player: Player, data: DataService.PlayerData): string?
	if data.Level < Progression.SpecLevel then
		return nil
	end
	local classId = currentClass(player)
	local specId = classId and data.Specs[classId]
	local spec = specId and SpecData.Specs[specId]
	return if spec and spec.Class == classId then specId else nil
end

-- Limpia los rangos guardados de la especialización actual y publica todo.
local function publish(player: Player)
	local data = DataService.Get(player)
	local classId = currentClass(player)
	if not data or not classId then
		return
	end
	local specId = currentSpec(player, data)
	local ranks = {}
	if specId then
		ranks = Loadout.Sanitize(classId, specId, data.Level, data.Ranks[specId])
		data.Ranks[specId] = ranks
	end
	player:SetAttribute("Spec", specId)
	player:SetAttribute("Ranks", HttpService:JSONEncode(ranks))
	player:SetAttribute("SpecPoints", Loadout.FreePoints(classId, specId, data.Level, ranks))
end

local function selectSpec(player: Player, specId: unknown)
	local data = DataService.Get(player)
	local classId = currentClass(player)
	local spec = typeof(specId) == "string" and SpecData.Specs[specId] or nil
	if not data or not classId or not spec or spec.Class ~= classId then
		return
	end
	if data.Level < Progression.SpecLevel or SpecService.InCombat(player) then
		return
	end
	if data.Specs[classId] == spec.Id then
		return
	end
	data.Specs[classId] = spec.Id
	publish(player)
	if spec.Role == "Tank" then
		InventoryService.GiveShield(player)
	end
end

local function raiseRank(player: Player, abilityId: unknown)
	local data = DataService.Get(player)
	local classId = currentClass(player)
	if not data or not classId or typeof(abilityId) ~= "string" then
		return
	end
	local specId = currentSpec(player, data)
	if not specId then
		return
	end
	local ranks = Loadout.Sanitize(classId, specId, data.Level, data.Ranks[specId])
	if not Loadout.CanRaise(classId, specId, data.Level, ranks, abilityId) then
		return
	end
	ranks[abilityId] = Loadout.Rank(classId, specId, data.Level, ranks, abilityId) + 1
	data.Ranks[specId] = ranks
	publish(player)
end

local function resetRanks(player: Player)
	local data = DataService.Get(player)
	if not data or SpecService.InCombat(player) then
		return
	end
	local specId = currentSpec(player, data)
	if specId then
		data.Ranks[specId] = {}
		publish(player)
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Class"):Connect(function()
		publish(player)
	end)
	player:GetAttributeChangedSignal("Level"):Connect(function()
		publish(player)
	end)
end

function SpecService:Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	DataService.OnLoaded(function(player)
		publish(player)
	end)

	DamageService.OnDamaged(function(_target, _dealt, source)
		markCombat(source)
	end)
	DamageService.OnPlayerHurt(function(character)
		markCombat(Players:GetPlayerFromCharacter(character))
	end)

	Remotes.OnServerEvent("SelectSpec", selectSpec)
	Remotes.OnServerEvent("RaiseRank", raiseRank)
	Remotes.OnServerEvent("ResetRanks", resetRanks)
end

return SpecService
