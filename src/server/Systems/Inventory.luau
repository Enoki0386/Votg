--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local PlayerData = require(script.Parent.PlayerData)

type PlayerCallback = (player: Player, data: Types.PlayerSave) -> ()

local changedCallbacks: { PlayerCallback } = {}

local Inventory = {}

function Inventory.onChanged(callback: PlayerCallback)
	table.insert(changedCallbacks, callback)
end

-- À appeler après toute modification : met à jour le client et la boutique.
function Inventory.sync(player: Player, data: Types.PlayerSave)
	Net.get("InventoryChanged"):FireClient(player, data.inventory)
	for _, callback in changedCallbacks do
		callback(player, data)
	end
end

function Inventory.hasRoom(data: Types.PlayerSave, amount: number): boolean
	local total = 0
	for _ in data.inventory do
		total += 1
	end
	return total + amount <= Config.InventoryCapacity
end

-- Ajoute un objet. L'appelant vérifie la place avant avec hasRoom(), et appelle sync() après.
function Inventory.add(data: Types.PlayerSave, itemId: string, level: number)
	local uid = tostring(data.nextItemUid)
	data.nextItemUid += 1
	data.inventory[uid] = { id = itemId, level = level }
end

-- Butin d'une caisse : toujours sale.
function Inventory.grant(player: Player, data: Types.PlayerSave, itemIds: { string })
	for _, itemId in itemIds do
		Inventory.add(data, itemId, 0)
	end
	Inventory.sync(player, data)
end

-- Première place libre sur les étagères ou sur les piliers (vente fixe et enchères confondues).
function Inventory.freeSlot(data: Types.PlayerSave, onShelf: boolean): number?
	local used: { [number]: boolean } = {}
	for _, item in data.inventory do
		local listing = item.listing
		if listing and (listing.kind == "shelf") == onShelf then
			used[listing.slot] = true
		end
	end
	for slot = 1, if onShelf then Config.ShelvesPerPlot else Config.PedestalsPerPlot do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

function Inventory.init()
	PlayerData.onLoaded(Inventory.sync)
end

return Inventory
