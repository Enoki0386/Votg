--!strict
-- Pets qui suivent les joueurs. Purement visuel : chaque client les dessine, le réseau ne porte qu'un attribut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Pets = require(ReplicatedStorage.Shared.Pets)
local Toy = require(ReplicatedStorage.Shared.Toy)

local SCALE = 0.8
local BEHIND = 4.5
local SPACING = 3.4
local VIEW_DISTANCE = 140 -- plus loin, les pets sont retirés de l'écran
local SNAP_DISTANCE = 45 -- téléportation : le pet réapparaît à côté du joueur
local FOLLOW_SPEED = 7
local TURN_SPEED = 10
local HOP_SPEED = 13
local HOP_HEIGHT = 0.7
local FLY_HEIGHT = 2.2

type Follower = {
	root: Part,
	model: Model,
	flies: boolean,
	position: Vector3,
	yaw: number,
	phase: number,
}

local followers: { [Player]: { Follower } } = {}
local folder: Folder
local rayParams = RaycastParams.new()

local PetFollow = {}

-- Pièces soudées à une racine ancrée : la déplacer suffit à déplacer tout le pet.
local function build(petId: string, flies: boolean): Follower
	local model = Instance.new("Model")
	model.Name = petId
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.Transparency = 1
	root.Size = Vector3.one * 0.2
	root.CFrame = CFrame.new()
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root
	for _, part in Toy.build(model, Toy.Pets[petId](), CFrame.new(), SCALE) do
		part.CanQuery = false
		part.Massless = true
		part.CastShadow = false
		-- Weld et non WeldConstraint : le décalage reste juste même quand le pet est hors de l'écran.
		local weld = Instance.new("Weld")
		weld.C0 = part.CFrame
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
		part.Anchored = false
	end
	return {
		root = root,
		model = model,
		flies = flies,
		position = Vector3.one * math.huge, -- placé d'un coup à la première image
		yaw = 0,
		phase = 0,
	}
end

local function clear(player: Player)
	for _, follower in followers[player] or {} do
		follower.model:Destroy()
	end
	followers[player] = nil
end

local function refresh(player: Player)
	clear(player)
	local list: { Follower } = {}
	for _, pet in Pets.equipped(Pets.decode(player:GetAttribute("Pets"))) do
		table.insert(list, build(pet.id, pet.flies == true))
	end
	if #list > 0 then
		followers[player] = list
	end
end

-- Les pets marchent sur le sol, pas sur la tête des joueurs.
local function ignoreCharacters()
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = characters
end

local function hide(list: { Follower })
	for _, follower in list do
		follower.model.Parent = nil
	end
end

local function move(list: { Follower }, root: BasePart, feet: number, delta: number)
	local look = root.CFrame.LookVector
	local playerYaw = math.atan2(-look.X, -look.Z)
	local base = CFrame.new(root.Position.X, feet, root.Position.Z) * CFrame.Angles(0, playerYaw, 0)
	for index, follower in list do
		local goal = base * Vector3.new((index - (#list + 1) / 2) * SPACING, 0, BEHIND)
		local ground = Workspace:Raycast(goal + Vector3.yAxis * 4, Vector3.yAxis * -16, rayParams)
		if ground then
			goal = Vector3.new(goal.X, ground.Position.Y, goal.Z)
		end
		local previous = follower.position
		-- Écrit ainsi pour que la position infinie du départ compte comme trop loin.
		if not ((goal - previous).Magnitude < SNAP_DISTANCE) then
			previous = goal
			follower.yaw = playerYaw
		end
		local position = previous:Lerp(goal, 1 - math.exp(-FOLLOW_SPEED * delta))
		local step = (position - previous) * Vector3.new(1, 0, 1)
		follower.position = position

		local moving = step.Magnitude / delta > 1.5
		local wanted = if moving then math.atan2(-step.X, -step.Z) else playerYaw
		local turn = (wanted - follower.yaw + math.pi) % (2 * math.pi) - math.pi
		follower.yaw += turn * (1 - math.exp(-TURN_SPEED * delta))

		local height, tilt = 0, 0
		if follower.flies then
			follower.phase += delta * 3
			height = FLY_HEIGHT + math.sin(follower.phase) * 0.35
		elseif moving then
			follower.phase = (follower.phase + delta * (HOP_SPEED + index)) % (2 * math.pi)
			height = math.abs(math.sin(follower.phase)) * HOP_HEIGHT
			tilt = math.cos(follower.phase) * 0.08
		else
			follower.phase = 0
		end
		follower.root.CFrame = CFrame.new(position + Vector3.yAxis * height)
			* CFrame.Angles(0, follower.yaw, 0)
			* CFrame.Angles(tilt, 0, 0)
		if follower.model.Parent ~= folder then
			follower.model.Parent = folder
		end
	end
end

local function update(delta: number)
	local camera = Workspace.CurrentCamera
	if not camera or delta <= 0 then
		return
	end
	for player, list in followers do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not humanoid
			-- À l'établi, le joueur est figé et caché : ses pets ne doivent pas gêner la caméra.
			or (player == Players.LocalPlayer and root.Anchored)
			or (root.Position - camera.CFrame.Position).Magnitude > VIEW_DISTANCE
		then
			hide(list)
			continue
		end
		move(list, root, root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight, delta)
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Pets"):Connect(function()
		refresh(player)
	end)
	player.CharacterAdded:Connect(ignoreCharacters)
	refresh(player)
	ignoreCharacters()
end

function PetFollow.start()
	folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = Workspace
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(clear)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	RunService.PreRender:Connect(update)
end

return PetFollow
