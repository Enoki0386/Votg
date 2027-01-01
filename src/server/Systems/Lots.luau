--!strict
-- Lots de l'auction house : achat immédiat avec les pièces du jeu, un objet tiré par lot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local Containers = require(script.Parent.Containers)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

local ZONE = "garage"

local rng = Random.new()

local Lots = {}

local function random(): number
	return math.min(rng:NextNumber(), 1 - 1e-9)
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
	if not Wallet.spend(player, data, lot.price * amount) then
		Net.get("Notify"):FireClient(player, "Not enough coins.")
		return
	end
	local itemIds: { string }, items: { Types.OwnedItem } = {}, {}
	for _ = 1, amount do
		local itemId = Loot.rollItem(ZONE, lot.rarityWeights, random)
		table.insert(itemIds, itemId)
		table.insert(items, { id = itemId, level = 0 })
	end
	-- L'écran des lots montre lui-même les nouveautés : pas d'animation de découverte en plus.
	local discovered = Inventory.give(player, data, items)
	Net.get("LotOpened"):FireClient(player, itemIds, discovered)
end

function Lots.init()
	local allowed = RateLimit.new(0.4)
	Net.get("BuyLot").OnServerEvent:Connect(function(player, index, amount)
		if allowed(player) then
			buy(player, index, amount)
		end
	end)
end

return Lots
