--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Parent.Ui)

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

local function addCard(parent: Instance, entry: Entry, layoutOrder: number)
	local rarity = Config.Rarities[entry.def.rarity]
	local card = Ui.frame(parent, "Card", UDim2.fromScale(1, 1), Ui.Colors.card)
	card.LayoutOrder = layoutOrder
	Ui.corner(card, 8)
	local stroke = Instance.new("UIStroke")
	stroke.Color = rarity.color
	stroke.Thickness = 2
	stroke.Parent = card

	local name = Ui.label(card, entry.def.name, 15, Ui.Colors.text)
	name.Position = UDim2.fromOffset(6, 6)
	name.Size = UDim2.new(1, -12, 0, 40)
	local rarityLabel = Ui.label(card, rarity.name, 13, rarity.color)
	rarityLabel.Position = UDim2.fromOffset(6, 48)
	rarityLabel.Size = UDim2.new(1, -12, 0, 18)
	local state = Ui.label(card, if entry.item.clean then "Propre" else "Sale", 13, Ui.Colors.muted)
	state.Position = UDim2.fromOffset(6, 68)
	state.Size = UDim2.new(1, -12, 0, 18)
end

function InventoryUI.start(gui: ScreenGui)
	local panel = Ui.frame(gui, "Inventory", UDim2.fromScale(0.9, 0.75), Ui.Colors.panel)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Visible = false
	panel.Active = true
	panel.ZIndex = 2
	Ui.corner(panel, 14)
	Ui.padding(panel, 14)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 440)
	limit.Parent = panel

	local title = Ui.label(panel, "Inventaire", 22, Ui.Colors.text)
	title.Size = UDim2.new(1, -56, 0, 40)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local empty =
		Ui.label(panel, "Ouvre des caisses dans le garage pour trouver des objets.", 16, Ui.Colors.muted)
	empty.Position = UDim2.fromOffset(0, 50)
	empty.Size = UDim2.new(1, 0, 1, -50)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(0, 50)
	scroll.Size = UDim2.new(1, 0, 1, -50)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(118, 94)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	Ui.padding(scroll, 4)

	local inventory: Types.Inventory = {}
	local function render()
		if not panel.Visible then
			return
		end
		for _, child in scroll:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local entries = sortedEntries(inventory)
		for index, entry in entries do
			addCard(scroll, entry, index)
		end
		title.Text = `Inventaire ({#entries}/{Config.InventoryCapacity})`
		empty.Visible = #entries == 0
	end

	local function toggle()
		panel.Visible = not panel.Visible
		render()
	end

	local close = Ui.button(panel, "X", UDim2.fromOffset(44, 40), toggle)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	Ui.button(gui:WaitForChild("Buttons"), "Inventaire", UDim2.new(1, 0, 0, 46), toggle).LayoutOrder = 1

	Net.get("InventoryChanged").OnClientEvent:Connect(function(newInventory: Types.Inventory)
		inventory = newInventory
		render()
	end)
end

return InventoryUI
