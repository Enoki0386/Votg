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

	-- Or : l'étoile du logo, les pièces, les récompenses.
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

-- Matière de chaque couleur : une teinte de la palette a toujours la même texture (matériaux de Roblox, rien à importer).
-- Une pièce peut imposer la sienne avec piece.material. Couleur inconnue : lisse.
local skins: { [string]: Enum.Material } = {}

local function key(color: Color3): string
	return string.format("%d,%d,%d", color.R * 255 + 0.5, color.G * 255 + 0.5, color.B * 255 + 0.5)
end

function Style.skin(material: Enum.Material, colors: { Color3 })
	for _, color in colors do
		skins[key(color)] = material
	end
end

function Style.materialOf(color: Color3): Enum.Material
	return skins[key(color)] or Enum.Material.SmoothPlastic
end

do
	local C = Style.Color
	local M = Enum.Material
	Style.skin(M.WoodPlanks, { C.wood, C.woodLight })
	Style.skin(M.Wood, { C.woodDark })
	Style.skin(M.Metal, { C.metal, C.stoneDark, C.dark, C.gold, C.goldLight, C.goldDark })
	-- Tôle peinte
	Style.skin(M.Metal, {
		C.blue,
		C.blueDark,
		C.pink,
		C.pinkDark,
		C.red,
		C.redDark,
		C.purple,
		C.purpleDark,
		C.orange,
		C.orangeDark,
		C.teal,
		C.tealDark,
	})
	Style.skin(M.Concrete, { C.stone, C.curb })
	Style.skin(M.Pavement, { C.path, C.pathAlt })
	Style.skin(M.Plaster, { C.wall })
	Style.skin(M.Rubber, { C.rubber })
	Style.skin(M.Grass, { C.grass, C.grassAlt, C.grassSide })
	Style.skin(M.LeafyGrass, { C.leaf, C.leafLight })
	Style.skin(M.Sand, { C.sand })
end

-- États d'un objet, par niveau d'affinage + 1.
Style.Levels = {
	{ name = "Dirty", color = Style.Color.woodDark },
	{ name = "Clean", color = Style.Color.blue },
	{ name = "Polished", color = Style.Color.purple },
	{ name = "Restored", color = Style.Color.goldDark },
}

-- Couleur des conteneurs, dans l'ordre de Config.ContainerTiers.
Style.Containers = { rgb(214, 142, 112), rgb(132, 178, 222), rgb(255, 211, 105) }
Style.skin(Enum.Material.CorrodedMetal, { Style.Containers[1] })
Style.skin(Enum.Material.Metal, { Style.Containers[2] })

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
