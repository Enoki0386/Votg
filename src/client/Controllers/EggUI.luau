--!strict
-- Écran de l'œuf à pets, ouvert devant le nid : le prix, la chance de chaque pet, puis l'éclosion.
-- Le tirage est fait par le serveur ; l'animation montre seulement son résultat.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)
local Discovery = require(script.Parent.Discovery)

local C = Style.Color
local REPLY_TIMEOUT = 3

local EggUI = {}

-- Une case par pet : sa chance en gros, et une coche quand on l'a déjà.
local function addOdds(parent: Instance): (pets: Pets.Owned) -> ()
	local ribbons: { [string]: Frame } = {}
	for index, pet in Pets.List do
		local color = Config.Rarities[pet.rarity].color
		local plate = Ui.plate(parent, pet.id, UDim2.fromOffset(150, 194), color, color:Lerp(C.ink, 0.4), 18)
		plate.base.Position = UDim2.fromOffset(276 + (index - 1) % 3 * 162, 14 + (index - 1) // 3 * 206)
		local icon = Ui.icon(plate.face, Toy.Pets[pet.id](), UDim2.fromOffset(106, 106))
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 6)
		local function line(text: string, y: number, size: number, textColor: Color3)
			local label = Ui.text(plate.face, text, size, textColor, 2.5)
			label.Position = UDim2.fromOffset(4, y)
			label.Size = UDim2.new(1, -8, 0, size + 6)
		end
		line(Format.percent(pet.chance), 110, 29, C.white)
		line(pet.name, 144, 16, C.white)
		line(pet.rarity, 164, 14, color:Lerp(C.white, 0.6))
		local ribbon = Ui.frame(plate.face, "Owned", UDim2.fromOffset(62, 22), C.ink)
		ribbon.Position = UDim2.new(1, -66, 0, 6)
		ribbon.ZIndex = 3
		Ui.corner(ribbon, 8)
		Ui.text(ribbon, "Owned", 14, C.goldLight, 1)
		ribbons[pet.id] = ribbon
	end
	return function(pets)
		for id, ribbon in ribbons do
			ribbon.Visible = pets[id] ~= nil
		end
	end
end

function EggUI.start(gui: ScreenGui)
	local egg = Config.Egg
	local player = Players.LocalPlayer
	local refresh: () -> ()
	local window = Window.new(gui, egg.name, Toy.egg(), Vector2.new(810, 510), function()
		refresh()
	end)
	local well = window.well

	local scene = Ui.frame(well, "Scene", UDim2.fromOffset(250, 270), C.blueLight)
	scene.Position = UDim2.fromOffset(14, 14)
	scene.ClipsDescendants = true
	Ui.corner(scene, 18)
	Ui.outline(scene, 4)
	Ui.rays(scene, C.white, 400)
	local picture = Ui.icon(scene, Toy.egg(), UDim2.fromOffset(240, 240))
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	local note = Ui.text(well, `Already owned? You get {Format.coins(egg.refund)} back.`, 17, C.ink, 0)
	note.Position = UDim2.fromOffset(14, 290)
	note.Size = UDim2.fromOffset(250, 44)
	local showOwned = addOdds(well)

	-- Une demande à la fois : le bouton attend la réponse, puis la fin de l'animation.
	local request = 0
	local busy = false
	local button: Ui.Button
	button = Ui.button(well, "Hatch", UDim2.fromOffset(250, 72), { C.green, C.greenDark }, 25, function()
		request += 1
		local mine = request
		busy = true
		refresh()
		Net.get("HatchEgg"):FireServer()
		task.delay(REPLY_TIMEOUT, function()
			if request == mine and busy then
				busy = false
				refresh()
			end
		end)
	end)
	button.base.Position = UDim2.fromOffset(14, 340)

	refresh = function()
		if window.isOpen() then
			showOwned(Inventory.pets())
			button.set(`Hatch: {Format.coins(egg.price)}`, not busy and Inventory.coins() >= egg.price)
		end
	end
	for _, name in { "Coins", "Pets" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end

	local stage = Ui.screen("VotgEgg", 20)
	stage.IgnoreGuiInset = true
	Net.get("EggHatched").OnClientEvent:Connect(function(petId: string, isNew: boolean)
		local pet = Pets.find(petId)
		if not pet then
			return
		end
		request += 1 -- la réponse est là : le délai d'attente ne compte plus
		busy = true
		local rarity = Config.Rarities[pet.rarity]
		local boosts: { string } = {}
		for _, effectId in Pets.Effects do
			local amount = pet.boosts[effectId]
			if amount then
				table.insert(boosts, `+{math.round(amount * 100)}% {Pets.EffectNames[effectId]}`)
			end
		end
		Discovery.reveal(stage, {
			pieces = Toy.Pets[pet.id](),
			cover = Toy.egg(),
			color = rarity.color,
			lines = {
				{ text = if isNew then "NEW PET!" else "AGAIN!", y = 0, size = 46, color = C.goldLight },
				{ text = pet.name, y = 368, size = 42, color = C.white },
				{
					text = `{rarity.name} - {Format.percent(pet.chance)}`,
					y = 418,
					size = 30,
					color = rarity.color:Lerp(C.white, 0.25),
				},
				{
					text = if isNew
						then table.concat(boosts, "  ")
						else `You already have it: {Format.coins(egg.refund)} back`,
					y = 462,
					size = 23,
					color = C.white,
				},
			},
		})
		busy = false
		refresh()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "EggPrompt" then
			window.open()
		end
	end)
end

return EggUI
