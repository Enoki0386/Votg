--!strict
-- Tablette : mettre un objet en vente, le retirer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)
local Auctions = require(script.Parent.Auctions)
local Inventory = require(script.Parent.Inventory)
local Market = require(script.Parent.Market)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)
local Policy = require(script.Parent.Policy)
local RateLimit = require(script.Parent.RateLimit)

local KINDS = { shelf = true, auction = true }

local Listings = {}

-- L'objet demandé, si le joueur est dans sa boutique.
local function findItem(player: Player, uid: unknown): (Types.PlayerSave?, Types.OwnedItem?)
	local data = PlayerData.get(player)
	local plot = Plots.of(player)
	if not data or not plot or typeof(uid) ~= "string" or not Plots.isAt(player, plot) then
		return nil, nil
	end
	return data, data.inventory[uid]
end

local function list(player: Player, uid: unknown, kind: unknown, price: unknown, minutes: unknown)
	local data, item = findItem(player, uid)
	if
		not data
		or not item
		or item.listing
		or item.equipped
		or typeof(kind) ~= "string"
		or not KINDS[kind]
	then
		return
	end
	if typeof(price) ~= "number" or not Pricing.isValidPrice(price, item.id, item.level) then
		return
	end
	if kind == "auction" and item.paid and not Policy.canTradePaid(player) then
		Net.get("Notify")
			:FireClient(player, "Royal Box items can't be auctioned here. Sell it on your shelves!")
		return
	end
	local slot = Inventory.freeSlot(data, kind :: any)
	if not slot then
		Net.get("Notify")
			:FireClient(player, `Your {if kind == "shelf" then "shelves" else "pedestals"} are full.`)
		return
	end
	local listing: Types.Listing = { kind = kind :: any, slot = slot, price = price }
	if kind == "shelf" then
		listing.sellAt = Market.rollSellAt(data, item, listing.price)
	elseif kind == "auction" then
		Auctions.open(player, uid :: string, listing, item.id, Auctions.minutes(minutes))
	end
	item.listing = listing
	Inventory.sync(player, data)
end

local function unlist(player: Player, uid: unknown)
	local data, item = findItem(player, uid)
	local listing = item and item.listing
	if not data or not item or not listing then
		return
	end
	if listing.kind == "auction" and not Auctions.cancel(listing) then
		Net.get("Notify"):FireClient(player, "Someone already bid on this item.")
		return
	end
	item.listing = nil
	Inventory.sync(player, data)
end

function Listings.init()
	local allowed = RateLimit.new(0.2)
	Net.get("ListItem").OnServerEvent:Connect(function(player, uid, kind, price, minutes)
		if allowed(player) then
			list(player, uid, kind, price, minutes)
		end
	end)
	Net.get("UnlistItem").OnServerEvent:Connect(function(player, uid)
		if allowed(player) then
			unlist(player, uid)
		end
	end)
end

return Listings
