--!strict
-- Piliers de la boutique : le propriétaire y pose un objet de son sac, qui devient équipé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local CardGrid = require(script.Parent.Parent.CardGrid)
local Inventory = require(script.Parent.Parent.Inventory)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color

local PedestalUI = {}

function PedestalUI.start(gui: ScreenGui)
	local slot = 1
	local anchor: BasePart? = nil
	local render: () -> ()
	local window = Window.new(gui, "Pedestal", Toy.glove(), Vector2.new(740, 540), function()
		render()
	end)
	local info = Ui.text(window.well, "", 20, C.goldLight, 2.5)
	info.Position = UDim2.fromOffset(16, 8)
	info.Size = UDim2.new(1, -220, 0, 52)
	info.TextXAlignment = Enum.TextXAlignment.Left
	local function onPedestal(): Inventory.Entry?
		return Inventory.list(function(item)
			return item.equipped == slot
		end)[1]
	end
	local remove = Ui.button(
		window.well,
		"Take off",
		UDim2.fromOffset(170, 48),
		{ C.red, C.redDark },
		22,
		function()
			local current = onPedestal()
			if current then
				Net.get("EquipItem"):FireServer(current.uid, false)
			end
		end
	)
	remove.base.Position = UDim2.new(1, -186, 0, 10)
	local list = Ui.frame(window.well, "List", UDim2.new(1, 0, 1, -66))
	list.Position = UDim2.fromOffset(0, 66)
	local empty = Ui.text(list, "No free item in your backpack. Smash some crates!", 24)
	local grid = CardGrid.new(list, function(entry)
		Net.get("EquipItem"):FireServer(entry.uid, true, slot)
		window.close()
	end)

	render = function()
		if not window.isOpen() then
			return
		end
		local current = onPedestal()
		if current then
			local item = current.item
			info.Text =
				`{Items[item.id].name}: {Pricing.effectText(item.id, item.level)}\nPick an item to replace it.`
		else
			info.Text = "Pick an item to show here. Visitors will see it,\nand you get its bonus!"
		end
		remove.base.Visible = current ~= nil
		local entries = Inventory.list(function(item)
			return item.listing == nil and item.equipped == nil
		end)
		empty.Visible = #entries == 0
		grid.update(entries)
	end

	for index = 1, Config.EquipSlots do
		ShopPrompts.addOwned(`Pedestal{index}`, "Equip", function(pedestal)
			slot = index
			anchor = pedestal
			window.open()
		end)
	end
	ShopPrompts.closeWhenFar(window, function()
		return anchor
	end)
	Inventory.onChanged(render)
end

return PedestalUI
