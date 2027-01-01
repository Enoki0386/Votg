--!strict
-- Catalogue des objets. Les clés sont sauvegardées : ne jamais les renommer.
local Types = require(script.Parent.Types)

local Items: { [string]: Types.ItemDef } = {
	old_tire = { name = "Old Tire", zone = "garage", rarity = "Common", value = 10 },
	rusty_wrench = { name = "Rusty Wrench", zone = "garage", rarity = "Common", value = 12 },
	paint_can = { name = "Paint Can", zone = "garage", rarity = "Common", value = 14 },
	desk_lamp = { name = "Desk Lamp", zone = "garage", rarity = "Common", value = 18 },
	toaster = { name = "Toaster", zone = "garage", rarity = "Common", value = 20 },
	skateboard = { name = "Skateboard", zone = "garage", rarity = "Uncommon", value = 45 },
	radio = { name = "Radio", zone = "garage", rarity = "Uncommon", value = 55 },
	power_drill = { name = "Power Drill", zone = "garage", rarity = "Uncommon", value = 65 },
	electric_guitar = { name = "Electric Guitar", zone = "garage", rarity = "Rare", value = 180 },
	film_camera = { name = "Film Camera", zone = "garage", rarity = "Rare", value = 220 },
	arcade_cabinet = { name = "Arcade Cabinet", zone = "garage", rarity = "Epic", value = 700 },
	jukebox = { name = "Jukebox", zone = "garage", rarity = "Epic", value = 900 },
	gold_engine = { name = "Golden Engine", zone = "garage", rarity = "Legendary", value = 5000 },
}

return Items
