--!strict
-- Apprentissage : une consigne à la fois et une flèche au sol vers le bon endroit.
-- L'étape est déduite de l'état du joueur, rien de plus n'est sauvegardé.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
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

-- Consigne et destination du moment, ou nil quand tout est appris.
local function currentStep(): (string?, Vector3?)
	local sold, refined = Inventory.stat("ItemsSold"), Inventory.stat("ItemsRefined")
	if sold >= 2 and refined >= 1 then
		return nil, nil
	end
	local plot = Inventory.myPlot()
	if not plot then
		return "Step on a green pad to claim your shop!", freePad()
	end
	local function spot(name: string): Vector3?
		local anchor = plot:FindFirstChild(name)
		return if anchor and anchor:IsA("BasePart") then anchor.Position else nil
	end
	local garage = Config.Zones.garage.center
	if sold == 0 then
		if #Inventory.list(isOnShelf) > 0 then
			return "A customer is checking your price...", nil
		elseif #Inventory.list(isFree) > 0 then
			return "Sell your dirty item on the tablet, behind the counter!", spot("Tablet")
		end
		return "Smash a crate in the garage!", garage
	elseif refined == 0 then
		if #Inventory.list(isFreeAndDirty) > 0 then
			return "Clean items are worth more. Wash one on your workbench!", spot("Workbench")
		end
		return "Smash another crate, then wash what you find!", garage
	elseif #Inventory.list(isFreeAndClean) > 0 then
		return "Now sell it for a better price!", spot("Tablet")
	end
	return "Keep going: smash, wash, sell!", nil
end

local function benchPosition(): Vector3?
	local plot = Inventory.myPlot()
	local bench = plot and plot:FindFirstChild("Workbench")
	return if bench and bench:IsA("BasePart") then bench.Position else nil
end

function Guide.start(gui: ScreenGui)
	local banner = Ui.frame(gui, "Guide", UDim2.fromOffset(560, 52), Color3.fromRGB(74, 48, 118))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 10)
	banner.Visible = false
	Ui.corner(banner, 26)
	Ui.outline(banner, 4)
	Ui.autoScale(banner)
	local label = Ui.text(banner, "", 22, C.goldLight, 3)
	label.Size = UDim2.new(1, -30, 1, 0)
	label.Position = UDim2.fromOffset(15, 0)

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
		local text: string?, position: Vector3? = nil, nil
		if Restore.isCarrying() then
			text, position = "Put the item on your workbench!", benchPosition()
		elseif loaded and Inventory.setting("guide") then
			text, position = currentStep()
		end
		banner.Visible = text ~= nil
		label.Text = text or ""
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
