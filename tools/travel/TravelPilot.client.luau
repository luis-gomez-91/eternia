-- Arranca el medidor de la vuelta por mob en un LocalScript de verdad (los
-- hilos que lanza execute_luau se pausan entre llamadas y el reloj sigue). Se
-- activa poniendo en el jugador el atributo "TravelJobs" (JSON:
-- { Jobs = { { subárea, nivel } }, Kills = n, Limit = s }). Ver README.md.
local player = game:GetService("Players").LocalPlayer
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

player:GetAttributeChangedSignal("TravelJobs"):Connect(function()
	local text = player:GetAttribute("TravelJobs")
	if typeof(text) ~= "string" or text == "" then
		return
	end
	local request = Http:JSONDecode(text)
	require(RS.Shared:WaitForChild("TravelClient")).Run(request.Jobs, request.Kills, request.Limit)
end)
