--!strict
-- Règles de Roblox propres à chaque joueur (pays, âge) pour ce qui s'achète en Robux.
-- Sans réponse de Roblox, tout est refusé. https://create.roblox.com/docs/production/monetization/paid-random-items
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local TRIES = 4

type Info = { random: boolean, trade: boolean }
local known: { [Player]: Info } = {}

local Policy = {}

local function load(player: Player)
	for try = 1, TRIES do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if player.Parent ~= Players then
			return
		end
		if ok then
			known[player] = {
				random = info.ArePaidRandomItemsRestricted == false,
				trade = info.IsPaidItemTradingAllowed == true,
			}
			-- Pour l'affichage seulement : le serveur revérifie à chaque achat.
			player:SetAttribute("PaidRandom", known[player].random)
			return
		end
		task.wait(try * 2)
	end
end

-- Peut acheter un objet aléatoire en Robux.
function Policy.canBuyRandom(player: Player): boolean
	local info = known[player]
	return info ~= nil and info.random
end

-- Peut échanger avec d'autres joueurs un objet venu d'un achat en Robux.
function Policy.canTradePaid(player: Player): boolean
	local info = known[player]
	return info ~= nil and info.trade
end

function Policy.init()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		known[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return Policy
