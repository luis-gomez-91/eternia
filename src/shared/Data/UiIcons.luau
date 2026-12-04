--!strict
-- Glifos planos de los botones de la interfaz (assets/ui/uploaded.json): PNG blanco
-- con transparencia de 256 px, subidos como Image y teñidos desde el código. Cambiar uno es cambiar su ID. El texto de cada botón sigue en
-- Eternia.csv, para la ayuda y la accesibilidad.

local UiIcons = {
	Attack = "rbxassetid://75198670844207",
	Backpack = "rbxassetid://101881399624547",
	City = "rbxassetid://111163537935608",
	Dodge = "rbxassetid://123098511129346",
	Jump = "rbxassetid://70550194073690",
	Map = "rbxassetid://87148996336825",
	Options = "rbxassetid://81062517201365",
	Party = "rbxassetid://92762308433015",
	Skills = "rbxassetid://103343740129633",
	SwapTarget = "rbxassetid://119189402353525",
}

-- Los botones de menú van en una sola fila arriba a la derecha, de derecha a izquierda
-- (primero los que más se usan; Ciudad al final, porque se esconde en la ciudad).
UiIcons.MenuOrder = { "Backpack", "Skills", "Party", "Options", "Map", "City" }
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

return UiIcons
