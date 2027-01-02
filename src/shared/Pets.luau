--!strict
-- Catalogue des pets, du plus courant au plus rare. Ils sortent de l'œuf (Config.Egg), payé en pièces du jeu.
-- Les identifiants sont sauvegardés : ne jamais les renommer.
local Config = require(script.Parent.Config)
local Loot = require(script.Parent.Loot)
local Types = require(script.Parent.Types)

-- pets : identifiant -> true s'il suit le joueur, false s'il est seulement possédé.
export type Owned = { [string]: boolean }

local list: { Types.PetDef } = {
	{ id = "cat", name = "Garage Cat", rarity = "Common", chance = 0.3, boosts = { charm = 0.05 } },
	{ id = "puppy", name = "Scrap Puppy", rarity = "Common", chance = 0.3, boosts = { power = 0.1 } },
	{ id = "raccoon", name = "Lucky Raccoon", rarity = "Uncommon", chance = 0.23, boosts = { luck = 0.15 } },
	{
		id = "otter",
		name = "Bubble Otter",
		rarity = "Epic",
		chance = 0.12,
		boosts = { wash = 0.5, power = 0.2 },
	},
	{
		id = "fox",
		name = "Golden Fox",
		rarity = "Legendary",
		chance = 0.04,
		boosts = { charm = 0.1, luck = 0.35 },
	},
	{
		id = "dragon",
		name = "Moon Dragon",
		rarity = "Mythic",
		chance = 0.01,
		flies = true,
		boosts = { charm = 0.15, power = 0.5, luck = 0.6, wash = 0.6 },
	},
}

local byId: { [string]: Types.PetDef } = {}
for _, def in list do
	byId[def.id] = def
end

local Pets = {}

Pets.List = list

-- Bonus possibles, dans l'ordre d'affichage, et leur nom court sur les cartes.
local effects: { Types.EffectId } = { "charm", "power", "luck", "wash" }
Pets.Effects = effects
local effectNames: { [Types.EffectId]: string } =
	{ charm = "Money", power = "Damage", luck = "Luck", wash = "Cleaning" }
Pets.EffectNames = effectNames

function Pets.find(id: string): Types.PetDef?
	return byId[id]
end

-- Tirage d'un œuf. random() renvoie un nombre dans [0, 1[ ; appelé uniquement par le serveur.
function Pets.roll(random: () -> number): Types.PetDef
	local weights: { number } = {}
	for _, def in list do
		table.insert(weights, def.chance)
	end
	return list[Loot.pickWeighted(weights, random)]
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
