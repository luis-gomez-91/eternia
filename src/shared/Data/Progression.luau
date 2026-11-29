--!strict
-- Niveles y XP como datos. Ver PLAN.md, "Curva de XP".
-- XP para pasar del nivel n al siguiente = 100 × n^1.8, redondeado.

local Progression = {}

Progression.MaxLevel = 50

-- Un mob que está esta cantidad de niveles (o más) por debajo del jugador es
-- gris: muy fácil y sin XP (PLAN.md, "Mobs con nivel visible y color").
Progression.GrayLevelGap = 5

-- XP que falta para pasar de `level` al siguiente (0 en el nivel máximo).
function Progression.XpToNext(level: number): number
	if level >= Progression.MaxLevel then
		return 0
	end
	return math.round(100 * level ^ 1.8)
end

-- XP que da matar un mob de `mobLevel` con `baseXp` (campo `XP` de Data/Mobs)
-- a un jugador de `playerLevel`.
function Progression.KillXp(baseXp: number, mobLevel: number, playerLevel: number): number
	if playerLevel - mobLevel >= Progression.GrayLevelGap then
		return 0
	end
	return baseXp
end

return Progression
