--!strict
-- Butin d'une caisse : une carte par objet, qui saute au bas de l'écran. Rayons à partir de Rare.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemCard = require(script.Parent.Parent.ItemCard)
local Ui = require(script.Parent.Parent.Ui)

local SHOW_SECONDS = 2.4
local STAGGER_SECONDS = 0.14
local ARRIVE = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LEAVE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local LootReveal = {}

function LootReveal.start(gui: ScreenGui)
	local row = Ui.frame(gui, "Loot", UDim2.fromOffset(860, 160))
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.Position = UDim2.fromScale(0.5, 0.84)
	Ui.autoScale(row)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 14)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local current = 0
	Net.get("CrateOpened").OnClientEvent:Connect(function(items: { Types.OwnedItem })
		-- Une nouvelle caisse remplace le butin précédent.
		current += 1
		local mine = current
		for _, child in row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local cards: { Frame } = {}
		for index, item in items do
			local def = Items[item.id]
			if def then
				local holder = Ui.frame(row, "Slot", UDim2.fromOffset(ItemCard.Width, ItemCard.Height))
				holder.LayoutOrder = index
				-- La carte glisse au lieu de grossir : redimensionner une icône 3D à chaque image fait ramer.
				local card = Ui.frame(holder, "Card", UDim2.fromScale(1, 1))
				card.Position = UDim2.fromOffset(0, 90)
				table.insert(cards, card)
				local rarity = Config.Rarities[def.rarity]
				if rarity.order >= Config.Rarities.Rare.order then
					Ui.rays(card, rarity.color, 300)
				end
				ItemCard.new(card, item)
				TweenService:Create(card, ARRIVE, { Position = UDim2.new() }):Play()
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
		for _, card in cards do
			TweenService:Create(card, LEAVE, { Position = UDim2.fromOffset(0, 420) }):Play()
		end
		task.wait(LEAVE.Time)
		if current == mine then
			for _, child in row:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
	end)
end

return LootReveal
