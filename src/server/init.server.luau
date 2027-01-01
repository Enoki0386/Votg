--!strict
-- Unique point d'entrée du serveur : tous les init(), puis tous les start().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Auctions = require(script.Systems.Auctions)
local Containers = require(script.Systems.Containers)
local Crates = require(script.Systems.Crates)
local Display = require(script.Systems.Display)
local Equipment = require(script.Systems.Equipment)
local Inventory = require(script.Systems.Inventory)
local Listings = require(script.Systems.Listings)
local Market = require(script.Systems.Market)
local PlayerData = require(script.Systems.PlayerData)
local Plots = require(script.Systems.Plots)
local Settings = require(script.Systems.Settings)
local Wallet = require(script.Systems.Wallet)
local Workshop = require(script.Systems.Workshop)

Net.createAll()
local map = workspace:WaitForChild("Map")

-- Le ménage des ventes (enchères coupées, ventes hors ligne) passe avant le premier envoi de l'inventaire.
Wallet.init()
Auctions.init()
Market.init()
Inventory.init()
Display.init()
Plots.init(map:WaitForChild("Plots"))
Workshop.init()
Listings.init()
Equipment.init()
Settings.init()
Containers.init(map:WaitForChild("AuctionHouse"))
Crates.init(map:WaitForChild("Crates") :: Folder)

-- En dernier : les systèmes ci-dessus doivent être abonnés avant le premier chargement.
PlayerData.start()
Crates.start()
Market.start()
Auctions.start()
Containers.start()
Display.start()
