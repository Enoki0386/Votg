--!strict
-- Bouton central en bas : il ouvre une seule ligne d'icônes (équipés, pets, livre, sac, visite, réglages).
-- Manette : flèche du bas pour ouvrir la ligne.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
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
	{ name = "pets", label = "People in the street" },
	{ name = "guide", label = "Show the guide" },
	{ name = "shadows", label = "Shadows" },
}

local Menu = {}

-- Livre : les objets d'une zone ou les pets, au choix avec les onglets de gauche. Les inconnus restent en silhouette.
local function startBook(gui: ScreenGui): Window.Window
	local zoneIds: { string } = {}
	for zoneId in Config.Zones do
		table.insert(zoneIds, zoneId)
	end
	table.sort(zoneIds)
	local zoneId = zoneIds[1]
	local render: () -> ()
	local window = Window.new(gui, "Book", "book", Vector2.new(890, 540), function()
		render()
	end)
	local count = Ui.text(window.panel, "", 24)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(440, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right
	local showPets = false
	local tabs: { [boolean]: Frame } = {}
	for index, name in { "Items", "Pets" } do
		local isPets = name == "Pets"
		local plate = Ui.plate(window.well, name, UDim2.fromOffset(112, 104), C.purple, C.purpleDark, 18)
		plate.base.Position = UDim2.fromOffset(12, 14 + (index - 1) * 118)
		local icon = Ui.picture(plate.face, if isPets then "paw" else "crate", 54)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 8)
		local label = Ui.text(plate.face, name, 22, C.white, 3)
		label.Position = UDim2.new(0, 0, 1, -32)
		label.Size = UDim2.new(1, 0, 0, 26)
		Ui.clickable(plate, function()
			showPets = isPets
			render()
		end)
		tabs[isPets] = plate.face
	end
	local page = Ui.frame(window.well, "Page", UDim2.new(1, -134, 1, 0))
	page.Position = UDim2.fromOffset(134, 0)
	local scroll = Ui.grid(page, Vector2.new(150, 196))

	-- Une carte du livre. about : dernière ligne, quand l'objet ou le pet est connu.
	local function card(
		pieces: { Toy.Piece },
		name: string,
		rarityId: Types.RarityId,
		known: boolean,
		about: string,
		order: number
	)
		local rarity = Config.Rarities[rarityId]
		local color = if known then rarity.color else C.stone
		local plate = Ui.plate(scroll, name, UDim2.fromScale(1, 1), color, color:Lerp(C.ink, 0.4), 16)
		plate.base.LayoutOrder = order
		local icon = Ui.icon(plate.face, pieces, UDim2.fromOffset(106, 106))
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
		line(if known then name else "???", 108, 18, C.white)
		line(rarity.name, 130, 15, rarity.color:Lerp(C.white, 0.5))
		line(about, 151, 14, C.goldLight)
	end

	render = function()
		if not window.isOpen() then
			return
		end
		Ui.clear(scroll)
		for isPets, face in tabs do
			face.BackgroundColor3 = if isPets == showPets then C.goldLight else C.purple
		end
		if showPets then
			local pets = Inventory.pets()
			local owned = 0
			for index, pet in Pets.List do
				local known = pets[pet.id] ~= nil
				owned += if known then 1 else 0
				local about = `{Format.percent(pet.chance)} in the egg`
				card(Toy.Pets[pet.id](), pet.name, pet.rarity, known, about, index)
			end
			count.Text = `Pets: {owned}/{#Pets.List}`
			return
		end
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
			local def = Items[itemId]
			local known = Inventory.isDiscovered(itemId)
			local about = if known
				then `{Format.percent(Loot.chance(itemId))} - {Format.number(def.value)} coins`
				else "Not found yet"
			card(Toy.item(itemId, 1), def.name, def.rarity, known, about, index)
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
	Players.LocalPlayer:GetAttributeChangedSignal("Pets"):Connect(render)
	return window
end

-- Objets équipés : un emplacement par pilier de la boutique.
local function startEquipped(gui: ScreenGui, backpack: Window.Window): Window.Window
	local render: () -> ()
	local window = Window.new(gui, "Equipped", "equip", Vector2.new(660, 400), function()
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
	local text = Ui.text(window.well, "", 20, C.ink, 0)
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
				local slot = Ui.frame(row, "Empty", UDim2.fromOffset(ItemCard.Width, ItemCard.Height), C.slot)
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
		for _, effectId in Pricing.EffectOrder do
			local effect = Config.Effects[effectId]
			local total = Pricing.totalEffect(inventory, effectId)
			if total > 0 then
				table.insert(lines, `{effect.name}: +{math.round(total * 1000) / 10}% {effect.text}`)
			end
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
	local window = Window.new(gui, "Visit Shops", "shop", Vector2.new(680, 480), function()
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
			local row = Ui.frame(scroll, "Shop", UDim2.fromScale(1, 1), C.panel)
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
	local window = Window.new(gui, "Settings", "gear", Vector2.new(520, 360))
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

function Menu.start(gui: ScreenGui, backpack: Window.Window, pets: Window.Window)
	local bar = Ui.frame(gui, "MenuBar", UDim2.fromOffset(680, 214))
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -18)
	Ui.autoScale(bar)

	-- La ligne du menu, cachée tant qu'on n'appuie pas sur le bouton.
	local strip = Ui.plate(bar, "Strip", UDim2.fromOffset(660, 104), C.panel, C.blue, 30).base
	strip.AnchorPoint = Vector2.new(0.5, 1)
	strip.Position = UDim2.new(0.5, 0, 1, -112)
	strip.Visible = false
	local stripScale = Instance.new("UIScale")
	stripScale.Parent = strip
	local row = Ui.frame(strip, "Row", UDim2.new(1, 0, 1, -16))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 30)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local setLabel: (text: string) -> ()
	local function show(open: boolean)
		strip.Visible = open
		setLabel(if open then "Close" else "Menu")
		if open then
			Ui.pop(stripScale, 1)
		end
	end
	local main, mainLabel = Ui.round(bar, "Menu", 92, { C.purple, C.purpleDark }, "menu", function()
		show(not strip.Visible)
	end)
	setLabel = function(text)
		mainLabel.Text = text
	end
	main.AnchorPoint = Vector2.new(0.5, 1)
	main.Position = UDim2.fromScale(0.5, 1)
	Window.onToggled(function(open)
		bar.Visible = not open
		show(false)
	end)

	local function button(
		order: number,
		name: string,
		colors: { Color3 },
		icon: string,
		target: Window.Window
	): TextLabel
		local holder, label = Ui.round(row, name, 74, colors, icon, target.toggle)
		holder.LayoutOrder = order
		return label
	end
	button(1, "Equipped", { C.orange, C.orangeDark }, "equip", startEquipped(gui, backpack))
	button(2, "Pets", { C.teal, C.tealDark }, "paw", pets)
	button(3, "Book", { C.pink, C.pinkDark }, "book", startBook(gui))
	local count = button(4, "Backpack", { C.gold, C.goldDark }, "bag", backpack)
	button(5, "Visit", { C.blue, C.blueDark }, "shop", startVisit(gui))
	button(6, "Settings", { C.green, C.greenDark }, "gear", startSettings(gui))
	Inventory.onChanged(function()
		count.Text = `Bag {#Inventory.list()}/{Config.InventoryCapacity}`
	end)

	ContextActionService:BindAction("VotgMenuBar", function(_, state)
		if
			state == Enum.UserInputState.Begin
			and not GuiService.SelectedObject
			and not Window.isAnyOpen()
		then
			show(true)
			GuiService:Select(row)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.DPadDown)
end

return Menu
