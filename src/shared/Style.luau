--!strict
-- Direction artistique de VOTG : toutes les couleurs et la police viennent d'ici.
-- Règles complètes : docs/DIRECTION-ARTISTIQUE.md
local rgb = Color3.fromRGB

local Style = {}

Style.Font = Enum.Font.FredokaOne

Style.Color = {
	-- Contours et textes : un violet très foncé, jamais de noir pur.
	ink = rgb(41, 24, 66),
	white = rgb(255, 255, 255),

	-- Signature : l'or des trois boules du prêteur sur gages.
	gold = rgb(255, 200, 30),
	goldLight = rgb(255, 232, 110),
	goldDark = rgb(240, 146, 16),

	blue = rgb(46, 160, 255),
	blueLight = rgb(98, 200, 255),
	blueDark = rgb(24, 104, 226),
	pink = rgb(255, 92, 168),
	pinkDark = rgb(214, 44, 128),
	green = rgb(92, 222, 66),
	greenDark = rgb(38, 166, 46),
	red = rgb(255, 78, 84),
	redDark = rgb(206, 34, 62),
	purple = rgb(160, 92, 255),
	purpleDark = rgb(108, 48, 214),
	orange = rgb(255, 142, 40),
	orangeDark = rgb(222, 92, 18),
	teal = rgb(36, 212, 200),
	tealDark = rgb(12, 152, 160),

	-- Monde
	grass = rgb(104, 200, 74),
	grassAlt = rgb(92, 186, 66),
	grassSide = rgb(66, 160, 56),
	sand = rgb(255, 226, 150),
	water = rgb(54, 190, 250),
	path = rgb(255, 228, 164),
	pathAlt = rgb(250, 212, 138),
	curb = rgb(232, 164, 84),
	stone = rgb(196, 204, 226),
	stoneDark = rgb(142, 150, 184),
	metal = rgb(214, 224, 240),
	rubber = rgb(62, 56, 84),
	wood = rgb(228, 154, 84),
	woodLight = rgb(246, 186, 112),
	woodDark = rgb(160, 92, 48),
	wall = rgb(255, 246, 226),
}

-- États d'un objet, par niveau d'affinage + 1.
Style.Levels = {
	{ name = "Dirty", color = Style.Color.woodDark },
	{ name = "Clean", color = Style.Color.blue },
	{ name = "Polished", color = Style.Color.purple },
	{ name = "Restored", color = Style.Color.goldDark },
}

-- Couleur des conteneurs, dans l'ordre de Config.ContainerTiers.
Style.Containers = { rgb(190, 104, 70), rgb(84, 142, 206), rgb(255, 196, 40) }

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
