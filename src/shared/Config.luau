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

Config.BaseDamage = 25 -- dégâts par coup, à mains nues
Config.LoadingScreenDistance = 100 -- au-delà, la téléportation affiche un chargement

Config.SpawnPosition = Vector3.new(0, 0, 0)

local rarities: { [Types.RarityId]: Types.Rarity } = {
	Common = { name = "Common", order = 1, weight = 60, color = Color3.fromRGB(176, 184, 196) },
	Uncommon = { name = "Uncommon", order = 2, weight = 25, color = Color3.fromRGB(96, 200, 112) },
	Rare = { name = "Rare", order = 3, weight = 10, color = Color3.fromRGB(80, 156, 255) },
	Epic = { name = "Epic", order = 4, weight = 4, color = Color3.fromRGB(184, 104, 255) },
	Legendary = { name = "Legendary", order = 5, weight = 1, color = Color3.fromRGB(255, 184, 48) },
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
