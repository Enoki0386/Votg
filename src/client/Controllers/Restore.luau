--!strict
-- Établi, en trois temps : choisir l'action, choisir l'objet, frotter.
-- L'objet est posé en 3D devant la caméra. On le tourne en glissant à côté (ou avec les boutons),
-- on le décrasse en frottant dessus, étape par étape. Le grade de l'établi limite les raretés. Seul le résultat part au serveur, qui vérifie l'ordre et le paiement.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local CardGrid = require(script.Parent.Parent.CardGrid)
local Inventory = require(script.Parent.Parent.Inventory)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

-- Une tache : plusieurs éclaboussures collées à la surface. offset : sa place sur l'objet, face vers l'extérieur.
type Blot = { part: BasePart, size: Vector3, clear: number }
type Spot = { blots: { Blot }, offset: CFrame, health: number }

local C = Style.Color
local SPOT_COUNT = 12
local SPOT_HEALTH = 70 -- pixels à frotter par tache
local BRUSH = 0.11 -- rayon de la brosse, en part de la hauteur de l'écran
local REPLY_TIMEOUT = 3
local FORGIVEN = 0.15 -- part de saleté oubliée sans conséquence : pas de chasse à la dernière tache
local LIFT = 0.5 -- l'objet flotte un peu au-dessus du plateau
local TURN_SPEED = 0.01
local MAX_RUB = 70 -- pixels comptés par image
local SPIN_SPEED = 5 -- radians par seconde, avec les boutons
local LESSON_SPOTS = 3 -- taches à enlever pour la première leçon
local LESSON_TURN = 220 -- pixels à glisser pour la deuxième
-- Ce qu'on enlève à chaque étape : boue, poussière terne, rouille. clear : transparence au départ.
local BLOTS = 6 -- éclaboussures par tache
local BLOT_SPREAD = 0.55
local DIRT = {
	{
		material = Enum.Material.Mud,
		colors = { Color3.fromRGB(104, 70, 46), Color3.fromRGB(82, 56, 40), Color3.fromRGB(126, 90, 60) },
		clear = 0,
	},
	{
		material = Enum.Material.Sand,
		colors = { Color3.fromRGB(150, 146, 140), Color3.fromRGB(122, 120, 118), C.stoneDark },
		clear = 0.3,
	},
	{
		material = Enum.Material.CorrodedMetal,
		colors = { Color3.fromRGB(178, 84, 44), Color3.fromRGB(140, 62, 36), Color3.fromRGB(206, 118, 62) },
		clear = 0.05,
	},
}
-- Cartes d'action : icône et couleur, dans l'ordre de Config.Refinements.
local ACTIONS = {
	{ icon = "drop", colors = { C.blue, C.blueDark } },
	{ icon = "sparkle", colors = { C.purple, C.purpleDark } },
	{ icon = "wrench", colors = { C.orange, C.orangeDark } },
}

local Restore = {}

local busy = false
local carriedUid: string? = nil
local carried: Model? = nil

local function removeCarried()
	carriedUid = nil
	if carried then
		carried:Destroy()
		carried = nil
	end
end

-- Le personnage prend l'objet dans les bras pour l'apporter à l'établi.
function Restore.carry(uid: string)
	removeCarried()
	local item = Inventory.get(uid)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not item or not root or not root:IsA("BasePart") then
		return
	end
	local model = Instance.new("Model")
	model.Name = "CarriedItem"
	for _, part in
		Toy.build(model, Toy.item(item.id, item.level), root.CFrame * CFrame.new(0, -0.6, -2.4), 0.55)
	do
		part.Massless = true
		part.CanQuery = false
		part.Anchored = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	model.Parent = Workspace
	carried = model
	carriedUid = uid
end

-- Un objet est-il en cours de nettoyage ?
function Restore.isBusy(): boolean
	return busy
end

function Restore.isCarrying(): boolean
	return carriedUid ~= nil
end

-- Point de la surface touché par un rayon. Les boules aplaties sont des blocs pour le moteur :
-- on calcule nous-mêmes leur ellipsoïde, pour ne pas poser de tache dans le vide.
local function surfaceHit(model: Model, origin: Vector3, direction: Vector3): (Vector3?, Vector3?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local parts: { Instance } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	for _ = 1, 8 do
		params.FilterDescendantsInstances = parts
		local result = Workspace:Raycast(origin, direction, params)
		if not result then
			return nil, nil
		end
		local part = result.Instance :: BasePart
		if not part:FindFirstChildOfClass("SpecialMesh") then
			return result.Position :: Vector3, result.Normal :: Vector3
		end
		local half = part.Size / 2
		local from = part.CFrame:PointToObjectSpace(origin) / half
		local along = part.CFrame:VectorToObjectSpace(direction) / half
		local a, b, c = along:Dot(along), 2 * from:Dot(along), from:Dot(from) - 1
		local delta = b * b - 4 * a * c
		if delta >= 0 then
			local hit = from + along * ((-b - math.sqrt(delta)) / (2 * a))
			local position: Vector3 = part.CFrame:PointToWorldSpace(hit * half)
			local normal: Vector3 = part.CFrame:VectorToWorldSpace((hit / half).Unit)
			return position, normal
		end
		table.remove(parts, table.find(parts, part) :: number)
	end
	return nil, nil
end

function Restore.start(gui: ScreenGui)
	local bench: BasePart? = nil
	local uid: string? = nil
	local model: Model? = nil
	local tool: Model? = nil
	local bubbles: ParticleEmitter? = nil
	local spots: { Spot } = {}
	local total = 1 -- saleté au début de l'étape
	local center = CFrame.new()
	local rotation = CFrame.new()
	local waiting = false
	local workedLevel = 0 -- niveau de l'objet au début de l'étape
	local scrubHint = ""
	local dragging: ("rub" | "turn")? = nil
	local lastPosition = Vector2.zero
	local pointer: Vector2? = nil -- dernier mouvement pas encore traité
	local connections: { RBXScriptConnection } = {}
	local spin = 0 -- rotation restante demandée par les boutons
	local lesson: ("rub" | "turn")? = nil
	local lessonDone = false
	local lessonCount = 0
	local hiddenParts: { any } = {}
	local close: () -> ()
	local refresh: () -> ()

	-- Choix de l'action puis de l'objet, quand on arrive les mains vides.
	local renderPicker: () -> ()
	local action: number? = nil -- étape choisie
	local picker = Window.new(gui, "Workbench", "wrench", Vector2.new(736, 500), function()
		renderPicker()
	end)
	local function grade(): number
		return math.max(1, Inventory.stat("BenchGrade"))
	end
	-- Grade de l'établi, toujours visible au-dessus des objets.
	local gradeText = Ui.text(picker.well, "", 20, C.goldLight, 2.5)
	gradeText.Position = UDim2.fromOffset(16, 6)
	gradeText.Size = UDim2.new(1, -330, 0, 56)
	gradeText.TextXAlignment = Enum.TextXAlignment.Left
	local upgrade = Ui.button(
		picker.well,
		"",
		UDim2.fromOffset(290, 52),
		{ C.gold, C.goldDark },
		20,
		function()
			Net.get("UpgradeBench"):FireServer()
		end
	)
	upgrade.base.Position = UDim2.new(1, -304, 0, 8)
	local back = Ui.button(
		picker.well,
		"< Back",
		UDim2.fromOffset(110, 52),
		{ C.purple, C.purpleDark },
		22,
		function()
			action = nil
			renderPicker()
		end
	)
	back.base.Position = UDim2.fromOffset(12, 8)
	local list = Ui.frame(picker.well, "List", UDim2.new(1, 0, 1, -66))
	list.Position = UDim2.fromOffset(0, 66)
	local open: (itemUid: string) -> ()
	local grid = CardGrid.new(list, function(entry)
		open(entry.uid)
	end, function(frame, entry)
		local needed = Pricing.benchGrade(entry.item.id)
		Ui.ribbon(frame, if needed > grade() then `Needs grade {needed}` else nil)
	end)
	local empty = Ui.text(list, "", 26)
	empty.Size = UDim2.new(1, -80, 1, 0)
	empty.Position = UDim2.fromOffset(40, 0)

	-- Étape 1 : une grande carte par action. Une action pas encore débloquée est grise, avec un cadenas.
	local actionPage = Ui.frame(picker.well, "Actions", UDim2.new(1, 0, 1, -66))
	actionPage.Position = UDim2.fromOffset(0, 66)
	local renderAction: { () -> () } = {}
	for step, refinement in Config.Refinements do
		local look = ACTIONS[step]
		local plate = Ui.plate(
			actionPage,
			refinement.action,
			UDim2.fromOffset(216, 336),
			look.colors[1],
			look.colors[2],
			22
		)
		plate.base.Position = UDim2.fromOffset(14 + (step - 1) * 228, 2)
		local icon = Ui.picture(plate.face, look.icon, 92)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 16)
		local lock = Ui.picture(plate.face, "lock", 58)
		lock.AnchorPoint = Vector2.new(0.5, 0)
		lock.Position = UDim2.new(0.5, 44, 0, 60)
		lock.ZIndex = 3
		local function line(text: string, y: number, size: number, color: Color3): TextLabel
			local label = Ui.text(plate.face, text, size, color, 3)
			label.Position = UDim2.fromOffset(6, y)
			label.Size = UDim2.new(1, -12, 0, size + 10)
			return label
		end
		line(refinement.action, 114, 34, C.white)
		line(`{Style.Levels[step].name} > {refinement.result}`, 158, 19, C.white)
		line(`+{math.round(refinement.bonus * 100)}% value`, 186, 25, C.goldLight)
		local price = line("", 220, 17, C.white)
		local locked = false
		local button = Ui.button(
			plate.face,
			"",
			UDim2.new(1, -24, 0, 58),
			{ C.green, C.greenDark },
			20,
			function()
				if locked then
					Net.get("UnlockStep"):FireServer()
				else
					action = step
					renderPicker()
				end
			end
		)
		button.base.Position = UDim2.new(0, 12, 1, -70)
		table.insert(renderAction, function()
			local unlocked = math.max(1, Inventory.stat("UnlockedSteps"))
			locked = step > unlocked
			lock.Visible = locked
			plate.face.BackgroundColor3 = if locked then C.stone else look.colors[1]
			plate.base.BackgroundColor3 = if locked then C.stoneDark else look.colors[2]
			local free = Inventory.stat("FreeWashes")
			price.Text = if step == 1 and free > 0
				then `FREE: {free} left`
				else `Costs {math.round(refinement.cost * 100)}% of the base value`
			if locked then
				button.recolor({ C.gold, C.goldDark })
				if step == unlocked + 1 then
					button.set(
						`Unlock: {Format.coins(refinement.unlock)}`,
						Inventory.coins() >= refinement.unlock
					)
				else
					button.set(`Unlock {Config.Refinements[step - 1].action} first`, false)
				end
				return
			end
			local ready = #Inventory.list(function(item)
				return item.listing == nil and item.level == step - 1
			end)
			button.recolor({ C.green, C.greenDark })
			button.set(if ready > 0 then `Choose an item ({ready})` else "No item ready", ready > 0)
		end)
	end

	-- Commandes affichées pendant le nettoyage.
	local panel = Ui.frame(gui, "RestorePanel", UDim2.fromOffset(620, 168), C.dark)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -16)
	panel.Visible = false
	panel.Active = true
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		local bar = gui:FindFirstChild("MenuBar")
		if bar and bar:IsA("Frame") then
			bar.Visible = not panel.Visible
		end
	end)
	Ui.corner(panel, 24)
	Ui.outline(panel, 5)
	Ui.autoScale(panel)
	local title = Ui.text(panel, "", 26)
	title.Size = UDim2.new(1, -20, 0, 32)
	title.Position = UDim2.fromOffset(10, 8)
	local hint = Ui.text(panel, "", 19, C.goldLight, 2.5)
	hint.Size = UDim2.new(1, -20, 0, 26)
	hint.Position = UDim2.fromOffset(10, 40)
	local bar = Ui.frame(panel, "Progress", UDim2.new(1, -60, 0, 22), C.ink)
	bar.Position = UDim2.fromOffset(30, 72)
	Ui.corner(bar, 11)
	local fill = Ui.frame(bar, "Fill", UDim2.fromScale(0, 1), C.green)
	Ui.corner(fill, 11)
	-- Bouton principal hors nettoyage : améliorer l'établi, débloquer l'étape, ou passer à la suivante.
	local mode: "grade" | "step" | "next" = "step"
	local resting = false -- étape finie : on montre le résultat avant d'enchaîner
	local unlock = Ui.button(panel, "", UDim2.fromOffset(330, 54), { C.gold, C.goldDark }, 21, function()
		if mode == "next" then
			resting = false
			refresh()
		else
			Net.get(if mode == "grade" then "UpgradeBench" else "UnlockStep"):FireServer()
		end
	end)
	unlock.base.Position = UDim2.fromOffset(30, 104)
	local done = Ui.button(panel, "Back", UDim2.fromOffset(180, 54), { C.red, C.redDark }, 25, function()
		close()
		-- Retour à la liste, ou aux actions s'il ne reste rien à faire dans celle-ci.
		local step = action
		if
			step
			and #Inventory.list(function(item)
					return item.listing == nil and item.level == step - 1
				end)
				== 0
		then
			action = nil
		end
		picker.open()
	end)
	done.base.Position = UDim2.fromOffset(410, 104)

	-- Tourner sans glisser : un quart de tour par appui.
	local purple = { C.purple, C.purpleDark }
	local turnLeft = Ui.button(panel, "< Turn", UDim2.fromOffset(150, 54), purple, 23, function()
		spin = -math.pi / 2
	end)
	turnLeft.base.Position = UDim2.fromOffset(30, 104)
	local turnRight = Ui.button(panel, "Turn >", UDim2.fromOffset(150, 54), purple, 23, function()
		spin = math.pi / 2
	end)
	turnRight.base.Position = UDim2.fromOffset(190, 104)
	local function setTurnButtons(visible: boolean)
		turnLeft.base.Visible = visible
		turnRight.base.Visible = visible
	end

	-- Leçon du premier nettoyage : un gant montre le geste, et on avance quand le joueur l'a fait.
	local lessonBox = Ui.frame(gui, "Lesson", UDim2.fromOffset(640, 96), C.ink)
	lessonBox.AnchorPoint = Vector2.new(0.5, 0)
	lessonBox.Position = UDim2.new(0.5, 0, 0, 12)
	lessonBox.Visible = false
	Ui.corner(lessonBox, 24)
	Ui.outline(lessonBox, 5, C.gold)
	Ui.autoScale(lessonBox)
	local lessonTitle = Ui.text(lessonBox, "", 29, C.goldLight, 3)
	lessonTitle.Size = UDim2.new(1, -24, 0, 44)
	lessonTitle.Position = UDim2.fromOffset(12, 6)
	local lessonText = Ui.text(lessonBox, "", 20, C.white, 2.5)
	lessonText.Size = UDim2.new(1, -24, 0, 40)
	lessonText.Position = UDim2.fromOffset(12, 48)
	local hand = Ui.picture(gui, "click", 84)
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.ZIndex = 4
	hand.Visible = false
	local help = Ui.button(panel, "?", UDim2.fromOffset(44, 44), { C.gold, C.goldDark }, 26, function()
		lesson = "rub"
		lessonCount = 0
	end)
	help.base.Position = UDim2.new(1, -54, 0, 8)

	local function showLesson()
		local current = if #spots > 0 then lesson else nil
		lessonBox.Visible = current ~= nil
		hand.Visible = current ~= nil
		if not current then
			return
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local hold = if touch then "Put your finger" else "Hold the click"
		local swing = math.sin(os.clock() * 5)
		if current == "rub" then
			lessonTitle.Text = "1/2  CLEAN: scrub ON the item"
			lessonText.Text = `{hold} on the item and rub the dirt spots away.`
			hand.Position = UDim2.fromScale(0.5 + swing * 0.05, 0.42)
		else
			lessonTitle.Text = "2/2  TURN: drag NEXT TO the item"
			lessonText.Text = `{hold} on the empty space beside the item, then drag.`
			hand.Position = UDim2.fromScale(0.76 + swing * 0.07, 0.42)
		end
	end

	local function unlockedSteps(): number
		return math.max(1, Inventory.stat("UnlockedSteps"))
	end

	local function placeModel()
		if not model then
			return
		end
		-- Les taches sont dans le modèle : elles tournent avec lui.
		model:PivotTo(center * rotation)
	end

	local function removeSpot(index: number)
		for _, blot in spots[index].blots do
			blot.part:Destroy()
		end
		table.remove(spots, index)
	end

	local function clearSpots()
		for index = #spots, 1, -1 do
			removeSpot(index)
		end
	end

	-- Une éclaboussure : disque très fin posé à plat sur la surface touchée.
	local function addBlot(
		current: Model,
		step: number,
		origin: Vector3,
		direction: Vector3,
		width: number
	): Blot?
		local position, normal = surfaceHit(current, origin, direction)
		if not position or not normal then
			return nil
		end
		local dirt = DIRT[step]
		local part = Instance.new("Part")
		part.Name = "Spot"
		part.Shape = Enum.PartType.Cylinder
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = dirt.material
		part.Color = dirt.colors[math.random(#dirt.colors)]
		part.Transparency = dirt.clear
		-- Épaisseurs différentes : deux disques superposés ne scintillent pas.
		part.Size = Vector3.new(0.05 + math.random() * 0.06, width, width)
		local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
		part.CFrame = CFrame.lookAt(position, position + normal, side) * CFrame.Angles(0, math.pi / 2, 0)
		part.Parent = current
		return { part = part, size = part.Size, clear = dirt.clear }
	end

	-- Répartit les taches tout autour de l'objet, collées à sa surface.
	local function addSpots(step: number)
		local current = model
		if not current then
			return
		end
		local pivot = current:GetPivot()
		for index = 1, SPOT_COUNT do
			-- Jamais dessous : ces taches seraient presque impossibles à trouver.
			local y = 1 - 1.45 * (index - 0.5) / SPOT_COUNT
			local angle = index * 2.39996
			local flat = math.sqrt(1 - y * y)
			local outward = Vector3.new(math.cos(angle) * flat, y, math.sin(angle) * flat)
			local origin = pivot.Position + outward * 12
			local position, normal = surfaceHit(current, origin, -outward * 24)
			if position and normal and normal.Y > -0.6 then
				local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
				local world = CFrame.lookAt(position, position + normal, side)
				-- Une grosse éclaboussure, puis de plus petites autour, chacune collée à la surface sous elle.
				local blots: { Blot } = {}
				for count = 1, BLOTS do
					local far = if count == 1 then 0 else BLOT_SPREAD * (0.5 + math.random() * 0.8)
					local turn = math.random() * 2 * math.pi
					local width = if count == 1
						then 0.7 + math.random() * 0.3
						else 0.18 + math.random() * 0.42
					local from = world * Vector3.new(math.cos(turn) * far, math.sin(turn) * far, -2)
					local blot = addBlot(current, step, from, world.LookVector * -4, width)
					if blot then
						table.insert(blots, blot)
					end
				end
				table.insert(spots, {
					blots = blots,
					offset = pivot:ToObjectSpace(world),
					health = SPOT_HEALTH,
				})
			end
		end
		total = math.max(1, #spots) * SPOT_HEALTH
		placeModel()
	end

	-- Renvoie true quand l'objet est assez propre.
	local function showProgress(): boolean
		local left = 0
		for _, spot in spots do
			left += spot.health
		end
		local progress = math.clamp((1 - left / total) / (1 - FORGIVEN), 0, 1)
		fill.Size = UDim2.fromScale(progress, 1)
		return progress >= 1
	end

	local function buildTool(step: number)
		if tool then
			tool:Destroy()
		end
		local newTool = Instance.new("Model")
		newTool.Name = "Tool"
		local parts = Toy.build(newTool, Toy.Tools[Config.Refinements[step].id](), CFrame.new(), 0.8)
		for _, part in parts do
			part.CanQuery = false
		end
		newTool.WorldPivot = CFrame.new()
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(if step == 1 then C.blueLight else C.goldLight)
		emitter.Size = NumberSequence.new(0.35, 0)
		emitter.Lifetime = NumberRange.new(0.3, 0.6)
		emitter.Speed = NumberRange.new(2, 5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rate = 0
		emitter.Parent = parts[1]
		newTool.Parent = nil
		tool = newTool
		bubbles = emitter
	end

	-- Recharge l'objet et l'étape en cours depuis l'inventaire.
	refresh = function()
		local item = uid and Inventory.get(uid)
		if not bench or not item or item.listing then
			close()
			return
		end
		local finished = waiting and item.level > workedLevel
		waiting = false
		resting = finished
		workedLevel = item.level
		setTurnButtons(false)
		clearSpots()
		if model then
			model:Destroy()
		end
		local pieces = Toy.item(item.id, item.level)
		local newModel = Instance.new("Model")
		newModel.Name = "RestoredItem"
		Toy.build(newModel, pieces, CFrame.new())
		-- Pivot au centre : l'objet tourne sur lui-même.
		local box, size = newModel:GetBoundingBox()
		newModel.WorldPivot = CFrame.new(box.Position)
		center = bench.CFrame * CFrame.new(0, size.Y / 2 + LIFT, 0)
		newModel.Parent = Workspace
		model = newModel
		placeModel()

		local step = item.level + 1
		local refinement = Config.Refinements[step]
		local name = Items[item.id].name
		bar.Visible = refinement ~= nil
		if not refinement then
			title.Text = `{name} is fully restored!`
			hint.Text = `Now worth {Format.coins(Pricing.value(item.id, item.level))}`
			unlock.base.Visible = false
			showProgress()
			return
		end
		if resting then
			title.Text = `{name} is now {Style.Levels[item.level + 1].name}!`
			hint.Text = `Now worth {Format.coins(Pricing.value(item.id, item.level))}`
			fill.Size = UDim2.fromScale(1, 1)
			mode = "next"
			unlock.base.Visible = true
			unlock.recolor({ C.green, C.greenDark })
			unlock.set(`Next: {refinement.action} (+{math.round(refinement.bonus * 100)}%)`, true)
			return
		end
		unlock.recolor({ C.gold, C.goldDark })
		-- L'établi doit avoir le grade de la rareté, avant toute question d'argent.
		local needed = Pricing.benchGrade(item.id)
		if needed > grade() then
			mode = "grade"
			local nextGrade = Config.BenchGrades[grade() + 1]
			title.Text = `{Config.BenchGrades[needed].rarity} items need a grade {needed} workbench`
			hint.Text = `Yours is grade {grade()}. Each grade cleans one more rarity.`
			unlock.base.Visible = true
			unlock.set(
				`Upgrade to grade {grade() + 1}: {Format.coins(nextGrade.cost)}`,
				Inventory.coins() >= nextGrade.cost
			)
			fill.Size = UDim2.fromScale(0, 1)
			return
		end
		local locked = step > unlockedSteps()
		unlock.base.Visible = locked
		if locked then
			mode = "step"
			local price = Format.coins(refinement.unlock)
			title.Text = `{refinement.action} is locked`
			hint.Text = `Unlock it for good: +{math.round(refinement.bonus * 100)}% value on every item!`
			unlock.set(`Unlock: {price}`, Inventory.coins() >= refinement.unlock)
			fill.Size = UDim2.fromScale(0, 1)
			return
		end
		local free = Inventory.stat("FreeWashes")
		local cost = Pricing.refineCost(item.id, item.level, free) or 0
		title.Text = `{refinement.action} the {name}: +{math.round(refinement.bonus * 100)}% value`
		if Inventory.coins() < cost then
			hint.Text = `You need {Format.coins(cost)}. Sell something first!`
			fill.Size = UDim2.fromScale(0, 1)
			return
		end
		scrubHint = `Scrub ON the item, drag NEXT TO it to turn. `
			.. (if cost == 0 then `Free washes: {free}` else `Cost: {Format.coins(cost)}`)
		hint.Text = scrubHint
		if Inventory.stat("ItemsRefined") == 0 and not lessonDone and not lesson then
			lesson = "rub"
			lessonCount = 0
		end
		setTurnButtons(true)
		buildTool(step)
		addSpots(step)
		showProgress()
	end

	-- Rayon de la souris vers l'objet ; nil si on est à côté.
	local function pointAt(position: Vector2): (Vector3?, Vector3?)
		local camera = Workspace.CurrentCamera
		local current = model
		if not camera or not current then
			return nil, nil
		end
		local ray = camera:ScreenPointToRay(position.X, position.Y)
		return surfaceHit(current, ray.Origin, ray.Direction * 40)
	end

	-- Taches tournées vers la caméra et proches du pointeur à l'écran. Viser juste à côté suffit.
	local function spotsNear(position: Vector2, radius: number): { number }
		local camera = Workspace.CurrentCamera
		local found: { number } = {}
		if not camera then
			return found
		end
		for index, spot in spots do
			local cframe = center * rotation * spot.offset
			if cframe.LookVector:Dot((camera.CFrame.Position - cframe.Position).Unit) > 0.05 then
				local point = camera:WorldToScreenPoint(cframe.Position)
				if (Vector2.new(point.X, point.Y) - position).Magnitude < radius then
					table.insert(found, index)
				end
			end
		end
		return found
	end

	local function brushRadius(): number
		local camera = Workspace.CurrentCamera
		return if camera then camera.ViewportSize.Y * BRUSH else 80
	end

	local function rub(position: Vector2, distance: number)
		-- Étape finie pendant le geste : rien à frotter tant que la suivante n'a pas commencé.
		if #spots == 0 then
			return
		end
		local brush, emitter = tool, bubbles
		local near = spotsNear(position, brushRadius())
		local onSurface, outward = pointAt(position)
		local hit: Vector3, normal: Vector3
		if onSurface and outward then
			hit, normal = onSurface, outward
		elseif near[1] then
			local cframe = center * rotation * spots[near[1]].offset
			hit, normal = cframe.Position, cframe.LookVector
		else
			if brush then
				brush.Parent = nil
			end
			return
		end
		if brush then
			local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
			brush:PivotTo(
				CFrame.lookAt(hit + normal * 0.1, hit + normal, side) * CFrame.Angles(-math.pi / 2, 0, 0)
			)
			brush.Parent = Workspace
		end
		if emitter and #near > 0 then
			emitter:Emit(1)
		end
		local force = distance * (1 + Pets.total(Inventory.pets(), "wash"))
		for order = #near, 1, -1 do
			local spot = spots[near[order]]
			spot.health -= force
			if spot.health <= 0 then
				removeSpot(near[order])
				lessonCount += 1
			else
				-- Elle s'éclaircit et se rétracte, comme une vraie tache qu'on frotte.
				local left = spot.health / SPOT_HEALTH
				for _, blot in spot.blots do
					local width = blot.size.Y * (0.55 + 0.45 * left)
					blot.part.Size = Vector3.new(blot.size.X, width, width)
					blot.part.Transparency = 1 - (1 - blot.clear) * (0.3 + 0.7 * left)
				end
			end
		end
		if lesson == "rub" and lessonCount >= LESSON_SPOTS then
			lesson = "turn"
			lessonCount = 0
		end
		if showProgress() and not waiting and uid then
			waiting = true
			lesson = nil
			lessonDone = true
			clearSpots()
			if emitter then
				emitter:Emit(40)
			end
			local sent = uid
			Net.get("RefineItem"):FireServer(sent)
			-- Si le serveur refuse, l'inventaire ne change pas : on recommence l'étape.
			task.delay(REPLY_TIMEOUT, function()
				if waiting and uid == sent then
					refresh()
				end
			end)
		end
	end

	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end

	-- Le joystick tactile capterait les gestes faits en bas de l'écran.
	local function setControls(enabled: boolean)
		local module = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
		if module then
			local controls = (require :: any)(module):GetControls()
			if enabled then
				controls:Enable()
			else
				controls:Disable()
			end
		end
	end

	local function setCharacterHidden(hidden: boolean)
		local character = Players.LocalPlayer.Character
		if not character then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = hidden
		end
		if #hiddenParts == 0 or not hidden then
			table.clear(hiddenParts)
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") or part:IsA("Decal") then
					table.insert(hiddenParts, part)
				end
			end
		end
		for _, part in hiddenParts do
			part.LocalTransparencyModifier = if hidden then 1 else 0
		end
		if not hidden then
			table.clear(hiddenParts)
		end
	end

	close = function()
		if not panel.Visible then
			return
		end
		panel.Visible = false
		busy = false
		lessonBox.Visible = false
		hand.Visible = false
		lesson = nil
		resting = false
		waiting = false
		spin = 0
		uid = nil
		dragging = nil
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		clearSpots()
		if model then
			model:Destroy()
			model = nil
		end
		if tool then
			tool:Destroy()
			tool = nil
			bubbles = nil
		end
		setCharacterHidden(false)
		setControls(true)
		ProximityPromptService.Enabled = true
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = 70
		end
	end

	open = function(itemUid: string)
		local camera = Workspace.CurrentCamera
		if not bench or not camera then
			return
		end
		removeCarried()
		Window.closeCurrent()
		close()
		uid = itemUid
		rotation = CFrame.Angles(0, math.rad(20), 0)
		panel.Visible = true
		busy = true
		refresh()
		if not panel.Visible then
			return
		end
		setControls(false)
		ProximityPromptService.Enabled = false
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 50
		local eye = bench.CFrame * Vector3.new(0, 4.6, -10)
		-- Regard un peu bas : l'objet reste au-dessus du panneau.
		camera.CFrame = CFrame.lookAt(eye, bench.CFrame * Vector3.new(0, 1.3, 0))

		table.insert(
			connections,
			UserInputService.InputBegan:Connect(function(input, processed)
				if processed or not isPointer(input) then
					return
				end
				lastPosition = Vector2.new(input.Position.X, input.Position.Y)
				pointer = nil
				local onItem = #spots > 0
					and (pointAt(lastPosition) ~= nil or #spotsNear(lastPosition, brushRadius() * 0.6) > 0)
				dragging = if onItem then "rub" else "turn"
			end)
		)
		table.insert(
			connections,
			UserInputService.InputChanged:Connect(function(input)
				if
					input.UserInputType ~= Enum.UserInputType.MouseMovement
					and input.UserInputType ~= Enum.UserInputType.Touch
				then
					return
				end
				-- Une souris envoie parfois plusieurs mouvements par image : on ne fait que les noter,
				-- et le travail se fait une seule fois par image (applyPointer).
				pointer = Vector2.new(input.Position.X, input.Position.Y)
			end)
		)
		local function applyPointer()
			local position = pointer
			pointer = nil
			if not position then
				return
			end
			local delta = position - lastPosition
			lastPosition = position
			if dragging == "turn" then
				-- Axes de la caméra : l'objet suit le doigt, quel que soit son sens.
				local view = (center:Inverse() * camera.CFrame).Rotation
				local turn = CFrame.fromAxisAngle(view.UpVector, delta.X * TURN_SPEED)
					* CFrame.fromAxisAngle(view.RightVector, delta.Y * TURN_SPEED)
				rotation = (turn * rotation):Orthonormalize()
				placeModel()
				if lesson == "turn" then
					lessonCount += delta.Magnitude
					if lessonCount >= LESSON_TURN then
						lesson = nil
						lessonDone = true
					end
				end
			elseif dragging == "rub" then
				-- Plafond par image : un grand geste ne nettoie pas tout d'un coup.
				local force = math.min(delta.Magnitude, MAX_RUB)
				if delta.Magnitude > brushRadius() then
					rub(position - delta / 2, force / 2)
					rub(position, force / 2)
				else
					rub(position, force)
				end
			end
		end
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input)
				if isPointer(input) then
					applyPointer()
					dragging = nil
					if tool then
						tool.Parent = nil
					end
				end
			end)
		)
		-- Le contrôleur de caméra remet le personnage visible à chaque image.
		table.insert(
			connections,
			RunService.RenderStepped:Connect(function(delta)
				applyPointer()
				if spin ~= 0 and model then
					local turn = math.sign(spin) * math.min(math.abs(spin), delta * SPIN_SPEED)
					spin -= turn
					local view = (center:Inverse() * camera.CFrame).Rotation
					rotation = (CFrame.fromAxisAngle(view.UpVector, turn) * rotation):Orthonormalize()
					placeModel()
				end
				-- Plus rien à frotter de ce côté : on le dit.
				if #spots > 0 and not lesson then
					local hidden = #spotsNear(Vector2.zero, math.huge) == 0
					local text = if hidden then "Turn it: the dirt is on the other side!" else scrubHint
					if hint.Text ~= text then
						hint.Text = text
					end
				end
				showLesson()
				local character = Players.LocalPlayer.Character
				-- Téléporté ailleurs pendant le nettoyage : on range.
				if
					not bench
					or not character
					or (character:GetPivot().Position - bench.Position).Magnitude > 30
				then
					close()
				else
					setCharacterHidden(true)
				end
			end)
		)
	end

	renderPicker = function()
		if not picker.isOpen() then
			return
		end
		local current = grade()
		local nextGrade = Config.BenchGrades[current + 1]
		local step = action
		local reach = if current == 1
			then "Common items only"
			else `up to {Config.BenchGrades[current].rarity}`
		gradeText.Text = if step
			then `2/3  {Config.Refinements[step].action}: pick an item`
			else `1/3  Pick an action\nGrade {current}: {reach}`
		gradeText.Position = UDim2.fromOffset(if step then 136 else 16, 6)
		gradeText.Size = UDim2.new(1, if step then -450 else -330, 0, 56)
		back.base.Visible = step ~= nil
		actionPage.Visible = step == nil
		list.Visible = step ~= nil
		upgrade.base.Visible = nextGrade ~= nil
		if nextGrade then
			upgrade.set(
				`Grade {current + 1}: {Format.coins(nextGrade.cost)}`,
				Inventory.coins() >= nextGrade.cost
			)
		end
		if not step then
			for _, update in renderAction do
				update()
			end
			return
		end
		-- D'abord ce que l'établi sait nettoyer.
		local entries = Inventory.list(function(item)
			return item.listing == nil and item.level == step - 1
		end)
		local ready: { Inventory.Entry }, later: { Inventory.Entry } = {}, {}
		for _, entry in entries do
			table.insert(if Pricing.benchGrade(entry.item.id) <= current then ready else later, entry)
		end
		table.move(later, 1, #later, #ready + 1, ready)
		grid.update(ready)
		empty.Visible = #entries == 0
		empty.Text = `No item to {string.lower(Config.Refinements[step].action)} right now.`
	end

	ShopPrompts.addOwned("Workbench", "Clean", function(anchor)
		if panel.Visible then
			return
		end
		bench = anchor
		local held = carriedUid
		if held then
			action = nil
			open(held)
		else
			action = nil
			picker.open()
		end
	end)
	ShopPrompts.closeWhenFar(picker, function()
		return bench
	end)

	Inventory.onChanged(function()
		renderPicker()
		local item = uid and Inventory.get(uid)
		if panel.Visible and (waiting or not item) then
			refresh()
		end
		if carriedUid and not Inventory.get(carriedUid) then
			removeCarried()
		end
	end)
	-- Argent gagné ou étape débloquée : réévaluer seulement si rien n'est en train d'être frotté.
	local function onMoney()
		renderPicker()
		if panel.Visible and not waiting and not resting and #spots == 0 then
			refresh()
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Coins"):Connect(onMoney)
	Players.LocalPlayer:GetAttributeChangedSignal("UnlockedSteps"):Connect(onMoney)
	Players.LocalPlayer:GetAttributeChangedSignal("BenchGrade"):Connect(onMoney)
	Players.LocalPlayer:GetAttributeChangedSignal("FreeWashes"):Connect(renderPicker)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		close()
		removeCarried()
	end)
end

return Restore
