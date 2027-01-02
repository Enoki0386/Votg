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

local function rollFrom(
	zoneId: string,
	random: () -> number,
	weightOf: (rarity: Types.RarityId) -> number
): string
	local groups = itemsByRarity(zoneId)
	local weights = {}
	for _, group in groups do
		table.insert(weights, weightOf(Items[group[1]].rarity))
	end
	local group = groups[Loot.pickWeighted(weights, random)]
	return group[math.floor(random() * #group) + 1]
end

-- Un objet de la zone, avec les poids de rareté donnés.
function Loot.rollItem(
	zoneId: string,
	rarityWeights: { [Types.RarityId]: number },
	random: () -> number
): string
	return rollFrom(zoneId, random, function(rarity)
		return rarityWeights[rarity]
	end)
end

-- Tous les objets possibles avec ces poids, groupés par rareté, et la chance de chacun (entre 0 et 1).
export type Outcome = { rarity: Types.RarityId, itemIds: { string }, chance: number }
function Loot.outcomes(zoneId: string, rarityWeights: { [Types.RarityId]: number }): { Outcome }
	local total = 0
	local list: { Outcome } = {}
	for _, group in itemsByRarity(zoneId) do
		local rarity = Items[group[1]].rarity
		total += rarityWeights[rarity]
		if rarityWeights[rarity] > 0 then
			table.insert(list, { rarity = rarity, itemIds = group, chance = rarityWeights[rarity] / #group })
		end
	end
	for _, outcome in list do
		outcome.chance /= total
	end
	return list
end

-- Sorte de la prochaine caisse, parmi celles qui n'ont pas atteint leur maximum.
function Loot.rollCrateKind(counts: { [string]: number }, random: () -> number): string
	local kindIds: { string } = {}
	for kindId, kind in Config.CrateKinds do
		if (counts[kindId] or 0) < kind.max then
			table.insert(kindIds, kindId)
		end
	end
	table.sort(kindIds)
	local weights = {}
	for _, kindId in kindIds do
		table.insert(weights, Config.CrateKinds[kindId].weight)
	end
	return kindIds[Loot.pickWeighted(weights, random)]
end

-- Chance d'obtenir cet objet à chaque tirage d'une caisse ordinaire, entre 0 et 1.
function Loot.chance(itemId: string): number
	local def = Items[itemId]
	local total, same = 0, 1
	for _, group in itemsByRarity(def.zone) do
		local rarity = Items[group[1]].rarity
		total += Config.Rarities[rarity].weight
		if rarity == def.rarity then
			same = #group
		end
	end
	return Config.Rarities[def.rarity].weight / total / same
end

function Loot.rollContainer(tier: Types.ContainerTier, zoneId: string, random: () -> number): { string }
	local count = tier.minItems + math.floor(random() * (tier.maxItems - tier.minItems + 1))
	local itemIds: { string } = {}
	for _ = 1, count do
		table.insert(itemIds, Loot.rollItem(zoneId, tier.rarityWeights, random))
	end
	return itemIds
end

-- bonusChance : chance d'un objet de plus, donnée par les objets équipés.
-- luck : poids en plus pour les objets Rare et mieux, donné par les pets (0,5 = +50 %). Caisses seulement :
-- les chances affichées des lots et de la Royal Box ne bougent jamais.
function Loot.rollCrate(
	zoneId: string,
	kindId: string,
	bonusChance: number,
	random: () -> number,
	luck: number?
): { string }
	local kind = Config.CrateKinds[kindId]
	local count = Loot.pickWeighted(kind.lootCountWeights, random)
	if random() < bonusChance then
		count += 1
	end
	local itemIds: { string } = {}
	for _ = 1, count do
		table.insert(
			itemIds,
			rollFrom(zoneId, random, function(rarity)
				local lucky = Config.Rarities[rarity].order >= Config.Rarities.Rare.order
				return kind.rarityWeights[rarity] * (if lucky then 1 + (luck or 0) else 1)
			end)
		)
	end
	return itemIds
end

return Loot
