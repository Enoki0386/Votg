--!strict
-- Unique point d'entrée du client. Le client affiche et demande ; il ne décide de rien.
-- Les écrans s'accrochent aux boutiques : la carte doit être entièrement arrivée.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local ContainerUI = require(script.Controllers.ContainerUI)
local CrateFX = require(script.Controllers.CrateFX)
local Discovery = require(script.Controllers.Discovery)
local Footsteps = require(script.Controllers.Footsteps)
local Guide = require(script.Controllers.Guide)
local Hud = require(script.Controllers.Hud)
local InventoryUI = require(script.Controllers.InventoryUI)
local LootReveal = require(script.Controllers.LootReveal)
local Menu = require(script.Controllers.Menu)
local OfflineUI = require(script.Controllers.OfflineUI)
local OfferUI = require(script.Controllers.OfferUI)
local Prompts = require(script.Controllers.Prompts)
local Restore = require(script.Controllers.Restore)
local Street = require(script.Controllers.Street)
local TabletUI = require(script.Controllers.TabletUI)
local Teleport = require(script.Controllers.Teleport)
local Inventory = require(script.Inventory)
local ItemInfo = require(script.ItemInfo)

Footsteps.start()
ItemInfo.start()
Teleport.start()
local gui = Hud.start()
LootReveal.start(gui)
Prompts.start()
Menu.start(gui, InventoryUI.start(gui))
TabletUI.start(gui)
Restore.start(gui)
OfferUI.start(gui)
ContainerUI.start(gui)
OfflineUI.start(gui)
Guide.start(gui)
Discovery.start()
Street.start()
CrateFX.start()
-- En dernier : tous les écrans sont abonnés avant le premier inventaire.
Inventory.start()
