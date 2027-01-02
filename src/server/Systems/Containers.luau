--!strict
-- Auction house : toutes les 15 minutes, 3 conteneurs au contenu caché vont au plus offrant.
-- Le contenu est tiré par le serveur et n'est jamais envoyé avant l'ouverture, sauf l'objet indice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Bids = require(script.Parent.Bids)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

type Phase = "preview" | "live" | "opening"
type Container = {
	state: Instance, -- porte l'état en attributs, lus par l'écran des enchères
	tier: Types.ContainerTier,
	itemIds: { string },
	bids: Bids.Bids,
	phase: Phase,
	endsAt: number,
	rival: string,
	rivalLimit: number,
	rivalAt: number,
}

local ZONE = "garage"
local WARNING_SECONDS = 60

local rng = Random.new()
local containers: { Container } = {}
local screen: TextLabel
local door: BasePart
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
	local state, top = container.state, Bids.top(container.bids)
	state:SetAttribute("Price", if top then top.amount else container.bids.startPrice)
	state:SetAttribute("Bidder", if top then top.name else nil)
	state:SetAttribute("BidderId", if top and top.player then top.player.UserId else nil)
	state:SetAttribute("EndsAt", container.endsAt)
	state:SetAttribute("StartsAt", startsAt)
	state:SetAttribute("Phase", container.phase)
end

-- Nouveau contenu, encore secret.
local function refill(container: Container)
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
	container.state:SetAttribute("Tier", index)
	container.state:SetAttribute("Contents", nil)
	container.state:SetAttribute("Count", #itemIds)
	container.state:SetAttribute("Hint", itemIds[rng:NextInteger(1, #itemIds)])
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

-- Après la vente, tout le monde voit ce que contenait le conteneur.
local function reveal(container: Container)
	container.state:SetAttribute("Contents", table.concat(container.itemIds, ","))
end

local function finish(container: Container)
	container.phase = "opening"
	local top = Bids.top(container.bids)
	Bids.release(container.bids)
	publish(container)
	local winner = top and top.player
	local data = winner and PlayerData.get(winner)
	if top and winner and data and Wallet.spend(winner, data, top.amount) then
		local items: { Types.OwnedItem } = {}
		for _, itemId in container.itemIds do
			table.insert(items, { id = itemId, level = 0 })
		end
		local discovered = Inventory.give(winner, data, items)
		PlayerData.saveNow(winner)
		notifyAll(`{winner.DisplayName} won the {container.tier.name} for {Format.coins(top.amount)}!`)
		reveal(container)
		Inventory.announce(winner, discovered)
	elseif top then
		notifyAll(`{top.name} won the {container.tier.name} for {Format.coins(top.amount)}!`)
		reveal(container)
	end
end

-- Le joueur est-il devant l'auction house ?
function Containers.isNear(player: Player): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - door.Position).Magnitude <= Config.HouseReach
end

local function bid(player: Player, index: unknown, amount: unknown)
	local container = if typeof(index) == "number" then containers[index] else nil
	local data = PlayerData.get(player)
	if
		not container
		or not data
		or not Containers.isNear(player)
		or container.phase ~= "live"
		or now() >= container.endsAt
	then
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

-- Tableau géant au-dessus du toit : toujours un vrai compte à rebours. En rouge, le temps qu'il reste pour enchérir.
local function updateScreen()
	local closesAt = 0
	for _, container in containers do
		if container.phase == "live" then
			closesAt = math.max(closesAt, container.endsAt)
		end
	end
	if closesAt > 0 then
		screen.Text = `LIVE {clockText(closesAt - now())}`
		screen.TextColor3 = Style.Color.red
	else
		local nextAt = if startsAt > now() then startsAt else startsAt + Config.ContainerPeriod
		screen.Text = clockText(nextAt - now())
		screen.TextColor3 = Style.Color.goldLight
	end
end

local function waitUntil(time: number)
	while now() < time do
		updateScreen()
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
		updateScreen()
		task.wait(0.25)
	end
	waitUntil(now() + Config.ContainerShowSeconds)
end

function Containers.init(house: Instance)
	screen = house:WaitForChild("Screen"):FindFirstChild("Label", true) :: TextLabel
	door = house:WaitForChild("Door") :: BasePart
	for index = 1, Config.ContainerCount do
		local container: Container = {
			state = house:WaitForChild(`Container{index}`),
			tier = Config.ContainerTiers[1],
			itemIds = {},
			bids = Bids.new(0),
			phase = "preview",
			endsAt = 0,
			rival = "",
			rivalLimit = 0,
			rivalAt = 0,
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
		-- Prochain quart d'heure rond : l'heure du serveur est la même partout.
		startsAt = (now() // Config.ContainerPeriod + 1) * Config.ContainerPeriod
		while true do
			local thisStart = startsAt
			for _, container in containers do
				refill(container)
			end
			if now() < thisStart - WARNING_SECONDS then
				waitUntil(thisStart - WARNING_SECONDS)
				notifyAll("Container auction in 1 minute!")
			end
			waitUntil(thisStart)
			runAuction()
			startsAt = thisStart + Config.ContainerPeriod
		end
	end)
end

return Containers
