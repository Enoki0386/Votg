--!strict
-- Direction artistique de VOTG : toutes les couleurs et la police viennent d'ici.
-- Règles complètes : docs/DIRECTION-ARTISTIQUE.md
local rgb = Color3.fromRGB

local Style = {}

Style.Font = Enum.Font.FredokaOne

Style.Color = {
	-- Contours et textes : un bleu nuit doux, jamais de noir pur.
	ink = rgb(44, 56, 92),
	white = rgb(255, 255, 255),

	-- Panneaux d'interface : fond crème, creux bleu très pâle, pastilles sombres.
	panel = rgb(255, 250, 240),
	well = rgb(221, 236, 247),
	slot = rgb(196, 217, 235),
	dark = rgb(74, 92, 138),

	-- Signature : l'or des trois boules du prêteur sur gages.
	gold = rgb(255, 211, 105),
	goldLight = rgb(255, 234, 163),
	goldDark = rgb(232, 163, 72),

	blue = rgb(125, 196, 245),
	blueLight = rgb(168, 220, 252),
	blueDark = rgb(82, 150, 214),
	pink = rgb(250, 168, 200),
	pinkDark = rgb(217, 117, 162),
	green = rgb(138, 218, 158),
	greenDark = rgb(82, 172, 120),
	red = rgb(250, 130, 130),
	redDark = rgb(213, 86, 98),
	purple = rgb(188, 165, 242),
	purpleDark = rgb(140, 114, 206),
	orange = rgb(255, 180, 126),
	orangeDark = rgb(227, 134, 84),
	teal = rgb(128, 216, 206),
	tealDark = rgb(76, 166, 166),

	-- Monde
	grass = rgb(165, 216, 142),
	grassAlt = rgb(156, 208, 134),
	grassSide = rgb(120, 180, 118),
	leaf = rgb(122, 196, 142),
	leafLight = rgb(160, 220, 158),
	sand = rgb(250, 231, 188),
	water = rgb(122, 206, 234),
	path = rgb(242, 231, 211),
	pathAlt = rgb(233, 219, 196),
	curb = rgb(205, 189, 172),
	stone = rgb(205, 211, 224),
	stoneDark = rgb(155, 165, 190),
	metal = rgb(221, 229, 240),
	rubber = rgb(92, 97, 124),
	wood = rgb(219, 170, 126),
	woodLight = rgb(241, 205, 162),
	woodDark = rgb(166, 120, 94),
	wall = rgb(255, 246, 231),
}

-- États d'un objet, par niveau d'affinage + 1.
Style.Levels = {
	{ name = "Dirty", color = Style.Color.woodDark },
	{ name = "Clean", color = Style.Color.blue },
	{ name = "Polished", color = Style.Color.purple },
	{ name = "Restored", color = Style.Color.goldDark },
}

-- Couleur des conteneurs, dans l'ordre de Config.ContainerTiers.
Style.Containers = { rgb(214, 142, 112), rgb(132, 178, 222), rgb(255, 211, 105) }

-- Une couleur par boutique, dans l'ordre des parcelles : { claire, foncée }.
Style.Shops = {
	{ Style.Color.red, Style.Color.redDark },
	{ Style.Color.blue, Style.Color.blueDark },
	{ Style.Color.orange, Style.Color.orangeDark },
	{ Style.Color.purple, Style.Color.purpleDark },
	{ Style.Color.teal, Style.Color.tealDark },
	{ Style.Color.pink, Style.Color.pinkDark },
	{ Style.Color.green, Style.Color.greenDark },
	{ Style.Color.gold, Style.Color.goldDark },
}

return Style
