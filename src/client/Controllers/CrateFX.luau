--!strict
-- Vie des caisses, dégâts affichés et secousse. Purement visuel et local.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color

local SHAKE_SECONDS = 0.18
local SHAKE_ANGLE = math.rad(7)
local DAMAGE_SECONDS = 0.8
local BURST_DISTANCE = 120
local BURST_SHRINK = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local positions: { [Instance]: Vector3 } = {}

local CrateFX = {}

-- Tailles en studs : la barre garde ses proportions à toute distance.
local function showHealth(body: Instance): (Frame, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3.8, 0.85)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 45
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local back = Ui.frame(gui, "Back", UDim2.fromScale(1, 1), C.ink)
	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0.4, 0)
	backCorner.Parent = back
	local track = Ui.frame(back, "Track", UDim2.fromScale(0.95, 0.74), C.redDark)
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.5)
	backCorner:Clone().Parent = track
	local fill = Ui.frame(track, "Fill", UDim2.fromScale(1, 1), C.green)
	backCorner:Clone().Parent = fill
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.48)
	text.Size = UDim2.fromScale(1, 0.92)
	text.Font = Style.Font
	text.TextScaled = true
	text.TextColor3 = C.white
	text.TextStrokeColor3 = C.ink
	text.TextStrokeTransparency = 0
	text.ZIndex = 2
	text.Parent = back
	gui.Parent = body
	return fill, text
end

-- Éclats de bois et pièces quand une caisse cède.
local function burst(position: Vector3)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > BURST_DISTANCE then
		return
	end
	local colors = { C.woodLight, C.wood, C.woodDark, C.gold, C.goldLight }
	for index = 1, 20 do
		local coin = index % 5 >= 3
		local piece = Instance.new("Part")
		piece.Size = if coin then Vector3.new(0.3, 1, 1) else Vector3.new(1.5, 0.4, 0.8)
		if coin then
			piece.Shape = Enum.PartType.Cylinder
		end
		piece.Color = colors[index % 5 + 1]
		piece.Material = Enum.Material.SmoothPlastic
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		piece.CastShadow = false
		piece.CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(index, index * 2, 0)
		local angle = index / 20 * math.pi * 2
		piece.AssemblyLinearVelocity =
			Vector3.new(math.cos(angle) * 16, math.random(28, 48), math.sin(angle) * 16)
		piece.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), 8)
		piece.Parent = Workspace
		TweenService:Create(piece, BURST_SHRINK, { Size = piece.Size * 0.1 }):Play()
		Debris:AddItem(piece, 0.9)
	end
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
	gui.Size = UDim2.fromScale(4, 2)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Style.Font
	label.Text = `-{damage}`
	label.TextScaled = true
	label.TextColor3 = C.goldLight
	label.TextStrokeColor3 = C.ink
	label.TextStrokeTransparency = 0
	label.Parent = gui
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
			text.Text = `{health}/{maxHealth}`
		end
	end
	refresh()
	positions[crate] = crate:GetPivot().Position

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
	CollectionService:GetInstanceRemovedSignal("Crate"):Connect(function(crate)
		local position = positions[crate]
		positions[crate] = nil
		if position then
			burst(position)
		end
	end)
	CollectionService:GetInstanceAddedSignal("Crate"):Connect(attach)
	for _, crate in CollectionService:GetTagged("Crate") do
		task.spawn(attach, crate)
	end
	Net.get("CrateHit").OnClientEvent:Connect(showDamage)
end

return CrateFX
