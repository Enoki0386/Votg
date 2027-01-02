--!strict
-- Apparition des caisses, coups, ouverture et butin. Tout est décidé ici, côté serveur.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Equipment = require(script.Parent.Equipment)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)

type Crate = {
	zoneId: string,
	kindId: string,
	model: Model,
	position: Vector3,
	health: number,
	claimedBy: Player?,
	lastHitAt: number,
	damageBy: { [Player]: number },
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

local function buildModel(spot: Vector3, kindId: string): (Model, ProximityPrompt)
	local kind = Config.CrateKinds[kindId]
	local model = Instance.new("Model")
	model.Name = "Crate"
	local base = CFrame.new(spot + Vector3.new(0, FLOOR_HEIGHT, 0))
		* CFrame.Angles(0, math.pi + rng:NextNumber(-0.6, 0.6), 0) -- face à l'entrée
	local body = Toy.build(model, Toy.Crates[kindId](), base, 1, true)[1]
	body.Name = "Body"
	model.PrimaryPart = body

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = kind.name
	prompt.ActionText = "Hit"
	prompt.MaxActivationDistance = Config.CratePromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par Controllers/Prompts
	prompt.Parent = body

	model:SetAttribute("Kind", kindId)
	model:SetAttribute("MaxHealth", kind.health)
	model:SetAttribute("Health", kind.health)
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

-- Plus grand nombre d'objets possible dans une caisse, bonus compris.
local function maxLoot(kindId: string): number
	return #Config.CrateKinds[kindId].lootCountWeights + 1
end

local function reward(player: Player, data: Types.PlayerSave, crate: Crate)
	local bonusChance = Pricing.boost(data, "treasure")
	local itemIds =
		Loot.rollCrate(crate.zoneId, crate.kindId, bonusChance, random, Pricing.boost(data, "luck"))
	local strength, damage = Pricing.strength(data.cratesOpened), Equipment.damage(data)
	data.cratesOpened += 1
	local items: { Types.OwnedItem } = {}
	for _, itemId in itemIds do
		table.insert(items, { id = itemId, level = 0 })
	end
	local discovered = Inventory.give(player, data, items)
	player:SetAttribute("CratesOpened", data.cratesOpened)
	local reached = Pricing.strength(data.cratesOpened)
	if reached > strength then
		-- Les dégâts affichés ont déjà été refaits par Inventory.give.
		Net.get("LevelUp"):FireClient(player, reached, damage, Equipment.damage(data))
	end
	-- Une découverte a sa propre animation ; les autres objets passent en cartes.
	local known: { Types.OwnedItem } = {}
	local pending = table.clone(discovered)
	for _, item in items do
		local index = table.find(pending, item.id)
		if index then
			table.remove(pending, index)
		else
			table.insert(known, item)
		end
	end
	Net.get("CrateOpened"):FireClient(player, known)
	Inventory.announce(player, discovered)
end

-- Coffre partagé : un tirage séparé pour chaque joueur qui a vraiment aidé. Sinon, seul l'ouvreur est servi.
local function open(player: Player, crate: Crate)
	crates[crate.model] = nil
	crate.model:Destroy()
	local kind = Config.CrateKinds[crate.kindId]
	for helper, damage in crate.damageBy do
		local data = PlayerData.get(helper)
		if helper ~= player and not (kind.shared and damage >= kind.health * Config.CrateShareReward) then
			continue
		end
		if data and Inventory.hasRoom(data, maxLoot(crate.kindId)) then
			reward(helper, data, crate)
		end
	end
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
	local shared = Config.CrateKinds[crate.kindId].shared
	if
		not shared
		and claimedBy
		and claimedBy ~= player
		and now - crate.lastHitAt < Config.CrateClaimSeconds
	then
		Net.get("Notify"):FireClient(player, `{claimedBy.DisplayName} is already opening this crate.`)
		return false
	end
	if not Inventory.hasRoom(data, maxLoot(crate.kindId)) then
		Net.get("Notify"):FireClient(player, "Your inventory is full.")
		return false
	end

	crate.claimedBy = player
	crate.lastHitAt = now
	local critical = rng:NextNumber() < Config.Crit.chance
	local force = Equipment.damage(data) * (if critical then Config.Crit.scale else 1)
	local damage = math.min(force, crate.health)
	crate.health -= damage
	crate.damageBy[player] = (crate.damageBy[player] or 0) + damage
	Net.get("CrateHit"):FireClient(player, crate.position, force, critical)
	if crate.health > 0 then
		crate.model:SetAttribute("Health", crate.health)
		return false
	end
	open(player, crate)
	return true
end

local function spawnCrate(zoneId: string)
	local zone = Config.Zones[zoneId]
	local spot = findSpot(zone)
	if not spot then
		task.delay(zone.respawnSeconds, spawnCrate, zoneId)
		return
	end

	local counts: { [string]: number } = {}
	for _, other in crates do
		if other.zoneId == zoneId then
			counts[other.kindId] = (counts[other.kindId] or 0) + 1
		end
	end
	local kindId = Loot.rollCrateKind(counts, random)
	local model, prompt = buildModel(spot, kindId)
	local crate: Crate = {
		zoneId = zoneId,
		kindId = kindId,
		model = model,
		position = spot,
		health = Config.CrateKinds[kindId].health,
		claimedBy = nil,
		lastHitAt = 0,
		damageBy = {},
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
			crate.damageBy[player] = nil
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
