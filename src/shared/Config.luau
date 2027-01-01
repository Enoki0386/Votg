--!strict
-- Tous les réglages d'équilibrage. Lisible par le client : ne rien mettre de secret ici.
local Types = require(script.Parent.Types)

local Config = {}

Config.InventoryCapacity = 100

Config.PlotCount = 8
Config.PlotSize = 48
Config.PedestalsPerPlot = 4

Config.CratePromptDistance = 10
Config.CrateMaxReach = 16 -- marge serveur pour la latence
Config.CrateHitCooldown = 0.2
Config.CrateClaimSeconds = 6 -- une caisse entamée reste réservée pendant ce délai
Config.CrateMinSpacing = 9

Config.SpawnPosition = Vector3.new(0, 0, 0)

local rarities: { [Types.RarityId]: Types.Rarity } = {
	Common = { name = "Commun", order = 1, weight = 60, color = Color3.fromRGB(176, 184, 196) },
	Uncommon = { name = "Peu commun", order = 2, weight = 25, color = Color3.fromRGB(96, 200, 112) },
	Rare = { name = "Rare", order = 3, weight = 10, color = Color3.fromRGB(80, 156, 255) },
	Epic = { name = "Épique", order = 4, weight = 4, color = Color3.fromRGB(184, 104, 255) },
	Legendary = { name = "Légendaire", order = 5, weight = 1, color = Color3.fromRGB(255, 184, 48) },
}
Config.Rarities = rarities

local zones: { [string]: Types.Zone } = {
	garage = {
		name = "Garage abandonné",
		center = Vector3.new(0, 0, -115),
		size = Vector2.new(110, 90),
		crateHits = 4,
		maxCrates = 14,
		respawnSeconds = 6,
		lootCountWeights = { 60, 30, 10 },
	},
}
Config.Zones = zones

return Config
