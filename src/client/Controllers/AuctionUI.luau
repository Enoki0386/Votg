--!strict
-- Auction house en plein écran, comme un théâtre : à gauche les bannières, au centre la scène.
-- Trois ventes en direct (conteneurs aux enchères) et trois lots à acheter autant qu'on veut.
-- Ici on ne fait qu'afficher et demander : prix, offres et tirages sont décidés par le serveur.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

type Banner = { kind: "auction" | "lot", index: number }
type BannerView = { face: Frame, label: TextLabel, color: Color3 }

local C = Style.Color
local WIDTH, HEIGHT = 1060, 620
local BIG_BID = 1.5
local DROP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local VELVET, VELVET_DARK = Color3.fromRGB(190, 36, 62), Color3.fromRGB(148, 22, 50)
local LOT_COLORS = { { C.teal, C.tealDark }, { C.blue, C.blueDark }, { C.orange, C.orangeDark } }
local ZONE = "garage"
local ROBUX = utf8.char(0xE002)

local AuctionUI = {}

-- Rideaux, lambrequin à festons et liserés dorés.
local function buildTheatre(overlay: Frame)
	for side = 0, 1 do
		for index = 0, 3 do
			local color = if index % 2 == 0 then VELVET else VELVET_DARK
			local fold = Ui.frame(overlay, "Curtain", UDim2.new(0.02, 1, 1, 0), color)
			fold.AnchorPoint = Vector2.new(side, 0)
			fold.Position = UDim2.fromScale(if side == 0 then index * 0.02 else 1 - index * 0.02, 0)
		end
		local trim = Ui.frame(overlay, "Trim", UDim2.new(0, 6, 1, 0), C.gold)
		trim.AnchorPoint = Vector2.new(side, 0)
		trim.Position = UDim2.fromScale(if side == 0 then 0.08 else 0.92, 0)
	end
	for index = 0, 15 do
		local color = if index % 2 == 0 then VELVET else VELVET_DARK
		local swag = Ui.frame(overlay, "Swag", UDim2.new(1 / 16, 1, 0.1, 0), color)
		swag.Position = UDim2.fromScale(index / 16, -0.035)
		Ui.corner(swag, 40)
		Ui.outline(swag, 3, C.gold)
	end
end

local function timeText(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

function AuctionUI.start()
	local house = Workspace:WaitForChild("Map"):WaitForChild("AuctionHouse")
	local door = house:WaitForChild("Door") :: BasePart
	local gui = Ui.screen("VotgAuction", 8)
	gui.IgnoreGuiInset = true
	gui.Enabled = false

	local overlay = Ui.frame(gui, "Theatre", UDim2.fromScale(1, 1))
	overlay.BackgroundTransparency = 0
	overlay.Active = true
	Ui.gradient(overlay, Color3.fromRGB(92, 48, 150), Color3.fromRGB(38, 20, 74))
	buildTheatre(overlay)
	local content = Ui.frame(overlay, "Content", UDim2.fromOffset(WIDTH, HEIGHT))
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.52)
	Ui.autoScale(content)

	local selected: Banner = { kind = "auction", index = 1 }
	local views: { [string]: BannerView } = {}
	local render: (full: boolean) -> ()
	local results: Frame

	-- En-tête : titre, pièces, croix.
	local title = Ui.plate(content, "Title", UDim2.fromOffset(330, 66), C.gold, C.goldDark, 20)
	title.base.Position = UDim2.fromOffset(0, 0)
	title.base.Rotation = -2
	Ui.text(title.face, "Auction House", 36, C.white, 4).ZIndex = 2
	local purse = Ui.frame(content, "Coins", UDim2.fromOffset(190, 46), C.ink)
	purse.Position = UDim2.fromOffset(WIDTH - 270, 8)
	Ui.corner(purse, 23)
	local coin = Ui.icon(purse, Toy.coin(), UDim2.fromOffset(54, 54))
	coin.Position = UDim2.fromOffset(-10, -5)
	local purseText = Ui.text(purse, "", 25, C.goldLight, 3)
	purseText.Position = UDim2.fromOffset(44, 0)
	purseText.Size = UDim2.new(1, -52, 1, 0)

	local function close()
		gui.Enabled = false
		results.Visible = false
	end
	local cross = Ui.plate(content, "Close", UDim2.fromOffset(60, 62), C.red, C.redDark, 18)
	cross.base.Position = UDim2.fromOffset(WIDTH - 62, 0)
	Ui.text(cross.face, "X", 38, C.white, 4).ZIndex = 2
	Ui.clickable(cross, close)

	-- Bannières, à gauche.
	local function heading(text: string, y: number)
		local label = Ui.text(content, text, 20, C.goldLight, 3)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.fromOffset(280, 26)
	end
	local function addBanner(banner: Banner, y: number, name: string, icon: { Toy.Piece }, colors: { Color3 })
		local plate = Ui.plate(content, name, UDim2.fromOffset(280, 70), colors[1], colors[2], 18)
		plate.base.Position = UDim2.fromOffset(0, y)
		local view = Ui.icon(plate.face, icon, UDim2.fromOffset(66, 60))
		view.Position = UDim2.fromOffset(6, 0)
		view.ZIndex = 2
		local label = Ui.text(plate.face, name, 20, C.white, 3)
		label.Position = UDim2.fromOffset(76, 0)
		label.Size = UDim2.new(1, -84, 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.ZIndex = 2
		Ui.clickable(plate, function()
			selected = banner
			results.Visible = false
			render(true)
		end)
		views[banner.kind .. banner.index] = { face = plate.face, label = label, color = colors[1] }
	end
	heading("LIVE AUCTIONS", 78)
	for index = 1, Config.ContainerCount do
		local y = 106 + (index - 1) * 78
		addBanner(
			{ kind = "auction", index = index },
			y,
			`Lot {index}`,
			Toy.gavel(),
			{ C.purple, C.purpleDark }
		)
	end
	heading("MYSTERY LOTS", 346)
	for index, lot in Config.Lots do
		local y = 374 + (index - 1) * 78
		addBanner({ kind = "lot", index = index }, y, lot.name, Toy.item(lot.featured, 2), LOT_COLORS[index])
	end

	-- Scène.
	local stage = Ui.frame(content, "Stage", UDim2.fromOffset(WIDTH - 300, HEIGHT - 84))
	stage.Position = UDim2.fromOffset(300, 80)
	stage.BackgroundTransparency = 0
	stage.ClipsDescendants = true
	Ui.gradient(stage, C.white, C.white)
	local stageGradient = stage:FindFirstChildOfClass("UIGradient") :: UIGradient
	Ui.corner(stage, 26)
	Ui.outline(stage, 6, C.gold)
	local art = Ui.frame(stage, "Art", UDim2.fromOffset(330, 330))
	art.Position = UDim2.fromOffset(24, 64)
	local name = Ui.text(stage, "", 42, C.white, 4.5)
	name.Position = UDim2.fromOffset(24, 12)
	name.Size = UDim2.new(1, -48, 0, 52)
	name.ZIndex = 3
	local info = Ui.text(stage, "", 23, C.white, 3)
	info.Position = UDim2.fromOffset(384, 76)
	info.Size = UDim2.fromOffset(356, 300)
	info.RichText = true
	info.LineHeight = 1.15
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextYAlignment = Enum.TextYAlignment.Center
	info.ZIndex = 3
	local caption = Ui.text(stage, "", 19, C.goldLight, 2.5)
	caption.Position = UDim2.fromOffset(24, 392)
	caption.Size = UDim2.fromOffset(330, 26)
	caption.ZIndex = 3
	local contents = Ui.frame(stage, "Contents", UDim2.new(1, -24, 0, ItemCard.Height))
	contents.Position = UDim2.fromOffset(12, 250)
	contents.ZIndex = 4

	-- Commandes d'une enchère : offre minimale, grosse offre, montant libre.
	local function state(): Instance
		return house:WaitForChild(`Container{selected.index}`)
	end
	local function minimum(): number
		local container = state()
		local price = container:GetAttribute("Price")
		return Pricing.nextBid(
			if typeof(price) == "number" then price else 0,
			container:GetAttribute("Bidder") ~= nil,
			Config.ContainerMinRaise
		)
	end
	local function send(amount: number)
		if not results.Visible then
			Net.get("BidContainer"):FireServer(selected.index, amount)
		end
	end
	local bidding = Ui.frame(stage, "Bidding", UDim2.new(1, 0, 0, 92))
	bidding.Position = UDim2.new(0, 0, 1, -100)
	bidding.ZIndex = 3
	local green, orange = { C.green, C.greenDark }, { C.orange, C.orangeDark }
	local bid = Ui.button(bidding, "", UDim2.fromOffset(210, 66), green, 23, function()
		send(minimum())
	end)
	bid.base.Position = UDim2.fromOffset(24, 12)
	local bigBid = Ui.button(bidding, "", UDim2.fromOffset(190, 66), orange, 23, function()
		send(math.ceil(minimum() * BIG_BID))
	end)
	bigBid.base.Position = UDim2.fromOffset(246, 12)
	local input = Instance.new("TextBox")
	input.Font = Style.Font
	input.TextSize = 24
	input.TextColor3 = C.ink
	input.PlaceholderText = "Your bid"
	input.Text = ""
	input.BackgroundColor3 = C.white
	input.Size = UDim2.fromOffset(150, 58)
	input.Position = UDim2.fromOffset(452, 14)
	input.Parent = bidding
	Ui.corner(input, 14)
	Ui.outline(input, 4)
	local custom = Ui.button(bidding, "Bid", UDim2.fromOffset(110, 66), { C.pink, C.pinkDark }, 25, function()
		local amount = tonumber(input.Text)
		if amount and amount == amount and amount < math.huge then
			send(math.floor(amount))
			input.Text = ""
		end
	end)
	custom.base.Position = UDim2.fromOffset(616, 12)

	-- Commandes d'un lot.
	local buying = Ui.frame(stage, "Buying", UDim2.new(1, 0, 0, 92))
	buying.Position = UDim2.new(0, 0, 1, -100)
	buying.ZIndex = 3
	local buyButtons: { Ui.Button } = {}
	for index, amount in Config.LotAmounts do
		local colors = if index == 1 then green else { C.gold, C.goldDark }
		local button = Ui.button(buying, "", UDim2.fromOffset(340, 70), colors, 25, function()
			-- Un clic à travers le résultat affiché achèterait sans le vouloir.
			if not results.Visible then
				Net.get("BuyLot"):FireServer(selected.index, amount)
			end
		end)
		button.base.Position = UDim2.fromOffset(28 + (index - 1) * 364, 10)
		buyButtons[index] = button
	end

	-- Résultat d'un achat : les cartes tombent une à une, sans quitter l'écran.
	results = Ui.frame(content, "Results", UDim2.fromScale(1, 1), C.ink)
	results.BackgroundTransparency = 0.08
	results.Visible = false
	results.Active = true
	results.ZIndex = 30
	Ui.corner(results, 26)
	local resultTitle = Ui.text(results, "", 44, C.goldLight, 4)
	resultTitle.Position = UDim2.fromOffset(0, 26)
	resultTitle.Size = UDim2.new(1, 0, 0, 56)
	local board = Ui.frame(results, "Board", UDim2.new(1, 0, 0, 360))
	board.Position = UDim2.fromOffset(0, 110)
	local back = Ui.button(results, "Continue", UDim2.fromOffset(260, 68), green, 28, function()
		results.Visible = false
	end)
	back.base.AnchorPoint = Vector2.new(0.5, 0)
	back.base.Position = UDim2.new(0.5, 0, 1, -104)

	local showing = 0
	local function showResults(itemIds: { string }, discovered: { string })
		if not gui.Enabled then
			return
		end
		showing += 1
		local mine = showing
		Ui.clear(board)
		results.Visible = true
		resultTitle.Text = if #itemIds == 1 then "You got..." else `You got {#itemIds} items!`
		local isNew: { [string]: boolean } = {}
		for _, itemId in discovered do
			isNew[itemId] = true
		end
		local columns = math.min(#itemIds, 5)
		local rows = math.ceil(#itemIds / 5)
		for index, itemId in itemIds do
			local column, row = (index - 1) % 5, (index - 1) // 5
			local x = WIDTH / 2 + (column - (columns - 1) / 2) * 150 - ItemCard.Width / 2
			local y = 180 + (row - (rows - 1) / 2) * 184 - ItemCard.Height / 2
			local holder = Ui.frame(board, "Card", UDim2.fromOffset(ItemCard.Width, ItemCard.Height))
			holder.Position = UDim2.fromOffset(x, y - 60)
			ItemCard.new(holder, { id = itemId, level = 0 })
			if isNew[itemId] then
				isNew[itemId] = nil
				Ui.ribbon(holder, "NEW!")
			end
			TweenService:Create(holder, DROP, { Position = UDim2.fromOffset(x, y) }):Play()
			task.wait(0.08)
			if showing ~= mine then
				return
			end
		end
	end

	local shownArt = ""
	local function setArt(key: string, pieces: { Toy.Piece }, hidden: boolean, color: Color3)
		if shownArt == key then
			return
		end
		shownArt = key
		Ui.clear(art)
		Ui.rays(art, color, 420)
		local view = Ui.icon(art, pieces, UDim2.fromScale(0.9, 0.9))
		view.Position = UDim2.fromScale(0.05, 0.05)
		view.ZIndex = 2
		if hidden then
			view.ImageColor3 = Color3.new(0, 0, 0)
		end
	end

	local shownContents = ""
	local function setContents(list: string)
		if shownContents == list then
			return
		end
		shownContents = list
		Ui.clear(contents)
		if list == "" then
			return
		end
		local itemIds = string.split(list, ",")
		for index, itemId in itemIds do
			if Items[itemId] then
				local holder = Ui.frame(contents, "Card", UDim2.fromOffset(ItemCard.Width, ItemCard.Height))
				holder.Position = UDim2.new(0.5, (index - 1 - #itemIds / 2) * 122, 0, 0)
				ItemCard.new(holder, { id = itemId, level = 0 })
			end
		end
	end

	local function renderAuction()
		local container = state()
		local tierIndex = container:GetAttribute("Tier")
		local hint = container:GetAttribute("Hint")
		if typeof(tierIndex) ~= "number" or typeof(hint) ~= "string" then
			return
		end
		local tier = Config.ContainerTiers[tierIndex]
		local color = Style.Containers[tierIndex]
		stageGradient.Color = ColorSequence.new(color, color:Lerp(C.ink, 0.5))
		name.Text = tier.name
		local list = container:GetAttribute("Contents")
		local opened = typeof(list) == "string"
		setContents(if opened then list :: string else "")
		art.Visible = not opened
		caption.Visible = not opened
		caption.Text = "One of the items inside"
		setArt(`hint:{hint}`, Toy.item(hint, 1), true, C.white)

		local price, leader = container:GetAttribute("Price"), container:GetAttribute("Bidder")
		local phase = container:GetAttribute("Phase")
		local target = container:GetAttribute(if phase == "live" then "EndsAt" else "StartsAt")
		local left = (if typeof(target) == "number" then target else 0) - Workspace:GetServerTimeNow()
		local mine = container:GetAttribute("BidderId") == Players.LocalPlayer.UserId
		local lines = { `{container:GetAttribute("Count")} mystery items` }
		local amount = Format.coins(if typeof(price) == "number" then price else 0)
		if phase == "opening" then
			table.insert(lines, if leader then `SOLD to {leader}\nfor {amount}` else "Nobody made a bid.")
		else
			table.insert(lines, if leader then `Best bid: {amount}\nby {leader}` else `Starts at {amount}`)
			table.insert(
				lines,
				`{if phase == "live" then "Ends in" else "Bidding starts in"} {timeText(left)}`
			)
		end
		info.Text = table.concat(lines, "\n\n")
		info.TextSize = 23
		info.Position = UDim2.fromOffset(if opened then 200 else 384, 76)
		info.Size = UDim2.fromOffset(356, if opened then 160 else 300)

		local low, high = minimum(), math.ceil(minimum() * BIG_BID)
		local open = phase == "live" and left > 0 and not mine
		local coins = Inventory.coins()
		bid.set(if mine then "You lead!" else `Bid {Format.number(low)}`, open and coins >= low)
		bigBid.set(`Bid {Format.number(high)}`, open and coins >= high)
		custom.set("Bid", open and coins >= low)
	end

	-- Prix en Robux, demandé une fois à Roblox : il peut varier selon le joueur.
	local robuxPrices: { [number]: number } = {}
	local asked: { [number]: boolean } = {}
	local function robuxPrice(productId: number): number?
		if not asked[productId] then
			asked[productId] = true
			task.spawn(function()
				local ok, product = pcall(function()
					return MarketplaceService:GetProductInfoAsync(productId, Enum.InfoType.Product)
				end)
				local price: unknown = if ok then (product :: any).PriceInRobux else nil
				if typeof(price) == "number" then
					robuxPrices[productId] = price
					render(true)
				else
					task.wait(5)
					asked[productId] = nil
				end
			end)
		end
		return robuxPrices[productId]
	end

	local function renderLot()
		local lot = Config.Lots[selected.index]
		local colors = LOT_COLORS[selected.index]
		stageGradient.Color = ColorSequence.new(colors[1], colors[2]:Lerp(C.ink, 0.35))
		setContents("")
		art.Visible, caption.Visible = true, true
		name.Text = lot.name
		caption.Text = `{Items[lot.featured].name} can be inside!`
		setArt(`lot:{selected.index}`, Toy.item(lot.featured, 2), false, C.goldLight)
		-- Roblox impose d'afficher chaque objet possible avec sa chance exacte.
		local lines = { "1 random item. Chance of each (rounded):" }
		for _, outcome in Loot.outcomes(ZONE, lot.rarityWeights) do
			local hex = Config.Rarities[outcome.rarity].color:Lerp(C.white, 0.35):ToHex()
			local names: { string } = {}
			for _, itemId in outcome.itemIds do
				table.insert(names, Items[itemId].name)
			end
			table.insert(
				lines,
				`<font color="#{hex}">{string.format("%.2f", outcome.chance * 100)}%{if #names > 1
					then " each"
					else ""}</font>  {table.concat(names, ", ")}`
			)
		end
		info.Text = table.concat(lines, "\n")
		info.TextSize = 18
		info.Position = UDim2.fromOffset(384, 76)
		info.Size = UDim2.fromOffset(356, 300)
		for index, amount in Config.LotAmounts do
			if lot.products then
				local allowed = Players.LocalPlayer:GetAttribute("PaidRandom") == true
				local productId = lot.products[index]
				if not allowed then
					buyButtons[index].set("Not available here", false)
				elseif productId > 0 then
					local robux = robuxPrice(productId)
					buyButtons[index].set(`Open {amount}: {ROBUX}{robux or "..."}`, robux ~= nil)
				else
					local studio = RunService:IsStudio()
					buyButtons[index].set(
						if studio then `Open {amount}: Studio test` else "Coming soon!",
						studio
					)
				end
			else
				local price = (lot.price or 0) * amount
				buyButtons[index].set(`Open {amount}: {Format.coins(price)}`, Inventory.coins() >= price)
			end
		end
	end

	render = function(full: boolean)
		purseText.Text = Format.number(Inventory.coins())
		for key, view in views do
			local active = key == selected.kind .. selected.index
			view.face.BackgroundColor3 = if active then C.goldLight else view.color
		end
		for index = 1, Config.ContainerCount do
			local tierIndex = house:WaitForChild(`Container{index}`):GetAttribute("Tier")
			if typeof(tierIndex) == "number" then
				views[`auction{index}`].label.Text = Config.ContainerTiers[tierIndex].name
			end
		end
		bidding.Visible = selected.kind == "auction"
		buying.Visible = selected.kind == "lot"
		if selected.kind == "auction" then
			renderAuction()
		elseif full then
			renderLot()
		end
	end

	local prompt = ShopPrompts.add(door, "Enter", function()
		Window.closeCurrent()
		gui.Enabled = true
		render(true)
	end)
	prompt.MaxActivationDistance = 16
	prompt.Enabled = true
	Net.get("LotOpened").OnClientEvent:Connect(showResults)
	for _, attribute in { "Coins", "PaidRandom" } do
		Players.LocalPlayer:GetAttributeChangedSignal(attribute):Connect(function()
			if gui.Enabled then
				render(true)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			if gui.Enabled then
				local character = Players.LocalPlayer.Character
				local away = not character
					or (character:GetPivot().Position - door.Position).Magnitude > Config.HouseReach
				if away then
					close()
				else
					render(false)
				end
			end
		end
	end)
end

return AuctionUI
