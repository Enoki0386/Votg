--!strict
-- Catalogue des objets. Les clés sont sauvegardées : ne jamais les renommer.
local Types = require(script.Parent.Types)

local Items: { [string]: Types.ItemDef } = {
	old_tire = { name = "Vieux pneu", zone = "garage", rarity = "Common" },
	rusty_wrench = { name = "Clé rouillée", zone = "garage", rarity = "Common" },
	paint_can = { name = "Pot de peinture", zone = "garage", rarity = "Common" },
	desk_lamp = { name = "Lampe de bureau", zone = "garage", rarity = "Common" },
	toaster = { name = "Grille-pain", zone = "garage", rarity = "Common" },
	skateboard = { name = "Skateboard", zone = "garage", rarity = "Uncommon" },
	radio = { name = "Poste de radio", zone = "garage", rarity = "Uncommon" },
	power_drill = { name = "Perceuse", zone = "garage", rarity = "Uncommon" },
	electric_guitar = { name = "Guitare électrique", zone = "garage", rarity = "Rare" },
	film_camera = { name = "Appareil photo argentique", zone = "garage", rarity = "Rare" },
	arcade_cabinet = { name = "Borne d'arcade", zone = "garage", rarity = "Epic" },
	jukebox = { name = "Juke-box", zone = "garage", rarity = "Epic" },
	gold_engine = { name = "Moteur en or", zone = "garage", rarity = "Legendary" },
}

return Items
