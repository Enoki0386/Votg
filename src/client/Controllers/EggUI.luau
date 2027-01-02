--!strict
-- Écran de l'œuf à pets, ouvert devant le nid : le prix, la chance de chaque pet, puis l'éclosion.
-- Triple Hatch et Auto Hatch sont des game passes (Config.Passes) : verrouillés tant que le serveur ne les donne pas.
-- Le tirage est fait par le serveur ; l'animation montre seulement son résultat.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
local Discovery = require(script.Parent.Discovery)

local C = Style.Color
local REPLY_TIMEOUT = 3
local SHAKE_SECONDS = 0.8 -- plusieurs œufs, ou tirage automatique : animation courte
local SHOW_SECONDS = 1.3

type Result = { id: string, isNew: boolean }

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

-- Éclosion courte : un à trois œufs côte à côte, qui s'ouvrent ensemble. Un clic passe à la suite.
local function showQuick(gui: ScreenGui, results: { Result })
	local overlay = Ui.frame(gui, "Hatch", UDim2.fromScale(1, 1), C.ink)
	overlay.BackgroundTransparency = 0.3
	overlay.Active = true
	local row = Ui.frame(overlay, "Row", UDim2.fromOffset(#results * 300, 400))
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	Ui.autoScale(row)
	local covers: { ViewportFrame } = {}
	local pets: { Frame } = {}
	for index, result in results do
		local pet = Pets.find(result.id)
		if not pet then
			continue
		end
		local color = Config.Rarities[pet.rarity].color
		local slot = Ui.frame(row, pet.id, UDim2.fromOffset(300, 400))
		slot.Position = UDim2.fromOffset((index - 1) * 300, 0)
		local cover = Ui.icon(slot, Toy.egg(), UDim2.fromOffset(240, 240))
		cover.Position = UDim2.fromOffset(30, 30)
		table.insert(covers, cover)
		local shown = Ui.frame(slot, "Pet", UDim2.fromScale(1, 1))
		shown.Visible = false
		local glow = Ui.frame(shown, "Glow", UDim2.fromOffset(220, 220), color)
		glow.Position = UDim2.fromOffset(40, 40)
		glow.BackgroundTransparency = 0.45
		Ui.corner(glow, 110)
		Ui.icon(shown, Toy.Pets[pet.id](), UDim2.fromOffset(240, 240)).Position = UDim2.fromOffset(30, 30)
		local function line(text: string, y: number, size: number, textColor: Color3)
			local label = Ui.text(shown, text, size, textColor, 4)
			label.Position = UDim2.fromOffset(0, y)
			label.Size = UDim2.new(1, 0, 0, size + 10)
		end
		line(if result.isNew then "NEW!" else `+{Format.coins(Config.Egg.refund)}`, 0, 30, C.goldLight)
		line(pet.name, 280, 32, C.white)
		line(`{pet.rarity} - {Format.percent(pet.chance)}`, 322, 24, color:Lerp(C.white, 0.25))
		table.insert(pets, shown)
	end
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
	local elapsed = 0
	while elapsed < SHAKE_SECONDS and not skipped do
		elapsed += RunService.RenderStepped:Wait()
		for _, cover in covers do
			cover.Rotation = math.sin(elapsed * 18) * (4 + 16 * elapsed / SHAKE_SECONDS)
		end
	end
	for index, cover in covers do
		cover:Destroy()
		pets[index].Visible = true
	end
	skipped = false
	elapsed = 0
	while elapsed < SHOW_SECONDS and not (skipped and elapsed > 0.25) do
		elapsed += RunService.RenderStepped:Wait()
	end
	overlay:Destroy()
end

function EggUI.start(gui: ScreenGui)
	local egg = Config.Egg
	local player = Players.LocalPlayer
	local refresh: () -> ()
	local auto = false -- tirage automatique en marche
	local window = Window.new(gui, egg.name, Toy.egg(), Vector2.new(810, 510), function()
		refresh()
	end, function()
		auto = false
	end)
	local well = window.well

	local scene = Ui.frame(well, "Scene", UDim2.fromOffset(250, 190), C.blueLight)
	scene.Position = UDim2.fromOffset(14, 14)
	scene.ClipsDescendants = true
	Ui.corner(scene, 18)
	Ui.outline(scene, 4)
	Ui.rays(scene, C.white, 400)
	local picture = Ui.icon(scene, Toy.egg(), UDim2.fromOffset(184, 184))
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	local note = Ui.text(well, `Already owned? You get {Format.coins(egg.refund)} back.`, 17, C.ink, 0)
	note.Position = UDim2.fromOffset(14, 208)
	note.Size = UDim2.fromOffset(250, 40)
	local showOwned = addOdds(well)

	-- Une demande à la fois : le bouton attend la réponse, puis la fin de l'animation.
	local request = 0
	local busy = false
	local lastCount = 1 -- le tirage automatique répète le dernier choix
	local function owns(passId: Types.PassId): boolean
		return player:GetAttribute(`Pass_{passId}`) == true
	end
	local function hatch(count: number)
		if busy then
			return
		end
		request += 1
		local mine = request
		lastCount = count
		busy = true
		refresh()
		Net.get("HatchEgg"):FireServer(count)
		task.delay(REPLY_TIMEOUT, function()
			if request == mine and busy then
				busy = false
				auto = false
				refresh()
			end
		end)
	end
	local green, locked = { C.green, C.greenDark }, { C.stone, C.stoneDark }
	local single = Ui.button(well, "", UDim2.fromOffset(250, 50), green, 22, function()
		hatch(1)
	end)
	single.base.Position = UDim2.fromOffset(14, 252)

	-- Bouton lié à un game pass : gris avec un cadenas tant qu'on ne l'a pas, et il propose alors l'achat.
	local function passButton(passId: Types.PassId, y: number, onActivated: () -> ()): Ui.Button
		local button = Ui.button(well, "", UDim2.fromOffset(250, 50), locked, 20, function()
			if owns(passId) then
				onActivated()
			else
				Net.get("BuyPass"):FireServer(passId)
			end
		end)
		button.base.Position = UDim2.fromOffset(14, y)
		local lock = Ui.picture(button.base, "lock", 34)
		lock.Position = UDim2.fromOffset(8, 4)
		lock.ZIndex = 5
		local function show()
			lock.Visible = not owns(passId)
			refresh()
		end
		player:GetAttributeChangedSignal(`Pass_{passId}`):Connect(show)
		lock.Visible = not owns(passId)
		return button
	end
	local triple = passButton("tripleHatch", 308, function()
		hatch(3)
	end)
	local automatic = passButton("autoHatch", 364, function()
		auto = not auto
		refresh()
		if auto then
			hatch(lastCount)
		end
	end)

	refresh = function()
		if window.isOpen() then
			showOwned(Inventory.pets())
			local coins = Inventory.coins()
			single.set(`Hatch: {Format.coins(egg.price)}`, not busy and coins >= egg.price)
			local hasTriple, hasAuto = owns("tripleHatch"), owns("autoHatch")
			triple.recolor(if hasTriple then green else locked)
			triple.set(
				if hasTriple
					then `Hatch x3: {Format.coins(egg.price * 3)}`
					else Config.Passes.tripleHatch.name,
				not hasTriple or (not busy and coins >= egg.price * 3)
			)
			automatic.recolor(
				if not hasAuto then locked elseif auto then { C.red, C.redDark } else { C.blue, C.blueDark }
			)
			automatic.set(
				if not hasAuto
					then Config.Passes.autoHatch.name
					elseif auto then "Stop auto"
					else `Auto hatch x{lastCount}`,
				not hasAuto or auto or coins >= egg.price * lastCount
			)
		end
	end
	for _, name in { "Coins", "Pets" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end

	local stage = Ui.screen("VotgEgg", 20)
	stage.IgnoreGuiInset = true
	-- La suite du tirage automatique, tant que la fenêtre reste ouverte et qu'il reste des pièces.
	local function afterHatch()
		busy = false
		if auto and Inventory.coins() < egg.price * lastCount then
			auto = false
		end
		refresh()
		if auto and window.isOpen() then
			hatch(lastCount)
		end
	end
	Net.get("EggHatched").OnClientEvent:Connect(function(results: { Result })
		if #results > 1 or auto then
			request += 1
			busy = true
			showQuick(stage, results)
			afterHatch()
			return
		end
		local first = results[1]
		local pet = first and Pets.find(first.id)
		if not pet then
			return
		end
		local isNew = first.isNew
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
		afterHatch()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "EggPrompt" then
			window.open()
		end
	end)
end

return EggUI
