--!strict
-- Lots de l'auction house : achat immédiat, un objet tiré par lot.
-- Payés en pièces du jeu, sauf la Royal Box, payée en Robux (produits développeur).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local Containers = require(script.Parent.Containers)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Policy = require(script.Parent.Policy)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

local ZONE = "garage"

local rng = Random.new()

local Lots = {}

local function random(): number
	return math.min(rng:NextNumber(), 1 - 1e-9)
end

-- Tire les objets, les donne, et les montre sur l'écran des lots.
-- Cet écran montre lui-même les nouveautés : pas d'animation de découverte en plus.
local function deliver(player: Player, data: Types.PlayerSave, lot: Types.Lot, amount: number)
	local itemIds: { string }, items: { Types.OwnedItem } = {}, {}
	for _ = 1, amount do
		local itemId = Loot.rollItem(ZONE, lot.rarityWeights, random)
		table.insert(itemIds, itemId)
		table.insert(items, { id = itemId, level = 0, paid = if lot.products then true else nil })
	end
	local discovered = Inventory.give(player, data, items)
	Net.get("LotOpened"):FireClient(player, itemIds, discovered)
	if lot.products and not Containers.isNear(player) then
		Net.get("Notify"):FireClient(player, `Your {lot.name} items are in your backpack!`)
	end
end

-- Ouvre la fenêtre d'achat de Roblox. La livraison se fait dans onReceipt, une fois le paiement reçu.
local function sell(player: Player, lot: Types.Lot, productId: number, amount: number)
	if not Policy.canBuyRandom(player) then
		Net.get("Notify"):FireClient(player, `The {lot.name} isn't available in your region.`)
	elseif productId > 0 then
		MarketplaceService:PromptProductPurchase(player, productId)
	elseif RunService:IsStudio() then
		-- Produit pas encore créé : livraison gratuite, dans Studio seulement, pour essayer.
		PlayerData.grantOnce(player, `studio-{os.clock()}`, function(data)
			deliver(player, data, lot, amount)
		end)
	else
		Net.get("Notify"):FireClient(player, "Coming soon!")
	end
end

local function onReceipt(
	receipt: { PlayerId: number, ProductId: number, PurchaseId: string }
): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player and receipt.ProductId > 0 then
		for _, lot in Config.Lots do
			local index = lot.products and table.find(lot.products, receipt.ProductId)
			if index then
				local saved = PlayerData.grantOnce(player, receipt.PurchaseId, function(data)
					deliver(player, data, lot, Config.LotAmounts[index])
				end)
				if saved then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
			end
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function buy(player: Player, index: unknown, amount: unknown)
	local lot = if typeof(index) == "number" then Config.Lots[index] else nil
	local data = PlayerData.get(player)
	if not lot or not data or typeof(amount) ~= "number" or not table.find(Config.LotAmounts, amount) then
		return
	end
	if not Containers.isNear(player) then
		return
	end
	if not Inventory.hasRoom(data, amount) then
		Net.get("Notify"):FireClient(player, "Not enough room in your inventory.")
		return
	end
	if lot.products then
		sell(player, lot, lot.products[table.find(Config.LotAmounts, amount) :: number], amount)
		return
	end
	if not lot.price or not Wallet.spend(player, data, lot.price * amount) then
		Net.get("Notify"):FireClient(player, "Not enough coins.")
		return
	end
	deliver(player, data, lot, amount)
end

function Lots.init()
	MarketplaceService.ProcessReceipt = onReceipt
	local allowed = RateLimit.new(0.4)
	Net.get("BuyLot").OnServerEvent:Connect(function(player, index, amount)
		if allowed(player) then
			buy(player, index, amount)
		end
	end)
end

return Lots
