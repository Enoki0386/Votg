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
local FIRST_PLOT_Z = 60
local GROUND_SIZE = Vector3.new(216, 4, 510)
local GROUND_CENTER = Vector3.new(0, -2, 47)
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

local function addTree(parent, x, z, scale)
	local palettes = {
		{ Color3.fromRGB(44, 168, 74), Color3.fromRGB(78, 204, 84) },
		{ Color3.fromRGB(30, 156, 104), Color3.fromRGB(56, 196, 122) },
		{ Color3.fromRGB(240, 96, 156), Color3.fromRGB(255, 146, 190) },
	}
	local roll = random(0, 1)
	local palette = palettes[if roll < 0.55 then 1 elseif roll < 0.86 then 2 else 3]
	prop(parent, "Tree", Toy.tree(palette[1], palette[2]), at(x, 0, z, random(0, 360)), scale)
	blocker(parent, Vector3.new(2, 12, 2) * scale, CFrame.new(x, 6 * scale, z))
end

local FLOWERS = { C.pink, C.white, C.gold, C.purple, C.red }
local function addFlowers(parent, x, z, count, spread)
	for _ = 1, count do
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
	local greens = { C.grassSide, Color3.fromRGB(84, 184, 62), Color3.fromRGB(58, 172, 84) }
	local z = GROUND_CENTER.Z - halfZ + 8
	while z < GROUND_CENTER.Z + halfZ do
		for _, side in { -1, 1 } do
			local width, height = random(34, 50), random(18, 40)
			local color = greens[math.floor(random(1, 3.999))]
			detail(
				decor,
				"Hill",
				{ Toy.ball(width, height, width, 0, 0, 0, color) },
				at(side * (halfX + 6), -1, z, 0)
			)
			addTree(decor, side * random(76, 88), z + random(-8, 8), random(0.9, 1.35))
			if random(0, 1) > 0.4 then
				addTree(decor, side * random(92, 100), z + random(6, 16), random(1.1, 1.5))
			end
			if random(0, 1) > 0.35 then
				detail(
					decor,
					"Bush",
					Toy.bush(greens[3]),
					at(side * random(70, 76), 0, z, random(0, 360)),
					1.3
				)
			end
			if random(0, 1) > 0.6 then
				detail(decor, "Rock", Toy.rock(), at(side * random(70, 84), 0, z + 10, random(0, 360)), 1.2)
			end
			addFlowers(decor, side * random(70, 90), z + 14, 4, 5)
		end
		z += 27
	end
	for x = -100, 100, 32 do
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

	for _ = 1, 16 do
		local cframe = at(random(-320, 320), random(130, 190), random(-320, 420), random(0, 360))
		detail(decor, "Cloud", Toy.cloud(), cframe, random(0.8, 1.6))
	end
end

-- Chemin clair bordé d'un liseré, avec des dalles en quinconce.
local function buildPath(parent, name, centerX, z1, z2, width)
	local length, middle = z2 - z1, (z1 + z2) / 2
	addPart(
		parent,
		`{name}Curb`,
		Vector3.new(width + 3, 0.5, length),
		CFrame.new(centerX, 0.05, middle),
		C.curb
	)
	addPart(parent, name, Vector3.new(width, 0.6, length), CFrame.new(centerX, 0.08, middle), C.path)
	local step, columns = 8, math.floor(width / 8)
	for row = 0, math.floor(length / step) - 1 do
		for column = 0, columns - 1 do
			if (row + column) % 2 == 0 then
				local slab = addPart(
					parent,
					"Slab",
					Vector3.new(step - 0.8, 0.1, step - 0.8),
					CFrame.new(centerX + (column - (columns - 1) / 2) * step, 0.37, z1 + (row + 0.5) * step),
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
				Toy.box(6, 1.4, 0.5, 0, 3.2, 1, C.wood, 10),
				Toy.box(0.7, 1.6, 1.8, -2.3, 0.8, 0, C.ink),
				Toy.box(0.7, 1.6, 1.8, 2.3, 0.8, 0, C.ink),
			}
			local position = Vector3.new(side * 23, 0.5, z * 0.72)
			prop(decor, "Bench", bench, origin * CFrame.lookAt(position, Vector3.new(0, 0.5, 0)), 1, true)
		end
		addTree(decor, side * 38, 22, 1.1)
		addTree(decor, side * 40, -20, 1.2)
		addTree(decor, side * 54, 4, 1.35)
		addFlowers(decor, side * 42, 2, 9, 7)
		detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 36, 0, -8, 40), 1.4)
		detail(decor, "Bush", Toy.bush(C.greenDark), at(side * 36, 0, 10, 80), 1.2)
	end
	buildArch(decor, CFrame.new(0, 0, 27), 18, "PAWN STREET", C.pink, C.pinkDark, function(model, cframe)
		Toy.build(model, Toy.emblem(), cframe, 1.25)
	end)
end

-- Auvent rayé : pans inclinés et festons ronds.
local function awning(width, y, z, main)
	local pieces = {}
	local count = 13
	local stripe = width / count
	for index = 1, count do
		local color = if index % 2 == 1 then main else C.white
		local x = (index - (count + 1) / 2) * stripe
		table.insert(pieces, Toy.box(stripe, 0.5, 6.4, x, y, z, color, -28))
		table.insert(pieces, Toy.cyl("Z", stripe, 0.5, x, y - 1.55, z - 2.75, color))
	end
	return pieces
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

	-- Repère local : -Z = avenue, +Z = fond. Boutique : X -20..20, Z -6..20.
	-- Terrain arrondi, liseré à la couleur de la boutique.
	decorate(Toy.rounded("Y", size + 1, 0.7, size + 1, 5, 0, 0.1, 0, dark), nil, 1, true)
	decorate(Toy.rounded("Y", size - 1, 0.8, size - 1, 4.4, 0, 0.15, 0, C.path), nil, 1, true)
	local floor = add("Floor", Vector3.new(size - 6, 0.8, size - 6), Vector3.new(0, 0.16, 0), C.path)
	floor.CastShadow = false
	-- Parterres devant les vitrines.
	for _, side in { -1, 1 } do
		decorate(Toy.rounded("Y", 13, 0.9, 11, 2, side * 15, 0.25, -14.5, C.curb), nil, 1, true)
		decorate(Toy.rounded("Y", 12, 1, 10, 1.8, side * 15, 0.28, -14.5, C.grass), nil, 1, true)
		detail(decor, "Bush", Toy.bush(C.greenDark), origin * at(side * 15, 0.7, -11.6, 0), 0.95)
		for flower = 1, 5 do
			local color = if flower % 2 == 0 then C.white else main
			local cframe = origin * at(side * 15 + (flower - 3) * 2.2, 0.75, -15.6 - (flower % 2) * 1.6, 0)
			detail(decor, "Flower", Toy.flower(color), cframe, 0.9)
		end
		decorate(Toy.lamp(main), CFrame.new(side * 21, 0.5, -21), 0.85, true)
	end

	-- Sol de boutique en damier.
	add("ShopFloor", Vector3.new(40, 0.3, 26), Vector3.new(0, 0.65, 7), C.white)
	local square = 40 / 8
	for column = 0, 7 do
		for row = 0, 4 do
			if (column + row) % 2 == 0 then
				local tile = addPart(
					decor,
					"FloorTile",
					Vector3.new(square, 0.1, 5.2),
					origin * CFrame.new(-20 + (column + 0.5) * square, 0.78, -6 + (row + 0.5) * 5.2),
					main:Lerp(C.white, 0.72)
				)
				tile.CastShadow = false
			end
		end
	end

	-- Murs clairs, soubassement et corniche à la couleur de la boutique.
	local function wall(name, wallSize, position)
		add(name, wallSize, position, C.wall)
		local base = Vector3.new(wallSize.X + 0.4, 3, wallSize.Z + 0.4)
		local cornice = Vector3.new(wallSize.X + 1, 1.4, wallSize.Z + 1)
		decorate({
			Toy.box(base.X, base.Y, base.Z, position.X, 2, position.Z, main),
			Toy.box(base.X + 0.2, 0.5, base.Z + 0.2, position.X, 3.6, position.Z, C.white),
			Toy.box(cornice.X, cornice.Y, cornice.Z, position.X, 13.9, position.Z, dark),
			Toy.box(cornice.X + 0.4, 0.6, cornice.Z + 0.4, position.X, 14.7, position.Z, C.white),
		})
	end
	wall("BackWall", Vector3.new(40, 13, 1), Vector3.new(0, 6.9, 19.5))
	wall("LeftWall", Vector3.new(1, 13, 25), Vector3.new(-19.5, 6.9, 6.5))
	-- Murs extérieurs : un médaillon doré entre deux fenêtres.
	for _, side in { -1, 1 } do
		local x = side * 20.1
		decorate({
			Toy.cyl("X", 6.6, 0.3, x, 8.6, 7, C.ink),
			Toy.cyl("X", 5.8, 0.5, x, 8.6, 7, C.gold),
			Toy.cyl("X", 4.4, 0.6, x, 8.6, 7, C.goldDark),
			Toy.cyl("X", 4, 0.7, x, 8.6, 7, C.goldLight),
			Toy.box(0.3, 5, 5.6, x, 8.6, 0, C.white),
			Toy.box(0.5, 4, 4.6, x, 8.6, 0, C.blueLight),
			Toy.box(0.3, 5, 5.6, x, 8.6, 14, C.white),
			Toy.box(0.5, 4, 4.6, x, 8.6, 14, C.blueLight),
		})
	end
	wall("RightWall", Vector3.new(1, 13, 25), Vector3.new(19.5, 6.9, 6.5))
	for _, x in { -19.5, 19.5 } do
		for _, z in { -5.5, 19.5 } do
			decorate({
				Toy.cyl("Y", 2.4, 14.6, x, 7.5, z, C.white),
				Toy.cyl("Y", 2.8, 1, x, 1, z, dark),
				Toy.cyl("Y", 3, 1, x, 14.9, z, dark),
				Toy.ball(2.2, 2.2, 2.2, x, 16.2, z, C.gold),
			}, nil, 1, true)
		end
	end

	-- Façade : deux vitrines encadrées et une entrée de 10 studs au milieu.
	for _, side in { -1, 1 } do
		add("WindowBase", Vector3.new(14, 2.4, 1.2), Vector3.new(side * 12, 1.7, -5.5), main)
		decorate({
			Toy.box(14.4, 0.6, 1.9, side * 12, 3.1, -5.5, C.white),
			Toy.box(14, 0.7, 1.2, side * 12, 9.4, -5.5, C.white),
			Toy.box(0.7, 6.4, 1.2, side * 5.4, 6.2, -5.5, C.white),
			Toy.box(0.5, 6.4, 0.7, side * 12, 6.2, -5.5, C.white),
		})
		local glass = add("Window", Vector3.new(14, 6.4, 0.3), Vector3.new(side * 12, 6.2, -5.5), C.blueLight)
		glass.Transparency = 0.72
		glass.CastShadow = false
	end
	-- Solides : la caméra passe ainsi devant au lieu de rester cachée derrière.
	decorate(awning(41, 10.5, -8.4, main), nil, 1, true)

	-- Enseigne arrondie, puis l'emblème.
	decorate(Toy.rounded("Z", 36, 6.4, 1.6, 2.2, 0, 14.2, -5.8, C.ink), nil, 1, true)
	decorate(Toy.rounded("Z", 35, 5.4, 2, 1.9, 0, 14.2, -5.8, main))
	local sign = add("Sign", Vector3.new(33, 4.6, 0.2), Vector3.new(0, 14.2, -6.85), main)
	sign.CastShadow = false
	addText(sign, "For Rent")
	decorate(Toy.emblem(), CFrame.new(0, 17.2, -5.8), 1.15)

	-- Comptoir arrondi et caisse enregistreuse.
	add("Counter", Vector3.new(12, 3.2, 2.6), Vector3.new(0, 2.4, 11.5), main)
	decorate(Toy.rounded("Y", 14, 3.2, 3.4, 1.4, 0, 2.4, 11.5, main), nil, 1, true)
	decorate(Toy.rounded("Y", 15, 0.6, 4.2, 1.6, 0, 4.2, 11.5, C.woodLight), nil, 1, true)
	decorate(Toy.rounded("Y", 14.4, 0.6, 3.8, 1.5, 0, 1, 11.5, dark))
	decorate({
		Toy.box(2.6, 1, 2.2, 4, 5, 11.5, C.ink),
		Toy.box(2.2, 1.1, 1, 4, 5.9, 12, C.ink, -20),
		Toy.neon(Toy.box(1.7, 0.6, 0.2, 4, 6.05, 11.4, C.green, -20)),
		Toy.cyl("Y", 1, 0.2, -4, 4.6, 11, C.gold),
		Toy.cyl("Y", 1, 0.2, -3.9, 4.8, 11.1, C.goldLight),
		Toy.cyl("Y", 1, 0.2, -2.9, 4.6, 11.4, C.gold),
	})

	-- Étagères du fond garnies.
	for _, y in { 6.4, 9.6 } do
		decorate({
			Toy.box(26, 0.5, 2.2, 0, y, 17.9, C.woodLight),
			Toy.box(0.5, 1.2, 1.6, -11, y - 0.7, 18.2, C.woodDark),
			Toy.box(0.5, 1.2, 1.6, 11, y - 0.7, 18.2, C.woodDark),
		})
	end
	local function stock(x, y, color, kind)
		decorate({
			if kind == 1
				then Toy.box(1.8, 1.8, 1.4, x, y + 1.15, 17.9, color)
				elseif kind == 2 then Toy.cyl("Y", 1.4, 2, x, y + 1.25, 17.9, color)
				else Toy.ball(1.7, 1.7, 1.5, x, y + 1.05, 17.9, color),
		})
	end
	local stockColors = { C.gold, C.blue, C.pink, C.teal, C.purple, C.orange }
	for position = 1, 8 do
		local x = (position - 4.5) * 3
		stock(x, 6.4, stockColors[(position + index) % 6 + 1], position % 3)
		stock(x, 9.6, stockColors[(position * 2 + index) % 6 + 1], (position + 1) % 3)
	end

	-- Emplacements d'exposition, derrière les vitrines (utilisés à l'étape 2).
	for slot = 1, Config.PedestalsPerPlot do
		local side = if slot % 2 == 1 then -1 else 1
		local depth = math.ceil(slot / 2) - 1
		local x, z = side * 12, -1 + depth * 7
		local pedestal = add(`Pedestal{slot}`, Vector3.new(3.4, 2.4, 3.4), Vector3.new(x, 2, z), C.white)
		pedestal:SetAttribute("Slot", slot)
		pedestal.Transparency = 1
		decorate({
			Toy.cyl("Y", 5, 0.5, x, 1, z, C.goldDark),
			Toy.cyl("Y", 4.2, 1.9, x, 2, z, C.white),
			Toy.cyl("Y", 4.8, 0.5, x, 3, z, C.gold),
			Toy.cyl("Y", 4, 0.1, x, 3.3, z, C.goldLight),
		}, nil, 1, true)
	end

	-- Dalle à toucher pour prendre la parcelle. ClaimDecor disparaît avec elle.
	local claim = add("ClaimPad", Vector3.new(10, 0.6, 10), Vector3.new(0, 1, -15), C.green)
	claim.CanCollide = false
	claim.Transparency = 1
	local claimDecor = create("Folder", model, { Name = "ClaimDecor" })
	Toy.build(claimDecor, {
		Toy.cyl("Y", 11, 0.5, 0, 0.6, 0, C.white),
		Toy.cyl("Y", 9.8, 0.6, 0, 0.65, 0, C.greenDark),
		Toy.neon(Toy.cyl("Y", 8.2, 0.7, 0, 0.7, 0, C.green)),
	}, origin * CFrame.new(0, 0, -15))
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
		origin * CFrame.new(0, 4, -15) * CFrame.Angles(0, math.pi, 0),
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
		addTree(street, side * 30, gapZ, 0.85)
		addTree(street, side * 54, gapZ, 1)
		addFlowers(street, side * 42, gapZ, 5, 3)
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
	local brick, brickDark = Color3.fromRGB(124, 132, 214), Color3.fromRGB(88, 90, 176)

	addPart(
		model,
		"Floor",
		Vector3.new(size.X, 0.4, size.Y),
		CFrame.new(center + Vector3.new(0, 0.2, 0)),
		Color3.fromRGB(186, 190, 224)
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
					Color3.fromRGB(170, 174, 214)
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

local map = create("Folder", nil, { Name = "Map" })
buildGround(map)
buildPlaza(map)
buildPlots(map)
local zones = create("Folder", map, { Name = "Zones" })
for zoneId, zone in Config.Zones do
	buildZone(zones, zoneId, zone)
end
create("Folder", map, { Name = "Crates" })

fs.writeDir("assets")
fs.writeFile("assets/Map.rbxm", roblox.serializeModel({ map }))
local count = 0
for _, instance in map:GetDescendants() do
	if instance:IsA("BasePart") then
		count += 1
	end
end
print(`assets/Map.rbxm généré ({count} pièces)`)
