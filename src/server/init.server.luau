--!strict
-- Unique point d'entrée du serveur : tous les init(), puis tous les start().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Crates = require(script.Systems.Crates)
local Inventory = require(script.Systems.Inventory)
local PlayerData = require(script.Systems.PlayerData)
local Plots = require(script.Systems.Plots)

Net.createAll()
local map = workspace:WaitForChild("Map")

Inventory.init()
Plots.init(map:WaitForChild("Plots"))
Crates.init(map:WaitForChild("Crates") :: Folder)

-- En dernier : les systèmes ci-dessus doivent être abonnés avant le premier chargement.
PlayerData.start()
Crates.start()
