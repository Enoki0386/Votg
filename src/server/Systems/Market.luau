--!strict
-- Ventes aux clients PNJ. L'heure de vente est tirée à la mise en vente et sauvegardée :
-- les objets continuent donc de partir quand le joueur est déconnecté.
-- Un client n'entre que pour acheter ; les simples avis arrivent sur la tablette, sans visite.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)
local Wallet = require(script.Parent.Wallet)

local BUY_LINES: { [Types.Verdict]: { string } } = {
	steal = { "What a bargain!", "So cheap! I'm taking it!", "Quick, before someone else gets it!" },
	fair = { "Fair price. Deal!", "Just what I needed!", "Good shop, I'll be back!" },
	pricey = { "A bit pricey... but I want it!", "Fine, take my money!" },
	absurd = { "I'll take it!" },
}
local LOOK_LINES: { [Types.Verdict]: { string } } = {
	steal = { "Wow, that's cheap!", "I need to call my friend!", "Is that price real?" },
	fair = { "Looks like a fair price.", "Nice one. Let me think about it.", "I might come back for this." },
	pricey = { "Hmm, a bit expensive.", "Can you go a little lower?", "I've seen it cheaper." },
	absurd = { "No way, too expensive!", "Are you kidding me?!", "That's a rip-off!", "Who would pay that?!" },
}
local DIRTY_LINES = { "Ew, it's dirty. Lower the price?", "I'd pay more if it was clean." }

local rng = Random.new()
local buying: { [Types.Listing]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local nextBrowse: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local active: { [Player]: boolean } = {}

local Market = {}

local lastLine = ""

-- Une réplique au hasard, jamais deux fois la même de suite.
local function pick(lines: { string }): string
	local index = rng:NextInteger(1, #lines)
	if lines[index] == lastLine then
		index = index % #lines + 1
	end
	lastLine = lines[index]
	return lastLine
end

-- Heure à laquelle un client achètera, ou nil si le prix est trop haut.
function Market.rollSellAt(data: Types.PlayerSave, item: Types.OwnedItem, price: number): number?
	local low, high = Pricing.saleWindow(item.id, item.level, price)
	if not low or not high then
		return nil
	end
	local verdict = Pricing.verdict(item.id, item.level, price)
	-- Vente rapide pour le tout premier objet seulement, pas pour tous ceux posés avant elle.
	local first = data.itemsSold == 0
	for _, other in data.inventory do
		first = first and not (other ~= item and other.listing and other.listing.kind == "shelf")
	end
	if first and (verdict == "steal" or verdict == "fair") then
		return os.time() + Config.FirstSaleSeconds
	end
	return os.time() + math.ceil(rng:NextNumber(low, high))
end

local function visit(
	player: Player,
	plot: Plots.Plot,
	uid: string,
	item: Types.OwnedItem,
	listing: Types.Listing,
	buys: boolean
)
	local verdict = Pricing.verdict(item.id, item.level, listing.price)
	local lines = if buys then BUY_LINES[verdict] else LOOK_LINES[verdict]
	if not buys and item.level == 0 and verdict ~= "absurd" and rng:NextNumber() < 0.25 then
		lines = DIRTY_LINES
	end
	local info: Types.Visit = {
		plot = plot.model.Name,
		uid = uid,
		slot = listing.slot,
		itemId = item.id,
		level = item.level,
		price = listing.price,
		text = pick(lines),
		verdict = verdict,
		buys = buys,
	}
	if buys then
		Net.get("ShopVisit"):FireAllClients(info)
	else
		Net.get("ShopVisit"):FireClient(player, info)
	end
end

-- Ce que paie un client : le prix affiché, plus le bonus « Charm » des objets équipés et des pets.
function Market.payment(data: Types.PlayerSave, price: number): number
	return math.round(price * (1 + Pricing.boost(data, "charm")))
end

local function complete(player: Player, uid: string, listing: Types.Listing)
	local data = PlayerData.get(player)
	local item = data and data.inventory[uid]
	-- Retiré de la vente pendant que le client marchait : rien ne se passe.
	if not data or not item or item.listing ~= listing then
		return
	end
	data.inventory[uid] = nil
	data.itemsSold += 1
	player:SetAttribute("ItemsSold", data.itemsSold)
	local lucky = rng:NextNumber() < Config.LuckyBuyer.chance
	local paid = Market.payment(data, listing.price) * (if lucky then Config.LuckyBuyer.scale else 1)
	Wallet.add(player, data, paid)
	Inventory.sync(player, data)
	local text = `{Items[item.id].name} sold for {Format.coins(paid)}!`
	Net.get("Notify")
		:FireClient(player, if lucky then `LUCKY BUYER! x{Config.LuckyBuyer.scale}: {text}` else text)
end

-- Achats arrivés à l'heure, puis de temps en temps l'avis d'un passant sur un prix.
local function update(player: Player, data: Types.PlayerSave)
	local plot = Plots.of(player)
	local now = os.time()
	local waiting: { string } = {}
	-- Le vendeur est là : l'attente de chaque objet fond plus vite (appelé une fois par seconde).
	local present = plot ~= nil and Plots.isInside(player, plot)
	if player:GetAttribute("InShop") ~= present then
		player:SetAttribute("InShop", present)
	end
	for uid, item in data.inventory do
		local listing = item.listing
		if listing and listing.kind == "shelf" and not buying[listing] then
			if present and listing.sellAt then
				listing.sellAt -= Config.PresenceSpeed - 1
			end
			if listing.sellAt and listing.sellAt <= now then
				buying[listing] = true
				if plot then
					visit(player, plot, uid, item, listing, true)
				end
				task.delay(Config.VisitWalkSeconds, complete, player, uid, listing)
			else
				table.insert(waiting, uid)
			end
		end
	end

	if not plot or #waiting == 0 then
		nextBrowse[player] = nil
		return
	end
	local browseAt = nextBrowse[player]
	if not browseAt then
		-- Premier avis peu après la mise en vente.
		nextBrowse[player] = os.clock() + Config.FirstReviewSeconds
	elseif os.clock() >= browseAt then
		nextBrowse[player] = os.clock() + rng:NextNumber(Config.ReviewSeconds.min, Config.ReviewSeconds.max)
		local uid = waiting[rng:NextInteger(1, #waiting)]
		local item = data.inventory[uid]
		visit(player, plot, uid, item, item.listing :: Types.Listing, false)
	end
end

local function sellOffline(player: Player, data: Types.PlayerSave)
	local now = os.time()
	local count, total = 0, 0
	for uid, item in data.inventory do
		local listing = item.listing
		if listing and listing.kind == "shelf" and listing.sellAt and listing.sellAt <= now then
			data.inventory[uid] = nil
			count += 1
			total += Market.payment(data, listing.price)
		end
	end
	if count > 0 then
		data.itemsSold += count
		Wallet.add(player, data, total)
		Net.get("OfflineSales"):FireClient(player, count, total)
	end
	player:SetAttribute("ItemsSold", data.itemsSold)
	active[player] = true
end

function Market.init()
	PlayerData.onLoaded(sellOffline)
	PlayerData.onReleasing(function(player)
		active[player] = nil
	end)
end

function Market.start()
	task.spawn(function()
		while true do
			task.wait(1)
			for player in active do
				local data = PlayerData.get(player)
				if data then
					update(player, data)
				end
			end
		end
	end)
end

return Market
