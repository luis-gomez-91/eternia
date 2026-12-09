-- Arranca los pilotos de tools/travel en un LocalScript de verdad (los hilos
-- que lanza execute_luau se pausan entre llamadas y el reloj sigue). Se
-- activan poniendo un atributo en el jugador (JSON):
--   "TravelJobs": { Jobs = { { subárea, nivel } }, Kills = n, Limit = s } (vuelta por mob)
--   "RankJobs": { Jobs = { { subárea, nivel, mob, rango, rasgos? } }, Tries = n } (pelea de rangos)
--   "PlayJobs": { Minutes = máximo, Events = { minuto, ... }, Resume = true?, Zone = "RedSands"? } (recorrido de la banda)
-- Ver README.md.
local player = game:GetService("Players").LocalPlayer
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local function request(name: string): any?
	local text = player:GetAttribute(name)
	if typeof(text) ~= "string" or text == "" then
		return nil
	end
	return Http:JSONDecode(text)
end

player:GetAttributeChangedSignal("TravelJobs"):Connect(function()
	local jobs = request("TravelJobs")
	if jobs then
		require(RS.Shared:WaitForChild("TravelClient")).Run(jobs.Jobs, jobs.Kills, jobs.Limit)
	end
end)

player:GetAttributeChangedSignal("PlayJobs"):Connect(function()
	local jobs = request("PlayJobs")
	if jobs then
		require(RS.Shared:WaitForChild("PlayClient")).Run(jobs.Minutes, jobs.Events or {}, jobs.Resume, jobs.Zone)
	end
end)

player:GetAttributeChangedSignal("RankJobs"):Connect(function()
	local jobs = request("RankJobs")
	if jobs then
		require(RS.Shared:WaitForChild("RankClient")).Run(jobs.Jobs, jobs.Tries)
	end
end)
