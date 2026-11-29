--!strict
-- Estados de control que se ven en los enemigos (server/Combat/Status):
-- ralentizado con un tinte celeste suave y congelado con una capa de hielo
-- marcada. Lee los atributos SlowUntil y FrozenUntil del modelo.
-- Roblox dibuja como mucho 31 Highlight a la vez: solo existen mientras dura
-- el estado.

local CollectionService = game:GetService("CollectionService")

local ICE = Color3.fromRGB(160, 225, 255)
local SLOW_FILL = 0.8
local FROZEN_FILL = 0.35
local CHECK_INTERVAL = 0.15

local StatusController = {}

local function untilOf(model: Instance, attribute: string): number
	local value = model:GetAttribute(attribute)
	return if typeof(value) == "number" then value else 0
end

local function update(model: Instance, now: number)
	local frozen = untilOf(model, "FrozenUntil") > now
	local slowed = not frozen and untilOf(model, "SlowUntil") > now
	local highlight = model:FindFirstChild("StatusHighlight")
	if not frozen and not slowed then
		if highlight then
			highlight:Destroy()
		end
		return
	end
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "StatusHighlight"
		h.FillColor = ICE
		h.OutlineColor = ICE
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		highlight = h
	end
	local h = highlight :: Highlight
	h.FillTransparency = if frozen then FROZEN_FILL else SLOW_FILL
	h.OutlineTransparency = if frozen then 0 else 1
end

function StatusController:Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			local now = workspace:GetServerTimeNow()
			for _, model in CollectionService:GetTagged("Enemy") do
				if
					model:GetAttribute("SlowUntil")
					or model:GetAttribute("FrozenUntil")
					or model:FindFirstChild("StatusHighlight")
				then
					update(model, now)
				end
			end
		end
	end)
end

return StatusController
