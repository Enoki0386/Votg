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

-- Affinage : ajouter une étape ici suffit côté règles ; il faut aussi son poste dans scripts/build-map.luau.
Config.DirtyValue = 0.6
local refinements: { Types.Refinement } = {
	{ id = "wash", action = "Wash", result = "Clean", cost = 0.12, value = 1 },
	{ id = "polish", action = "Polish", result = "Polished", cost = 0.2, value = 1.5 },
	{ id = "restore", action = "Restore", result = "Restored", cost = 0.35, value = 2.2 },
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
Config.VisitWalkSeconds = 5 -- marche du client jusqu'au comptoir
Config.ShopReach = 50 -- distance max au centre de la boutique pour y agir

-- Enchères sur les piliers
Config.AuctionSeconds = 120
Config.AuctionExtendSeconds = 15 -- une offre tardive laisse au moins ce temps aux autres
Config.AuctionMinRaise = 0.05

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
