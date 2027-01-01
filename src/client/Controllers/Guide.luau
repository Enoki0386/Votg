--!strict
-- Apprentissage : une consigne à la fois et une flèche au sol vers le bon endroit.
-- L'étape est déduite de l'état du joueur, rien de plus n'est sauvegardé.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Restore = require(script.Parent.Restore)

local C = Style.Color

local Guide = {}

local function isFree(item: Types.OwnedItem): boolean
	return item.listing == nil and not item.equipped
end

local function isFreeAndDirty(item: Types.OwnedItem): boolean
	return isFree(item) and item.level == 0
end

local function isFreeAndClean(item: Types.OwnedItem): boolean
	return isFree(item) and item.level > 0
end

local function isOnShelf(item: Types.OwnedItem): boolean
	return item.listing ~= nil and item.listing.kind == "shelf"
end

local function freePad(): Vector3?
	local character = Players.LocalPlayer.Character
	local from = if character then character:GetPivot().Position else Config.SpawnPosition
	local best: Vector3?, bestDistance = nil, math.huge
	for _, plot in Inventory.plots():GetChildren() do
		local pad = plot:FindFirstChild("ClaimPad")
		if plot:GetAttribute("OwnerUserId") == nil and pad and pad:IsA("BasePart") then
			local distance = (pad.Position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = pad.Position, distance
			end
		end
	end
	return best
end

type Step = { index: number, title: string, text: string, target: Vector3? }

local STEP_COUNT = 7

local function isForBench(item: Types.OwnedItem): boolean
	return isFreeAndDirty(item) and Pricing.benchGrade(item.id) <= Inventory.stat("BenchGrade")
end

-- Consigne et destination du moment, ou nil quand tout est appris.
-- L'établi amélioré une fois marque la fin : c'est la dernière chose à découvrir.
local function currentStep(): Step?
	local sold, refined = Inventory.stat("ItemsSold"), Inventory.stat("ItemsRefined")
	local grade = Inventory.stat("BenchGrade")
	if grade >= 2 then
		return nil
	end
	local function step(index: number, title: string, text: string, target: Vector3?): Step
		return { index = index, title = title, text = text, target = target }
	end
	local plot = Inventory.myPlot()
	if not plot then
		return step(1, "Get your pawn shop", "Step on a green pad to claim a shop.", freePad())
	end
	local function spot(name: string): Vector3?
		local anchor = plot:FindFirstChild(name)
		return if anchor and anchor:IsA("BasePart") then anchor.Position else nil
	end
	local garage = Config.Zones.garage.center
	if sold == 0 then
		if #Inventory.list(isOnShelf) > 0 then
			return step(3, "Wait for a customer", "Good price? A customer comes in and buys it!", nil)
		elseif #Inventory.list(isFree) > 0 then
			return step(
				3,
				"Sell it",
				"Put it on your shelves with the tablet, behind the counter.",
				spot("Tablet")
			)
		end
		return step(2, "Find something to sell", "Smash a crate in the garage. Big ones hold more!", garage)
	elseif refined == 0 then
		if #Inventory.list(isForBench) > 0 then
			return step(
				4,
				"Clean a Common item",
				"Clean items are worth more. Go to your workbench!",
				spot("Workbench")
			)
		elseif #Inventory.list(isFreeAndDirty) > 0 then
			return step(
				4,
				"Find a Common item",
				"Your workbench is grade 1: it only cleans Common items for now.",
				garage
			)
		end
		return step(4, "Find a Common item", "Smash crates, then wash what you find.", garage)
	elseif sold < 2 and #Inventory.list(isFreeAndClean) > 0 then
		return step(5, "Sell the clean item", "Same item, better price!", spot("Tablet"))
	elseif #Inventory.list(function(item)
		return item.equipped ~= nil
	end) == 0 then
		if #Inventory.list(isFree) == 0 then
			return step(
				6,
				"Find an item to keep",
				"Smash a crate: you will show this one in your shop.",
				garage
			)
		end
		return step(
			6,
			"Show an item on a pedestal",
			"You get its bonus, and other players can see it.",
			spot("Pedestal1")
		)
	end
	local cost = Config.BenchGrades[2].cost
	if Inventory.coins() < cost then
		return step(
			7,
			`Save {Format.coins(cost)}`,
			"Grade 2 lets your workbench clean Uncommon items. Smash, wash, sell!",
			nil
		)
	end
	return step(7, "Upgrade your workbench", "Each grade cleans one more rarity.", spot("Workbench"))
end

local function benchPosition(): Vector3?
	local plot = Inventory.myPlot()
	local bench = plot and plot:FindFirstChild("Workbench")
	return if bench and bench:IsA("BasePart") then bench.Position else nil
end

function Guide.start(gui: ScreenGui)
	local banner = Ui.frame(gui, "Guide", UDim2.fromOffset(620, 74), Color3.fromRGB(74, 48, 118))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 10)
	banner.Visible = false
	Ui.corner(banner, 26)
	Ui.outline(banner, 4)
	Ui.autoScale(banner)
	local badge = Ui.frame(banner, "Step", UDim2.fromOffset(62, 42), C.gold)
	badge.Position = UDim2.fromOffset(14, 16)
	Ui.corner(badge, 16)
	Ui.outline(badge, 3)
	local badgeText = Ui.text(badge, "", 22, C.white, 3)
	local title = Ui.text(banner, "", 25, C.goldLight, 3)
	title.Size = UDim2.new(1, -104, 0, 34)
	title.Position = UDim2.fromOffset(90, 5)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local detail = Ui.text(banner, "", 18, C.white, 2.5)
	detail.Size = UDim2.new(1, -104, 0, 30)
	detail.Position = UDim2.fromOffset(90, 37)
	detail.TextXAlignment = Enum.TextXAlignment.Left

	-- Chemin lumineux du joueur vers l'objectif.
	local target = Instance.new("Part")
	target.Name = "GuideTarget"
	target.Anchored = true
	target.CanCollide = false
	target.CanQuery = false
	target.CanTouch = false
	target.Transparency = 1
	target.Size = Vector3.one
	target.Parent = Workspace
	local finish = Instance.new("Attachment")
	finish.Parent = target
	local start = Instance.new("Attachment")
	start.Position = Vector3.new(0, -2, 0)
	local beam = Instance.new("Beam")
	beam.Attachment0 = start
	beam.Attachment1 = finish
	beam.Color = ColorSequence.new(C.goldLight, C.gold)
	beam.Width0 = 0.5
	beam.Width1 = 1.4
	beam.LightEmission = 0.4
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Transparency = NumberSequence.new(0.25)
	beam.Enabled = false
	beam.Parent = target

	local elapsed = 1
	RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.3 then
			return
		end
		elapsed = 0
		-- Coins arrive avec la sauvegarde : avant, l'étape serait fausse.
		local loaded = Players.LocalPlayer:GetAttribute("Coins") ~= nil
		local current: Step? = nil
		if Restore.isBusy() then
			-- L'établi a ses propres explications.
			current = nil
		elseif Restore.isCarrying() then
			current = {
				index = 4,
				title = "Put it on your workbench",
				text = "Walk to the bench and press Clean.",
				target = benchPosition(),
			}
		elseif loaded and Inventory.setting("guide") then
			current = currentStep()
		end
		banner.Visible = current ~= nil
		local position: Vector3? = nil
		if current then
			badgeText.Text = `{current.index}/{STEP_COUNT}`
			title.Text = current.title
			detail.Text = current.text
			position = current.target
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and position and (root :: BasePart).Position ~= position then
			start.Parent = root
			target.Position = position
			beam.Enabled = ((root :: BasePart).Position - position).Magnitude > 8
		else
			beam.Enabled = false
		end
	end)
end

return Guide
