--!strict
-- Icônes plates à gros contour, dessinées avec des formes simples : nettes à toute taille, sans image à importer.
-- Bien moins coûteuses qu'un modèle 3D. Repère : 100 x 100, chaque forme est placée par son centre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local C = Style.Color
local OUTLINE = 5

-- round : 0 = coins droits, 1 = ovale. flat : détail sans contour, posé par-dessus.
type Shape = {
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	round: number?,
	turn: number?,
	flat: boolean?,
}

local function shape(
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	round: number?,
	turn: number?
): Shape
	return { x = x, y = y, w = w, h = h, color = color, round = round, turn = turn }
end

local function flat(
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	round: number?,
	turn: number?
): Shape
	return { x = x, y = y, w = w, h = h, color = color, round = round, turn = turn, flat = true }
end

local icons: { [string]: { Shape } } = {
	coin = {
		shape(50, 50, 84, 84, C.goldDark, 1),
		flat(50, 47, 76, 76, C.gold, 1),
		flat(50, 47, 56, 56, C.goldDark, 1),
		flat(50, 49, 50, 50, C.goldLight, 1),
		flat(50, 48, 12, 34, C.goldDark, 0.6),
	},
	crate = {
		shape(50, 52, 82, 78, C.woodDark, 0.15),
		flat(50, 52, 62, 58, C.woodLight),
		flat(50, 52, 78, 12, C.wood, 0, 42),
		flat(50, 20, 74, 12, C.wood, 0.3),
		flat(50, 84, 74, 12, C.wood, 0.3),
		flat(16, 52, 12, 70, C.wood, 0.3),
		flat(84, 52, 12, 70, C.wood, 0.3),
	},
	-- Main qui clique : la force d'un coup.
	click = {
		shape(24, 24, 7, 20, C.gold, 1, -45),
		shape(44, 14, 7, 20, C.gold, 1),
		shape(14, 44, 20, 7, C.gold, 1),
		shape(62, 72, 46, 40, C.white, 0.5),
		shape(44, 50, 15, 46, C.white, 1),
		shape(58, 56, 14, 30, C.white, 1),
		shape(71, 59, 14, 28, C.white, 1),
		shape(82, 65, 13, 28, C.white, 1),
		shape(35, 69, 14, 32, C.white, 1, -38),
		flat(44, 50, 14, 45, C.white, 1),
		flat(60, 74, 42, 32, C.white, 0.5),
		flat(61, 89, 34, 7, C.blueLight, 1),
	},
	paw = {
		shape(50, 66, 54, 44, C.orange, 0.9),
		shape(20, 46, 20, 28, C.orange, 1, -20),
		shape(39, 26, 20, 30, C.orange, 1, -6),
		shape(61, 26, 20, 30, C.orange, 1, 6),
		shape(80, 46, 20, 28, C.orange, 1, 20),
		flat(50, 69, 36, 26, C.white, 0.9),
	},
	book = {
		shape(50, 50, 70, 84, C.purpleDark, 0.16),
		flat(56, 47, 58, 76, C.purple, 0.14),
		flat(54, 86, 60, 8, C.white, 0.3),
		flat(57, 34, 36, 24, C.white, 0.25),
		flat(57, 30, 24, 5, C.purpleDark, 1),
		flat(57, 39, 24, 5, C.purpleDark, 1),
	},
	bag = {
		shape(50, 20, 34, 26, C.orangeDark, 0.8),
		flat(50, 22, 18, 14, C.ink, 0.8),
		shape(16, 66, 16, 34, C.orangeDark, 0.6),
		shape(84, 66, 16, 34, C.orangeDark, 0.6),
		shape(50, 57, 64, 72, C.orange, 0.45),
		flat(50, 42, 64, 12, C.orangeDark),
		shape(50, 74, 44, 28, C.gold, 0.35),
		flat(50, 68, 28, 6, C.goldDark, 1),
	},
	shop = {
		shape(50, 64, 72, 56, C.wall, 0.08),
		flat(66, 74, 20, 36, C.pinkDark, 0.15),
		flat(36, 68, 26, 22, C.blueLight, 0.15),
		shape(50, 28, 88, 28, C.white, 0.3),
		flat(14.5, 28, 17, 28, C.red, 0.3),
		flat(50, 28, 18, 28, C.red),
		flat(85.5, 28, 17, 28, C.red, 0.3),
	},
	gear = {
		shape(50, 50, 90, 22, C.stone, 0.25),
		shape(50, 50, 90, 22, C.stone, 0.25, 60),
		shape(50, 50, 90, 22, C.stone, 0.25, 120),
		shape(50, 50, 66, 66, C.stone, 1),
		flat(50, 50, 88, 20, C.stone, 0.25),
		flat(50, 50, 88, 20, C.stone, 0.25, 60),
		flat(50, 50, 88, 20, C.stone, 0.25, 120),
		flat(50, 50, 30, 30, C.ink, 1),
	},
	-- Haltère : les objets équipés rendent plus fort.
	equip = {
		shape(50, 50, 60, 12, C.stoneDark, 0.3, -35),
		shape(25, 67.5, 14, 52, C.red, 0.5, -35),
		shape(75, 32.5, 14, 52, C.red, 0.5, -35),
		shape(14, 75, 10, 32, C.redDark, 0.5, -35),
		shape(86, 25, 10, 32, C.redDark, 0.5, -35),
	},
	-- Repère de carte : revenir sur la place.
	pin = {
		shape(50, 62.6, 32, 32, C.red, 0.1, 45),
		shape(50, 40, 64, 64, C.red, 1),
		flat(50, 62.6, 32, 32, C.red, 0.1, 45),
		flat(50, 40, 28, 28, C.white, 1),
	},
	gavel = {
		shape(58, 60, 14, 62, C.woodLight, 0.4, -45),
		shape(36, 36, 52, 30, C.wood, 0.15, -45),
		shape(18, 54, 10, 40, C.gold, 0.4, -45),
		shape(54, 18, 10, 40, C.gold, 0.4, -45),
		shape(30, 90, 50, 12, C.woodDark, 0.4),
	},
	menu = {
		shape(30, 30, 30, 30, C.white, 0.35),
		shape(70, 30, 30, 30, C.white, 0.35),
		shape(30, 70, 30, 30, C.white, 0.35),
		shape(70, 70, 30, 30, C.white, 0.35),
	},
	chest = {
		shape(50, 36, 84, 40, C.red, 0.6),
		shape(50, 64, 84, 44, C.red, 0.12),
		flat(50, 44, 84, 9, C.goldDark),
		flat(22, 55, 11, 62, C.gold, 0.1),
		flat(78, 55, 11, 62, C.gold, 0.1),
		shape(50, 50, 20, 22, C.goldLight, 0.3),
		flat(50, 51, 6, 10, C.ink, 1),
	},
	clover = {
		shape(56, 78, 9, 36, C.greenDark, 1, -14),
		shape(34, 32, 38, 38, C.green, 1),
		shape(66, 32, 38, 38, C.green, 1),
		shape(34, 60, 38, 38, C.green, 1),
		shape(66, 60, 38, 38, C.green, 1),
		flat(50, 46, 30, 30, C.green, 0.4),
		flat(34, 32, 30, 30, C.green, 1),
		flat(66, 32, 30, 30, C.green, 1),
		flat(34, 60, 30, 30, C.green, 1),
		flat(66, 60, 30, 30, C.green, 1),
		flat(50, 46, 10, 10, C.greenDark, 1),
	},
	drop = {
		shape(50, 38, 31, 31, C.blue, 0.1, 45),
		shape(50, 60, 62, 62, C.blue, 1),
		flat(50, 38, 31, 31, C.blue, 0.1, 45),
		flat(37, 62, 12, 24, C.white, 1, 15),
	},
	clock = {
		shape(50, 50, 86, 86, C.green, 1),
		flat(50, 50, 66, 66, C.white, 1),
		flat(50, 38, 8, 30, C.ink, 1),
		flat(60, 54, 24, 8, C.ink, 1, 25),
	},
	lock = {
		shape(50, 36, 48, 56, C.stone, 0.9),
		flat(50, 38, 26, 36, C.ink, 0.9),
		shape(50, 66, 70, 52, C.gold, 0.25),
		flat(50, 62, 14, 14, C.ink, 1),
		flat(50, 72, 7, 18, C.ink, 0.6),
	},
	sparkle = {
		shape(50, 50, 20, 84, C.goldLight, 1),
		shape(50, 50, 84, 20, C.goldLight, 1),
		flat(50, 50, 18, 82, C.goldLight, 1),
		flat(50, 50, 30, 30, C.white, 1),
	},
	-- Clé plate : restaurer.
	wrench = {
		shape(54, 54, 20, 66, C.stone, 0.4, -45),
		shape(28, 28, 44, 44, C.stone, 1),
		flat(54, 54, 18, 64, C.stone, 0.4, -45),
		flat(20, 20, 18, 34, C.ink, 0.2, -45),
		flat(75, 75, 9, 9, C.ink, 1),
	},
}

local Glyph = {}

-- Exposé pour les vérifications (tests et aperçu).
Glyph.Icons = icons

function Glyph.new(parent: Instance, name: string, size: UDim2): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Glyph"
	holder.Size = size
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = holder

	local function add(item: Shape, grow: number, color: Color3, order: number)
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(item.x / 100, item.y / 100)
		frame.Size = UDim2.fromScale((item.w + grow) / 100, (item.h + grow) / 100)
		frame.Rotation = item.turn or 0
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = color
		frame.ZIndex = order
		local round = item.round or (if grow > 0 then 0.08 else 0)
		if round > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(round / 2, 0)
			corner.Parent = frame
		end
		frame.Parent = holder
	end
	-- Le contour de chaque forme passe juste derrière elle.
	for index, item in icons[name] do
		if not item.flat then
			add(item, OUTLINE * 2, C.ink, index * 2)
		end
		add(item, 0, item.color, index * 2 + 1)
	end
	return holder
end

return Glyph
