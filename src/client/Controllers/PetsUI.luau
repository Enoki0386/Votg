--!strict
-- Écran des pets du joueur : ici, on choisit ceux qui le suivent. Le catalogue complet est dans le livre (Menu).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)
local Teleport = require(script.Parent.Teleport)

local C = Style.Color
local CARD = Vector2.new(260, 208)

local PetsUI = {}

-- Crée la carte et renvoie de quoi la mettre à jour.
local function addCard(parent: Instance, pet: Types.PetDef, order: number): (following: boolean) -> ()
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
	for _, effectId in Pets.Effects do
		local amount = pet.boosts[effectId]
		if amount then
			line(`+{math.round(amount * 100)}% {Pets.EffectNames[effectId]}`, 126, 60 + row * 21, 17, C.white)
			row += 1
		end
	end

	local following = false
	local button = Ui.button(
		plate.face,
		"",
		UDim2.new(1, -24, 0, 46),
		{ C.green, C.greenDark },
		21,
		function()
			Net.get("EquipPet"):FireServer(pet.id, not following)
		end
	)
	button.base.Position = UDim2.new(0, 12, 1, -54)

	return function(isFollowing)
		following = isFollowing
		button.recolor(if following then { C.red, C.redDark } else { C.blue, C.blueDark })
		button.set(if following then "Unequip" else "Equip", true)
	end
end

function PetsUI.start(gui: ScreenGui): Window.Window
	local refresh: () -> ()
	local window = Window.new(gui, "Pets", "paw", Vector2.new(890, 560), function()
		refresh()
	end)
	local count = Ui.text(window.panel, "", 24)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -74, 0, 14)
	count.Size = UDim2.fromOffset(250, 38)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local go = Ui.button(
		window.panel,
		"Go to the egg",
		UDim2.fromOffset(190, 46),
		{ C.green, C.greenDark },
		22,
		function()
			window.close()
			Teleport.toEgg()
		end
	)
	go.base.Position = UDim2.new(1, -530, 0, 8)

	local scroll = Ui.grid(window.well, CARD)
	local cards: { [string]: (following: boolean) -> () } = {}
	local empty = Ui.text(window.well, "No pets yet. Hatch the egg on the plaza!", 28)
	empty.Size = UDim2.new(1, -80, 1, 0)
	empty.Position = UDim2.fromOffset(40, 0)

	refresh = function()
		if not window.isOpen() then
			return
		end
		local pets = Inventory.pets()
		for index, pet in Pets.List do
			local owned = pets[pet.id]
			if owned ~= nil then
				-- On ne perd jamais un pet : une carte créée reste.
				cards[pet.id] = cards[pet.id] or addCard(scroll, pet, index)
				cards[pet.id](owned)
			end
		end
		empty.Visible = next(pets) == nil
		count.Text = `Following you: {#Pets.equipped(pets)}/{Config.PetSlots}`
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Pets"):Connect(refresh)
	return window
end

return PetsUI
