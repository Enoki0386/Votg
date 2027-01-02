--!strict
-- Catalogue des objets. Les clés sont sauvegardées : ne jamais les renommer.
local Types = require(script.Parent.Types)

local Items: { [string]: Types.ItemDef } = {
	old_tire = { name = "Old Tire", zone = "garage", rarity = "Common", value = 10, effect = "power" },
	rusty_wrench = { name = "Rusty Wrench", zone = "garage", rarity = "Common", value = 12, effect = "power" },
	paint_can = { name = "Paint Can", zone = "garage", rarity = "Common", value = 14, effect = "charm" },
	desk_lamp = { name = "Desk Lamp", zone = "garage", rarity = "Common", value = 18, effect = "treasure" },
	toaster = { name = "Toaster", zone = "garage", rarity = "Common", value = 20, effect = "charm" },
	skateboard = {
		name = "Skateboard",
		zone = "garage",
		rarity = "Uncommon",
		value = 45,
		effect = "treasure",
	},
	radio = { name = "Radio", zone = "garage", rarity = "Uncommon", value = 55, effect = "charm" },
	power_drill = { name = "Power Drill", zone = "garage", rarity = "Uncommon", value = 65, effect = "power" },
	electric_guitar = {
		name = "Electric Guitar",
		zone = "garage",
		rarity = "Rare",
		value = 180,
		effect = "charm",
	},
	film_camera = { name = "Film Camera", zone = "garage", rarity = "Rare", value = 220, effect = "treasure" },
	arcade_cabinet = {
		name = "Arcade Cabinet",
		zone = "garage",
		rarity = "Epic",
		value = 700,
		effect = "treasure",
	},
	jukebox = { name = "Jukebox", zone = "garage", rarity = "Epic", value = 900, effect = "charm" },
	gold_engine = {
		name = "Golden Engine",
		zone = "garage",
		rarity = "Legendary",
		value = 5000,
		effect = "power",
	},
}

return Items
