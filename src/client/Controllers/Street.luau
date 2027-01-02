--!strict
-- Petits animaux de la rue : ils vont et viennent, et apparaissent ou disparaissent seulement au bout de la rue.
-- Quand le serveur annonce un achat, le plus proche entre dans la boutique et repart avec l'objet.
-- Purement visuel : la vente, elle, est faite par le serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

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
local NEAR_DISTANCE = 90 -- au-delà, un animal est redessiné une image sur trois
local BUBBLE_COLORS: { [Types.Verdict]: Color3 } = {
	steal = C.green,
	fair = C.gold,
	pricey = C.orange,
	absurd = C.red,
}

type Pet = {
	seed: number,
	model: Model,
	position: Vector3,
	heading: number,
	path: { Vector3 },
	speed: number,
	onArrive: () -> (),
	busy: boolean, -- en visite dans une boutique
	pause: number, -- temps d'arrêt restant
	size: number, -- 0 à 1, pour apparaître et disparaître en douceur
	leaving: boolean,
	phase: number,
}

local pets: { Pet } = {}
local rng = Random.new()
local nextSeed = rng:NextInteger(0, 1000)

local Street = {}

local stroll: (pet: Pet) -> ()

local function lane(): number
	return (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(4, 9.5)
end

local function buildModel(seed: number): Model
	local model = Instance.new("Model")
	model.Name = "Pet"
	Toy.build(model, Toy.pet(seed), CFrame.new())
	model.WorldPivot = CFrame.new()
	return model
end

-- Apparaît au bout de la rue, puis remonte vers la place.
local function spawnPet(z: number?): Pet
	nextSeed += 1
	local pet: Pet
	pet = {
		seed = nextSeed,
		model = buildModel(nextSeed),
		position = Vector3.new(lane(), STREET_Y, z or Config.StreetEnd),
		heading = 0,
		path = {},
		speed = WALK_SPEED,
		onArrive = function()
			stroll(pet)
		end,
		busy = false,
		pause = 0,
		size = 0,
		leaving = false,
		phase = rng:NextNumber(0, 6),
	}
	pet.model:ScaleTo(0.05)
	pet.model.Parent = Workspace
	table.insert(pets, pet)
	stroll(pet)
	return pet
end

-- Jusqu'au bout de la rue, puis disparition.
local function walkAway(pet: Pet)
	pet.path = { Vector3.new(lane(), STREET_Y, Config.StreetEnd) }
	pet.speed = WALK_SPEED * rng:NextNumber(0.85, 1.25)
	pet.onArrive = function()
		pet.leaving = true
	end
end

stroll = function(pet: Pet)
	pet.busy = false
	pet.path = { Vector3.new(lane(), STREET_Y, Config.StreetStart + rng:NextNumber(0, 12)) }
	pet.speed = WALK_SPEED * rng:NextNumber(0.85, 1.25)
	pet.onArrive = function()
		pet.pause = rng:NextNumber(0.5, 2.5)
		walkAway(pet)
	end
end

local function say(pet: Pet, visit: Types.Visit)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Adornee = pet.model:FindFirstChildWhichIsA("BasePart") :: BasePart
	gui.Size = UDim2.fromOffset(300, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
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
	gui.Parent = pet.model
	task.delay(TALK_SECONDS, function()
		gui:Destroy()
	end)
end

-- L'objet acheté repart sur le dos de l'animal.
local function carry(pet: Pet, visit: Types.Visit)
	local pivot = pet.model:GetPivot()
	Toy.build(pet.model, Toy.item(visit.itemId, visit.level), pivot * CFrame.new(0, 2.5, 0.9), 0.4)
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
	local best: Pet?, bestDistance = nil, math.huge
	for _, pet in pets do
		local distance = math.abs(pet.position.Z - floor.Position.Z)
		if not pet.busy and not pet.leaving and distance < bestDistance then
			best, bestDistance = pet, distance
		end
	end
	local pet = best or spawnPet()
	pet.busy = true
	pet.pause = 0

	local function at(x: number, y: number, z: number): Vector3
		return floor.CFrame * Vector3.new(x, y, z)
	end
	-- Face à l'étagère de l'objet, côté client du comptoir. Hauteurs relatives au centre de « Floor ».
	local column = (visit.slot - 1) % (Config.ShelvesPerPlot / 2)
	local stand = at((1.5 - column) * 5, 0.67, 10.5)
	local door, gate = at(0, 0.67, -7), at(0, 0.45, -30)
	pet.path = { gate, door, stand }
	local length, from = 0, pet.position
	for _, point in pet.path do
		length += (point - from).Magnitude
		from = point
	end
	-- Il arrive au moment où le serveur conclut la vente.
	pet.speed = length / Config.VisitWalkSeconds
	pet.onArrive = function()
		pet.pause = TALK_SECONDS
		say(pet, visit)
		task.delay(TALK_SECONDS * 0.6, function()
			if pet.model.Parent then
				carry(pet, visit)
			end
		end)
		walkAway(pet)
		table.insert(pet.path, 1, gate)
		table.insert(pet.path, 1, door)
	end
end

local function remove(index: number)
	pets[index].model:Destroy()
	table.remove(pets, index)
end

local frame = 0

local function step(delta: number)
	frame += 1
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for index = #pets, 1, -1 do
		local pet = pets[index]
		if pet.leaving or pet.size < 1 then
			pet.size = math.clamp(pet.size + (if pet.leaving then -1 else 1) * delta / GROW_SECONDS, 0, 1)
			if pet.leaving and pet.size == 0 then
				remove(index)
				continue
			end
			pet.model:ScaleTo(math.max(pet.size, 0.05))
		end

		local moving = false
		if pet.pause > 0 then
			pet.pause -= delta
		elseif not pet.leaving then
			local target = pet.path[1]
			if target then
				local offset = target - pet.position
				local distance = pet.speed * delta
				if offset.Magnitude <= distance then
					pet.position = target
					table.remove(pet.path, 1)
					if #pet.path == 0 then
						pet.onArrive()
					end
				else
					moving = true
					pet.position += offset.Unit * distance
					local wanted = math.atan2(-offset.X, -offset.Z)
					local turn = (wanted - pet.heading + math.pi) % (2 * math.pi) - math.pi
					pet.heading += turn * math.min(1, delta * 9)
				end
			end
		end

		local away = (pet.position - eye).Magnitude
		if away < NEAR_DISTANCE or (away < VIEW_DISTANCE and (frame + index) % 3 == 0) then
			-- Démarche rebondissante : un petit saut et un balancement de gauche à droite.
			pet.phase += delta * (if moving then 8 + pet.speed * 0.25 else 2.5) * (if away
					< NEAR_DISTANCE
				then 1
				else 3)
			local hop = if moving then math.abs(math.sin(pet.phase)) * 0.7 else 0
			local roll = math.sin(pet.phase) * (if moving then 0.16 else 0.03)
			pet.model:PivotTo(
				CFrame.new(pet.position + Vector3.yAxis * hop)
					* CFrame.Angles(0, pet.heading, 0)
					* CFrame.Angles(0, 0, roll)
			)
		end
	end
end

function Street.start()
	Net.get("ShopVisit").OnClientEvent:Connect(startVisit)
	RunService.RenderStepped:Connect(step)

	-- Au chargement, la rue est déjà habitée ; ensuite on remplace ceux qui sont partis, un par un.
	task.spawn(function()
		local first = true
		while true do
			if not Inventory.setting("pets") then
				for index = #pets, 1, -1 do
					remove(index)
				end
				first = true
			elseif first then
				first = false
				for index = 1, Config.StreetPets do
					local share = (index - 0.5) / Config.StreetPets
					local pet = spawnPet(Config.StreetStart + (Config.StreetEnd - Config.StreetStart) * share)
					-- Une partie s'éloigne déjà : ils ne marchent pas en troupeau.
					if index % 2 == 0 then
						walkAway(pet)
					end
				end
			elseif #pets < Config.StreetPets then
				spawnPet()
			end
			task.wait(rng:NextNumber(2, 5))
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Setting_pets"):Connect(function()
		if not Inventory.setting("pets") then
			for index = #pets, 1, -1 do
				remove(index)
			end
		end
	end)
end

return Street
