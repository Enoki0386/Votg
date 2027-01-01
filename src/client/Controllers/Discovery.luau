--!strict
-- Première fois qu'on obtient un objet : silhouette noire qui tourne de plus en plus vite, éclair,
-- puis l'objet en couleurs avec sa rareté, sa probabilité et sa valeur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color
local SPIN_SECONDS = 1.9
local HOLD_SECONDS = 5 -- puis l'écran se ferme tout seul
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Discovery = {}

local function play(gui: ScreenGui, itemId: string)
	local def = Items[itemId]
	if not def then
		return
	end
	local rarity = Config.Rarities[def.rarity]
	local overlay = Ui.frame(gui, "Discovery", UDim2.fromScale(1, 1), C.ink)
	overlay.BackgroundTransparency = 1
	overlay.Active = true
	TweenService:Create(overlay, FADE, { BackgroundTransparency = 0.25 }):Play()
	local center = Ui.frame(overlay, "Center", UDim2.fromOffset(560, 560))
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	Ui.autoScale(center)
	local stage = Ui.frame(center, "Stage", UDim2.fromOffset(300, 300))
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.new(0.5, 0, 0, 60)
	local icon, orbit = Ui.icon(stage, Toy.item(itemId, 1), UDim2.fromScale(1, 1))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ImageColor3 = Color3.new(0, 0, 0)
	icon.ZIndex = 2
	local glow = Ui.frame(stage, "Glow", UDim2.fromScale(0.9, 0.9), rarity.color)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.BackgroundTransparency = 0.55
	Ui.corner(glow, 150)
	local pulse = Instance.new("UIScale")
	pulse.Parent = stage

	local skipped = false
	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 20
	button.Parent = overlay
	button.Activated:Connect(function()
		skipped = true
	end)

	-- Silhouette : la rotation accélère et l'objet grossit par à-coups.
	local angle, elapsed = 0, 0
	while elapsed < SPIN_SECONDS and not skipped do
		local delta = RunService.RenderStepped:Wait()
		elapsed += delta
		local progress = math.min(elapsed / SPIN_SECONDS, 1)
		angle += delta * (2 + 22 * progress * progress)
		orbit(angle)
		pulse.Scale = 0.7 + 0.3 * progress + 0.05 * math.sin(elapsed * (10 + 20 * progress))
	end

	-- Éclair, puis l'objet en couleurs.
	local flash = Ui.frame(overlay, "Flash", UDim2.fromScale(1, 1), C.white)
	flash.ZIndex = 15
	TweenService:Create(flash, FADE, { BackgroundTransparency = 1 }):Play()
	icon.ImageColor3 = C.white
	Ui.rays(stage, rarity.color, 620)
	Ui.pop(pulse, 1.1)
	local function line(text: string, y: number, size: number, color: Color3)
		local label = Ui.text(center, text, size, color, 4)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, size + 10)
		label.ZIndex = 4
		local scale = Instance.new("UIScale")
		scale.Parent = label
		Ui.pop(scale, 1)
	end
	line("NEW ITEM!", 0, 46, C.goldLight)
	line(def.name, 372, 42, C.white)
	line(rarity.name, 424, 30, rarity.color:Lerp(C.white, 0.25))
	line(`Chance: {Format.percent(Loot.chance(itemId))}`, 464, 26, C.blueLight)
	line(`Value: {Format.coins(def.value)}`, 500, 28, C.goldLight)

	skipped = false
	elapsed = 0
	angle = 0
	while elapsed < HOLD_SECONDS and not (skipped and elapsed > 0.5) do
		local delta = RunService.RenderStepped:Wait()
		elapsed += delta
		angle += delta * 1.2
		orbit(angle)
	end
	overlay:Destroy()
end

function Discovery.start()
	local gui = Ui.screen("VotgDiscovery", 20)
	gui.IgnoreGuiInset = true
	local queue: { string } = {}
	local playing = false
	Net.get("Discovered").OnClientEvent:Connect(function(itemIds: { string })
		for _, itemId in itemIds do
			table.insert(queue, itemId)
		end
		if playing then
			return
		end
		playing = true
		while #queue > 0 do
			play(gui, table.remove(queue, 1) :: string)
		end
		playing = false
	end)
end

return Discovery
