--!strict
-- Modèles 3D low-poly construits en blocs, sans aucun asset importé. Textures : Style.materialOf.
-- cyl() et ball() décrivent des formes rondes : facet() les taille en facettes au moment de construire.
-- Servent au décor, aux objets exposés et aux icônes de l'interface. Le bas est à y = 0, la face vers -Z.
local Style = require(script.Parent.Style)

local C = Style.Color
local rgb = Color3.fromRGB

type Kind = "Box" | "Ball" | "Cylinder" | "Wedge" | "Corner"

export type Piece = {
	kind: Kind,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	reflectance: number?,
}

local Toy = {}

local function place(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function box(
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	rx: number?,
	ry: number?,
	rz: number?
): Piece
	return { kind = "Box", size = Vector3.new(sx, sy, sz), cframe = place(x, y, z, rx, ry, rz), color = color }
end

local function ball(
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	rz: number?
): Piece
	return { kind = "Ball", size = Vector3.new(sx, sy, sz), cframe = place(x, y, z, 0, 0, rz), color = color }
end

-- Cylindre de diamètre d et de longueur h, le long de l'axe donné.
local function cyl(
	axis: "X" | "Y" | "Z",
	d: number,
	h: number,
	x: number,
	y: number,
	z: number,
	color: Color3
): Piece
	local cframe = CFrame.new(x, y, z)
	if axis == "Y" then
		cframe *= CFrame.Angles(0, 0, math.pi / 2)
	elseif axis == "Z" then
		cframe *= CFrame.Angles(0, math.pi / 2, 0)
	end
	return { kind = "Cylinder", size = Vector3.new(h, d, d), cframe = cframe, color = color }
end

-- Impose une matière aux pièces qui n'en ont pas.
local function skinned(material: Enum.Material, pieces: { Piece }): { Piece }
	for _, piece in pieces do
		piece.material = piece.material or material
	end
	return pieces
end

local function neon(piece: Piece): Piece
	piece.material = Enum.Material.Neon
	return piece
end

-- Bloc aux coins coupés, vu de face (axe Z) ou de dessus (axe Y). r : taille de la coupe.
local function rounded(
	axis: "Y" | "Z",
	sx: number,
	sy: number,
	sz: number,
	r: number,
	x: number,
	y: number,
	z: number,
	color: Color3
): { Piece }
	local pieces: { Piece }
	local cut = r * math.sqrt(2)
	if axis == "Z" then
		pieces = {
			box(sx - 2 * r, sy, sz, x, y, z, color),
			box(sx, sy - 2 * r, sz, x, y, z, color),
		}
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				table.insert(
					pieces,
					box(cut, cut, sz, x + a * (sx / 2 - r), y + b * (sy / 2 - r), z, color, 0, 0, 45)
				)
			end
		end
	else
		pieces = {
			box(sx - 2 * r, sy, sz, x, y, z, color),
			box(sx, sy, sz - 2 * r, x, y, z, color),
		}
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				table.insert(
					pieces,
					box(cut, sy, cut, x + a * (sx / 2 - r), y, z + b * (sz / 2 - r), color, 0, 45, 0)
				)
			end
		end
	end
	return pieces
end

local function join(...: { Piece }): { Piece }
	local all: { Piece } = {}
	for _, list in { ... } do
		for _, piece in list do
			table.insert(all, piece)
		end
	end
	return all
end

-- Pyramide à base carrée, pointe en haut : quatre coins. y est le bas de la pyramide.
local function pyramid(
	width: number,
	height: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	turn: number?
): { Piece }
	local pieces: { Piece } = {}
	local base = place(x, y + height / 2, z, 0, turn)
	for quarter = 0, 3 do
		table.insert(pieces, {
			kind = "Corner" :: Kind,
			size = Vector3.new(width / 2, height, width / 2),
			cframe = base * CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(-width / 4, 0, width / 4),
			color = color,
		})
	end
	return pieces
end

-- Pan incliné : le côté haut est vers +Z.
local function wedge(
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	ry: number?
): Piece
	return { kind = "Wedge", size = Vector3.new(sx, sy, sz), cframe = place(x, y, z, 0, ry), color = color }
end

-- Taille une forme ronde en facettes plates. Les boîtes passent telles quelles.
local OCTAGON = math.sqrt(2) - 1
local SMOOTH = 1.25 -- en dessous, une boule est un détail (œil, reflet) : on garde une seule pièce

local function facet(piece: Piece, out: { Piece })
	local function add(size: Vector3, offset: CFrame)
		local copy = table.clone(piece)
		copy.kind = "Box"
		copy.size = size
		copy.cframe = piece.cframe * offset
		table.insert(out, copy)
	end
	local size = piece.size
	if piece.kind == "Cylinder" then
		local d = size.Y
		if d < 0.6 then
			add(Vector3.new(size.X, d * 0.88, d * 0.88), CFrame.new())
			return
		end
		-- Huit côtés, ou six pour les petites pièces.
		local count = if d < 2.6 then 3 else 4
		local side = d * (if count == 3 then 1 / math.sqrt(3) else OCTAGON)
		for index = 0, count - 1 do
			add(Vector3.new(size.X, d, side), CFrame.Angles((index + 0.5) * math.pi / count, 0, 0))
		end
	elseif piece.kind == "Ball" and math.max(size.X, size.Y, size.Z) >= SMOOTH then
		-- Trois blocs croisés, puis les douze arêtes coupées.
		add(Vector3.new(size.X, size.Y * OCTAGON, size.Z * OCTAGON), CFrame.new())
		add(Vector3.new(size.X * OCTAGON, size.Y, size.Z * OCTAGON), CFrame.new())
		add(Vector3.new(size.X * OCTAGON, size.Y * OCTAGON, size.Z), CFrame.new())
		local round = size.X == size.Y and size.Y == size.Z
		local half = size / 2
		local function edges(a: number, b: number, length: number, turn: CFrame)
			if round then
				for _, angle in { 45, -45 } do
					add(
						Vector3.new(2 * a, 2 * a * OCTAGON, length),
						turn * CFrame.Angles(0, 0, math.rad(angle))
					)
				end
				return
			end
			for _, sideA in { -1, 1 } do
				for _, sideB in { -1, 1 } do
					local run = Vector2.new(a * (1 - OCTAGON), b * (1 - OCTAGON))
					local thick = math.min(a, b) * 0.7
					local middle = Vector3.new(sideA * a, sideB * b, 0) * ((1 + OCTAGON) / 2)
					local angle = math.atan2(-sideA * sideB * run.Y, run.X)
					local normal = Vector3.new(sideA * run.Y, sideB * run.X, 0).Unit
					add(
						Vector3.new(run.Magnitude, thick, length),
						turn * CFrame.new(middle - normal * (thick / 2)) * CFrame.Angles(0, 0, angle)
					)
				end
			end
		end
		edges(half.X, half.Y, size.Z * OCTAGON, CFrame.new())
		edges(half.Z, half.Y, size.X * OCTAGON, CFrame.Angles(0, math.pi / 2, 0))
		edges(half.X, half.Z, size.Y * OCTAGON, CFrame.Angles(math.pi / 2, 0, 0))
	else
		table.insert(out, piece)
	end
end

Toy.pyramid = pyramid
Toy.wedge = wedge
Toy.box = box
Toy.ball = ball
Toy.cyl = cyl
Toy.neon = neon
Toy.rounded = rounded
Toy.join = join

-- Étoile à facettes dans le plan de face. r : rayon des pointes ; inner : rayon des creux, en part de r.
local function star(
	r: number,
	depth: number,
	x: number,
	y: number,
	z: number,
	color: Color3,
	turn: number?,
	points: number?,
	inner: number?
): { Piece }
	local pieces: { Piece } = {}
	local count = points or 5
	local hollow = r * (inner or 0.5)
	local half = math.pi / count
	local side, base = hollow * math.sin(half), hollow * math.cos(half)
	for index = 0, count - 1 do
		local arm = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(turn or 0) + index * 2 * half)
		table.insert(pieces, {
			kind = "Box" :: Kind,
			size = Vector3.new(2 * side, base, depth),
			cframe = arm * CFrame.new(0, base / 2, 0),
			color = color,
		})
		for _, hand in { -1, 1 } do
			table.insert(pieces, {
				kind = "Wedge" :: Kind,
				size = Vector3.new(depth, r - base, side),
				cframe = arm
					* CFrame.new(hand * side / 2, (r + base) / 2, 0)
					* CFrame.Angles(0, -hand * math.pi / 2, 0),
				color = color,
			})
		end
	end
	return pieces
end

Toy.star = star

-- Triangle plein dans le plan de face, fait de deux pans inclinés.
local function triangle(
	a: Vector2,
	b: Vector2,
	c: Vector2,
	depth: number,
	z: number,
	color: Color3
): { Piece }
	-- Le plus grand côté sert de base : la hauteur tombe toujours dedans.
	if (b - c).Magnitude >= (a - b).Magnitude and (b - c).Magnitude >= (a - c).Magnitude then
		a, b, c = b, c, a
	elseif (a - c).Magnitude >= (a - b).Magnitude then
		a, b, c = a, c, b
	end
	local foot = a + (b - a).Unit * (c - a):Dot((b - a).Unit)
	local rise = c - foot
	local pieces: { Piece } = {}
	if rise.Magnitude < 0.02 then
		return pieces
	end
	local up = rise.Unit
	local upright = CFrame.Angles(0, 0, math.atan2(up.Y, up.X) - math.pi / 2)
	for _, corner in { a, b } do
		local run = foot - corner
		if run.Magnitude > 0.02 then
			local hand = if run:Dot(Vector2.new(up.Y, -up.X)) > 0 then 1 else -1
			local middle = (corner + c) / 2
			table.insert(pieces, {
				kind = "Wedge" :: Kind,
				size = Vector3.new(depth, rise.Magnitude, run.Magnitude),
				cframe = CFrame.new(middle.X, middle.Y, z)
					* upright
					* CFrame.Angles(0, hand * math.pi / 2, 0),
				color = color,
			})
		end
	end
	return pieces
end

Toy.triangle = triangle

-- Logo : un croissant de lune pastel, une étoile en son centre, posés sur de petits nuages.
-- Grand voilier de traversée, proue vers -Z, pont à y = 0 (la coque descend sous l'eau).
function Toy.ferry(): { Piece }
	local keel, hull, trim = C.dark, C.teal, C.tealDark
	local pieces: { Piece } = {}
	local function add(...: { Piece })
		for _, piece in join(...) do
			table.insert(pieces, piece)
		end
	end

	-- Coque en quatre bandes qui s'évasent, et sa proue en pointe.
	local function bow(width: number, height: number, length: number, y: number, color: Color3)
		for _, side in { -1, 1 } do
			table.insert(pieces, {
				kind = "Wedge" :: Kind,
				size = Vector3.new(height, width / 2, length),
				cframe = place(side * width / 4, y, -14 - length / 2, 0, 0, -side * 90),
				color = color,
			})
		end
	end
	local bands = {
		{ width = 12, height = 2, y = -4.4, length = 6, color = keel },
		{ width = 14.6, height = 1.8, y = -2.5, length = 8.5, color = trim },
		{ width = 16, height = 1.2, y = -1.1, length = 10, color = hull },
		{ width = 16.4, height = 0.3, y = -0.45, length = 10.4, color = C.gold },
		{ width = 16.8, height = 0.5, y = -0.05, length = 10.8, color = C.white },
		{ width = 15.6, height = 0.2, y = 0.22, length = 9.8, color = C.woodLight },
	}
	for _, band in bands do
		add({ box(band.width, band.height, 32, 0, band.y, 2, band.color) })
		bow(band.width, band.height, band.length, band.y, band.color)
	end
	-- Lattes du pont.
	for x = -6, 6, 2 do
		add({ box(0.15, 0.05, 31, x, 0.34, 2, C.wood) })
	end

	for _, side in { -1, 1 } do
		-- Garde-corps, ouvert à la passerelle (côté -X).
		for z = -13, 7, 4 do
			if side == 1 or math.abs(z - 2) > 3 then
				add({
					box(0.45, 2.2, 0.45, side * 7.7, 1.3, z, C.white),
					ball(0.8, 0.8, 0.8, side * 7.7, 2.7, z, C.gold),
				})
			end
		end
		if side == 1 then
			add({ box(0.55, 0.4, 22, 7.7, 2.3, -3, C.woodDark) })
		else
			add({
				box(0.55, 0.4, 12.4, -7.7, 2.3, -8, C.woodDark),
				box(0.55, 0.4, 2.6, -7.7, 2.3, 7, C.woodDark),
			})
		end
		-- Hublots cerclés d'or, bouées.
		for z = -10, 14, 6 do
			add({
				cyl("X", 1.5, 0.3, side * 8.05, -1.2, z, C.gold),
				neon(cyl("X", 0.9, 0.4, side * 8.08, -1.2, z, C.goldLight)),
			})
		end
		for _, z in { -6, 10 } do
			add({
				cyl("X", 2.6, 0.6, side * 8.5, 0.5, z, C.red),
				cyl("X", 1.2, 0.7, side * 8.5, 0.5, z, C.white),
			})
		end
	end

	-- Château arrière : la cabine, son toit rayé, et la barre sur la terrasse.
	add({
		box(13, 5.4, 9, 0, 3, 13.5, C.wall),
		box(13.6, 0.5, 9.6, 0, 0.6, 13.5, C.woodDark),
		box(14.6, 0.6, 10.8, 0, 6, 13.5, C.purple),
		box(3, 3.8, 0.3, 0, 2.2, 8.9, C.woodDark),
		ball(0.5, 0.5, 0.4, 0.8, 2.2, 8.7, C.gold),
	})
	for _, x in { -4.2, 4.2 } do
		add({
			box(3, 2.4, 0.3, x, 3.2, 8.9, C.white),
			neon(box(2.5, 1.9, 0.4, x, 3.2, 8.9, C.goldLight)),
			box(0.2, 1.9, 0.5, x, 3.2, 8.9, C.dark),
		})
	end
	for _, side in { -1, 1 } do
		for z = 11, 16, 5 do
			add({ neon(box(0.4, 1.9, 2.5, side * 6.55, 3.2, z, C.goldLight)) })
		end
		for z = 9, 18, 3 do
			add({ box(0.35, 1.6, 0.35, side * 6.9, 7.1, z, C.white) })
		end
		add({ box(0.45, 0.35, 10, side * 6.9, 8, 13.5, C.woodDark) })
	end
	for x = -6, 6, 2 do
		add({ box(1, 0.35, 1.2, x, 6, 8.2, if x % 4 == 0 then C.pink else C.white) })
	end
	add({
		box(0.6, 2.2, 0.6, 0, 7.4, 12, C.woodDark),
		cyl("Z", 2.6, 0.4, 0, 8.8, 12, C.woodDark),
		cyl("Z", 1.6, 0.5, 0, 8.8, 12, C.gold),
		box(3.4, 0.3, 0.3, 0, 8.8, 12, C.wood),
		box(0.3, 3.4, 0.3, 0, 8.8, 12, C.wood),
	})

	-- Deux voiles à bandes, dans l'axe du bateau.
	local function sail(mast: number, bottom: number, top: number, reach: number, colors: { Color3 })
		local count = #colors
		local function point(share: number, far: boolean): Vector2
			local y = bottom + (top - bottom) * share
			return Vector2.new(if far then mast + reach * (1 - share) else mast, y)
		end
		for index, color in colors do
			local low, high = (index - 1) / count, index / count
			local cloth = join(
				triangle(point(low, false), point(low, true), point(high, false), 0.3, 0, color),
				triangle(point(low, true), point(high, true), point(high, false), 0.3, 0, color)
			)
			for _, piece in skinned(Enum.Material.Fabric, cloth) do
				piece.cframe = CFrame.Angles(0, -math.pi / 2, 0) * piece.cframe
				table.insert(pieces, piece)
			end
		end
	end
	sail(-0.5, 5, 24, 8.6, { C.white, C.pink, C.white, C.blue, C.white })
	sail(-2, 5, 20, -11, { C.white, C.purple, C.white, C.pink })
	add({
		box(1, 27, 1, 0, 13.5, -1.2, C.woodDark),
		box(0.6, 0.6, 10, 0, 4.4, 4, C.woodDark),
		box(2.6, 0.8, 2.6, 0, 0.8, -1.2, C.woodDark),
		box(0.2, 1.6, 3.6, 0, 26, 0.8, C.pink),
	}, star(1.1, 1, 0, 27.8, -1.2, C.goldLight))

	-- Guirlande d'étoiles, du mât à la cabine.
	for index = 1, 5 do
		local share = index / 6
		local y = 24 - 16 * share - math.sin(share * math.pi) * 2.4
		local z = -1.2 + 18 * share
		local tint = ({ C.gold, C.pink, C.blue })[index % 3 + 1]
		local lantern = star(0.75, 0.5, 0, 0, 0, tint)
		for _, piece in lantern do
			piece.cframe = CFrame.new(0, y, z) * CFrame.Angles(0, math.pi / 2, 0) * piece.cframe
			piece.material = Enum.Material.Neon
			table.insert(pieces, piece)
		end
	end
	return pieces
end

function Toy.emblem(): { Piece }
	local pieces: { Piece } = {}
	local outer, inner, gap = 2.7, 2.05, 1
	local center = Vector2.new(0, 3)
	local opening = math.rad(162) -- vers la droite et un peu vers le haut, vu de face
	local hole = center + Vector2.new(math.cos(opening), math.sin(opening)) * gap
	local outerHorn = math.acos((outer * outer + gap * gap - inner * inner) / (2 * outer * gap))
	local innerHorn = math.acos((outer * outer - gap * gap - inner * inner) / (2 * inner * gap))
	local sky, lilac, rose = rgb(132, 200, 255), rgb(176, 174, 252), rgb(240, 180, 232)
	local count = 12
	local function rim(from: Vector2, radius: number, horn: number, share: number): Vector2
		local angle = opening + horn + (2 * math.pi - 2 * horn) * share
		return from + Vector2.new(math.cos(angle), math.sin(angle)) * radius
	end
	for index = 0, count - 1 do
		local from, to = index / count, (index + 1) / count
		local a, b = rim(center, outer, outerHorn, from), rim(center, outer, outerHorn, to)
		local c, d = rim(hole, inner, innerHorn, from), rim(hole, inner, innerHorn, to)
		-- Bleu ciel en haut, lilas, puis rose en bas.
		local low = math.clamp((5.7 - (a.Y + b.Y) / 2) / 5.4, 0, 1)
		local color = if low < 0.5 then sky:Lerp(lilac, low * 2) else lilac:Lerp(rose, low * 2 - 1)
		pieces = join(pieces, triangle(a, b, c, 1, 0, color), triangle(b, d, c, 1, 0, color))
	end
	local heart = hole + Vector2.new(0.1, 0.05)
	return join(
		pieces,
		star(1.5, 0.7, heart.X, heart.Y, 0, C.gold, 10),
		star(0.95, 1, heart.X, heart.Y, 0, C.goldLight, 10),
		star(0.45, 0.4, -2.5, 5.3, 0, C.goldLight, 12, 4, 0.4),
		star(0.3, 0.4, 2.7, 5.4, 0, C.white, 0, 4, 0.4),
		{
			ball(2.3, 1.7, 1.7, 1.5, 0.75, -0.2, rgb(226, 240, 255)),
			ball(2.6, 2.1, 2.1, -0.1, 0.8, -0.3, C.white),
			ball(1.9, 1.4, 1.5, -1.7, 0.6, -0.2, rgb(255, 232, 246)),
		}
	)
end

-- Une constellation par emplacement de boutique, dans l'ordre des parcelles.
-- stars : positions de -1 à 1 ; links : traits entre deux étoiles ; main : la plus brillante.
type Constellation = { name: string, main: number, stars: { { number } }, links: { { number } } }
local constellations: { Constellation } = {
	{
		name = "Big Dipper",
		main = 1,
		stars = {
			{ -0.85, 0.3 },
			{ -0.5, 0.45 },
			{ -0.15, 0.25 },
			{ 0.15, 0.05 },
			{ 0.2, -0.45 },
			{ 0.72, -0.45 },
			{ 0.78, 0.05 },
		},
		links = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 4 } },
	},
	{
		name = "Cassiopeia",
		main = 3,
		stars = { { -0.82, 0.35 }, { -0.42, -0.4 }, { 0, 0.2 }, { 0.42, -0.4 }, { 0.82, 0.35 } },
		links = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 } },
	},
	{
		name = "Orion",
		main = 1,
		stars = {
			{ -0.5, 0.65 },
			{ 0.45, 0.6 },
			{ -0.22, -0.04 },
			{ 0, 0.02 },
			{ 0.22, 0.08 },
			{ -0.45, -0.7 },
			{ 0.5, -0.65 },
		},
		links = { { 1, 2 }, { 1, 3 }, { 2, 5 }, { 3, 4 }, { 4, 5 }, { 3, 6 }, { 5, 7 } },
	},
	{
		name = "Swan",
		main = 1,
		stars = { { 0, 0.8 }, { 0, 0.25 }, { -0.72, 0.4 }, { 0.72, 0.1 }, { 0, -0.8 } },
		links = { { 1, 2 }, { 2, 3 }, { 2, 4 }, { 2, 5 } },
	},
	{
		name = "Lyre",
		main = 1,
		stars = { { 0.35, 0.75 }, { -0.1, 0.4 }, { 0.35, 0.15 }, { -0.4, -0.45 }, { 0.05, -0.7 } },
		links = { { 1, 2 }, { 1, 3 }, { 2, 3 }, { 2, 4 }, { 4, 5 }, { 5, 3 } },
	},
	{
		name = "Lion",
		main = 4,
		stars = {
			{ -0.85, -0.3 },
			{ -0.45, 0.2 },
			{ 0.25, 0.1 },
			{ 0.3, -0.4 },
			{ 0.3, 0.55 },
			{ 0.62, 0.72 },
			{ 0.82, 0.4 },
		},
		links = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 3, 5 }, { 5, 6 }, { 6, 7 } },
	},
	{
		name = "Scorpion",
		main = 3,
		stars = {
			{ 0.55, 0.72 },
			{ 0.82, 0.3 },
			{ 0.38, 0.28 },
			{ 0.12, -0.12 },
			{ 0, -0.55 },
			{ -0.4, -0.75 },
			{ -0.75, -0.42 },
			{ -0.55, -0.1 },
		},
		links = { { 1, 3 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 8 } },
	},
	{
		name = "Dolphin",
		main = 2,
		stars = { { 0.05, 0.6 }, { 0.6, 0.45 }, { 0.4, -0.02 }, { -0.12, 0.1 }, { -0.6, -0.65 } },
		links = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 4, 5 } },
	},
}
Toy.Constellations = constellations

-- Médaillon d'une boutique : ciel de nuit doux, constellation en relief des deux côtés. Diamètre 7.
function Toy.constellation(index: number, color: Color3): { Piece }
	local sign = constellations[index]
	local pieces: { Piece } = {
		cyl("Z", 7, 0.7, 0, 3.5, 0, color),
		cyl("Z", 6.2, 0.9, 0, 3.5, 0, rgb(108, 128, 196)),
	}
	local function spot(number: number): Vector2
		-- Miroir : la face est vers -Z, donc la droite du lecteur est vers -X.
		return Vector2.new(-sign.stars[number][1], sign.stars[number][2]) * 2.55 + Vector2.new(0, 3.5)
	end
	for _, link in sign.links do
		local from, to = spot(link[1]), spot(link[2])
		local line, middle = to - from, (from + to) / 2
		table.insert(
			pieces,
			box(
				line.Magnitude,
				0.16,
				1.05,
				middle.X,
				middle.Y,
				0,
				C.blueLight,
				0,
				0,
				math.deg(math.atan2(line.Y, line.X))
			)
		)
	end
	for number in sign.stars do
		local point = spot(number)
		if number == sign.main then
			pieces = join(pieces, star(0.95, 1.35, point.X, point.Y, 0, C.gold, 8))
		else
			table.insert(pieces, box(0.46, 0.46, 1.25, point.X, point.Y, 0, C.goldLight))
			table.insert(pieces, box(0.46, 0.46, 1.25, point.X, point.Y, 0, C.goldLight, 0, 0, 45))
		end
	end
	return pieces
end

-- Caisse d'environ 4 studs, à bords épais. La première pièce sert de corps.
function Toy.crate(): { Piece }
	local pieces = { box(3.7, 3.7, 3.7, 0, 2, 0, C.woodLight) }
	local e = 1.72
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			table.insert(pieces, box(0.75, 4.1, 0.75, a * e, 2.05, b * e, C.woodDark))
			table.insert(pieces, box(2.8, 0.75, 0.75, 0, 2.05 + a * e, b * e, C.wood))
			table.insert(pieces, box(0.75, 0.75, 2.8, b * e, 2.05 + a * e, 0, C.wood))
		end
	end
	for _, side in { -1, 1 } do
		table.insert(pieces, box(3.9, 0.55, 0.2, 0, 2.05, side * 1.88, C.wood, 0, 0, 45))
		table.insert(pieces, box(0.2, 0.55, 3.9, side * 1.88, 2.05, 0, C.wood, 45))
		table.insert(pieces, cyl("Z", 1.5, 0.3, 0, 2.05, side * 1.95, C.gold))
		table.insert(pieces, cyl("X", 1.5, 0.3, side * 1.95, 2.05, 0, C.gold))
	end
	return pieces
end

-- Caisses de la zone, par sorte (clés de Config.CrateKinds). La première pièce sert de corps.
local crates: { [string]: () -> { Piece } } = {}

crates.crate = Toy.crate

function crates.box()
	local card, dark = rgb(222, 176, 120), rgb(184, 134, 84)
	return skinned(Enum.Material.Cardboard, {
		box(3.6, 2.5, 3, 0, 1.25, 0, card),
		box(3.7, 0.2, 0.9, 0, 2.5, 0, C.white),
		box(0.9, 1, 3.1, 0, 2.05, 0, C.white),
		box(3.5, 0.2, 1.5, 0, 2.75, -1.9, dark, 30),
		box(3.5, 0.2, 1.5, 0, 2.75, 1.9, dark, -30),
		box(1.2, 0.8, 0.1, -1, 0.9, -1.54, C.red),
	})
end

-- Grande caisse : cerclée de métal, une fois et demie plus haute.
function crates.big_crate()
	local pieces = { box(6, 5.8, 6, 0, 3, 0, C.wood) }
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			table.insert(pieces, box(1, 6.3, 1, a * 2.8, 3.15, b * 2.8, C.woodDark))
		end
		table.insert(pieces, box(6.3, 0.9, 6.3, 0, 3 + a * 2.1, 0, C.stoneDark))
		table.insert(pieces, box(4.6, 2, 0.3, 0, 3, a * 3.05, C.woodLight))
		table.insert(pieces, box(0.3, 2, 4.6, a * 3.05, 3, 0, C.woodLight))
		table.insert(pieces, cyl("Z", 1.6, 0.4, 0, 3, a * 3.15, C.gold))
		table.insert(pieces, cyl("X", 1.6, 0.4, a * 3.15, 3, 0, C.gold))
	end
	table.insert(pieces, box(4.8, 0.3, 4.8, 0, 6.1, 0, C.woodLight))
	return pieces
end

-- Coffre-fort : porte ronde et molette.
function crates.safe()
	local steel, dark = rgb(108, 124, 168), rgb(74, 84, 124)
	local pieces = {
		box(4, 4, 3.6, 0, 2.4, 0, steel),
		box(4.3, 0.5, 3.9, 0, 4.35, 0, dark),
		box(4.3, 0.5, 3.9, 0, 0.55, 0, dark),
		box(3.2, 3, 0.3, 0, 2.45, -1.85, C.metal),
		cyl("Z", 1.7, 0.4, -0.3, 2.5, -2, dark),
		cyl("Z", 1.2, 0.5, -0.3, 2.5, -2.05, C.gold),
		box(0.25, 1.5, 0.3, -0.3, 2.5, -2.25, C.goldLight, 0, 0, 30),
		box(1.5, 0.25, 0.3, -0.3, 2.5, -2.25, C.goldLight, 0, 0, 30),
		box(0.3, 1.1, 0.4, 1.15, 2.5, -2.1, C.ink),
		box(0.8, 0.5, 0.8, -1.5, 0.2, 0, C.ink),
		box(0.8, 0.5, 0.8, 1.5, 0.2, 0, C.ink),
	}
	pieces[4].material = Enum.Material.DiamondPlate
	return skinned(Enum.Material.Metal, pieces)
end

-- Coffre au trésor : couvercle bombé, ferrures et serrure dorées.
local CHEST_RED, CHEST_DARK = rgb(176, 62, 74), rgb(128, 38, 58)
Style.skin(Enum.Material.WoodPlanks, { CHEST_RED, CHEST_DARK })
function crates.chest()
	local red, dark = CHEST_RED, CHEST_DARK
	local pieces = {
		box(5.2, 2.4, 3.6, 0, 1.3, 0, red),
		cyl("X", 3.6, 5.2, 0, 2.6, 0, red),
		box(5.4, 0.45, 3.8, 0, 2.6, 0, C.gold),
		box(5.4, 0.5, 3.8, 0, 0.3, 0, dark),
		box(1.2, 1.4, 0.4, 0, 2.4, -1.9, C.goldLight),
		cyl("Z", 0.45, 0.5, 0, 2.55, -1.95, C.ink),
		box(0.2, 0.5, 0.5, 0, 2.2, -1.95, C.ink),
	}
	for _, x in { -2, 2 } do
		table.insert(pieces, box(0.6, 2.4, 3.75, x, 1.3, 0, C.gold))
		table.insert(pieces, cyl("X", 3.75, 0.6, x, 2.6, 0, C.gold))
	end
	return pieces
end

Toy.Crates = crates

function Toy.backpack(): { Piece }
	return join(
		rounded("Z", 1.7, 1.2, 0.6, 0.4, 0, 4.2, 0.2, C.orangeDark),
		rounded("Z", 3.5, 4, 1.8, 0.9, 0, 2, 0, C.orange),
		rounded("Z", 3.5, 1.7, 2.1, 0.7, 0, 3.15, 0, C.orangeDark),
		{
			box(0.5, 1.2, 0.3, 0, 2.4, -1.15, C.gold),
			box(0.8, 2.4, 1.2, -1.9, 1.5, 0, C.orangeDark),
			box(0.8, 2.4, 1.2, 1.9, 1.5, 0, C.orangeDark),
		},
		rounded("Z", 2.3, 1.4, 0.6, 0.4, 0, 1, -1.1, C.gold),
		{ box(1.3, 0.25, 0.2, 0, 1.2, -1.45, C.goldDark) }
	)
end

-- Gant de boxe : icône des dégâts.
function Toy.glove(): { Piece }
	return join(
		rounded("Z", 3.5, 3, 2, 0.8, 0.1, 3, 0, C.red),
		rounded("Z", 1.4, 2.2, 2.3, 0.45, -1.7, 2.5, -0.1, C.redDark),
		{
			box(2.7, 1.5, 1.8, 0.2, 1.2, 0, C.red),
			box(3, 1, 2.1, 0.2, 0.5, 0, C.white),
			box(3.1, 0.4, 2.2, 0.2, 1.1, 0, C.gold),
			box(1.5, 0.4, 0.2, 0.6, 3.9, -1.05, C.white),
		}
	)
end

function Toy.shopIcon(): { Piece }
	local pieces = {
		box(4, 2.4, 2.6, 0, 1.4, 0, C.wall),
		box(4.4, 0.4, 3, 0, 0.2, 0, C.stone),
		box(1.1, 1.8, 0.2, 0.9, 1.2, -1.35, C.pinkDark),
		box(1.5, 1.1, 0.2, -0.9, 1.5, -1.35, C.blueLight),
		box(4, 0.5, 2.4, 0, 2.9, 0.1, C.pinkDark),
	}
	for i = 1, 5 do
		local color = if i % 2 == 1 then C.pink else C.white
		local x = (i - 3) * 0.9
		table.insert(pieces, box(0.9, 0.25, 1.7, x, 2.7, -1.5, color, -35))
		table.insert(pieces, cyl("Z", 0.9, 0.25, x, 2.25, -2.15, color))
	end
	return join(pieces, star(1.1, 0.5, 0, 4.1, -0.4, C.gold))
end

-- Fontaine de récupération : un bassin de béton et trois vieux tuyaux. Largeur 13.
function Toy.fountain(): { Piece }
	local concrete, water = C.stone:Lerp(C.wall, 0.5), C.blueLight
	Style.skin(Enum.Material.Concrete, { concrete })
	local pieces = {
		cyl("Y", 11.4, 0.5, 0, 0.9, 0, water),
	}
	-- Margelle à huit côtés, avec une bande d'acier.
	for side = 0, 7 do
		local turn = CFrame.Angles(0, side * math.pi / 4, 0)
		for _, part in
			{ box(5.4, 1.7, 0.9, 0, 1.1, -6, concrete), box(5.6, 0.35, 1.2, 0, 2, -6, C.stoneDark) }
		do
			part.cframe = turn * part.cframe
			table.insert(pieces, part)
		end
	end
	-- Trois tuyaux coudés d'où l'eau retombe.
	for index, height in { 7.4, 5.6, 4.2 } do
		local turn = CFrame.Angles(0, math.rad(index * 120 - 60), 0)
		local color = ({ C.orange, C.teal, C.pink })[index]
		local pour = box(0.6, height - 0.9, 0.6, 0, (height + 0.7) / 2, -3.4, water)
		pour.transparency = 0.25
		for _, part in
			{
				box(1, height, 1, 0, height / 2 + 0.5, -0.9, color),
				box(1.4, 0.5, 1.4, 0, 1.4, -0.9, C.stoneDark),
				box(1.4, 0.5, 1.4, 0, height - 0.6, -0.9, C.stoneDark),
				box(1, 1, 2.9, 0, height + 0.5, -2.35, color),
				box(1.4, 1.4, 0.45, 0, height + 0.5, -2.3, C.stoneDark),
				pour,
				box(1.6, 0.1, 1.6, 0, 1.18, -3.4, C.white),
			}
		do
			part.cframe = turn * part.cframe
			table.insert(pieces, part)
		end
	end
	return pieces
end

-- Modèles des objets. Clés identiques à celles de Items.
local items: { [string]: () -> { Piece } } = {}

function items.old_tire()
	return {
		cyl("Z", 4, 1.5, 0, 2, 0, C.rubber),
		cyl("Z", 3.5, 1.7, 0, 2, 0, rgb(84, 76, 110)),
		cyl("Z", 2.3, 1.8, 0, 2, 0, C.metal),
		cyl("Z", 1.7, 1.9, 0, 2, 0, C.stoneDark),
		cyl("Z", 0.7, 2.05, 0, 2, 0, C.metal),
		ball(0.3, 0.3, 0.3, 0, 2.6, -0.95, C.white),
		ball(0.3, 0.3, 0.3, -0.55, 1.7, -0.95, C.white),
		ball(0.3, 0.3, 0.3, 0.55, 1.7, -0.95, C.white),
	}
end

function items.rusty_wrench()
	local steel, rust = rgb(206, 126, 84), rgb(166, 84, 56)
	return {
		box(0.9, 3, 0.55, 0, 2, 0, steel, 0, 0, -35),
		box(0.4, 2.4, 0.65, 0, 2, 0, rust, 0, 0, -35),
		cyl("Z", 1.9, 0.6, 1.05, 3.5, 0, steel),
		box(0.75, 1.2, 0.75, 1.4, 4, 0, C.ink, 0, 0, -35),
		cyl("Z", 1.6, 0.6, -1.05, 0.9, 0, steel),
		cyl("Z", 0.8, 0.75, -1.05, 0.9, 0, C.ink),
	}
end

function items.paint_can()
	return {
		cyl("Y", 2.8, 3, 0, 1.5, 0, C.metal),
		cyl("Y", 2.9, 1.5, 0, 1.5, 0, C.pink),
		cyl("Y", 3, 0.3, 0, 3, 0, C.stoneDark),
		cyl("Y", 2.5, 0.2, 0, 3.15, 0, C.pink),
		box(0.6, 1.5, 0.3, -0.5, 2.5, -1.38, C.pink),
		ball(0.6, 0.7, 0.3, -0.5, 1.7, -1.4, C.pink),
		box(0.5, 0.8, 0.3, 0.3, 2.8, -1.42, C.pink),
		ball(0.5, 0.6, 0.3, 0.3, 2.35, -1.42, C.pink),
		box(0.2, 1.2, 0.2, -1.35, 3.5, 0, C.stoneDark, 0, 0, -25),
		box(0.2, 1.2, 0.2, 1.35, 3.5, 0, C.stoneDark, 0, 0, 25),
		box(2.2, 0.2, 0.2, 0, 4, 0, C.stoneDark),
	}
end

function items.desk_lamp()
	return {
		cyl("Y", 2.6, 0.5, 0.5, 0.25, 0, C.tealDark),
		box(0.35, 2.3, 0.35, 0.95, 1.5, 0, C.metal, 0, 0, -20),
		ball(0.7, 0.7, 0.7, 1.35, 2.6, 0, C.tealDark),
		box(0.35, 2.4, 0.35, 0.5, 3.3, 0, C.metal, 0, 0, 50),
		ball(2.3, 2, 2.3, -0.7, 3.8, 0, C.teal, -30),
		neon(ball(1.5, 1.3, 1.5, -1.05, 3.25, 0, C.goldLight)),
	}
end

function items.toaster()
	return join(
		rounded("Z", 4, 2.8, 2.2, 0.9, 0, 1.7, 0, C.metal),
		rounded("Z", 3.5, 2.3, 2.4, 0.7, 0, 1.7, 0, C.red),
		{
			box(2.6, 0.2, 0.5, 0, 3.1, 0, C.ink),
			skinned(Enum.Material.Sand, { box(2, 1.3, 0.4, 0, 3.5, 0, C.woodLight) })[1],
			box(1.7, 1, 0.5, 0, 3.55, 0, rgb(255, 226, 160)),
			box(0.5, 0.35, 0.8, 2.1, 2.2, 0, C.ink),
			cyl("Z", 0.7, 0.3, 0.9, 1.2, -1.25, C.white),
			box(3.4, 0.4, 1.8, 0, 0.2, 0, C.ink),
		}
	)
end

function items.skateboard()
	local pieces = {
		box(3.4, 0.35, 1.5, 0, 1.9, 0, C.purple, 0, 0, 20),
		box(3.5, 0.15, 1.3, -0.06, 2.1, 0, C.ink, 0, 0, 20),
		box(1, 0.35, 1.5, 2, 2.8, 0, C.purple, 0, 0, 45),
		box(1, 0.35, 1.5, -2, 1.25, 0, C.purple, 0, 0, -5),
		box(0.5, 0.2, 1.52, 0.2, 2, 0, C.gold, 0, 0, 20),
	}
	for _, z in { -0.6, 0.6 } do
		table.insert(pieces, cyl("Z", 1, 0.5, -1.05, 0.9, z, C.goldLight))
		table.insert(pieces, cyl("Z", 1, 0.5, 1.35, 1.75, z, C.goldLight))
		table.insert(pieces, cyl("Z", 0.4, 0.6, -1.05, 0.9, z, C.orangeDark))
		table.insert(pieces, cyl("Z", 0.4, 0.6, 1.35, 1.75, z, C.orangeDark))
	end
	return pieces
end

function items.radio()
	return join(rounded("Z", 4.4, 2.6, 1.5, 0.5, 0, 1.4, 0, C.blue), {
		cyl("Z", 1.7, 0.3, -1.2, 1.3, -0.75, C.ink),
		cyl("Z", 1.1, 0.4, -1.2, 1.3, -0.78, C.metal),
		cyl("Z", 1.7, 0.3, 1.2, 1.3, -0.75, C.ink),
		cyl("Z", 1.1, 0.4, 1.2, 1.3, -0.78, C.metal),
		box(2.2, 0.45, 0.2, 0, 2.3, -0.78, C.goldLight),
		box(0.15, 0.45, 0.25, 0.3, 2.3, -0.8, C.red),
		box(0.3, 0.9, 0.5, -1.5, 3, 0, C.blueDark),
		box(0.3, 0.9, 0.5, 1.5, 3, 0, C.blueDark),
		box(3.3, 0.35, 0.5, 0, 3.45, 0, C.blueDark),
		box(0.12, 2, 0.12, 2.3, 3.5, 0.4, C.metal, 0, 0, -25),
		ball(0.35, 0.35, 0.35, 2.75, 4.45, 0.4, C.red),
	})
end

function items.power_drill()
	return {
		cyl("X", 1.5, 2.4, 0.4, 3, 0, C.gold),
		cyl("X", 1.6, 0.5, 0.9, 3, 0, C.ink),
		cyl("X", 1.1, 0.7, -1.1, 3, 0, C.ink),
		cyl("X", 0.7, 0.5, -1.6, 3, 0, C.stoneDark),
		cyl("X", 0.3, 1.3, -2.4, 3, 0, C.metal),
		box(1, 2.2, 1, 0.9, 1.6, 0, C.gold, 0, 0, 10),
		box(0.5, 0.6, 0.5, 0.2, 2, 0, C.red),
		box(2, 0.9, 1.4, 1, 0.45, 0, C.ink),
		box(1, 0.3, 1.5, 1, 0.5, 0, C.green),
	}
end

function items.electric_guitar()
	return {
		ball(2.5, 2.2, 0.7, 0, 1.1, 0, C.red),
		ball(2, 1.8, 0.7, 0, 2.3, 0, C.red),
		ball(0.8, 1.3, 0.6, -0.7, 2.9, 0, C.red, 15),
		ball(0.8, 1.1, 0.6, 0.7, 2.8, 0, C.red, -15),
		ball(1.4, 1.6, 0.6, 0.15, 1.5, -0.12, C.white),
		box(0.45, 3, 0.35, 0, 3.6, -0.3, C.woodDark),
		box(0.7, 0.9, 0.35, 0, 5.3, -0.3, C.woodLight),
		box(0.9, 0.25, 0.2, 0, 1.2, -0.5, C.ink),
		box(0.9, 0.25, 0.2, 0, 1.9, -0.5, C.ink),
		box(0.1, 4, 0.1, -0.1, 3.1, -0.52, C.metal),
		box(0.1, 4, 0.1, 0.1, 3.1, -0.52, C.metal),
		ball(0.3, 0.3, 0.3, -0.5, 5.5, -0.3, C.gold),
		ball(0.3, 0.3, 0.3, 0.5, 5.5, -0.3, C.gold),
		ball(0.3, 0.3, 0.3, -0.5, 5.1, -0.3, C.gold),
		ball(0.3, 0.3, 0.3, 0.5, 5.1, -0.3, C.gold),
	}
end

function items.film_camera()
	return join(rounded("Z", 3.8, 2.6, 1.6, 0.4, 0, 1.5, 0.2, rgb(74, 66, 102)), {
		box(3.9, 0.9, 1.7, 0, 1.5, 0.2, C.orange),
		cyl("Z", 2, 0.8, 0, 1.5, -0.8, C.ink),
		cyl("Z", 1.6, 0.9, 0, 1.5, -0.9, C.metal),
		cyl("Z", 1.2, 1, 0, 1.5, -0.9, C.blueDark),
		ball(0.45, 0.45, 0.2, -0.25, 1.8, -1.4, C.white),
		box(1.4, 0.7, 1.2, 0, 3.1, 0.2, C.ink),
		neon(box(1, 0.4, 0.2, 0, 3.1, -0.45, C.goldLight)),
		cyl("Y", 0.8, 0.4, 1.3, 3, 0.2, C.red),
		cyl("Y", 0.9, 0.3, -1.3, 2.95, 0.2, C.metal),
	})
end

function items.arcade_cabinet()
	return {
		box(2.9, 1.9, 2.4, 0, 0.95, 0.2, C.purple),
		box(2.9, 2.9, 1.5, 0, 3.2, 0.65, C.purple),
		box(0.25, 5, 2.5, -1.5, 2.5, 0.3, C.purpleDark),
		box(0.25, 5, 2.5, 1.5, 2.5, 0.3, C.purpleDark),
		box(2.8, 0.35, 1.4, 0, 2.1, -0.5, C.ink, -12),
		box(2.4, 1.7, 0.2, 0, 3.2, -0.15, C.ink, -8),
		neon(box(2.1, 1.4, 0.2, 0, 3.2, -0.22, C.teal, -8)),
		neon(box(0.45, 0.3, 0.2, -0.4, 3.4, -0.3, C.goldLight, -8)),
		neon(box(0.3, 0.3, 0.2, 0.5, 2.95, -0.25, C.pink, -8)),
		neon(box(2.8, 0.75, 0.3, 0, 4.6, -0.55, C.gold)),
		cyl("Y", 0.2, 0.6, -0.7, 2.5, -0.6, C.metal),
		ball(0.5, 0.5, 0.5, -0.7, 2.85, -0.6, C.red),
		ball(0.4, 0.3, 0.4, 0.3, 2.35, -0.6, C.gold),
		ball(0.4, 0.3, 0.4, 0.85, 2.4, -0.55, C.green),
		box(0.9, 0.7, 0.2, 0, 1, -1.05, C.ink),
	}
end

function items.jukebox()
	return {
		box(3.2, 3.2, 1.6, 0, 1.8, 0.2, C.orangeDark),
		cyl("Z", 3.2, 1.6, 0, 3.4, 0.2, C.orangeDark),
		neon(cyl("Z", 2.8, 1.7, 0, 3.4, 0.2, C.goldLight)),
		cyl("Z", 2.3, 1.8, 0, 3.4, 0.2, C.pinkDark),
		cyl("Z", 1.6, 1.9, 0, 3.4, 0.2, C.ink),
		cyl("Z", 0.6, 2, 0, 3.4, 0.2, C.gold),
		neon(box(0.35, 2.6, 1.75, -1.3, 1.9, 0.2, C.teal)),
		neon(box(0.35, 2.6, 1.75, 1.3, 1.9, 0.2, C.teal)),
		box(1.9, 0.5, 1.9, 0, 2.1, 0.2, C.white),
		box(1.9, 1.2, 1.75, 0, 1.1, 0.2, C.ink),
		box(0.25, 1.2, 1.9, -0.5, 1.1, 0.2, C.gold),
		box(0.25, 1.2, 1.9, 0, 1.1, 0.2, C.gold),
		box(0.25, 1.2, 1.9, 0.5, 1.1, 0.2, C.gold),
		box(3.5, 0.4, 2, 0, 0.2, 0.2, C.ink),
	}
end

function items.gold_engine()
	local pieces = {
		box(2.6, 1.6, 2, 0, 1.3, 0.1, C.gold),
		box(3, 0.4, 2.3, 0, 0.3, 0.1, C.goldDark),
		box(1, 1.7, 2, -1, 2.6, 0.1, C.goldLight, 0, 0, 28),
		box(1, 1.7, 2, 1, 2.6, 0.1, C.goldLight, 0, 0, -28),
		box(1.2, 0.4, 2.2, -1.45, 3.45, 0.1, C.red, 0, 0, 28),
		box(1.2, 0.4, 2.2, 1.45, 3.45, 0.1, C.red, 0, 0, -28),
		cyl("Y", 1.5, 0.6, 0, 3.5, 0.1, C.goldDark),
		cyl("Y", 1.1, 0.5, 0, 3.9, 0.1, C.metal),
		cyl("Z", 1.5, 0.5, 0, 1.3, -1.1, C.goldDark),
		cyl("Z", 1, 0.6, 0, 1.3, -1.15, C.goldLight),
		cyl("Z", 0.9, 0.5, -0.95, 0.9, -1.1, C.ink),
		cyl("Z", 0.9, 0.5, 0.95, 0.9, -1.1, C.ink),
	}
	return pieces
end

Toy.Items = items

-- Matière de la carrosserie de chaque objet, à la place de la tôle peinte.
local M = Enum.Material
local bodies: { [string]: Enum.Material } = {
	old_tire = M.Rubber,
	rusty_wrench = M.CorrodedMetal,
	skateboard = M.Wood,
	radio = M.Leather,
	power_drill = M.Plastic,
	electric_guitar = M.Wood,
	film_camera = M.Leather,
	arcade_cabinet = M.Wood,
	jukebox = M.Wood,
	gold_engine = M.Metal,
}
local PAINT = {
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
}
local RUSTY: { [Enum.Material]: Enum.Material } = {
	[M.Metal] = M.CorrodedMetal,
	[M.DiamondPlate] = M.CorrodedMetal,
	[M.Neon] = M.SmoothPlastic,
}

-- Fixe la matière de chaque pièce avant que l'état de l'objet change sa couleur.
local function texture(itemId: string, pieces: { Piece })
	local body = bodies[itemId]
	for _, piece in pieces do
		if not piece.material then
			local material = Style.materialOf(piece.color)
			local painted = material == M.SmoothPlastic and piece.color ~= C.white and piece.color ~= C.ink
			piece.material = if body and (painted or table.find(PAINT, piece.color)) then body else material
		end
	end
end

-- Aspect d'un objet selon son niveau d'affinage : terne et brun, normal, brillant, puis éclatant.
function Toy.item(itemId: string, level: number): { Piece }
	local pieces = items[itemId]()
	texture(itemId, pieces)
	for _, piece in pieces do
		if level == 0 then
			-- Sale : terni, et le métal est rouillé.
			piece.color = piece.color:Lerp(rgb(112, 84, 62), 0.5)
			piece.material = RUSTY[piece.material :: Enum.Material] or piece.material
		elseif level >= 2 then
			piece.reflectance = if level == 2 then 0.12 else 0.2
			if level >= 3 then
				piece.color = piece.color:Lerp(C.goldLight, 0.18)
			end
		end
	end
	return pieces
end

function Toy.coin(): { Piece }
	return join({
		cyl("Z", 4, 0.7, 0, 2, 0, C.goldDark),
		cyl("Z", 3.3, 0.8, 0, 2, 0, C.gold),
	}, star(1.25, 1.1, 0, 2, 0, C.goldLight))
end

function Toy.tablet(): { Piece }
	return join(rounded("Z", 4.6, 3.4, 0.4, 0.5, 0, 1.7, 0, C.ink), {
		box(3.8, 2.6, 0.2, 0, 1.7, -0.15, C.blue),
		neon(box(1.5, 0.45, 0.2, -0.9, 2.5, -0.22, C.goldLight)),
		box(1, 1, 0.2, -1.2, 1.3, -0.22, C.white),
		box(1, 1, 0.2, 0, 1.3, -0.22, C.pink),
		box(1, 1, 0.2, 1.2, 1.3, -0.22, C.green),
	})
end

-- Établi : l'objet se pose au centre du plateau, à 3,4 studs de haut.
function Toy.workbench(): { Piece }
	return join(
		rounded("Y", 11, 0.7, 5, 0.9, 0, 3, 0, C.woodLight),
		rounded("Y", 5.4, 0.15, 4, 1, 0, 3.4, 0, C.teal),
		{
			box(9.4, 0.6, 3.6, 0, 0.7, 0, C.woodDark),
			box(0.9, 2.8, 0.9, -4.5, 1.4, -1.6, C.woodDark),
			box(0.9, 2.8, 0.9, 4.5, 1.4, -1.6, C.woodDark),
			box(0.9, 2.8, 0.9, -4.5, 1.4, 1.6, C.woodDark),
			box(0.9, 2.8, 0.9, 4.5, 1.4, 1.6, C.woodDark),
			-- Seau et éponge
			cyl("Y", 1.7, 1.4, -4.2, 4, 0.6, C.blue),
			cyl("Y", 1.4, 0.1, -4.2, 4.7, 0.6, C.blueLight),
			box(1.1, 0.5, 0.8, -4, 3.6, -1.3, C.gold),
			-- Lampe d'atelier
			cyl("Y", 1.5, 0.3, 4.3, 3.5, 1.2, C.ink),
			cyl("Y", 0.3, 3.4, 4.3, 5.2, 1.2, C.ink),
			ball(1.7, 1.3, 1.7, 3.9, 7, 0.8, C.red),
			neon(ball(1, 0.8, 1, 3.7, 6.6, 0.6, C.goldLight)),
		}
	)
end

-- Outil tenu pendant chaque étape, pointé vers le bas.
local tools: { [string]: () -> { Piece } } = {}

function tools.wash()
	return join(rounded("Y", 1.5, 0.6, 1, 0.3, 0, 0.3, 0, C.gold), {
		box(1.4, 0.2, 0.9, 0, 0.7, 0, C.green),
	})
end

function tools.polish()
	return { ball(1.5, 0.7, 1.3, 0, 0.35, 0, C.pink), ball(0.9, 0.6, 0.8, 0.2, 0.8, 0, C.white) }
end

function tools.restore()
	return {
		box(0.8, 0.5, 0.35, 0, 0.25, 0, C.goldLight),
		box(0.85, 0.35, 0.4, 0, 0.65, 0, C.metal),
		box(0.35, 1.5, 0.3, 0, 1.5, 0, C.red),
	}
end

Toy.Tools = tools

-- Icônes de menu
function Toy.gavel(): { Piece }
	return {
		box(0.8, 3, 0.8, 0, 2, 0, C.woodLight),
		box(3.4, 1.7, 1.7, 0, 3.9, 0, C.wood),
		box(0.6, 2.1, 2.1, -1.5, 3.9, 0, C.gold),
		box(0.6, 2.1, 2.1, 1.5, 3.9, 0, C.gold),
		box(3.6, 0.6, 2.6, 0, 0.3, 0, C.woodDark),
		box(2.8, 0.35, 2, 0, 0.75, 0, C.gold),
	}
end

function Toy.book(): { Piece }
	return join({
		box(3.2, 4, 0.9, 0, 2, 0, C.purple),
		box(2.9, 3.7, 0.95, 0.2, 2, 0.02, C.white),
		box(3.2, 4, 0.25, 0, 2, -0.45, C.purple),
		box(0.5, 4.05, 1, -1.5, 2, 0, C.purpleDark),
		box(1.4, 0.3, 0.2, 0.2, 0.8, -0.6, C.goldLight),
	}, star(0.95, 0.3, 0.2, 2.4, -0.6, C.gold))
end

function Toy.gear(): { Piece }
	local pieces = { cyl("Z", 3, 0.8, 0, 2, 0, C.stone) }
	for index = 0, 3 do
		table.insert(pieces, box(4.2, 0.9, 0.8, 0, 2, 0, C.stone, 0, 0, index * 45))
	end
	table.insert(pieces, cyl("Z", 1.9, 0.9, 0, 2, 0, C.stoneDark))
	table.insert(pieces, cyl("Z", 1.2, 1, 0, 2, 0, C.ink))
	return pieces
end

-- Conteneur, icône des enchères. Largeur 11, hauteur 9, profondeur 13.
function Toy.container(shell: Color3): { Piece }
	local pieces = {
		box(11, 0.6, 13, 0, 0.3, 0, C.ink),
		box(11, 0.6, 13, 0, 8.9, 0, shell),
		box(11, 9, 0.5, 0, 4.5, 6.4, shell),
		box(0.5, 9, 13, -5.3, 4.5, 0, shell),
		box(0.5, 9, 13, 5.3, 4.5, 0, shell),
	}
	for _, side in { -1, 1 } do
		for index = -2, 2 do
			table.insert(pieces, box(0.3, 7.8, 1.1, side * 5.6, 4.5, index * 2.4, shell))
		end
		for _, z in { -6.3, 6.3 } do
			table.insert(pieces, box(0.9, 9.4, 0.9, side * 5.3, 4.7, z, C.ink))
		end
		-- Porte fermée, avec ses barres.
		table.insert(pieces, box(5.1, 8, 0.5, side * 2.6, 4.6, -6.6, shell))
		table.insert(pieces, cyl("Y", 0.35, 7.6, side * 1, 4.6, -7, C.metal))
		table.insert(pieces, cyl("Y", 0.35, 7.6, side * 3.6, 4.6, -7, C.metal))
	end
	return pieces
end

-- Décor
function Toy.tree(dark: Color3, light: Color3): { Piece }
	return {
		cyl("Y", 1.8, 6.4, 0, 3.2, 0, C.woodDark),
		ball(9, 9, 9, 0, 9, 0, dark),
		ball(6.4, 6.4, 6.4, 0.6, 13, -0.4, light),
	}
end

-- Sapin : trois pyramides empilées et tournées.
function Toy.pine(dark: Color3, light: Color3): { Piece }
	return join(
		{ cyl("Y", 1.7, 3.4, 0, 1.7, 0, C.woodDark) },
		pyramid(10, 7.6, 0, 2.8, 0, dark),
		pyramid(8.2, 6.6, 0, 6.8, 0, dark:Lerp(light, 0.5), 30),
		pyramid(6, 6, 0, 10.6, 0, light, 60)
	)
end

function Toy.bush(color: Color3): { Piece }
	return {
		ball(3.6, 3.6, 3.6, 0, 1, 0, color),
		box(2.4, 2, 2.4, 2, 0.8, 0.2, color, 20, 35, 15),
	}
end

function Toy.flower(color: Color3): { Piece }
	return skinned(Enum.Material.SmoothPlastic, {
		box(0.25, 1.5, 0.25, 0, 0.75, 0, C.greenDark),
		box(1.2, 0.35, 1.2, 0, 1.5, 0, color),
		box(1.2, 0.3, 1.2, 0, 1.5, 0, color, 0, 45),
		box(0.5, 0.35, 0.5, 0, 1.75, 0, C.goldLight),
	})
end

function Toy.rock(): { Piece }
	return skinned(Enum.Material.Rock, {
		box(3.2, 2.6, 3, 0, 0.9, 0, C.stone, 18, 30, 12),
		box(2, 1.7, 1.9, 1.9, 0.5, -0.8, C.stoneDark, 30, 10, 20),
	})
end

-- Plot de chantier.
function Toy.cone(): { Piece }
	return join(
		{ box(2, 0.3, 2, 0, 0.15, 0, C.orangeDark) },
		pyramid(1.5, 3, 0, 0.3, 0, C.orange),
		{ box(0.98, 0.5, 0.98, 0, 1.5, 0, C.white) }
	)
end

function Toy.lamp(color: Color3): { Piece }
	return join({
		box(2, 1, 2, 0, 0.5, 0, C.stone),
		box(1.5, 0.4, 1.5, 0, 1.2, 0, C.stoneDark),
		box(0.6, 10.4, 0.6, 0, 6.2, 0, C.dark),
		box(0.9, 0.5, 0.9, 0, 7.6, 0, color),
		box(0.5, 0.5, 3.4, 0, 11.3, -1.5, C.dark),
		box(0.35, 0.35, 2.6, 0, 10.3, -1, C.dark, 42),
		box(0.3, 0.9, 0.3, 0, 10.9, -3, C.dark),
	}, pyramid(3, 1.4, 0, 9.2, -3, color), { neon(box(1.5, 0.5, 1.5, 0, 9, -3, C.goldLight)) })
end

-- Portique de chantier, sans texte : deux pieds en treillis et une poutre. half : demi-largeur.
function Toy.gantry(half: number, height: number, color: Color3): { Piece }
	local pieces: { Piece } = {}
	local function bar(x1: number, y1: number, x2: number, y2: number, z: number, thick: number, tint: Color3)
		local dx, dy = x2 - x1, y2 - y1
		table.insert(
			pieces,
			box(
				math.sqrt(dx * dx + dy * dy),
				thick,
				thick,
				(x1 + x2) / 2,
				(y1 + y2) / 2,
				z,
				tint,
				0,
				0,
				math.deg(math.atan2(dy, dx))
			)
		)
	end
	for _, side in { -1, 1 } do
		local x = side * half
		table.insert(pieces, box(5, 1.6, 4, x, 0.8, 0, C.stone))
		table.insert(pieces, box(5.2, 0.5, 4.2, x, 1.3, 0, C.gold))
		for _, leg in { -1.4, 1.4 } do
			table.insert(pieces, box(0.8, height, 0.9, x + leg, height / 2 + 1, 0, color))
		end
		local steps = 4
		for index = 0, steps - 1 do
			local low, high = 1.8 + index * (height - 2) / steps, 1.8 + (index + 1) * (height - 2) / steps
			local hand = if index % 2 == 0 then 1 else -1
			bar(x - hand * 1.4, low, x + hand * 1.4, high, 0, 0.5, C.stoneDark)
		end
	end
	local top = height + 1.2
	table.insert(pieces, box(half * 2 + 4, 0.9, 1, 0, top, 0, color))
	table.insert(pieces, box(half * 2 + 4, 0.9, 1, 0, top - 3.4, 0, color))
	local count = 10
	for index = 0, count - 1 do
		local x, width = (index / count - 0.5) * 2 * half, 2 * half / count
		local up = index % 2 == 0
		bar(x, top - (if up then 3.2 else 0), x + width, top - (if up then 0 else 3.2), 0, 0.5, C.stoneDark)
	end
	return pieces
end

-- Étoile suspendue à un fil. y = 0 est le centre de l'étoile.
function Toy.starLantern(cord: number, color: Color3): { Piece }
	local pieces = star(1.6, 0.8, 0, 0, 0, color)
	table.insert(pieces, box(0.15, cord, 0.15, 0, cord / 2 + 1, 0, C.dark))
	return pieces
end

-- Lierre plaqué sur un mur (face vers -Z). Le haut est à y = 0, des guirlandes de feuilles retombent.
function Toy.ivy(width: number, height: number, seed: number): { Piece }
	local pieces = { box(width, 1.3, 1.1, 0, -0.2, 0, C.leaf) }
	local tints = { C.leaf, C.leafLight, C.grassSide }
	local count = math.max(3, math.floor(width / 2.6))
	for index = 1, count do
		local drop = height * (0.3 + 0.7 * math.abs(math.sin(seed + index * 2.3)))
		local x = (index - (count + 1) / 2) * width / count
		local y, leaf, side = -0.4, 2.5, 1
		while -y < drop do
			table.insert(
				pieces,
				box(
					leaf,
					leaf,
					0.7,
					x + side * 0.35,
					y,
					0,
					tints[(index + seed + side) % 3 + 1],
					0,
					0,
					45 + side * 12
				)
			)
			y -= leaf * 0.95
			leaf = math.max(1.1, leaf * 0.86)
			side = -side
		end
	end
	return pieces
end

-- Rayonnage d'entrepôt garni de cartons. Largeur 14, face vers -Z.
function Toy.rack(color: Color3): { Piece }
	local pieces: { Piece } = {}
	for _, x in { -6.8, 6.8 } do
		for _, z in { -1.6, 1.6 } do
			table.insert(pieces, box(0.6, 13, 0.6, x, 6.5, z, color))
		end
		table.insert(pieces, box(0.3, 0.4, 5, x, 7, 0, C.stoneDark, 50))
	end
	local cartons = { C.woodLight, C.wood, C.blueLight, C.wall, C.pink }
	for shelf = 0, 2 do
		local y = 1 + shelf * 5
		table.insert(pieces, box(14, 0.5, 4, 0, y, 0, C.woodLight))
		table.insert(pieces, box(14, 0.8, 0.4, 0, y, -2, color))
		for slot = 0, 2 do
			if (shelf + slot) % 4 ~= 3 then
				local size = 2.2 + ((shelf * 3 + slot * 2) % 4) * 0.4
				table.insert(
					pieces,
					box(
						size + 0.6,
						size,
						2.8,
						(slot - 1) * 4.3,
						y + 0.25 + size / 2,
						0,
						cartons[(shelf * 2 + slot) % 5 + 1],
						0,
						(slot - 1) * 7
					)
				)
			end
		end
	end
	return pieces
end

function Toy.barrel(color: Color3, dark: Color3): { Piece }
	return {
		cyl("Y", 3, 4, 0, 2, 0, color),
		cyl("Y", 3.3, 0.5, 0, 1.3, 0, dark),
		cyl("Y", 3.3, 0.5, 0, 3.6, 0, dark),
	}
end

-- Servante d'atelier à tiroirs, face vers -Z.
function Toy.toolChest(color: Color3, dark: Color3): { Piece }
	local pieces = {
		box(5, 4.2, 3, 0, 2.6, 0, color),
		box(5.3, 0.4, 3.3, 0, 4.8, 0, C.dark),
		box(4.4, 0.5, 2.6, 0, 0.4, 0, C.dark),
		box(2, 1, 1.4, -1, 5.4, 0, dark),
		box(1.2, 0.3, 0.3, -1, 6.1, 0, C.metal),
	}
	for row = 0, 2 do
		table.insert(pieces, box(4.4, 1, 0.3, 0, 1.5 + row * 1.25, -1.5, dark))
		table.insert(pieces, box(2, 0.25, 0.4, 0, 1.7 + row * 1.25, -1.6, C.metal))
	end
	return pieces
end

-- Palettes empilées et un carton dessus.
function Toy.pallets(): { Piece }
	local pieces = {
		box(3, 2.4, 2.6, -0.5, 4, 0.3, C.woodLight, 0, 14),
		box(3.05, 2.45, 0.6, -0.5, 4, 0.3, C.wall, 0, 14),
	}
	for level = 0, 2 do
		local y, turn = 0.45 + level * 0.95, level * 5 - 4
		for _, z in { -2, 0, 2 } do
			table.insert(pieces, box(6, 0.5, 0.7, 0, y - 0.15, z, C.woodDark, 0, turn))
		end
		for _, x in { -2.4, -0.8, 0.8, 2.4 } do
			table.insert(pieces, box(1.2, 0.25, 5, x, y + 0.2, 0, C.wood, 0, turn))
		end
	end
	return pieces
end

function Toy.tireStack(): { Piece }
	local pieces: { Piece } = {}
	for i, x in { 0, 0.3, -0.2 } do
		local y = (i - 1) * 1.3 + 0.65
		table.insert(pieces, cyl("Y", 4.2 - i * 0.1, 1.15, x, y, 0, if i == 2 then C.dark else C.rubber))
	end
	table.insert(pieces, cyl("Y", 2, 0.2, -0.2, 3.85, 0, C.ink))
	return pieces
end

function Toy.car(color: Color3, dark: Color3): { Piece }
	local pieces = join(
		rounded("Y", 7, 2.4, 14, 1.4, 0, 2.5, 0, color),
		rounded("Y", 6.2, 2.4, 7, 1.2, 0, 4.7, 0.8, C.blueLight),
		rounded("Y", 6.5, 0.6, 7.2, 1.2, 0, 6, 0.8, color),
		{
			box(7.2, 0.6, 12, 0, 1.6, 0, dark),
			box(2.4, 0.15, 14.1, 0, 3.72, 0, C.white),
			box(0.7, 2.4, 0.7, -2.8, 4.7, 0.8, color),
			box(0.7, 2.4, 0.7, 2.8, 4.7, 0.8, color),
			box(3, 0.9, 0.3, 0, 2.2, -7.05, C.ink),
			neon(cyl("Z", 1.3, 0.4, -2.4, 2.8, -6.9, C.goldLight)),
			neon(cyl("Z", 1.3, 0.4, 2.4, 2.8, -6.9, C.goldLight)),
			box(6.6, 0.7, 0.8, 0, 1.3, -7.1, C.metal),
			box(6.6, 0.7, 0.8, 0, 1.3, 7.1, C.metal),
		}
	)
	for _, x in { -3.3, 3.3 } do
		for _, z in { -4.3, 4.3 } do
			table.insert(pieces, cyl("X", 3, 1.2, x, 1.5, z, C.rubber))
			table.insert(pieces, cyl("X", 1.6, 1.4, x, 1.5, z, C.metal))
		end
	end
	return pieces
end

-- Pets : corps en blocs, grosse tête, face vers -Z. main : pelage ; light : museau ; dark : pattes.
local function critter(main: Color3, light: Color3, dark: Color3): { Piece }
	local pieces = join(rounded("Z", 2.2, 1.8, 1.5, 0.3, 0, 2.2, -0.7, main), {
		box(1.5, 1.1, 1.8, 0, 0.95, 0.5, main),
		box(1, 0.6, 0.3, 0, 1.75, -1.55, light),
		box(0.3, 0.2, 0.2, 0, 1.98, -1.68, C.ink),
	})
	for _, side in { -1, 1 } do
		table.insert(pieces, box(0.3, 0.46, 0.14, side * 0.62, 2.35, -1.45, C.ink))
		table.insert(pieces, box(0.13, 0.16, 0.1, side * 0.56, 2.45, -1.52, C.white))
		table.insert(pieces, box(0.5, 0.5, 0.5, side * 0.48, 0.25, -0.1, dark))
		table.insert(pieces, box(0.5, 0.5, 0.5, side * 0.48, 0.25, 1.1, dark))
	end
	return pieces
end

-- Oreilles pointues, avec l'intérieur d'une autre couleur.
local function ears(height: number, outer: Color3, inner: Color3): { Piece }
	local pieces: { Piece } = {}
	for _, side in { -1, 1 } do
		local function ear(grow: number, z: number, color: Color3)
			local base = Vector2.new(side * 0.68, 2.95)
			for _, piece in
				triangle(
					base + Vector2.new(-0.42 * grow, 0),
					base + Vector2.new(0.42 * grow, 0),
					base + Vector2.new(side * 0.12, height * grow),
					0.4,
					z,
					color
				)
			do
				table.insert(pieces, piece)
			end
		end
		ear(1, -0.6, outer)
		ear(0.6, -0.68, inner)
	end
	return pieces
end

local pets: { [string]: () -> { Piece } } = {
	cat = function()
		return join(critter(C.orange, C.wall, C.wall), ears(0.85, C.orange, C.pink), {
			box(0.24, 0.5, 0.2, 0, 2.95, -1.42, C.orangeDark),
			box(0.2, 0.36, 0.2, -0.36, 3, -1.42, C.orangeDark),
			box(0.2, 0.36, 0.2, 0.36, 3, -1.42, C.orangeDark),
			box(1.6, 0.16, 0.3, 0, 1.5, 0.5, C.orangeDark),
			box(1.6, 0.16, 0.3, 0, 1.5, 1.1, C.orangeDark),
			box(0.34, 0.34, 1, 0, 1.35, 1.8, C.orange, -25),
			box(0.34, 1.1, 0.34, 0, 2, 2.2, C.orange),
			box(0.36, 0.36, 0.36, 0, 2.65, 2.2, C.orangeDark),
		})
	end,
	puppy = function()
		return join(critter(C.woodLight, C.white, C.white), {
			box(0.4, 1.3, 0.9, -1.25, 2.35, -0.65, C.woodDark, 0, 0, -10),
			box(0.4, 1.3, 0.9, 1.25, 2.35, -0.65, C.woodDark, 0, 0, 10),
			box(0.75, 0.85, 0.1, 0.62, 2.4, -1.42, C.wood),
			box(0.36, 0.36, 0.12, 0.05, 1.42, -1.62, C.pink),
			box(1.62, 0.26, 1.2, 0, 1.38, -0.1, C.red),
			box(0.36, 0.36, 0.12, 0, 1.1, -0.72, C.gold),
			box(0.36, 1, 0.36, 0, 1.75, 1.5, C.woodLight, 30),
		})
	end,
	raccoon = function()
		local pieces = critter(C.stone, C.white, C.rubber)
		for _, side in { -1, 1 } do
			table.insert(pieces, box(0.8, 0.66, 0.1, side * 0.66, 2.3, -1.42, C.rubber, 0, 0, side * -12))
			table.insert(pieces, box(0.66, 0.16, 0.12, side * 0.62, 2.76, -1.43, C.white, 0, 0, side * -12))
			table.insert(pieces, box(0.6, 0.56, 0.4, side * 0.72, 3.25, -0.6, C.rubber))
			table.insert(pieces, box(0.34, 0.3, 0.1, side * 0.72, 3.22, -0.82, C.white))
		end
		for index = 0, 3 do
			local color = if index % 2 == 0 then C.stone else C.rubber
			table.insert(pieces, box(0.8, 0.8, 0.46, 0, 1.15 + index * 0.24, 1.6 + index * 0.38, color, -30))
		end
		return pieces
	end,
	otter = function()
		local pieces = critter(C.woodDark, C.woodLight, C.woodDark)
		for _, side in { -1, 1 } do
			table.insert(pieces, box(0.34, 0.4, 0.4, side * 1.05, 2.95, -0.6, C.woodDark))
			table.insert(pieces, box(0.5, 0.24, 0.1, side * 0.75, 1.8, -1.5, C.woodLight))
		end
		-- Mousse sur la tête, bulles et éponge.
		return join(pieces, {
			box(0.9, 0.3, 1.5, 0, 0.6, 1.9, C.woodDark, 8),
			ball(0.9, 0.9, 0.9, 0, 3.25, -0.7, C.white),
			ball(0.64, 0.64, 0.64, -0.52, 3.15, -0.8, C.white),
			ball(0.64, 0.64, 0.64, 0.5, 3.15, -0.6, C.blueLight),
			ball(0.44, 0.44, 0.44, 0.15, 3.75, -0.7, C.blueLight),
			box(1.7, 0.5, 0.9, 0, 1.72, 0.7, C.gold),
			box(1.7, 0.16, 0.9, 0, 2.02, 0.7, C.green),
		})
	end,
	fox = function()
		return join(critter(C.gold, C.white, C.goldDark), ears(1.15, C.gold, C.goldDark), {
			box(0.6, 0.5, 0.12, -0.78, 1.72, -1.42, C.white),
			box(0.6, 0.5, 0.12, 0.78, 1.72, -1.42, C.white),
			box(1, 0.8, 0.3, 0, 1.1, -0.45, C.white),
			box(0.7, 0.7, 0.8, 0, 1.2, 1.7, C.gold, -35),
			box(1.05, 1.05, 1.1, 0, 1.75, 2.3, C.gold, -35),
			box(0.8, 0.8, 0.6, 0, 2.35, 2.95, C.white, -35),
		}, star(0.42, 0.14, 0, 2.95, -1.45, C.white, 0, 4, 0.4))
	end,
	dragon = function()
		local pieces = critter(C.purple, C.blueLight, C.purpleDark)
		for _, side in { -1, 1 } do
			table.insert(pieces, box(0.3, 0.8, 0.3, side * 0.62, 3.4, -0.4, C.goldLight, 20, 0, side * -14))
			-- Ailes dressées, en deux pans.
			for _, piece in
				join(
					triangle(
						Vector2.new(side * 0.7, 1.3),
						Vector2.new(side * 1.5, 3.3),
						Vector2.new(side * 2.5, 1.9),
						0.16,
						0.7,
						C.blueLight
					),
					triangle(
						Vector2.new(side * 1.5, 3.3),
						Vector2.new(side * 3.1, 3.1),
						Vector2.new(side * 2.5, 1.9),
						0.16,
						0.7,
						C.blue
					)
				)
			do
				table.insert(pieces, piece)
			end
		end
		return join(pieces, {
			box(0.24, 0.5, 0.5, 0, 3.2, -0.5, C.pink, 45),
			box(0.24, 0.5, 0.5, 0, 1.6, 0.6, C.pink, 45),
			box(0.24, 0.5, 0.5, 0, 1.55, 1.15, C.pink, 45),
			box(1, 0.7, 0.2, 0, 0.95, -0.42, C.blueLight),
			box(0.6, 0.6, 1, 0, 1.05, 1.75, C.purple, -15),
			box(0.4, 0.4, 0.9, 0, 1.45, 2.45, C.purple, -35),
		}, star(0.55, 0.3, 0, 2.05, 2.9, C.goldLight, 0, 4, 0.45))
	end,
}
-- Pelage : tissu sur tout le corps, sauf ce qui brille.
for id, build in pets do
	pets[id] = function()
		return skinned(Enum.Material.Fabric, build())
	end
end
Toy.Pets = pets

-- Œuf à pets : coquille pastel à étoiles. Hauteur 7.
function Toy.egg(): { Piece }
	local pieces = { ball(5.4, 7, 5.4, 0, 3.5, 0, C.wall) }
	for index = 0, 7 do
		-- Grandes et petites étoiles, une par facette.
		local large = index % 2 == 0
		local color = ({ C.pink, C.blue, C.purple, C.green })[index % 4 + 1]
		local turn = CFrame.Angles(0, index * math.pi / 4, 0)
		for _, piece in
			star(if large then 1 else 0.7, 0.2, 0, if large then 3.7 else 3, -2.72, color, 0, 4, 0.45)
		do
			piece.cframe = turn * piece.cframe
			table.insert(pieces, piece)
		end
	end
	return pieces
end

-- Nid de garage : un gros pneu rempli de paille, sur une dalle. L'œuf se pose à y = 2.2.
function Toy.nest(): { Piece }
	local pieces = join(rounded("Y", 13, 0.9, 13, 2.5, 0, 0.45, 0, C.stoneDark), {
		cyl("Y", 9.4, 1.7, 0, 1.75, 0, C.rubber),
		cyl("Y", 7.4, 0.3, 0, 2.6, 0, C.sand),
	})
	for index = 0, 9 do
		local angle = index * math.pi / 5
		local x, z = math.cos(angle) * 3.3, math.sin(angle) * 3.3
		local straw = box(2.4, 0.35, 0.5, x, 2.85, z, C.goldLight, 0, 90 - index * 36, 14)
		straw.material = Enum.Material.Wood
		table.insert(pieces, straw)
	end
	return pieces
end

-- Crée les pièces ancrées dans parent. Sans collision par défaut : le décor ne doit jamais bloquer.
local SHINY: { [Enum.Material]: boolean } = {
	[Enum.Material.Metal] = true,
	[Enum.Material.DiamondPlate] = true,
	[Enum.Material.CorrodedMetal] = true,
}

function Toy.build(
	parent: Instance,
	pieces: { Piece },
	origin: CFrame,
	scale: number?,
	collide: boolean?,
	icon: boolean? -- icône d'interface : sans ciel à refléter, le métal y serait presque noir
): { Part }
	local factor = scale or 1
	local parts: { Part } = {}
	local cut: { Piece } = {}
	for _, piece in pieces do
		facet(piece, cut)
	end
	for _, piece in cut do
		local part = Instance.new("Part")
		part.Name = piece.kind
		part.Anchored = true
		part.Size = piece.size * factor
		part.CFrame = origin
			* CFrame.new(piece.cframe.Position * factor)
			* (piece.cframe - piece.cframe.Position)
		part.Color = piece.color
		local material = piece.material or Style.materialOf(piece.color)
		part.Material = if icon and SHINY[material] then Enum.Material.SmoothPlastic else material
		part.Transparency = piece.transparency or 0
		part.Reflectance = piece.reflectance or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = collide == true
		part.CanTouch = false
		if piece.kind == "Wedge" then
			part.Shape = Enum.PartType.Wedge
		elseif piece.kind == "Corner" then
			part.Shape = Enum.PartType.CornerWedge
		elseif piece.kind == "Ball" and piece.size.X == piece.size.Y and piece.size.X == piece.size.Z then
			part.Shape = Enum.PartType.Ball
		elseif piece.kind == "Ball" then
			-- Un maillage permet les boules aplaties, impossibles avec PartType.Ball.
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = parent
		table.insert(parts, part)
	end
	return parts
end

return Toy
