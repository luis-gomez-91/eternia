--!strict
-- Buscador de grupo en el cliente (el servidor, FinderService, valida todo):
--   * Diálogo de la Vigía Sela (lo abre NpcController con `Show`): rol, cuántos
--     esperan por rol, entrar a la cola de una mazmorra en normal o difícil, salir,
--     actualizar, y la espera por abandonar si la hay.
--   * Marca arriba al centro mientras se espera (FinderSync): mazmorra, modo, rol
--     y tiempo en la cola.
-- El aviso de grupo encontrado llega por ZoneNotice (ZoneController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local FeedbackController = require(script.Parent.FeedbackController)
local Dialogue = require(script.Parent.Parent.Util.Dialogue)
local TargetFrameController = require(script.Parent.TargetFrameController)

local TOUCH = UserInputService.TouchEnabled
local DARK = Color3.fromRGB(25, 25, 30)
local TEXT = Color3.fromRGB(240, 235, 225)
local GOLD = Color3.fromRGB(255, 205, 60)

local player = Players.LocalPlayer

type Status = {
	Queued: boolean,
	BanLeft: number,
	Role: string,
	Dungeon: string?,
	Mode: string?,
	Since: number?,
	Bonus: boolean?,
	Traveling: boolean?,
	Counts: { [string]: number }?,
}

local FinderController = {}

local status: Status? = nil
local tag: TextLabel

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function roleName(role: string): string
	return Locale.T(`Finder.Role.{role}`)
end

local function counts(value: { [string]: number }?): string
	local c = value or {}
	return Locale.T("Finder.Counts", {
		tank = c.Tank or 0,
		healer = c.Healer or 0,
		damage = c.Damage or 0,
	})
end

-- Marca de espera ---------------------------------------------------------------------

local function paintTag()
	local current = status
	if not current or not current.Queued or not current.Dungeon then
		tag.Visible = false
		return
	end
	tag.Visible = true
	if current.Traveling then
		tag.Text = Locale.T("Finder.Found")
		return
	end
	local waited = os.time() - (current.Since or os.time())
	tag.Text = Locale.T("Finder.Tag", {
		dungeon = Locale.T(`Dungeon.{current.Dungeon}`),
		mode = Locale.T(`Dungeon.Mode.{current.Mode}`),
		role = roleName(current.Role),
		time = clock(waited),
	})
end

local function onSync(value: unknown)
	status = if typeof(value) == "table" then value :: Status else nil
	paintTag()
end

-- Diálogo -------------------------------------------------------------------------------

local function fetch(): Status?
	local ok, success, result = pcall(function()
		return Remotes.Function("FinderAction"):InvokeServer("Status")
	end)
	if ok and success == true and typeof(result) == "table" then
		return result :: Status
	end
	return nil
end

-- Muestra el diálogo del buscador con `title`; `back` vuelve al diálogo del NPC.
function FinderController.Show(title: string, back: () -> (), message: string?)
	local current = fetch() or status
	local lines: { string } = {}
	if message then
		table.insert(lines, message)
	end
	if current then
		status = current
		paintTag()
		table.insert(lines, Locale.T("Finder.Role", { role = roleName(current.Role) }))
		if current.Queued and current.Dungeon then
			table.insert(
				lines,
				Locale.T("Finder.Waiting", {
					dungeon = Locale.T(`Dungeon.{current.Dungeon}`),
					mode = Locale.T(`Dungeon.Mode.{current.Mode}`),
					time = clock(os.time() - (current.Since or os.time())),
				})
			)
			table.insert(lines, counts(current.Counts))
			if current.Bonus then
				table.insert(lines, `<font color="#{GOLD:ToHex()}">{Locale.T("Finder.BonusOn")}</font>`)
			end
		else
			table.insert(lines, Locale.T("Finder.Intro"))
			if current.BanLeft > 0 then
				table.insert(lines, Locale.T("Finder.Banned", { time = clock(current.BanLeft) }))
			end
		end
	end
	local buttons: { Dialogue.Button } = {}
	local function again(text: string?)
		FinderController.Show(title, back, text)
	end
	if current and current.Queued then
		if not current.Traveling then
			table.insert(buttons, {
				Text = Locale.T("Finder.Leave"),
				OnClick = function()
					FeedbackController.PlayUi("Click")
					pcall(function()
						Remotes.Function("FinderAction"):InvokeServer("Leave")
					end)
					again(Locale.T("Finder.Left"))
				end,
			})
		end
	else
		local ids = {}
		for id in Dungeons.ById do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			local def = Dungeons.ById[id]
			for _, mode in { "Normal", "Hard" } :: { Dungeons.Mode } do
				table.insert(buttons, {
					Text = Locale.T("Finder.Join", {
						dungeon = Locale.T(`Dungeon.{id}`),
						mode = Locale.T(`Dungeon.Mode.{mode}`),
						level = def.MinLevel[mode],
					}),
					OnClick = function()
						FeedbackController.PlayUi("Click")
						local ok, success, reason = pcall(function()
							return Remotes.Function("FinderAction"):InvokeServer("Join", id, mode)
						end)
						if ok and success == true then
							again(Locale.T("Finder.Joined"))
						else
							FeedbackController.PlayUi("Error")
							local key = if ok and typeof(reason) == "string" then reason else "Invalid"
							again(Locale.T(`Finder.Error.{key}`, { level = def.MinLevel[mode] }))
						end
					end,
				})
			end
		end
	end
	table.insert(buttons, {
		Text = Locale.T("Finder.Refresh"),
		OnClick = function()
			FeedbackController.PlayUi("Click")
			again()
		end,
	})
	table.insert(buttons, {
		Text = Locale.T("Quest.Back"),
		OnClick = function()
			FeedbackController.PlayUi("Click")
			back()
		end,
	})
	Dialogue.Show(title, table.concat(lines, "\n"), buttons)
end

function FinderController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Finder"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")

	tag = Instance.new("TextLabel")
	tag.Name = "QueueTag"
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Position = UDim2.new(0.5, 0, 0, TargetFrameController.Bottom) -- debajo del marco del objetivo
	tag.Size = UDim2.fromOffset(if TOUCH then 230 else 320, if TOUCH then 22 else 26)
	tag.BackgroundColor3 = DARK
	tag.BackgroundTransparency = 0.35
	tag.Font = Enum.Font.GothamBold
	tag.TextSize = if TOUCH then 12 else 14
	tag.TextColor3 = TEXT
	tag.TextScaled = false
	tag.Visible = false
	tag.Parent = gui
	Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 8)

	Remotes.Event("FinderSync").OnClientEvent:Connect(onSync)
	-- El tiempo en la cola corre en pantalla entre aviso y aviso del servidor.
	task.spawn(function()
		while true do
			task.wait(1)
			if status and status.Queued then
				paintTag()
			end
		end
	end)
end

return FinderController
