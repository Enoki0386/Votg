--!strict
-- Sac à dos : cliquer sur un objet pour l'équiper ou l'emmener à l'établi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local CardGrid = require(script.Parent.Parent.CardGrid)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)
local Restore = require(script.Parent.Restore)

local C = Style.Color

local InventoryUI = {}

function InventoryUI.start(gui: ScreenGui): Window.Window
	local selected: string? = nil
	local render: () -> ()
	local window = Window.new(gui, "Backpack", Toy.backpack(), Vector2.new(900, 520), function()
		render()
	end)

	local count = Ui.text(window.panel, "", 26)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(160, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local left = Ui.frame(window.well, "List", UDim2.new(1, -272, 1, 0))
	local empty = Ui.frame(left, "Empty", UDim2.fromScale(1, 1))
	local emptyIcon = Ui.icon(empty, Toy.crate(), UDim2.fromOffset(150, 150))
	emptyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyIcon.Position = UDim2.new(0.5, 0, 0.5, -40)
	local emptyText = Ui.text(empty, "Smash crates in the garage to fill your backpack!", 26)
	emptyText.AnchorPoint = Vector2.new(0.5, 0)
	emptyText.Position = UDim2.new(0.5, 0, 0.5, 44)
	emptyText.Size = UDim2.fromOffset(480, 70)
	local renderDetail: () -> ()
	local grid = CardGrid.new(left, function(entry)
		selected = entry.uid
		renderDetail()
	end, function(frame, entry)
		Ui.ribbon(
			frame,
			if entry.item.equipped then "Equipped" elseif entry.item.listing then "For sale" else nil
		)
	end)

	local right = Ui.frame(window.well, "Detail", UDim2.new(0, 256, 1, -16), C.panel)
	right.AnchorPoint = Vector2.new(1, 0)
	right.Position = UDim2.new(1, -8, 0, 8)
	Ui.corner(right, 18)
	Ui.outline(right, 4)
	local iconHolder = Ui.frame(right, "Icon", UDim2.fromOffset(136, 112), C.blueLight)
	iconHolder.AnchorPoint = Vector2.new(0.5, 0)
	iconHolder.Position = UDim2.new(0.5, 0, 0, 14)
	Ui.corner(iconHolder, 18)
	local function line(y: number, height: number, size: number, color: Color3): TextLabel
		local label = Ui.text(right, "", size, color, 0)
		label.Position = UDim2.fromOffset(8, y)
		label.Size = UDim2.new(1, -16, 0, height)
		return label
	end
	local name = line(130, 30, 25, C.ink)
	local rarityPill, setRarity = Ui.pill(right, 112)
	rarityPill.Position = UDim2.fromOffset(12, 164)
	local levelPill, setLevel = Ui.pill(right, 112)
	levelPill.Position = UDim2.fromOffset(132, 164)
	local value = line(198, 28, 23, C.goldDark)
	local boost = line(226, 42, 18, C.blueDark)

	local equip = Ui.button(right, "", UDim2.new(1, -28, 0, 52), { C.green, C.greenDark }, 22, function()
		local item = selected and Inventory.get(selected)
		if selected and item then
			Net.get("EquipItem"):FireServer(selected, not item.equipped)
		end
	end)
	equip.base.Position = UDim2.fromOffset(14, 274)
	local clean = Ui.button(right, "", UDim2.new(1, -28, 0, 52), { C.gold, C.goldDark }, 22, function()
		if selected then
			Restore.carry(selected)
			window.close()
		end
	end)
	clean.base.Position = UDim2.fromOffset(14, 336)

	renderDetail = function()
		Ui.clear(iconHolder)
		local item = selected and Inventory.get(selected)
		right.Visible = item ~= nil
		if not item then
			return
		end
		local def = Items[item.id]
		local rarity = Config.Rarities[def.rarity]
		iconHolder.BackgroundColor3 = rarity.color:Lerp(C.white, 0.35)
		Ui.icon(iconHolder, Toy.item(item.id, item.level), UDim2.fromScale(1, 1))
		name.Text = def.name
		local level = Style.Levels[item.level + 1]
		setRarity(rarity.name, rarity.color)
		setLevel(level.name, level.color)
		value.Text = `Value: {Format.coins(Pricing.value(item.id, item.level))}`
		local effect = Config.Effects[def.effect]
		boost.Text = if item.listing
			then "For sale in your shop"
			else `{effect.name}\n{Pricing.effectText(item.id, item.level)}`
		equip.set(if item.equipped then "Unequip" else "Equip", item.listing == nil)
		local full = item.level >= #Config.Refinements
		clean.set(if full then "Fully restored" else "Take to workbench", not full and item.listing == nil)
	end

	render = function()
		if not window.isOpen() then
			return
		end
		local entries = Inventory.list()
		if not selected or not Inventory.get(selected) then
			selected = if entries[1] then entries[1].uid else nil
		end
		grid.update(entries)
		count.Text = `{#entries}/{Config.InventoryCapacity}`
		empty.Visible = #entries == 0
		renderDetail()
	end

	Inventory.onChanged(render)
	return window
end

return InventoryUI
