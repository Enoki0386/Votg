--!strict
-- Passants de la rue : les amis Roblox du joueur, et des joueurs au hasard s'il en a très peu.
-- Ils vont et viennent, et apparaissent ou disparaissent seulement au bout de la rue.
-- Quand le serveur annonce un achat, le plus proche entre dans la boutique et repart avec l'objet.
-- Purement visuel, et propre à chaque joueur : la vente, elle, est faite par le serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Avatar = require(ReplicatedStorage.Shared.Avatar)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color
local STREET_Y = 0.42
local WALK_SPEED = 9
local TALK_SECONDS = 3
local GROW_SECONDS = 0.7
local VIEW_DISTANCE = 200
local NEAR_DISTANCE = 90 -- au-delà, un passant est redessiné une image sur trois
local WALK_ANIMATION = "rbxassetid://507777826" -- marche et attente de base de Roblox
local IDLE_ANIMATION = "rbxassetid://507766388"
local RANDOM_TRIES = 4
local MAX_USER_ID = 3e9
local BUBBLE_COLORS: { [Types.Verdict]: Color3 } = {
	steal = C.green,
	fair = C.gold,
	pricey = C.orange,
	absurd = C.red,
}

type Walker = {
	model: Model,
	walk: AnimationTrack,
	moving: boolean,
	position: Vector3,
	heading: number,
	path: { Vector3 },
	speed: number,
	onArrive: () -> (),
	busy: boolean, -- en visite dans une boutique
	pause: number, -- temps d'arrêt restant
	size: number, -- 0 à 1, pour apparaître et disparaître en douceur
	leaving: boolean,
}
type Friend = { id: number, name: string }

local walkers: { Walker } = {}
local rng = Random.new()
local friends: { Friend } = {}
local nextFriend = 0
local pending = 0 -- avatars en cours de chargement

local Street = {}

local stroll: (walker: Walker) -> ()

local function lane(): number
	return (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(4, 9.5)
end

local function loadFriends()
	local ok, problem = pcall(function()
		local pages = Players:GetFriendsAsync(Players.LocalPlayer.UserId)
		for _, friend in pages:GetCurrentPage() :: { any } do
			table.insert(friends, { id = friend.Id, name = friend.DisplayName })
		end
	end)
	if not ok then
		warn(`Liste d'amis indisponible : {problem}`)
	end
	rng:Shuffle(friends)
end

local function describe(userId: number): HumanoidDescription?
	local ok, description = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, userId)
	return if ok then description else nil
end

-- Un ami à tour de rôle ; avec très peu d'amis, des inconnus complètent, sans afficher leur nom.
local function pickPerson(): (HumanoidDescription, string?)
	nextFriend += 1
	local turns = math.max(#friends, Config.FewFriends)
	local friend = friends[(nextFriend - 1) % turns + 1]
	local description = friend and describe(friend.id)
	if friend and description then
		return description, friend.name
	end
	for _ = 1, RANDOM_TRIES do
		description = describe(rng:NextInteger(1, MAX_USER_ID))
		if description then
			return description, nil
		end
	end
	return Instance.new("HumanoidDescription"), nil
end

-- Attend les serveurs de Roblox. Renvoie nil si l'avatar n'a pas pu être construit.
local function buildModel(): Model?
	local description, name = pickPerson()
	Avatar.simplify(description, rng:NextInteger(0, 100), true)
	local ok, result: any = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(
			description,
			Enum.HumanoidRigType.R15,
			Enum.AssetTypeVerification.Default
		)
	end)
	if not ok then
		warn(`Passant non chargé : {result}`)
		return nil
	end
	local model = result :: Model
	model.Name = "Passerby"
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	humanoid.EvaluateStateMachine = false -- seulement un décor animé : pas de physique
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if name then
		local tag = Instance.new("BillboardGui")
		tag.Name = "FriendName"
		tag.Adornee = root
		tag.Size = UDim2.fromOffset(200, 30)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
		tag.MaxDistance = 60
		Ui.text(tag, name, 18, C.goldLight, 2.5)
		tag.Parent = model
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	root.Anchored = true
	-- Le pivot est aux pieds.
	root.PivotOffset = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2), 0)
	return model
end

local function loadTrack(model: Model, id: string): AnimationTrack
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = (animator :: Animator):LoadAnimation(animation)
	track.Looped = true
	return track
end

-- Apparaît au bout de la rue, puis remonte vers la place.
local function spawnWalker(z: number?): Walker?
	pending += 1
	local model = buildModel()
	pending -= 1
	if not model then
		return nil
	end
	if not Inventory.setting("pets") then
		model:Destroy()
		return nil
	end
	local position = Vector3.new(lane(), STREET_Y, z or Config.StreetEnd)
	model:PivotTo(CFrame.new(position))
	model.Parent = Workspace
	loadTrack(model, IDLE_ANIMATION):Play()
	local walk = loadTrack(model, WALK_ANIMATION)
	walk.Priority = Enum.AnimationPriority.Movement
	local walker: Walker
	walker = {
		model = model,
		walk = walk,
		moving = false,
		position = position,
		heading = 0,
		path = {},
		speed = WALK_SPEED,
		onArrive = function()
			stroll(walker)
		end,
		busy = false,
		pause = 0,
		size = 0,
		leaving = false,
	}
	model:ScaleTo(0.05)
	table.insert(walkers, walker)
	stroll(walker)
	return walker
end

-- Jusqu'au bout de la rue, puis disparition.
local function walkAway(walker: Walker)
	walker.path = { Vector3.new(lane(), STREET_Y, Config.StreetEnd) }
	walker.speed = WALK_SPEED * rng:NextNumber(0.85, 1.25)
	walker.onArrive = function()
		walker.leaving = true
	end
end

stroll = function(walker: Walker)
	walker.busy = false
	walker.path = { Vector3.new(lane(), STREET_Y, Config.StreetStart + rng:NextNumber(0, 12)) }
	walker.speed = WALK_SPEED * rng:NextNumber(0.85, 1.25)
	walker.onArrive = function()
		walker.pause = rng:NextNumber(0.5, 2.5)
		walkAway(walker)
	end
end

local function say(walker: Walker, visit: Types.Visit)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Adornee = walker.model:FindFirstChild("HumanoidRootPart") :: BasePart
	gui.Size = UDim2.fromOffset(300, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.MaxDistance = 110
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local bubble = Ui.frame(gui, "Bubble", UDim2.fromOffset(270, 62), C.white)
	bubble.AnchorPoint = Vector2.new(0.5, 0.5)
	bubble.Position = UDim2.fromScale(0.5, 0.5)
	Ui.corner(bubble, 20)
	Ui.outline(bubble, 4, BUBBLE_COLORS[visit.verdict]:Lerp(C.ink, 0.2))
	local label = Ui.text(bubble, visit.text, 21, C.ink, 0)
	label.Size = UDim2.new(1, -20, 1, -8)
	label.Position = UDim2.fromOffset(10, 4)
	local scale = Ui.autoScale(bubble)
	Ui.pop(scale, scale.Scale)
	gui.Parent = walker.model
	task.delay(TALK_SECONDS, function()
		gui:Destroy()
	end)
end

-- L'objet acheté repart dans ses bras.
local function carry(walker: Walker, visit: Types.Visit)
	local pivot = walker.model:GetPivot()
	Toy.build(walker.model, Toy.item(visit.itemId, visit.level), pivot * CFrame.new(0, 2.4, -1.5), 0.45)
end

local function startVisit(visit: Types.Visit)
	local plot = Inventory.plots():FindFirstChild(visit.plot)
	-- Un simple avis arrive sur la tablette : personne n'entre pour rien.
	if not visit.buys then
		return
	end
	local floor = plot and plot:FindFirstChild("Floor")
	if not floor or not floor:IsA("BasePart") or not Inventory.setting("pets") then
		return
	end
	local best: Walker?, bestDistance = nil, math.huge
	for _, walker in walkers do
		local distance = math.abs(walker.position.Z - floor.Position.Z)
		if not walker.busy and not walker.leaving and distance < bestDistance then
			best, bestDistance = walker, distance
		end
	end
	local walker = best or spawnWalker()
	if not walker then
		return
	end
	walker.busy = true
	walker.pause = 0

	local function at(x: number, y: number, z: number): Vector3
		return floor.CFrame * Vector3.new(x, y, z)
	end
	-- Face à l'étagère de l'objet, côté client du comptoir. Hauteurs relatives au centre de « Floor ».
	local column = (visit.slot - 1) % (Config.ShelvesPerPlot / 2)
	local stand = at((1.5 - column) * 5, 0.67, 10.5)
	local door, gate = at(0, 0.67, -7), at(0, 0.45, -30)
	walker.path = { gate, door, stand }
	local length, from = 0, walker.position
	for _, point in walker.path do
		length += (point - from).Magnitude
		from = point
	end
	-- Il arrive au moment où le serveur conclut la vente.
	walker.speed = length / Config.VisitWalkSeconds
	walker.onArrive = function()
		walker.pause = TALK_SECONDS
		say(walker, visit)
		task.delay(TALK_SECONDS * 0.6, function()
			if walker.model.Parent then
				carry(walker, visit)
			end
		end)
		walkAway(walker)
		table.insert(walker.path, 1, gate)
		table.insert(walker.path, 1, door)
	end
end

local function remove(index: number)
	walkers[index].model:Destroy()
	table.remove(walkers, index)
end

local frame = 0

local function step(delta: number)
	frame += 1
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for index = #walkers, 1, -1 do
		local walker = walkers[index]
		if walker.leaving or walker.size < 1 then
			walker.size =
				math.clamp(walker.size + (if walker.leaving then -1 else 1) * delta / GROW_SECONDS, 0, 1)
			if walker.leaving and walker.size == 0 then
				remove(index)
				continue
			end
			walker.model:ScaleTo(math.max(walker.size, 0.05))
		end

		local moving = false
		if walker.pause > 0 then
			walker.pause -= delta
		elseif not walker.leaving then
			local target = walker.path[1]
			if target then
				local offset = target - walker.position
				local distance = walker.speed * delta
				if offset.Magnitude <= distance then
					walker.position = target
					table.remove(walker.path, 1)
					if #walker.path == 0 then
						walker.onArrive()
					end
				else
					moving = true
					walker.position += offset.Unit * distance
					local wanted = math.atan2(-offset.X, -offset.Z)
					local turn = (wanted - walker.heading + math.pi) % (2 * math.pi) - math.pi
					walker.heading += turn * math.min(1, delta * 9)
				end
			end
		end

		local away = (walker.position - eye).Magnitude
		if away < NEAR_DISTANCE or (away < VIEW_DISTANCE and (frame + index) % 3 == 0) then
			walker.model:PivotTo(CFrame.new(walker.position) * CFrame.Angles(0, walker.heading, 0))
		end
		if moving ~= walker.moving then
			walker.moving = moving
			if moving then
				walker.walk:Play(0.2)
				walker.walk:AdjustSpeed(walker.speed / 12)
			else
				walker.walk:Stop(0.2)
			end
		end
	end
end

function Street.start()
	Net.get("ShopVisit").OnClientEvent:Connect(startVisit)
	RunService.RenderStepped:Connect(step)

	-- Au chargement, la rue est déjà habitée ; ensuite on remplace ceux qui sont partis, un par un.
	task.spawn(function()
		loadFriends()
		local first = true
		while true do
			if not Inventory.setting("pets") then
				for index = #walkers, 1, -1 do
					remove(index)
				end
				first = true
			elseif first then
				first = false
				for index = 1, Config.StreetPeople do
					task.spawn(function()
						local share = (index - 0.5) / Config.StreetPeople
						local walker =
							spawnWalker(Config.StreetStart + (Config.StreetEnd - Config.StreetStart) * share)
						-- Une partie s'éloigne déjà : ils ne marchent pas en troupeau.
						if walker and index % 2 == 0 then
							walkAway(walker)
						end
					end)
				end
			elseif #walkers + pending < Config.StreetPeople then
				spawnWalker()
			end
			task.wait(rng:NextNumber(2, 5))
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Setting_pets"):Connect(function()
		if not Inventory.setting("pets") then
			for index = #walkers, 1, -1 do
				remove(index)
			end
		end
	end)
end

return Street
