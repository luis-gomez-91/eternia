--!strict
-- Textos del juego por clave, desde la tabla de localización de Roblox
-- (LocalizationService.Eternia, que Rojo arma desde src/localization/Eternia.csv).
-- Ningún texto que ve el jugador se escribe en el código (PLAN.md, "Idiomas y
-- localización"): se pide con Locale.T("Clave", { arg = valor }).
--
-- La columna Source está en inglés y cada idioma tiene la suya (es). En el
-- cliente se usa el traductor de Roblox para el idioma del jugador, que también
-- trae la traducción automática de los idiomas sin columna; mientras no está
-- listo (o si falla), se busca en la tabla a mano. Los números se muestran con
-- el formato de cada idioma (Locale.Number).

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TABLE_NAME = "Eternia"

type Entry = { Source: string, Values: { [string]: string } }
type Separators = { thousands: string, decimal: string }

local Locale = {}

local entries: { [string]: Entry } = {}
local localTable = LocalizationService:WaitForChild(TABLE_NAME, 10)
if localTable and localTable:IsA("LocalizationTable") then
	for _, entry in localTable:GetEntries() do
		entries[entry.Key] = { Source = entry.Source, Values = entry.Values }
	end
else
	warn(`[Locale] Falta la tabla LocalizationService.{TABLE_NAME}`)
end

local translator: Translator? = nil

-- Separadores de miles y de decimales por idioma (1.000,5 frente a 1,000.5).
-- Los idiomas que no están usan el formato inglés.
local SEPARATORS: { [string]: Separators } = {
	es = { thousands = ".", decimal = "," },
	pt = { thousands = ".", decimal = "," },
	de = { thousands = ".", decimal = "," },
	it = { thousands = ".", decimal = "," },
	id = { thousands = ".", decimal = "," },
	tr = { thousands = ".", decimal = "," },
	fr = { thousands = "\u{202F}", decimal = "," },
}
local DEFAULT_SEPARATORS: Separators = { thousands = ",", decimal = "." }

-- "es-es" → "es".
local function languageOf(localeId: string): string
	return string.lower(string.split(localeId, "-")[1])
end

-- Número con el formato de `localeId`: separador de miles desde 1.000 y hasta
-- `decimals` decimales (por defecto 1), sin ceros de sobra.
local function formatNumber(value: number, localeId: string, decimals: number?): string
	local separators = SEPARATORS[languageOf(localeId)] or DEFAULT_SEPARATORS
	local text = string.format(`%.{decimals or 1}f`, math.abs(value))
	local whole, fraction = string.match(text, "^(%d+)%.?(%d*)$")
	if not whole or not fraction then
		return tostring(value)
	end
	fraction = string.gsub(fraction, "0+$", "")
	local groups = {}
	local first = #whole % 3
	if first > 0 then
		table.insert(groups, string.sub(whole, 1, first))
	end
	for i = first + 1, #whole, 3 do
		table.insert(groups, string.sub(whole, i, i + 2))
	end
	local digits = table.concat(groups, separators.thousands)
	local sign = if value < 0 and (whole ~= "0" or fraction ~= "") then "-" else ""
	return if fraction ~= "" then `{sign}{digits}{separators.decimal}{fraction}` else `{sign}{digits}`
end

-- Argumentos como texto, con los números en el formato del idioma.
local function textArgs(args: { [string]: any }?, localeId: string): { [string]: string }
	local result: { [string]: string } = {}
	for name, value in args or {} do
		result[name] = if typeof(value) == "number" then formatNumber(value, localeId) else tostring(value)
	end
	return result
end

local function format(text: string, args: { [string]: string }): string
	return (string.gsub(text, "{(%w+)}", function(name: string): string?
		return args[name]
	end))
end

-- Busca el texto en la tabla para `localeId` ("es-es", "en-us"...): primero el
-- idioma exacto, después el idioma sin región y, si no hay, Source (inglés).
local function lookup(key: string, localeId: string): string
	local entry = entries[key]
	if not entry then
		return key
	end
	return entry.Values[localeId] or entry.Values[languageOf(localeId)] or entry.Source
end

-- Idioma del jugador. Para probar otro idioma en Studio: atributo "Language"
-- del jugador ("es", "en").
local function localeOf(player: Player?): string
	if player then
		local override = player:GetAttribute("Language")
		if typeof(override) == "string" then
			return override
		end
		return player.LocaleId
	end
	return LocalizationService.RobloxLocaleId
end

-- Texto de `key` con sus argumentos, en el idioma del jugador local (cliente).
function Locale.T(key: string, args: { [string]: any }?): string
	local player = Players.LocalPlayer
	local localeId = localeOf(player)
	-- Los números van ya formateados: FormatByKey los muestra como "10.00".
	local formatted = textArgs(args, localeId)
	local current = translator
	if current and not (player and player:GetAttribute("Language")) then
		local ok, text = pcall(current.FormatByKey, current, key, formatted)
		if ok then
			return text
		end
	end
	return format(lookup(key, localeId), formatted)
end

-- Texto de `key` en el idioma de `player` (para el servidor, p. ej. al expulsar).
function Locale.ForPlayer(player: Player, key: string, args: { [string]: any }?): string
	local localeId = localeOf(player)
	return format(lookup(key, localeId), textArgs(args, localeId))
end

-- Número en el formato del idioma del jugador local (1.000 frente a 1,000), con
-- hasta `decimals` decimales (por defecto 1).
function Locale.Number(value: number, decimals: number?): string
	return formatNumber(value, localeOf(Players.LocalPlayer), decimals)
end

-- Nombre de un enemigo en el idioma del jugador, desde los atributos que pone
-- el servidor (NameKey y, si tiene, Level).
function Locale.EnemyName(model: Instance, withLevel: boolean?): string
	local key = model:GetAttribute("NameKey")
	if typeof(key) ~= "string" then
		return model.Name
	end
	local name = Locale.T(key)
	local level = model:GetAttribute("Level")
	if withLevel ~= false and typeof(level) == "number" then
		return Locale.T("Enemy.NameLevel", { name = name, level = level })
	end
	return name
end

-- Si existe la clave (para textos opcionales).
function Locale.Has(key: string): boolean
	return entries[key] ~= nil
end

-- Cliente: pide el traductor de Roblox para el jugador (espera a la red).
if RunService:IsClient() then
	task.spawn(function()
		local ok, result = pcall(function()
			return LocalizationService:GetTranslatorForPlayerAsync(Players.LocalPlayer)
		end)
		if ok then
			translator = result
		end
	end)
end

return Locale
