--!strict
-- Textos del juego por clave, desde la tabla de localización de Roblox
-- (LocalizationService.Eternia, que Rojo arma desde src/localization/Eternia.csv).
-- Ningún texto que ve el jugador se escribe en el código (PLAN.md, "Idiomas y
-- localización"): se pide con Locale.T("Clave", { arg = valor }).
--
-- La columna Source está en inglés y cada idioma tiene la suya (es). En el
-- cliente se usa el traductor de Roblox para el idioma del jugador, que también
-- trae la traducción automática de los idiomas sin columna; mientras no está
-- listo (o si falla), se busca en la tabla a mano.

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TABLE_NAME = "Eternia"

type Entry = { Source: string, Values: { [string]: string } }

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

local function format(text: string, args: { [string]: any }?): string
	if not args then
		return text
	end
	return (
		string.gsub(text, "{(%w+)}", function(name: string): string?
			local value = args[name]
			return if value ~= nil then tostring(value) else nil
		end)
	)
end

-- Busca el texto en la tabla para `localeId` ("es-es", "en-us"...): primero el
-- idioma exacto, después el idioma sin región y, si no hay, Source (inglés).
local function lookup(key: string, localeId: string): string
	local entry = entries[key]
	if not entry then
		return key
	end
	local language = string.lower(string.split(localeId, "-")[1])
	return entry.Values[localeId] or entry.Values[language] or entry.Source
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
	local current = translator
	if current and not (player and player:GetAttribute("Language")) then
		-- FormatByKey muestra los números con decimales ("10.00"): van como texto.
		local textArgs: { [string]: string } = {}
		for name, value in args or {} do
			textArgs[name] = tostring(value)
		end
		local ok, text = pcall(current.FormatByKey, current, key, textArgs)
		if ok then
			return text
		end
	end
	return format(lookup(key, localeOf(player)), args)
end

-- Texto de `key` en el idioma de `player` (para el servidor, p. ej. al expulsar).
function Locale.ForPlayer(player: Player, key: string, args: { [string]: any }?): string
	return format(lookup(key, localeOf(player)), args)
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
