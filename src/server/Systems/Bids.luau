--!strict
-- Suite d'offres d'une enchère. Seule la meilleure offre réserve les pièces de son joueur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)
local Wallet = require(script.Parent.Wallet)

-- player vaut nil pour un enchérisseur PNJ.
export type Bid = { player: Player?, name: string, amount: number }
export type Bids = { startPrice: number, list: { Bid } }

local Bids = {}

function Bids.new(startPrice: number): Bids
	return { startPrice = startPrice, list = {} }
end

function Bids.top(bids: Bids): Bid?
	return bids.list[#bids.list]
end

-- Rend les pièces réservées par la meilleure offre.
function Bids.release(bids: Bids)
	local top = Bids.top(bids)
	if top and top.player then
		Wallet.unreserve(top.player, top.amount)
	end
end

local function push(bids: Bids, bid: Bid)
	local previous = Bids.top(bids)
	Bids.release(bids)
	table.insert(bids.list, bid)
	if previous and previous.player then
		Net.get("Notify"):FireClient(previous.player, `{bid.name} outbid you!`)
	end
end

-- Le montant a déjà été comparé à l'offre minimale. Renvoie false et la raison en cas de refus.
function Bids.place(bids: Bids, player: Player, amount: number): (boolean, string)
	local previous = Bids.top(bids)
	if previous and previous.player == player then
		return false, "You already have the highest bid."
	end
	local data = PlayerData.get(player)
	if not data or not Wallet.reserve(player, data, amount) then
		return false, "Not enough coins."
	end
	push(bids, { player = player, name = player.DisplayName, amount = amount })
	return true, ""
end

function Bids.placeRival(bids: Bids, name: string, amount: number)
	push(bids, { player = nil, name = name, amount = amount })
end

-- Un joueur part : on revient à la meilleure offre encore valable. Renvoie true si elle a changé.
function Bids.drop(bids: Bids, player: Player): boolean
	local top = Bids.top(bids)
	local wasTop = top ~= nil and top.player == player
	if wasTop then
		Bids.release(bids)
	end
	for index = #bids.list, 1, -1 do
		if bids.list[index].player == player then
			table.remove(bids.list, index)
		end
	end
	if not wasTop then
		return false
	end
	while #bids.list > 0 do
		local candidate = bids.list[#bids.list]
		local other = candidate.player
		if not other then
			break
		end
		local data = PlayerData.get(other)
		if data and Wallet.reserve(other, data, candidate.amount) then
			break
		end
		table.remove(bids.list)
	end
	return true
end

return Bids
