--!strict
-- Bouton Menu en bas de l'écran : sac, livre des objets, objets équipés, visite des boutiques, réglages.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)
local Teleport = require(script.Parent.Teleport)

local C = Style.Color
local SETTINGS = {
	{ name = "pets", label = "Animals in the street" },
	{ name = "guide", label = "Show the guide" },
	{ name = "shadows", label = "Shadows" },
}

local Menu = {}

-- Livre : tous les objets d'une zone. Les inconnus restent en silhouette.
local function startBook(gui: ScreenGui): Window.Window
	local zoneIds: { string } = {}
	for zoneId in Config.Zones do
		table.insert(zoneIds, zoneId)
	end
	table.sort(zoneIds)
	local zoneId = zoneIds[1]
	local render: () -> ()
	local window = Window.new(gui, "Item Book", Toy.book(), Vector2.new(860, 540), function()
		render()
	end)
	local count = Ui.text(window.panel, "", 24)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(440, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right
	local scroll = Ui.grid(window.well, Vector2.new(150, 196))

	local function card(itemId: string, order: number)
		local def = Items[itemId]
		local rarity = Config.Rarities[def.rarity]
		local known = Inventory.isDiscovered(itemId)
		local color = if known then rarity.color:Lerp(C.white, 0.15) else Color3.fromRGB(52, 92, 176)
		local plate = Ui.plate(scroll, itemId, UDim2.fromScale(1, 1), color, color:Lerp(C.ink, 0.4), 16)
		plate.base.LayoutOrder = order
		local icon = Ui.icon(plate.face, Toy.item(itemId, 1), UDim2.fromOffset(106, 106))
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 4)
		if not known then
			icon.ImageColor3 = Color3.new(0, 0, 0)
		end
		local function line(text: string, y: number, size: number, textColor: Color3)
			local label = Ui.text(plate.face, text, size, textColor, 2.5)
			label.Position = UDim2.fromOffset(4, y)
			label.Size = UDim2.new(1, -8, 0, 22)
		end
		line(if known then def.name else "???", 108, 18, C.white)
		line(rarity.name, 130, 15, rarity.color:Lerp(C.white, 0.5))
		line(
			if known
				then `{Format.percent(Loot.chance(itemId))} - {Format.number(def.value)} coins`
				else "Not found yet",
			151,
			14,
			C.goldLight
		)
	end

	render = function()
		if not window.isOpen() then
			return
		end
		Ui.clear(scroll)
		local itemIds: { string } = {}
		local found = 0
		for itemId, def in Items do
			if def.zone == zoneId then
				table.insert(itemIds, itemId)
				if Inventory.isDiscovered(itemId) then
					found += 1
				end
			end
		end
		table.sort(itemIds, function(a, b)
			return Items[a].value < Items[b].value
		end)
		for index, itemId in itemIds do
			card(itemId, index)
		end
		count.Text = `{Config.Zones[zoneId].name}: {found}/{#itemIds}`
	end
	-- Un bouton par zone, dès qu'il y en aura plusieurs.
	if #zoneIds > 1 then
		for index, id in zoneIds do
			local button = Ui.button(
				window.panel,
				Config.Zones[id].name,
				UDim2.fromOffset(180, 44),
				{ C.purple, C.purpleDark },
				18,
				function()
					zoneId = id
					render()
				end
			)
			button.base.Position = UDim2.new(0, 18 + (index - 1) * 190, 1, 8)
		end
	end
	Inventory.onChanged(render)
	return window
end

-- Objets équipés : un emplacement par pilier de la boutique.
local function startEquipped(gui: ScreenGui, backpack: Window.Window): Window.Window
	local render: () -> ()
	local window = Window.new(gui, "Equipped", Toy.glove(), Vector2.new(660, 400), function()
		render()
	end)
	local row = Ui.frame(window.well, "Slots", UDim2.new(1, -24, 0, ItemCard.Height))
	row.Position = UDim2.fromOffset(12, 18)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 18)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local text = Ui.text(window.well, "", 21, C.goldLight, 2.5)
	text.Position = UDim2.fromOffset(20, 176)
	text.Size = UDim2.new(1, -40, 0, 124)

	render = function()
		if not window.isOpen() then
			return
		end
		Ui.clear(row)
		local inventory: Types.Inventory = {}
		local bySlot: { [number]: Inventory.Entry } = {}
		local entries = Inventory.list(function(item)
			return item.equipped ~= nil
		end)
		for _, entry in entries do
			bySlot[entry.item.equipped :: number] = entry
			inventory[entry.uid] = entry.item
		end
		for index = 1, Config.EquipSlots do
			local entry = bySlot[index]
			if entry then
				ItemCard.new(row, entry.item, function()
					Net.get("EquipItem"):FireServer(entry.uid, false)
				end).LayoutOrder =
					index
			else
				local slot = Ui.frame(
					row,
					"Empty",
					UDim2.fromOffset(ItemCard.Width, ItemCard.Height),
					Color3.fromRGB(34, 96, 196)
				)
				slot.LayoutOrder = index
				Ui.corner(slot, 16)
				Ui.outline(slot, 4)
				Ui.text(slot, "+", 50, C.blueLight, 3)
				-- Emplacement libre : on va choisir l'objet dans le sac.
				local hit = Instance.new("TextButton")
				hit.Text = ""
				hit.BackgroundTransparency = 1
				hit.Size = UDim2.fromScale(1, 1)
				hit.ZIndex = 5
				hit.Activated:Connect(function()
					backpack.open()
				end)
				hit.Parent = slot
			end
		end
		if #entries == 0 then
			text.Text = "Equip up to 4 items to get their bonus.\nIt works everywhere, all the time!"
			return
		end
		local lines = {}
		for _, effectId in { "power", "charm", "treasure" } :: { Types.EffectId } do
			local effect = Config.Effects[effectId]
			local total = Pricing.totalEffect(inventory, effectId)
			table.insert(lines, `{effect.name}: +{math.round(total * 100)}% {effect.text}`)
		end
		table.insert(lines, "Click an item to unequip it.")
		text.Text = table.concat(lines, "\n")
	end
	Inventory.onChanged(render)
	return window
end

-- Boutiques des autres joueurs, avec un bouton pour s'y rendre.
local function startVisit(gui: ScreenGui): Window.Window
	local render: () -> ()
	local window = Window.new(gui, "Visit Shops", Toy.shopIcon(), Vector2.new(680, 480), function()
		render()
	end)
	local scroll = Ui.grid(window.well, Vector2.new(596, 72))
	local empty = Ui.text(window.well, "No other shop is open yet. Invite your friends!", 25)
	empty.Size = UDim2.new(1, -80, 1, 0)
	empty.Position = UDim2.fromOffset(40, 0)

	render = function()
		if not window.isOpen() then
			return
		end
		Ui.clear(scroll)
		local count = 0
		for _, plot in Inventory.plots():GetChildren() do
			local ownerId = plot:GetAttribute("OwnerUserId")
			local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
			if not owner or owner == Players.LocalPlayer then
				continue
			end
			count += 1
			local forSale = 0
			for slot = 1, Config.ShelvesPerPlot do
				local shelf = plot:FindFirstChild(`Shelf{slot}`)
				if shelf and shelf:GetAttribute("Uid") then
					forSale += 1
				end
			end
			local bids = 0
			for slot = 1, Config.PedestalsPerPlot do
				local pedestal = plot:FindFirstChild(`Pedestal{slot}`)
				if pedestal and pedestal:GetAttribute("Uid") then
					bids += 1
				end
			end
			local likes = plot:GetAttribute("Likes")
			local likeCount = if typeof(likes) == "number" then likes else 0
			local row = Ui.frame(scroll, "Shop", UDim2.fromScale(1, 1), C.blue)
			row.LayoutOrder = -likeCount
			Ui.corner(row, 16)
			Ui.outline(row, 4)
			local name = Ui.text(row, owner.DisplayName, 25, C.white, 3)
			name.Position = UDim2.fromOffset(18, 6)
			name.Size = UDim2.new(1, -200, 0, 32)
			name.TextXAlignment = Enum.TextXAlignment.Left
			local about = Ui.text(
				row,
				`Likes: {likeCount}   For sale: {forSale}   Auctions: {bids}`,
				18,
				C.goldLight,
				2.5
			)
			about.Position = UDim2.fromOffset(18, 38)
			about.Size = UDim2.new(1, -200, 0, 26)
			about.TextXAlignment = Enum.TextXAlignment.Left
			local visit = Ui.button(
				row,
				"Visit",
				UDim2.fromOffset(150, 52),
				{ C.green, C.greenDark },
				25,
				function()
					window.close()
					Teleport.toPlot(plot)
				end
			)
			visit.base.Position = UDim2.new(1, -164, 0, 10)
		end
		empty.Visible = count == 0
	end
	return window
end

local function startSettings(gui: ScreenGui): Window.Window
	local window = Window.new(gui, "Settings", Toy.gear(), Vector2.new(520, 360))
	for index, setting in SETTINGS do
		local y = 20 + (index - 1) * 74
		local label = Ui.text(window.well, setting.label, 25)
		label.Position = UDim2.fromOffset(24, y)
		label.Size = UDim2.new(1, -170, 0, 54)
		label.TextXAlignment = Enum.TextXAlignment.Left
		local button: Ui.Button
		button = Ui.button(
			window.well,
			"",
			UDim2.fromOffset(110, 54),
			{ C.green, C.greenDark },
			24,
			function()
				Net.get("SetSetting"):FireServer(setting.name, not Inventory.setting(setting.name))
			end
		)
		button.base.Position = UDim2.new(1, -130, 0, y)
		local function refresh()
			local on = Inventory.setting(setting.name)
			button.set(if on then "On" else "Off", true)
			button.recolor(if on then { C.green, C.greenDark } else { C.red, C.redDark })
			if setting.name == "shadows" then
				Lighting.GlobalShadows = on
			end
		end
		Players.LocalPlayer:GetAttributeChangedSignal(`Setting_{setting.name}`):Connect(refresh)
		refresh()
	end
	return window
end

function Menu.start(gui: ScreenGui, backpack: Window.Window)
	local window = Window.new(gui, "Menu", Toy.emblem(), Vector2.new(810, 440))
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(232, 156)
	grid.CellPadding = UDim2.fromOffset(18, 18)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = window.well

	local function tile(
		order: number,
		name: string,
		icon: { Toy.Piece },
		colors: { Color3 },
		target: Window.Window
	)
		local plate = Ui.plate(window.well, name, UDim2.fromScale(1, 1), colors[1], colors[2], 22)
		plate.base.LayoutOrder = order
		local view = Ui.icon(plate.face, icon, UDim2.fromOffset(116, 116))
		view.AnchorPoint = Vector2.new(0.5, 0.5)
		view.Position = UDim2.new(0.5, 0, 0.5, -14)
		view.ZIndex = 2
		local label = Ui.text(plate.face, name, 28, C.white, 3.5)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.new(0.5, 0, 1, 0)
		label.Size = UDim2.new(1, 0, 0, 36)
		label.ZIndex = 3
		Ui.clickable(plate, target.open)
	end
	tile(1, "Backpack", Toy.backpack(), { C.goldLight, C.goldDark }, backpack)
	tile(2, "Item Book", Toy.book(), { C.pink, C.pinkDark }, startBook(gui))
	tile(3, "Equipped", Toy.glove(), { C.green, C.greenDark }, startEquipped(gui, backpack))
	tile(4, "Visit Shops", Toy.shopIcon(), { C.blueLight, C.blueDark }, startVisit(gui))
	tile(5, "Settings", Toy.gear(), { C.purple, C.purpleDark }, startSettings(gui))

	local holder = Ui.frame(gui, "MenuButton", UDim2.fromOffset(190, 72))
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -14)
	Ui.autoScale(holder)
	local plate = Ui.plate(holder, "Menu", UDim2.fromScale(1, 1), C.gold, C.goldDark, 24)
	local icon = Ui.icon(plate.face, Toy.emblem(), UDim2.fromOffset(70, 70))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0, 42, 0.5, -3)
	icon.ZIndex = 2
	local label = Ui.text(plate.face, "Menu", 34, C.white, 4)
	label.Position = UDim2.fromOffset(70, 0)
	label.Size = UDim2.new(1, -78, 1, 0)
	label.ZIndex = 3
	Ui.clickable(plate, window.toggle)
end

return Menu
