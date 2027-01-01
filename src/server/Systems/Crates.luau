--!strict
-- Apparition des caisses, coups, ouverture et butin. Tout est décidé ici, côté serveur.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Equipment = require(script.Parent.Equipment)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)

type Crate = {
	zoneId: string,
	model: Model,
	position: Vector3,
	health: number,
	claimedBy: Player?,
	lastHitAt: number,
}

local ZONE_MARGIN = 7
local FLOOR_HEIGHT = 0.4

local rng = Random.new()
local cratesFolder: Folder
local crates: { [Model]: Crate } = {}
local lastHitByPlayer: { [Player]: number } = {}

local Crates = {}

local function random(): number
	-- NextNumber() peut renvoyer exactement 1 ; Loot attend [0, 1[.
	return math.min(rng:NextNumber(), 1 - 1e-9)
end

local function findSpot(zone: Types.Zone): Vector3?
	local halfX = zone.size.X / 2 - ZONE_MARGIN
	local halfZ = zone.size.Y / 2 - ZONE_MARGIN
	for _ = 1, 30 do
		local spot = zone.center
			+ Vector3.new(rng:NextNumber(-halfX, halfX), 0, rng:NextNumber(-halfZ, halfZ))
		local free = true
		for _, crate in crates do
			if (crate.position - spot).Magnitude < Config.CrateMinSpacing then
				free = false
				break
			end
		end
		if free then
			return spot
		end
	end
	return nil
end

local function buildModel(spot: Vector3, health: number): (Model, ProximityPrompt)
	local model = Instance.new("Model")
	model.Name = "Crate"
	local base = CFrame.new(spot + Vector3.new(0, FLOOR_HEIGHT, 0))
		* CFrame.Angles(0, rng:NextNumber(0, math.pi / 2), 0)
	local body = Toy.build(model, Toy.crate(), base, 1, true)[1]
	body.Name = "Body"
	model.PrimaryPart = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Crate"
	prompt.ActionText = "Hit"
	prompt.MaxActivationDistance = Config.CratePromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par Controllers/Prompts
	prompt.Parent = body

	model:SetAttribute("MaxHealth", health)
	model:SetAttribute("Health", health)
	return model, prompt
end

local function canReach(player: Player, position: Vector3): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - position).Magnitude <= Config.CrateMaxReach
end

local function open(player: Player, data: Types.PlayerSave, crate: Crate)
	crates[crate.model] = nil
	crate.model:Destroy()

	local itemIds = Loot.rollCrate(crate.zoneId, random)
	data.cratesOpened += 1
	local items: { Types.OwnedItem } = {}
	for _, itemId in itemIds do
		table.insert(items, { id = itemId, level = 0 })
	end
	local discovered = Inventory.give(player, data, items)
	player:SetAttribute("CratesOpened", data.cratesOpened)
	-- Une découverte a sa propre animation ; les autres objets passent en cartes.
	local known: { string } = {}
	local pending = table.clone(discovered)
	for _, itemId in itemIds do
		local index = table.find(pending, itemId)
		if index then
			table.remove(pending, index)
		else
			table.insert(known, itemId)
		end
	end
	Net.get("CrateOpened"):FireClient(player, known)
	Inventory.announce(player, discovered)
end

-- Renvoie true si ce coup a ouvert la caisse.
local function onHit(player: Player, crate: Crate): boolean
	local now = os.clock()
	local last = lastHitByPlayer[player]
	if last and now - last < Config.CrateHitCooldown then
		return false
	end
	if crates[crate.model] ~= crate or not canReach(player, crate.position) then
		return false
	end
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	lastHitByPlayer[player] = now

	local claimedBy = crate.claimedBy
	if claimedBy and claimedBy ~= player and now - crate.lastHitAt < Config.CrateClaimSeconds then
		Net.get("Notify"):FireClient(player, `{claimedBy.DisplayName} is already opening this crate.`)
		return false
	end
	if not Inventory.hasRoom(data, #Config.Zones[crate.zoneId].lootCountWeights) then
		Net.get("Notify"):FireClient(player, "Your inventory is full.")
		return false
	end

	crate.claimedBy = player
	crate.lastHitAt = now
	local damage = math.min(Equipment.damage(data), crate.health)
	crate.health -= damage
	Net.get("CrateHit"):FireClient(player, crate.position, damage)
	if crate.health > 0 then
		crate.model:SetAttribute("Health", crate.health)
		return false
	end
	open(player, data, crate)
	return true
end

local function spawnCrate(zoneId: string)
	local zone = Config.Zones[zoneId]
	local spot = findSpot(zone)
	if not spot then
		task.delay(zone.respawnSeconds, spawnCrate, zoneId)
		return
	end

	local model, prompt = buildModel(spot, zone.crateHealth)
	local crate: Crate = {
		zoneId = zoneId,
		model = model,
		position = spot,
		health = zone.crateHealth,
		claimedBy = nil,
		lastHitAt = 0,
	}
	crates[model] = crate
	prompt.Triggered:Connect(function(player)
		if onHit(player, crate) then
			task.delay(zone.respawnSeconds, spawnCrate, zoneId)
		end
	end)
	CollectionService:AddTag(model, "Crate")
	model.Parent = cratesFolder
end

function Crates.init(folder: Folder)
	cratesFolder = folder
	PlayerData.onLoaded(function(player, data)
		player:SetAttribute("CratesOpened", data.cratesOpened)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastHitByPlayer[player] = nil
		for _, crate in crates do
			if crate.claimedBy == player then
				crate.claimedBy = nil
			end
		end
	end)
end

function Crates.start()
	for zoneId, zone in Config.Zones do
		for _ = 1, zone.maxCrates do
			spawnCrate(zoneId)
		end
	end
end

return Crates
