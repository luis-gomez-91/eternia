-- Captura los mapas (Data/Maps) desde Studio: correr en Play, en el servidor
-- (execute_luau). Lanza un rayo vertical por píxel y escribe color, altura y
-- tipo en el registro local de Studio; después, make_maps.py arma los PNG.
-- Centro y lado de cada mapa: los mismos de Data/Maps.
local N = 512
local CHUNK = 800 -- el registro corta las líneas de más de ~1.000 caracteres
local Maps = require(game.ReplicatedStorage.Shared.Data.Maps)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false
local ignored = game:GetService("CollectionService"):GetTagged("Enemy")
for _, player in game.Players:GetPlayers() do
	table.insert(ignored, player.Character)
end
params.FilterDescendantsInstances = ignored

local down = Vector3.new(0, -420, 0)
for zone, map in Maps.Zones do
	local step = map.Size / N
	for y = 0, N - 1 do
		local row = table.create(N)
		for x = 0, N - 1 do
			local px = map.Center.X - map.Size / 2 + (x + 0.5) * step
			local pz = map.Center.Y - map.Size / 2 + (y + 0.5) * step
			local hit = workspace:Raycast(Vector3.new(px, 300, pz), down, params)
			local tries = 0
			while hit and hit.Instance ~= workspace.Terrain and hit.Instance.Transparency > 0.6 and tries < 6 do
				tries += 1 -- piezas invisibles
				hit = workspace:Raycast(hit.Position - Vector3.new(0, 0.05, 0), down, params)
			end
			-- Tipo: 0 suelo, 1 agua, 2 pieza, 3 vacío.
			local kind, color, height = 3, Color3.new(), 0
			if hit then
				height = hit.Position.Y
				if hit.Instance ~= workspace.Terrain then
					kind, color = 2, hit.Instance.Color
				elseif hit.Material == Enum.Material.Water then
					kind = 1
				else
					kind, color = 0, workspace.Terrain:GetMaterialColor(hit.Material)
				end
			end
			row[x + 1] = string.format(
				"%02x%02x%02x%03x%x",
				math.round(color.R * 255),
				math.round(color.G * 255),
				math.round(color.B * 255),
				math.clamp(math.round((height + 60) * 10), 0, 4095),
				kind
			)
		end
		local text = table.concat(row)
		for k = 0, math.ceil(#text / CHUNK) - 1 do
			print(`MAPROW {zone} {y} {k} {string.sub(text, k * CHUNK + 1, (k + 1) * CHUNK)}`)
		end
		if y % 8 == 0 then
			task.wait()
		end
	end
	print(`MAPEND {zone} {N}`)
end
