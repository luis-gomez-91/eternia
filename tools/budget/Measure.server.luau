-- Presupuesto de piezas por zona (GUIA-VISUAL-TECNICA.md, "Presupuesto por
-- zona"). Se pega entero en `execute_luau` en el servidor de Play (no va en
-- Rojo): cuenta lo que hay en el mundo por zona y las instancias de cada mob.
local World = require(game:GetService("ReplicatedStorage").Shared.Data.World)

local areas = {
	{ Name = "City", Center = World.CityDef.Center, Half = World.CityDef.Radius + 40 },
	{ Name = "Shadowwood", Center = World.Shadowwood.Origin, Half = World.Shadowwood.Half },
	{ Name = "RedSands", Center = World.RedSands.Origin, Half = World.RedSands.Half },
}
local function areaOf(position: Vector3): string
	for _, area in areas do
		local offset = position - area.Center
		if math.abs(offset.X) <= area.Half and math.abs(offset.Z) <= area.Half then
			return area.Name
		end
	end
	return "Outside"
end

local stats = {}
for _, name in { "City", "Shadowwood", "RedSands", "Outside" } do
	stats[name] = { parts = 0, meshes = 0, looks = {}, mobs = 0, mobInstances = 0, lights = 0, emitters = 0 }
end
local enemies = workspace:FindFirstChild("Enemies")
for _, descendant in workspace:GetDescendants() do
	if enemies and descendant:IsDescendantOf(enemies) then
		continue
	end
	if descendant:IsA("BasePart") and not descendant:IsA("Terrain") then
		local s = stats[areaOf(descendant.Position)]
		s.parts += 1
		if descendant:IsA("MeshPart") then
			s.meshes += 1
			s.looks[descendant.MeshId .. "|" .. descendant.TextureID] = true
		end
	elseif descendant:IsA("Light") or descendant:IsA("ParticleEmitter") then
		local part = descendant:FindFirstAncestorWhichIsA("BasePart")
		local s = stats[if part then areaOf(part.Position) else "Outside"]
		if descendant:IsA("Light") then
			s.lights += 1
		else
			s.emitters += 1
		end
	end
end
local perMob = {}
for _, mob in if enemies then enemies:GetChildren() else {} do
	local s = stats[areaOf(mob:GetPivot().Position)]
	local count = #mob:GetDescendants()
	s.mobs += 1
	s.mobInstances += count
	perMob[mob:GetAttribute("MobId") or mob.Name] = count
end

local lines = {}
for _, name in { "City", "Shadowwood", "RedSands", "Outside" } do
	local s = stats[name]
	local looks = 0
	for _ in s.looks do
		looks += 1
	end
	table.insert(
		lines,
		string.format(
			"%s: piezas %d (mallas %d, malla+textura distintas %d), luces %d, emisores %d, mobs %d (%d instancias)",
			name,
			s.parts,
			s.meshes,
			looks,
			s.lights,
			s.emitters,
			s.mobs,
			s.mobInstances
		)
	)
end
local mobs = {}
for id, count in perMob do
	table.insert(mobs, `{id} {count}`)
end
table.sort(mobs)
table.insert(lines, "Instancias por mob: " .. table.concat(mobs, ", "))
return table.concat(lines, "\n")
