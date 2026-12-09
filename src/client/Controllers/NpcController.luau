--!strict
-- NPCs en el cliente (el cuerpo lo arma ArenaService con la etiqueta "Npc";
-- los datos están en Data/Npcs):
--   * Cartel con el nombre (Npc.<Id>) y marcador sobre la cabeza: "!" dorado
--     si tiene algo nuevo para el jugador y "?" si tiene algo para entregar
--     (Npcs.Marker: sus historias, Data/Quests, y si no el saludo).
--   * Hablar: un ProximityPrompt (E en PC; en táctil, un botón "Hablar" propio
--     abajo al centro, más grande que el de Roblox y siempre visible) abre el diálogo
--     (Util/Dialogue). Si tiene una historia pendiente, la muestra con su
--     botón (aceptar o entregar); si no, el saludo que toca, los temas para
--     preguntar, su función y "Adiós". Funciones: el Maestro Oren elige la
--     especialización y abre la pantalla de habilidades; el Herrero Bruno
--     desmonta y la Tendera Lía compra lo de la mochila a cambio de oro; la Vigía
--     Sela vende los únicos de jefes por Insignias (mazmorra y modo, pieza, confirmar).
-- Hablar es local; aceptar y entregar (QuestAction), vender (SellItems), comprar (BuyUnique) y
-- elegir especialización (SelectSpec) los valida el servidor.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Dungeons = require(ReplicatedStorage.Shared.Data.Dungeons)
local ItemIcons = require(ReplicatedStorage.Shared.Data.ItemIcons)
local Items = require(ReplicatedStorage.Shared.Data.Items)
local Locale = require(ReplicatedStorage.Shared.Locale)
local Npcs = require(ReplicatedStorage.Shared.Data.Npcs)
local Progression = require(ReplicatedStorage.Shared.Data.Progression)
local Quests = require(ReplicatedStorage.Shared.Data.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SpecData = require(ReplicatedStorage.Shared.Data.Specs)
local Uniques = require(ReplicatedStorage.Shared.Data.Uniques)
local Dialogue = require(script.Parent.Parent.Util.Dialogue)
local FeedbackController = require(script.Parent.FeedbackController)
local FinderController = require(script.Parent.FinderController)
local InventoryController = require(script.Parent.InventoryController)
local QuestController = require(script.Parent.QuestController)
local SkillsController = require(script.Parent.SkillsController)

local TOUCH = UserInputService.TouchEnabled
local GOLD = Color3.fromRGB(255, 205, 60)
local NAME = Color3.fromRGB(255, 225, 150)
local MARKER_TEXT: { [Npcs.Marker]: string } = { Available = "!", Ready = "?" }

local TALK_DISTANCE = 10
local NAME_DISTANCE = 60
local FAREWELL_HOLD = 1.2

local player = Players.LocalPlayer

local NpcController = {}

type Shown = {
	model: Model,
	def: Npcs.NpcDef,
	gui: BillboardGui,
	marker: TextLabel,
	prompt: ProximityPrompt,
}

-- Qué muestra el diálogo abierto: lo normal (saludo o historia), una línea
-- elegida (un tema, la respuesta al vender) o la lista para vender.
-- La tienda de únicos: sin mazmorra, la lista de mazmorras y modos; con ella, sus
-- piezas; y con `piece`, la pieza para confirmar.
type Shop = {
	kind: "Shop",
	dungeon: string?,
	mode: Dungeons.Mode?,
	piece: Uniques.UniqueDef?,
	line: string?,
}
type View =
	{ kind: "Main" }
	| { kind: "Line", key: string }
	| { kind: "Sell", line: string? }
	| { kind: "Finder" }
	| Shop

local shown: { [Model]: Shown } = {}
-- NPC con el diálogo abierto y lo que muestra.
local talking: Shown? = nil
local view: View = { kind = "Main" }

local function context(): Npcs.Context
	local spec = player:GetAttribute("Spec")
	return {
		Level = Progression.LevelOf(player),
		Spec = if typeof(spec) == "string" then spec else nil,
		Quests = QuestController.State(),
	}
end

local function paintMarker(entry: Shown)
	local marker = Npcs.Marker(entry.def, context())
	entry.marker.Text = if marker then MARKER_TEXT[marker] else ""
end

local function goldText(amount: number): string
	return `<font color="#{GOLD:ToHex()}">{Locale.T("Inventory.Gold", { gold = Locale.Number(amount) })}</font>`
end

local render: () -> ()
local showTalk: (Shown) -> ()
local hideTalk: (Shown) -> ()

local function show(newView: View)
	view = newView
	render()
end

-- Botones de la lista para vender o desmontar: un ítem de la mochila por
-- botón, con su nombre en el color de su rareza y lo que pagan. Los que tienen
-- candado no salen.
local function sellButtons(entry: Shown, buttons: { Dialogue.Button })
	for _, item in InventoryController.Bag() do
		if item.Locked then
			continue
		end
		local rarity = Items.Rarities[item.Rarity]
		local name = `<font color="#{rarity.Color:ToHex()}">{Items.NameOf(item)}</font>`
		table.insert(buttons, {
			Text = Locale.T("Npc.SellItem", {
				item = name,
				level = item.Level,
				gold = Locale.Number(Items.SellValue(item)),
			}),
			RichText = true,
			OnClick = function()
				local ok, gold = pcall(function()
					return Remotes.Function("SellItems"):InvokeServer(entry.def.Id, { item.Id })
				end)
				if ok and typeof(gold) == "number" and gold > 0 then
					FeedbackController.PlayUi("Gold")
					local kind = (entry.def.Action :: any).Kind
					show({ kind = "Sell", line = if kind == "Salvage" then "Salvaged" else "Sold" })
				else
					FeedbackController.PlayUi("Error")
				end
			end,
		})
	end
end

local function numberAttribute(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function itemName(item: Items.Item): string
	return `<font color="#{Items.Rarities[item.Rarity].Color:ToHex()}">{Items.NameOf(item)}</font>`
end

-- Tienda de únicos de jefes. Solo lista lo que usa la clase del jugador.
local function renderShop(entry: Shown, shop: Shop)
	local title = Locale.T(`Npc.{entry.def.Id}`)
	local level = Progression.LevelOf(player)
	local class = player:GetAttribute("Class")
	local classId = if typeof(class) == "string" then class else ""
	local owned = `<font color="#{GOLD:ToHex()}">{Locale.T("Shop.Owned", {
		insignias = Locale.Number(numberAttribute("Insignias")),
	})}</font>`
	local buttons: { Dialogue.Button } = {}
	local function button(text: string, target: View, icon: string?)
		table.insert(buttons, {
			Text = text,
			RichText = true,
			Icon = icon,
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show(target)
			end,
		})
	end

	local dungeon, mode, piece = shop.dungeon, shop.mode, shop.piece
	if not dungeon or not mode then
		button(Locale.T("Quest.Back"), { kind = "Main" })
		for _, id in Uniques.DungeonOrder do
			for _, option in { "Normal", "Hard" } :: { Dungeons.Mode } do
				local rarity = Uniques.ShopRarity[option]
				local text = Locale.T("Shop.Dungeon", {
					dungeon = Locale.T(`Dungeon.{id}`),
					rarity = Items.RarityName(rarity),
					level = Dungeons.ById[id].MinLevel[option],
				})
				local color = Items.Rarities[rarity].Color:ToHex()
				button(`<font color="#{color}">{text}</font>`, { kind = "Shop", dungeon = id, mode = option })
			end
		end
		Dialogue.Show(title, `{Locale.T("Shop.Prompt")}\n{owned}`, buttons)
		return
	end

	local price = Locale.Number(Uniques.Price[mode])
	local item = piece and Uniques.ShopItem(piece, mode, classId, level)
	if piece and item then
		local reason = shop.line
			or Uniques.BuyError(piece, mode, classId, level, numberAttribute("Insignias"), #InventoryController.Bag())
		local lines = {
			`{itemName(item)} · {Items.RarityName(item.Rarity)} · {Items.SlotName(item.Slot)} · {Locale.T(
				"Hud.Level",
				{ level = item.Level }
			)}`,
			InventoryController.Compare(item),
		}
		local effect = Uniques.EffectText(item)
		if effect then
			table.insert(lines, `<font color="#{GOLD:ToHex()}">{effect}</font>`)
		end
		table.insert(lines, owned)
		if reason then
			table.insert(lines, Locale.T(`Shop.Error.{reason}`, { level = Dungeons.ById[dungeon].MinLevel[mode] }))
		else
			table.insert(buttons, {
				Text = Locale.T("Shop.Buy", { price = price }),
				OnClick = function()
					local ok, bought, why = pcall(function()
						return Remotes.Function("BuyUnique"):InvokeServer(entry.def.Id, piece.Id, mode)
					end)
					if ok and bought == true then
						FeedbackController.PlayUi("Gold")
						show({ kind = "Shop", dungeon = dungeon, mode = mode, line = "Bought" })
						return
					end
					FeedbackController.PlayUi("Error")
					local line = if typeof(why) == "string" then why else "Invalid"
					show({ kind = "Shop", dungeon = dungeon, mode = mode, piece = piece, line = line })
				end,
			})
		end
		button(Locale.T("Quest.Back"), { kind = "Shop", dungeon = dungeon, mode = mode })
		Dialogue.Show(title, table.concat(lines, "\n"), buttons)
		return
	end

	button(Locale.T("Quest.Back"), { kind = "Shop" })
	for _, def in Uniques.List do
		local option = if Uniques.DungeonOf(def).Id == dungeon then Uniques.ShopItem(def, mode, classId, level) else nil
		if option then
			local text = Locale.T("Shop.Item", { item = itemName(option), price = price })
			button(text, { kind = "Shop", dungeon = dungeon, mode = mode, piece = def }, ItemIcons.Of(option))
		end
	end
	Dialogue.Show(title, `{Locale.T(`Shop.{shop.line or "PickPiece"}`)}\n{owned}`, buttons)
end

local function bye(entry: Shown): Dialogue.Button
	return {
		Text = Locale.T("Npc.Bye"),
		OnClick = function()
			local farewell = entry.def.Farewell
			if not farewell then
				Dialogue.Close()
				return
			end
			Dialogue.Show(Locale.T(`Npc.{entry.def.Id}`), Locale.T(Npcs.LineKey(entry.def, farewell)), {})
			task.delay(FAREWELL_HOLD, function()
				if talking == entry then
					Dialogue.Close()
				end
			end)
		end,
	}
end

render = function()
	local entry = talking
	if not entry then
		return
	end
	local def = entry.def
	local ctx = context()
	local title = Locale.T(`Npc.{def.Id}`)
	local buttons: { Dialogue.Button } = {}

	if view.kind == "Sell" then
		local bag = InventoryController.Bag()
		local action = (def.Action :: any).Kind
		local line = view.line or if #bag == 0 then `Nothing{action}` else `{action}Prompt`
		local text = Locale.T(if Locale.Has(Npcs.LineKey(def, line)) then Npcs.LineKey(def, line) else `Npc.{line}`)
		local gold = player:GetAttribute("Gold")
		text ..= "\n" .. goldText(if typeof(gold) == "number" then gold else 0)
		-- Volver va primero: con la mochila llena, la lista se desliza.
		table.insert(buttons, {
			Text = Locale.T("Quest.Back"),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show({ kind = "Main" })
			end,
		})
		sellButtons(entry, buttons)
		Dialogue.Show(title, text, buttons)
		return
	end

	if view.kind == "Shop" then
		renderShop(entry, view)
		return
	end

	if view.kind == "Finder" then
		FinderController.Show(title, function()
			show({ kind = "Main" })
		end)
		return
	end

	-- Historia pendiente con este NPC: se muestra antes que el saludo.
	local quest, status = Npcs.Quest(def, ctx)
	local text: string
	if view.kind == "Line" then
		text = Locale.T(Npcs.LineKey(def, view.key))
	elseif quest and status == "Ready" then
		text = Locale.T(`Quest.{quest.Id}.Done`)
		table.insert(buttons, {
			Text = Locale.T("Quest.TurnIn", { quest = Locale.T(`Quest.{quest.Id}`) }),
			OnClick = function()
				QuestController.Request("TurnIn", quest.Id)
			end,
		})
	elseif quest and status == "Available" then
		local reward =
			Locale.T("Quest.Reward", { xp = Locale.Number(Quests.XpOf(quest)), gold = Locale.Number(quest.Gold) })
		text = Locale.T(`Quest.{quest.Id}.Offer`) .. `\n<font color="#{GOLD:ToHex()}">{reward}</font>`
		table.insert(buttons, {
			Text = Locale.T("Quest.AcceptNamed", { quest = Locale.T(`Quest.{quest.Id}`) }),
			OnClick = function()
				QuestController.Request("Accept", quest.Id)
			end,
		})
	elseif quest and status == "Active" then
		local progress = QuestController.State().Active[quest.Id]
		text = Locale.T(`Quest.{quest.Id}.Active`) .. "\n" .. QuestController.GoalText(quest, progress)
	else
		text = Locale.T(Npcs.LineKey(def, Npcs.Greeting(def, ctx).Key))
	end

	for _, topic in Npcs.Topics(def, ctx) do
		table.insert(buttons, {
			Text = Locale.T(`Npc.Topic.{topic.Key}`),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show({ kind = "Line", key = topic.Key })
			end,
		})
	end
	local action = Npcs.ActionFor(def, ctx)
	if action == "Specs" then
		local classId = player:GetAttribute("Class")
		for _, spec in if typeof(classId) == "string" then SpecData.ForClass(classId) else {} do
			table.insert(buttons, {
				Text = Locale.T(`Spec.{spec.Id}`),
				Selected = spec.Id == ctx.Spec,
				OnClick = function()
					Remotes.Event("SelectSpec"):FireServer(spec.Id)
				end,
			})
		end
		table.insert(buttons, {
			Text = Locale.T("Skills.Toggle"),
			OnClick = function()
				Dialogue.Close(true)
				SkillsController.Open()
			end,
		})
	elseif action == "Finder" then
		table.insert(buttons, {
			Text = Locale.T("Npc.Action.Finder"),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show({ kind = "Finder" })
			end,
		})
	elseif action == "Sell" or action == "Salvage" then
		table.insert(buttons, {
			Text = Locale.T(`Npc.Action.{action}`),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show({ kind = "Sell" })
			end,
		})
	end
	if def.Uniques then
		table.insert(buttons, {
			Text = Locale.T("Npc.Action.Uniques"),
			OnClick = function()
				FeedbackController.PlayUi("Click")
				show({ kind = "Shop" })
			end,
		})
	end
	table.insert(buttons, bye(entry))
	Dialogue.Show(title, text, buttons)
end

local function openDialog(entry: Shown)
	local root = entry.model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	talking = entry
	view = { kind = "Main" }
	entry.prompt.Enabled = false
	Dialogue.Open(root, function()
		if talking == entry then
			talking = nil
		end
		entry.prompt.Enabled = true
	end)
	render()
end

-- Botón "Hablar" de táctil: lo enciende el prompt del NPC más cercano.
local talkButton: TextButton? = nil
local talkTarget: Shown? = nil

local function buildTalkButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "NpcTalk"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	local button = Instance.new("TextButton")
	button.Name = "Talk"
	-- Abajo al centro, encima de la barra de vida (a la derecha está el arco
	-- de habilidades y a la izquierda el joystick).
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -78)
	button.Size = UDim2.fromOffset(140, 46)
	button.BackgroundColor3 = Color3.fromRGB(40, 36, 34)
	button.BackgroundTransparency = 0.1
	button.Font = Enum.Font.GothamBold
	button.TextSize = 18
	button.TextColor3 = GOLD
	button.Text = `💬 {Locale.T("Npc.Talk")}`
	button.Visible = false
	button.Parent = gui
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	button.Activated:Connect(function()
		if talkTarget then
			FeedbackController.PlayUi("Click")
			openDialog(talkTarget)
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	talkButton = button
end

showTalk = function(entry: Shown)
	talkTarget = entry
	if talkButton then
		talkButton.Visible = true
	end
end

hideTalk = function(entry: Shown)
	if talkTarget == entry then
		talkTarget = nil
		if talkButton then
			talkButton.Visible = false
		end
	end
end

local function addNpc(instance: Instance)
	if not instance:IsA("Model") or shown[instance] then
		return
	end
	local def = Npcs.ById[instance:GetAttribute("Npc") :: string]
	local head = instance:WaitForChild("Head", 10)
	local root = instance:WaitForChild("HumanoidRootPart", 10)
	if not def or not head or not head:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return
	end
	local name = Locale.T(`Npc.{def.Id}`)

	local gui = Instance.new("BillboardGui")
	gui.Name = "NpcSign"
	gui.Adornee = head
	gui.Size = UDim2.new(4, 70, 2.6, 46)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = NAME_DISTANCE
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local marker = Instance.new("TextLabel")
	marker.BackgroundTransparency = 1
	marker.Size = UDim2.fromScale(1, 0.72)
	marker.Font = Enum.Font.GothamBlack
	marker.TextScaled = true
	marker.TextColor3 = GOLD
	marker.TextStrokeTransparency = 0.2
	marker.Text = ""
	marker.Parent = gui
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0, 0.74)
	title.Size = UDim2.fromScale(1, 0.26)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextColor3 = NAME
	title.TextStrokeTransparency = 0.3
	title.Text = name
	title.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = Locale.T("Npc.Talk")
	prompt.ObjectText = name
	prompt.MaxActivationDistance = TALK_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	if TOUCH then
		-- En táctil se ve el botón "Hablar" propio (talkButton).
		prompt.Style = Enum.ProximityPromptStyle.Custom
	end
	prompt.Parent = root

	local entry: Shown = { model = instance, def = def, gui = gui, marker = marker, prompt = prompt }
	prompt.Triggered:Connect(function()
		openDialog(entry)
	end)
	prompt.PromptShown:Connect(function()
		showTalk(entry)
	end)
	prompt.PromptHidden:Connect(function()
		hideTalk(entry)
	end)
	shown[instance] = entry
	paintMarker(entry)
end

local function removeNpc(instance: Instance)
	local entry = shown[instance :: Model]
	if not entry then
		return
	end
	if talking == entry then
		Dialogue.Close(true)
	end
	hideTalk(entry)
	entry.gui:Destroy()
	entry.prompt:Destroy()
	shown[instance :: Model] = nil
end

local function refresh()
	for _, entry in shown do
		paintMarker(entry)
	end
	if talking then
		render()
	end
end

function NpcController:Start()
	if TOUCH then
		buildTalkButton()
	end
	CollectionService:GetInstanceAddedSignal("Npc"):Connect(function(instance)
		task.spawn(addNpc, instance)
	end)
	CollectionService:GetInstanceRemovedSignal("Npc"):Connect(removeNpc)
	for _, instance in CollectionService:GetTagged("Npc") do
		task.spawn(addNpc, instance)
	end

	-- El nivel, la especialización, los encargos, la mochila y el oro cambian
	-- el saludo, el marcador y los botones.
	for _, attribute in { "Level", "Spec", "Class", "Gold", "Insignias" } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	QuestController.OnChanged(function()
		-- Al aceptar o entregar, el diálogo vuelve a lo normal.
		if view.kind ~= "Sell" and view.kind ~= "Shop" then
			view = { kind = "Main" }
		end
		refresh()
	end)
	InventoryController.OnChanged(function()
		if talking and (view.kind == "Sell" or view.kind == "Shop") then
			render()
		end
	end)
end

return NpcController
