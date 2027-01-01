--!strict
-- Unique point d'entrée du client. Le client affiche et demande ; il ne décide de rien.
local CrateFX = require(script.Controllers.CrateFX)
local Footsteps = require(script.Controllers.Footsteps)
local Hud = require(script.Controllers.Hud)
local InventoryUI = require(script.Controllers.InventoryUI)
local Teleport = require(script.Controllers.Teleport)

Footsteps.start()
Teleport.start()
local gui = Hud.start()
InventoryUI.start(gui)
CrateFX.start()
