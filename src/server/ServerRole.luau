--!strict
-- Para qué es este servidor. Las mazmorras se juegan en servidores reservados
-- del mismo place (DungeonService: TeleportService:ReserveServer); un servidor
-- reservado tiene PrivateServerId y no tiene dueño (los VIP sí lo tienen).
-- En un servidor de mazmorra no aparecen los mobs del mundo ni sus eventos.

local ServerRole = {}

ServerRole.Dungeon = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

return ServerRole
