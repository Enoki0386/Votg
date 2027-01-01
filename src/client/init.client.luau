--!strict
-- Unique point d'entrée du client. Le client affiche et demande ; il ne décide de rien.
-- Les écrans s'accrochent aux boutiques : la carte doit être entièrement arrivée.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local CrateFX = require(script.Controllers.CrateFX)
local Customers = require(script.Controllers.Customers)
local Footsteps = require(script.Controllers.Footsteps)
local Guide = require(script.Controllers.Guide)
local Hud = require(script.Controllers.Hud)
local InventoryUI = require(script.Controllers.InventoryUI)
local LootReveal = require(script.Controllers.LootReveal)
local OfflineUI = require(script.Controllers.OfflineUI)
local OfferUI = require(script.Controllers.OfferUI)
local Prompts = require(script.Controllers.Prompts)
local TabletUI = require(script.Controllers.TabletUI)
local Teleport = require(script.Controllers.Teleport)
local WorkshopUI = require(script.Controllers.WorkshopUI)
local Inventory = require(script.Inventory)
local ItemInfo = require(script.ItemInfo)

Footsteps.start()
ItemInfo.start()
Teleport.start()
local gui, column = Hud.start()
InventoryUI.start(gui, column)
LootReveal.start(gui)
Prompts.start()
TabletUI.start(gui)
WorkshopUI.start(gui)
OfferUI.start(gui)
OfflineUI.start(gui)
Guide.start(gui)
Customers.start()
CrateFX.start()
-- En dernier : tous les écrans sont abonnés avant le premier inventaire.
Inventory.start()
