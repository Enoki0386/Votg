--!strict
-- Logique pure des prix : valeur, coût d'affinage, délai de vente, avis des clients.
-- Le serveur décide avec ces fonctions ; le client s'en sert seulement pour afficher.
local Config = require(script.Parent.Config)
local Items = require(script.Parent.Items)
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

-- Prix de la prochaine étape, ou nil si l'objet est déjà au maximum.
function Pricing.refineCost(itemId: string, level: number): number?
	local nextStep = Config.Refinements[level + 1]
	if not nextStep then
		return nil
	end
	return math.max(1, math.round(Items[itemId].value * nextStep.cost))
end

-- Bonus de dégâts d'un objet équipé.
function Pricing.equipBoost(itemId: string, level: number): number
	return Config.EquipBoosts[Items[itemId].rarity] * (1 + Config.EquipLevelBonus * level)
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
