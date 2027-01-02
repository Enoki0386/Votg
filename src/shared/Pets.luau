--!strict
-- Catalogue des pets, du moins cher au plus cher. Achat direct en pièces du jeu, sans tirage.
-- Les identifiants sont sauvegardés : ne jamais les renommer.
local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

-- pets : identifiant -> true s'il suit le joueur, false s'il est seulement possédé.
export type Owned = { [string]: boolean }

local list: { Types.PetDef } = {
	{ id = "cat", name = "Garage Cat", rarity = "Common", price = 500, boosts = { charm = 0.08 } },
	{ id = "puppy", name = "Scrap Puppy", rarity = "Common", price = 750, boosts = { power = 0.15 } },
	{ id = "raccoon", name = "Lucky Raccoon", rarity = "Uncommon", price = 3500, boosts = { luck = 0.25 } },
	{
		id = "otter",
		name = "Bubble Otter",
		rarity = "Epic",
		price = 12000,
		boosts = { wash = 0.75, power = 0.3 },
	},
	{
		id = "fox",
		name = "Golden Fox",
		rarity = "Legendary",
		price = 40000,
		boosts = { charm = 0.15, luck = 0.5 },
	},
	{
		id = "dragon",
		name = "Moon Dragon",
		rarity = "Mythic",
		price = 150000,
		flies = true,
		boosts = { charm = 0.25, power = 0.75, luck = 1, wash = 1 },
	},
}

local byId: { [string]: Types.PetDef } = {}
for _, def in list do
	byId[def.id] = def
end

local Pets = {}

Pets.List = list

function Pets.find(id: string): Types.PetDef?
	return byId[id]
end

-- Pets qui suivent le joueur, dans l'ordre du catalogue.
function Pets.equipped(owned: Owned): { Types.PetDef }
	local found: { Types.PetDef } = {}
	for _, def in list do
		if owned[def.id] and #found < Config.PetSlots then
			table.insert(found, def)
		end
	end
	return found
end

-- Total des pets équipés pour un effet : 0,15 = +15 %.
function Pets.total(owned: Owned, effect: Types.EffectId): number
	local total = 0
	for _, def in Pets.equipped(owned) do
		total += def.boosts[effect] or 0
	end
	return total
end

-- Attribut « Pets » du joueur, lu par tous les clients : « cat+,puppy- ».
function Pets.encode(owned: Owned): string
	local words: { string } = {}
	for _, def in list do
		if owned[def.id] ~= nil then
			table.insert(words, def.id .. if owned[def.id] then "+" else "-")
		end
	end
	return table.concat(words, ",")
end

function Pets.decode(text: unknown): Owned
	local owned: Owned = {}
	if typeof(text) == "string" then
		for id, mark in string.gmatch(text, "([%w_]+)([+-])") do
			owned[id] = mark == "+"
		end
	end
	return owned
end

return Pets
