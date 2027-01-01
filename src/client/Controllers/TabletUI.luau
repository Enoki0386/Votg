--!strict
-- Tablette du comptoir : mettre en vente, suivre ses ventes, lire l'avis des clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

type Tab = "Sell" | "For sale" | "Reviews"
type Review = { text: string, itemId: string, verdict: Types.Verdict }

local C = Style.Color
local MAX_REVIEWS = 20
local VERDICTS: { [Types.Verdict]: { text: string, color: Color3 } } = {
	steal = { text = "Bargain! Sells very fast.", color = C.green },
	fair = { text = "Fair price.", color = C.goldLight },
	pricey = { text = "Pricey. Customers will hesitate.", color = C.orange },
	absurd = { text = "Too expensive! Nobody will buy it.", color = C.red },
}
local PLACES: { [Types.ListingKind]: string } = {
	shelf = "On your shelves, for customers",
	pedestal = "On a pedestal, for players",
	auction = "Auction on a pedestal",
}

local TabletUI = {}

function TabletUI.start(gui: ScreenGui)
	local tab: Tab = "Sell"
	local selected: string? = nil
	local price = 1
	local reviews: { Review } = {}
	local tablet: BasePart? = nil
	local render: () -> ()

	local window = Window.new(gui, "Tablet", Toy.tablet(), Vector2.new(900, 560), function()
		render()
	end)

	-- Onglets, à droite du titre.
	local tabButtons: { [Tab]: Frame } = {}
	for index, tabName in { "Sell", "For sale", "Reviews" } :: { Tab } do
		local plate = Ui.plate(window.panel, tabName, UDim2.fromOffset(142, 46), C.purple, C.purpleDark, 14)
		plate.base.Position = UDim2.fromOffset(316 + (index - 1) * 152, 10)
		Ui.text(plate.face, tabName, 24, C.white, 3).ZIndex = 2
		Ui.clickable(plate, function()
			tab = tabName
			selected = nil
			render()
		end)
		tabButtons[tabName] = plate.face
	end

	local left = Ui.frame(window.well, "List", UDim2.new(0, 440, 1, 0))
	local scroll = Ui.grid(left, Vector2.new(ItemCard.Width, ItemCard.Height))
	local empty = Ui.text(left, "", 24)
	empty.Size = UDim2.new(1, -60, 1, 0)
	empty.Position = UDim2.fromOffset(30, 0)

	-- Avis des clients, sur toute la largeur.
	local feed = Ui.frame(window.well, "Reviews", UDim2.fromScale(1, 1))
	local feedScroll = Ui.grid(feed, Vector2.new(404, 76))
	local feedEmpty = Ui.text(feed, "No reviews yet. Put items for sale and customers will talk!", 24)
	feedEmpty.Size = UDim2.new(1, -120, 1, 0)
	feedEmpty.Position = UDim2.fromOffset(60, 0)

	-- Détail de l'objet choisi.
	local right = Ui.frame(window.well, "Detail", UDim2.new(1, -456, 1, -16), C.blueDark)
	right.Position = UDim2.fromOffset(448, 8)
	Ui.corner(right, 16)
	local function rightText(y: number, height: number, size: number, color: Color3): TextLabel
		local label = Ui.text(right, "", size, color, 2.5)
		label.Position = UDim2.fromOffset(122, y)
		label.Size = UDim2.new(1, -130, 0, height)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end
	local iconHolder = Ui.frame(right, "Icon", UDim2.fromOffset(104, 104), C.blueLight)
	iconHolder.Position = UDim2.fromOffset(10, 10)
	Ui.corner(iconHolder, 18)
	local name = rightText(12, 34, 25, C.white)
	local state = rightText(46, 24, 18, C.white)
	local worth = rightText(74, 40, 20, C.goldLight)

	local sell = Ui.frame(right, "Sell", UDim2.new(1, 0, 1, -122))
	sell.Position = UDim2.fromOffset(0, 122)
	local hold = Ui.frame(right, "Hold", UDim2.new(1, 0, 1, -122))
	hold.Position = UDim2.fromOffset(0, 122)

	-- Prix : saisie libre, -10 %, +10 %, retour au prix moyen.
	local input = Instance.new("TextBox")
	input.Font = Style.Font
	input.TextSize = 32
	input.TextColor3 = C.ink
	input.BackgroundColor3 = C.white
	input.ClearTextOnFocus = false
	input.Size = UDim2.fromOffset(200, 50)
	input.AnchorPoint = Vector2.new(0.5, 0)
	input.Position = UDim2.new(0.5, 0, 0, 4)
	input.Parent = sell
	Ui.corner(input, 14)
	Ui.outline(input, 4)
	local verdictLabel = Ui.text(sell, "", 20, C.white, 2.5)
	verdictLabel.Size = UDim2.new(1, -16, 0, 50)
	verdictLabel.Position = UDim2.fromOffset(8, 110)
	local shelfButton: Ui.Button
	local pedestalButton: Ui.Button
	local auctionButton: Ui.Button

	local function selectedItem(): Types.OwnedItem?
		return selected and Inventory.get(selected)
	end

	local function setPrice(value: number)
		local item = selectedItem()
		if not item then
			return
		end
		price = math.clamp(math.round(value), 1, Pricing.maxPrice(item.id, item.level))
		input.Text = tostring(price)
		local verdict = VERDICTS[Pricing.verdict(item.id, item.level, price)]
		local _, longest = Pricing.saleWindow(item.id, item.level, price)
		verdictLabel.TextColor3 = verdict.color
		verdictLabel.Text = if longest
			then `{verdict.text}\nSold within {Format.duration(longest)}.`
			else verdict.text
	end
	input.FocusLost:Connect(function()
		setPrice(tonumber(input.Text) or price)
	end)

	local function small(text: string, x: number, width: number, onActivated: () -> ())
		local colors = { C.purple, C.purpleDark }
		local button = Ui.button(sell, text, UDim2.fromOffset(width, 42), colors, 20, onActivated)
		button.base.AnchorPoint = Vector2.new(0.5, 0)
		button.base.Position = UDim2.new(0.5, x, 0, 64)
	end
	small("-10%", -128, 84, function()
		-- Au moins 1 pièce d'écart, même sur les petits prix.
		setPrice(math.min(price - 1, price * 0.9))
	end)
	small("Average price", 0, 160, function()
		local item = selectedItem()
		if item then
			setPrice(Pricing.value(item.id, item.level))
		end
	end)
	small("+10%", 128, 84, function()
		setPrice(math.max(price + 1, price * 1.1))
	end)

	local function listAs(kind: Types.ListingKind): () -> ()
		return function()
			if input:IsFocused() then
				input:ReleaseFocus()
				setPrice(tonumber(input.Text) or price)
			end
			if selected then
				Net.get("ListItem"):FireServer(selected, kind, price)
			end
		end
	end
	local function big(text: string, y: number, colors: { Color3 }, kind: Types.ListingKind): Ui.Button
		local button = Ui.button(sell, text, UDim2.new(1, -28, 0, 52), colors, 22, listAs(kind))
		button.base.Position = UDim2.fromOffset(14, y)
		return button
	end
	shelfButton = big("", 166, { C.green, C.greenDark }, "shelf")
	pedestalButton = big("", 226, { C.orange, C.orangeDark }, "pedestal")
	auctionButton = big("", 286, { C.pink, C.pinkDark }, "auction")

	-- Objet déjà en vente : où, à quel prix, et le bouton pour le reprendre.
	local status = Ui.text(hold, "", 22, C.white, 2.5)
	status.Size = UDim2.new(1, -24, 0, 130)
	status.Position = UDim2.fromOffset(12, 10)
	local takeBack = Ui.button(
		hold,
		"Take back",
		UDim2.new(1, -28, 0, 56),
		{ C.red, C.redDark },
		26,
		function()
			if selected then
				Net.get("UnlistItem"):FireServer(selected)
			end
		end
	)
	takeBack.base.Position = UDim2.fromOffset(14, 160)

	local function renderDetail()
		local item = selectedItem()
		Ui.clear(iconHolder)
		sell.Visible = item ~= nil and item.listing == nil
		hold.Visible = item ~= nil and item.listing ~= nil
		iconHolder.Visible = item ~= nil
		if not item then
			name.Text = if tab == "Sell" then "Pick an item" else ""
			state.Text, worth.Text = "", ""
			return
		end
		Ui.icon(iconHolder, Toy.item(item.id, item.level), UDim2.fromScale(1, 1))
		local def = Items[item.id]
		local rarity = Config.Rarities[def.rarity]
		name.Text = def.name
		state.Text = `{rarity.name} - {Style.Levels[item.level + 1].name}`
		state.TextColor3 = rarity.color:Lerp(C.white, 0.35)
		local bonus = Pricing.bonus(item.level)
		worth.Text = `Value: {Format.coins(Pricing.value(item.id, item.level))}`
			.. (if bonus > 0 then ` (+{math.round(bonus * 100)}%)` else "")

		local listing = item.listing
		if listing then
			local lines = { PLACES[listing.kind], `Price: {Format.coins(listing.price)}` }
			if listing.kind == "shelf" then
				table.insert(lines, VERDICTS[Pricing.verdict(item.id, item.level, listing.price)].text)
			elseif listing.kind == "auction" then
				table.insert(lines, if listing.bidder then `Best bid: {listing.bidder}` else "No bids yet")
			end
			status.Text = table.concat(lines, "\n")
			takeBack.set("Take back", listing.bidder == nil)
		end
	end

	local function renderReviews()
		Ui.clear(feedScroll)
		for index, review in reviews do
			local row = Ui.frame(feedScroll, "Review", UDim2.fromScale(1, 1), C.white)
			row.LayoutOrder = index
			Ui.corner(row, 16)
			Ui.outline(row, 3)
			local stripe = Ui.frame(row, "Mood", UDim2.new(0, 12, 1, -20), VERDICTS[review.verdict].color)
			stripe.Position = UDim2.fromOffset(10, 10)
			Ui.corner(stripe, 6)
			local quote = Ui.text(row, `"{review.text}"`, 20, C.ink, 0)
			quote.Position = UDim2.fromOffset(32, 6)
			quote.Size = UDim2.new(1, -42, 0, 42)
			quote.TextXAlignment = Enum.TextXAlignment.Left
			local about = Ui.text(row, `about your {Items[review.itemId].name}`, 16, C.purpleDark, 0)
			about.Position = UDim2.fromOffset(32, 48)
			about.Size = UDim2.new(1, -42, 0, 22)
			about.TextXAlignment = Enum.TextXAlignment.Left
		end
		feedEmpty.Visible = #reviews == 0
	end

	render = function()
		if not window.isOpen() then
			return
		end
		for tabName, face in tabButtons do
			face.BackgroundColor3 = if tabName == tab then C.goldLight else C.purple
		end
		feed.Visible = tab == "Reviews"
		left.Visible = tab ~= "Reviews"
		right.Visible = tab ~= "Reviews"
		if tab == "Reviews" then
			renderReviews()
			return
		end

		local onShelf, onPedestal = 0, 0
		for _, entry in
			Inventory.list(function(item)
				return item.listing ~= nil
			end)
		do
			if (entry.item.listing :: Types.Listing).kind == "shelf" then
				onShelf += 1
			else
				onPedestal += 1
			end
		end
		local pedestalsLeft = onPedestal < Config.PedestalsPerPlot
		shelfButton.set(
			`Sell to customers ({onShelf}/{Config.ShelvesPerPlot})`,
			onShelf < Config.ShelvesPerPlot
		)
		pedestalButton.set(`Sell to players ({onPedestal}/{Config.PedestalsPerPlot})`, pedestalsLeft)
		auctionButton.set(`Auction to players ({onPedestal}/{Config.PedestalsPerPlot})`, pedestalsLeft)

		local entries = Inventory.list(function(item)
			return (item.listing ~= nil) == (tab == "For sale") and not item.equipped
		end)
		local function choose(entry: Inventory.Entry)
			selected = entry.uid
			renderDetail()
			if not entry.item.listing then
				setPrice(Pricing.value(entry.item.id, entry.item.level))
			end
		end
		local kept: Inventory.Entry? = nil
		Ui.clear(scroll)
		for index, entry in entries do
			if entry.uid == selected then
				kept = entry
			end
			ItemCard.new(scroll, entry.item, function()
				choose(entry)
			end).LayoutOrder = index
		end
		empty.Visible = #entries == 0
		empty.Text = if tab == "Sell"
			then "Nothing to sell. Smash crates in the garage!"
			else "Nothing for sale yet."
		if kept then
			renderDetail() -- le prix en cours de saisie est conservé
		elseif entries[1] then
			choose(entries[1])
		else
			selected = nil
			renderDetail()
		end
	end

	Net.get("ShopVisit").OnClientEvent:Connect(function(visit: Types.Visit)
		local plot = Inventory.myPlot()
		if not plot or plot.Name ~= visit.plot then
			return
		end
		table.insert(reviews, 1, { text = visit.text, itemId = visit.itemId, verdict = visit.verdict })
		reviews[MAX_REVIEWS + 1] = nil
		if tab == "Reviews" and window.isOpen() then
			renderReviews()
		end
	end)
	ShopPrompts.addOwned("Tablet", "Tablet", function(anchor)
		tab = "Sell"
		selected = nil
		tablet = anchor
		window.open()
	end)
	ShopPrompts.closeWhenFar(window, function()
		return tablet
	end)
	Inventory.onChanged(render)
end

return TabletUI
