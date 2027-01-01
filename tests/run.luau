-- Tests de la logique pure (tirages et catalogue). Lancer avec : lune run tests/run.luau
local load = require("../scripts/load-shared")

local Config = load("Config")
local Items = load("Items")
local Loot = load("Loot")
local Pricing = load("Pricing")
local Style = load("Style")
local Toy = load("Toy")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function constant(value)
	return function()
		return value
	end
end

check(Loot.pickWeighted({ 60, 30, 10 }, constant(0)) == 1, "borne basse")
check(Loot.pickWeighted({ 60, 30, 10 }, constant(0.6)) == 2, "frontière 1/2")
check(Loot.pickWeighted({ 60, 30, 10 }, constant(0.999999)) == 3, "borne haute")

for itemId, def in Items do
	check(Config.Zones[def.zone] ~= nil, `{itemId} : zone inconnue`)
	check(Config.Rarities[def.rarity] ~= nil, `{itemId} : rareté inconnue`)
	check(Toy.Items[itemId] ~= nil and #Toy.Items[itemId]() > 0, `{itemId} : modèle 3D manquant`)
end

local seed = 12345
local function random()
	seed = (seed * 48271) % 2147483647
	return (seed - 1) / 2147483646
end

local DRAWS = 20000
for zoneId, zone in Config.Zones do
	local byRarity, total = {}, 0
	for _ = 1, DRAWS do
		local loot = Loot.rollCrate(zoneId, random)
		check(#loot >= 1 and #loot <= #zone.lootCountWeights, "nombre d'objets hors limites")
		for _, itemId in loot do
			check(Items[itemId].zone == zoneId, "objet d'une autre zone")
			local rarity = Items[itemId].rarity
			byRarity[rarity] = (byRarity[rarity] or 0) + 1
			total += 1
		end
	end
	for rarity, info in Config.Rarities do
		local share = (byRarity[rarity] or 0) / total * 100
		check(math.abs(share - info.weight) < 1.5, `{rarity} : {share} % au lieu de {info.weight} %`)
		print(`{zoneId} {rarity}: {string.format("%.1f", share)} %`)
	end
end
-- Chances affichées dans le livre : elles totalisent 100 % par zone.
local chances = {}
for itemId, def in Items do
	chances[def.zone] = (chances[def.zone] or 0) + Loot.chance(itemId)
end
for zoneId, sum in chances do
	check(math.abs(sum - 1) < 1e-9, `{zoneId} : les chances font {sum * 100} %`)
end

-- Conteneurs : taille, raretés, et un prix de départ nettement sous la valeur moyenne.
check(#Style.Containers == #Config.ContainerTiers, "une couleur par conteneur")
for _, tier in Config.ContainerTiers do
	local worth = 0
	for _ = 1, 4000 do
		local loot = Loot.rollContainer(tier, "garage", random)
		check(#loot >= tier.minItems and #loot <= tier.maxItems, "taille de conteneur")
		for _, itemId in loot do
			check(tier.rarityWeights[Items[itemId].rarity] > 0, "rareté impossible dans ce conteneur")
			worth += Pricing.value(itemId, 0) / 4000
		end
	end
	print(`{tier.name}: départ {tier.startPrice}, valeur moyenne {math.round(worth)}`)
	check(tier.startPrice < worth * 0.6, `{tier.name} : prix de départ trop haut`)
end

-- Prix et affinage.
check(#Style.Levels == #Config.Refinements + 1, "un nom d'état par niveau")
for _, refinement in Config.Refinements do
	check(Toy.Tools[refinement.id] ~= nil, `{refinement.id} : outil manquant`)
end
for itemId in Items do
	for level = 0, #Config.Refinements do
		local value = Pricing.value(itemId, level)
		local cost = Pricing.refineCost(itemId, level)
		check(#Toy.item(itemId, level) > 0, `{itemId} : aspect manquant`)
		if cost then
			check(
				Pricing.value(itemId, level + 1) - value > cost,
				`{itemId} : l'étape {level + 1} n'est pas rentable`
			)
		else
			check(level == #Config.Refinements, `{itemId} : coût manquant`)
		end
		-- Plus c'est cher, plus c'est long ; au-delà de la limite, personne n'achète.
		local previous = 0
		for percent = 10, 150, 5 do
			local low, high = Pricing.saleWindow(itemId, level, value * percent / 100)
			check(low and low <= high and high >= previous, `{itemId} : délai de vente incohérent`)
			previous = high
		end
		check(Pricing.saleWindow(itemId, level, value * 1.51) == nil, "trop cher : ne doit pas partir")
		check(Pricing.verdict(itemId, level, value) == "fair", "le prix moyen est correct")
		check(Pricing.verdict(itemId, level, value * 2) == "absurd", "le double est trop cher")
		check(Pricing.isValidPrice(value, itemId, level), "prix moyen refusé")
		for _, bad in { 0, -5, 0 / 0, math.huge, 1.5, value * Config.MaxPriceRatio + 1 } do
			check(not Pricing.isValidPrice(bad, itemId, level), `prix {bad} accepté`)
		end
	end
end
check(Pricing.minBid({ price = 100 }) == 100, "première offre au prix de départ")
check(Pricing.minBid({ price = 100, bidder = "A" }) == 105, "surenchère de 5 %")
check(Pricing.minBid({ price = 3, bidder = "A" }) == 4, "surenchère d'au moins 1")
print("Tests OK")
