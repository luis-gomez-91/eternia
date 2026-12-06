--!strict
-- Mapas de las zonas (minimapa y mapa grande, MapController): una vista desde
-- arriba por zona, con el norte (-Z) hacia arriba. `Center` (x, z) y `Size`
-- (lado en studs) dicen qué parte del mundo cubre la imagen. Se rehacen con
-- assets/ui/maps (capture.luau y make_maps.py) si cambia el terreno.

local Dungeons = require(script.Parent.Dungeons)
local Npcs = require(script.Parent.Npcs)
local Quests = require(script.Parent.Quests)
local World = require(script.Parent.World)

export type MapDef = {
	Image: string,
	Center: Vector2,
	Size: number,
	-- Mazmorra de cueva: el mapa se dibuja con sus datos (sin imagen) desde el
	-- origen de la partida.
	Cave: Dungeons.DungeonDef?,
	Origin: Vector3?,
}

export type PointKind = "Campfire" | "Portal" | "Dungeon" | "Place"
export type Point = { Kind: PointKind, Position: Vector3, Name: string? } -- Name: clave del texto

local Maps = {}

Maps.ImageSize = 512 -- píxeles de lado de cada imagen

local function flat(position: Vector3): Vector2
	return Vector2.new(position.X, position.Z)
end

Maps.Zones = {
	Shadowwood = { Image = "rbxassetid://82262994494907", Center = flat(World.Shadowwood.Origin), Size = 720 },
	RedSands = { Image = "rbxassetid://115047189577558", Center = flat(World.RedSands.Origin), Size = 860 },
	[World.City] = {
		Image = "rbxassetid://128188297653117",
		Center = flat(World.CityDef.Center) + Vector2.new(0, 15),
		Size = 400,
	},
} :: { [string]: MapDef }

local caveMaps: { [string]: MapDef } = {}

-- Mapa de una mazmorra de cueva en su partida (origen en el mundo).
function Maps.Cave(def: Dungeons.DungeonDef, origin: Vector3): MapDef
	local key = `{def.Id}@{origin}`
	local cached = caveMaps[key]
	if cached then
		return cached
	end
	local min, max = Dungeons.Bounds(def, 6)
	local middle = (min + max) / 2
	local map: MapDef = {
		Image = "",
		Center = Vector2.new(origin.X, origin.Z) + middle,
		Size = math.max(max.X - min.X, max.Y - min.Y),
		Cave = def,
		Origin = origin,
	}
	caveMaps[key] = map
	return map
end

-- Lugar de un punto del mundo en la imagen: de (0, 0), arriba a la izquierda, a (1, 1).
function Maps.ToImage(map: MapDef, position: Vector3): Vector2
	return (flat(position) - map.Center) / map.Size + Vector2.new(0.5, 0.5)
end

-- Lugares fijos de la zona que se marcan en el mapa.
function Maps.Points(zone: string): { Point }
	local points: { Point } = {}
	if zone == World.City then
		for _, portal in World.CityDef.Portals do
			if World.PortalBuilt(portal) then
				table.insert(points, { Kind = "Portal", Position = portal.Position, Name = `Zone.{portal.Zone}` })
			end
		end
		for _, place in World.CityDef.Places do
			if place.Open then
				table.insert(points, { Kind = "Place", Position = place.Position, Name = `Place.{place.Id}` })
			end
		end
		return points
	end
	for _, zoneDef in World.Zones do
		if zoneDef.Id == zone then
			for _, subarea in zoneDef.Subareas do
				table.insert(points, { Kind = "Campfire", Position = subarea.Campfire })
				for _, campfire in subarea.ExtraCampfires or {} do
					table.insert(points, { Kind = "Campfire", Position = campfire })
				end
			end
		end
	end
	local door = if zone == "Shadowwood"
		then World.Shadowwood.DungeonDoor
		elseif zone == "RedSands" then World.RedSands.Gate
		else nil
	if door then
		table.insert(points, { Kind = "Dungeon", Position = door })
	end
	return points
end

-- Adónde hay que ir por un encargo aceptado: los sitios de su objetivo en curso
-- o, si ya está, dónde se entrega.
function Maps.QuestTargets(def: Quests.QuestDef, progress: Quests.Progress): { Vector3 }
	local objective = def.Objectives[progress.Step]
	if not objective then
		local npc = def.TurnIn and Npcs.ById[def.TurnIn]
		return { if npc then npc.Position else World.Subareas[def.Subarea].Board }
	end
	local targets: { Vector3 } = {}
	if objective.Points then
		for index, point in objective.Points do
			if not (progress.Marks and progress.Marks[tostring(index)]) then
				table.insert(targets, point)
			end
		end
	elseif objective.Route then
		table.insert(targets, objective.Route[1])
	elseif objective.Mob then
		for id, subarea in World.Subareas do
			if objective.Subarea == nil or objective.Subarea == id then
				for _, spawn in subarea.Spawns do
					if spawn.Mob == objective.Mob then
						table.insert(targets, spawn.Position)
					end
				end
			end
		end
	end
	return targets
end

return Maps
