-- Génère assets/Map.rbxm : la carte visible dans Studio avant de lancer le jeu.
-- Attention : relancer ce script écrase les retouches faites à la main dans ce fichier.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local load = require("./load-shared")

local Instance = roblox.Instance
local Vector2, Vector3, CFrame = roblox.Vector2, roblox.Vector3, roblox.CFrame
local Color3, UDim2, Enum = roblox.Color3, roblox.UDim2, roblox.Enum

local Config = load("Config")

local AVENUE_HALF_WIDTH = 16
local PLOT_GAP = 12
local FIRST_PLOT_Z = 60
local GROUND_SIZE = Vector3.new(300, 4, 540)
local GROUND_CENTER = Vector3.new(0, -2, 60)

local COLORS = {
	grass = Color3.fromRGB(106, 158, 84),
	road = Color3.fromRGB(88, 90, 98),
	plaza = Color3.fromRGB(196, 186, 168),
	plotFloor = Color3.fromRGB(168, 148, 124),
	shopFloor = Color3.fromRGB(150, 108, 72),
	wall = Color3.fromRGB(226, 206, 170),
	trim = Color3.fromRGB(176, 60, 52),
	glass = Color3.fromRGB(180, 220, 236),
	counter = Color3.fromRGB(104, 70, 44),
	pedestal = Color3.fromRGB(240, 240, 236),
	zoneFloor = Color3.fromRGB(122, 118, 112),
	fence = Color3.fromRGB(84, 74, 66),
	claim = Color3.fromRGB(80, 210, 100),
}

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

local function addSign(part, text)
	local gui = create("SurfaceGui", part, {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
	})
	create("TextLabel", gui, {
		Name = "Label",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = roblox.Font.fromEnum(Enum.Font.GothamBold),
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		Text = text,
	})
end

local function buildGround(parent)
	addPart(parent, "Ground", GROUND_SIZE, CFrame.new(GROUND_CENTER), COLORS.grass, Enum.Material.Grass)

	-- Murs invisibles pour ne pas tomber de la carte.
	local halfX, halfZ = GROUND_SIZE.X / 2, GROUND_SIZE.Z / 2
	local function border(size, offset)
		local wall = addPart(parent, "Border", size, CFrame.new(GROUND_CENTER + offset), COLORS.grass)
		wall.Transparency = 1
	end
	for _, side in { -1, 1 } do
		border(Vector3.new(2, 60, GROUND_SIZE.Z), Vector3.new(side * halfX, 30, 0))
		border(Vector3.new(GROUND_SIZE.X, 60, 2), Vector3.new(0, 30, side * halfZ))
	end
end

local function buildPlaza(parent)
	local spawnPosition = Config.SpawnPosition
	addPart(
		parent,
		"Plaza",
		Vector3.new(56, 0.4, 56),
		CFrame.new(spawnPosition + Vector3.new(0, 0.2, 0)),
		COLORS.plaza,
		Enum.Material.Cobblestone
	)
	local pad = addPart(
		parent,
		"MainSpawn",
		Vector3.new(14, 0.4, 14),
		CFrame.new(spawnPosition + Vector3.new(0, 0.6, 0)),
		COLORS.trim,
		nil,
		"SpawnLocation"
	)
	pad.Neutral = true
	pad.Duration = 0
end

local function buildPlot(parent, index, origin)
	local model = create("Model", parent, { Name = `Plot{index}` })
	local size = Config.PlotSize

	local function add(name, partSize, position, color, material)
		return addPart(model, name, partSize, origin * CFrame.new(position), color, material)
	end

	-- Repère local : -Z = avenue, +Z = fond. Boutique : X -20..20, Z -6..20.
	add(
		"Floor",
		Vector3.new(size, 0.4, size),
		Vector3.new(0, 0.2, 0),
		COLORS.plotFloor,
		Enum.Material.Concrete
	)
	add(
		"ShopFloor",
		Vector3.new(40, 0.2, 26),
		Vector3.new(0, 0.5, 7),
		COLORS.shopFloor,
		Enum.Material.WoodPlanks
	)
	add("BackWall", Vector3.new(40, 13, 1), Vector3.new(0, 6.9, 19.5), COLORS.wall)
	add("LeftWall", Vector3.new(1, 13, 25), Vector3.new(-19.5, 6.9, 6.5), COLORS.wall)
	add("RightWall", Vector3.new(1, 13, 25), Vector3.new(19.5, 6.9, 6.5), COLORS.wall)

	-- Façade : deux vitrines et une entrée de 10 studs au milieu.
	for _, side in { -1, 1 } do
		add("WindowBase", Vector3.new(15, 2, 1), Vector3.new(side * 12.5, 1.4, -5.5), COLORS.trim)
		local glass = add(
			"Window",
			Vector3.new(15, 7, 0.4),
			Vector3.new(side * 12.5, 5.9, -5.5),
			COLORS.glass,
			Enum.Material.Glass
		)
		glass.Transparency = 0.6
	end
	addSign(add("Sign", Vector3.new(40, 4, 1), Vector3.new(0, 11.4, -5.5), COLORS.trim), "Unclaimed")

	add("Counter", Vector3.new(14, 3.4, 3), Vector3.new(0, 2.3, 12), COLORS.counter, Enum.Material.Wood)

	-- Emplacements d'exposition, derrière les vitrines (utilisés à l'étape 2).
	for slot = 1, Config.PedestalsPerPlot do
		local side = if slot % 2 == 1 then -1 else 1
		local depth = math.ceil(slot / 2) - 1
		local pedestal = add(
			`Pedestal{slot}`,
			Vector3.new(4, 2.4, 4),
			Vector3.new(side * 12, 1.8, -1 + depth * 7),
			COLORS.pedestal,
			Enum.Material.Marble
		)
		pedestal:SetAttribute("Slot", slot)
	end

	-- Dalle à toucher pour prendre la parcelle.
	local claim =
		add("ClaimPad", Vector3.new(10, 0.6, 10), Vector3.new(0, 0.7, -15), COLORS.claim, Enum.Material.Neon)
	claim.CanCollide = false
	local billboard = create("BillboardGui", claim, {
		Name = "Billboard",
		Size = UDim2.fromScale(10, 2.5),
		StudsOffsetWorldSpace = Vector3.new(0, 5, 0),
		MaxDistance = 150,
	})
	create("TextLabel", billboard, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = roblox.Font.fromEnum(Enum.Font.GothamBold),
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextScaled = true,
		Text = "CLAIM SHOP",
	})

	-- Point d'arrivée de la téléportation "My Shop", devant l'entrée et tourné vers elle.
	local arrival = addPart(
		model,
		"Arrival",
		Vector3.new(1, 1, 1),
		origin * CFrame.new(0, 4, -15) * CFrame.Angles(0, math.pi, 0),
		COLORS.claim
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
	local avenueLength = rows * step
	addPart(
		parent,
		"Avenue",
		Vector3.new(AVENUE_HALF_WIDTH * 2, 0.3, avenueLength),
		CFrame.new(0, 0.15, FIRST_PLOT_Z - step / 2 + avenueLength / 2),
		COLORS.road,
		Enum.Material.Asphalt
	)

	for index = 1, Config.PlotCount do
		local side = if index % 2 == 1 then -1 else 1
		local row = math.ceil(index / 2) - 1
		local position =
			Vector3.new(side * (AVENUE_HALF_WIDTH + Config.PlotSize / 2), 0, FIRST_PLOT_Z + row * step)
		buildPlot(folder, index, CFrame.lookAt(position, position - Vector3.new(side, 0, 0)))
	end
end

local function buildZone(parent, zoneId, zone)
	local model = create("Model", parent, { Name = zoneId })
	local center, size = zone.center, zone.size
	addPart(
		model,
		"Floor",
		Vector3.new(size.X, 0.4, size.Y),
		CFrame.new(center + Vector3.new(0, 0.2, 0)),
		COLORS.zoneFloor,
		Enum.Material.Concrete
	)

	local function fence(offset, fenceSize)
		local cframe = CFrame.new(center + offset + Vector3.new(0, 3, 0))
		addPart(model, "Fence", fenceSize, cframe, COLORS.fence, Enum.Material.CorrodedMetal)
	end
	local halfX, halfZ = size.X / 2, size.Y / 2
	fence(Vector3.new(0, 0, -halfZ), Vector3.new(size.X, 6, 1))
	fence(Vector3.new(-halfX, 0, 0), Vector3.new(1, 6, size.Y))
	fence(Vector3.new(halfX, 0, 0), Vector3.new(1, 6, size.Y))

	-- Entrée côté place centrale (+Z) avec son portique.
	local gateHalf = 14
	local sideLength = halfX - gateHalf
	for _, side in { -1, 1 } do
		fence(Vector3.new(side * (gateHalf + sideLength / 2), 0, halfZ), Vector3.new(sideLength, 6, 1))
		local cframe = CFrame.new(center + Vector3.new(side * gateHalf, 7, halfZ))
		addPart(model, "GatePost", Vector3.new(2, 14, 2), cframe, COLORS.trim)
	end
	-- La face avant du panneau regarde vers la place (+Z).
	local signCFrame = CFrame.new(center + Vector3.new(0, 13, halfZ)) * CFrame.Angles(0, math.pi, 0)
	addSign(addPart(model, "GateSign", Vector3.new(gateHalf * 2, 5, 1), signCFrame, COLORS.trim), zone.name)

	local pathLength = (Config.SpawnPosition.Z - 28) - (center.Z + halfZ)
	if pathLength > 0 then
		local cframe = CFrame.new(center.X, 0.15, center.Z + halfZ + pathLength / 2)
		addPart(model, "Path", Vector3.new(20, 0.3, pathLength), cframe, COLORS.road, Enum.Material.Asphalt)
	end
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
print("assets/Map.rbxm généré")
