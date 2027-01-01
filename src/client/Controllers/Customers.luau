--!strict
-- Clients PNJ : ils entrent, regardent un objet, disent ce qu'ils pensent du prix, repartent (avec ou sans).
-- Purement visuel : la vente, elle, est faite par le serveur.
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
local VIEW_DISTANCE = 170
local TALK_SECONDS = 3
local FLOOR_Y = 0.65 -- du centre de « Floor » au sol de la boutique
local BUBBLE_COLORS: { [Types.Verdict]: Color3 } = {
	steal = C.green,
	fair = C.gold,
	pricey = C.orange,
	absurd = C.red,
}

type Customer = {
	model: Model,
	origin: CFrame,
	path: { Vector3 }, -- repère de la boutique
	length: number,
	startedAt: number,
	visit: Types.Visit,
	talked: boolean,
	carrying: boolean,
}

local customers: { Customer } = {}
local nextSeed = math.random(0, 1000)

local Customers = {}

-- Position et direction à une distance donnée le long du chemin.
local function along(path: { Vector3 }, distance: number): (Vector3, Vector3)
	for index = 2, #path do
		local from, to = path[index - 1], path[index]
		local length = (to - from).Magnitude
		if distance <= length or index == #path then
			return from:Lerp(to, math.min(distance / length, 1)), (to - from).Unit
		end
		distance -= length
	end
	return path[1], Vector3.zAxis
end

local function say(customer: Customer)
	local head = customer.model.PrimaryPart :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(300, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
	gui.MaxDistance = 110
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local bubble = Ui.frame(gui, "Bubble", UDim2.fromOffset(270, 62), C.white)
	bubble.AnchorPoint = Vector2.new(0.5, 0.5)
	bubble.Position = UDim2.fromScale(0.5, 0.5)
	Ui.corner(bubble, 20)
	Ui.outline(bubble, 4, BUBBLE_COLORS[customer.visit.verdict]:Lerp(C.ink, 0.2))
	local label = Ui.text(bubble, customer.visit.text, 21, C.ink, 0)
	label.Size = UDim2.new(1, -20, 1, -8)
	label.Position = UDim2.fromOffset(10, 4)
	local scale = Ui.autoScale(bubble)
	Ui.pop(scale, scale.Scale)
	gui.Parent = customer.model
end

local function carry(customer: Customer, pivot: CFrame)
	customer.carrying = true
	local pieces = Toy.item(customer.visit.itemId, customer.visit.level)
	-- Porté à bout de bras, devant.
	Toy.build(customer.model, pieces, pivot * CFrame.new(0, 2.4, -1.7), 0.4)
end

local function step(now: number)
	for index = #customers, 1, -1 do
		local customer = customers[index]
		local elapsed = now - customer.startedAt
		local walk = Config.VisitWalkSeconds
		local position: Vector3, direction: Vector3
		local moving = true
		if elapsed < walk then
			position, direction = along(customer.path, customer.length * elapsed / walk)
		elseif elapsed < walk + TALK_SECONDS then
			moving = false
			position = customer.path[#customer.path]
			direction = Vector3.zAxis
			if not customer.talked then
				customer.talked = true
				say(customer)
			end
		elseif elapsed < walk * 2 + TALK_SECONDS then
			local back = elapsed - walk - TALK_SECONDS
			position, direction = along(customer.path, customer.length * (1 - back / walk))
			direction = -direction
		else
			customer.model:Destroy()
			table.remove(customers, index)
			continue
		end
		-- Petits sauts de figurine.
		local hop = if moving then math.abs(math.sin(elapsed * 9)) * 0.55 else 0
		local pivot = customer.origin
			* CFrame.lookAt(position + Vector3.yAxis * hop, position + Vector3.yAxis * hop + direction)
		customer.model:PivotTo(pivot)
		if customer.visit.buys and not customer.carrying and elapsed >= walk + TALK_SECONDS * 0.5 then
			carry(customer, pivot)
		end
	end
end

local function onVisit(visit: Types.Visit)
	local plot = Inventory.plots():FindFirstChild(visit.plot)
	local floor = plot and plot:FindFirstChild("Floor")
	local camera = Workspace.CurrentCamera
	if not floor or not floor:IsA("BasePart") or not camera then
		return
	end
	if (camera.CFrame.Position - floor.Position).Magnitude > VIEW_DISTANCE then
		return
	end
	nextSeed += 1
	local model = Instance.new("Model")
	model.Name = "Customer"
	local origin = floor.CFrame * CFrame.new(0, FLOOR_Y, 0)
	Toy.build(model, Toy.customer(nextSeed), CFrame.new())
	-- Repère au niveau des pieds : c'est lui qu'on déplace.
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root

	-- Face à l'étagère de l'objet, côté client du comptoir.
	local column = (visit.slot - 1) % (Config.ShelvesPerPlot / 2)
	local stand = Vector3.new(6 - column * 4, 0, 10.5)
	local path = { Vector3.new(0, 0, -34), Vector3.new(0, 0, -6), stand }
	local length = 0
	for index = 2, #path do
		length += (path[index] - path[index - 1]).Magnitude
	end
	table.insert(customers, {
		model = model,
		origin = origin,
		path = path,
		length = length,
		startedAt = os.clock(),
		visit = visit,
		talked = false,
		carrying = false,
	})
	model:PivotTo(origin * CFrame.new(path[1]))
	model.Parent = Workspace
end

function Customers.start()
	Net.get("ShopVisit").OnClientEvent:Connect(onVisit)
	RunService.RenderStepped:Connect(function()
		step(os.clock())
	end)
end

return Customers
