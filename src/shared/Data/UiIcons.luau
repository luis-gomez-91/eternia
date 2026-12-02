--!strict
-- Íconos de los botones de la interfaz (assets/ui/uploaded.json): 256 px, subidos
-- como Image. Cambiar uno es cambiar su ID. El texto de cada botón sigue en
-- Eternia.csv, para la ayuda y la accesibilidad.

local UiIcons = {
	Attack = "rbxassetid://79046882967809",
	Backpack = "rbxassetid://86747559162851",
	City = "rbxassetid://93195236889995",
	Dodge = "rbxassetid://92746274516540",
	Jump = "rbxassetid://105630836610474",
	Options = "rbxassetid://120880554562904",
	Party = "rbxassetid://73362721961729",
	Skills = "rbxassetid://117926148642162",
	SwapTarget = "rbxassetid://139091318327815",
}

-- Los botones de menú van en una sola fila arriba a la derecha, de derecha a izquierda.
UiIcons.MenuOrder = { "Backpack", "Options", "Skills", "Party", "City" }
UiIcons.MenuSize = 44 -- mínimo cómodo para el dedo
UiIcons.MenuGap = 8
UiIcons.MenuMargin = 12

-- Lugar del botón `name` en la fila (1 = el de más a la derecha).
local function menuIndex(name: string): number
	local index = table.find(UiIcons.MenuOrder, name)
	assert(index, `{name}: no es un botón de menú`)
	return index
end

-- Posición (esquina superior derecha del botón, desde el borde derecho) del botón `name`.
function UiIcons.MenuOffset(name: string): number
	return UiIcons.MenuMargin + (menuIndex(name) - 1) * (UiIcons.MenuSize + UiIcons.MenuGap)
end

-- Lo mismo con la fila centrada en la pantalla (móvil: a la derecha están los
-- botones de combate): desplazamiento horizontal de la esquina derecha del botón
-- desde el centro de la pantalla.
function UiIcons.MenuCenteredOffset(name: string): number
	local count = #UiIcons.MenuOrder
	local width = count * UiIcons.MenuSize + (count - 1) * UiIcons.MenuGap
	return width / 2 - (menuIndex(name) - 1) * (UiIcons.MenuSize + UiIcons.MenuGap)
end

return UiIcons
