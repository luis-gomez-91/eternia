--!strict
-- Le dice al Poser qué postura de combate (Data/Stances) lleva cada jugador,
-- según su clase y lo que tiene puesto. Es solo visual.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stances = require(ReplicatedStorage.Shared.Data.Stances)
local Poser = require(script.Parent.Parent.Feedback.Poser)

local StanceController = {}

local function refresh(player: Player)
	local character = player.Character
	if not character then
		return
	end
	-- Los cuerpos de los sets tienen las manos giradas: ahí, la animación normal.
	local plain = player:GetAttribute("AppearanceSet") == nil
	Poser.SetStance(
		character,
		if plain then Stances.Of(player:GetAttribute("Class"), player:GetAttribute("GearLook")) else nil
	)
end

local function onPlayer(player: Player)
	for _, name in { "Class", "GearLook", "AppearanceSet" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			refresh(player)
		end)
	end
	player.CharacterAdded:Connect(function()
		refresh(player)
	end)
	refresh(player)
end

function StanceController:Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return StanceController
