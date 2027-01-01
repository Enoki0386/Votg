--!strict
-- Catalogue des objets. Les clés sont sauvegardées : ne jamais les renommer.
local Types = require(script.Parent.Types)

local Items: { [string]: Types.ItemDef } = {
	old_tire = { name = "Old Tire", zone = "garage", rarity = "Common" },
	rusty_wrench = { name = "Rusty Wrench", zone = "garage", rarity = "Common" },
	paint_can = { name = "Paint Can", zone = "garage", rarity = "Common" },
	desk_lamp = { name = "Desk Lamp", zone = "garage", rarity = "Common" },
	toaster = { name = "Toaster", zone = "garage", rarity = "Common" },
	skateboard = { name = "Skateboard", zone = "garage", rarity = "Uncommon" },
	radio = { name = "Radio", zone = "garage", rarity = "Uncommon" },
	power_drill = { name = "Power Drill", zone = "garage", rarity = "Uncommon" },
	electric_guitar = { name = "Electric Guitar", zone = "garage", rarity = "Rare" },
	film_camera = { name = "Film Camera", zone = "garage", rarity = "Rare" },
	arcade_cabinet = { name = "Arcade Cabinet", zone = "garage", rarity = "Epic" },
	jukebox = { name = "Jukebox", zone = "garage", rarity = "Epic" },
	gold_engine = { name = "Golden Engine", zone = "garage", rarity = "Legendary" },
}

return Items
