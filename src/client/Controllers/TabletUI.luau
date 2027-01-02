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
local CardGrid = require(script.Parent.Parent.CardGrid)
local Inventory = require(script.Parent.Parent.Inventory)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

type Tab = "Sell" | "For sale" | "Reviews"
type Review = { text: string, verdict: Types.Verdict, price: number, buys: boolean }
type Log = { item: Types.OwnedItem, list: { Review } }

local C = Style.Color
local MAX_REVIEWS = 12 -- par objet
local MAX_TOTAL = 50 -- en tout : au-delà, les plus anciens sont effacés
local MAX_ITEMS = 24 -- objets dont on garde les avis
local VERDICTS: { [Types.Verdict]: { text: string, color: Color3 } } = {
	steal = { text = "Bargain! Sells very fast.", color = C.green },
	fair = { text = "Fair price.", color = C.goldLight },
	pricey = { text = "Pricey. Customers will hesitate.", color = C.orange },
	absurd = { text = "Too expensive! Nobody will buy it.", color = C.red },
}
local PLACES: { [Types.ListingKind]: string } = {
	shelf = "On your shelves, for customers and players",
	auction = "Auction to players, on a pedestal",
}
local MOODS: { [Types.Verdict]: string } = {
	steal = "Loves the price",
	fair = "Likes the price",
	pricey = "Finds it pricey",
	absurd = "Finds it way too expensive",
}

local TabletUI = {}

function TabletUI.start(gui: ScreenGui)
	local tab: Tab = "Sell"
	local selected: string? = nil
	local price = 1
	local logs: { [string]: Log } = {} -- avis par objet
	local logOrder: { string } = {} -- du plus ancien au plus récent
	local tablet: BasePart? = nil
	local render: () -> ()

	local window = Window.new(gui, "Tablet", "coin", Vector2.new(900, 560), function()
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
	local choose: (entry: Inventory.Entry) -> ()
	local grid = CardGrid.new(left, function(entry)
		choose(entry)
	end, function(frame, entry)
		local log = logs[entry.uid]
		local count = if log then #log.list else 0
		Ui.ribbon(
			frame,
			if tab ~= "Reviews" then nil elseif count == 1 then "1 review" else `{count} reviews`
		)
	end)
	local empty = Ui.text(left, "", 24)
	empty.Size = UDim2.new(1, -60, 1, 0)
	empty.Position = UDim2.fromOffset(30, 0)

	-- Détail de l'objet choisi.
	local right = Ui.frame(window.well, "Detail", UDim2.new(1, -456, 1, -16), C.slot)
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

	local feed = Ui.frame(right, "Reviews", UDim2.new(1, 0, 1, -122))
	feed.Position = UDim2.fromOffset(0, 122)
	local advice = Ui.text(feed, "", 18, C.white, 2.5)
	advice.Size = UDim2.new(1, -16, 0, 44)
	advice.Position = UDim2.fromOffset(8, 0)
	local feedList = Ui.frame(feed, "List", UDim2.new(1, 0, 1, -44))
	feedList.Position = UDim2.fromOffset(0, 44)
	local feedScroll = Ui.grid(feedList, Vector2.new(362, 68))
	local feedEmpty = Ui.text(feedList, "", 23)

	-- Prix : saisie libre, -10 %, +10 %, retour au prix moyen. L'écart est fixe : + puis - revient au départ.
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
	verdictLabel.TextScaled = true
	verdictLabel.Size = UDim2.new(1, -16, 0, 50)
	verdictLabel.Position = UDim2.fromOffset(8, 110)
	local shelfButton: Ui.Button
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
			then `{verdict.text}\n{Format.duration(longest)} at most, x{Config.PresenceSpeed} faster if you stay in your shop.`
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
	local function nudge(direction: number)
		local item = selectedItem()
		if item then
			setPrice(price + direction * Pricing.priceStep(item.id, item.level))
		end
	end
	small("-10%", -128, 84, function()
		nudge(-1)
	end)
	small("Average price", 0, 160, function()
		local item = selectedItem()
		if item then
			setPrice(Pricing.value(item.id, item.level))
		end
	end)
	small("+10%", 128, 84, function()
		nudge(1)
	end)

	-- Durée de l'enchère, choisie avant de la lancer.
	local minutes = Config.AuctionDefaultMinutes
	local function listAs(kind: Types.ListingKind): () -> ()
		return function()
			if input:IsFocused() then
				input:ReleaseFocus()
				setPrice(tonumber(input.Text) or price)
			end
			if selected then
				Net.get("ListItem"):FireServer(selected, kind, price, minutes)
			end
		end
	end
	local function big(text: string, y: number, colors: { Color3 }, kind: Types.ListingKind): Ui.Button
		local button = Ui.button(sell, text, UDim2.new(1, -28, 0, 52), colors, 22, listAs(kind))
		button.base.Position = UDim2.fromOffset(14, y)
		return button
	end
	shelfButton = big("", 166, { C.green, C.greenDark }, "shelf")
	auctionButton = big("", 226, { C.pink, C.pinkDark }, "auction")
	local lasts = Ui.text(sell, "Auction time", 17, C.white, 2.5)
	lasts.Size = UDim2.fromOffset(100, 42)
	lasts.Position = UDim2.fromOffset(14, 286)
	local durations: { [number]: Ui.Button } = {}
	local function showDuration()
		for value, button in durations do
			button.recolor(if value == minutes then { C.gold, C.goldDark } else { C.purple, C.purpleDark })
		end
	end
	for index, value in Config.AuctionMinutes do
		local button = Ui.button(
			sell,
			if value == 60 then "1 h" else `{value} min`,
			UDim2.fromOffset(62, 42),
			{ C.purple, C.purpleDark },
			16,
			function()
				minutes = value
				showDuration()
			end
		)
		button.base.Position = UDim2.fromOffset(118 + (index - 1) * 68, 286)
		durations[value] = button
	end
	showDuration()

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

	-- Avis reçus par l'objet choisi, du plus récent au plus ancien.
	local function renderReviews()
		Ui.clear(feedScroll)
		local log = selected and logs[selected]
		feedEmpty.Visible = selected ~= nil and log == nil
		feedEmpty.Text = "No reviews yet for this item."
		local item = selectedItem()
		if item and item.listing then
			local verdict = VERDICTS[Pricing.verdict(item.id, item.level, item.listing.price)]
			advice.Text = `{Format.coins(item.listing.price)}: {verdict.text}`
			advice.TextColor3 = verdict.color
		else
			advice.Text = if selected then "No longer for sale." else ""
			advice.TextColor3 = C.white
		end
		if not log then
			return
		end
		for index, review in log.list do
			local row = Ui.frame(feedScroll, "Review", UDim2.fromScale(1, 1), C.white)
			row.LayoutOrder = index
			Ui.corner(row, 14)
			local color = VERDICTS[review.verdict].color
			local stripe = Ui.frame(row, "Mood", UDim2.new(0, 10, 1, -16), color)
			stripe.Position = UDim2.fromOffset(8, 8)
			Ui.corner(stripe, 5)
			local quote = Ui.text(row, `"{review.text}"`, 18, C.ink, 0)
			quote.Position = UDim2.fromOffset(28, 4)
			quote.Size = UDim2.new(1, -36, 0, 40)
			quote.TextXAlignment = Enum.TextXAlignment.Left
			local about = if review.buys then "Bought it" else MOODS[review.verdict]
			local mood = Ui.text(row, `{about} - {Format.coins(review.price)}`, 15, C.purpleDark, 0)
			mood.Position = UDim2.fromOffset(28, 44)
			mood.Size = UDim2.new(1, -36, 0, 20)
			mood.TextXAlignment = Enum.TextXAlignment.Left
		end
	end

	local function renderDetail()
		local item = selectedItem()
		local reviewing = tab == "Reviews"
		-- Un objet vendu garde ses avis : on montre alors sa dernière apparence connue.
		if reviewing and not item and selected and logs[selected] then
			item = logs[selected].item
		end
		Ui.clear(iconHolder)
		sell.Visible = not reviewing and item ~= nil and item.listing == nil
		hold.Visible = not reviewing and item ~= nil and item.listing ~= nil
		feed.Visible = reviewing
		if reviewing then
			renderReviews()
		end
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
				if listing.sellAt then
					table.insert(lines, "Keeps selling while you're offline.")
				end
			elseif listing.kind == "auction" then
				table.insert(lines, if listing.bidder then `Best bid: {listing.bidder}` else "No bids yet")
			end
			status.Text = table.concat(lines, "\n")
			takeBack.set("Take back", listing.bidder == nil)
		end
	end

	-- Objets en vente ou déjà commentés ; les derniers commentés en premier.
	local function reviewedEntries(): { Inventory.Entry }
		local entries: { Inventory.Entry } = {}
		for index = #logOrder, 1, -1 do
			local uid = logOrder[index]
			table.insert(entries, { uid = uid, item = logs[uid].item })
		end
		for _, entry in
			Inventory.list(function(item)
				return item.listing ~= nil and item.listing.kind == "shelf"
			end)
		do
			if not logs[entry.uid] then
				table.insert(entries, entry)
			end
		end
		return entries
	end

	choose = function(entry)
		selected = entry.uid
		renderDetail()
		if tab == "Sell" then
			setPrice(Pricing.value(entry.item.id, entry.item.level))
		end
	end

	render = function()
		if not window.isOpen() then
			return
		end
		for tabName, face in tabButtons do
			face.BackgroundColor3 = if tabName == tab then C.goldLight else C.purple
		end
		local function used(kind: Types.ListingKind): number
			return #Inventory.list(function(item)
				return item.listing ~= nil and item.listing.kind == kind
			end)
		end
		local shelves, pedestals = used("shelf"), used("auction")
		shelfButton.set(
			`Put on my shelves ({shelves}/{Config.ShelvesPerPlot})`,
			shelves < Config.ShelvesPerPlot
		)
		auctionButton.set(
			`Auction on a pedestal ({pedestals}/{Config.PedestalsPerPlot})`,
			pedestals < Config.PedestalsPerPlot
		)

		local entries = if tab == "Reviews"
			then reviewedEntries()
			else Inventory.list(function(item)
				return (item.listing ~= nil) == (tab == "For sale") and not item.equipped
			end)
		local kept = false
		for _, entry in entries do
			kept = kept or entry.uid == selected
		end
		grid.update(entries)
		empty.Visible = #entries == 0
		empty.Text = if tab == "Sell"
			then "Nothing to sell. Smash crates in the garage!"
			elseif tab == "For sale" then "Nothing for sale yet."
			else "No reviews yet. Put items on your shelves and customers will talk!"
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
		local log: Log = logs[visit.uid] or { item = { id = visit.itemId, level = visit.level }, list = {} }
		logs[visit.uid] = log
		local index = table.find(logOrder, visit.uid)
		if index then
			table.remove(logOrder, index)
		end
		table.insert(logOrder, visit.uid)
		if #logOrder > MAX_ITEMS then
			logs[table.remove(logOrder, 1) :: string] = nil
		end
		table.insert(
			log.list,
			1,
			{ text = visit.text, verdict = visit.verdict, price = visit.price, buys = visit.buys }
		)
		if #log.list > MAX_REVIEWS then
			table.remove(log.list)
		end
		local count = 0
		for _, other in logs do
			count += #other.list
		end
		while count > MAX_TOTAL do
			local oldest = logs[logOrder[1]]
			table.remove(oldest.list)
			count -= 1
			if #oldest.list == 0 then
				logs[table.remove(logOrder, 1) :: string] = nil
			end
		end
		if tab == "Reviews" then
			render()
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
