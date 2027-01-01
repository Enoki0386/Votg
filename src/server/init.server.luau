--!strict
-- Unique point d'entrée du serveur : tous les init(), puis tous les start().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Crates = require(script.Systems.Crates)
local Inventory = require(script.Systems.Inventory)
local PlayerData = require(script.Systems.PlayerData)
local Plots = require(script.Systems.Plots)
local Teleport = require(script.Systems.Teleport)
local World = require(script.World)

Net.createAll()
local world = World.build()

Inventory.init()
Plots.init(world.plots)
Teleport.init()
Crates.init(world.cratesFolder)

-- En dernier : les systèmes ci-dessus doivent être abonnés avant le premier chargement.
PlayerData.start()
Crates.start()
