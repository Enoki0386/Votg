--!strict
-- Game passes. Un numéro à 0 dans Config.Passes : pas encore en vente (essai gratuit dans Studio).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local RateLimit = require(script.Parent.RateLimit)

local TRIES = 3

local owned: { [Player]: { [Types.PassId]: boolean } } = {}

local Passes = {}

function Passes.has(player: Player, passId: Types.PassId): boolean
	local list = owned[player]
	return list ~= nil and list[passId] == true
end

local function grant(player: Player, passId: Types.PassId)
	local list = owned[player]
	if list then
		list[passId] = true
		-- Pour l'affichage seulement : le serveur revérifie avec Passes.has.
		player:SetAttribute(`Pass_{passId}`, true)
	end
end

local function check(player: Player, passId: Types.PassId, id: number)
	for try = 1, TRIES do
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok then
			if has then
				grant(player, passId)
			end
			return
		end
		task.wait(try * 2)
	end
end

local function load(player: Player)
	owned[player] = {}
	for passId, pass in Config.Passes do
		if pass.id > 0 then
			task.spawn(check, player, passId, pass.id)
		end
	end
end

local function buy(player: Player, wanted: unknown)
	local pass = if typeof(wanted) == "string" then Config.Passes[wanted :: any] else nil
	if not pass then
		return
	end
	local passId = wanted :: Types.PassId
	if Passes.has(player, passId) then
		return
	end
	if pass.id > 0 then
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	elseif RunService:IsStudio() then
		grant(player, passId)
		Net.get("Notify"):FireClient(player, `{pass.name} unlocked (Studio test).`)
	else
		Net.get("Notify"):FireClient(player, `{pass.name}: coming soon!`)
	end
end

function Passes.init()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		for passId, pass in Config.Passes do
			if bought and pass.id == id then
				grant(player, passId)
			end
		end
	end)
	local allowed = RateLimit.new(0.5)
	Net.get("BuyPass").OnServerEvent:Connect(function(player, passId)
		if allowed(player) then
			buy(player, passId)
		end
	end)
end

return Passes
