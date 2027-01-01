--!strict
-- Pièces des joueurs. Une offre d'enchère réserve ses pièces en mémoire, sans toucher à la sauvegarde :
-- si le serveur s'arrête, personne ne perd rien.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local PlayerData = require(script.Parent.PlayerData)

local reserved: { [Player]: number } = {}

local Wallet = {}

-- Pièces réellement dépensables.
function Wallet.available(player: Player, data: Types.PlayerSave): number
	return data.coins - (reserved[player] or 0)
end

local function publish(player: Player, data: Types.PlayerSave)
	player:SetAttribute("Coins", Wallet.available(player, data))
end

function Wallet.add(player: Player, data: Types.PlayerSave, amount: number)
	data.coins += amount
	publish(player, data)
end

-- Renvoie false, sans rien prendre, si le joueur n'a pas assez.
function Wallet.spend(player: Player, data: Types.PlayerSave, amount: number): boolean
	if Wallet.available(player, data) < amount then
		return false
	end
	data.coins -= amount
	publish(player, data)
	return true
end

function Wallet.reserve(player: Player, data: Types.PlayerSave, amount: number): boolean
	if Wallet.available(player, data) < amount then
		return false
	end
	reserved[player] = (reserved[player] or 0) + amount
	publish(player, data)
	return true
end

function Wallet.unreserve(player: Player, amount: number)
	local rest = (reserved[player] or 0) - amount
	reserved[player] = if rest > 0 then rest else nil
	local data = PlayerData.get(player)
	if data then
		publish(player, data)
	end
end

function Wallet.init()
	PlayerData.onLoaded(publish)
	Players.PlayerRemoving:Connect(function(player)
		-- Après les autres systèmes, qui libèrent leurs réservations au départ.
		task.defer(function()
			reserved[player] = nil
		end)
	end)
end

return Wallet
