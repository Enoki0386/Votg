--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local PlayerData = require(script.Parent.PlayerData)

local Inventory = {}

function Inventory.hasRoom(data: Types.PlayerSave, amount: number): boolean
	local total = 0
	for _ in data.inventory do
		total += 1
	end
	return total + amount <= Config.InventoryCapacity
end

-- Ajoute des objets sales. L'appelant vérifie la place avant avec hasRoom().
function Inventory.grant(player: Player, data: Types.PlayerSave, itemIds: { string })
	for _, itemId in itemIds do
		local uid = tostring(data.nextItemUid)
		data.nextItemUid += 1
		data.inventory[uid] = { id = itemId, clean = false }
	end
	Net.get("InventoryChanged"):FireClient(player, data.inventory)
end

function Inventory.init()
	PlayerData.onLoaded(function(player, data)
		Net.get("InventoryChanged"):FireClient(player, data.inventory)
	end)
end

return Inventory
