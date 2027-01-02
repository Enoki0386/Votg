--!strict
-- Écran des pets : une carte par pet, du Common au Mythic. Acheter, puis choisir ceux qui suivent le joueur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color
local CARD = Vector2.new(260, 208)
local BOOSTS: { { id: Types.EffectId, text: string } } = {
	{ id = "charm", text = "Money" },
	{ id = "power", text = "Damage" },
	{ id = "luck", text = "Luck" },
	{ id = "wash", text = "Cleaning" },
}

local PetsUI = {}

-- Crée la carte et renvoie de quoi la mettre à jour.
local function addCard(parent: Instance, pet: Types.PetDef, order: number): (pets: Pets.Owned) -> ()
	local color = Config.Rarities[pet.rarity].color
	local plate = Ui.plate(parent, pet.id, UDim2.fromScale(1, 1), color, color:Lerp(C.ink, 0.4), 18)
	plate.base.LayoutOrder = order
	local icon = Ui.icon(plate.face, Toy.Pets[pet.id](), UDim2.fromOffset(116, 116))
	icon.Position = UDim2.fromOffset(4, 30)

	local function line(text: string, x: number, y: number, size: number, textColor: Color3): TextLabel
		local label = Ui.text(plate.face, text, size, textColor, 2.5)
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.new(1, -x - 8, 0, 24)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end
	line(pet.name, 14, 9, 23, C.white)
	line(pet.rarity, 126, 36, 17, color:Lerp(C.white, 0.6))
	local row = 0
	for _, boost in BOOSTS do
		local amount = pet.boosts[boost.id]
		if amount then
			line(`+{math.round(amount * 100)}% {boost.text}`, 126, 60 + row * 21, 17, C.white)
			row += 1
		end
	end

	local owned, following = false, false
	local button = Ui.button(
		plate.face,
		"",
		UDim2.new(1, -24, 0, 46),
		{ C.green, C.greenDark },
		21,
		function()
			if owned then
				Net.get("EquipPet"):FireServer(pet.id, not following)
			else
				Net.get("BuyPet"):FireServer(pet.id)
			end
		end
	)
	button.base.Position = UDim2.new(0, 12, 1, -54)

	return function(pets)
		owned, following = pets[pet.id] ~= nil, pets[pet.id] == true
		if following then
			button.recolor({ C.red, C.redDark })
			button.set("Unequip", true)
		elseif owned then
			button.recolor({ C.blue, C.blueDark })
			button.set("Equip", true)
		else
			button.recolor({ C.green, C.greenDark })
			button.set(Format.coins(pet.price), Inventory.coins() >= pet.price)
		end
	end
end

function PetsUI.start(gui: ScreenGui): Window.Window
	local refresh: () -> ()
	local window = Window.new(gui, "Pets", Toy.Pets.cat(), Vector2.new(890, 560), function()
		refresh()
	end)
	local count = Ui.text(window.panel, "", 24)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(440, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local scroll = Ui.grid(window.well, CARD)
	local cards: { (pets: Pets.Owned) -> () } = {}
	for index, pet in Pets.List do
		table.insert(cards, addCard(scroll, pet, index))
	end

	refresh = function()
		if not window.isOpen() then
			return
		end
		local pets = Inventory.pets()
		for _, update in cards do
			update(pets)
		end
		count.Text = `Following you: {#Pets.equipped(pets)}/{Config.PetSlots}`
	end
	for _, name in { "Pets", "Coins" } do
		Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(refresh)
	end
	return window
end

return PetsUI
