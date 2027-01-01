--!strict
-- Logique pure de tirage. Appelée uniquement par le serveur ; random() renvoie un nombre dans [0, 1[.
local Config = require(script.Parent.Config)
local Items = require(script.Parent.Items)
local Types = require(script.Parent.Types)

local Loot = {}

function Loot.pickWeighted(weights: { number }, random: () -> number): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	assert(total > 0, "poids vides")
	local roll = random() * total
	for index, weight in weights do
		roll -= weight
		if roll < 0 then
			return index
		end
	end
	return #weights
end

-- Objets de la zone groupés par rareté, de la plus commune à la plus rare.
local function itemsByRarity(zoneId: string): { { string } }
	local groups: { [Types.RarityId]: { string } } = {}
	for itemId, def in Items do
		if def.zone == zoneId then
			local group = groups[def.rarity] or {}
			table.insert(group, itemId)
			groups[def.rarity] = group
		end
	end
	local list: { { string } } = {}
	for _, group in groups do
		table.sort(group)
		table.insert(list, group)
	end
	table.sort(list, function(a, b)
		return Config.Rarities[Items[a[1]].rarity].order < Config.Rarities[Items[b[1]].rarity].order
	end)
	return list
end

function Loot.rollItem(zoneId: string, random: () -> number): string
	local groups = itemsByRarity(zoneId)
	local weights = {}
	for _, group in groups do
		table.insert(weights, Config.Rarities[Items[group[1]].rarity].weight)
	end
	local group = groups[Loot.pickWeighted(weights, random)]
	return group[math.floor(random() * #group) + 1]
end

function Loot.rollCrate(zoneId: string, random: () -> number): { string }
	local count = Loot.pickWeighted(Config.Zones[zoneId].lootCountWeights, random)
	local itemIds: { string } = {}
	for _ = 1, count do
		table.insert(itemIds, Loot.rollItem(zoneId, random))
	end
	return itemIds
end

return Loot
