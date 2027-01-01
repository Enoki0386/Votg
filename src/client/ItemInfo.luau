--!strict
-- Fiche d'un objet au survol (ou au toucher) : rareté, état, valeur estimée, prochaine étape d'affinage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Types)
local Ui = require(script.Parent.Ui)

local C = Style.Color
local WIDTH, HEIGHT, GAP = 250, 166, 12

local gui: ScreenGui
local box: Frame
local nameLabel: TextLabel
local stateLabel: TextLabel
local valueLabel: TextLabel
local nextLabel: TextLabel
local owner: GuiObject?

local ItemInfo = {}

local function line(y: number, height: number, size: number, color: Color3): TextLabel
	local label = Ui.text(box, "", size, color, 2.5)
	label.Position = UDim2.fromOffset(14, y)
	label.Size = UDim2.new(1, -28, 0, height)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

function ItemInfo.start()
	gui = Ui.screen("VotgItemInfo", 5)
	box = Ui.frame(gui, "ItemInfo", UDim2.fromOffset(WIDTH, HEIGHT), Color3.fromRGB(74, 48, 118))
	box.Visible = false
	Ui.corner(box, 18)
	Ui.outline(box, 4)
	Ui.autoScale(box)
	nameLabel = line(8, 32, 25, C.white)
	stateLabel = line(40, 24, 18, C.white)
	valueLabel = line(68, 40, 28, C.goldLight)
	nextLabel = line(112, 44, 17, C.blueLight)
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
	stateLabel.TextColor3 = rarity.color:Lerp(C.white, 0.35)
	valueLabel.Text = `Worth ~{Format.coins(Pricing.value(item.id, item.level))}`
	local nextStep = Config.Refinements[item.level + 1]
	local listing = item.listing
	if listing then
		nextLabel.Text = `For sale: {Format.coins(listing.price)}`
	elseif nextStep then
		nextLabel.Text =
			`{nextStep.action} it to reach ~{Format.coins(Pricing.value(item.id, item.level + 1))}`
	else
		nextLabel.Text = "Top condition!"
	end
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
