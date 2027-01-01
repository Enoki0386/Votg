--!strict
-- Piliers : vente à prix fixe et enchères entre joueurs du même serveur.
-- Un échange se fait d'un bloc, sans attente entre le paiement et la remise de l'objet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

type Bid = { player: Player, amount: number }
type Auction = {
	seller: Player,
	uid: string,
	listing: Types.Listing,
	startPrice: number,
	bids: { Bid }, -- seule la dernière réserve des pièces
}

local auctions: { [Types.Listing]: Auction } = {}
local mayAnnounce = RateLimit.new(30)

local Auctions = {}

local function notify(player: Player, text: string)
	Net.get("Notify"):FireClient(player, text)
end

-- Donne l'objet à l'acheteur et les pièces au vendeur. Le paiement de l'acheteur est déjà pris.
local function transfer(
	seller: Player,
	sellerData: Types.PlayerSave,
	uid: string,
	buyer: Player,
	buyerData: Types.PlayerSave,
	price: number
)
	local item = sellerData.inventory[uid]
	sellerData.inventory[uid] = nil
	Inventory.add(buyerData, item.id, item.level)
	sellerData.itemsSold += 1
	seller:SetAttribute("ItemsSold", sellerData.itemsSold)
	Wallet.add(seller, sellerData, price)
	Inventory.sync(seller, sellerData)
	Inventory.sync(buyer, buyerData)
	PlayerData.saveNow(seller)
	PlayerData.saveNow(buyer)
	local name = Items[item.id].name
	notify(seller, `{buyer.DisplayName} bought your {name} for {Format.coins(price)}!`)
	notify(buyer, `You got the {name} for {Format.coins(price)}!`)
end

function Auctions.open(seller: Player, uid: string, listing: Types.Listing, itemId: string)
	listing.endsAt = Workspace:GetServerTimeNow() + Config.AuctionSeconds
	auctions[listing] = {
		seller = seller,
		uid = uid,
		listing = listing,
		startPrice = listing.price,
		bids = {},
	}
	if mayAnnounce(seller) then
		for _, player in Players:GetPlayers() do
			if player ~= seller then
				notify(player, `{seller.DisplayName} is auctioning a {Items[itemId].name}!`)
			end
		end
	end
end

-- Retire une enchère sans offre. Renvoie false si quelqu'un a déjà enchéri.
function Auctions.cancel(listing: Types.Listing): boolean
	local auction = auctions[listing]
	if auction and #auction.bids > 0 then
		return false
	end
	auctions[listing] = nil
	return true
end

local function releaseTop(auction: Auction)
	local top = auction.bids[#auction.bids]
	if top then
		Wallet.unreserve(top.player, top.amount)
	end
end

local function publishTop(auction: Auction)
	local top = auction.bids[#auction.bids]
	auction.listing.price = if top then top.amount else auction.startPrice
	auction.listing.bidder = if top then top.player.DisplayName else nil
	local data = PlayerData.get(auction.seller)
	if data then
		Inventory.sync(auction.seller, data)
	end
end

local function finish(auction: Auction)
	local listing = auction.listing
	auctions[listing] = nil
	local sellerData = PlayerData.get(auction.seller)
	local item = sellerData and sellerData.inventory[auction.uid]
	local top = auction.bids[#auction.bids]
	releaseTop(auction)
	if not sellerData or not item or item.listing ~= listing then
		return
	end
	local buyerData = top and PlayerData.get(top.player)
	if
		top
		and buyerData
		and Inventory.hasRoom(buyerData, 1)
		and Wallet.spend(top.player, buyerData, top.amount)
	then
		transfer(auction.seller, sellerData, auction.uid, top.player, buyerData, top.amount)
		return
	end
	item.listing = nil
	Inventory.sync(auction.seller, sellerData)
	notify(auction.seller, `No winner for your {Items[item.id].name}. It's back in your backpack.`)
end

-- Vérifications communes à l'achat et à l'offre. Renvoie le vendeur, ses données, l'objet et l'acheteur.
local function findOffer(
	buyer: Player,
	sellerId: unknown,
	uid: unknown,
	kind: Types.ListingKind
): (Player?, Types.PlayerSave?, Types.OwnedItem?, Types.PlayerSave?)
	if typeof(sellerId) ~= "number" or typeof(uid) ~= "string" then
		return nil, nil, nil, nil
	end
	local seller = Players:GetPlayerByUserId(sellerId)
	local plot = seller and Plots.of(seller)
	local sellerData = seller and PlayerData.get(seller)
	local buyerData = PlayerData.get(buyer)
	if not seller or seller == buyer or not plot or not sellerData or not buyerData then
		return nil, nil, nil, nil
	end
	local item = sellerData.inventory[uid]
	if not item or not item.listing or item.listing.kind ~= kind or not Plots.isAt(buyer, plot) then
		return nil, nil, nil, nil
	end
	if not Inventory.hasRoom(buyerData, 1) then
		notify(buyer, "Your inventory is full.")
		return nil, nil, nil, nil
	end
	return seller, sellerData, item, buyerData
end

local function buy(buyer: Player, sellerId: unknown, uid: unknown, price: unknown)
	local seller, sellerData, item, buyerData = findOffer(buyer, sellerId, uid, "pedestal")
	if not seller or not sellerData or not item or not buyerData then
		return
	end
	local listing = item.listing :: Types.Listing
	-- Le prix affiché fait foi : si le vendeur l'a changé entre-temps, l'achat est refusé.
	if listing.price ~= price then
		notify(buyer, "The price just changed.")
		return
	end
	if not Wallet.spend(buyer, buyerData, listing.price) then
		notify(buyer, "Not enough coins.")
		return
	end
	transfer(seller, sellerData, uid :: string, buyer, buyerData, listing.price)
end

local function bid(buyer: Player, sellerId: unknown, uid: unknown, amount: unknown)
	local _, _, item, buyerData = findOffer(buyer, sellerId, uid, "auction")
	local listing = item and item.listing
	local auction = listing and auctions[listing]
	if not listing or not auction or not buyerData then
		return
	end
	if typeof(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 then
		return
	end
	local endsAt = listing.endsAt or 0
	local now = Workspace:GetServerTimeNow()
	if now >= endsAt then
		return
	end
	if amount < Pricing.minBid(listing) then
		notify(buyer, "Someone already bid higher.")
		return
	end
	local previous = auction.bids[#auction.bids]
	if previous and previous.player == buyer then
		notify(buyer, "You already have the highest bid.")
		return
	end
	if not Wallet.reserve(buyer, buyerData, amount) then
		notify(buyer, "Not enough coins.")
		return
	end
	if previous then
		Wallet.unreserve(previous.player, previous.amount)
		notify(previous.player, `{buyer.DisplayName} outbid you!`)
	end
	table.insert(auction.bids, { player = buyer, amount = amount })
	listing.endsAt = math.max(endsAt, now + Config.AuctionExtendSeconds)
	publishTop(auction)
end

-- Un enchérisseur part : on revient à la meilleure offre encore valable.
local function dropBidder(auction: Auction, player: Player)
	local top = auction.bids[#auction.bids]
	local wasTop = top ~= nil and top.player == player
	if wasTop then
		releaseTop(auction)
	end
	for index = #auction.bids, 1, -1 do
		if auction.bids[index].player == player then
			table.remove(auction.bids, index)
		end
	end
	if not wasTop then
		return
	end
	while #auction.bids > 0 do
		local candidate = auction.bids[#auction.bids]
		local data = PlayerData.get(candidate.player)
		if data and Wallet.reserve(candidate.player, data, candidate.amount) then
			break
		end
		table.remove(auction.bids)
	end
	publishTop(auction)
end

local function onReleasing(player: Player)
	for listing, auction in auctions do
		if auction.seller == player then
			releaseTop(auction)
			auctions[listing] = nil
			local data = PlayerData.get(player)
			local item = data and data.inventory[auction.uid]
			if item then
				item.listing = nil
			end
		else
			dropBidder(auction, player)
		end
	end
end

function Auctions.init()
	-- Une enchère ne survit pas à un arrêt du serveur : l'objet revient dans le sac.
	PlayerData.onLoaded(function(_, data)
		for _, item in data.inventory do
			if item.listing and item.listing.kind == "auction" then
				item.listing = nil
			end
		end
	end)
	PlayerData.onReleasing(onReleasing)
	local allowed = RateLimit.new(0.3)
	Net.get("BuyItem").OnServerEvent:Connect(function(player, sellerId, uid, price)
		if allowed(player) then
			buy(player, sellerId, uid, price)
		end
	end)
	Net.get("BidItem").OnServerEvent:Connect(function(player, sellerId, uid, amount)
		if allowed(player) then
			bid(player, sellerId, uid, amount)
		end
	end)
end

function Auctions.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = Workspace:GetServerTimeNow()
			for listing, auction in auctions do
				if now >= (listing.endsAt or 0) then
					finish(auction)
				end
			end
		end
	end)
end

return Auctions
