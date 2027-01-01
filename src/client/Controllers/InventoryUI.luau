--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemCard = require(script.Parent.Parent.ItemCard)
local Ui = require(script.Parent.Parent.Ui)
local Hud = require(script.Parent.Hud)

local C = Style.Color

type Entry = { uid: number, item: Types.OwnedItem, def: Types.ItemDef }

local InventoryUI = {}

local function sortedEntries(inventory: Types.Inventory): { Entry }
	local entries: { Entry } = {}
	for uid, item in inventory do
		local def = Items[item.id]
		if def then
			table.insert(entries, { uid = tonumber(uid) or 0, item = item, def = def })
		end
	end
	-- Les plus rares d'abord, puis les plus récents.
	table.sort(entries, function(a: Entry, b: Entry)
		local orderA = Config.Rarities[a.def.rarity].order
		local orderB = Config.Rarities[b.def.rarity].order
		if orderA ~= orderB then
			return orderA > orderB
		end
		return a.uid > b.uid
	end)
	return entries
end

function InventoryUI.start(gui: ScreenGui, column: Frame)
	local holder = Ui.frame(gui, "Inventory", UDim2.fromOffset(736, 500))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Visible = false
	holder.ZIndex = 5
	Ui.autoScale(holder)
	-- L'animation d'ouverture a son propre support, pour ne pas gêner l'adaptation à l'écran.
	local content = Ui.frame(holder, "Content", UDim2.fromScale(1, 1))
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = content

	local panel = Ui.frame(content, "Panel", UDim2.fromScale(1, 1))
	panel.BackgroundTransparency = 0
	panel.Active = true
	Ui.gradient(panel, C.blueLight, C.blueDark)
	Ui.corner(panel, 28)
	Ui.outline(panel, 6)

	-- Fond creusé où se posent les cartes.
	local well = Ui.frame(panel, "Well", UDim2.new(1, -36, 1, -84), Color3.fromRGB(18, 74, 168))
	well.Position = UDim2.fromOffset(18, 62)
	Ui.corner(well, 20)
	Ui.outline(well, 4)

	-- Titre en étiquette penchée, qui déborde du panneau.
	local title = Ui.plate(content, "Title", UDim2.fromOffset(250, 70), C.gold, C.goldDark, 20)
	title.base.Position = UDim2.fromOffset(44, -24)
	title.base.Rotation = -3
	title.base.ZIndex = 3
	local titleText = Ui.text(title.face, "Backpack", 38, C.white, 4)
	titleText.Position = UDim2.fromOffset(58, 0)
	titleText.Size = UDim2.new(1, -66, 1, 0)
	titleText.ZIndex = 2
	local icon = Ui.icon(title.base, Toy.backpack(), UDim2.fromOffset(100, 100))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0, 18, 0.5, -6)
	icon.ZIndex = 4

	local count = Ui.text(panel, "", 26)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(160, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local empty = Ui.frame(well, "Empty", UDim2.fromScale(1, 1))
	local emptyIcon = Ui.icon(empty, Toy.crate(), UDim2.fromOffset(150, 150))
	emptyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyIcon.Position = UDim2.new(0.5, 0, 0.5, -40)
	local emptyText = Ui.text(empty, "Smash crates in the garage to fill your backpack!", 26)
	emptyText.AnchorPoint = Vector2.new(0.5, 0)
	emptyText.Position = UDim2.new(0.5, 0, 0.5, 44)
	emptyText.Size = UDim2.fromOffset(480, 70)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(8, 8)
	scroll.Size = UDim2.new(1, -16, 1, -16)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 12
	scroll.ScrollBarImageColor3 = C.gold
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = well
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(ItemCard.Width, ItemCard.Height)
	grid.CellPadding = UDim2.fromOffset(10, 14)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = scroll

	local inventory: Types.Inventory = {}
	local function render()
		if not holder.Visible then
			return
		end
		for _, child in scroll:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local entries = sortedEntries(inventory)
		for index, entry in entries do
			ItemCard.new(scroll, entry.item.id, not entry.item.clean).LayoutOrder = index
		end
		count.Text = `{#entries}/{Config.InventoryCapacity}`
		empty.Visible = #entries == 0
	end

	local function toggle()
		holder.Visible = not holder.Visible
		render()
		if holder.Visible then
			Ui.pop(scale, 1)
		end
	end

	local close = Ui.plate(content, "Close", UDim2.fromOffset(60, 62), C.red, C.redDark, 18)
	close.base.AnchorPoint = Vector2.new(0.5, 0.5)
	close.base.Position = UDim2.new(1, -14, 0, 14)
	close.base.ZIndex = 4
	Ui.text(close.face, "X", 38, C.white, 4).ZIndex = 2
	Ui.clickable(close, toggle)
	Hud.addTile(column, "Items", Toy.backpack(), { C.goldLight, C.goldDark }, 3, toggle)

	Net.get("InventoryChanged").OnClientEvent:Connect(function(newInventory: Types.Inventory)
		inventory = newInventory
		render()
	end)
end

return InventoryUI
