--!strict
-- Logique pure des prix : valeur, coût d'affinage, délai de vente, avis des clients.
-- Le serveur décide avec ces fonctions ; le client s'en sert seulement pour afficher.
local Config = require(script.Parent.Config)
local Items = require(script.Parent.Items)
local Pets = require(script.Parent.Pets)
local Types = require(script.Parent.Types)

local Pricing = {}

-- Bonus total d'un niveau : 0,5 = +50 % de la valeur de base.
function Pricing.bonus(level: number): number
	local total = 0
	for step = 1, level do
		total += Config.Refinements[step].bonus
	end
	return total
end

function Pricing.value(itemId: string, level: number): number
	return math.round(Items[itemId].value * (1 + Pricing.bonus(level)))
end

-- Caisses à ouvrir en tout pour atteindre ce niveau de force : 3, 8, 16, 28...
function Pricing.cratesFor(strength: number): number
	local steps = strength - 1
	return math.ceil(Config.StrengthCurve * steps * steps) + steps
end

function Pricing.strength(cratesOpened: number): number
	local level = 1
	while cratesOpened >= Pricing.cratesFor(level + 1) do
		level += 1
	end
	return level
end

-- Dégâts d'un coup à ce niveau, sans objet ni pet.
function Pricing.baseDamage(strength: number): number
	return Config.BaseDamage * (1 + Config.StrengthStep * (strength - 1))
end

-- Prix de la prochaine étape, ou nil si l'objet est déjà au maximum. freeWashes : lavages offerts restants.
function Pricing.refineCost(itemId: string, level: number, freeWashes: number?): number?
	local nextStep = Config.Refinements[level + 1]
	if not nextStep then
		return nil
	end
	if level == 0 and (freeWashes or 0) > 0 then
		return 0
	end
	return math.max(1, math.round(Items[itemId].value * nextStep.cost))
end

-- Bonus d'un objet équipé, pour son propre effet : 0,15 = +15 %.
function Pricing.equipBoost(itemId: string, level: number): number
	local def = Items[itemId]
	local base = Config.EquipBoosts[def.rarity] * Config.Effects[def.effect].scale
	return base * (1 + Config.EquipLevelBonus * level)
end

function Pricing.effectText(itemId: string, level: number): string
	local effect = Config.Effects[Items[itemId].effect]
	local percent = math.round(Pricing.equipBoost(itemId, level) * 1000) / 10
	return `+{percent}% {effect.text}`
end

-- Total des objets équipés pour un effet.
function Pricing.totalEffect(inventory: Types.Inventory, effect: Types.EffectId): number
	local total = 0
	for _, item in inventory do
		if item.equipped and Items[item.id].effect == effect then
			total += Pricing.equipBoost(item.id, item.level)
		end
	end
	return total
end

-- Bonus complet du joueur pour un effet : objets équipés et pets.
function Pricing.boost(data: Types.PlayerSave, effect: Types.EffectId): number
	return Pricing.totalEffect(data.inventory, effect) + Pets.total(data.pets, effect)
end

-- Grade d'établi nécessaire pour travailler cet objet.
function Pricing.benchGrade(itemId: string): number
	for grade, info in Config.BenchGrades do
		if info.rarity == Items[itemId].rarity then
			return grade
		end
	end
	return #Config.BenchGrades
end

-- Écart des boutons de prix : calculé sur le prix moyen, donc +10 % puis -10 % revient au même prix.
function Pricing.priceStep(itemId: string, level: number): number
	return math.max(1, math.round(Pricing.value(itemId, level) * Config.PriceStep))
end

function Pricing.maxPrice(itemId: string, level: number): number
	return Pricing.value(itemId, level) * Config.MaxPriceRatio
end

-- Un prix envoyé par un client est un entier dans les bornes, ou refusé (NaN et infini compris).
function Pricing.isValidPrice(price: number, itemId: string, level: number): boolean
	return price == price and price >= 1 and price <= Pricing.maxPrice(itemId, level) and price % 1 == 0
end

function Pricing.verdict(itemId: string, level: number, price: number): Types.Verdict
	local ratio = price / Pricing.value(itemId, level)
	if ratio <= 0.8 then
		return "steal"
	elseif ratio <= 1.05 then
		return "fair"
	elseif ratio <= Config.SaleTimes[#Config.SaleTimes].ratio then
		return "pricey"
	end
	return "absurd"
end

-- Délai de vente minimum et maximum en secondes, ou nil si personne n'achètera à ce prix.
function Pricing.saleWindow(itemId: string, level: number, price: number): (number?, number?)
	local ratio = price / Pricing.value(itemId, level)
	local scale = Config.Rarities[Items[itemId].rarity].sellTimeScale
	local times = Config.SaleTimes
	if ratio <= times[1].ratio then
		return times[1].min * scale, times[1].max * scale
	end
	for index = 2, #times do
		local low, high = times[index - 1], times[index]
		if ratio <= high.ratio then
			local t = (ratio - low.ratio) / (high.ratio - low.ratio)
			return (low.min + (high.min - low.min) * t) * scale, (low.max + (high.max - low.max) * t) * scale
		end
	end
	return nil, nil
end

-- Plus petite offre acceptée : le prix de départ, puis une surenchère minimale.
function Pricing.nextBid(price: number, hasBidder: boolean, raise: number): number
	if not hasBidder then
		return price
	end
	return price + math.max(1, math.ceil(price * raise))
end

function Pricing.minBid(listing: Types.Listing): number
	return Pricing.nextBid(listing.price, listing.bidder ~= nil, Config.AuctionMinRaise)
end

return Pricing
