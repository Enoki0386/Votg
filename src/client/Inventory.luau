--!strict
-- Copie locale de l'inventaire et repérage de la boutique du joueur. Lecture seule : le serveur décide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)

export type Entry = { uid: string, item: Types.OwnedItem }

local current: Types.Inventory = {}
local discovered: { [string]: boolean } = {}
local callbacks: { () -> () } = {}

local Inventory = {}

function Inventory.get(uid: string): Types.OwnedItem?
	return current[uid]
end

function Inventory.isDiscovered(itemId: string): boolean
	return discovered[itemId] == true
end

-- Objets retenus par le filtre : les plus rares d'abord, puis les plus récents.
function Inventory.list(filter: ((item: Types.OwnedItem) -> boolean)?): { Entry }
	local entries: { Entry } = {}
	for uid, item in current do
		if Items[item.id] and (not filter or filter(item)) then
			table.insert(entries, { uid = uid, item = item })
		end
	end
	table.sort(entries, function(a: Entry, b: Entry)
		local orderA = Config.Rarities[Items[a.item.id].rarity].order
		local orderB = Config.Rarities[Items[b.item.id].rarity].order
		if orderA ~= orderB then
			return orderA > orderB
		end
		return (tonumber(a.uid) or 0) > (tonumber(b.uid) or 0)
	end)
	return entries
end

function Inventory.onChanged(callback: () -> ())
	table.insert(callbacks, callback)
end

function Inventory.coins(): number
	local coins = Players.LocalPlayer:GetAttribute("Coins")
	return if typeof(coins) == "number" then coins else 0
end

function Inventory.stat(name: string): number
	local value = Players.LocalPlayer:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

-- Pets du joueur : true pour ceux qui le suivent.
function Inventory.pets(): Pets.Owned
	return Pets.decode(Players.LocalPlayer:GetAttribute("Pets"))
end

-- Bonus complet du joueur pour un effet : objets équipés et pets.
function Inventory.boost(effect: Types.EffectId): number
	return Pricing.totalEffect(current, effect) + Pets.total(Inventory.pets(), effect)
end

-- Réglage du joueur ; activé tant que la sauvegarde n'est pas arrivée.
function Inventory.setting(name: string): boolean
	return Players.LocalPlayer:GetAttribute(`Setting_{name}`) ~= false
end

function Inventory.plots(): Instance
	return Workspace:WaitForChild("Map"):WaitForChild("Plots")
end

-- La boutique du joueur, ou nil s'il n'en a pas encore.
function Inventory.myPlot(): Instance?
	for _, plot in Inventory.plots():GetChildren() do
		if plot:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId then
			return plot
		end
	end
	return nil
end

function Inventory.start()
	Net.get("InventoryChanged").OnClientEvent
		:Connect(function(inventory: Types.Inventory, known: { [string]: boolean })
			current = inventory
			discovered = known
			for _, callback in callbacks do
				callback()
			end
		end)
end

return Inventory
