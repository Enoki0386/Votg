--!strict
-- Affinage : chaque étape coûte des pièces et fait monter l'objet d'un niveau.
-- Le frottement est un jeu d'affichage côté client ; le serveur ne fait confiance qu'à ses propres données.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

local Workshop = {}

local function refine(player: Player, uid: unknown)
	local data = PlayerData.get(player)
	local plot = Plots.of(player)
	if not data or not plot or typeof(uid) ~= "string" or not Plots.isAt(player, plot) then
		return
	end
	local item = data.inventory[uid]
	if not item or item.listing then
		return
	end
	local cost = Pricing.refineCost(item.id, item.level)
	if not cost then
		return
	end
	if not Wallet.spend(player, data, cost) then
		Net.get("Notify"):FireClient(player, "Not enough coins. Sell something first!")
		return
	end
	item.level += 1
	data.itemsRefined += 1
	player:SetAttribute("ItemsRefined", data.itemsRefined)
	Inventory.sync(player, data)
end

function Workshop.init()
	PlayerData.onLoaded(function(player, data)
		player:SetAttribute("ItemsRefined", data.itemsRefined)
	end)
	local allowed = RateLimit.new(Config.RefineCooldown)
	Net.get("RefineItem").OnServerEvent:Connect(function(player, uid)
		if allowed(player) then
			refine(player, uid)
		end
	end)
end

return Workshop
