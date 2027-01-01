--!strict
-- « Likes » donnés par les visiteurs à une boutique. Un like par visiteur et par boutique, tant qu'il reste connecté.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)
local RateLimit = require(script.Parent.RateLimit)

local liked: { [Player]: { [number]: boolean } } = {}

local Social = {}

local function show(plot: Plots.Plot, owner: Player?)
	local data = owner and PlayerData.get(owner)
	local likes = if data then data.likes else 0
	plot.model:SetAttribute("Likes", likes)
	if owner and likes > 0 then
		plot.label.Text = `{owner.DisplayName}'s Pawn Shop\n{likes} {if likes == 1 then "like" else "likes"}`
	end
end

local function like(visitor: Player, ownerId: unknown)
	local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
	local plot = owner and Plots.of(owner)
	local data = owner and PlayerData.get(owner)
	if not owner or owner == visitor or not plot or not data or not Plots.isAt(visitor, plot) then
		return
	end
	local mine = liked[visitor] or {}
	liked[visitor] = mine
	if mine[owner.UserId] then
		Net.get("Notify"):FireClient(visitor, "You already like this shop.")
		return
	end
	mine[owner.UserId] = true
	data.likes += 1
	show(plot, owner)
	Net.get("Notify"):FireClient(owner, `{visitor.DisplayName} likes your shop!`)
	Net.get("Notify"):FireClient(visitor, `You like {owner.DisplayName}'s shop!`)
end

function Social.init()
	Plots.onOwnerChanged(show)
	Players.PlayerRemoving:Connect(function(player)
		liked[player] = nil
	end)
	local allowed = RateLimit.new(0.5)
	Net.get("LikeShop").OnServerEvent:Connect(function(player, ownerId)
		if allowed(player) then
			like(player, ownerId)
		end
	end)
end

return Social
