-- Tests de la logique pure (tirages et catalogue). Lancer avec : lune run tests/run.luau
local load = require("../scripts/load-shared")

local Config = load("Config")
local Items = load("Items")
local Loot = load("Loot")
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
print("Tests OK")
