--!strict
-- Pilier d'un autre joueur : acheter l'objet, ou enchérir.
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
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color

type Offer = { sellerId: number, uid: string, itemId: string, level: number, listing: Types.Listing }

local OfferUI = {}

-- Lit l'offre affichée par le serveur sur un pilier.
local function readOffer(pedestal: BasePart): Offer?
	local plot = pedestal.Parent
	local sellerId = plot and plot:GetAttribute("OwnerUserId")
	local uid = pedestal:GetAttribute("Uid")
	local itemId = pedestal:GetAttribute("ItemId")
	local level = pedestal:GetAttribute("Level")
	local price = pedestal:GetAttribute("Price")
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
		listing = {
			kind = pedestal:GetAttribute("Kind") :: any,
			slot = 0,
			price = price,
			endsAt = pedestal:GetAttribute("EndsAt") :: any,
			bidder = pedestal:GetAttribute("Bidder") :: any,
		},
	}
end

function OfferUI.start(gui: ScreenGui)
	local pedestal: BasePart? = nil
	local shownUid: string? = nil
	local window = Window.new(gui, "For sale", Toy.coin(), Vector2.new(560, 350), nil, function()
		pedestal = nil
	end)
	local cardHolder = Ui.frame(window.well, "Card", UDim2.fromOffset(ItemCard.Width, ItemCard.Height))
	cardHolder.Position = UDim2.fromOffset(24, 40)
	local info = Ui.text(window.well, "", 23, C.white, 2.5)
	info.Position = UDim2.fromOffset(168, 14)
	info.Size = UDim2.new(1, -184, 0, 150)
	info.TextXAlignment = Enum.TextXAlignment.Left
	local action: Ui.Button
	action = Ui.button(window.well, "", UDim2.fromOffset(310, 60), { C.green, C.greenDark }, 26, function()
		local offer = pedestal and readOffer(pedestal)
		if not offer then
			return
		end
		if offer.listing.kind == "auction" then
			Net.get("BidItem"):FireServer(offer.sellerId, offer.uid, Pricing.minBid(offer.listing))
		else
			Net.get("BuyItem"):FireServer(offer.sellerId, offer.uid, offer.listing.price)
		end
	end)
	action.base.Position = UDim2.fromOffset(168, 176)

	local function render()
		local offer = pedestal and readOffer(pedestal)
		if not offer then
			window.close()
			return
		end
		if shownUid ~= offer.uid then
			shownUid = offer.uid
			Ui.clear(cardHolder)
			ItemCard.new(cardHolder, { id = offer.itemId, level = offer.level })
		end
		local listing = offer.listing
		local worth = `Value: {Format.coins(Pricing.value(offer.itemId, offer.level))}`
		if listing.kind == "auction" then
			local left = math.max(0, math.ceil((listing.endsAt or 0) - Workspace:GetServerTimeNow()))
			local leading = listing.bidder == Players.LocalPlayer.DisplayName
			local best = if listing.bidder
				then `Best bid: {Format.coins(listing.price)}\nby {listing.bidder}`
				else `Starts at {Format.coins(listing.price)}`
			info.Text = `{worth}\n{best}\nEnds in {string.format("%d:%02d", left // 60, left % 60)}`
			local nextBid = Pricing.minBid(listing)
			if leading then
				action.set("You're winning!", false)
			else
				action.set(`Bid {Format.coins(nextBid)}`, Inventory.coins() >= nextBid and left > 0)
			end
		else
			info.Text = `{worth}\nPrice: {Format.coins(listing.price)}`
			action.set(`Buy for {Format.coins(listing.price)}`, Inventory.coins() >= listing.price)
		end
	end

	for _, plot in Inventory.plots():GetChildren() do
		for slot = 1, Config.PedestalsPerPlot do
			local anchor = plot:WaitForChild(`Pedestal{slot}`) :: BasePart
			local prompt = ShopPrompts.add(anchor, "Look", function()
				pedestal = anchor
				shownUid = nil
				window.open()
				render()
			end)
			local function refresh()
				prompt.Enabled = anchor:GetAttribute("Uid") ~= nil
					and plot:GetAttribute("OwnerUserId") ~= Players.LocalPlayer.UserId
			end
			anchor:GetAttributeChangedSignal("Uid"):Connect(refresh)
			plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
			refresh()
		end
	end
	ShopPrompts.closeWhenFar(window, function()
		return pedestal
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
