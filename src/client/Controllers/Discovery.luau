--!strict
-- Première fois qu'on obtient un objet : silhouette noire qui tourne de plus en plus vite, éclair,
-- puis l'objet en couleurs avec sa rareté, sa probabilité et sa valeur.
-- Fluidité : l'icône 3D et les textes gardent toujours la même taille (les redimensionner à chaque image
-- oblige le moteur à tout redessiner). L'objet grossit par la caméra de l'icône, les textes glissent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Loot = require(ReplicatedStorage.Shared.Loot)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color
local SPIN_SECONDS = 1.7
local MAX_SPIN = 11 -- radians par seconde : plus vite, l'image saute au lieu de tourner
local MAX_DELTA = 1 / 20 -- une image en retard ne fait pas bondir l'animation
local HOLD_SECONDS = 4 -- puis l'écran se ferme tout seul
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local SLIDE = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

export type Line = { text: string, y: number, size: number, color: Color3 }
export type Reveal = {
	pieces: { Toy.Piece },
	cover: { Toy.Piece }?, -- montré à la place de la silhouette jusqu'à l'éclair (œuf)
	color: Color3,
	lines: { Line },
}

local Discovery = {}

-- Joue l'animation et rend la main quand elle est finie.
function Discovery.reveal(gui: ScreenGui, reveal: Reveal)
	local overlay = Ui.frame(gui, "Discovery", UDim2.fromScale(1, 1), C.ink)
	overlay.BackgroundTransparency = 1
	overlay.Active = true
	local center = Ui.frame(overlay, "Center", UDim2.fromOffset(560, 560))
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	Ui.autoScale(center)
	local stage = Ui.frame(center, "Stage", UDim2.fromOffset(300, 300))
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.new(0.5, 0, 0, 60)
	local icon, orbit = Ui.icon(stage, reveal.pieces, UDim2.fromScale(1, 1))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.ImageColor3 = Color3.new(0, 0, 0)
	icon.ZIndex = 2
	local cover: ViewportFrame? = nil
	if reveal.cover then
		local view = Ui.icon(stage, reveal.cover, UDim2.fromScale(1, 1))
		view.AnchorPoint = Vector2.new(0.5, 0.5)
		view.Position = UDim2.fromScale(0.5, 0.5)
		view.ZIndex = 3
		cover = view
		icon.Visible = false
	end
	local glow = Ui.frame(stage, "Glow", UDim2.fromScale(0.9, 0.9), reveal.color)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.BackgroundTransparency = 0.55
	Ui.corner(glow, 150)
	-- Tout est créé d'avance, puis révélé : aucun à-coup au moment de l'éclair.
	local rays = Ui.rays(stage, reveal.color, 620)
	rays.Visible = false
	local flash = Ui.frame(overlay, "Flash", UDim2.fromScale(1, 1), C.white)
	flash.ZIndex = 15
	flash.Visible = false
	local lines: { TextLabel } = {}
	for _, line in reveal.lines do
		local label = Ui.text(center, line.text, line.size, line.color, 4)
		label.Position = UDim2.fromOffset(0, line.y)
		label.Size = UDim2.new(1, 0, 0, line.size + 10)
		label.ZIndex = 4
		label.Visible = false
		table.insert(lines, label)
	end
	orbit(0, 0.6)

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

	-- Une image pour charger, puis l'animation démarre.
	RunService.RenderStepped:Wait()
	TweenService:Create(overlay, FADE, { BackgroundTransparency = 0.25 }):Play()

	-- Silhouette : la rotation accélère en douceur et l'objet s'approche.
	local angle, elapsed = 0, 0
	while elapsed < SPIN_SECONDS and not skipped do
		local delta = math.min(RunService.RenderStepped:Wait(), MAX_DELTA)
		elapsed += delta
		local progress = math.min(elapsed / SPIN_SECONDS, 1)
		angle += delta * (2 + (MAX_SPIN - 2) * progress * progress)
		if cover then
			-- L'œuf se balance de plus en plus fort.
			cover.Rotation = math.sin(elapsed * 16) * (4 + 14 * progress)
		else
			orbit(angle, 0.6 + 0.3 * progress * progress)
		end
	end

	-- Éclair, puis l'objet en couleurs.
	flash.Visible = true
	if cover then
		cover:Destroy()
	end
	icon.Visible = true
	TweenService:Create(flash, FADE, { BackgroundTransparency = 1 }):Play()
	icon.ImageColor3 = C.white
	rays.Visible = true
	for index, label in lines do
		local rest = label.Position
		label.Position = rest + UDim2.fromOffset(0, 24 + index * 6)
		label.Visible = true
		TweenService:Create(label, SLIDE, { Position = rest }):Play()
	end

	skipped = false
	elapsed = 0
	while elapsed < HOLD_SECONDS and not (skipped and elapsed > 0.4) do
		local delta = math.min(RunService.RenderStepped:Wait(), MAX_DELTA)
		elapsed += delta
		-- La rotation ralentit, et l'objet rebondit une fois vers l'avant.
		angle += delta * (1.2 + (MAX_SPIN - 1.2) * math.exp(-elapsed * 5))
		local settle = math.exp(-elapsed * 6) * math.cos(elapsed * 14)
		orbit(angle, 1 - 0.1 * settle)
	end
	overlay:Destroy()
end

local function play(gui: ScreenGui, itemId: string)
	local def = Items[itemId]
	if not def then
		return
	end
	local rarity = Config.Rarities[def.rarity]
	Discovery.reveal(gui, {
		pieces = Toy.item(itemId, 1),
		color = rarity.color,
		lines = {
			{ text = "NEW ITEM!", y = 0, size = 46, color = C.goldLight },
			{ text = def.name, y = 368, size = 42, color = C.white },
			{ text = rarity.name, y = 418, size = 30, color = rarity.color:Lerp(C.white, 0.25) },
			{
				text = `Crate chance: {Format.percent(Loot.chance(itemId))}`,
				y = 456,
				size = 25,
				color = C.blueLight,
			},
			{ text = `Value: {Format.coins(def.value)}`, y = 490, size = 27, color = C.goldLight },
			{ text = Pricing.effectText({ id = itemId, level = 0 }), y = 524, size = 21, color = C.white },
		},
	})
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
