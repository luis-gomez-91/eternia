--!strict
-- Controles del jugador. Envía intenciones al servidor; nunca decide el resultado.
-- Clic izquierdo: ataque básico. Mantenerlo apretado sigue el ritmo del combo
-- (o de los disparos), usando los mismos tiempos que valida el servidor.
-- En pantallas táctiles el botón de ataque llama a SetAttacking (MobileController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Loadout = require(ReplicatedStorage.Shared.Loadout)
local PassiveData = require(ReplicatedStorage.Shared.Data.Passives)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Targeting = require(ReplicatedStorage.Shared.Targeting)
local AbilityController = require(script.Parent.AbilityController)
local CityController = require(script.Parent.CityController)
local FeedbackController = require(script.Parent.FeedbackController)
local TargetController = require(script.Parent.TargetController)

-- Con objetivo fijado a esta distancia extra del alcance, el personaje gira hacia él al golpear.
local FACE_MARGIN = 3

local player = Players.LocalPlayer

local InputController = {}

local holding = false
local startLoop: () -> ()

-- Mantener apretado el ataque básico desde otro control (botón táctil).
function InputController.SetAttacking(pressed: boolean)
	holding = pressed
	if pressed and startLoop then
		task.spawn(startLoop)
	end
end

function InputController:Start()
	local useAbility = Remotes.Event("UseAbility")

	local looping = false
	local comboIndex = 0
	local recovery = 0 -- espera del último golpe dado
	local lastSwing = -math.huge

	-- El combo es de la clase: al cambiarla empieza de nuevo. Si no, un índice
	-- del Warrior (golpe 2 o 3) no existe en un ataque de un solo disparo.
	player:GetAttributeChangedSignal("Class"):Connect(function()
		comboIndex = 0
		recovery = 0
		lastSwing = -math.huge
	end)

	-- Golpea mientras el botón siga apretado, esperando lo que pide cada golpe.
	local function attackLoop()
		if looping then
			return
		end
		looping = true
		while holding do
			local ability = Loadout.BasicAttack(player)
			if not ability then
				break
			end
			if AbilityController.IsCasting() then
				task.wait() -- no se ataca mientras se carga un hechizo
				continue
			end
			if not CityController.CanFight() then
				break -- en la ciudad, fuera de la zona de práctica: aviso y nada más
			end
			local now = os.clock()
			local elapsed = now - lastSwing
			-- Celeridad, Frenesí (Warrior de Furia) y Tiro certero (Ranger Tirador):
			-- el ataque va más rápido, igual que en el servidor.
			local speed = PassiveData.Value("Frenzy", "Speed", Loadout.PlayerRank(player, "Frenzy"))
			local haste = player:GetAttribute("Haste")
			local hasteUntil = player:GetAttribute("HasteUntil")
			local hasted = typeof(haste) == "number"
				and typeof(hasteUntil) == "number"
				and workspace:GetServerTimeNow() < hasteUntil
			local factor = (1 - speed) * (if hasted then 1 - (haste :: number) else 1)
			local wait = AbilityController.Hasted(recovery) * factor - elapsed
			if wait > 0 then
				task.wait(wait)
				continue
			end
			if elapsed > ability.ComboReset then
				comboIndex = 0
			end
			comboIndex = comboIndex % #ability.Hits + 1
			recovery = ability.Hits[comboIndex].Recovery
			lastSwing = now
			local target = TargetController.FaceIfWithin(ability.Range + FACE_MARGIN)
			if ability.Kind == "Ranged" and not target then
				-- Sin objetivo fijado: el mismo que elegiría el servidor.
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					target = Targeting.InCone(root.CFrame, ability.Range, ability.ArcDot)[1]
				end
			end
			useAbility:FireServer("BasicAttack", target)
			FeedbackController.PlayLocal(ability.Hits[comboIndex].Cue, target)
		end
		looping = false
	end
	startLoop = attackLoop

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = true
			task.spawn(attackLoop)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding = false
		end
	end)
end

return InputController
