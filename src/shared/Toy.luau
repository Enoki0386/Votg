--!strict
-- Modèles 3D low-poly construits en blocs, sans aucun asset importé.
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

-- Emblème : trois boules dorées pendues à une barre.
function Toy.emblem(): { Piece }
	return {
		cyl("X", 0.5, 5.4, 0, 4.6, 0, C.goldDark),
		ball(0.9, 0.9, 0.9, -2.7, 4.6, 0, C.gold),
		ball(0.9, 0.9, 0.9, 2.7, 4.6, 0, C.gold),
		cyl("Y", 0.3, 1, -1.7, 4, 0, C.goldDark),
		cyl("Y", 0.3, 1, 1.7, 4, 0, C.goldDark),
		cyl("Y", 0.3, 2.4, 0, 3.4, 0, C.goldDark),
		ball(2.1, 2.1, 2.1, -1.7, 2.8, 0, C.gold),
		ball(2.1, 2.1, 2.1, 1.7, 2.8, 0, C.gold),
		ball(2.1, 2.1, 2.1, 0, 1.1, 0, C.gold),
		ball(0.5, 0.6, 0.3, -2, 3.3, -0.85, C.white, 30),
		ball(0.5, 0.6, 0.3, 1.4, 3.3, -0.85, C.white, 30),
		ball(0.5, 0.6, 0.3, -0.3, 1.6, -0.85, C.white, 30),
	}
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
	return {
		box(3.6, 2.5, 3, 0, 1.25, 0, card),
		box(3.7, 0.2, 0.9, 0, 2.5, 0, C.white),
		box(0.9, 1, 3.1, 0, 2.05, 0, C.white),
		box(3.5, 0.2, 1.5, 0, 2.75, -1.9, dark, 30),
		box(3.5, 0.2, 1.5, 0, 2.75, 1.9, dark, -30),
		box(1.2, 0.8, 0.1, -1, 0.9, -1.54, C.red),
	}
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
	return {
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
end

-- Coffre au trésor : couvercle bombé, ferrures et serrure dorées.
function crates.chest()
	local red, dark = rgb(176, 62, 74), rgb(128, 38, 58)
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
		rounded("Z", 3.4, 3.8, 1.8, 0.9, 0, 2, 0, C.orange),
		{
			cyl("Z", 1.5, 0.5, 0, 4, 0.2, C.orangeDark),
			ball(3.3, 2, 2.2, 0, 3.2, -0.1, C.orangeDark),
			box(0.5, 1.2, 0.3, 0, 2.4, -1.15, C.gold),
			box(1.0, 3, 1.2, -1.9, 1.7, 0, C.orangeDark),
			box(1.0, 3, 1.2, 1.9, 1.7, 0, C.orangeDark),
		},
		rounded("Z", 2.3, 1.5, 0.6, 0.4, 0, 1.2, -1.1, C.gold),
		{ box(1.3, 0.25, 0.2, 0, 1.5, -1.45, C.goldDark) }
	)
end

-- Gant de boxe : icône des dégâts.
function Toy.glove(): { Piece }
	return {
		ball(3.6, 3.4, 3, 0, 3, 0, C.red),
		ball(3, 2.6, 2.6, 0.2, 1.9, 0, C.red),
		ball(1.5, 2.2, 1.6, -1.6, 2.4, -0.9, C.redDark, 20),
		cyl("Y", 2.5, 1.3, 0.2, 0.5, 0, C.white),
		cyl("Y", 2.6, 0.4, 0.2, 0.9, 0, C.gold),
		ball(0.7, 0.5, 0.3, 0.7, 3.9, -1.2, C.white, -20),
	}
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
	for _, x in { -0.9, 0, 0.9 } do
		table.insert(pieces, ball(1, 1, 1, x, if x == 0 then 4.1 else 3.5, -0.4, C.gold))
	end
	return pieces
end

-- Fontaine ronde, icône de la place centrale.
function Toy.plazaIcon(): { Piece }
	return {
		cyl("Y", 4.6, 0.5, 0, 0.25, 0, C.stoneDark),
		cyl("Y", 4, 0.8, 0, 0.7, 0, C.stone),
		cyl("Y", 3.3, 0.2, 0, 1.1, 0, C.blueLight),
		cyl("Y", 0.8, 2, 0, 2, 0, C.stone),
		cyl("Y", 2.3, 0.4, 0, 2.9, 0, C.stone),
		cyl("Y", 1.8, 0.2, 0, 3.1, 0, C.blueLight),
		ball(1.3, 1.3, 1.3, 0, 3.9, 0, C.gold),
		ball(0.35, 0.45, 0.2, -0.25, 4.2, -0.55, C.white),
	}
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
			box(2, 1.3, 0.4, 0, 3.5, 0, C.woodLight),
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

-- Aspect d'un objet selon son niveau d'affinage : terne et brun, normal, brillant, puis éclatant.
function Toy.item(itemId: string, level: number): { Piece }
	local pieces = items[itemId]()
	for _, piece in pieces do
		if level == 0 then
			piece.color = piece.color:Lerp(rgb(112, 84, 62), 0.5)
			piece.material = nil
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
	return {
		cyl("Z", 4, 0.7, 0, 2, 0, C.goldDark),
		cyl("Z", 3.3, 0.8, 0, 2, 0, C.gold),
		cyl("Z", 2.5, 0.9, 0, 2, 0, C.goldLight),
		ball(0.9, 0.9, 0.5, 0, 1.45, -0.4, C.goldDark),
		ball(0.9, 0.9, 0.5, -0.55, 2.4, -0.4, C.goldDark),
		ball(0.9, 0.9, 0.5, 0.55, 2.4, -0.4, C.goldDark),
	}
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
		box(0.6, 3.8, 0.6, 0.6, 2, 0, C.woodLight, 0, 0, 40),
		cyl("X", 1.6, 2.6, -0.9, 3.5, 0, C.wood),
		cyl("X", 1.8, 0.4, -2, 3.5, 0, C.gold),
		cyl("X", 1.8, 0.4, 0.2, 3.5, 0, C.gold),
		cyl("Y", 3, 0.6, -0.9, 0.5, 0, C.woodDark),
		cyl("Y", 2.4, 0.3, -0.9, 0.9, 0, C.gold),
	}
end

function Toy.book(): { Piece }
	return {
		box(3.2, 4, 0.9, 0, 2, 0, C.purple),
		box(2.9, 3.7, 0.95, 0.2, 2, 0.02, C.white),
		box(3.2, 4, 0.25, 0, 2, -0.45, C.purple),
		box(0.5, 4.05, 1, -1.5, 2, 0, C.purpleDark),
		ball(1.3, 1.3, 0.4, 0.2, 2.3, -0.5, C.gold),
		box(1.4, 0.3, 0.2, 0.2, 1.1, -0.6, C.goldLight),
	}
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

-- Petits animaux de la rue et clients des boutiques. Même graine, même animal.
local FURS = {
	{ rgb(226, 158, 92), rgb(255, 236, 204) },
	{ rgb(250, 246, 240), rgb(255, 186, 200) },
	{ rgb(150, 152, 176), rgb(236, 238, 246) },
	{ rgb(255, 178, 92), rgb(255, 244, 222) },
	{ rgb(140, 96, 72), rgb(240, 212, 176) },
}

function Toy.pet(seed: number): { Piece }
	local fur = FURS[seed % #FURS + 1]
	local main, light = fur[1], fur[2]
	local pieces = {
		ball(2.3, 2.1, 2.9, 0, 1.6, 0.4, main),
		ball(1.5, 1.4, 1, 0, 1.5, -0.8, light),
		ball(2.7, 2.5, 2.4, 0, 3.3, -0.7, main),
		-- Visage très simple : deux yeux ronds et un museau.
		ball(0.36, 0.5, 0.2, -0.6, 3.45, -1.82, C.ink),
		ball(0.36, 0.5, 0.2, 0.6, 3.45, -1.82, C.ink),
		ball(0.9, 0.6, 0.5, 0, 2.9, -1.75, light),
		ball(0.34, 0.24, 0.2, 0, 3.08, -2, C.ink),
	}
	for _, x in { -0.65, 0.65 } do
		for _, z in { -0.5, 1.3 } do
			table.insert(pieces, cyl("Y", 0.75, 0.9, x, 0.45, z, light))
		end
	end
	local kind = seed % 3
	if kind == 0 then -- chien : oreilles tombantes
		for _, side in { -1, 1 } do
			table.insert(pieces, ball(0.7, 1.7, 1, side * 1.35, 3.4, -0.5, C.woodDark, side * 12))
		end
		table.insert(pieces, ball(0.5, 1.2, 0.5, 0, 2.6, 1.9, main))
	elseif kind == 1 then -- chat : oreilles pointues
		for _, side in { -1, 1 } do
			table.insert(pieces, box(0.85, 0.85, 0.35, side * 0.8, 4.4, -0.6, main, 0, 0, 45))
			table.insert(pieces, box(0.45, 0.45, 0.4, side * 0.8, 4.35, -0.66, C.pink, 0, 0, 45))
		end
		table.insert(pieces, ball(0.45, 2.2, 0.45, 0, 2.9, 1.9, main))
	else -- lapin : longues oreilles
		for _, side in { -1, 1 } do
			table.insert(pieces, ball(0.7, 2.4, 0.5, side * 0.6, 5.2, -0.4, main, side * -8))
			table.insert(pieces, ball(0.36, 1.7, 0.3, side * 0.6, 5.2, -0.56, C.pink, side * -8))
		end
		table.insert(pieces, ball(0.9, 0.9, 0.9, 0, 1.8, 1.9, light))
	end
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
	return {
		box(0.25, 1.5, 0.25, 0, 0.75, 0, C.greenDark),
		box(1.2, 0.35, 1.2, 0, 1.5, 0, color),
		box(1.2, 0.3, 1.2, 0, 1.5, 0, color, 0, 45),
		box(0.5, 0.35, 0.5, 0, 1.75, 0, C.goldLight),
	}
end

function Toy.rock(): { Piece }
	return {
		box(3.2, 2.6, 3, 0, 0.9, 0, C.stone, 18, 30, 12),
		box(2, 1.7, 1.9, 1.9, 0.5, -0.8, C.stoneDark, 30, 10, 20),
	}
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
	return {
		cyl("Y", 2, 0.8, 0, 0.4, 0, C.ink),
		cyl("Y", 0.7, 9, 0, 4.9, 0, C.ink),
		cyl("Y", 1.5, 0.5, 0, 9.3, 0, color),
		neon(ball(2.4, 2.4, 2.4, 0, 10.6, 0, C.goldLight)),
		cyl("Y", 1.9, 0.5, 0, 11.7, 0, color),
		ball(0.7, 0.9, 0.7, 0, 12.2, 0, color),
	}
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

function Toy.cloud(): { Piece }
	return {
		ball(34, 12, 20, 0, 0, 0, C.white),
		ball(18, 18, 18, 5, 5, 0, C.white),
	}
end

-- Crée les pièces ancrées dans parent. Sans collision par défaut : le décor ne doit jamais bloquer.
function Toy.build(
	parent: Instance,
	pieces: { Piece },
	origin: CFrame,
	scale: number?,
	collide: boolean?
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
		part.Material = piece.material or Enum.Material.SmoothPlastic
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
