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
Config.CrateMinSpacing = 11
Config.CrateShareReward = 0.1 -- part des dégâts à faire pour avoir son butin sur un coffre partagé

-- Force : elle monte avec le nombre de caisses ouvertes (Pricing.strength), puis les objets équipés et les pets s'ajoutent.
Config.BaseDamage = 10 -- dégâts par coup au niveau 1
Config.StrengthStep = 0.25 -- part des dégâts de base gagnée à chaque niveau
Config.StrengthCurve = 1.5 -- plus c'est grand, plus il faut de caisses par niveau
Config.Crit = { chance = 0.1, scale = 3 } -- coup critique
Config.LoadingScreenDistance = 100 -- au-delà, la téléportation affiche un chargement

-- Affinage, dans l'ordre : chaque étape exige la précédente et ajoute un pourcentage de la valeur de base.
local refinements: { Types.Refinement } = {
	{ id = "wash", action = "Wash", result = "Clean", bonus = 0.5, cost = 0.08, unlock = 0 },
	{ id = "polish", action = "Polish", result = "Polished", bonus = 0.75, cost = 0.2, unlock = 250 },
	{ id = "restore", action = "Restore", result = "Restored", bonus = 1.25, cost = 0.35, unlock = 2000 },
}
Config.Refinements = refinements
Config.RefineCooldown = 0.8
Config.FreeWashes = 10 -- lavages offerts à chaque joueur

-- Grade de l'établi : le grade N travaille les N premières raretés. cost : prix pour atteindre ce grade.
local benchGrades: { Types.BenchGrade } = {
	{ rarity = "Common", cost = 0 },
	{ rarity = "Uncommon", cost = 150 },
	{ rarity = "Rare", cost = 800 },
	{ rarity = "Epic", cost = 3000 },
	{ rarity = "Legendary", cost = 12000 },
}
Config.BenchGrades = benchGrades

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
Config.PresenceSpeed = 3 -- les clients arrivent 3 fois plus vite quand le vendeur est dans sa boutique
Config.LuckyBuyer = { chance = 0.06, scale = 2 } -- client généreux, seulement quand le joueur est connecté
Config.FirstSaleSeconds = 6 -- toute première vente, pour apprendre
Config.MaxPriceRatio = 10
Config.PriceStep = 0.1 -- boutons de prix : part du prix moyen, toujours la même dans les deux sens
Config.FirstReviewSeconds = 5
Config.ReviewSeconds = { min = 40, max = 75 } -- entre deux avis, donnés sans entrer dans la boutique
Config.VisitWalkSeconds = 8 -- marche du client jusqu'au comptoir
Config.StreetStart = 36 -- côté place : les passants font demi-tour
Config.StreetEnd = 360 -- bout de la rue : ils y apparaissent et disparaissent
Config.StreetPeople = 7
Config.FewFriends = 5 -- en dessous, des joueurs Roblox au hasard complètent la rue
Config.ShopReach = 50 -- distance max au centre de la boutique pour y agir

-- Enchères entre joueurs, sur les étagères
Config.AuctionMinutes = { 5, 15, 30, 60 } -- durées au choix du vendeur
Config.AuctionDefaultMinutes = 15
Config.AuctionExtendSeconds = 15 -- une offre tardive laisse au moins ce temps aux autres
Config.AuctionMinRaise = 0.05

-- Traversée vers l'île 2. Prix calé sur environ 1 h 10 de jeu actif (scripts/sim-ferry.py).
Config.Ferry = { island = "World 2", price = 32500 }

-- Auction house : 3 conteneurs au contenu caché, misés depuis un écran unique.
Config.ContainerCount = 3
Config.ContainerPeriod = 15 * 60 -- ventes à heure fixe : h00, h15, h30, h45, sur tous les serveurs
Config.ContainerBidSeconds = 60
Config.ContainerExtendSeconds = 8
Config.ContainerMinRaise = 0.1
Config.HouseReach = 60 -- distance max à la porte pour miser ou acheter
Config.ContainerShowSeconds = 15 -- contenu dévoilé après la vente
local containerTiers: { Types.ContainerTier } = {
	{
		name = "Rusty Container",
		weight = 55,
		startPrice = 90,
		minItems = 3,
		maxItems = 4,
		rarityWeights = { Common = 50, Uncommon = 35, Rare = 13, Epic = 2, Legendary = 0 },
	},
	{
		name = "Steel Container",
		weight = 33,
		startPrice = 320,
		minItems = 4,
		maxItems = 5,
		rarityWeights = { Common = 20, Uncommon = 42, Rare = 29, Epic = 8.5, Legendary = 0.5 },
	},
	{
		name = "Golden Container",
		weight = 12,
		startPrice = 1000,
		minItems = 5,
		maxItems = 6,
		rarityWeights = { Common = 0, Uncommon = 32, Rare = 46, Epic = 19, Legendary = 3 },
	},
}
Config.ContainerTiers = containerTiers
-- Lots de l'auction house : achat immédiat, autant de fois qu'on veut, un objet par lot.
-- Les deux premiers se paient en pièces du jeu, la Royal Box en Robux. Toutes les chances sont affichées.
Config.LotAmounts = { 1, 10 }
local lots: { Types.Lot } = {
	{
		name = "Attic Lot",
		price = 190,
		featured = "jukebox",
		rarityWeights = { Common = 60, Uncommon = 25, Rare = 10, Epic = 4, Legendary = 1 },
	},
	{
		name = "Collector Lot",
		price = 420,
		featured = "arcade_cabinet",
		rarityWeights = { Common = 20, Uncommon = 40, Rare = 28, Epic = 10, Legendary = 2 },
	},
	{
		name = "Royal Box",
		-- Produits développeur à créer sur create.roblox.com : boîte ×1, puis ×10. 0 = pas encore en vente.
		products = { 0, 0 },
		featured = "gold_engine",
		rarityWeights = { Common = 0, Uncommon = 35, Rare = 40, Epic = 20, Legendary = 5 },
	},
}
Config.Lots = lots
-- Enchérisseurs PNJ : chacun s'arrête à une part tirée au hasard de la vraie valeur du contenu.
Config.Rivals = { "Rex", "Mittens", "Cocoa", "Biscuit", "Pepper" }
Config.RivalLimit = { min = 0.75, max = 1.15 }
Config.RivalDelay = { min = 3, max = 8 }

-- Objets équipés. Le bonus est plus fort si l'objet est rare et affiné.
-- scale convertit Config.EquipBoosts pour chaque effet.
local effects: { [Types.EffectId]: Types.Effect } = {
	power = { name = "Power", text = "crate damage", scale = 1 },
	charm = { name = "Charm", text = "coins from customers", scale = 0.4 },
	treasure = { name = "Treasure", text = "chance of a bonus item", scale = 0.5 },
	luck = { name = "Luck", text = "chance of Rare or better items", scale = 0.5 },
	wash = { name = "Bubbles", text = "cleaning speed", scale = 0.7 },
}
Config.Effects = effects
Config.EquipSlots = 4
-- Œuf à pets, sur la place. refund : pièces rendues quand le pet est déjà possédé.
Config.Egg = { name = "Pet Egg", price = 1500, refund = 300, reach = 24 }
-- Game passes de l'œuf. id : numéro du pass créé sur create.roblox.com. 0 = pas encore en vente
-- (« Coming soon! » en ligne, essai gratuit dans Studio).
local passes: { [Types.PassId]: Types.Pass } = {
	tripleHatch = { id = 0, name = "Triple Hatch", text = "Hatch 3 eggs at once" },
	autoHatch = { id = 0, name = "Auto Hatch", text = "Keeps hatching by itself" },
}
Config.Passes = passes
Config.PetSlots = 3 -- pets qui suivent le joueur en même temps
Config.EquipLevelBonus = 0.25 -- par niveau d'affinage
local equipBoosts: { [Types.RarityId]: number } = {
	Common = 0.04,
	Uncommon = 0.08,
	Rare = 0.15,
	Epic = 0.3,
	Legendary = 0.6,
	Mythic = 1,
}
Config.EquipBoosts = equipBoosts -- pot moyen d'une rareté : puissance totale, partagée entre les effets
Config.PotSpread = 0.3 -- chaque pot est tiré entre -30 % et +30 % de cette moyenne
local effectCounts: { [Types.RarityId]: number } = {
	Common = 1,
	Uncommon = 1,
	Rare = 2,
	Epic = 2,
	Legendary = 2,
	Mythic = 3,
}
Config.EffectCounts = effectCounts

-- Taille des personnages : les avatars géants sont réduits pour passer les portes.
Config.MaxCharacterHeight = 7.5

Config.SpawnPosition = Vector3.new(0, 0, 0)

local rarities: { [Types.RarityId]: Types.Rarity } = {
	Common = {
		name = "Common",
		order = 1,
		weight = 60,
		sellTimeScale = 1,
		color = Color3.fromRGB(184, 194, 212),
	},
	Uncommon = {
		name = "Uncommon",
		order = 2,
		weight = 25,
		sellTimeScale = 1.5,
		color = Color3.fromRGB(134, 210, 146),
	},
	Rare = { name = "Rare", order = 3, weight = 10, sellTimeScale = 2, color = Color3.fromRGB(122, 184, 250) },
	Epic = { name = "Epic", order = 4, weight = 4, sellTimeScale = 3, color = Color3.fromRGB(194, 150, 248) },
	Legendary = {
		name = "Legendary",
		order = 5,
		weight = 1,
		sellTimeScale = 4,
		color = Color3.fromRGB(255, 200, 92),
	},
	-- Aucun objet de cette rareté pour l'instant : pets seulement.
	Mythic = {
		name = "Mythic",
		order = 6,
		weight = 0,
		sellTimeScale = 5,
		color = Color3.fromRGB(246, 134, 186),
	},
}
Config.Rarities = rarities

-- Sortes de caisses. weight : fréquence d'apparition ; max : nombre maximum en même temps dans une zone.
-- shared : plusieurs joueurs peuvent frapper ensemble, et chacun reçoit son propre butin.
local zoneLoot: { [Types.RarityId]: number } = {}
for rarityId, rarity in rarities do
	zoneLoot[rarityId] = rarity.weight
end
local crateKinds: { [string]: Types.CrateKind } = {
	box = {
		name = "Cardboard Box",
		weight = 24,
		max = 6,
		health = 30,
		height = 2.8,
		lootCountWeights = { 1 },
		rarityWeights = zoneLoot,
	},
	crate = {
		name = "Crate",
		weight = 42,
		max = 11,
		health = 80,
		height = 4.1,
		lootCountWeights = { 60, 30, 10 },
		rarityWeights = zoneLoot,
	},
	big_crate = {
		name = "Big Crate",
		weight = 18,
		max = 4,
		health = 260,
		height = 6.4,
		lootCountWeights = { 0, 0, 50, 35, 15 },
		rarityWeights = zoneLoot,
	},
	safe = {
		name = "Safe",
		weight = 10,
		max = 2,
		health = 360,
		height = 4.6,
		lootCountWeights = { 50, 50 },
		rarityWeights = { Common = 20, Uncommon = 40, Rare = 28, Epic = 10, Legendary = 2 },
	},
	chest = {
		name = "Treasure Chest",
		weight = 6,
		max = 1,
		health = 1200,
		height = 4.6,
		shared = true,
		lootCountWeights = { 0, 50, 40, 10 },
		rarityWeights = { Common = 0, Uncommon = 35, Rare = 40, Epic = 20, Legendary = 5 },
	},
}
Config.CrateKinds = crateKinds

local zones: { [string]: Types.Zone } = {
	garage = {
		name = "Abandoned Garage",
		center = Vector3.new(0, 0, -128),
		size = Vector2.new(150, 110),
		maxCrates = 22,
		respawnSeconds = 6,
		potScale = 1,
	},
}
Config.Zones = zones

return Config
