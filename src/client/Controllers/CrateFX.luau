--!strict
-- Vie des caisses, dégâts affichés et secousse. Purement visuel et local.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color

local SHAKE_SECONDS = 0.18
local SHAKE_ANGLE = math.rad(7)
local DAMAGE_SECONDS = 0.8
local BURST_DISTANCE = 90
local BURST_PIECES = 12
local BURST_SHRINK = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local BURST_COLORS: { [string]: { Color3 } } = {
	box = { Color3.fromRGB(222, 176, 120), Color3.fromRGB(184, 134, 84), C.white },
	safe = { C.metal, C.stoneDark, C.stone },
	chest = { C.gold, C.goldLight, Color3.fromRGB(176, 62, 74) },
}
local WOOD = { C.woodLight, C.wood, C.woodDark }

local crates: { [Instance]: { position: Vector3, kindId: string } } = {}

local CrateFX = {}

-- Tailles en studs : la barre garde ses proportions à toute distance.
local function showHealth(body: BasePart, kind: Types.CrateKind): (Frame, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3.8, 0.85)
	-- Au-dessus de la caisse, quelle que soit sa taille.
	local ground = body.Position.Y - body.Size.Y / 2
	gui.StudsOffsetWorldSpace = Vector3.new(0, ground + kind.height + 1.2 - body.Position.Y, 0)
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

-- Éclats et pièces quand une caisse cède.
local function burst(position: Vector3, kindId: string)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > BURST_DISTANCE then
		return
	end
	local colors = BURST_COLORS[kindId] or WOOD
	for index = 1, BURST_PIECES do
		local coin = index % 4 == 0
		local piece = Instance.new("Part")
		piece.Size = if coin then Vector3.new(0.3, 1, 1) else Vector3.new(1.5, 0.4, 0.8)
		if coin then
			piece.Shape = Enum.PartType.Cylinder
		end
		piece.Color = if coin then C.gold else colors[index % #colors + 1]
		piece.Material = Enum.Material.SmoothPlastic
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		piece.CastShadow = false
		piece.CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(index, index * 2, 0)
		local angle = index / BURST_PIECES * math.pi * 2
		piece.AssemblyLinearVelocity =
			Vector3.new(math.cos(angle) * 16, math.random(28, 48), math.sin(angle) * 16)
		piece.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), 8)
		piece.Parent = Workspace
		TweenService:Create(piece, BURST_SHRINK, { Size = piece.Size * 0.1 }):Play()
		Debris:AddItem(piece, 0.9)
	end
end

local function showDamage(position: Vector3, damage: number, critical: boolean)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position + Vector3.new(math.random(-15, 15) / 10, 8, 0)
	local gui = Instance.new("BillboardGui")
	gui.Size = if critical then UDim2.fromScale(7.5, 3.2) else UDim2.fromScale(4, 2)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Style.Font
	label.Text = if critical then `CRIT -{damage}!` else `-{damage}`
	label.TextScaled = true
	label.TextColor3 = if critical then C.red else C.goldLight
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
	local kindId = crate:GetAttribute("Kind")
	local kind = if typeof(kindId) == "string" then Config.CrateKinds[kindId] else nil
	if not body or not body:IsA("BasePart") or not kind then
		return
	end
	local fill, text = showHealth(body, kind)
	-- Un coffre partagé se reconnaît de loin.
	if kind.shared then
		local call =
			Ui.text(body:FindFirstChildOfClass("BillboardGui") :: Instance, "TEAM CHEST", 20, C.goldLight, 2)
		call.Size = UDim2.fromScale(1.6, 0.9)
		call.Position = UDim2.fromScale(-0.3, -0.95)
		call.TextScaled = true
	end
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
	crates[crate] = { position = crate:GetPivot().Position, kindId = kindId :: string }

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
		local info = crates[crate]
		crates[crate] = nil
		if info then
			burst(info.position, info.kindId)
		end
	end)
	CollectionService:GetInstanceAddedSignal("Crate"):Connect(attach)
	for _, crate in CollectionService:GetTagged("Crate") do
		task.spawn(attach, crate)
	end
	Net.get("CrateHit").OnClientEvent:Connect(showDamage)
end

return CrateFX
