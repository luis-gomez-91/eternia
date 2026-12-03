--!strict
-- Objetos de escenario de la Ciudadela, el Bosque Sombrío y la Guarida de Raíz
-- Negra (tarea 15): modelos de Meshy desde los conceptos de assets/concepts/zone1,
-- ya a su tamaño de juego en ServerStorage.ZoneProps (Rojo no maneja
-- ServerStorage: viven en el place, igual que ClaroProps, con la colisión de las
-- piezas sólidas en caja (`CollisionFidelity` no se escribe en juego); ids en
-- assets/models/zone1/uploaded.json). Si el place no los tiene, quien los pide
-- recibe nil y deja su versión en bloques.

local ServerStorage = game:GetService("ServerStorage")

-- Qué piezas se pisan (caja de colisión simple) y cuáles son solo decorado.
local SOLID = {
	Fountain = true,
	MarketStall = true,
	Bench = true,
	Forge = true,
	Brazier = true,
	LootCrates = true,
	Palisade = true,
	MossColumn = true,
	RuneStone = true,
	GoblinTotem = true,
	RootPillar = true,
	LampPost = true,
	-- Edificios de la ciudad y escenario de las Arenas Rojas y la Tumba: modelos
	-- de la generación de mallas de Studio (sin Meshy, 2 dic 2026). El arco, la
	-- palmera, la carpa y la telaraña son decorado que se atraviesa.
	House = true,
	Tavern = true,
	WatchTower = true,
	Obelisk = true,
	RedSpire = true,
	Sarcophagus = true,
	TombPillar = true,
	JackalStatue = true,
	CanopicJar = true,
	-- Escenario de la pasada visual de las zonas 1 y 2 (3 dic 2026): casas,
	-- columnas, muros, carreta, lápidas, troncos y el aserradero. El puente, el
	-- árbol gigante, el trigo, los huesos y los portales de las mazmorras se
	-- atraviesan (ArenaService les pone paredes invisibles donde hace falta).
	AdobeHouse = true,
	SandColumn = true,
	FallenColumn = true,
	SandWall = true,
	StoneWall = true,
	Wagon = true,
	Gravestone = true,
	HayBale = true,
	MossyLog = true,
	LogPile = true,
	SawTable = true,
	Stump = true,
}

local ZoneProps = {}

function ZoneProps.Has(name: string): boolean
	local folder = ServerStorage:FindFirstChild("ZoneProps")
	local template = folder and folder:FindFirstChild(name)
	return template ~= nil and template:IsA("Model")
end

-- Tamaño de juego del modelo (su caja), o nil si el place no lo tiene.
function ZoneProps.Size(name: string): Vector3?
	local folder = ServerStorage:FindFirstChild("ZoneProps")
	local template = folder and folder:FindFirstChild(name)
	if not template or not template:IsA("Model") then
		return nil
	end
	local _, size = template:GetBoundingBox()
	return size
end

-- Modelo apoyado en el suelo: `cframe` es el centro de su base (el frente del
-- modelo mira hacia -Z de `cframe`, como cualquier cosa de Roblox); `scale`
-- lo agranda o achica respecto de su tamaño de juego.
function ZoneProps.Place(name: string, cframe: CFrame, parent: Instance, scale: number?): Model?
	local folder = ServerStorage:FindFirstChild("ZoneProps")
	local template = folder and folder:FindFirstChild(name)
	if not template or not template:IsA("Model") then
		return nil
	end
	local model = template:Clone()
	if scale and scale ~= 1 then
		model:ScaleTo(model:GetScale() * scale)
	end
	local solid = SOLID[name] == true
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = solid
			part.CanQuery = solid
			part.CastShadow = true
		end
	end
	local box, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	model:PivotTo(cframe * CFrame.new(0, lift, 0))
	model.Parent = parent
	return model
end

return ZoneProps
