-- Tests de la logique pure (tirages et catalogue). Lancer avec : lune run tests/run.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

-- Charge les modules de src/shared en imitant script.Parent et require de Roblox.
local cache = {}
local function load(name)
	if cache[name] == nil then
		local parent = setmetatable({}, {
			__index = function(_, child)
				return child
			end,
		})
		local chunk = luau.load(fs.readFile(`src/shared/{name}.luau`), {
			debugName = name,
			environment = {
				script = { Parent = parent },
				require = load,
				Vector2 = roblox.Vector2,
				Vector3 = roblox.Vector3,
				Color3 = roblox.Color3,
			},
		})
		cache[name] = { chunk() }
	end
	return cache[name][1]
end

local Config = load("Config")
local Items = load("Items")
local Loot = load("Loot")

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
