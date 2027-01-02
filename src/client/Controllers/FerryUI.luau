--!strict
-- Écran du passage vers World 2, ouvert depuis la passerelle du bateau : la destination, le prix
-- et le chemin qui reste à faire. Rien n'est débité tant que World 2 n'est pas ouvert.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color
local FILL = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local FerryUI = {}

-- Le bateau vu de côté.
local function boat(): { Toy.Piece }
	local pieces = Toy.ferry()
	for _, piece in pieces do
		piece.cframe = CFrame.Angles(0, math.pi / 2, 0) * piece.cframe
	end
	return pieces
end

function FerryUI.start(gui: ScreenGui)
	local ferry = Config.Ferry
	local player = Players.LocalPlayer
	local refresh: () -> ()
	local window = Window.new(gui, ferry.island, Toy.emblem(), Vector2.new(780, 520), function()
		refresh()
	end)
	local well = window.well

	-- À gauche : le bateau devant des rayons.
	local scene = Ui.frame(well, "Scene", UDim2.new(0, 330, 1, -24))
	scene.Position = UDim2.fromOffset(12, 12)
	scene.ClipsDescendants = true
	scene.BackgroundTransparency = 0
	Ui.gradient(scene, C.blueLight, C.blueDark)
	Ui.corner(scene, 18)
	Ui.outline(scene, 4)
	Ui.rays(scene, C.white, 460)
	local picture = Ui.icon(scene, boat(), UDim2.fromOffset(318, 318))
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.48)
	local caption = Ui.text(scene, "All aboard!", 34, C.white, 4)
	caption.AnchorPoint = Vector2.new(0, 1)
	caption.Position = UDim2.new(0, 0, 1, -8)
	caption.Size = UDim2.new(1, 0, 0, 44)

	-- À droite : le billet.
	local function line(y: number, height: number, text: string, size: number, color: Color3, stroke: number)
		local label = Ui.text(well, text, size, color, stroke)
		label.Position = UDim2.fromOffset(358, y)
		label.Size = UDim2.new(1, -370, 0, height)
		label.TextWrapped = true
		return label
	end
	line(14, 40, "Boat ticket", 34, C.white, 4)
	line(58, 56, `A brand new island across the sea.`, 20, C.ink, 0)

	local price = Ui.plate(well, "Price", UDim2.new(1, -370, 0, 96), C.gold, C.goldDark, 18)
	price.base.Position = UDim2.fromOffset(358, 124)
	local coin = Ui.icon(price.face, Toy.coin(), UDim2.fromOffset(74, 74))
	coin.Position = UDim2.fromOffset(24, 8)
	local amount = Ui.text(price.face, Format.coins(ferry.price), 40, C.white, 5)
	amount.Position = UDim2.fromOffset(100, 0)
	amount.Size = UDim2.new(1, -108, 1, -6)

	local status = line(236, 30, "", 22, C.white, 3)
	local track = Ui.frame(well, "Track", UDim2.new(1, -370, 0, 36), C.white)
	track.Position = UDim2.fromOffset(358, 272)
	Ui.corner(track, 18)
	Ui.outline(track, 4)
	local fill = Ui.frame(track, "Fill", UDim2.fromScale(0, 1), C.green)
	Ui.corner(fill, 18)
	local saved = Ui.text(track, "", 20, C.white, 3)
	saved.Size = UDim2.fromScale(1, 1)
	saved.ZIndex = 2

	local button = Ui.button(well, "", UDim2.new(1, -370, 0, 74), { C.green, C.greenDark }, 30, window.close)
	button.base.AnchorPoint = Vector2.new(0, 1)
	button.base.Position = UDim2.new(0, 358, 1, -18)

	refresh = function()
		local value = player:GetAttribute("Coins")
		local coins = if typeof(value) == "number" then value else 0
		local share = math.clamp(coins / ferry.price, 0, 1)
		local ready = share >= 1
		TweenService:Create(fill, FILL, { Size = UDim2.fromScale(share, 1) }):Play()
		fill.Visible = share > 0
		saved.Text = `{Format.number(math.min(coins, ferry.price))} / {Format.number(ferry.price)}`
		status.Text = if ready
			then "You have enough coins!"
			else `{Format.number(ferry.price - coins)} coins to go`
		-- La traversée n'est pas encore ouverte : le bouton attend.
		button.set(if ready then "Opening soon!" else "Keep earning!", false)
	end

	player:GetAttributeChangedSignal("Coins"):Connect(function()
		if window.isOpen() then
			refresh()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "FerryPrompt" then
			window.open()
		end
	end)
end

return FerryUI
