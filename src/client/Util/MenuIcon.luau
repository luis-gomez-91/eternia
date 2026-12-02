--!strict
-- Botón de menú con solo ícono (mochila, opciones, habilidades, ciudad, grupo):
-- redondo de 44 px, en una fila arriba (a la derecha en PC; centrada en móvil,
-- donde la derecha es de los botones de combate). En PC lleva la tecla como
-- pista pequeña en la esquina; en pantallas táctiles, nada. El texto largo
-- ("Mochila (I)") ya no va en el botón.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Shared.Data.UiIcons)

local DARK = Color3.fromRGB(18, 20, 28)
local GLYPH = Color3.fromRGB(242, 234, 214)

local MenuIcon = {}

-- Convierte `toggle` en el botón de ícono `name` (un Id de UiIcons.MenuOrder).
-- Devuelve la función que pone la tecla de la pista (nil o "" la esconde).
function MenuIcon.Apply(toggle: TextButton, name: string, touch: boolean): (string?) -> ()
	local size = UiIcons.MenuSize
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = if touch
		then UDim2.new(0.5, UiIcons.MenuCenteredOffset(name), 0, UiIcons.MenuMargin)
		else UDim2.new(1, -UiIcons.MenuOffset(name), 0, UiIcons.MenuMargin)
	toggle.Size = UDim2.fromOffset(size, size)
	toggle.BackgroundColor3 = DARK
	toggle.BackgroundTransparency = 0.25
	toggle.Text = ""
	toggle.AutoButtonColor = true
	for _, child in toggle:GetChildren() do
		if child:IsA("UICorner") then
			child:Destroy()
		end
	end
	Instance.new("UICorner", toggle).CornerRadius = UDim.new(0.5, 0)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.6
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = toggle

	-- Glifo plano de una sola tinta (PNG blanco con transparencia, se tiñe aquí).
	local image = Instance.new("ImageLabel")
	image.Name = "Icon"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.62, 0.62)
	image.Image = UiIcons[name]
	image.ImageColor3 = GLYPH
	image.ScaleType = Enum.ScaleType.Fit
	-- Encima del fondo del botón (los paneles usan ZIndexBehavior.Global).
	image.ZIndex = toggle.ZIndex + 1
	image.Parent = toggle

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(1, 1)
	hint.Position = UDim2.new(1, 2, 1, 2)
	hint.Size = UDim2.fromOffset(16, 16)
	hint.BackgroundColor3 = DARK
	hint.BackgroundTransparency = 0.1
	hint.Font = Enum.Font.GothamBold
	hint.TextSize = 11
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.Visible = false
	hint.ZIndex = toggle.ZIndex + 2
	hint.Parent = toggle
	Instance.new("UICorner", hint).CornerRadius = UDim.new(0.5, 0)

	return function(key: string?)
		hint.Text = key or ""
		hint.Visible = not touch and key ~= nil and key ~= ""
	end
end

return MenuIcon
