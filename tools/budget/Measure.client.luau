-- Lo que llega al cliente con el streaming donde está parado el personaje
-- (GUIA-VISUAL-TECNICA.md, "Presupuesto por zona"). Se pega en `execute_luau`
-- en el cliente de Play unos 8 s después de llegar al lugar.
local instances, parts = 0, 0
for _, descendant in workspace:GetDescendants() do
	instances += 1
	if descendant:IsA("BasePart") then
		parts += 1
	end
end
local enemies = workspace:FindFirstChild("Enemies")
return string.format(
	"En el cliente: instancias %d, piezas %d, mobs %d (%d instancias)",
	instances,
	parts,
	if enemies then #enemies:GetChildren() else 0,
	if enemies then #enemies:GetDescendants() else 0
)
