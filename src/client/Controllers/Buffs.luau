--!strict
-- Effets actifs des objets équipés et des pets, en bas à gauche. Une pastille par effet ; au survol, le détail.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color
local SIZE = 58

type Buff = { id: Types.EffectId, icon: string, color: Color3 }

local BUFFS: { Buff } = {
	{ id = "power", icon = "click", color = C.red },
	{ id = "charm", icon = "coin", color = C.green },
	{ id = "treasure", icon = "chest", color = C.purple },
	{ id = "luck", icon = "clover", color = C.orange },
	{ id = "wash", icon = "drop", color = C.blue },
}

local Buffs = {}

-- Vendeur dans sa boutique : pastille verte tant qu'il y reste.
local function addPresence(row: Frame)
	local tile = Ui.frame(row, "InShop", UDim2.fromOffset(SIZE, SIZE), C.goldLight)
	tile.LayoutOrder = 0
	tile.Visible = false
	Ui.corner(tile, 16)
	Ui.outline(tile, 4)
	local icon = Ui.picture(tile, "clock", 44)
	icon.Position = UDim2.fromOffset(7, 2)
	local value = Ui.text(tile, `x{Config.PresenceSpeed} sales`, 18, C.white, 3.5)
	value.Size = UDim2.new(1, 30, 0, 22)
	value.Position = UDim2.new(0, -15, 1, -18)
	value.ZIndex = 3
	local player = Players.LocalPlayer
	local function refresh()
		tile.Visible = player:GetAttribute("InShop") == true
	end
	player:GetAttributeChangedSignal("InShop"):Connect(refresh)
	refresh()
end

function Buffs.start(gui: ScreenGui)
	local row = Ui.frame(gui, "Buffs", UDim2.fromOffset(360, SIZE))
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.new(0, 14, 1, -12)
	Ui.autoScale(row)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	addPresence(row)

	for index, buff in BUFFS do
		local effect = Config.Effects[buff.id]
		local tile = Ui.frame(row, effect.name, UDim2.fromOffset(SIZE, SIZE), buff.color)
		tile.LayoutOrder = index
		tile.Visible = false
		Ui.corner(tile, 16)
		Ui.outline(tile, 4)
		local icon = Ui.picture(tile, buff.icon, 44)
		icon.Position = UDim2.fromOffset(7, 2)
		icon.ZIndex = 2
		local value = Ui.text(tile, "", 20, C.white, 3.5)
		value.Size = UDim2.new(1, 16, 0, 22)
		value.Position = UDim2.new(0, -8, 1, -18)
		value.ZIndex = 3

		-- Bulle au-dessus de la pastille. Aucun bouton ici : sur mobile, le joystick est au même endroit.
		local tip = Ui.frame(tile, "Tip", UDim2.fromOffset(290, 84), C.ink)
		tip.AnchorPoint = Vector2.new(0, 1)
		tip.Position = UDim2.fromOffset(0, -12)
		tip.Visible = false
		tip.ZIndex = 10
		Ui.corner(tip, 14)
		local detail = Ui.text(tip, "", 18, C.white, 2)
		detail.Position = UDim2.fromOffset(10, 4)
		detail.Size = UDim2.new(1, -20, 1, -8)
		detail.TextXAlignment = Enum.TextXAlignment.Left
		tile.MouseEnter:Connect(function()
			tip.Visible = true
		end)
		tile.MouseLeave:Connect(function()
			tip.Visible = false
		end)

		local function refresh()
			local equipped: Types.Inventory = {}
			local names: { string } = {}
			for _, entry in
				Inventory.list(function(item)
					return item.equipped ~= nil and Items[item.id].effect == buff.id
				end)
			do
				equipped[entry.uid] = entry.item
				table.insert(names, Items[entry.item.id].name)
			end
			local pets = Inventory.pets()
			for _, pet in Pets.equipped(pets) do
				if pet.boosts[buff.id] then
					table.insert(names, pet.name)
				end
			end
			local total = Pricing.totalEffect(equipped, buff.id) + Pets.total(pets, buff.id)
			local percent = math.round(total * 1000) / 10
			tile.Visible = #names > 0
			if #names == 0 then
				tip.Visible = false
			end
			value.Text = `+{percent}%`
			detail.Text = `{effect.name}: +{percent}% {effect.text}\n{table.concat(names, ", ")}`
		end
		Inventory.onChanged(refresh)
		Players.LocalPlayer:GetAttributeChangedSignal("Pets"):Connect(refresh)
	end
end

return Buffs
