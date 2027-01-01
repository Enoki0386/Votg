--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)
local Hud = require(script.Parent.Hud)

local C = Style.Color

local InventoryUI = {}

function InventoryUI.start(gui: ScreenGui, column: Frame)
	local render: () -> ()
	local window = Window.new(gui, "Backpack", Toy.backpack(), Vector2.new(736, 500), function()
		render()
	end)

	local count = Ui.text(window.panel, "", 26)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(160, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local empty = Ui.frame(window.well, "Empty", UDim2.fromScale(1, 1))
	local emptyIcon = Ui.icon(empty, Toy.crate(), UDim2.fromOffset(150, 150))
	emptyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyIcon.Position = UDim2.new(0.5, 0, 0.5, -40)
	local emptyText = Ui.text(empty, "Smash crates in the garage to fill your backpack!", 26)
	emptyText.AnchorPoint = Vector2.new(0.5, 0)
	emptyText.Position = UDim2.new(0.5, 0, 0.5, 44)
	emptyText.Size = UDim2.fromOffset(480, 70)
	local scroll = Ui.grid(window.well, Vector2.new(ItemCard.Width, ItemCard.Height))

	render = function()
		if not window.isOpen() then
			return
		end
		Ui.clear(scroll)
		local entries = Inventory.list()
		for index, entry in entries do
			ItemCard.new(scroll, entry.item).LayoutOrder = index
		end
		count.Text = `{#entries}/{Config.InventoryCapacity}`
		empty.Visible = #entries == 0
	end

	Hud.addTile(column, "Items", Toy.backpack(), { C.goldLight, C.goldDark }, 3, function()
		if window.isOpen() then
			window.close()
		else
			window.open()
		end
	end)
	Inventory.onChanged(render)
end

return InventoryUI
