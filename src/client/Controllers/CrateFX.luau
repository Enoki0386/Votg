--!strict
-- Secousse et barre de vie des caisses. Purement visuel et local.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local SHAKE_SECONDS = 0.18
local SHAKE_ANGLE = math.rad(7)

local CrateFX = {}

local function showHealth(crate: Model): Frame?
	local body = crate:FindFirstChild("Body")
	if not body then
		return nil
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 60
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(34, 32, 42)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 184, 48)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = body
	return fill
end

local function attach(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local crate: Model = instance
	local fill: Frame? = nil
	local shaking = false

	-- La connexion disparaît avec la caisse quand elle est détruite.
	crate:GetAttributeChangedSignal("HitsLeft"):Connect(function()
		local hitsLeft = crate:GetAttribute("HitsLeft")
		local maxHits = crate:GetAttribute("MaxHits")
		if typeof(hitsLeft) ~= "number" or typeof(maxHits) ~= "number" then
			return
		end
		fill = fill or showHealth(crate)
		if fill then
			fill.Size = UDim2.fromScale(hitsLeft / maxHits, 1)
		end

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
		attach(crate)
	end
end

return CrateFX
