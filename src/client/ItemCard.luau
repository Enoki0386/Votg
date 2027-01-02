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
	local dark = rarity.color:Lerp(C.ink, 0.35)
	local plate =
		Ui.plate(parent, "Card", UDim2.fromOffset(ItemCard.Width, ItemCard.Height), rarity.color, dark, 16)
	-- Éclat à facettes derrière l'objet.
	for _, turn in { 0, 30, 60 } do
		local burst = Ui.frame(plate.face, "Burst", UDim2.fromOffset(72, 72), rarity.color:Lerp(C.white, 0.5))
		burst.AnchorPoint = Vector2.new(0.5, 0.5)
		burst.Position = UDim2.fromScale(0.5, 0.47)
		burst.Rotation = turn + 8
	end

	local icon = Ui.icon(plate.face, Toy.item(itemId, item.level), UDim2.fromOffset(98, 98))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.47)

	local rarityLabel = Ui.text(plate.face, rarity.name, 16, C.white, 2)
	rarityLabel.Size = UDim2.new(1, -16, 0, 18)
	rarityLabel.Position = UDim2.fromOffset(8, 5)
	rarityLabel.TextXAlignment = Enum.TextXAlignment.Left

	local name = Ui.text(plate.face, def.name, 18, C.white, 3)
	name.Size = UDim2.new(1, -8, 0, 36)
	name.AnchorPoint = Vector2.new(0, 1)
	name.Position = UDim2.new(0, 4, 1, -3)
	name.TextYAlignment = Enum.TextYAlignment.Bottom
	name.LineHeight = 0.85

	local level = Style.Levels[item.level + 1]
	local badge = Ui.frame(plate.face, "Level", UDim2.fromOffset(70, 22), level.color)
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, 6, 0, 24)
	badge.Rotation = 8
	Ui.corner(badge, 10)
	Ui.outline(badge, 2.5)
	Ui.text(badge, level.name, 15, C.white, 1.5)

	if onClick then
		Ui.clickable(plate, onClick, true)
	end
	ItemInfo.attach(plate.base, item)
	return plate.base
end

return ItemCard
