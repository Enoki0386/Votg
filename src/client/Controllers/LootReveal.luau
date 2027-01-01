--!strict
-- Butin d'une caisse : une carte par objet, qui saute au bas de l'écran. Rayons à partir de Rare.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local ItemCard = require(script.Parent.Parent.ItemCard)
local Ui = require(script.Parent.Parent.Ui)

local SHOW_SECONDS = 2.4
local STAGGER_SECONDS = 0.14
local LEAVE = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In)

local LootReveal = {}

function LootReveal.start(gui: ScreenGui)
	local row = Ui.frame(gui, "Loot", UDim2.fromOffset(460, 160))
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.Position = UDim2.fromScale(0.5, 0.94)
	Ui.autoScale(row)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 22)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local current = 0
	Net.get("CrateOpened").OnClientEvent:Connect(function(itemIds: { string })
		-- Une nouvelle caisse remplace le butin précédent.
		current += 1
		local mine = current
		for _, child in row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local scales: { UIScale } = {}
		for index, itemId in itemIds do
			local def = Items[itemId]
			if def then
				local holder = Ui.frame(row, "Slot", UDim2.fromOffset(ItemCard.Width, ItemCard.Height))
				holder.LayoutOrder = index
				local scale = Instance.new("UIScale")
				scale.Parent = holder
				table.insert(scales, scale)
				local rarity = Config.Rarities[def.rarity]
				if rarity.order >= Config.Rarities.Rare.order then
					Ui.rays(holder, rarity.color, 300)
				end
				ItemCard.new(holder, { id = itemId, level = 0 })
				Ui.pop(scale, 1)
				task.wait(STAGGER_SECONDS)
				if current ~= mine then
					return
				end
			end
		end
		task.wait(SHOW_SECONDS)
		if current ~= mine then
			return
		end
		for _, scale in scales do
			TweenService:Create(scale, LEAVE, { Scale = 0 }):Play()
		end
	end)
end

return LootReveal
