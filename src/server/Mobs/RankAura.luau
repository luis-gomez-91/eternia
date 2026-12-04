--!strict
-- Aura suave de los mobs Épicos y Legendarios (GUIA-VISUAL.md, "Enemigos"): luz
-- y chispas lentas del color de su rango.

local RankAura = {}

function RankAura.Attach(root: BasePart, color: Color3, scale: number)
	local light = Instance.new("PointLight")
	light.Name = "RankLight"
	light.Color = color
	light.Brightness = 1.2
	light.Range = 10 * scale
	light.Shadows = false
	light.Parent = root

	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "RankSparks"
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission = 0.6
	sparks.Rate = 9
	sparks.Lifetime = NumberRange.new(1.2, 1.8)
	sparks.Speed = NumberRange.new(1, 2)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.SpreadAngle = Vector2.new(25, 25)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.45 * scale),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Transparency = NumberSequence.new(0.3)
	sparks.LockedToPart = false
	sparks.Parent = root
end

return RankAura
