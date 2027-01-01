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
	-- Le niveau de l'objet impose l'ordre : laver, puis polir, puis restaurer.
	if not item or item.listing or item.level + 1 > data.unlockedSteps then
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

-- Débloque l'étape suivante, dans l'ordre.
local function unlock(player: Player)
	local data = PlayerData.get(player)
	local step = data and Config.Refinements[data.unlockedSteps + 1]
	if not data or not step then
		return
	end
	if not Wallet.spend(player, data, step.unlock) then
		Net.get("Notify"):FireClient(player, "Not enough coins yet.")
		return
	end
	data.unlockedSteps += 1
	player:SetAttribute("UnlockedSteps", data.unlockedSteps)
	Net.get("Notify"):FireClient(player, `{step.action} unlocked!`)
end

function Workshop.init()
	PlayerData.onLoaded(function(player, data)
		player:SetAttribute("UnlockedSteps", data.unlockedSteps)
		player:SetAttribute("ItemsRefined", data.itemsRefined)
	end)
	local allowed = RateLimit.new(Config.RefineCooldown)
	Net.get("RefineItem").OnServerEvent:Connect(function(player, uid)
		if allowed(player) then
			refine(player, uid)
		end
	end)
	local mayUnlock = RateLimit.new(0.5)
	Net.get("UnlockStep").OnServerEvent:Connect(function(player)
		if mayUnlock(player) then
			unlock(player)
		end
	end)
end

return Workshop
