-- Génère assets/Map.rbxm : la carte visible dans Studio avant de lancer le jeu.
-- Attention : relancer ce script écrase les retouches faites à la main dans ce fichier.
-- Couleurs et formes : src/shared/Style.luau et src/shared/Toy.luau (voir docs/DIRECTION-ARTISTIQUE.md).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local load = require("./load-shared")

local Instance = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Color3, UDim2, Enum = roblox.Color3, roblox.UDim2, roblox.Enum

local Config = load("Config")
local Style = load("Style")
local Toy = load("Toy")
local C = Style.Color

local AVENUE_HALF_WIDTH = 16
local PLOT_GAP = 12
local FIRST_PLOT_Z = 70
local GROUND_SIZE = Vector3.new(252, 4, 594)
local GROUND_CENTER = Vector3.new(0, -2, 89)
-- Quai au bout de l'avenue, à l'opposé du garage.
local BACK_EDGE = GROUND_CENTER.Z + GROUND_SIZE.Z / 2
local PIER_HALF = 8
local PIER_END = BACK_EDGE + 80
local TILE = 18
local PLAZA_DIAMETER = 60
-- Sols de l'île : béton pastel, bordures d'acier.
local CONCRETE = C.stone:Lerp(C.wall, 0.55)
local CONCRETE_ALT = C.stone:Lerp(C.wall, 0.42)
-- Matières des teintes dérivées, propres à la carte.
local M = Enum.Material
Style.skin(M.Concrete, { CONCRETE, CONCRETE_ALT })
local BLOSSOM, BLOSSOM_LIGHT = C.pinkDark:Lerp(C.pink, 0.6), C.pink:Lerp(C.white, 0.25)
Style.skin(M.LeafyGrass, { BLOSSOM, BLOSSOM_LIGHT, C.leaf:Lerp(C.leafLight, 0.5), C.greenDark })
Style.skin(M.Grass, { C.grassSide:Lerp(C.grass, 0.5) })

-- Décor toujours identique d'une génération à l'autre.
local seed = 7
local function random(min, max)
	seed = (seed * 48271) % 2147483647
	return min + (seed / 2147483647) * (max - min)
end

local function create(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function addPart(parent, name, size, cframe, color, material, className)
	return create(className or "Part", parent, {
		Name = name,
		Anchored = true,
		Size = size,
		CFrame = cframe,
		Color = color,
		Material = material or Style.materialOf(color),
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
end

local function at(x, y, z, degrees)
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(degrees or 0), 0)
end

-- Décor sans collision, rangé dans un modèle nommé.
local function prop(parent, name, pieces, cframe, scale, collide)
	local model = create("Model", parent, { Name = name })
	Toy.build(model, pieces, cframe, scale, collide)
	return model
end

-- Petits détails : pas d'ombre, pour rester fluide sur téléphone.
local function detail(parent, name, pieces, cframe, scale)
	local model = prop(parent, name, pieces, cframe, scale)
	for _, part in model:GetChildren() do
		part.CastShadow = false
	end
	return model
end

-- Obstacle invisible simple, pour les décors faits de nombreuses pièces.
local function blocker(parent, size, cframe)
	local part = addPart(parent, "Blocker", size, cframe, C.white)
	part.Transparency = 1
	part.CastShadow = false
	return part
end

local function addText(part, text, face)
	local gui = create("SurfaceGui", part, {
		Face = face or Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 17,
	})
	local label = create("TextLabel", gui, {
		Name = "Label",
		AnchorPoint = roblox.Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.78),
		BackgroundTransparency = 1,
		FontFace = roblox.Font.fromEnum(Style.Font),
		TextColor3 = C.white,
		TextScaled = true,
		Text = text,
	})
	create("UIStroke", label, {
		Color = C.ink,
		Thickness = 5,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
	return label
end

-- Emplacement de l'auction house, à droite de la place : ni arbre ni colline dessus.
local HOUSE = { x = 88, z = 0, halfX = 34, halfZ = 40 }
local function isHouse(x, z, margin)
	return math.abs(x - HOUSE.x) < HOUSE.halfX + margin and math.abs(z - HOUSE.z) < HOUSE.halfZ + margin
end

local function addTree(parent, x, z, scale)
	if isHouse(x, z, 2) then
		return
	end
	local roll = random(0, 1)
	local pieces = if roll < 0.45
		then Toy.pine(C.leaf, C.leafLight)
		elseif roll < 0.85 then Toy.tree(C.leaf, C.leafLight)
		else Toy.tree(BLOSSOM, BLOSSOM_LIGHT)
	prop(parent, "Tree", pieces, at(x, 0, z, random(0, 360)), scale)
	blocker(parent, Vector3.new(2, 12, 2) * scale, CFrame.new(x, 6 * scale, z))
end

local FLOWERS = { C.pink, C.white, C.gold, C.purple, C.red }
local function addFlowers(parent, x, z, count, spread)
	for _ = 1, math.ceil(count / 3) do
		local color = FLOWERS[math.floor(random(1, #FLOWERS + 0.999))]
		local cframe = at(x + random(-spread, spread), 0, z + random(-spread, spread), random(0, 360))
		detail(parent, "Flower", Toy.flower(color), cframe, random(0.8, 1.3))
	end
end

local function buildGround(parent)
	local decor = create("Folder", parent, { Name = "GroundDecor" })
	addPart(parent, "Ground", GROUND_SIZE, CFrame.new(GROUND_CENTER), C.grass)
	addPart(
		decor,
		"GroundSide",
		GROUND_SIZE + Vector3.new(2, 2, 2),
		CFrame.new(GROUND_CENTER - Vector3.new(0, 1.6, 0)),
		C.grassSide
	)
	addPart(
		decor,
		"Beach",
		GROUND_SIZE + Vector3.new(44, -2, 44),
		CFrame.new(GROUND_CENTER - Vector3.new(0, 2.2, 0)),
		C.sand
	)
	local water = addPart(decor, "Water", Vector3.new(2048, 2, 2048), CFrame.new(0, -4.6, 47), C.water)
	water.CanCollide = false

	-- Pelouse en damier.
	local columns, rows = math.floor(GROUND_SIZE.X / TILE), math.floor(GROUND_SIZE.Z / TILE)
	for column = 0, columns - 1 do
		for row = 0, rows - 1 do
			if (column + row) % 2 == 0 then
				local x = GROUND_CENTER.X - GROUND_SIZE.X / 2 + (column + 0.5) * TILE
				local z = GROUND_CENTER.Z - GROUND_SIZE.Z / 2 + (row + 0.5) * TILE
				local tile = addPart(
					decor,
					"GrassTile",
					Vector3.new(TILE, 0.1, TILE),
					CFrame.new(x, 0.01, z),
					C.grassAlt
				)
				tile.CastShadow = false
			end
		end
	end

	-- Murs invisibles pour ne pas tomber de la carte.
	local halfX, halfZ = GROUND_SIZE.X / 2, GROUND_SIZE.Z / 2
	local function border(size, offset)
		local wall = addPart(parent, "Border", size, CFrame.new(GROUND_CENTER + offset), C.grass)
		wall.Transparency = 1
	end
	for _, side in { -1, 1 } do
		border(Vector3.new(2, 60, GROUND_SIZE.Z), Vector3.new(side * halfX, 30, 0))
	end
	border(Vector3.new(GROUND_SIZE.X, 60, 2), Vector3.new(0, 30, -halfZ))
	-- Au fond, le mur s'ouvre sur le quai.
	local width = halfX - PIER_HALF
	for _, side in { -1, 1 } do
		border(Vector3.new(width, 60, 2), Vector3.new(side * (PIER_HALF + width / 2), 30, halfZ))
	end

	-- Collines rondes et forêt sur le pourtour, hors des zones de jeu.
	local greens = { C.grassSide, C.grassSide:Lerp(C.grass, 0.5), C.leaf }
	local z = GROUND_CENTER.Z - halfZ + 8
	while z < GROUND_CENTER.Z + halfZ do
		for _, side in { -1, 1 } do
			if isHouse(side * halfX, z, 18) then
				continue
			end
			local width, height = random(34, 50), random(18, 40)
			local color = greens[math.floor(random(1, 3.999))]
			detail(
				decor,
				"Hill",
				{ Toy.ball(width, height, width, 0, 0, 0, color) },
				at(side * (halfX + 6), -1, z, 0)
			)
			addTree(decor, side * random(94, 106), z + random(-8, 8), random(0.9, 1.35))
			if random(0, 1) > 0.4 then
				addTree(decor, side * random(110, 118), z + random(6, 16), random(1.1, 1.5))
			end
			if random(0, 1) > 0.35 then
				detail(
					decor,
					"Bush",
					Toy.bush(greens[3]),
					at(side * random(88, 94), 0, z, random(0, 360)),
					1.3
				)
			end
			if random(0, 1) > 0.6 then
				detail(decor, "Rock", Toy.rock(), at(side * random(88, 102), 0, z + 10, random(0, 360)), 1.2)
			end
			addFlowers(decor, side * random(88, 108), z + 14, 4, 5)
		end
		z += 27
	end
	local function hill(x, z, size, height, color)
		detail(decor, "Hill", { Toy.ball(size, height, size, 0, 0, 0, color) }, at(x, -1, z))
	end
	for x = -116, 116, 32 do
		local color = greens[math.floor(random(1, 3.999))]
		local size = random(38, 54)
		-- Pas de colline devant le quai : on voit la mer.
		if math.abs(x) > 45 then
			hill(x, GROUND_CENTER.Z + halfZ + 6, size, 34, color)
		end
		hill(x, GROUND_CENTER.Z - halfZ - 4, size, 42, color)
	end
end

-- Chemin clair bordé d'un liseré, avec des dalles en quinconce. Le long de Z, ou de X si alongX.
local function buildPath(parent, name, center, from, to, width, alongX)
	local length, middle = to - from, (from + to) / 2
	local base = if alongX
		then CFrame.new(middle, 0, center) * CFrame.Angles(0, math.pi / 2, 0)
		else CFrame.new(center, 0, middle)
	addPart(
		parent,
		`{name}Curb`,
		Vector3.new(width + 3, 0.5, length),
		base * CFrame.new(0, 0.05, 0),
		C.stoneDark
	)
	addPart(parent, name, Vector3.new(width, 0.6, length), base * CFrame.new(0, 0.08, 0), CONCRETE)
	local step, columns = 8, math.floor(width / 8)
	for row = 0, math.floor(length / step) - 1 do
		for column = 0, columns - 1 do
			if (row + column) % 2 == 0 then
				local x, z = (column - (columns - 1) / 2) * step, -length / 2 + (row + 0.5) * step
				local slab = addPart(
					parent,
					"Slab",
					Vector3.new(step - 0.8, 0.1, step - 0.8),
					base * CFrame.new(x, 0.37, z),
					CONCRETE_ALT
				)
				slab.CastShadow = false
			end
		end
	end
end

local function buildPlaza(parent)
	local decor = create("Folder", parent, { Name = "PlazaDecor" })
	local origin = CFrame.new(Config.SpawnPosition)
	local d = PLAZA_DIAMETER
	Toy.build(decor, {
		Toy.cyl("Y", d + 3, 0.7, 0, 0.1, 0, C.stoneDark),
		Toy.cyl("Y", d, 0.8, 0, 0.14, 0, CONCRETE),
		Toy.cyl("Y", d - 14, 0.1, 0, 0.56, 0, CONCRETE_ALT),
		Toy.cyl("Y", d - 26, 0.1, 0, 0.6, 0, CONCRETE),
		Toy.cyl("Y", 19, 0.3, 0, 0.64, 0, C.gold),
		Toy.cyl("Y", 17.4, 0.36, 0, 0.66, 0, C.blueDark:Lerp(C.purple, 0.4)),
	}, origin, 1, true)
	-- L'étoile du logo, peinte au sol, et son anneau de sécurité rayé.
	Toy.build(
		decor,
		Toy.star(7.4, 0.1, 0, 0, 0, C.goldLight),
		origin * CFrame.new(0, 0.9, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	)
	for stripe = 0, 15 do
		Toy.build(
			decor,
			{ Toy.box(1.5, 0.1, 0.9, 0, 0.8, -8.9, C.dark) },
			origin * CFrame.Angles(0, stripe * math.pi / 8, 0)
		)
	end
	local pad = addPart(
		parent,
		"MainSpawn",
		Vector3.new(14, 0.4, 14),
		origin * CFrame.new(0, 0.6, 0),
		C.gold,
		nil,
		"SpawnLocation"
	)
	pad.Neutral = true
	pad.Duration = 0
	pad.Transparency = 1

	-- Deux fontaines de tuyaux, de part et d'autre du point d'arrivée.
	for _, side in { -1, 1 } do
		prop(decor, "Fountain", Toy.fountain(), origin * at(side * 20, 0.5, 0, side * 90), 0.9, true)
		for _, z in { -17, 17 } do
			local corner = Vector3.new(side * 14, 0.5, z)
			prop(
				decor,
				"Lamp",
				Toy.lamp(if side == 1 then C.orange else C.teal),
				origin * CFrame.lookAt(corner, Vector3.new(0, 0.5, 0)),
				1,
				true
			)
			-- Banc de récupération : une planche sur deux parpaings.
			local bench = {
				Toy.box(7, 0.5, 2, 0, 1.9, 0, C.woodLight),
				Toy.box(7, 1.6, 0.4, 0, 3.2, 1, C.wood, 10),
				Toy.box(1.4, 1.7, 1.9, -2.4, 0.85, 0, C.stone),
				Toy.box(1.4, 1.7, 1.9, 2.4, 0.85, 0, C.stone),
				Toy.box(0.4, 2.4, 0.4, -2.4, 2.8, 1.3, C.stoneDark, 10),
				Toy.box(0.4, 2.4, 0.4, 2.4, 2.8, 1.3, C.stoneDark, 10),
			}
			local position = Vector3.new(side * 23, 0.5, z * 0.72)
			prop(decor, "Bench", bench, origin * CFrame.lookAt(position, Vector3.new(0, 0.5, 0)), 1, true)
		end
		addTree(decor, side * 38, 22, 1.1)
		addTree(decor, side * 40, -20, 1.2)
		-- À gauche, la place est prise par l'œuf à pets (buildEgg).
		addTree(decor, side * (if side == -1 then 70 else 54), 4, 1.35)
		if side == -1 then
			addFlowers(decor, side * 62, 18, 9, 7)
			detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 37, 0, -11, 40), 1.4)
			detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 37, 0, 12, 80), 1.2)
		end
	end
	-- Entrée de l'avenue : un portique de chantier qui porte le logo, sans texte.
	prop(decor, "Gantry", Toy.gantry(18, 17, C.orange), CFrame.new(0, 0, 28), 1, true)
	prop(decor, "GantryLogo", Toy.emblem(), CFrame.new(0, 18, 28), 1.5)
	prop(decor, "Pallets", Toy.pallets(), at(25.5, 0, 28, 12), 1, true)
	prop(decor, "Barrel", Toy.barrel(C.teal, C.tealDark), at(-25, 0, 29, 0), 1, true)
	prop(decor, "Barrel", Toy.barrel(C.pink, C.pinkDark), at(-28.4, 0, 27.4, 0), 0.85, true)
end

-- Œuf à pets, à gauche de la place : il attend dans un vieux pneu, entre deux lanternes.
local function buildEgg(parent)
	local model = create("Model", parent, { Name = "PetEgg" })
	local decor = create("Folder", model, { Name = "Decor" })
	buildPath(decor, "EggPath", 0, -47, -PLAZA_DIAMETER / 2, 11, true)
	-- Repère local : -Z = la place.
	local origin = CFrame.new(-54, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
	Toy.build(decor, Toy.nest(), origin, 1, true)
	Toy.build(decor, Toy.egg(), origin * CFrame.new(0, 2.2, 0))
	local shell = addPart(model, "Shell", Vector3.new(4.6, 6.4, 4.6), origin * CFrame.new(0, 5.7, 0), C.wall)
	shell.Transparency = 1
	shell.CastShadow = false
	for _, side in { -1, 1 } do
		Toy.build(decor, Toy.lamp(C.pink), origin * CFrame.new(side * 8.6, 0, -5), 1, true)
		detail(decor, "Bush", Toy.bush(C.leafLight), origin * at(side * 7.6, 0, 6, side * 30), 1.1)
	end
	local arrival = addPart(
		model,
		"Arrival",
		Vector3.new(1, 1, 1),
		origin * CFrame.new(0, 4, -13) * CFrame.Angles(0, math.pi, 0),
		C.white
	)
	arrival.Transparency = 1
	arrival.CanCollide = false
end

local function buildPlot(parent, index, origin)
	local model = create("Model", parent, { Name = `Plot{index}` })
	local decor = create("Folder", model, { Name = "Decor" })
	local size = Config.PlotSize
	local main, dark = Style.Shops[index][1], Style.Shops[index][2]

	Style.skin(M.Concrete, { C.stone:Lerp(C.wall, 0.25), C.stone:Lerp(C.wall, 0.25):Lerp(C.wall, 0.45) })
	Style.skin(M.Metal, { main:Lerp(C.wall, 0.78), main:Lerp(C.wall, 0.62) })

	local function add(name, partSize, position, color, material)
		return addPart(model, name, partSize, origin * CFrame.new(position), color, material)
	end
	local function decorate(pieces, cframe, scale, collide)
		return Toy.build(decor, pieces, origin * (cframe or CFrame.new()), scale, collide)
	end

	-- Repère local : -Z = avenue, +Z = fond. Boutique : X -27..27, Z -10..28.
	-- Un petit hangar abandonné, retapé : tôle ondulée, poutres d'acier, bois de palette.
	local steel, steelDark = C.stone, C.stoneDark
	local concrete, concreteDark = C.stone:Lerp(C.wall, 0.55), C.stone:Lerp(C.wall, 0.25)
	local sheet = main:Lerp(C.wall, 0.78)
	local sheetRib = main:Lerp(C.wall, 0.62)

	-- Dalle de béton, liseré à la couleur de la boutique.
	decorate(Toy.rounded("Y", size + 1, 0.7, size + 1, 4, 0, 0.1, 0, dark), nil, 1, true)
	decorate(Toy.rounded("Y", size - 1, 0.8, size - 1, 3.5, 0, 0.15, 0, concrete), nil, 1, true)
	local floor = add("Floor", Vector3.new(size - 6, 0.8, size - 6), Vector3.new(0, 0.16, 0), concrete)
	floor.CastShadow = false

	-- Devant les vitrines : terre-plein d'herbe, buissons et matériel de chantier.
	for _, side in { -1, 1 } do
		decorate(Toy.rounded("Y", 19, 0.9, 11, 2, side * 18.5, 0.25, -21.5, C.woodDark), nil, 1, true)
		decorate(Toy.rounded("Y", 17.8, 1, 9.8, 1.6, side * 18.5, 0.3, -21.5, C.grass), nil, 1, true)
		detail(decor, "Bush", Toy.bush(C.leaf), origin * at(side * 24, 0.6, -20, side * 40), 1)
		detail(decor, "Bush", Toy.bush(C.leafLight), origin * at(side * 14, 0.6, -23.6, side * 70), 0.7)
		detail(decor, "Rock", Toy.rock(), origin * at(side * 19.5, 0.6, -24, side * 25), 0.6)
		for flower = 1, 3 do
			local cframe = origin * at(side * (15.5 + flower * 1.7), 0.75, -19.6 - (flower % 2) * 1.3, 0)
			detail(decor, "Flower", Toy.flower(if flower % 2 == 0 then C.white else main), cframe, 0.85)
		end
		decorate(Toy.lamp(main), CFrame.new(side * 28.5, 0.5, -29), 0.85, true)
		decorate(Toy.cone(), CFrame.new(side * 8, 0.6, -27.5), 0.8)
	end

	-- Sol de l'atelier : grandes dalles de béton, et marquage peint au sol.
	add("ShopFloor", Vector3.new(54, 0.3, 38), Vector3.new(0, 0.65, 9), C.wall)
	for column = 0, 4 do
		for row = 0, 3 do
			if (column + row) % 2 == 0 then
				local slab = addPart(
					decor,
					"FloorTile",
					Vector3.new(10.6, 0.1, 9.3),
					origin * CFrame.new(-27 + (column + 0.5) * 10.8, 0.78, -10 + (row + 0.5) * 9.5),
					concreteDark:Lerp(C.wall, 0.45)
				)
				slab.CastShadow = false
			end
		end
	end
	-- Zone de l'établi, délimitée comme un poste de garage.
	local function paint(sx, sz, x, z, color)
		for _, part in decorate({ Toy.box(sx, 0.1, sz, x, 0.81, z, color) }) do
			part.CastShadow = false
		end
	end
	paint(11, 17, -20.5, 13, main:Lerp(C.wall, 0.5))
	paint(0.5, 17.5, -15, 13, main)
	paint(11, 0.5, -20.5, 4.5, main)
	paint(11, 0.5, -20.5, 21.5, main)
	-- Seuil rayé, sous la porte.
	for stripe = 0, 6 do
		paint(2, 1.8, -6 + stripe * 2, -9.4, if stripe % 2 == 0 then C.gold else C.dark)
	end

	-- Murs de tôle : muret de béton, nervures verticales, poutre en haut.
	local function wall(name, wallSize, position, alongX)
		add(name, wallSize, position, sheet)
		local length = if alongX then wallSize.X else wallSize.Z
		local pieces = {
			Toy.box(wallSize.X + 0.9, 2.8, wallSize.Z + 0.9, position.X, 1.9, position.Z, concreteDark),
			Toy.box(wallSize.X + 1, 1.1, wallSize.Z + 1, position.X, 18.6, position.Z, steelDark),
			Toy.box(wallSize.X + 0.7, 0.7, wallSize.Z + 0.7, position.X, 11, position.Z, steel),
		}
		local ribs = math.floor(length / 3)
		for index = 1, ribs do
			local offset = (index - (ribs + 1) / 2) * (length / ribs)
			table.insert(
				pieces,
				if alongX
					then Toy.box(1.3, 15, 1.5, position.X + offset, 10.5, position.Z, sheetRib)
					else Toy.box(1.5, 15, 1.3, position.X, 10.5, position.Z + offset, sheetRib)
			)
		end
		for _, part in decorate(pieces) do
			part.CastShadow = false
		end
	end
	wall("BackWall", Vector3.new(54, 18, 1), Vector3.new(0, 9.4, 27.5), true)
	wall("LeftWall", Vector3.new(1, 18, 37), Vector3.new(-26.5, 9.4, 8.5))
	wall("RightWall", Vector3.new(1, 18, 37), Vector3.new(26.5, 9.4, 8.5))
	-- Plaques de réparation boulonnées sur les murs extérieurs.
	for _, side in { -1, 1 } do
		decorate({
			Toy.box(0.3, 4.6, 6, side * 27.35, 7, 2, steel, side * 4),
			Toy.box(0.3, 3.4, 4.2, side * 27.35, 14.6, 17, C.woodLight, side * -6),
			Toy.box(0.4, 0.5, 4.8, side * 27.5, 14.6, 17, C.wood, side * 32),
		})
	end

	-- Poteaux en I aux quatre coins et de part et d'autre de la porte.
	local function column(x, z, height)
		decorate({
			Toy.box(2, height, 0.45, x, height / 2 + 0.5, z - 0.8, steelDark),
			Toy.box(2, height, 0.45, x, height / 2 + 0.5, z + 0.8, steelDark),
			Toy.box(0.7, height, 1.4, x, height / 2 + 0.5, z, steel),
			Toy.box(2.8, 1, 2.8, x, 1, z, concreteDark),
		}, nil, 1, true)
	end
	for _, x in { -26.5, 26.5 } do
		column(x, -9.5, 18.6)
		column(x, 27.5, 18.6)
	end
	column(-7.4, -9.5, 18.6)
	column(7.4, -9.5, 18.6)

	-- Charpente apparente : quatre fermes d'acier et leurs pannes, comme dans un hangar.
	local RIDGE, EAVE = 27, 19.8
	local slope = math.deg(math.atan2(RIDGE - EAVE, 27))
	local rafter = 27 / math.cos(math.rad(slope))
	for index, z in { -9.5, 3, 15.5, 27.5 } do
		local pieces = {
			Toy.box(56, 1.1, 0.9, 0, EAVE, z, steelDark),
			Toy.box(0.7, RIDGE - EAVE, 0.7, 0, (RIDGE + EAVE) / 2, z, steel),
		}
		for _, side in { -1, 1 } do
			table.insert(
				pieces,
				Toy.box(rafter + 1.4, 1.1, 1.1, side * 13.5, (RIDGE + EAVE) / 2, z, main, 0, 0, side * -slope)
			)
			table.insert(pieces, Toy.box(0.6, 4, 0.6, side * 12, EAVE + 2, z, steel))
			table.insert(pieces, Toy.box(13, 0.6, 0.6, side * 6, EAVE + 3.4, z, steel, 0, 0, side * 30))
		end
		-- Plaques d'assemblage au faîte.
		table.insert(pieces, Toy.box(3, 2, 1.3, 0, RIDGE - 0.3, z, steelDark))
		decorate(pieces)
		-- Suspensions d'atelier, entre les fermes.
		if index == 2 or index == 3 then
			for _, x in { -13, 13 } do
				decorate({
					Toy.box(0.2, 3, 0.2, x, EAVE - 1.8, z, C.dark),
					Toy.cyl("Y", 1.4, 0.9, x, EAVE - 3.4, z, C.dark),
					Toy.cyl("Y", 3.4, 0.8, x, EAVE - 4.1, z, main),
					Toy.neon(Toy.cyl("Y", 2.2, 0.5, x, EAVE - 4.6, z, C.goldLight)),
				})
			end
		end
	end
	for _, side in { -1, 1 } do
		for _, part in { 0.25, 0.6, 0.94 } do
			local y = RIDGE + (EAVE - RIDGE) * part + 0.9
			decorate({ Toy.box(0.8, 0.8, 39.4, side * 27 * part, y, 9, C.wood, 0, 0, side * -slope) })
		end
		-- Quelques tôles restent sur le toit, au-dessus des étagères : une manque.
		for sheetIndex = 0, 3 do
			if not (side == 1 and sheetIndex == 1) then
				local along = (sheetIndex + 0.5) / 4
				local tint = if sheetIndex % 2 == 0 then sheet else sheetRib
				decorate({
					Toy.box(
						rafter / 4 - 0.1,
						0.35,
						11.4,
						side * 27 * along,
						RIDGE + (EAVE - RIDGE) * along + 1.5,
						22.6,
						tint,
						0,
						0,
						side * -slope
					),
				})
			end
		end
	end

	-- Façade : deux vitrines d'atelier et une entrée de 14 studs de large, sous un rideau de fer relevé.
	for _, side in { -1, 1 } do
		local x = side * 17
		add("WindowBase", Vector3.new(17.4, 2.4, 1.2), Vector3.new(x, 1.7, -9.5), concreteDark)
		decorate({
			Toy.box(18, 0.6, 2, x, 3.1, -9.5, C.woodLight),
			Toy.box(18, 0.8, 1.2, x, 14.2, -9.5, steelDark),
			Toy.box(18, 3.4, 0.9, x, 16.4, -9.5, sheet),
			Toy.box(18, 0.45, 0.8, x, 10.6, -9.5, steelDark),
			Toy.box(0.45, 11, 0.8, x - 3, 8.8, -9.5, steelDark),
			Toy.box(0.45, 11, 0.8, x + 3, 8.8, -9.5, steelDark),
		})
		local glass = add("Window", Vector3.new(18, 11, 0.3), Vector3.new(x, 8.7, -9.5), C.blueLight)
		glass.Transparency = 0.75
		glass.CastShadow = false
	end
	decorate({
		Toy.cyl("X", 3, 13.4, 0, 16.9, -9.5, steel),
		Toy.box(13, 1, 0.5, 0, 15.1, -9.5, C.metal),
		Toy.box(13, 0.5, 0.7, 0, 14.5, -9.5, main),
	})
	-- Auvent de tôle à bandes. Solide : la caméra passe devant au lieu de rester cachée derrière.
	local awning = {}
	for index = 1, 9 do
		local color = if index % 2 == 1 then main else C.wall
		local cloth = Toy.box(6.1, 0.45, 6.6, (index - 5) * 6.1, 16.6, -12.8, color, -24)
		cloth.material = M.Fabric
		table.insert(awning, cloth)
	end
	for _, x in { -27, -7.4, 7.4, 27 } do
		table.insert(awning, Toy.box(0.5, 0.5, 6.4, x, 14.3, -12.2, steelDark, 32))
	end
	decorate(awning, nil, 1, true)

	-- Enseigne de bois cerclée d'acier.
	decorate(Toy.rounded("Z", 37, 6.8, 1.2, 1.4, 0, 22, -11, C.dark), nil, 1, true)
	decorate(Toy.rounded("Z", 36, 5.8, 1.6, 1.1, 0, 22, -11, main))
	decorate({
		Toy.box(0.6, 5, 0.6, -13, 20, -10.2, steelDark),
		Toy.box(0.6, 5, 0.6, 13, 20, -10.2, steelDark),
	})
	local sign = add("Sign", Vector3.new(34, 4.8, 0.2), Vector3.new(0, 22, -11.9), main)
	sign.CastShadow = false
	addText(sign, "For Rent")
	-- Chaque emplacement a sa constellation, posée sur l'enseigne.
	decorate(Toy.constellation(index, dark), CFrame.new(0, 24.9, -10.6), 1.05)

	-- Repère invisible : les scripts y posent objets et invites.
	local function anchor(name, partSize, cframe)
		local part = addPart(model, name, partSize, origin * cframe, C.white)
		part.Transparency = 1
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		return part
	end

	-- Comptoir en planches, plateau d'acier, caisse enregistreuse, et tablette tournée vers le vendeur.
	add("Counter", Vector3.new(16, 3.2, 2.6), Vector3.new(0, 2.4, 15), C.wood)
	decorate(Toy.rounded("Y", 18, 3.2, 3.4, 0.9, 0, 2.4, 15, C.wood), nil, 1, true)
	decorate(Toy.rounded("Y", 19, 0.6, 4.2, 1.1, 0, 4.2, 15, C.wall), nil, 1, true)
	decorate(Toy.rounded("Y", 18.4, 0.6, 3.8, 1, 0, 1, 15, C.woodDark))
	for plank = 1, 6 do
		local x = (plank - 3.5) * 2.7
		decorate({ Toy.box(2.4, 2.5, 0.3, x, 2.6, 13.25, if plank % 2 == 0 then C.woodLight else main) })
	end
	decorate({
		Toy.box(2.6, 1, 2.2, 6, 5, 15, C.dark),
		Toy.box(2.2, 1.1, 1, 6, 5.9, 14.5, C.dark, 20),
		Toy.neon(Toy.box(1.7, 0.6, 0.2, 6, 6.05, 15.1, C.green, 20)),
		Toy.cyl("Y", 1, 0.2, -6, 4.6, 14.5, C.gold),
		Toy.cyl("Y", 1, 0.2, -5.9, 4.8, 14.6, C.goldLight),
		Toy.cyl("Y", 1, 0.2, -4.9, 4.6, 14.9, C.gold),
		Toy.box(1.6, 0.4, 1.4, 0, 4.7, 14.9, C.dark),
	})
	decorate(
		Toy.tablet(),
		CFrame.new(0, 4.7, 15.2) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(25), 0, 0),
		0.85
	)
	anchor("Tablet", Vector3.new(1, 1, 1), CFrame.new(0, 5.8, 17))
	-- Côté client du comptoir : les visiteurs y voient tout ce qui est en vente.
	anchor("Browse", Vector3.new(1, 1, 1), CFrame.new(0, 5, 12))

	-- Meuble bas sous les étagères : sans lui on se glisse dessous et la planche cache le personnage.
	decorate({
		Toy.box(35, 3.2, 3.4, 0, 2.4, 25.3, C.wood),
		Toy.box(35.6, 0.5, 3.8, 0, 4.2, 25.2, C.wall),
	}, nil, 1, true)
	for drawer = 1, 6 do
		local x = (drawer - 3.5) * 5.7
		decorate({
			Toy.box(5.1, 2.3, 0.3, x, 2.5, 23.5, if drawer % 2 == 0 then main else C.woodLight),
			Toy.box(1.5, 0.35, 0.4, x, 2.9, 23.3, C.dark),
		})
	end

	-- Étagères du fond : rayonnage d'entrepôt, 2 rangées de 4 places.
	-- Celle du bas se remplit en premier : elle reste visible de près.
	for _, x in { -17.9, 17.9 } do
		decorate({
			Toy.box(0.7, 15, 0.7, x, 8, 24.3, main),
			Toy.box(0.7, 15, 0.7, x, 8, 26.6, main),
			Toy.box(0.4, 0.5, 5.4, x, 10.2, 25.4, steel, 62),
		})
	end
	for row, y in { 7.6, 12.8 } do
		decorate({
			Toy.box(36.4, 0.5, 3, 0, y, 25.5, C.woodLight),
			Toy.box(36.6, 1, 0.35, 0, y - 0.2, 23.9, main),
			Toy.box(0.6, 1.2, 2.4, 0, y - 0.7, 25.8, steelDark),
		})
		local perRow = Config.ShelvesPerPlot / 2
		for column_ = 1, perRow do
			local slot = (row - 1) * perRow + column_
			local x = ((perRow + 1) / 2 - column_) * 8.8
			local shelf = anchor(`Shelf{slot}`, Vector3.new(1, 0.5, 1), CFrame.new(x, y, 25.3))
			shelf:SetAttribute("Slot", slot)
		end
	end

	-- Établi unique contre le mur de gauche, avec ses outils accrochés au-dessus.
	local bench = CFrame.new(-23.2, 0.8, 13) * CFrame.Angles(0, -math.pi / 2, 0)
	decorate(Toy.workbench(), bench, 1, true)
	decorate(Toy.rounded("Z", 11.4, 4.4, 0.3, 0.6, 0, 9, 2.6, C.dark), bench)
	decorate(Toy.rounded("Z", 10.6, 3.6, 0.4, 0.5, 0, 9, 2.6, C.woodLight), bench)
	for index, step in Config.Refinements do
		local hook = bench * CFrame.new((index - 2) * 3, 8.2, 2.1)
		decorate(Toy.Tools[step.id](), hook, 1.1)
	end
	-- Servante d'atelier et bidons, de part et d'autre.
	decorate(Toy.toolChest(main, dark), CFrame.new(-24, 0.8, 4) * CFrame.Angles(0, -math.pi / 2, 0), 1, true)
	decorate(Toy.barrel(C.gold, C.goldDark), CFrame.new(-23.6, 0.8, 22.4), 0.9, true)
	decorate(Toy.barrel(main, dark), CFrame.new(23.6, 0.8, 22.6), 1, true)
	decorate(Toy.tireStack(), CFrame.new(23.4, 0.8, 17.4), 0.95, true)
	decorate(Toy.pallets(), CFrame.new(22.6, 0.8, 8) * CFrame.Angles(0, math.rad(6), 0), 1, true)
	-- Centre du plateau : l'objet y est posé, et la caméra s'oriente d'après lui.
	anchor("Workbench", Vector3.new(1, 0.2, 1), bench * CFrame.new(0, 3.4, 0))

	local benchSign = anchor("BenchSign", Vector3.new(1, 1, 1), bench * CFrame.new(0, 12.4, -2.5))
	local benchGui = create("BillboardGui", benchSign, { Size = UDim2.fromScale(8, 1.4), MaxDistance = 60 })
	local benchText = create("TextLabel", benchGui, {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = roblox.Font.fromEnum(Style.Font),
		TextColor3 = C.goldLight,
		TextScaled = true,
		Text = "Workbench - Grade 1",
	})
	create("UIStroke", benchText, { Color = C.ink, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round })

	-- Piliers derrière les vitrines : enchères entre joueurs, visibles depuis la rue.
	for slot = 1, Config.PedestalsPerPlot do
		local side = if slot % 2 == 1 then -1 else 1
		local x, z = side * (if slot <= 2 then 10.5 else 20), -4
		local pedestal = add(`Pedestal{slot}`, Vector3.new(3.4, 2.4, 3.4), Vector3.new(x, 2.2, z), C.white)
		pedestal:SetAttribute("Slot", slot)
		pedestal.Transparency = 1
		decorate({
			Toy.cyl("Y", 5, 0.5, x, 1, z, dark),
			Toy.cyl("Y", 4, 1.9, x, 2, z, C.wall),
			Toy.cyl("Y", 4.7, 0.6, x, 3.1, z, main),
			Toy.cyl("Y", 3.8, 0.1, x, 3.42, z, C.goldLight),
		}, nil, 1, true)
	end

	-- Dalle à toucher pour prendre la parcelle. ClaimDecor disparaît avec elle.
	local claim = add("ClaimPad", Vector3.new(10, 0.6, 10), Vector3.new(0, 1, -21), C.green)
	claim.CanCollide = false
	claim.Transparency = 1
	local claimDecor = create("Folder", model, { Name = "ClaimDecor" })
	Toy.build(claimDecor, {
		Toy.cyl("Y", 11, 0.5, 0, 0.6, 0, C.white),
		Toy.cyl("Y", 9.8, 0.6, 0, 0.65, 0, C.greenDark),
		Toy.neon(Toy.cyl("Y", 8.2, 0.7, 0, 0.7, 0, C.green)),
	}, origin * CFrame.new(0, 0, -21))
	local billboard = create("BillboardGui", claim, {
		Name = "Billboard",
		Size = UDim2.fromScale(12, 3.4),
		StudsOffsetWorldSpace = Vector3.new(0, 5, 0),
		MaxDistance = 150,
	})
	local claimText = create("TextLabel", billboard, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = roblox.Font.fromEnum(Style.Font),
		TextColor3 = C.goldLight,
		TextScaled = true,
		Text = "CLAIM SHOP",
	})
	create("UIStroke", claimText, { Color = C.ink, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round })

	-- Point d'arrivée de la téléportation "My Shop", devant l'entrée et tourné vers elle.
	local arrival = addPart(
		model,
		"Arrival",
		Vector3.new(1, 1, 1),
		origin * CFrame.new(0, 4, -21) * CFrame.Angles(0, math.pi, 0),
		C.green
	)
	arrival.Transparency = 1
	arrival.CanCollide = false
	arrival.CanTouch = false
	arrival.CanQuery = false
end

local function buildPlots(parent)
	local folder = create("Folder", parent, { Name = "Plots" })
	local rows = math.ceil(Config.PlotCount / 2)
	local step = Config.PlotSize + PLOT_GAP
	local avenueEnd = FIRST_PLOT_Z + (rows - 0.5) * step
	local street = create("Folder", parent, { Name = "Avenue" })
	buildPath(street, "AvenueFloor", 0, PLAZA_DIAMETER / 2 - 1, avenueEnd, 24)

	-- Marquage au sol : tirets blancs au milieu, filets jaunes sur les bords.
	for z = PLAZA_DIAMETER / 2 + 8, avenueEnd - 6, 12 do
		addPart(street, "Dash", Vector3.new(0.9, 0.1, 5), CFrame.new(0, 0.45, z), C.white).CastShadow = false
	end
	for _, side in { -1, 1 } do
		local from, to = PLAZA_DIAMETER / 2 + 2, avenueEnd - 3
		addPart(
			street,
			"EdgeLine",
			Vector3.new(0.5, 0.1, to - from),
			CFrame.new(side * 11, 0.45, (from + to) / 2),
			C.gold
		).CastShadow =
			false
	end

	for index = 1, Config.PlotCount do
		local side = if index % 2 == 1 then -1 else 1
		local row = math.ceil(index / 2) - 1
		local position =
			Vector3.new(side * (AVENUE_HALF_WIDTH + Config.PlotSize / 2), 0, FIRST_PLOT_Z + row * step)
		buildPlot(folder, index, CFrame.lookAt(position, position - Vector3.new(side, 0, 0)))
		-- Entre deux boutiques : un arbre, des fleurs et du matériel oublié.
		local gapZ = position.Z + step / 2
		addTree(street, side * 32, gapZ, 0.85)
		addTree(street, side * 64, gapZ, 1)
		addFlowers(street, side * 48, gapZ, 5, 3)
		local junk = ({
			Toy.pallets(),
			Toy.tireStack(),
			Toy.toolChest(C.teal, C.tealDark),
			Toy.barrel(C.orange, C.orangeDark),
		})[(index - 1) % 4 + 1]
		prop(street, "Junk", junk, at(side * 23, 0, gapZ, side * 75), 1, true)
	end

	-- Fin de l'avenue : le logo géant, sur un socle de béton et d'acier.
	local finish = CFrame.new(0, 0, avenueEnd + 10)
	prop(street, "EndPlaza", {
		Toy.cyl("Y", 30, 0.7, 0, 0.1, 0, C.stoneDark),
		Toy.cyl("Y", 27, 0.8, 0, 0.14, 0, CONCRETE),
		Toy.cyl("Y", 15, 1.6, 0, 1, 0, C.stoneDark),
		Toy.cyl("Y", 14, 2.2, 0, 1.2, 0, CONCRETE),
		Toy.cyl("Y", 14.6, 0.5, 0, 2.2, 0, C.gold),
	}, finish, 1, true)
	prop(street, "Emblem", Toy.emblem(), finish * CFrame.new(0, 2.6, 0), 3.8)
	for _, side in { -1, 1 } do
		prop(street, "Lamp", Toy.lamp(C.blue), finish * at(side * 11.5, 0.5, -3, side * -60), 1, true)
	end
end

-- Bande de danger jaune et violet foncé.
local function hazard(length, height, thickness)
	local pieces = { Toy.box(length, height, thickness, 0, 0, 0, C.gold) }
	local count = math.floor(length / 5)
	for index = 1, count do
		local x = (index - (count + 1) / 2) * 5
		table.insert(pieces, Toy.box(1.7, height, thickness + 0.1, x, 0, 0, C.ink))
	end
	return pieces
end

-- Garage abandonné : un grand entrepôt ouvert, à moitié repris par la forêt. Les caisses apparaissent dedans.
local function buildZone(parent, zoneId, zone)
	local model = create("Model", parent, { Name = zoneId })
	local decor = create("Folder", model, { Name = "Decor" })
	local center, size = zone.center, zone.size
	local halfX, halfZ = size.X / 2, size.Y / 2
	local origin = CFrame.new(center)
	local EAVE, RIDGE = 26, 44
	local steel, beam = C.stoneDark, C.orange:Lerp(C.stoneDark, 0.25)
	local sheets = {
		C.teal:Lerp(C.wall, 0.55),
		C.teal:Lerp(C.wall, 0.4),
		C.blue:Lerp(C.wall, 0.55),
		C.orange:Lerp(C.wall, 0.5),
	}
	Style.skin(M.Metal, { beam })
	-- Tôles d'un hangar abandonné : rouillées par endroits.
	for _, tint in sheets do
		Style.skin(M.CorrodedMetal, { tint, tint:Lerp(C.stoneDark, 0.18) })
	end
	local function build(pieces, cframe, scale, collide)
		return Toy.build(decor, pieces, origin * (cframe or CFrame.new()), scale, collide)
	end
	local function place(name, x, z, pieces, scale, degrees)
		prop(decor, name, pieces, origin * at(x, 0.4, z, degrees), scale, true)
	end

	-- Dalle de béton fendue, où l'herbe repousse.
	addPart(
		model,
		"Floor",
		Vector3.new(size.X, 0.4, size.Y),
		CFrame.new(center + Vector3.new(0, 0.2, 0)),
		CONCRETE
	)
	local columns, rows = 10, 8
	for column = 0, columns - 1 do
		for row = 0, rows - 1 do
			if (column + row) % 2 == 0 then
				local x = -halfX + (column + 0.5) * size.X / columns
				local z = -halfZ + (row + 0.5) * size.Y / rows
				local cell = Vector3.new(size.X / columns, 0.1, size.Y / rows)
				addPart(decor, "FloorTile", cell, origin * CFrame.new(x, 0.37, z), CONCRETE_ALT).CastShadow =
					false
			end
		end
	end
	local function moss(x, z, d)
		for _, part in build({
			Toy.cyl("Y", d, 0.12, x, 0.42, z, C.grassAlt),
			Toy.cyl("Y", d * 0.6, 0.12, x + d * 0.5, 0.41, z + d * 0.2, C.grass),
		}) do
			part.CastShadow = false
		end
	end
	for _, spot in
		{
			{ -66, -44, 24 },
			{ -68, 10, 15 },
			{ 64, -20, 18 },
			{ 66, 42, 17 },
			{ -50, 47, 15 },
			{ 22, -46, 14 },
			{ -14, 8, 9 },
			{ 30, 20, 8 },
			{ 0, 50, 15 },
		}
	do
		moss(spot[1], spot[2], spot[3])
		addFlowers(decor, center.X + spot[1], center.Z + spot[2], 5, spot[3] * 0.35)
	end

	-- Murs : un poteau d'acier tous les 25 studs, et entre deux un pan de tôle, une verrière ou un trou.
	local function bay(cframe, width, kind, tint)
		local color = sheets[tint]
		local function ribs(y, height)
			for rib = 1, 5 do
				build({
					Toy.box(1.2, height, 1.5, (rib - 3) * width / 5, y, 0, color:Lerp(C.stoneDark, 0.18)),
				}, cframe)
			end
		end
		build({ Toy.box(width, 3, 1.8, 0, 1.7, 0, C.stone) }, cframe, 1, true)
		if kind == "sheet" then
			build({ Toy.box(width, 20, 0.8, 0, 13, 0, color) }, cframe, 1, true)
			ribs(13, 20)
		elseif kind == "window" then
			build({ Toy.box(width, 6, 0.8, 0, 6, 0, color) }, cframe, 1, true)
			ribs(6, 6)
			local pane = Toy.box(width, 14, 0.3, 0, 16, 0, C.blueLight)
			pane.transparency = 0.7
			build({ pane }, cframe, 1, true)
			build(
				{ Toy.box(width, 0.5, 0.7, 0, 13.6, 0, steel), Toy.box(width, 0.5, 0.7, 0, 18.3, 0, steel) },
				cframe
			)
			for mullion = -2, 2 do
				build({ Toy.box(0.5, 14, 0.7, mullion * width / 6 * 1.25, 16, 0, steel) }, cframe)
			end
		else
			-- Éventré : deux tôles tordues, le reste est parti.
			build({
				Toy.box(width * 0.3, 17, 0.7, -width * 0.34, 11, 0.3, color, 0, 0, -4),
				Toy.box(width * 0.24, 9, 0.7, width * 0.36, 7, -0.4, color, -6, 0, 7),
			}, cframe, 1, true)
		end
		build({ Toy.box(width, 1.2, 1.4, 0, 23.6, 0, beam) }, cframe)
	end
	local function post(x, z)
		build({
			Toy.box(2.4, EAVE, 0.6, x, EAVE / 2, z - 0.9, beam),
			Toy.box(2.4, EAVE, 0.6, x, EAVE / 2, z + 0.9, beam),
			Toy.box(0.8, EAVE, 1.4, x, EAVE / 2, z, steel),
			Toy.box(3.6, 1.6, 3.6, x, 1, z, C.stone),
		}, nil, 1, true)
	end
	local function vines(cframe, width, height, seedValue)
		for _, part in build(Toy.ivy(width, height, seedValue), cframe) do
			part.CastShadow = false
		end
	end
	local back = { "sheet", "window", "broken", "window", "sheet", "window" }
	for index, kind in back do
		local x = -halfX + (index - 0.5) * 25
		bay(CFrame.new(x, 0, -halfZ), 25, kind, index % 4 + 1)
		post(-halfX + (index - 1) * 25, -halfZ)
	end
	post(halfX, -halfZ)
	local sides = {
		{ "broken", "sheet", "window", "sheet", "window" },
		{ "window", "sheet", "broken", "window", "sheet" },
	}
	for which, kinds in sides do
		local x = if which == 1 then -halfX else halfX
		for index, kind in kinds do
			local z = -halfZ + (index - 0.5) * 22
			bay(CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi / 2, 0), 22, kind, (index + which) % 4 + 1)
			if index > 1 then
				post(x, -halfZ + (index - 1) * 22)
			end
		end
	end
	-- Façade vers la place : deux travées de chaque côté d'une ouverture de 50 studs, sans panneau.
	for index, x in { -62.5, -37.5, 37.5, 62.5 } do
		bay(CFrame.new(x, 0, halfZ), 25, if index % 3 == 1 then "window" else "sheet", index)
	end
	for _, x in { -75, -50, -25, 25, 50, 75 } do
		post(x, halfZ)
	end
	-- Deux portes coulissantes, sorties de leur rail.
	for _, side in { -1, 1 } do
		local door = CFrame.new(side * 20, 0.6, halfZ + 2)
			* CFrame.Angles(math.rad(if side == 1 then 4 else 0), 0, math.rad(if side == 1 then -5 else 0))
		local pieces = { Toy.box(17, 22, 0.8, 0, 11, 0, C.pink:Lerp(C.wall, 0.4)) }
		for rib = -2, 2 do
			table.insert(pieces, Toy.box(1, 22, 1.2, rib * 3.6, 11, 0, C.pink:Lerp(C.wall, 0.2)))
		end
		for _, y in { 0.8, 11, 21.4 } do
			table.insert(pieces, Toy.box(17.4, 1, 1.5, 0, y, 0, steel))
		end
		table.insert(pieces, Toy.box(20, 0.9, 1.4, 0, 16.2, 0, steel, 0, 0, 32 * side))
		build(pieces, door, 1, true)
	end
	build({ Toy.box(66, 1, 1.6, 0, 24, halfZ + 2, steel) })

	-- Pignons ajourés : on voit la charpente depuis la place.
	local slope = math.deg(math.atan2(RIDGE - EAVE, halfX))
	local rafter = halfX / math.cos(math.rad(slope))
	for truss = 0, 5 do
		local z = -halfZ + truss * 22
		local pieces = {
			Toy.box(size.X, 1.4, 1.2, 0, EAVE, z, steel),
			Toy.box(1, RIDGE - EAVE, 1, 0, (RIDGE + EAVE) / 2, z, steel),
			Toy.box(5, 3, 1.8, 0, RIDGE - 0.6, z, steel),
		}
		for _, side in { -1, 1 } do
			table.insert(
				pieces,
				Toy.box(
					rafter + 2,
					1.6,
					1.4,
					side * halfX / 2,
					(RIDGE + EAVE) / 2,
					z,
					beam,
					0,
					0,
					side * -slope
				)
			)
			for web = 1, 3 do
				local x0, x1 = (web - 1) * 19, web * 19
				local rise = (RIDGE - EAVE) * (1 - x1 / halfX)
				table.insert(pieces, Toy.box(0.8, rise, 0.8, side * x1, EAVE + rise / 2, z, steel))
				local length = math.sqrt(19 * 19 + rise * rise)
				table.insert(
					pieces,
					Toy.box(
						length,
						0.7,
						0.7,
						side * (x0 + x1) / 2,
						EAVE + rise / 2,
						z,
						steel,
						0,
						0,
						side * math.deg(math.atan2(rise, 19))
					)
				)
			end
		end
		build(pieces)
	end
	for _, side in { -1, 1 } do
		for _, part in { 0.04, 0.35, 0.68, 0.98 } do
			local y = RIDGE + (EAVE - RIDGE) * part + 1.1
			build({ Toy.box(1, 1, size.Y + 4, side * halfX * part, y, 0, C.wood, 0, 0, side * -slope) })
		end
		-- Toit : des tôles manquent, le soleil et un arbre passent au travers.
		for strip = 0, 3 do
			for row = 0, 4 do
				local gone = (strip * 3 + row * 2 + (if side == 1 then 1 else 0)) % 4 == 0
					or (side == -1 and strip >= 2 and row <= 1)
					or (side == 1 and strip <= 1 and row == 3)
				if not gone then
					local along = (strip + 0.5) / 4
					local loose = if (strip + row) % 5 == 0 then 3 else 0
					build({
						Toy.box(
							rafter / 4 - 0.2,
							0.5,
							21.6,
							side * halfX * along,
							RIDGE + (EAVE - RIDGE) * along + 1.9,
							-halfZ + (row + 0.5) * 22,
							sheets[(strip + row) % 4 + 1],
							0,
							loose,
							side * -slope + loose
						),
					}, nil, 1, true)
				end
			end
		end
	end

	-- Pont roulant jaune : il porte une caisse oubliée.
	build({
		Toy.box(size.X - 6, 1.8, 2.6, 0, 22.4, -22, C.gold),
		Toy.box(size.X - 6, 0.5, 3.2, 0, 23.4, -22, C.goldDark),
		Toy.box(6, 2.6, 5, 16, 21, -22, C.dark),
		Toy.box(0.3, 6, 0.3, 16, 17, -22, C.dark),
		Toy.box(1.6, 1.4, 1.2, 16, 14, -22, C.goldDark),
	})
	build(Toy.crate(), CFrame.new(16, 9.3, -22) * CFrame.Angles(0, math.rad(24), math.rad(5)), 1.1)

	-- Un vrai arbre a poussé dans le coin et crève le toit.
	local trunk = CFrame.new(-halfX + 11, 0, -halfZ + 11)
	build(Toy.tree(C.leaf, C.leafLight), trunk, 2.7)
	build({
		Toy.box(13, 1.8, 2, 4, 0.8, 2, C.woodDark, 0, 25, -6),
		Toy.box(11, 1.6, 2, -1, 0.8, 5, C.woodDark, 0, -70, -6),
	}, trunk)
	blocker(decor, Vector3.new(5, 20, 5), origin * trunk * CFrame.new(0, 10, 0))

	-- Fantaisie : des étoiles pendent de la charpente.
	for index, spot in
		{
			{ -46, 33 },
			{ -24, 11 },
			{ 0, 33 },
			{ 24, 11 },
			{ 46, 33 },
			{ -30, -33 },
			{ 2, -11 },
			{ 38, -33 },
			{ 60, 11 },
		}
	do
		local cord = 5 + (index * 3) % 7
		local tint = ({ C.gold, C.blue, C.pink })[index % 3 + 1]
		local cframe = CFrame.new(spot[1], EAVE - 1.5 - cord, spot[2])
			* CFrame.Angles(0, math.rad(index * 37), 0)
		build(Toy.starLantern(cord, tint), cframe, 1.1)
	end

	-- Lierre qui déborde des murs et de la façade.
	for index, spot in
		{
			{ -62, halfZ + 1.2, 22, 15, 0 },
			{ 41, halfZ + 1.2, 17, 11, 0 },
			{ 66, halfZ + 1.2, 14, 17, 0 },
			{ -30, -halfZ + 1.2, 20, 13, 180 },
			{ 12, -halfZ + 1.2, 22, 15, 180 },
			{ 58, -halfZ + 1.2, 18, 11, 180 },
			{ -halfX + 1.2, -12, 20, 14, 90 },
			{ -halfX + 1.2, 32, 18, 11, 90 },
			{ halfX - 1.2, -6, 24, 15, 90 },
			{ halfX - 1.2, 40, 18, 12, 90 },
		}
	do
		vines(
			CFrame.new(spot[1], 24.6, spot[2]) * CFrame.Angles(0, math.rad(spot[5]), 0),
			spot[3],
			spot[4],
			index
		)
	end
	for index, x in { -52, 50 } do
		vines(CFrame.new(x, EAVE - 0.4, halfZ - 21.2), 11, 7, index + 3)
	end

	-- Matériel le long des murs : les caisses n'apparaissent jamais à moins de 7 studs du bord.
	place("Rack", -14, -halfZ + 4, Toy.rack(C.orange), 1, 180)
	place("Rack", 42, -halfZ + 4, Toy.rack(C.blue), 1, 180)
	place("Rack", halfX - 4, 16, Toy.rack(C.teal), 1, 90)
	place("Rack", -halfX + 4, 24, Toy.rack(C.orange), 1, -90)
	place("Tires", halfX - 4, -halfZ + 5, Toy.tireStack(), 1.3)
	place("Tires", halfX - 4, -halfZ + 11, Toy.tireStack(), 1)
	place("Barrel", halfX - 4, -14, Toy.barrel(C.teal, C.tealDark), 1.2)
	place("Barrel", halfX - 4.4, -18.4, Toy.barrel(C.orange, C.orangeDark), 1)
	place("Chest", -halfX + 4, 6, Toy.toolChest(C.red, C.redDark), 1.3, -90)
	place("Chest", 64, -halfZ + 4, Toy.toolChest(C.blue, C.blueDark), 1.3, 180)
	place("Pallets", -halfX + 5, 46, Toy.pallets(), 1.2, 8)
	place("Pallets", halfX - 5, halfZ - 6, Toy.pallets(), 1.2, 80)
	place("Barrel", -34, halfZ - 4, Toy.barrel(C.pink, C.pinkDark), 1.1)
	place("Tires", 36, halfZ - 4, Toy.tireStack(), 1.2)
	-- Vieille voiture devenue jardinière, devant l'entrée.
	local car = at(-41, 0.1, halfZ + 13, 250)
	prop(decor, "Car", Toy.car(C.teal:Lerp(C.stone, 0.3), C.tealDark), origin * car, 1.15, true)
	for index = -1, 1 do
		detail(
			decor,
			"Bush",
			Toy.bush(if index == 0 then C.leafLight else C.leaf),
			origin * car * at(index * 2, 7, 1 + index, index * 50),
			0.9
		)
		detail(decor, "Flower", Toy.flower(C.pink), origin * car * at(index * 1.8, 4.2, -5, 0), 1.2)
	end
	place("Cone", 12, halfZ + 9, Toy.cone(), 1.2, 20)
	place("Cone", -11, halfZ + 6, Toy.cone(), 1.2, 50)

	-- Chemin depuis la place, mangé par l'herbe, et forêt serrée contre les murs.
	local pathStart, pathEnd = center.Z + halfZ, Config.SpawnPosition.Z - PLAZA_DIAMETER / 2 + 1
	buildPath(decor, "Path", center.X, pathStart, pathEnd, 16)
	for index = 1, 7 do
		local z = pathStart + 4 + index * 5
		local x = (if index % 2 == 0 then 1 else -1) * random(4, 9)
		for _, part in
			Toy.build(decor, { Toy.cyl("Y", random(3, 6), 0.14, x, 0.44, z, C.grass) }, CFrame.new())
		do
			part.CastShadow = false
		end
		addFlowers(decor, x * 1.7, z, 2, 2)
	end
	for z = -halfZ - 4, halfZ, 17 do
		for _, side in { -1, 1 } do
			addTree(decor, side * (halfX + random(7, 11)), center.Z + z, random(1.1, 1.7))
			detail(
				decor,
				"Bush",
				Toy.bush(if random(0, 1) < 0.5 then C.leaf else C.grassSide),
				origin * at(side * (halfX + 3.5), 0, z + 8, random(0, 360)),
				random(1.2, 1.9)
			)
		end
	end
	for x = -60, 60, 24 do
		addTree(decor, x + random(-5, 5), center.Z - halfZ - 9, random(1.3, 1.9))
	end
	for _, side in { -1, 1 } do
		addTree(decor, side * 66, center.Z + halfZ + 9, 1.5)
		addTree(decor, side * 54, center.Z + halfZ + 20, 1.2)
		addTree(decor, side * 29, center.Z + halfZ + 18, 1)
		for index = 0, 3 do
			local x = side * (31 + index * 12)
			detail(decor, "Bush", Toy.bush(C.leaf), origin * at(x, 0, halfZ + 4, index * 60), 1.3)
			detail(decor, "Rock", Toy.rock(), origin * at(x + 5, 0, halfZ + 5, index * 80), 0.9)
			addFlowers(decor, x, center.Z + halfZ + 8, 3, 3)
		end
	end
end

-- Quai et bac de traversée vers l'île 2, au bout de l'avenue.
local function buildHarbor(parent)
	local model = create("Model", parent, { Name = "Harbor" })
	local decor = create("Folder", model, { Name = "Decor" })
	local avenueEnd = FIRST_PLOT_Z + (math.ceil(Config.PlotCount / 2) - 0.5) * (Config.PlotSize + PLOT_GAP)
	buildPath(decor, "HarborPath", 0, avenueEnd + 23, BACK_EDGE - 2, 14)

	-- Le tablier : des planches, sur des pieux.
	local from, to = BACK_EDGE - 4, PIER_END
	local deck = addPart(
		decor,
		"Deck",
		Vector3.new(PIER_HALF * 2, 1, to - from),
		CFrame.new(0, 0.1, (from + to) / 2),
		C.wood
	)
	deck.CastShadow = false
	for z = from + 2, to - 2, 4 do
		addPart(
			decor,
			"Plank",
			Vector3.new(PIER_HALF * 2 - 0.4, 0.1, 3.4),
			CFrame.new(0, 0.62, z),
			C.woodLight
		).CastShadow =
			false
	end
	for z = BACK_EDGE + 8, to, 12 do
		for _, side in { -1, 1 } do
			Toy.build(decor, { Toy.cyl("Y", 1.8, 9, side * PIER_HALF, -2.6, z, C.woodDark) }, CFrame.new())
		end
	end

	-- Garde-corps, ouvert à la passerelle, à droite.
	local boatZ = PIER_END - 22
	local function rail(x, z1, z2)
		local length, middle = z2 - z1, (z1 + z2) / 2
		for z = z1, z2, length / math.ceil(length / 7) do
			Toy.build(decor, {
				Toy.box(0.7, 3.4, 0.7, x, 2.2, z, C.woodDark),
				Toy.box(1, 0.4, 1, x, 4.1, z, C.gold),
			}, CFrame.new())
		end
		addPart(decor, "Rope", Vector3.new(0.35, 0.35, length), CFrame.new(x, 3.2, middle), C.white).CastShadow =
			false
		blocker(decor, Vector3.new(0.6, 30, length), CFrame.new(x, 15, middle))
	end
	rail(-PIER_HALF + 0.4, BACK_EDGE, PIER_END - 0.4)
	rail(PIER_HALF - 0.4, BACK_EDGE, boatZ - 1)
	rail(PIER_HALF - 0.4, boatZ + 5, PIER_END - 0.4)
	Toy.build(
		decor,
		{ Toy.box(PIER_HALF * 2 - 1, 0.35, 0.35, 0, 3.2, PIER_END - 0.4, C.white) },
		CFrame.new()
	)
	blocker(decor, Vector3.new(PIER_HALF * 2, 30, 0.6), CFrame.new(0, 15, PIER_END - 0.4))

	-- Le bac, amarré contre le quai. On ne monte à bord que par la traversée.
	local boatX = PIER_HALF + 10.5
	prop(decor, "Ferry", Toy.ferry(), CFrame.new(boatX, 0.6, boatZ), 1)
	-- La lune du logo, en figure de proue.
	local figurehead = CFrame.new(boatX, 0.2, boatZ - 25.5) * CFrame.Angles(0, math.pi / 2, 0)
	prop(decor, "FerryLogo", Toy.emblem(), figurehead, 0.85)
	blocker(decor, Vector3.new(0.6, 30, 7), CFrame.new(PIER_HALF + 0.2, 15, boatZ + 2))
	Toy.build(decor, {
		Toy.box(4.4, 0.4, 4.6, PIER_HALF + 1.2, 0.8, boatZ + 2, C.woodLight),
		Toy.box(4.4, 0.3, 0.3, PIER_HALF + 1.2, 2.4, boatZ - 0.2, C.woodDark),
		Toy.box(4.4, 0.3, 0.3, PIER_HALF + 1.2, 2.4, boatZ + 4.2, C.woodDark),
	}, CFrame.new())

	-- Lampadaires, marchandises, et des étoiles pour guider le bateau.
	for _, side in { -1, 1 } do
		prop(decor, "Lamp", Toy.lamp(C.blue), at(side * 10.5, 0, BACK_EDGE - 6, side * 90), 1, true)
		addTree(decor, side * 24, BACK_EDGE - 10, 1.2)
		addTree(decor, side * 40, BACK_EDGE - 6, 1.4)
		addFlowers(decor, side * 15, BACK_EDGE - 14, 6, 4)
	end
	prop(decor, "Pallets", Toy.pallets(), at(-4.6, 0.6, PIER_END - 6, 20), 0.7, true)
	prop(decor, "Barrel", Toy.barrel(C.orange, C.orangeDark), at(4.8, 0.6, PIER_END - 4, 0), 0.9, true)
	prop(decor, "Barrel", Toy.barrel(C.pink, C.pinkDark), at(-5.4, 0.6, BACK_EDGE + 6, 0), 0.8, true)

	local gangway =
		addPart(model, "Gangway", Vector3.new(1, 1, 1), CFrame.new(PIER_HALF - 1, 3, boatZ + 2), C.white)
	gangway.Transparency = 1
	gangway.CanCollide = false
	gangway.CanQuery = false
	gangway.CastShadow = false
end

-- Auction house : ancienne usine fermée, retapée. Tout se passe dans l'écran ouvert depuis la porte.
local function buildAuctionHouse(parent)
	local model = create("Model", parent, { Name = "AuctionHouse" })
	local decor = create("Folder", model, { Name = "Decor" })
	-- Repère local : -Z = la place, X = largeur. Façade à z = -12.
	local position = Vector3.new(HOUSE.x, 0, HOUSE.z)
	local origin = CFrame.lookAt(position, position - Vector3.new(1, 0, 0))
	local brick, brickDark = Color3.fromRGB(236, 178, 160), Color3.fromRGB(216, 150, 138)
	local sheet, sheetRib = C.purple:Lerp(C.wall, 0.6), C.purple:Lerp(C.wall, 0.4)
	local steel, roof = C.stoneDark, C.dark:Lerp(C.stoneDark, 0.45)
	local glass = Color3.fromRGB(255, 200, 100)
	Style.skin(M.Brick, { brick, brickDark })
	Style.skin(M.Metal, { sheet, sheetRib, roof })
	local function decorate(pieces, cframe, scale, collide)
		return Toy.build(decor, pieces, origin * (cframe or CFrame.new()), scale, collide)
	end
	local function marker(name, size, cframe)
		local part = addPart(model, name, size, origin * cframe, C.white)
		part.Transparency = 1
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		return part
	end

	-- Allée depuis la place, dalle et quai de chargement en trois marches.
	buildPath(decor, "HousePath", HOUSE.z, 29, HOUSE.x - 27, 16, true)
	decorate(Toy.rounded("Y", 72, 0.7, 58, 5, 0, 0.1, 0, C.stoneDark), nil, 1, true)
	decorate(Toy.rounded("Y", 70, 0.8, 56, 4.4, 0, 0.16, 0, CONCRETE), nil, 1, true)
	for step = 0, 2 do
		local depth = 13 - step * 2.4
		local y = 0.9 + step * 0.8
		local tint = if step == 1 then C.stone else CONCRETE_ALT
		decorate({ Toy.box(44 - step * 2, 0.8, depth, 0, y, -12 - depth / 2, tint) }, nil, 1, true)
	end
	decorate(hazard(40, 0.5, 0.3), CFrame.new(0, 2.7, -20.3))

	-- Halle de brique au centre, ailes de tôle plus basses.
	decorate({
		Toy.box(44, 26, 36, 0, 13, 6, brick),
		Toy.box(44.8, 3, 36.8, 0, 1.9, 6, C.stone),
		Toy.box(45, 1.2, 37, 0, 26, 6, steel),
		Toy.box(64, 19, 30, 0, 9.5, 8, sheet),
		Toy.box(64.8, 3, 30.8, 0, 1.9, 8, C.stone),
		Toy.box(65, 1.2, 31, 0, 19.2, 8, steel),
	}, nil, 1, true)
	for _, side in { -1, 1 } do
		for rib = 0, 2 do
			decorate({ Toy.box(1.2, 16, 1, side * (23.6 + rib * 3.6), 11, -7, sheetRib) })
		end
		for rib = -3, 3 do
			decorate({ Toy.box(1, 16, 1.4, side * 32, 11, 8 + rib * 4, sheetRib) })
		end
		-- Quelques briques plus foncées, et les poteaux d'angle.
		for index = 1, 7 do
			local x, y = side * random(8.5, 19), random(5, 24)
			decorate({ Toy.box(2.4, 0.9, 0.4, x, y, -12.1, brickDark) })
		end
		decorate({ Toy.box(1.8, 26, 1.8, side * 21.6, 13, -11.9, steel) }, nil, 1, true)
	end

	-- Toit en dents de scie, la silhouette d'une usine : verrières d'un côté, tôle de l'autre.
	for tooth = -1, 1 do
		local x = tooth * 14.6
		decorate({
			Toy.wedge(36, 7.5, 14.6, x, 30.2, 6, brick, 90),
			Toy.neon(Toy.box(0.4, 5.6, 32, x + 7.35, 30.2, 6, glass)),
		}, nil, 1, true)
		local angle = math.deg(math.atan2(7.5, 14.6))
		decorate({ Toy.box(17, 0.8, 38, x - 0.2, 30.7, 6, roof, 0, 0, angle) })
		for mullion = -2, 2 do
			decorate({ Toy.box(0.7, 6, 0.6, x + 7.4, 30.2, 6 + mullion * 6.4, steel) })
		end
	end
	-- Cheminée rayée d'un côté, citerne de l'autre.
	decorate({
		Toy.cyl("Y", 6, 22, 27, 30, 16, brick),
		Toy.cyl("Y", 6.5, 2.4, 27, 34, 16, C.white),
		Toy.cyl("Y", 6.5, 2.4, 27, 39, 16, C.pink),
		Toy.cyl("Y", 7, 1, 27, 41.4, 16, steel),
		Toy.cyl("Y", 9, 8, -27, 29.5, 14, C.teal),
		Toy.cyl("Y", 9.6, 0.8, -27, 26.5, 14, C.tealDark),
		Toy.cyl("Y", 9.6, 0.8, -27, 32.4, 14, C.tealDark),
		Toy.cyl("Y", 6, 1.4, -27, 34, 14, C.tealDark),
	}, nil, 1, true)
	for _, x in { -30, -24 } do
		for _, z in { 11, 17 } do
			decorate({ Toy.box(0.8, 7, 0.8, x, 22.6, z, steel) })
		end
	end

	-- Auvent du quai : quatre poteaux d'acier, une poutre en treillis et une tôle.
	for _, x in { -18.5, -9.5, 9.5, 18.5 } do
		decorate({
			Toy.box(2, 16, 0.5, x, 11, -18.8, C.purpleDark),
			Toy.box(2, 16, 0.5, x, 11, -17.2, C.purpleDark),
			Toy.box(0.7, 16, 1.2, x, 11, -18, steel),
			Toy.box(3, 1.2, 3, x, 3.2, -18, C.stone),
		}, nil, 1, true)
	end
	decorate({ Toy.box(42, 0.7, 10, 0, 19.3, -16.5, roof, -8) }, nil, 1, true)
	decorate(Toy.rounded("Z", 41, 6, 1.2, 1.4, 0, 22.6, -19.4, C.dark), nil, 1, true)
	decorate(Toy.rounded("Z", 40, 5, 1.6, 1.1, 0, 22.6, -19.4, C.purpleDark))
	local sign = addPart(
		decor,
		"HouseSign",
		Vector3.new(36, 4, 0.2),
		origin * CFrame.new(0, 22.6, -20.35),
		C.purpleDark
	)
	sign.CastShadow = false
	addText(sign, "AUCTION HOUSE").TextColor3 = C.goldLight

	-- Verrières d'atelier, éclairées de l'intérieur.
	local function window(x, y, z, width, height)
		decorate({
			Toy.box(width + 1, height + 1, 0.4, x, y, z, steel),
			Toy.neon(Toy.box(width, height, 0.5, x, y, z - 0.1, glass)),
			Toy.box(0.3, height, 0.6, x - width / 6, y, z - 0.15, steel),
			Toy.box(0.3, height, 0.6, x + width / 6, y, z - 0.15, steel),
			Toy.box(width, 0.3, 0.6, x, y, z - 0.15, steel),
			Toy.box(width + 2, 0.6, 1.2, x, y - height / 2 - 0.5, z - 0.3, C.stone),
		})
	end
	for _, side in { -1, 1 } do
		window(side * 27, 12.5, -7.6, 6, 6)
		window(side * 14.4, 10.6, -12.1, 6.4, 8)
	end

	-- Rideau de fer rouge frappé d'une étoile.
	decorate({
		Toy.box(13.4, 14, 0.6, 0, 9.8, -12.2, C.gold),
		Toy.cyl("X", 2.4, 13.4, 0, 16.8, -12.8, steel),
	})
	for slat = 0, 5 do
		local tint = if slat % 2 == 0 then C.red else C.redDark
		decorate({ Toy.box(11.6, 2.1, 0.9, 0, 3.9 + slat * 2.1, -12.3, tint) })
	end
	decorate(Toy.star(3, 0.5, 0, 9.4, -12.9, C.goldLight))
	for _, side in { -1, 1 } do
		decorate(Toy.lamp(C.gold), CFrame.new(side * 20.5, 0.5, -24), 1, true)
	end
	-- Conteneurs et matériel sur la cour.
	decorate(Toy.container(C.teal), CFrame.new(-29, 0.5, -16.5), 0.9, true)
	decorate(Toy.container(C.orange), CFrame.new(29, 0.5, -16.5), 0.9, true)
	decorate(Toy.pallets(), CFrame.new(29, 8.8, -17) * CFrame.Angles(0, 0.3, 0), 1)
	decorate(Toy.barrel(C.pink, C.pinkDark), CFrame.new(-21.8, 0.5, -23), 0.9, true)
	decorate(Toy.ivy(12, 9, 2), CFrame.new(28, 19.6, -7.8))

	-- Le seul compteur de l'île : un tableau géant sur un échafaudage, au-dessus du toit.
	for _, x in { -14, 14 } do
		decorate({
			Toy.box(1.2, 18, 1.2, x, 35, -9, steel),
			Toy.box(1.2, 16, 1.2, x, 33.5, -2, steel),
			Toy.box(0.7, 0.7, 14, x, 34, -5.5, steel, 58),
			Toy.box(1, 1, 8, x, 41, -5.5, steel),
		})
	end
	decorate(Toy.rounded("Z", 40, 14, 1.6, 2.4, 0, 43, -10.4, C.dark), nil, 1, true)
	decorate(Toy.rounded("Z", 38, 12, 2, 2, 0, 43, -10.4, C.gold))
	decorate(Toy.rounded("Z", 36.4, 10.4, 2.4, 1.6, 0, 43, -10.4, C.ink))
	decorate(Toy.star(3.4, 1.4, 0, 51, -10.4, C.gold))
	local screen =
		addPart(model, "Screen", Vector3.new(34, 9.6, 0.2), origin * CFrame.new(0, 43, -11.75), C.ink)
	screen.CastShadow = false
	addText(screen, "15:00").TextColor3 = C.goldLight

	-- Repères pour les scripts : la porte, l'état des ventes et l'arrivée de la téléportation.
	marker("Door", Vector3.new(1, 1, 1), CFrame.new(0, 6, -14))
	for index = 1, Config.ContainerCount do
		create("Configuration", model, { Name = `Container{index}` })
	end
	marker("Arrival", Vector3.new(1, 1, 1), CFrame.new(0, 4, -26) * CFrame.Angles(0, math.pi, 0))
end

local map = create("Folder", nil, { Name = "Map" })
buildGround(map)
buildPlaza(map)
buildEgg(map)
buildPlots(map)
buildAuctionHouse(map)
buildHarbor(map)
local zones = create("Folder", map, { Name = "Zones" })
for zoneId, zone in Config.Zones do
	buildZone(zones, zoneId, zone)
end
create("Folder", map, { Name = "Crates" })

-- Fluidité : seules les grosses pièces projettent une ombre, et le décor traversable est ignoré des rayons.
-- Une pièce fine (moins de 1 stud sur deux axes) n'a pas d'ombre utile non plus.
local function shades(size)
	local long = math.max(size.X, size.Y, size.Z)
	local short = math.min(size.X, size.Y, size.Z)
	return long >= 6 and size.X + size.Y + size.Z - long - short >= 1.5
end
-- Un arbre : l'ombre de ses quatre plus gros blocs suffit. Les collines du bord n'en ont pas.
for _, model in map:GetDescendants() do
	if model:IsA("Model") and (model.Name == "Tree" or model.Name == "Hill") then
		local parts = model:GetChildren()
		table.sort(parts, function(a, b)
			return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
		end)
		for index, part in parts do
			part.CastShadow = model.Name == "Tree" and index <= 4
		end
	end
end
for _, part in map:GetDescendants() do
	if part:IsA("BasePart") then
		if not shades(part.Size) then
			part.CastShadow = false
		end
		if not part.CanCollide then
			part.CanQuery = false
		end
	end
end

-- Décor lointain : rangé par blocs que chaque client retire quand ils sont loin (Controllers/Culling).
-- Seulement ce qu'on ne distingue plus à cette distance : plantes, cailloux, aménagement des boutiques.
local CELL = 48
local culled = create("Folder", map, { Name = "Culled" })
local cells = {}
local function cull(instance, position)
	local x, z = math.floor(position.X / CELL), math.floor(position.Z / CELL)
	local name = `{x}_{z}`
	local cell = cells[name]
	if not cell then
		cell = create("Model", culled, { Name = name })
		cell:SetAttribute("Center", Vector3.new((x + 0.5) * CELL, 0, (z + 0.5) * CELL))
		cells[name] = cell
	end
	instance.Parent = cell
end
local SMALL = { Flower = true, Bush = true, Rock = true }
for _, instance in map:GetDescendants() do
	if instance:IsA("Model") and SMALL[instance.Name] then
		cull(instance, instance:GetChildren()[1].CFrame.Position)
	end
end
for _, plot in map.Plots:GetChildren() do
	for _, part in plot.Decor:GetChildren() do
		if part:IsA("BasePart") and math.max(part.Size.X, part.Size.Y, part.Size.Z) < 7 then
			cull(part, part.CFrame.Position)
		end
	end
end

fs.writeDir("assets")
fs.writeFile("assets/Map.rbxm", roblox.serializeModel({ map }))
local count = 0
for _, instance in map:GetDescendants() do
	if instance:IsA("BasePart") then
		count += 1
	end
end
print(`assets/Map.rbxm généré ({count} pièces)`)
