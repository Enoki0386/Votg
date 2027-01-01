--!strict
-- Établi : l'objet est posé en 3D devant la caméra. On le tourne en glissant à côté, on le décrasse en
-- frottant dessus, étape par étape. Seul le résultat part au serveur, qui vérifie l'ordre et le paiement.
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
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

type Spot = { part: BasePart, size: Vector3, offset: CFrame, health: number }

local C = Style.Color
local SPOT_COUNT = 18
local SPOT_HEALTH = 160 -- pixels à frotter par tache
local REPLY_TIMEOUT = 3
local FORGIVEN = 0.08 -- part de saleté oubliée sans conséquence : pas de chasse à la dernière tache
local LIFT = 0.5 -- l'objet flotte un peu au-dessus du plateau
local TURN_SPEED = 0.01
-- Ce qu'on enlève : boue, voile terne, rouille.
local SPOT_COLORS = { Color3.fromRGB(104, 70, 46), C.stoneDark, Color3.fromRGB(178, 84, 44) }

local Restore = {}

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
	local dragging: ("rub" | "turn")? = nil
	local lastPosition = Vector2.zero
	local connections: { RBXScriptConnection } = {}
	local close: () -> ()
	local refresh: () -> ()

	-- Choix de l'objet, quand on arrive les mains vides.
	local renderPicker: () -> ()
	local picker = Window.new(gui, "Workbench", Toy.Tools.wash(), Vector2.new(736, 500), function()
		renderPicker()
	end)
	local scroll = Ui.grid(picker.well, Vector2.new(ItemCard.Width, ItemCard.Height))
	local empty = Ui.text(picker.well, "Nothing to restore. Smash some crates!", 26)
	empty.Size = UDim2.new(1, -80, 1, 0)
	empty.Position = UDim2.fromOffset(40, 0)

	-- Commandes affichées pendant le nettoyage.
	local panel = Ui.frame(gui, "RestorePanel", UDim2.fromOffset(620, 168), Color3.fromRGB(74, 48, 118))
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -16)
	panel.Visible = false
	panel.Active = true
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
	local unlock = Ui.button(panel, "", UDim2.fromOffset(330, 54), { C.gold, C.goldDark }, 23, function()
		Net.get("UnlockStep"):FireServer()
	end)
	unlock.base.Position = UDim2.fromOffset(30, 104)
	local done = Ui.button(panel, "Done", UDim2.fromOffset(180, 54), { C.red, C.redDark }, 25, function()
		close()
	end)
	done.base.Position = UDim2.fromOffset(410, 104)

	local function unlockedSteps(): number
		return math.max(1, Inventory.stat("UnlockedSteps"))
	end

	local function placeModel()
		if not model then
			return
		end
		model:PivotTo(center * rotation)
		for _, spot in spots do
			spot.part.CFrame = center * rotation * spot.offset
		end
	end

	local function clearSpots()
		for _, spot in spots do
			spot.part:Destroy()
		end
		table.clear(spots)
	end

	-- Répartit les taches tout autour de l'objet, collées à sa surface.
	local function addSpots(step: number)
		local current = model
		if not current then
			return
		end
		local pivot = current:GetPivot()
		for index = 1, SPOT_COUNT do
			local y = 1 - 2 * (index - 0.5) / SPOT_COUNT
			local angle = index * 2.39996
			local flat = math.sqrt(1 - y * y)
			local outward = Vector3.new(math.cos(angle) * flat, y, math.sin(angle) * flat)
			local origin = pivot.Position + outward * 12
			local position, normal = surfaceHit(current, origin, -outward * 24)
			if position and normal then
				local part = Instance.new("Part")
				part.Name = "Spot"
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Material = Enum.Material.SmoothPlastic
				part.Color = SPOT_COLORS[step]
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
				local width = 0.85 + (index % 3) * 0.2
				part.Size = Vector3.new(width, width * 0.8, 0.3)
				local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
				local world = CFrame.lookAt(position, position + normal, side)
				table.insert(spots, {
					part = part,
					size = part.Size,
					offset = pivot:ToObjectSpace(world),
					health = SPOT_HEALTH,
				})
				part.Parent = Workspace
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
		waiting = false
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
			hint.Text = `Value: +{math.round(Pricing.bonus(item.level) * 100)}%`
			unlock.base.Visible = false
			showProgress()
			return
		end
		local locked = step > unlockedSteps()
		unlock.base.Visible = locked
		if locked then
			local price = Format.coins(refinement.unlock)
			title.Text = `{refinement.action} is locked`
			hint.Text = `Unlock it for good: +{math.round(refinement.bonus * 100)}% value on every item!`
			unlock.set(`Unlock: {price}`, Inventory.coins() >= refinement.unlock)
			fill.Size = UDim2.fromScale(0, 1)
			return
		end
		local cost = Pricing.refineCost(item.id, item.level) or 0
		title.Text = `{refinement.action} the {name}: +{math.round(refinement.bonus * 100)}% value`
		if Inventory.coins() < cost then
			hint.Text = `You need {Format.coins(cost)}. Sell something first!`
			fill.Size = UDim2.fromScale(0, 1)
			return
		end
		hint.Text = `Scrub the item, drag around it to turn it. Cost: {Format.coins(cost)}`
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

	local function rub(position: Vector2, distance: number)
		-- Étape finie pendant le geste : rien à frotter tant que la suivante n'a pas commencé.
		if #spots == 0 then
			return
		end
		local brush, emitter = tool, bubbles
		local hit, normal = pointAt(position)
		if not hit or not normal then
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
		for index = #spots, 1, -1 do
			local spot = spots[index]
			if (spot.part.Position - hit).Magnitude < 1.4 then
				spot.health -= distance
				if emitter then
					emitter:Emit(1)
				end
				if spot.health <= 0 then
					spot.part:Destroy()
					table.remove(spots, index)
				else
					spot.part.Size = spot.size * (0.35 + 0.65 * spot.health / SPOT_HEALTH)
				end
			end
		end
		if showProgress() and not waiting and uid then
			waiting = true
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
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then
				(part :: any).LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
	end

	close = function()
		if not panel.Visible then
			return
		end
		panel.Visible = false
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

	local function open(itemUid: string)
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
				dragging = if pointAt(lastPosition) and #spots > 0 then "rub" else "turn"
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
				local position = Vector2.new(input.Position.X, input.Position.Y)
				local delta = position - lastPosition
				lastPosition = position
				if dragging == "turn" then
					-- Axes de la caméra : l'objet suit le doigt, quel que soit son sens.
					local view = (center:Inverse() * camera.CFrame).Rotation
					local turn = CFrame.fromAxisAngle(view.UpVector, delta.X * TURN_SPEED)
						* CFrame.fromAxisAngle(view.RightVector, delta.Y * TURN_SPEED)
					rotation = (turn * rotation):Orthonormalize()
					placeModel()
				elseif dragging == "rub" then
					-- Plafond par mouvement : un grand geste ne nettoie pas tout d'un coup.
					rub(position, math.min(delta.Magnitude, 45))
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input)
				if isPointer(input) then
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
			RunService.RenderStepped:Connect(function()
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

	local function canRestore(item: Types.OwnedItem): boolean
		return item.listing == nil and item.level < #Config.Refinements
	end

	renderPicker = function()
		if not picker.isOpen() then
			return
		end
		Ui.clear(scroll)
		local entries = Inventory.list(canRestore)
		for index, entry in entries do
			ItemCard.new(scroll, entry.item, function()
				open(entry.uid)
			end).LayoutOrder = index
		end
		empty.Visible = #entries == 0
	end

	ShopPrompts.addOwned("Workbench", "Clean", function(anchor)
		if panel.Visible then
			return
		end
		bench = anchor
		local held = carriedUid
		if held then
			open(held)
		else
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
		if panel.Visible and not waiting and #spots == 0 then
			refresh()
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Coins"):Connect(onMoney)
	Players.LocalPlayer:GetAttributeChangedSignal("UnlockedSteps"):Connect(onMoney)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		close()
		removeCarried()
	end)
end

return Restore
