--!strict
-- Tous les réglages d'équilibrage. Lisible par le client : ne rien mettre de secret ici.
local Types = require(script.Parent.Types)

local Config = {}

Config.InventoryCapacity = 100

Config.PlotCount = 8
Config.PlotSize = 64
Config.PedestalsPerPlot = 4

Config.CratePromptDistance = 10
Config.CrateMaxReach = 16 -- marge serveur pour la latence
Config.CrateHitCooldown = 0.2
Config.CrateClaimSeconds = 6 -- une caisse entamée reste réservée pendant ce délai
Config.CrateMinSpacing = 9

Config.BaseDamage = 25 -- dégâts par coup, à mains nues
Config.LoadingScreenDistance = 100 -- au-delà, la téléportation affiche un chargement

-- Affinage, dans l'ordre : chaque étape exige la précédente et ajoute un pourcentage de la valeur de base.
local refinements: { Types.Refinement } = {
	{ id = "wash", action = "Wash", result = "Clean", bonus = 0.5, cost = 0.15, unlock = 0 },
	{ id = "polish", action = "Polish", result = "Polished", bonus = 0.75, cost = 0.3, unlock = 250 },
	{ id = "restore", action = "Restore", result = "Restored", bonus = 1.25, cost = 0.5, unlock = 2000 },
}
Config.Refinements = refinements
Config.RefineCooldown = 0.8

-- Vente aux PNJ. Délai en secondes selon le rapport prix / valeur, pour un objet Common.
-- Entre deux lignes, le délai est interpolé. Au-delà de la dernière, personne n'achète.
Config.ShelvesPerPlot = 8
Config.SaleTimes = {
	{ ratio = 0.5, min = 10, max = 20 },
	{ ratio = 0.8, min = 25, max = 50 },
	{ ratio = 1, min = 75, max = 180 },
	{ ratio = 1.25, min = 480, max = 900 },
	{ ratio = 1.5, min = 2400, max = 3600 },
}
Config.FirstSaleSeconds = 6 -- toute première vente, pour apprendre
Config.MaxPriceRatio = 10
Config.BrowseSeconds = { min = 12, max = 22 } -- entre deux clients curieux
Config.VisitWalkSeconds = 8 -- marche du client jusqu'au comptoir
Config.StreetStart = 36 -- côté place : les animaux font demi-tour
Config.StreetEnd = 360 -- bout de la rue : ils y apparaissent et disparaissent
Config.StreetPets = 7
Config.ShopReach = 50 -- distance max au centre de la boutique pour y agir

-- Enchères sur les piliers
Config.AuctionSeconds = 120
Config.AuctionExtendSeconds = 15 -- une offre tardive laisse au moins ce temps aux autres
Config.AuctionMinRaise = 0.05

-- Auction house : 3 conteneurs au contenu caché.
Config.ContainerCount = 3
Config.ContainerPeriod = 15 * 60
Config.ContainerFirstDelay = 2 * 60 -- première vente d'un serveur tout neuf
Config.ContainerBidSeconds = 60
Config.ContainerExtendSeconds = 8
Config.ContainerMinRaise = 0.1
Config.ContainerReach = 60
Config.ContainerRevealSeconds = 0.9 -- entre deux objets dévoilés
Config.ContainerShowSeconds = 15 -- objets exposés après l'ouverture
local containerTiers: { Types.ContainerTier } = {
	{
		name = "Rusty Container",
		weight = 55,
		startPrice = 40,
		minItems = 3,
		maxItems = 4,
		rarityWeights = { Common = 50, Uncommon = 35, Rare = 13, Epic = 2, Legendary = 0 },
	},
	{
		name = "Steel Container",
		weight = 33,
		startPrice = 200,
		minItems = 4,
		maxItems = 5,
		rarityWeights = { Common = 20, Uncommon = 38, Rare = 30, Epic = 11, Legendary = 1 },
	},
	{
		name = "Golden Container",
		weight = 12,
		startPrice = 900,
		minItems = 5,
		maxItems = 6,
		rarityWeights = { Common = 0, Uncommon = 25, Rare = 43, Epic = 26, Legendary = 6 },
	},
}
Config.ContainerTiers = containerTiers
-- Enchérisseurs PNJ : chacun s'arrête à une part tirée au hasard de la vraie valeur du contenu.
Config.Rivals = { "Rex", "Mittens", "Cocoa", "Biscuit", "Pepper" }
Config.RivalLimit = { min = 0.45, max = 1.05 }
Config.RivalDelay = { min = 3, max = 8 }

-- Objets équipés : bonus de dégâts sur les caisses, plus fort si l'objet est rare et affiné.
Config.EquipSlots = 4
Config.EquipLevelBonus = 0.25 -- par niveau d'affinage
local equipBoosts: { [Types.RarityId]: number } = {
	Common = 0.04,
	Uncommon = 0.08,
	Rare = 0.15,
	Epic = 0.3,
	Legendary = 0.6,
}
Config.EquipBoosts = equipBoosts

Config.SpawnPosition = Vector3.new(0, 0, 0)

local rarities: { [Types.RarityId]: Types.Rarity } = {
	Common = {
		name = "Common",
		order = 1,
		weight = 60,
		sellTimeScale = 1,
		color = Color3.fromRGB(176, 184, 196),
	},
	Uncommon = {
		name = "Uncommon",
		order = 2,
		weight = 25,
		sellTimeScale = 1.5,
		color = Color3.fromRGB(96, 200, 112),
	},
	Rare = { name = "Rare", order = 3, weight = 10, sellTimeScale = 2, color = Color3.fromRGB(80, 156, 255) },
	Epic = { name = "Epic", order = 4, weight = 4, sellTimeScale = 3, color = Color3.fromRGB(184, 104, 255) },
	Legendary = {
		name = "Legendary",
		order = 5,
		weight = 1,
		sellTimeScale = 4,
		color = Color3.fromRGB(255, 184, 48),
	},
}
Config.Rarities = rarities

local zones: { [string]: Types.Zone } = {
	garage = {
		name = "Abandoned Garage",
		center = Vector3.new(0, 0, -115),
		size = Vector2.new(110, 90),
		crateHealth = 100,
		maxCrates = 14,
		respawnSeconds = 6,
		lootCountWeights = { 60, 30, 10 },
	},
}
Config.Zones = zones

return Config
