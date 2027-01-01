--!strict
-- Vie des caisses, dégâts affichés et secousse. Purement visuel et local.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local Ui = require(script.Parent.Parent.Ui)

local SHAKE_SECONDS = 0.18
local SHAKE_ANGLE = math.rad(7)
local DAMAGE_SECONDS = 0.8

local CrateFX = {}

local function showHealth(body: Instance): (Frame, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4.5, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local back = Ui.frame(gui, "Back", UDim2.fromScale(1, 1), Ui.Colors.panel)
	local fill = Ui.frame(back, "Fill", UDim2.fromScale(1, 1), Color3.fromRGB(220, 80, 60))
	local text = Ui.label(back, "", 14, Ui.Colors.text)
	text.Size = UDim2.fromScale(1, 1)
	text.TextScaled = true
	text.ZIndex = 2
	gui.Parent = body
	return fill, text
end

local function showDamage(position: Vector3, damage: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position + Vector3.new(math.random(-15, 15) / 10, 7, 0)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3, 1.4)
	gui.AlwaysOnTop = true
	local label = Ui.label(gui, `-{damage}`, 20, Color3.fromRGB(255, 220, 80))
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	gui.Parent = anchor
	anchor.Parent = Workspace
	TweenService
		:Create(anchor, TweenInfo.new(DAMAGE_SECONDS), { Position = anchor.Position + Vector3.yAxis * 3 })
		:Play()
	Debris:AddItem(anchor, DAMAGE_SECONDS)
end

local function attach(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local crate: Model = instance
	local body = crate:WaitForChild("Body", 5)
	if not body then
		return
	end
	local fill, text = showHealth(body)
	local shaking = false

	local function refresh()
		local health = crate:GetAttribute("Health")
		local maxHealth = crate:GetAttribute("MaxHealth")
		if typeof(health) == "number" and typeof(maxHealth) == "number" then
			fill.Size = UDim2.fromScale(health / maxHealth, 1)
			text.Text = `{health} / {maxHealth} HP`
		end
	end
	refresh()

	-- La connexion disparaît avec la caisse quand elle est détruite.
	crate:GetAttributeChangedSignal("Health"):Connect(function()
		refresh()
		if shaking then
			return
		end
		shaking = true
		local rest = crate:GetPivot()
		local startedAt = os.clock()
		while crate.Parent and os.clock() - startedAt < SHAKE_SECONDS do
			local progress = (os.clock() - startedAt) / SHAKE_SECONDS
			local angle = math.sin(progress * math.pi * 4) * SHAKE_ANGLE * (1 - progress)
			crate:PivotTo(rest * CFrame.Angles(0, 0, angle))
			RunService.Heartbeat:Wait()
		end
		if crate.Parent then
			crate:PivotTo(rest)
		end
		shaking = false
	end)
end

function CrateFX.start()
	CollectionService:GetInstanceAddedSignal("Crate"):Connect(attach)
	for _, crate in CollectionService:GetTagged("Crate") do
		task.spawn(attach, crate)
	end
	Net.get("CrateHit").OnClientEvent:Connect(showDamage)
end

return CrateFX
