--!strict
-- Invites de la boutique, créées et affichées par le client : elles n'ouvrent que des fenêtres.
-- Chaque demande envoyée ensuite est vérifiée par le serveur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Inventory = require(script.Parent.Inventory)
local Window = require(script.Parent.Window)

local REACH = 9

local ShopPrompts = {}

function ShopPrompts.add(anchor: Instance, action: string, onTriggered: () -> ()): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		onTriggered()
	end)
	return prompt
end

-- Invite sur un repère de chaque boutique, active seulement dans celle du joueur.
function ShopPrompts.addOwned(anchorName: string, action: string, onTriggered: (anchor: BasePart) -> ())
	for _, plot in Inventory.plots():GetChildren() do
		local anchor = plot:WaitForChild(anchorName) :: BasePart
		local prompt = ShopPrompts.add(anchor, action, function()
			onTriggered(anchor)
		end)
		local function refresh()
			prompt.Enabled = plot:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId
		end
		plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
		refresh()
	end
end

-- Ferme la fenêtre quand le joueur s'éloigne de l'endroit où il l'a ouverte.
function ShopPrompts.closeWhenFar(window: Window.Window, getAnchor: () -> BasePart?)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.3 then
			return
		end
		elapsed = 0
		local anchor = getAnchor()
		local character = Players.LocalPlayer.Character
		if not window.isOpen() or not anchor then
			return
		end
		local limit = math.min(REACH * 2, Config.ShopReach)
		if not character or (character:GetPivot().Position - anchor.Position).Magnitude > limit then
			window.close()
		end
	end)
end

return ShopPrompts
