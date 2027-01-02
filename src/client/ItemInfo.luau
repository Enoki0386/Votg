--!strict
-- Fiche d'un objet au survol (ou au toucher) : rareté, état, valeur de base et bonus une fois équipé.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Ui)

local C = Style.Color
local WIDTH, HEIGHT, GAP = 290, 120, 12
local EFFECT_HEIGHT = 22 -- hauteur d'une ligne d'effet

local gui: ScreenGui
local box: Frame
local nameLabel: TextLabel
local stateLabel: TextLabel
local valueLabel: TextLabel
local effectLabel: TextLabel
local outline: UIStroke
local owner: GuiObject?

local ItemInfo = {}

local function line(y: number, height: number, size: number, color: Color3): TextLabel
	local label = Ui.text(box, "", size, color, 0)
	label.Position = UDim2.fromOffset(14, y)
	label.Size = UDim2.new(1, -28, 0, height)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

function ItemInfo.start()
	gui = Ui.screen("VotgItemInfo", 12)
	box = Ui.frame(gui, "ItemInfo", UDim2.fromOffset(WIDTH, HEIGHT), C.panel)
	box.Visible = false
	Ui.corner(box, 18)
	outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Thickness = 5
	outline.Parent = box
	Ui.autoScale(box)
	nameLabel = line(8, 32, 26, C.ink)
	stateLabel = line(40, 24, 18, C.ink)
	valueLabel = line(68, 36, 26, C.goldDark)
	effectLabel = line(106, EFFECT_HEIGHT, 18, C.blueDark)
	effectLabel.TextYAlignment = Enum.TextYAlignment.Top
end

function ItemInfo.hide()
	owner = nil
	box.Visible = false
end

local function place(card: GuiObject)
	local origin = card.AbsolutePosition - gui.AbsolutePosition
	local size, screen = box.AbsoluteSize, gui.AbsoluteSize
	local x = origin.X + card.AbsoluteSize.X + GAP
	if x + size.X > screen.X - GAP then
		x = origin.X - size.X - GAP
	end
	local y = math.clamp(origin.Y, GAP, math.max(GAP, screen.Y - size.Y - GAP))
	box.Position = UDim2.fromOffset(x, y)
end

local function show(card: GuiObject, item: Types.OwnedItem)
	local def = Items[item.id]
	local rarity = Config.Rarities[def.rarity]
	owner = card
	nameLabel.Text = def.name
	stateLabel.Text = `{rarity.name} - {Style.Levels[item.level + 1].name}`
	stateLabel.TextColor3 = rarity.color:Lerp(C.ink, 0.3)
	outline.Color = rarity.color
	valueLabel.Text = `Value: {Format.coins(Pricing.value(item.id, item.level))}`
	local text = Pricing.effectText(item)
	if item.effects then
		text ..= `\nPower pot: {math.round(Pricing.pot(item.id, item.effects) * 100)}%`
	end
	effectLabel.Text = text
	local height = #string.split(text, "\n") * EFFECT_HEIGHT
	effectLabel.Size = UDim2.new(1, -28, 0, height)
	box.Size = UDim2.fromOffset(WIDTH, HEIGHT + height)
	box.Visible = true
	place(card)
end

function ItemInfo.attach(card: GuiObject, item: Types.OwnedItem)
	card.MouseEnter:Connect(function()
		show(card, item)
	end)
	local function leave()
		if owner == card then
			ItemInfo.hide()
		end
	end
	card.MouseLeave:Connect(leave)
	card.Destroying:Connect(leave)
end

return ItemInfo
