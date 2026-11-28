--!strict
-- Cuerpo de clase: cambia las piezas R15 del personaje por las de un modelo de
-- ServerStorage.ClassBodies (nombrado en `Body` de Data/Classes), así la clase se
-- ve con su armadura y conserva las uniones, animaciones, controles y cámara del
-- jugador. Las clases sin `Body` usan el avatar del jugador.

local ServerStorage = game:GetService("ServerStorage")

local ClassBody = {}

-- Ropa y accesorios del avatar que taparían o teñirían la armadura.
local AVATAR_CLASSES = { "Accessory", "Shirt", "Pants", "ShirtGraphic", "BodyColors", "CharacterMesh" }

local function template(bodyId: string): Model?
	local folder = ServerStorage:FindFirstChild("ClassBodies")
	local model = folder and folder:FindFirstChild(bodyId)
	if model and model:IsA("Model") then
		return model
	end
	warn(`[ClassBody] Falta ServerStorage.ClassBodies.{bodyId}; se usa el avatar`)
	return nil
end

-- Pone el cuerpo `bodyId` (o el avatar si es nil). Devuelve false si hay que
-- volver a cargar el personaje para quitar un cuerpo anterior.
function ClassBody.Apply(character: Model, bodyId: string?): boolean
	local current = character:GetAttribute("ClassBody")
	if current == bodyId then
		return true
	end
	if current ~= nil then
		return false
	end
	if not bodyId then
		return true
	end
	local source = template(bodyId)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (source and humanoid) then
		return true
	end
	local sourceHumanoid = source:FindFirstChildOfClass("Humanoid")

	for _, child in character:GetChildren() do
		if table.find(AVATAR_CLASSES, child.ClassName) then
			child:Destroy()
		end
	end
	humanoid.AutomaticScalingEnabled = false
	for _, bodyPart in Enum.BodyPartR15:GetEnumItems() do
		if bodyPart == Enum.BodyPartR15.Unknown or bodyPart == Enum.BodyPartR15.RootPart then
			continue
		end
		local part = source:FindFirstChild(bodyPart.Name)
		if part and part:IsA("BasePart") then
			local clone = part:Clone()
			clone.Anchored = false
			humanoid:ReplaceBodyPartR15(bodyPart, clone)
		end
	end
	if sourceHumanoid then
		humanoid.HipHeight = sourceHumanoid.HipHeight
	end
	character:SetAttribute("ClassBody", bodyId)
	return true
end

return ClassBody
