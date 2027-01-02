--!strict
-- Téléportation immédiate, faite par le client (il contrôle déjà son personnage).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color

local SLIDE_SECONDS = 0.35
local LOADING_SECONDS = 0.8

local Teleport = {}

local busy = false
local overlay: Frame

-- Le rideau descend, puis sort par le bas.
local function slide(from: number, to: number, direction: Enum.EasingDirection)
	overlay.Position = UDim2.fromScale(0, from)
	local info = TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, direction)
	local tween = TweenService:Create(overlay, info, { Position = UDim2.fromScale(0, to) })
	tween:Play()
	tween.Completed:Wait()
end

local function move(target: CFrame)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target)
	-- La caméra se place derrière le personnage, face à ce qu'on vient voir.
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CFrame = CFrame.lookAt(target * Vector3.new(0, 7, 13), target * Vector3.new(0, 2, 0))
	end
end

local function go(target: CFrame)
	local character = Players.LocalPlayer.Character
	if busy or not character then
		return
	end
	if (character:GetPivot().Position - target.Position).Magnitude < Config.LoadingScreenDistance then
		move(target)
		return
	end
	busy = true
	overlay.Visible = true
	slide(-1.05, 0, Enum.EasingDirection.Out)
	move(target)
	task.wait(LOADING_SECONDS)
	slide(0, 1.05, Enum.EasingDirection.In)
	overlay.Visible = false
	busy = false
end

function Teleport.toSpawn()
	go(CFrame.new(Config.SpawnPosition + Vector3.new(0, 4, 0)))
end

-- Renvoie false si le joueur n'a pas encore de parcelle.
function Teleport.toShop(): boolean
	local plot = Inventory.myPlot()
	return plot ~= nil and Teleport.toPlot(plot)
end

function Teleport.toPlot(plot: Instance): boolean
	local arrival = plot:FindFirstChild("Arrival")
	if arrival and arrival:IsA("BasePart") then
		go(arrival.CFrame)
		return true
	end
	return false
end

function Teleport.toAuction()
	local house = Workspace:WaitForChild("Map"):WaitForChild("AuctionHouse")
	go((house:WaitForChild("Arrival") :: BasePart).CFrame)
end

function Teleport.toEgg()
	local egg = Workspace:WaitForChild("Map"):WaitForChild("PetEgg")
	go((egg:WaitForChild("Arrival") :: BasePart).CFrame)
end

function Teleport.start()
	local gui = Ui.screen("VotgLoading", 10)
	gui.IgnoreGuiInset = true

	overlay = Ui.frame(gui, "Overlay", UDim2.fromScale(1, 1))
	overlay.BackgroundTransparency = 0
	overlay.Visible = false
	overlay.Active = true
	Ui.gradient(overlay, C.blueLight, C.blueDark)
	for _, edge in { 0, 1 } do
		local band = Ui.frame(overlay, "Edge", UDim2.new(1, 0, 0, 14), C.ink)
		band.AnchorPoint = Vector2.new(0, 1 - edge)
		band.Position = UDim2.fromScale(0, edge)
	end

	local center = Ui.frame(overlay, "Center", UDim2.fromOffset(420, 330))
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	Ui.autoScale(center)
	Ui.rays(center, C.white, 620)
	local icon = Ui.icon(center, Toy.emblem(), UDim2.fromOffset(240, 240))
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0)
	local label = Ui.text(center, "Loading...", 54, C.white, 5)
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.fromScale(0, 1)
	label.Size = UDim2.new(1, 0, 0, 80)
end

return Teleport
