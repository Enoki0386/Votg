--!strict
-- Boutons, compteur de caisses, messages et annonce du butin.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Ui = require(script.Parent.Parent.Ui)
local Teleport = require(script.Parent.Teleport)

local MESSAGE_SECONDS = 3.5
local MAX_MESSAGES = 5

local Hud = {}

local function startMessages(gui: ScreenGui): (text: string, color: Color3) -> ()
	local list = Ui.frame(gui, "Messages", UDim2.new(0.8, 0, 0, 220), Ui.Colors.panel)
	list.BackgroundTransparency = 1
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.new(0.5, 0, 0, 56)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(360, 220)
	limit.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local nextOrder = 0
	local visible: { TextLabel } = {}
	local function remove(label: TextLabel)
		local index = table.find(visible, label)
		if index then
			table.remove(visible, index)
			label:Destroy()
		end
	end

	return function(text: string, color: Color3)
		if #visible >= MAX_MESSAGES then
			remove(visible[1])
		end
		nextOrder += 1
		local label = Ui.label(list, text, 18, color)
		label.LayoutOrder = nextOrder
		label.Size = UDim2.new(1, 0, 0, 36)
		label.BackgroundColor3 = Ui.Colors.panel
		label.BackgroundTransparency = 0.15
		Ui.corner(label, 8)
		table.insert(visible, label)
		task.delay(MESSAGE_SECONDS, remove, label)
	end
end

function Hud.start(): ScreenGui
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "VotgHud"
	gui.ResetOnSpawn = false
	-- Sans cela, un panneau peut recouvrir son propre contenu.
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local buttons = Ui.frame(gui, "Buttons", UDim2.fromOffset(130, 230), Ui.Colors.panel)
	buttons.BackgroundTransparency = 1
	buttons.AnchorPoint = Vector2.new(0, 0.5)
	buttons.Position = UDim2.new(0, 12, 0.4, 0)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = buttons

	local counter = Ui.label(buttons, "Crates: 0", 16, Ui.Colors.text)
	counter.Size = UDim2.new(1, 0, 0, 30)
	counter.BackgroundColor3 = Ui.Colors.panel
	counter.BackgroundTransparency = 0.15
	Ui.corner(counter, 8)
	local function refreshCounter()
		local opened = player:GetAttribute("CratesOpened")
		counter.Text = `Crates: {if typeof(opened) == "number" then opened else 0}`
	end
	player:GetAttributeChangedSignal("CratesOpened"):Connect(refreshCounter)
	refreshCounter()

	local damage = Ui.label(buttons, `Damage: {Config.BaseDamage}`, 16, Ui.Colors.text)
	damage.Size = UDim2.new(1, 0, 0, 30)
	damage.BackgroundColor3 = Ui.Colors.panel
	damage.BackgroundTransparency = 0.15
	damage.LayoutOrder = 0
	Ui.corner(damage, 8)

	local showMessage = startMessages(gui)
	local buttonSize = UDim2.new(1, 0, 0, 46)
	Ui.button(buttons, "My Shop", buttonSize, function()
		if not Teleport.toShop() then
			showMessage("Claim a shop first: step on a green pad.", Ui.Colors.text)
		end
	end).LayoutOrder =
		2
	Ui.button(buttons, "Town Square", buttonSize, Teleport.toSpawn).LayoutOrder = 3

	Net.get("Notify").OnClientEvent:Connect(function(text: string)
		showMessage(text, Ui.Colors.text)
	end)
	Net.get("CrateOpened").OnClientEvent:Connect(function(itemIds: { string })
		for _, itemId in itemIds do
			local def = Items[itemId]
			if def then
				local rarity = Config.Rarities[def.rarity]
				showMessage(`{def.name} ({rarity.name})`, rarity.color)
			end
		end
	end)
	return gui
end

return Hud
