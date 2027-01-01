--!strict
-- Modèles 3D « jouet » construits en blocs, sans aucun asset importé.
-- Servent au décor, aux objets exposés et aux icônes de l'interface. Le bas est à y = 0, la face vers -Z.
local Style = require(script.Parent.Style)

local C = Style.Color
local rgb = Color3.fromRGB

type Kind = "Box" | "Ball" | "Cylinder" | "Wedge"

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

-- Bloc aux coins arrondis, vu de face (axe Z) ou de dessus (axe Y).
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
	if axis == "Z" then
		pieces = {
			box(sx - 2 * r, sy, sz, x, y, z, color),
			box(sx, sy - 2 * r, sz, x, y, z, color),
		}
		for _, a in { -1, 1 } do
			for _, b in { -1, 1 } do
				table.insert(
					pieces,
					cyl("Z", 2 * r, sz, x + a * (sx / 2 - r), y + b * (sy / 2 - r), z, color)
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
					cyl("Y", 2 * r, sy, x + a * (sx / 2 - r), y, z + b * (sz / 2 - r), color)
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

-- Postes d'affinage, un par étape de Config.Refinements. Environ 6 studs de large.
local stations: { [string]: () -> { Piece } } = {}

function stations.wash()
	return join(
		rounded("Y", 6.4, 2.6, 3.8, 1, 0, 1.6, 0, C.blue),
		rounded("Y", 6.8, 0.6, 4.2, 1.1, 0, 3, 0, C.white),
		{
			box(5, 0.3, 2.6, 0, 3.25, 0, C.blueLight),
			cyl("Y", 0.5, 2.6, 0, 4.4, 1.5, C.metal),
			cyl("Z", 0.5, 1.6, 0, 5.6, 0.9, C.metal),
			cyl("Y", 0.6, 0.6, 0, 5.3, 0.2, C.metal),
			cyl("Y", 0.3, 1.8, 0, 4.2, 0.2, C.blueLight),
			ball(1.1, 1.1, 1.1, -1.6, 3.5, -0.3, C.white),
			ball(0.8, 0.8, 0.8, -0.9, 3.5, 0.5, C.white),
			ball(0.9, 0.9, 0.9, 1.5, 3.5, 0.3, C.white),
			ball(0.6, 0.6, 0.6, 2, 3.5, -0.5, C.white),
		}
	)
end

function stations.polish()
	return join(rounded("Y", 6.6, 0.7, 3.8, 0.8, 0, 3, 0, C.woodLight), {
		box(5.4, 2.6, 2.8, 0, 1.4, 0, C.purple),
		box(1.6, 1.4, 1.6, 0, 4, 0.2, C.purpleDark),
		cyl("X", 0.5, 4.6, 0, 4.5, 0.2, C.metal),
		cyl("X", 2.6, 0.8, -2, 4.7, 0.2, C.white),
		cyl("X", 1, 0.9, -2, 4.7, 0.2, C.gold),
		cyl("X", 2.6, 0.8, 2, 4.7, 0.2, C.pink),
		cyl("X", 1, 0.9, 2, 4.7, 0.2, C.gold),
	})
end

function stations.restore()
	return join(rounded("Y", 6.6, 0.7, 3.8, 0.8, 0, 3, 0, C.woodLight), {
		box(5.4, 2.6, 2.8, 0, 1.4, 0, C.orangeDark),
		cyl("Y", 1.2, 1.3, -2.2, 4, 0.5, C.gold),
		cyl("Y", 1.2, 1.3, -0.9, 4, 0.8, C.red),
		cyl("Y", 0.9, 0.2, -2.2, 4.7, 0.5, C.goldLight),
		box(0.4, 0.4, 2.2, 0.8, 3.6, -0.2, C.woodDark),
		box(1.5, 0.8, 0.7, 0.8, 3.8, 0.9, C.metal),
		cyl("Y", 1.4, 0.3, 2.3, 3.5, 0.5, C.ink),
		cyl("Y", 0.3, 1.6, 2.3, 4.2, 0.5, C.ink),
		neon(ball(1.2, 1, 1.2, 2.1, 5.2, 0.2, C.goldLight)),
	})
end

Toy.Stations = stations

local CUSTOMER_COLORS = {
	{ C.red, C.blueDark, C.gold },
	{ C.teal, C.purpleDark, C.pink },
	{ C.orange, C.tealDark, C.green },
	{ C.pink, C.ink, C.blue },
	{ C.green, C.woodDark, C.red },
	{ C.purple, C.stoneDark, C.orange },
}
local SKINS = { rgb(255, 214, 170), rgb(226, 168, 120), rgb(160, 104, 72), rgb(110, 72, 54) }

-- Client PNJ, façon figurine. Même graine, même client.
function Toy.customer(seed: number): { Piece }
	local colors = CUSTOMER_COLORS[seed % #CUSTOMER_COLORS + 1]
	local skin = SKINS[seed % #SKINS + 1]
	local pieces = {
		box(0.95, 1.8, 1, -0.55, 0.9, 0, colors[2]),
		box(0.95, 1.8, 1, 0.55, 0.9, 0, colors[2]),
		box(2.3, 2.1, 1.3, 0, 2.8, 0, colors[1]),
		box(0.7, 1.9, 0.9, -1.5, 2.8, 0, skin),
		box(0.7, 1.9, 0.9, 1.5, 2.8, 0, skin),
		ball(2.1, 2.1, 2.1, 0, 4.8, 0, skin),
		ball(0.35, 0.5, 0.2, -0.4, 4.95, -0.98, C.ink),
		ball(0.35, 0.5, 0.2, 0.4, 4.95, -0.98, C.ink),
		ball(0.6, 0.2, 0.2, 0, 4.4, -0.98, C.ink),
	}
	if seed % 3 == 0 then
		table.insert(pieces, cyl("Y", 2.9, 0.25, 0, 5.5, 0, colors[3]))
		table.insert(pieces, cyl("Y", 1.9, 1.1, 0, 6, 0, colors[3]))
	elseif seed % 3 == 1 then
		table.insert(pieces, ball(2.3, 1.5, 2.3, 0, 5.4, 0.2, colors[3]))
		table.insert(pieces, box(1.6, 0.2, 1.1, 0, 5.35, -1.2, colors[3]))
	else
		table.insert(pieces, ball(2.4, 1.7, 2.3, 0, 5.3, 0.3, C.woodDark))
		table.insert(pieces, ball(1.1, 1.1, 1.1, 0, 6.3, 0.5, C.woodDark))
	end
	return pieces
end

-- Décor
function Toy.tree(dark: Color3, light: Color3): { Piece }
	return {
		cyl("Y", 2, 6, 0, 3, 0, C.woodDark),
		ball(4.2, 1.6, 4.2, 0, 0.1, 0, C.woodDark),
		ball(10, 9, 10, 0, 8.6, 0, dark),
		ball(8.2, 8, 8.2, 0.3, 11.6, -0.2, light),
		ball(5, 5, 5, -0.4, 14.8, 0.2, light),
		ball(4.6, 4.6, 4.6, 3.6, 8.4, -1.4, light),
		ball(4, 4, 4, -3.6, 9.4, 1.4, light),
	}
end

function Toy.bush(color: Color3): { Piece }
	return {
		ball(4, 3.4, 3.6, 0, 1.1, 0, color),
		ball(3, 2.6, 3, 2, 0.8, 0.2, color),
		ball(2.8, 2.2, 2.8, -1.9, 0.7, -0.2, color),
	}
end

function Toy.flower(color: Color3): { Piece }
	return {
		cyl("Y", 0.25, 1.4, 0, 0.7, 0, C.greenDark),
		ball(1.4, 0.7, 1.4, 0, 1.5, 0, color),
		ball(0.6, 0.6, 0.6, 0, 1.8, 0, C.goldLight),
	}
end

function Toy.rock(): { Piece }
	return {
		ball(4, 3, 3.6, 0, 0.9, 0, C.stone),
		ball(2.4, 1.8, 2.4, 1.9, 0.5, -0.8, C.stoneDark),
	}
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
		cyl("Y", 3.25, 0.4, 0, 0.3, 0, dark),
		cyl("Y", 3.25, 0.4, 0, 1.5, 0, dark),
		cyl("Y", 3.25, 0.4, 0, 2.7, 0, dark),
		cyl("Y", 3.25, 0.4, 0, 3.9, 0, dark),
	}
end

function Toy.tireStack(): { Piece }
	local pieces: { Piece } = {}
	for i, x in { 0, 0.3, -0.2 } do
		local y = (i - 1) * 1.3 + 0.65
		table.insert(pieces, cyl("Y", 4.2, 1.2, x, y, 0, C.rubber))
		table.insert(pieces, cyl("Y", 3.7, 1.35, x, y, 0, rgb(84, 76, 110)))
		table.insert(pieces, cyl("Y", 2, 1.4, x, y, 0, C.ink))
	end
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
		ball(34, 13, 20, 0, 0, 0, C.white),
		ball(20, 15, 16, -12, 2, 2, C.white),
		ball(24, 19, 18, 8, 5, 0, C.white),
		ball(16, 10, 14, 20, -1, -2, C.white),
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
	for _, piece in pieces do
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
		if piece.kind == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif piece.kind == "Wedge" then
			part.Shape = Enum.PartType.Wedge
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
