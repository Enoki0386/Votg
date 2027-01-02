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
local TILE = 18
local PLAZA_DIAMETER = 60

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
		Material = material or Enum.Material.SmoothPlastic,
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
		else Toy.tree(C.pinkDark:Lerp(C.pink, 0.6), C.pink:Lerp(C.white, 0.25))
	prop(parent, "Tree", pieces, at(x, 0, z, random(0, 360)), scale)
	blocker(parent, Vector3.new(2, 12, 2) * scale, CFrame.new(x, 6 * scale, z))
end

local FLOWERS = { C.pink, C.white, C.gold, C.purple, C.red }
local function addFlowers(parent, x, z, count, spread)
	for _ = 1, math.ceil(count / 2) do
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
		border(Vector3.new(GROUND_SIZE.X, 60, 2), Vector3.new(0, 30, side * halfZ))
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
	for x = -116, 116, 32 do
		local color = greens[math.floor(random(1, 3.999))]
		local size = random(38, 54)
		detail(
			decor,
			"Hill",
			{ Toy.ball(size, 34, size, 0, 0, 0, color) },
			at(x, -1, GROUND_CENTER.Z + halfZ + 6)
		)
		detail(
			decor,
			"Hill",
			{ Toy.ball(size, 42, size, 0, 0, 0, color) },
			at(x, -1, GROUND_CENTER.Z - halfZ - 4)
		)
	end

	for _ = 1, 12 do
		local cframe = at(random(-320, 320), random(130, 190), random(-320, 420), random(0, 360))
		detail(decor, "Cloud", Toy.cloud(), cframe, random(0.8, 1.6))
	end
end

-- Chemin clair bordé d'un liseré, avec des dalles en quinconce. Le long de Z, ou de X si alongX.
local function buildPath(parent, name, center, from, to, width, alongX)
	local length, middle = to - from, (from + to) / 2
	local base = if alongX
		then CFrame.new(middle, 0, center) * CFrame.Angles(0, math.pi / 2, 0)
		else CFrame.new(center, 0, middle)
	addPart(parent, `{name}Curb`, Vector3.new(width + 3, 0.5, length), base * CFrame.new(0, 0.05, 0), C.curb)
	addPart(parent, name, Vector3.new(width, 0.6, length), base * CFrame.new(0, 0.08, 0), C.path)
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
					C.pathAlt
				)
				slab.CastShadow = false
			end
		end
	end
end

-- Arche : deux piliers, un grand panneau et son emblème.
local function buildArch(parent, cframe, halfWidth, text, main, dark, crown)
	local model = create("Model", parent, { Name = "Arch" })
	for _, side in { -1, 1 } do
		Toy.build(model, {
			Toy.cyl("Y", 5, 1.6, 0, 0.8, 0, C.ink),
			Toy.cyl("Y", 3.6, 15, 0, 7.5, 0, C.white),
			Toy.cyl("Y", 3.8, 2, 0, 4, 0, main),
			Toy.cyl("Y", 3.8, 2, 0, 8, 0, main),
			Toy.cyl("Y", 3.8, 2, 0, 12, 0, main),
			Toy.cyl("Y", 4.6, 1, 0, 15.3, 0, dark),
			Toy.ball(4, 4, 4, 0, 17.4, 0, C.gold),
		}, cframe * CFrame.new(side * halfWidth, 0, 0), 1, true)
	end
	local width = halfWidth * 2 - 3
	Toy.build(model, Toy.rounded("Z", width, 7, 1.6, 2, 0, 15, 0, C.ink), cframe)
	Toy.build(model, Toy.rounded("Z", width - 1, 6, 2, 1.7, 0, 15, 0, main), cframe)
	for index, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sign = addPart(
			model,
			"ArchSign",
			Vector3.new(width - 3, 5, 0.2),
			cframe * CFrame.new(0, 15, if index == 1 then -0.95 else 0.95),
			main
		)
		sign.CastShadow = false
		addText(sign, text, face)
	end
	crown(model, cframe * CFrame.new(0, 18.2, 0))
end

local function buildPlaza(parent)
	local decor = create("Folder", parent, { Name = "PlazaDecor" })
	local origin = CFrame.new(Config.SpawnPosition)
	local d = PLAZA_DIAMETER
	Toy.build(decor, {
		Toy.cyl("Y", d + 3, 0.7, 0, 0.1, 0, C.curb),
		Toy.cyl("Y", d, 0.8, 0, 0.14, 0, C.path),
		Toy.cyl("Y", d - 14, 0.1, 0, 0.56, 0, C.pathAlt),
		Toy.cyl("Y", d - 26, 0.1, 0, 0.6, 0, C.path),
		Toy.cyl("Y", 18, 0.3, 0, 0.64, 0, C.goldDark),
		Toy.cyl("Y", 16, 0.36, 0, 0.66, 0, C.gold),
		Toy.cyl("Y", 12, 0.4, 0, 0.68, 0, C.goldLight),
	}, origin, 1, true)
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

	-- Deux fontaines à l'emblème, de part et d'autre du point d'arrivée.
	for _, side in { -1, 1 } do
		prop(decor, "Fountain", Toy.plazaIcon(), origin * CFrame.new(side * 20, 0.5, 0), 2.1, true)
		for _, z in { -17, 17 } do
			prop(decor, "Lamp", Toy.lamp(C.pink), origin * CFrame.new(side * 14, 0.5, z), 1, true)
			local bench = {
				Toy.box(6, 0.6, 2, 0, 1.7, 0, C.woodLight),
				Toy.box(6, 2.2, 0.5, 0, 2.9, 1, C.wood, 10),
				Toy.box(0.7, 1.6, 1.8, -2.3, 0.8, 0, C.ink),
				Toy.box(0.7, 1.6, 1.8, 2.3, 0.8, 0, C.ink),
			}
			local position = Vector3.new(side * 23, 0.5, z * 0.72)
			prop(decor, "Bench", bench, origin * CFrame.lookAt(position, Vector3.new(0, 0.5, 0)), 1, true)
		end
		addTree(decor, side * 38, 22, 1.1)
		addTree(decor, side * 40, -20, 1.2)
		addTree(decor, side * 54, 4, 1.35)
		if side == -1 then
			addFlowers(decor, side * 42, 2, 9, 7)
			detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 36, 0, -8, 40), 1.4)
			detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 36, 0, 10, 80), 1.2)
		end
	end
	buildArch(decor, CFrame.new(0, 0, 27), 18, "PAWN STREET", C.pink, C.pinkDark, function(model, cframe)
		Toy.build(model, Toy.emblem(), cframe, 1.25)
	end)
end

local function buildPlot(parent, index, origin)
	local model = create("Model", parent, { Name = `Plot{index}` })
	local decor = create("Folder", model, { Name = "Decor" })
	local size = Config.PlotSize
	local main, dark = Style.Shops[index][1], Style.Shops[index][2]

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
		table.insert(awning, Toy.box(6.1, 0.45, 6.6, (index - 5) * 6.1, 16.6, -12.8, color, -24))
	end
	for _, x in { -27, -7.4, 7.4, 27 } do
		table.insert(awning, Toy.box(0.5, 0.5, 6.4, x, 14.3, -12.2, steelDark, 32))
	end
	decorate(awning, nil, 1, true)

	-- Enseigne de bois cerclée d'acier, puis l'emblème.
	decorate(Toy.rounded("Z", 37, 6.8, 1.2, 1.4, 0, 22, -11, C.dark), nil, 1, true)
	decorate(Toy.rounded("Z", 36, 5.8, 1.6, 1.1, 0, 22, -11, main))
	decorate({
		Toy.box(0.6, 5, 0.6, -13, 20, -10.2, steelDark),
		Toy.box(0.6, 5, 0.6, 13, 20, -10.2, steelDark),
	})
	local sign = add("Sign", Vector3.new(34, 4.8, 0.2), Vector3.new(0, 22, -11.9), main)
	sign.CastShadow = false
	addText(sign, "For Rent")
	decorate(Toy.emblem(), CFrame.new(0, 25.6, -10.6), 1.1)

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

	for index = 1, Config.PlotCount do
		local side = if index % 2 == 1 then -1 else 1
		local row = math.ceil(index / 2) - 1
		local position =
			Vector3.new(side * (AVENUE_HALF_WIDTH + Config.PlotSize / 2), 0, FIRST_PLOT_Z + row * step)
		buildPlot(folder, index, CFrame.lookAt(position, position - Vector3.new(side, 0, 0)))
		-- Entre deux boutiques : un arbre et des fleurs.
		local gapZ = position.Z + step / 2
		addTree(street, side * 32, gapZ, 0.85)
		addTree(street, side * 64, gapZ, 1)
		addFlowers(street, side * 48, gapZ, 5, 3)
	end

	-- Fin de l'avenue : l'emblème géant.
	prop(street, "EndPlaza", {
		Toy.cyl("Y", 30, 0.7, 0, 0.1, 0, C.curb),
		Toy.cyl("Y", 27, 0.8, 0, 0.14, 0, C.path),
		Toy.cyl("Y", 14, 2, 0, 1, 0, C.pinkDark),
		Toy.cyl("Y", 12, 2, 0, 2, 0, C.pink),
	}, CFrame.new(0, 0, avenueEnd + 10), 1, true)
	prop(street, "Emblem", Toy.emblem(), CFrame.new(0, 3, avenueEnd + 10), 3.6)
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

local function buildZone(parent, zoneId, zone)
	local model = create("Model", parent, { Name = zoneId })
	local decor = create("Folder", model, { Name = "Decor" })
	local center, size = zone.center, zone.size
	local halfX, halfZ = size.X / 2, size.Y / 2
	local origin = CFrame.new(center)
	local brick, brickDark = C.stone:Lerp(C.orange, 0.35), C.stoneDark:Lerp(C.orangeDark, 0.4)

	addPart(
		model,
		"Floor",
		Vector3.new(size.X, 0.4, size.Y),
		CFrame.new(center + Vector3.new(0, 0.2, 0)),
		C.stone
	)
	local columns, rows = 11, 9
	for column = 0, columns - 1 do
		for row = 0, rows - 1 do
			if (column + row) % 2 == 0 then
				local tile = addPart(
					decor,
					"FloorTile",
					Vector3.new(size.X / columns, 0.1, size.Y / rows),
					origin
						* CFrame.new(
							-halfX + (column + 0.5) * size.X / columns,
							0.37,
							-halfZ + (row + 0.5) * size.Y / rows
						),
					C.stone:Lerp(C.stoneDark, 0.18)
				)
				tile.CastShadow = false
			end
		end
	end

	-- Muret de briques coiffé d'une bande de danger.
	local function fence(offset, length, degrees)
		local cframe = CFrame.new(center + offset) * CFrame.Angles(0, math.rad(degrees), 0)
		addPart(model, "Fence", Vector3.new(length, 6, 1.6), cframe * CFrame.new(0, 3, 0), brick)
		Toy.build(decor, { Toy.box(length + 0.4, 1, 2.2, 0, 0.9, 0, brickDark) }, cframe)
		Toy.build(decor, hazard(length + 0.4, 1, 2.2), cframe * CFrame.new(0, 6.3, 0))
		for brickIndex = 1, math.floor(length / 6) do
			local x = random(-length / 2 + 2, length / 2 - 2)
			local y = 2 + (brickIndex % 3) * 1.3
			for _, part in Toy.build(decor, { Toy.box(2.4, 0.9, 1.8, x, y, 0, brickDark) }, cframe) do
				part.CastShadow = false
			end
		end
	end
	fence(Vector3.new(0, 0, -halfZ), size.X, 0)
	fence(Vector3.new(-halfX, 0, 0), size.Y, 90)
	fence(Vector3.new(halfX, 0, 0), size.Y, 90)

	-- Entrée côté place centrale (+Z), avec la même arche que l'avenue.
	local gateHalf = 14
	local sideLength = halfX - gateHalf
	for _, side in { -1, 1 } do
		fence(Vector3.new(side * (gateHalf + sideLength / 2), 0, halfZ), sideLength, 0)
	end
	buildArch(
		decor,
		CFrame.new(center + Vector3.new(0, 0, halfZ)),
		gateHalf + 1,
		zone.name,
		C.orange,
		C.orangeDark,
		function(model, cframe)
			Toy.build(model, Toy.Items.old_tire(), cframe, 1.5)
		end
	)
	buildPath(decor, "Path", center.X, center.Z + halfZ, Config.SpawnPosition.Z - PLAZA_DIAMETER / 2 + 1, 16)

	-- Le garage lui-même, en fond de zone : trois portes sectionnelles et un toit rond.
	local back = origin * CFrame.new(0, 0, -halfZ - 13) * CFrame.Angles(0, math.pi, 0)
	Toy.build(decor, {
		Toy.box(92, 24, 22, 0, 12, 0, brick),
		Toy.box(94, 3, 24, 0, 1.5, 0, brickDark),
		Toy.box(95, 2.4, 25, 0, 24, 0, C.orange),
		Toy.box(96, 0.8, 26, 0, 25.5, 0, C.white),
	}, back)
	for bay = -1, 1 do
		local pieces = {
			Toy.box(23, 17, 1, bay * 29, 8.5, -11.3, C.white),
			Toy.box(20.5, 15.6, 1.4, bay * 29, 7.8, -11.4, C.ink),
		}
		-- La porte du milieu est entrouverte.
		local open = if bay == 0 then 2 else 0
		for slat = open, 4 do
			local color = if slat % 2 == 0 then C.metal else C.stone
			table.insert(pieces, Toy.box(20, 2.9, 1.8, bay * 29, 1.6 + slat * 3.05, -11.4, color))
		end
		Toy.build(decor, pieces, back)
		Toy.build(decor, hazard(23, 1.3, 1.8), back * CFrame.new(bay * 29, 17.6, -11.5))
	end
	Toy.build(decor, Toy.rounded("Z", 46, 9, 2, 2.6, 0, 29, -11, C.ink), back)
	Toy.build(decor, Toy.rounded("Z", 44.6, 7.6, 2.4, 2.2, 0, 29, -11, C.orange), back)
	local sign =
		addPart(decor, "GarageSign", Vector3.new(42, 6.4, 0.2), back * CFrame.new(0, 29, -12.3), C.orange)
	addText(sign, "GARAGE")
	prop(decor, "GiantTire", Toy.Items.old_tire(), back * CFrame.new(-38, 25.6, -4), 3)
	prop(decor, "GiantWrench", Toy.Items.rusty_wrench(), back * CFrame.new(38, 25.4, -4), 3)

	-- Décor le long des murs : les caisses n'apparaissent jamais à moins de 7 studs du bord.
	local function corner(x, z, pieces, scale, degrees)
		prop(decor, "Prop", pieces, origin * at(x, 0.4, z, degrees), scale, true)
	end
	corner(-halfX + 4, -halfZ + 4, Toy.tireStack(), 1.3)
	corner(-halfX + 4, -halfZ + 10.5, Toy.tireStack(), 1)
	corner(halfX - 4, -halfZ + 4, Toy.barrel(C.teal, C.tealDark), 1.3)
	corner(halfX - 3.6, -halfZ + 9, Toy.barrel(C.orange, C.orangeDark), 1.1)
	corner(halfX - 3.6, 6, Toy.tireStack(), 1)
	corner(-halfX + 3.6, 4, Toy.barrel(C.red, C.redDark), 1.15)
	corner(-halfX + 3.4, 8.6, Toy.barrel(C.teal, C.tealDark), 1)
	corner(-halfX + 4, halfZ - 4, Toy.barrel(C.orange, C.orangeDark), 1.2)
	corner(halfX - 4, halfZ - 4, Toy.tireStack(), 1.2)
	-- Voitures garées à l'extérieur, de chaque côté de l'entrée.
	corner(-36, halfZ + 14, Toy.car(C.teal, C.tealDark), 1.15, 205)
	corner(36, halfZ + 14, Toy.car(C.red, C.redDark), 1.15, 160)
	corner(-22, halfZ + 8, Toy.tireStack(), 1)
	corner(22, halfZ + 8, Toy.barrel(C.gold, C.goldDark), 1.1)
end

-- Auction house : théâtre victorien blanc, fermé. Tout se passe dans l'écran ouvert depuis la porte.
local function buildAuctionHouse(parent)
	local model = create("Model", parent, { Name = "AuctionHouse" })
	local decor = create("Folder", model, { Name = "Decor" })
	-- Repère local : -Z = la place, X = largeur. Façade à z = -12.
	local position = Vector3.new(HOUSE.x, 0, HOUSE.z)
	local origin = CFrame.lookAt(position, position - Vector3.new(1, 0, 0))
	local white, shade, roof = Color3.fromRGB(250, 247, 240), Color3.fromRGB(226, 220, 212), C.stoneDark
	local glass = Color3.fromRGB(255, 226, 150)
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

	-- Allée depuis la place, parvis et marches.
	buildPath(decor, "HousePath", HOUSE.z, 29, HOUSE.x - 27, 16, true)
	decorate(Toy.rounded("Y", 72, 0.7, 58, 5, 0, 0.1, 0, C.curb), nil, 1, true)
	decorate(Toy.rounded("Y", 70, 0.8, 56, 4.4, 0, 0.16, 0, C.path), nil, 1, true)
	for step = 0, 2 do
		local depth = 13 - step * 2.4
		decorate(
			{ Toy.box(44 - step * 2, 0.8, depth, 0, 0.9 + step * 0.8, -12 - depth / 2, white) },
			nil,
			1,
			true
		)
	end

	-- Corps du bâtiment, ailes plus basses, soubassement et corniches.
	decorate({
		Toy.box(44, 30, 36, 0, 15, 6, white),
		Toy.box(64, 21, 30, 0, 10.5, 8, white),
		Toy.box(64.8, 2.4, 30.8, 0, 1.6, 8, shade),
		Toy.box(65.4, 1, 31.4, 0, 11.6, 8, shade),
		Toy.box(66, 1.4, 32, 0, 21.4, 8, shade),
		Toy.box(45.6, 1.6, 37.6, 0, 30.4, 6, shade),
		-- Toit mansardé et dôme à l'emblème doré.
		Toy.box(40, 4, 32, 0, 33, 7, roof),
		Toy.box(41, 0.8, 33, 0, 35.2, 7, white),
		Toy.cyl("Y", 17, 5, 0, 37.6, 7, white),
		Toy.cyl("Y", 18.4, 1, 0, 40.4, 7, C.gold),
		Toy.ball(17, 15, 17, 0, 41, 7, roof),
		Toy.cyl("Y", 2.2, 3, 0, 49.4, 7, white),
		Toy.ball(2.6, 2.6, 2.6, 0, 51.6, 7, C.gold),
	}, nil, 1, true)

	-- Portique : six colonnes, entablement et fronton en escalier.
	for index = 1, 6 do
		local x = (index - 3.5) * 7.2
		decorate({
			Toy.box(3.6, 1, 3.6, x, 3.4, -18, shade),
			Toy.cyl("Y", 2.4, 17, x, 12, -18, white),
			Toy.cyl("Y", 3, 0.6, x, 4.2, -18, C.gold),
			Toy.cyl("Y", 3, 0.6, x, 19.6, -18, C.gold),
			Toy.box(3.6, 1.2, 3.6, x, 20.6, -18, shade),
		}, nil, 1, true)
	end
	decorate({
		Toy.box(42, 4.6, 8.4, 0, 23.4, -16, white),
		Toy.box(43.4, 0.9, 9.6, 0, 26, -16, shade),
	}, nil, 1, true)
	for layer = 0, 5 do
		decorate({ Toy.box(41 - layer * 7, 1.2, 7.6, 0, 27 + layer * 1.2, -15.6, white) })
	end
	decorate({
		Toy.cyl("Z", 4.6, 0.6, 0, 29.6, -19.6, C.goldDark),
		Toy.cyl("Z", 3.6, 0.8, 0, 29.6, -19.7, C.goldLight),
	})
	for _, side in { -1, 1 } do
		-- Rampants dorés du fronton, et boules des angles.
		decorate({
			Toy.box(22.5, 0.8, 8.6, side * 10.6, 30.6, -15.8, C.gold, 0, 0, side * -19),
			Toy.ball(2.4, 2.4, 2.4, side * 21, 27.6, -19, C.gold),
			Toy.ball(2.6, 2.6, 2.6, side * 31, 23.4, -6, C.gold),
			Toy.ball(2.6, 2.6, 2.6, side * 31, 23.4, 22, C.gold),
		})
	end

	-- Enseigne sur l'entablement.
	local sign = addPart(
		decor,
		"HouseSign",
		Vector3.new(38, 3.8, 0.2),
		origin * CFrame.new(0, 23.4, -20.35),
		C.purpleDark
	)
	sign.CastShadow = false
	addText(sign, "AUCTION HOUSE").TextColor3 = C.goldLight

	-- Fenêtres hautes en plein cintre : ailes, puis étage derrière les colonnes.
	local function window(x, y, z, width, height)
		decorate({
			Toy.box(width + 1.2, height + 0.6, 0.4, x, y, z, shade),
			Toy.cyl("Z", width + 1.2, 0.4, x, y + height / 2, z, shade),
			Toy.neon(Toy.box(width, height, 0.5, x, y, z - 0.1, glass)),
			Toy.neon(Toy.cyl("Z", width, 0.5, x, y + height / 2, z - 0.1, glass)),
			Toy.box(0.3, height + width / 2, 0.6, x, y + width / 4, z - 0.15, white),
			Toy.box(width, 0.3, 0.6, x, y + height / 2, z - 0.15, white),
			Toy.box(width + 2, 0.6, 1.2, x, y - height / 2 - 0.4, z - 0.3, white),
		})
	end
	for _, side in { -1, 1 } do
		window(side * 27, 6, -7.1, 4.4, 5)
		window(side * 27, 15, -7.1, 4.4, 4)
		window(side * 14.4, 9, -12.1, 4.4, 8)
	end

	-- Grande porte rouge, tapis, et rideaux dorés de part et d'autre.
	decorate({
		Toy.box(13, 13.6, 0.6, 0, 9.6, -12.2, C.gold),
		Toy.box(11.4, 12.8, 0.8, 0, 9.2, -12.3, C.redDark),
		Toy.box(0.3, 12.8, 1, 0, 9.2, -12.35, C.ink),
	})
	for _, side in { -1, 1 } do
		decorate({
			Toy.box(4, 4.6, 1, side * 2.9, 12.4, -12.4, C.red),
			Toy.box(4, 4.6, 1, side * 2.9, 6.6, -12.4, C.red),
			Toy.ball(0.9, 0.9, 0.9, side * 0.9, 9, -13, C.goldLight),
		})
		decorate(Toy.lamp(C.gold), CFrame.new(side * 25, 0.5, -20), 1, true)
	end
	local carpet = decorate({
		Toy.box(8, 0.15, 7, 0, 2.98, -15.6, C.red),
		Toy.box(8, 0.15, 9, 0, 0.62, -29 + 2, C.red),
	})
	for _, part in carpet do
		part.CastShadow = false
	end

	-- Panneau du compte à rebours, au-dessus de la porte.
	decorate(Toy.rounded("Z", 19, 3, 0.5, 0.8, 0, 18.4, -12.4, C.ink))
	local screen =
		addPart(model, "Screen", Vector3.new(18, 2.4, 0.2), origin * CFrame.new(0, 18.4, -12.8), C.purpleDark)
	screen.CastShadow = false
	addText(screen, "NEXT AUCTION").TextColor3 = C.goldLight

	-- Repères pour les scripts : la porte, l'état des ventes et l'arrivée de la téléportation.
	marker("Door", Vector3.new(1, 1, 1), CFrame.new(0, 6, -14))
	for index = 1, Config.ContainerCount do
		create("Configuration", model, { Name = `Container{index}` })
	end
	marker("Arrival", Vector3.new(1, 1, 1), CFrame.new(0, 4, -25) * CFrame.Angles(0, math.pi, 0))
end

local map = create("Folder", nil, { Name = "Map" })
buildGround(map)
buildPlaza(map)
buildPlots(map)
buildAuctionHouse(map)
local zones = create("Folder", map, { Name = "Zones" })
for zoneId, zone in Config.Zones do
	buildZone(zones, zoneId, zone)
end
create("Folder", map, { Name = "Crates" })

-- Fluidité : les petites pièces ne projettent pas d'ombre, et le décor traversable est ignoré des rayons.
for _, part in map:GetDescendants() do
	if part:IsA("BasePart") then
		if math.max(part.Size.X, part.Size.Y, part.Size.Z) < 3 then
			part.CastShadow = false
		end
		if not part.CanCollide then
			part.CanQuery = false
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
