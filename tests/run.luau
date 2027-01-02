-- Tests de la logique pure (tirages et catalogue). Lancer avec : lune run tests/run.luau
local load = require("../scripts/load-shared")

local Config = load("Config")
local Items = load("Items")
local Loot = load("Loot")
local Pets = load("Pets")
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
for zoneId in Config.Zones do
	local byRarity, total = {}, 0
	for _ = 1, DRAWS do
		local loot = Loot.rollCrate(zoneId, "crate", 0, random)
		check(
			#loot >= 1 and #loot <= #Config.CrateKinds.crate.lootCountWeights,
			"nombre d'objets hors limites"
		)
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

-- Sortes de caisses : modèle, butin dans les bornes, maximum par zone respecté, bonus d'objet.
local maximum = 0
for kindId, kind in Config.CrateKinds do
	check(Toy.Crates[kindId] ~= nil and #Toy.Crates[kindId]() > 0, `{kindId} : modèle 3D manquant`)
	maximum += kind.max
	local worth, hits = 0, math.ceil(kind.health / Config.BaseDamage)
	for _ = 1, 4000 do
		local loot = Loot.rollCrate("garage", kindId, 0, random)
		check(#loot >= 1 and #loot <= #kind.lootCountWeights, `{kindId} : nombre d'objets`)
		for _, itemId in loot do
			check(kind.rarityWeights[Items[itemId].rarity] > 0, `{kindId} : rareté impossible`)
			worth += Pricing.value(itemId, 0) / 4000
		end
	end
	check(#Loot.rollCrate("garage", kindId, 1, random) >= 2, "bonus d'objet sans effet")
	print(`{kind.name}: {hits} coups, valeur moyenne {math.round(worth)}`)
end
for _, zone in Config.Zones do
	check(zone.maxCrates <= maximum, "pas assez de caisses possibles pour remplir la zone")
	local counts = {}
	for _ = 1, zone.maxCrates do
		local kindId = Loot.rollCrateKind(counts, random)
		counts[kindId] = (counts[kindId] or 0) + 1
		check(counts[kindId] <= Config.CrateKinds[kindId].max, `{kindId} : maximum dépassé`)
	end
end

-- Force : elle monte avec les caisses, sans saut ni recul.
check(Pricing.strength(0) == 1 and Pricing.baseDamage(1) == Config.BaseDamage, "force de départ")
for level = 2, 40 do
	local needed = Pricing.cratesFor(level)
	check(Pricing.strength(needed) == level and Pricing.strength(needed - 1) == level - 1, `niveau {level}`)
end
check(Pricing.refineCost("toaster", 0, 1) == 0 and Pricing.refineCost("toaster", 0, 0) > 0, "lavages offerts")
check(Pricing.refineCost("toaster", 1, 5) > 0, "seul le lavage est offert")

-- Lots : revendre le contenu tel quel doit faire perdre des pièces, sinon l'argent est infini.
for _, lot in Config.Lots do
	local worth = 0
	for _ = 1, 20000 do
		worth += Pricing.value(Loot.rollItem("garage", lot.rarityWeights, random), 0) / 20000
	end
	print(`{lot.name}: prix {lot.price or "Robux"}, valeur moyenne {math.round(worth)}`)
	check((lot.price ~= nil) ~= (lot.products ~= nil), `{lot.name} : un seul moyen de paiement`)
	if lot.price then
		check(lot.price > worth * 1.2, `{lot.name} : trop rentable`)
	else
		check(#lot.products == #Config.LotAmounts, `{lot.name} : un produit par quantité`)
	end
	local sum = 0
	for _, outcome in Loot.outcomes("garage", lot.rarityWeights) do
		sum += outcome.chance * #outcome.itemIds
	end
	check(math.abs(sum - 1) < 1e-9, `{lot.name} : les chances affichées ne font pas 100 %`)
	check(lot.rarityWeights[Items[lot.featured].rarity] > 0, `{lot.name} : vedette impossible`)
end

-- Établi : un grade par rareté, dans l'ordre, le premier gratuit.
check(Config.BenchGrades[1].cost == 0, "le premier grade est gratuit")
for grade, info in Config.BenchGrades do
	check(Config.Rarities[info.rarity].order == grade, `grade {grade} : mauvaise rareté`)
end

-- Conteneurs : taille, raretés, et un prix de départ nettement sous la valeur moyenne.
check(#Toy.Constellations == Config.PlotCount, "une constellation par emplacement")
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
	check(tier.startPrice > worth * 0.3, `{tier.name} : prix de départ trop bas`)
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
		-- +10 % puis -10 % doit revenir au prix de départ, dans les deux sens.
		local priceStep = Pricing.priceStep(itemId, level)
		check(priceStep >= 1 and math.abs(priceStep - value / 10) <= 1, `{itemId} : écart de prix`)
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

-- Pets : 2 Common puis un par rareté demandée, modèles, et argent jamais infini grâce à eux seuls.
local rarities = {}
local charms, allChances = {}, 0
for index, pet in Pets.List do
	table.insert(rarities, pet.rarity)
	table.insert(charms, pet.boosts.charm or 0)
	check(#Toy.Pets[pet.id]() > 0, `{pet.id} : modèle 3D manquant`)
	check(index == 1 or pet.chance <= Pets.List[index - 1].chance, `{pet.id} : chances dans le désordre`)
	allChances += pet.chance
end
check(table.concat(rarities, " ") == "Common Common Uncommon Epic Legendary Mythic", "raretés des pets")
check(math.abs(allChances - 1) < 1e-9, "les chances de l'œuf ne font pas 100 %")
check(#Toy.egg() > 0 and Config.Egg.refund < Config.Egg.price, "œuf")
local hatched = {}
for _ = 1, DRAWS * 5 do
	local pet = Pets.roll(random)
	hatched[pet.id] = (hatched[pet.id] or 0) + 1
end
for _, pet in Pets.List do
	local share = (hatched[pet.id] or 0) / (DRAWS * 5)
	print(`{pet.name}: {string.format("%.1f", share * 100)} %`)
	check(math.abs(share - pet.chance) < 0.006, `{pet.id} : chance réelle {share}`)
end
table.sort(charms, function(a, b)
	return a > b
end)
local bestCharm = 0
for index = 1, Config.PetSlots do
	bestCharm += charms[index]
end
for _, lot in Config.Lots do
	if lot.price then
		local worth = 0
		for _, outcome in Loot.outcomes("garage", lot.rarityWeights) do
			for _, itemId in outcome.itemIds do
				worth += outcome.chance * Pricing.value(itemId, 0)
			end
		end
		check(lot.price > worth * (1 + bestCharm), `{lot.name} : rentable sans rien nettoyer avec les pets`)
	end
end
local owned = { cat = true, puppy = false, dragon = true }
check(Pets.encode(owned) == "cat+,puppy-,dragon+", "attribut des pets")
check(Pets.encode(Pets.decode("cat+,puppy-,dragon+")) == "cat+,puppy-,dragon+", "attribut relu")
check(next(Pets.decode(nil)) == nil and Pets.total(owned, "power") == 0.5, "bonus des pets équipés")

-- Effets au hasard : 1, 2 ou 3 selon la rareté, pot entre 70 et 130 % de la moyenne.
for itemId, def in Items do
	local sum = 0
	for _ = 1, 400 do
		local effects = Pricing.rollEffects(itemId, random)
		local count = 0
		for _ in effects do
			count += 1
		end
		local pot = Pricing.pot(itemId, effects)
		check(count == Config.EffectCounts[def.rarity], `{itemId} : nombre d'effets`)
		check(pot > 0.69 and pot < 1.31, `{itemId} : pot {pot}`)
		sum += pot / 400
	end
	check(math.abs(sum - 1) < 0.05, `{itemId} : pot moyen {sum}`)
	check(math.abs(Pricing.pot(itemId, Pricing.legacyEffects(itemId)) - 1) < 1e-6, "ancien effet")
end
local sample = { power = 0.2, wash = 0.1 }
local decoded = Pricing.decodeEffects(Pricing.encodeEffects(sample))
check(decoded.power == 0.2 and decoded.wash == 0.1 and decoded.luck == nil, "effets relus")
local radio = { id = "radio", level = 2, effects = sample, equipped = 1 }
check(math.abs(Pricing.equipBoost(radio, "power") - 0.3) < 1e-6, "affinage compté")
check(Pricing.equipBoost({ id = "radio", level = 0 }, "power") == 0, "aperçu sans bonus")
check(Pricing.effectText({ id = "radio", level = 0 }) == "1 random effect", "texte d'un aperçu")
check(Pricing.effectText(radio) == "+30% Power\n+15% Bubbles", "texte de deux effets")
check(
	Pricing.totalEffect({ a = radio, b = { id = "radio", level = 0, effects = sample } }, "power")
		== 0.2 * 1.5,
	"total"
)

-- Chance : +100 % double le poids des objets Rare et mieux.
local function rareShare(luck)
	local rare, total = 0, 0
	for _ = 1, DRAWS do
		for _, itemId in Loot.rollCrate("garage", "crate", 0, random, luck) do
			total += 1
			rare += if Config.Rarities[Items[itemId].rarity].order >= 3 then 1 else 0
		end
	end
	return rare / total
end
check(math.abs(rareShare(0) - 0.15) < 0.015, "chance de base")
check(math.abs(rareShare(1) - 0.3 / 1.15) < 0.015, "chance doublée")
print("Tests OK")
