--!strict
-- Atelier : choisir un objet, payer l'étape et frotter jusqu'à ce qu'il brille.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local ItemCard = require(script.Parent.Parent.ItemCard)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color
local RUB_DISTANCE = 1500 -- pixels à frotter pour finir une étape
local REPLY_TIMEOUT = 3
local SPOTS = {
	{ 0.3, 0.3, 58 },
	{ 0.64, 0.26, 44 },
	{ 0.5, 0.52, 66 },
	{ 0.27, 0.68, 46 },
	{ 0.72, 0.62, 56 },
	{ 0.52, 0.8, 38 },
}
-- Ce qu'on enlève à chaque étape : boue, traces ternes, rayures.
local SPOT_COLORS = { C.woodDark, C.stoneDark, C.orangeDark }

local WorkshopUI = {}

function WorkshopUI.start(gui: ScreenGui)
	local step = 1
	local selected: string? = nil
	local rubbed = 0
	local waiting = false
	local lastPosition: Vector2? = nil
	local station: BasePart? = nil
	local render: () -> ()

	local window = Window.new(gui, "Workshop", Toy.Stations.polish(), Vector2.new(860, 520), function()
		render()
	end, function()
		selected = nil
	end)
	local left = Ui.frame(window.well, "List", UDim2.new(0, 440, 1, 0))
	local scroll = Ui.grid(left, Vector2.new(ItemCard.Width, ItemCard.Height))
	local empty = Ui.text(left, "", 24)
	empty.Size = UDim2.new(1, -60, 1, 0)
	empty.Position = UDim2.fromOffset(30, 0)

	local right = Ui.frame(window.well, "Bench", UDim2.new(1, -456, 1, -16), C.blueDark)
	right.Position = UDim2.fromOffset(448, 8)
	Ui.corner(right, 16)
	local name = Ui.text(right, "", 26)
	name.Size = UDim2.new(1, -16, 0, 34)
	name.Position = UDim2.fromOffset(8, 8)
	local change = Ui.text(right, "", 20, C.goldLight, 2.5)
	change.Size = UDim2.new(1, -16, 0, 26)
	change.Position = UDim2.fromOffset(8, 42)

	local zone = Ui.frame(right, "Rub", UDim2.fromOffset(230, 230), C.blueLight)
	zone.AnchorPoint = Vector2.new(0.5, 0)
	zone.Position = UDim2.new(0.5, 0, 0, 76)
	zone.Active = true
	Ui.corner(zone, 24)
	Ui.outline(zone, 4)

	local bar = Ui.frame(right, "Progress", UDim2.fromOffset(300, 24), C.ink)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 320)
	Ui.corner(bar, 12)
	Ui.outline(bar, 3)
	local fill = Ui.frame(bar, "Fill", UDim2.fromScale(0, 1), C.green)
	Ui.corner(fill, 12)
	local hint = Ui.text(right, "", 20, C.white, 2.5)
	hint.Size = UDim2.new(1, -16, 0, 50)
	hint.Position = UDim2.fromOffset(8, 352)

	local spots: { Frame } = {}

	local function canAfford(): boolean
		local item = selected and Inventory.get(selected)
		local cost = item and Pricing.refineCost(item.id, item.level)
		return cost ~= nil and Inventory.coins() >= cost
	end

	local function showProgress()
		local progress = math.clamp(rubbed / RUB_DISTANCE, 0, 1)
		fill.Size = UDim2.fromScale(progress, 1)
		for index, spot in spots do
			-- Les taches partent l'une après l'autre.
			local share = math.clamp(progress * #spots - (index - 1), 0, 1)
			spot.BackgroundTransparency = 0.25 + share * 0.75
		end
	end

	local function showBench()
		rubbed = 0
		waiting = false
		lastPosition = nil
		Ui.clear(zone)
		table.clear(spots)
		local item = selected and Inventory.get(selected)
		local refinement = Config.Refinements[step]
		bar.Visible = item ~= nil
		if not item then
			name.Text = refinement.action
			change.Text = ""
			hint.Text = "Pick an item on the left."
			return
		end
		name.Text = Items[item.id].name
		change.Text = `Worth ~{Format.number(Pricing.value(item.id, item.level))} > ~{Format.number(
			Pricing.value(item.id, step)
		)}`
		local icon = Ui.icon(zone, Toy.item(item.id, item.level), UDim2.fromScale(0.92, 0.92))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		for _, info in SPOTS do
			local spot = Ui.frame(zone, "Spot", UDim2.fromOffset(info[3], info[3] * 0.8), SPOT_COLORS[step])
			spot.AnchorPoint = Vector2.new(0.5, 0.5)
			spot.Position = UDim2.fromScale(info[1], info[2])
			spot.ZIndex = 3
			Ui.corner(spot, info[3] // 2)
			table.insert(spots, spot)
		end
		showProgress()
		local cost = Pricing.refineCost(item.id, item.level) or 0
		if canAfford() then
			hint.Text = `Rub the item to {string.lower(refinement.action)} it!\nCost: {Format.coins(cost)}`
		else
			hint.Text = `You need {Format.coins(cost)}. Sell something first!`
		end
	end

	render = function()
		if not window.isOpen() then
			return
		end
		window.setTitle(Config.Refinements[step].action)
		local entries = Inventory.list(function(item)
			return item.level == step - 1 and item.listing == nil
		end)
		local found = false
		Ui.clear(scroll)
		for index, entry in entries do
			found = found or entry.uid == selected
			ItemCard.new(scroll, entry.item, function()
				selected = entry.uid
				showBench()
			end).LayoutOrder =
				index
		end
		if not found then
			-- On enchaîne avec l'objet suivant.
			selected = if entries[1] then entries[1].uid else nil
		end
		empty.Visible = #entries == 0
		empty.Text = if step == 1
			then "No dirty items. Smash some crates!"
			else `{Config.Refinements[step - 1].action} an item first, then bring it here.`
		showBench()
	end

	zone.InputChanged:Connect(function(input)
		if
			input.UserInputType ~= Enum.UserInputType.MouseMovement
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		local uid = selected
		local position = Vector2.new(input.Position.X, input.Position.Y)
		local last = lastPosition
		lastPosition = position
		if not uid or not last or waiting or not canAfford() then
			return
		end
		-- Plafond par mouvement : un grand geste ne finit pas l'étape d'un coup.
		rubbed += math.min((position - last).Magnitude, 90)
		showProgress()
		if rubbed >= RUB_DISTANCE then
			waiting = true
			hint.Text = "Shiny!"
			Net.get("RefineItem"):FireServer(uid)
			-- Si le serveur refuse, l'inventaire ne change pas : on remet l'objet à zéro.
			task.delay(REPLY_TIMEOUT, function()
				if waiting and selected == uid then
					showBench()
				end
			end)
		end
	end)
	zone.InputEnded:Connect(function()
		lastPosition = nil
	end)
	zone.MouseLeave:Connect(function()
		lastPosition = nil
	end)

	for index, refinement in Config.Refinements do
		ShopPrompts.addOwned(`Station{index}`, refinement.action, function(anchor)
			step = index
			selected = nil
			station = anchor
			window.open()
		end)
	end
	ShopPrompts.closeWhenFar(window, function()
		return station
	end)
	Inventory.onChanged(render)
	-- Une vente peut tomber pendant qu'on frotte : ne pas effacer la progression si tout était déjà possible.
	Players.LocalPlayer:GetAttributeChangedSignal("Coins"):Connect(function()
		if window.isOpen() and rubbed == 0 then
			showBench()
		end
	end)
end

return WorkshopUI
