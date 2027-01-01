--!strict
-- Téléportation immédiate, faite par le client (il contrôle déjà son personnage).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Parent.Ui)

local FADE_SECONDS = 0.25
local LOADING_SECONDS = 0.8

local Teleport = {}

local busy = false
local overlay: Frame
local loadingLabel: TextLabel

local function fade(transparency: number)
	local info = TweenInfo.new(FADE_SECONDS)
	TweenService:Create(overlay, info, { BackgroundTransparency = transparency }):Play()
	local tween = TweenService:Create(loadingLabel, info, { TextTransparency = transparency })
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
	fade(0)
	move(target)
	task.wait(LOADING_SECONDS)
	fade(1)
	overlay.Visible = false
	busy = false
end

function Teleport.toSpawn()
	go(CFrame.new(Config.SpawnPosition + Vector3.new(0, 4, 0)))
end

-- Renvoie false si le joueur n'a pas encore de parcelle.
function Teleport.toShop(): boolean
	local userId = Players.LocalPlayer.UserId
	for _, plot in Workspace:WaitForChild("Map"):WaitForChild("Plots"):GetChildren() do
		local arrival = plot:FindFirstChild("Arrival")
		if plot:GetAttribute("OwnerUserId") == userId and arrival and arrival:IsA("BasePart") then
			go(arrival.CFrame)
			return true
		end
	end
	return false
end

function Teleport.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "VotgLoading"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	overlay = Ui.frame(gui, "Overlay", UDim2.fromScale(1, 1), Ui.Colors.panel)
	overlay.BackgroundTransparency = 1
	overlay.Visible = false
	loadingLabel = Ui.label(overlay, "Loading...", 32, Ui.Colors.text)
	loadingLabel.Size = UDim2.fromScale(1, 1)
	loadingLabel.TextTransparency = 1

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Teleport
