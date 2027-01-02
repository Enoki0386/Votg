--!strict
-- Boutique d'un autre joueur : voir tout ce qui est en vente, acheter, enchérir, laisser un « like ».
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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

local C = Style.Color

type Offer = {
	sellerId: number,
	uid: string,
	itemId: string,
	level: number,
	effects: Types.Effects?,
	listing: Types.Listing,
}

-- Enchères sur les piliers, prix fixes sur les étagères.
local places: { [string]: number } = { Pedestal = Config.PedestalsPerPlot, Shelf = Config.ShelvesPerPlot }

local OfferUI = {}

-- Lit l'offre affichée par le serveur sur une étagère ou un pilier.
local function readOffer(shelf: BasePart): Offer?
	local plot = shelf.Parent
	local sellerId = plot and plot:GetAttribute("OwnerUserId")
	local uid = shelf:GetAttribute("Uid")
	local itemId = shelf:GetAttribute("ItemId")
	local level = shelf:GetAttribute("Level")
	local price = shelf:GetAttribute("Price")
	if
		typeof(sellerId) ~= "number"
		or typeof(uid) ~= "string"
		or typeof(itemId) ~= "string"
		or typeof(level) ~= "number"
		or typeof(price) ~= "number"
		or not Items[itemId]
	then
		return nil
	end
	return {
		sellerId = sellerId,
		uid = uid,
		itemId = itemId,
		level = level,
		effects = Pricing.decodeEffects(shelf:GetAttribute("Effects")),
		listing = {
			kind = shelf:GetAttribute("Kind") :: any,
			slot = 0,
			price = price,
			endsAt = shelf:GetAttribute("EndsAt") :: any,
			bidder = shelf:GetAttribute("Bidder") :: any,
		},
	}
end

function OfferUI.start(gui: ScreenGui)
	local plot: Instance? = nil
	local counter: BasePart? = nil
	local selected: string? = nil
	local shownUid: string? = nil
	local signature = ""
	local window = Window.new(gui, "Shop", "shop", Vector2.new(880, 520), nil, function()
		plot = nil
	end)

	local like = Ui.button(
		window.panel,
		"Like this shop",
		UDim2.fromOffset(200, 46),
		{ C.pink, C.pinkDark },
		21,
		function()
			local ownerId = plot and plot:GetAttribute("OwnerUserId")
			if ownerId then
				Net.get("LikeShop"):FireServer(ownerId)
			end
		end
	)
	like.base.Position = UDim2.new(1, -262, 0, 8)
	local owner = Ui.text(window.panel, "", 21, C.white, 3)
	owner.Position = UDim2.fromOffset(312, 10)
	owner.Size = UDim2.fromOffset(290, 42)
	owner.TextXAlignment = Enum.TextXAlignment.Left

	local left = Ui.frame(window.well, "List", UDim2.new(0, 560, 1, 0))
	local empty = Ui.text(left, "Nothing for sale right now. Come back later!", 24)
	empty.Size = UDim2.new(1, -60, 1, 0)
	empty.Position = UDim2.fromOffset(30, 0)
	local render: () -> ()
	local grid = CardGrid.new(left, function(entry)
		selected = entry.uid
		render()
	end)

	local right = Ui.frame(window.well, "Detail", UDim2.new(1, -576, 1, -16), C.blueDark)
	right.Position = UDim2.fromOffset(568, 8)
	Ui.corner(right, 16)
	local iconHolder = Ui.frame(right, "Icon", UDim2.fromOffset(120, 120), C.blueLight)
	iconHolder.AnchorPoint = Vector2.new(0.5, 0)
	iconHolder.Position = UDim2.new(0.5, 0, 0, 10)
	Ui.corner(iconHolder, 18)
	local info = Ui.text(right, "", 19, C.white, 2.5)
	info.Position = UDim2.fromOffset(8, 134)
	info.Size = UDim2.new(1, -16, 0, 166)

	local function offers(): { Offer }
		local list: { Offer } = {}
		if plot then
			for kind, total in places do
				for slot = 1, total do
					local place = plot:FindFirstChild(`{kind}{slot}`)
					local offer = if place and place:IsA("BasePart") then readOffer(place) else nil
					if offer then
						table.insert(list, offer)
					end
				end
			end
		end
		return list
	end
	local function selectedOffer(list: { Offer }): Offer?
		for _, offer in list do
			if offer.uid == selected then
				return offer
			end
		end
		return list[1]
	end

	local action = Ui.button(right, "", UDim2.new(1, -24, 0, 60), { C.green, C.greenDark }, 21, function()
		local offer = selectedOffer(offers())
		if not offer then
			return
		end
		if offer.listing.kind == "auction" then
			Net.get("BidItem"):FireServer(offer.sellerId, offer.uid, Pricing.minBid(offer.listing))
		else
			Net.get("BuyItem"):FireServer(offer.sellerId, offer.uid, offer.listing.price)
		end
	end)
	action.base.AnchorPoint = Vector2.new(0, 1)
	action.base.Position = UDim2.new(0, 12, 1, -12)

	local function renderDetail(offer: Offer)
		if shownUid ~= offer.uid then
			shownUid = offer.uid
			Ui.clear(iconHolder)
			Ui.icon(iconHolder, Toy.item(offer.itemId, offer.level), UDim2.fromScale(1, 1))
		end
		local listing = offer.listing
		local lines = {
			Items[offer.itemId].name,
			`Value: {Format.coins(Pricing.value(offer.itemId, offer.level))}`,
			Pricing.effectText({ id = offer.itemId, level = offer.level, effects = offer.effects }),
		}
		if listing.kind == "auction" then
			local seconds = math.max(0, math.ceil((listing.endsAt or 0) - Workspace:GetServerTimeNow()))
			table.insert(
				lines,
				if listing.bidder
					then `Best bid: {Format.coins(listing.price)} by {listing.bidder}`
					else `Starts at {Format.coins(listing.price)}`
			)
			table.insert(lines, `Ends in {string.format("%d:%02d", seconds // 60, seconds % 60)}`)
			local nextBid = Pricing.minBid(listing)
			if listing.bidder == Players.LocalPlayer.DisplayName then
				action.set("You're winning!", false)
			else
				action.set(`Bid {Format.coins(nextBid)}`, Inventory.coins() >= nextBid and seconds > 0)
			end
		else
			table.insert(lines, `Price: {Format.coins(listing.price)}`)
			action.set(`Buy for {Format.coins(listing.price)}`, Inventory.coins() >= listing.price)
		end
		info.Text = table.concat(lines, "\n")
	end

	render = function()
		local ownerId = plot and plot:GetAttribute("OwnerUserId")
		local seller = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
		if not plot or not seller then
			window.close()
			return
		end
		local likes = plot:GetAttribute("Likes")
		owner.Text = `{seller.DisplayName} - {if typeof(likes) == "number" then likes else 0} likes`
		local list = offers()
		-- La grille n'est refaite que si les objets proposés ont changé.
		local uids: { string } = {}
		for _, offer in list do
			table.insert(uids, offer.uid)
		end
		local newSignature = `{ownerId}:{table.concat(uids, ",")}`
		if newSignature ~= signature then
			signature = newSignature
			local entries: { Inventory.Entry } = {}
			for _, offer in list do
				table.insert(entries, {
					uid = offer.uid,
					item = { id = offer.itemId, level = offer.level, effects = offer.effects },
				})
			end
			grid.update(entries)
		end
		empty.Visible = #list == 0
		local offer = selectedOffer(list)
		right.Visible = offer ~= nil
		if offer then
			renderDetail(offer)
		end
	end

	for _, shop in Inventory.plots():GetChildren() do
		local function open(anchor: BasePart, uid: string?)
			plot = shop
			counter = anchor
			selected = uid
			shownUid = nil
			signature = ""
			window.open()
			render()
		end
		local function isVisitor(): boolean
			local ownerId = shop:GetAttribute("OwnerUserId")
			return ownerId ~= nil and ownerId ~= Players.LocalPlayer.UserId
		end
		local desk = shop:WaitForChild("Browse") :: BasePart
		local browse = ShopPrompts.add(desk, "Browse shop", function()
			open(desk, nil)
		end)
		local function refresh()
			browse.Enabled = isVisitor()
		end
		shop:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
		refresh()
		-- Devant un pilier, la fenêtre s'ouvre directement sur son enchère.
		for slot = 1, Config.PedestalsPerPlot do
			local pedestal = shop:WaitForChild(`Pedestal{slot}`) :: BasePart
			local bid = ShopPrompts.add(pedestal, "Bid", function()
				open(pedestal, pedestal:GetAttribute("Uid") :: any)
			end)
			local function refreshBid()
				bid.Enabled = isVisitor() and pedestal:GetAttribute("Uid") ~= nil
			end
			pedestal:GetAttributeChangedSignal("Uid"):Connect(refreshBid)
			shop:GetAttributeChangedSignal("OwnerUserId"):Connect(refreshBid)
			refreshBid()
		end
	end
	ShopPrompts.closeWhenFar(window, function()
		return counter
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if window.isOpen() then
				render()
			end
		end
	end)
end

return OfferUI
