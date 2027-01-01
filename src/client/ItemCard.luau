--!strict
-- Carte d'un objet : fond à la couleur de la rareté, modèle 3D, nom. Utilisée par l'inventaire et le butin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemInfo = require(script.Parent.ItemInfo)
local Ui = require(script.Parent.Ui)

local C = Style.Color

local ItemCard = {}

ItemCard.Width = 124
ItemCard.Height = 146

-- onClick rend la carte cliquable ; la fiche de l'objet s'affiche toujours au survol.
function ItemCard.new(parent: Instance, item: Types.OwnedItem, onClick: (() -> ())?): Frame
	local itemId = item.id
	local def = Items[itemId]
	local rarity = Config.Rarities[def.rarity]
	local dark = rarity.color:Lerp(C.ink, 0.4)
	local plate = Ui.plate(
		parent,
		"Card",
		UDim2.fromOffset(ItemCard.Width, ItemCard.Height),
		rarity.color:Lerp(C.white, 0.15),
		dark,
		16
	)
	local glow = Ui.frame(plate.face, "Glow", UDim2.fromOffset(96, 96), C.white)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.47)
	glow.BackgroundTransparency = 0.68
	Ui.corner(glow, 48)

	local icon = Ui.icon(plate.face, Toy.item(itemId, item.level), UDim2.fromOffset(98, 98))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.47)

	local rarityLabel = Ui.text(plate.face, rarity.name, 14, rarity.color:Lerp(C.white, 0.45), 2)
	rarityLabel.Size = UDim2.new(1, -16, 0, 18)
	rarityLabel.Position = UDim2.fromOffset(8, 5)
	rarityLabel.TextXAlignment = Enum.TextXAlignment.Left

	local name = Ui.text(plate.face, def.name, 17, C.white, 2.5)
	name.Size = UDim2.new(1, -8, 0, 36)
	name.AnchorPoint = Vector2.new(0, 1)
	name.Position = UDim2.new(0, 4, 1, -3)
	name.TextYAlignment = Enum.TextYAlignment.Bottom
	name.LineHeight = 0.85

	local level = Style.Levels[item.level + 1]
	local badge = Ui.frame(plate.face, "Level", UDim2.fromOffset(64, 20), level.color)
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, 6, 0, 24)
	badge.Rotation = 8
	Ui.corner(badge, 10)
	Ui.outline(badge, 2.5)
	Ui.text(badge, level.name, 13, C.white, 1.5)

	if onClick then
		Ui.clickable(plate, onClick)
	end
	ItemInfo.attach(plate.base, item)
	return plate.base
end

return ItemCard
