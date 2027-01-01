--!strict
-- Auction house : toutes les 15 minutes, 3 conteneurs au contenu caché vont au plus offrant.
-- Le contenu est tiré par le serveur et n'est jamais envoyé avant l'ouverture, sauf l'objet indice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Bids = require(script.Parent.Bids)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

type Door = { part: BasePart, closed: CFrame, hinge: CFrame, side: number }
type Phase = "preview" | "live" | "opening"
type Container = {
	anchor: BasePart, -- au sol, tourné vers le public ; porte l'état en attributs
	label: TextLabel,
	doors: { Door },
	paint: { BasePart },
	tier: Types.ContainerTier,
	itemIds: { string },
	bids: Bids.Bids,
	phase: Phase,
	endsAt: number,
	rival: string,
	rivalLimit: number,
	rivalAt: number,
	shown: Model?,
}

local ZONE = "garage"
local WARNING_SECONDS = 60

local rng = Random.new()
local containers: { Container } = {}
local screen: TextLabel
local startsAt = 0

local Containers = {}

local function random(): number
	return math.min(rng:NextNumber(), 1 - 1e-9)
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notifyAll(text: string)
	for _, player in Players:GetPlayers() do
		Net.get("Notify"):FireClient(player, text)
	end
end

local function publish(container: Container)
	local anchor, top = container.anchor, Bids.top(container.bids)
	anchor:SetAttribute("Price", if top then top.amount else container.bids.startPrice)
	anchor:SetAttribute("Bidder", if top then top.name else nil)
	anchor:SetAttribute("BidderId", if top and top.player then top.player.UserId else nil)
	anchor:SetAttribute("EndsAt", container.endsAt)
	anchor:SetAttribute("StartsAt", startsAt)
	anchor:SetAttribute("Phase", container.phase)
end

local function setDoors(container: Container, open: number)
	for _, door in container.doors do
		local swing = CFrame.Angles(0, door.side * math.rad(115) * open, 0)
		door.part.CFrame = door.hinge * swing * door.hinge:ToObjectSpace(door.closed)
	end
end

-- Nouveau contenu, portes fermées.
local function refill(container: Container)
	if container.shown then
		container.shown:Destroy()
		container.shown = nil
	end
	setDoors(container, 0)
	local weights = {}
	for _, tier in Config.ContainerTiers do
		table.insert(weights, tier.weight)
	end
	local index = Loot.pickWeighted(weights, random)
	local tier = Config.ContainerTiers[index]
	local itemIds = Loot.rollContainer(tier, ZONE, random)
	local worth = 0
	for _, itemId in itemIds do
		worth += Pricing.value(itemId, 0)
	end
	container.tier = tier
	container.itemIds = itemIds
	container.bids = Bids.new(tier.startPrice)
	container.phase = "preview"
	container.endsAt = 0
	container.rival = Config.Rivals[rng:NextInteger(1, #Config.Rivals)]
	container.rivalLimit = worth * rng:NextNumber(Config.RivalLimit.min, Config.RivalLimit.max)
	for _, part in container.paint do
		part.Color = Style.Containers[index]
	end
	container.anchor:SetAttribute("Tier", index)
	container.anchor:SetAttribute("Count", #itemIds)
	container.anchor:SetAttribute("Hint", itemIds[rng:NextInteger(1, #itemIds)])
	publish(container)
end

local function planRival(container: Container)
	container.rivalAt = now() + rng:NextNumber(Config.RivalDelay.min, Config.RivalDelay.max)
end

local function minimum(container: Container): number
	local top = Bids.top(container.bids)
	local price = if top then top.amount else container.bids.startPrice
	return Pricing.nextBid(price, top ~= nil, Config.ContainerMinRaise)
end

local function extend(container: Container)
	container.endsAt = math.max(container.endsAt, now() + Config.ContainerExtendSeconds)
	planRival(container)
	publish(container)
end

-- Ouvre les portes puis sort les objets un par un devant le conteneur.
local function reveal(container: Container, winner: Player?, discovered: { string })
	for step = 1, 14 do
		setDoors(container, step / 14)
		task.wait(0.05)
	end
	local model = Instance.new("Model")
	model.Name = "Loot"
	container.shown = model
	model.Parent = container.anchor
	for index, itemId in container.itemIds do
		local column, row = (index - 1) % 3, (index - 1) // 3
		local spot = container.anchor.CFrame * CFrame.new((column - 1) * 3.6, 0, -9 - row * 3.6)
		local parts = Toy.build(model, Toy.item(itemId, 0), spot, 0.7)
		local gui = Instance.new("BillboardGui")
		gui.Adornee = parts[1]
		gui.Size = UDim2.fromScale(4.4, 1)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		gui.MaxDistance = 90
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Style.Font
		label.TextScaled = true
		label.Text = Items[itemId].name
		label.TextColor3 = Config.Rarities[Items[itemId].rarity].color:Lerp(Style.Color.white, 0.3)
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = Style.Color.ink
		stroke.Thickness = 2.5
		stroke.Parent = label
		gui.Parent = model
		task.wait(Config.ContainerRevealSeconds)
	end
	if winner and winner.Parent == Players then
		Inventory.announce(winner, discovered)
	end
end

local function finish(container: Container)
	container.phase = "opening"
	local top = Bids.top(container.bids)
	Bids.release(container.bids)
	publish(container)
	local winner = top and top.player
	local data = winner and PlayerData.get(winner)
	if top and winner and data and Wallet.spend(winner, data, top.amount) then
		-- Les objets sont acquis tout de suite ; seule la mise en scène prend du temps.
		local items: { Types.OwnedItem } = {}
		for _, itemId in container.itemIds do
			table.insert(items, { id = itemId, level = 0 })
		end
		local discovered = Inventory.give(winner, data, items)
		PlayerData.saveNow(winner)
		notifyAll(`{winner.DisplayName} won the {container.tier.name} for {Format.coins(top.amount)}!`)
		task.spawn(reveal, container, winner, discovered)
	elseif top then
		notifyAll(`{top.name} won the {container.tier.name} for {Format.coins(top.amount)}!`)
		task.spawn(reveal, container, nil, {})
	end
end

local function bid(player: Player, index: unknown, amount: unknown)
	local container = if typeof(index) == "number" then containers[index] else nil
	local data = PlayerData.get(player)
	local character = player.Character
	if
		not container
		or not data
		or not character
		or container.phase ~= "live"
		or now() >= container.endsAt
	then
		return
	end
	if (character:GetPivot().Position - container.anchor.Position).Magnitude > Config.ContainerReach then
		return
	end
	if typeof(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount == math.huge then
		return
	end
	if amount < minimum(container) then
		Net.get("Notify"):FireClient(player, "Someone already bid higher.")
		return
	end
	if not Inventory.hasRoom(data, #container.itemIds) then
		Net.get("Notify"):FireClient(player, "Not enough room in your inventory.")
		return
	end
	local placed, problem = Bids.place(container.bids, player, amount)
	if not placed then
		Net.get("Notify"):FireClient(player, problem)
		return
	end
	extend(container)
end

local function updateRival(container: Container)
	local top = Bids.top(container.bids)
	if now() < container.rivalAt or (top and not top.player) then
		return
	end
	local amount = minimum(container)
	if amount <= container.rivalLimit then
		Bids.placeRival(container.bids, container.rival, amount)
		extend(container)
	end
end

local function clockText(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

local function updateTexts()
	local live = false
	for _, container in containers do
		local top = Bids.top(container.bids)
		if container.phase == "live" then
			live = true
			container.label.Text =
				`{Format.coins(if top then top.amount else container.bids.startPrice)}\n{clockText(
					container.endsAt - now()
				)}`
		elseif container.phase == "opening" then
			container.label.Text = if top then `SOLD!\n{top.name}` else "NO BIDS"
		else
			container.label.Text = `{container.tier.name}\n{#container.itemIds} items`
		end
	end
	screen.Text = if live
		then "BID NOW!"
		elseif startsAt > now() then `NEXT AUCTION  {clockText(startsAt - now())}`
		else "OPENING..."
end

local function waitUntil(time: number)
	while now() < time do
		updateTexts()
		task.wait(0.5)
	end
end

local function runAuction()
	for _, container in containers do
		container.phase = "live"
		container.endsAt = now() + Config.ContainerBidSeconds
		planRival(container)
		publish(container)
	end
	notifyAll("The container auction is open! Go bid!")
	local running = true
	while running do
		running = false
		for _, container in containers do
			if container.phase == "live" then
				if now() >= container.endsAt then
					finish(container)
				else
					running = true
					updateRival(container)
				end
			end
		end
		updateTexts()
		task.wait(0.25)
	end
	-- Le temps d'ouvrir le dernier conteneur et d'admirer le contenu.
	waitUntil(now() + 6 * Config.ContainerRevealSeconds + Config.ContainerShowSeconds)
end

local function label(parent: Instance): TextLabel
	return parent:FindFirstChild("Label", true) :: TextLabel
end

function Containers.init(house: Instance)
	screen = label(house:WaitForChild("Screen"))
	for index = 1, Config.ContainerCount do
		local model = house:WaitForChild(`Container{index}`)
		local anchor = model:WaitForChild("Anchor") :: BasePart
		local doors: { Door }, paint: { BasePart } = {}, {}
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				local side = part:GetAttribute("Side")
				if typeof(side) == "number" then
					table.insert(doors, {
						part = part,
						closed = part.CFrame,
						hinge = anchor.CFrame * CFrame.new(side * 5.3, 0, -6.5),
						side = side,
					})
				end
				if part:GetAttribute("Paint") then
					table.insert(paint, part)
				end
			end
		end
		local container: Container = {
			anchor = anchor,
			label = label(model:WaitForChild("Tag")),
			doors = doors,
			paint = paint,
			tier = Config.ContainerTiers[1],
			itemIds = {},
			bids = Bids.new(0),
			phase = "preview",
			endsAt = 0,
			rival = "",
			rivalLimit = 0,
			rivalAt = 0,
			shown = nil,
		}
		table.insert(containers, container)
	end

	PlayerData.onReleasing(function(player)
		for _, container in containers do
			if container.phase == "live" and Bids.drop(container.bids, player) then
				publish(container)
			end
		end
	end)
	local allowed = RateLimit.new(0.3)
	Net.get("BidContainer").OnServerEvent:Connect(function(player, index, amount)
		if allowed(player) then
			bid(player, index, amount)
		end
	end)
end

function Containers.start()
	task.spawn(function()
		startsAt = now() + Config.ContainerFirstDelay
		while true do
			local thisStart = startsAt
			for _, container in containers do
				refill(container)
			end
			waitUntil(thisStart - WARNING_SECONDS)
			notifyAll("Container auction in 1 minute!")
			waitUntil(thisStart)
			runAuction()
			startsAt = thisStart + Config.ContainerPeriod
		end
	end)
end

return Containers
