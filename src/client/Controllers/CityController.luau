--!strict
-- Ciudadela en el cliente (la geometría la arma ArenaService):
--   * Carteles sobre los lugares (etiqueta "CityPlace"): el nombre (Place.<Id>),
--     en dorado si está abierto y en gris con "Cerrado" si es de adorno.
--   * Portales (etiqueta "CityPortal"): cada jugador los ve encendidos con el
--     acento de su zona desde su nivel; apagados, con "Se abre en Nv X" o
--     "Próximamente" si la zona todavía no existe. El servidor valida el nivel
--     al cruzarlos (WorldService).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(ReplicatedStorage.Shared.Locale)
local World = require(ReplicatedStorage.Shared.Data.World)

local GOLD = Color3.fromRGB(255, 215, 110)
local CLOSED = Color3.fromRGB(190, 190, 195)
local TEXT = Color3.fromRGB(240, 235, 225)
local PORTAL_OFF = Color3.fromRGB(120, 120, 128)
local PORTAL_SIGN_DISTANCE = 70
local PLACE_SIGN_DISTANCE = 120

local player = Players.LocalPlayer

local CityController = {}

-- Portales de los datos por zona.
local portalDefs: { [string]: World.PortalDef } = {}
for _, portalDef in World.CityDef.Portals do
	portalDefs[portalDef.Zone] = portalDef
end

type Sign = { gui: BillboardGui, title: TextLabel, detail: TextLabel }

-- Tamaño: `pixels` fijos de ancho (para que se lea en el teléfono) más
-- `studs` de ancho que crecen al acercarse; siempre 5 a 1. Hasta `distance`
-- studs, para que de lejos los carteles de portales vecinos no se pisen.
local function newSign(adornee: BasePart, height: number, pixels: number, studs: number, distance: number): Sign
	local gui = Instance.new("BillboardGui")
	gui.Name = "CitySign"
	gui.Adornee = adornee
	gui.Size = UDim2.new(studs, pixels, studs / 5, pixels / 5)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = distance
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local function label(y: number, h: number): TextLabel
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromScale(0, y)
		text.Size = UDim2.fromScale(1, h)
		text.Font = Enum.Font.GothamBold
		text.TextScaled = true
		text.TextColor3 = TEXT
		text.TextStrokeTransparency = 0.3
		text.Parent = gui
		return text
	end
	local sign = { gui = gui, title = label(0, 0.58), detail = label(0.6, 0.4) }
	gui.Parent = player:WaitForChild("PlayerGui")
	return sign
end

local function level(): number
	local value = player:GetAttribute("Level")
	return if typeof(value) == "number" then value else 1
end

local portals: { [BasePart]: Sign } = {}

local function paintPortal(gate: BasePart, sign: Sign)
	local portalDef = portalDefs[gate:GetAttribute("Zone") :: string]
	if not portalDef then
		return
	end
	local open = World.PortalOpen(portalDef, level())
	gate.Color = if open then portalDef.Accent else PORTAL_OFF
	gate.Material = if open then Enum.Material.Neon else Enum.Material.Glass
	gate.Transparency = if open then 0.3 else 0.5
	local light = gate:FindFirstChild("PortalLight") :: PointLight?
	if open and not light then
		local newLight = Instance.new("PointLight")
		newLight.Name = "PortalLight"
		newLight.Range = 16
		newLight.Brightness = 1.5
		newLight.Color = portalDef.Accent
		newLight.Parent = gate
	elseif not open and light then
		light:Destroy()
	end
	sign.title.Text = Locale.T(`Zone.{portalDef.Zone}`)
	sign.title.TextColor3 = if open then portalDef.Accent:Lerp(Color3.new(1, 1, 1), 0.35) else CLOSED
	sign.detail.Text = if open
		then ""
		elseif World.PortalBuilt(portalDef) then Locale.T("City.PortalLevel", { level = portalDef.Level })
		else Locale.T("City.Soon")
end

local function addPortal(instance: Instance)
	if not instance:IsA("BasePart") or portals[instance] then
		return
	end
	local sign = newSign(instance, 10.5, 70, 10, PORTAL_SIGN_DISTANCE)
	portals[instance] = sign
	paintPortal(instance, sign)
end

local places: { [BasePart]: Sign } = {}

local function addPlace(instance: Instance)
	if not instance:IsA("BasePart") or places[instance] then
		return
	end
	local id = instance:GetAttribute("Place")
	if typeof(id) ~= "string" then
		return
	end
	local open = instance:GetAttribute("Open") == true
	local sign = newSign(instance, 7, 130, 9, PLACE_SIGN_DISTANCE)
	sign.title.Text = Locale.T(`Place.{id}`)
	sign.title.TextColor3 = if open then GOLD else CLOSED
	sign.detail.Text = if open then "" else Locale.T("City.Closed")
	places[instance] = sign
end

-- Con streaming las partes pueden irse y volver: el cartel va y viene con ellas.
local function track(tag: string, add: (Instance) -> (), signs: { [BasePart]: Sign })
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		local sign = signs[instance :: BasePart]
		if sign then
			sign.gui:Destroy()
			signs[instance :: BasePart] = nil
		end
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end

function CityController:Start()
	track("CityPortal", addPortal, portals)
	track("CityPlace", addPlace, places)
	player:GetAttributeChangedSignal("Level"):Connect(function()
		for gate, sign in portals do
			paintPortal(gate, sign)
		end
	end)
end

return CityController
