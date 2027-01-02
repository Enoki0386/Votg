--!strict
-- Compteurs à droite, boutons de déplacement à gauche, messages en haut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Teleport = require(script.Parent.Teleport)

local C = Style.Color
local MESSAGE_SECONDS = 3
local MAX_MESSAGES = 4
local LEVEL_SECONDS = 1.8
local BUTTON = 82

local Hud = {}

-- Au-dessus de tout, pour rester lisibles dans l'auction house plein écran.
local function startMessages(): (text: string) -> ()
	local gui = Ui.screen("VotgMessages", 30)
	local list = Ui.frame(gui, "Messages", UDim2.fromOffset(620, 190))
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.fromScale(0.5, 0.1)
	Ui.autoScale(list)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local nextOrder = 0
	local visible: { TextLabel } = {}
	local function remove(label: TextLabel)
		local index = table.find(visible, label)
		if index then
			table.remove(visible, index)
			label:Destroy()
		end
	end

	return function(text: string)
		if #visible >= MAX_MESSAGES then
			remove(visible[1])
		end
		nextOrder += 1
		local label = Ui.text(list, text, 28, C.white, 3.5)
		label.LayoutOrder = nextOrder
		label.Size = UDim2.new(1, 0, 0, 40)
		local scale = Instance.new("UIScale")
		scale.Parent = label
		Ui.pop(scale, 1)
		table.insert(visible, label)
		task.delay(MESSAGE_SECONDS, remove, label)
	end
end

-- Compteur : pastille claire, icône qui déborde à droite. Renvoie la fonction de mise à jour.
local function addStat(
	parent: Instance,
	name: string,
	icon: string,
	color: Color3,
	order: number
): (text: string) -> ()
	local pill = Ui.frame(parent, name, UDim2.fromOffset(158, 40), C.panel)
	pill.LayoutOrder = order
	Ui.corner(pill, 20)
	Ui.outline(pill, 4)
	local view = Ui.picture(pill, icon, 48)
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.new(1, -18, 0.5, -2)
	view.ZIndex = 2
	local label = Ui.text(pill, "", 26, color, 3)
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(1, -56, 1, 0)
	label.TextXAlignment = Enum.TextXAlignment.Right
	local scale = Instance.new("UIScale")
	scale.Parent = pill
	return function(text: string)
		if label.Text == text then
			return
		end
		label.Text = text
		scale.Scale = 1.18
		TweenService:Create(scale, Ui.Pop, { Scale = 1 }):Play()
	end
end

-- Colonne collée à un bord de l'écran, centrée en hauteur.
local function addColumn(gui: ScreenGui, name: string, size: Vector2, side: number, gap: number): Frame
	local column = Ui.frame(gui, name, UDim2.fromOffset(size.X, size.Y))
	column.AnchorPoint = Vector2.new(side, 0.5)
	column.Position = UDim2.new(side, if side == 0 then 20 else -16, 0.45, 0)
	Ui.autoScale(column)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, gap)
	layout.HorizontalAlignment = if side == 0
		then Enum.HorizontalAlignment.Left
		else Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = column
	return column
end

-- Niveau de force gagné : gros message au centre, avec les dégâts avant et après.
local function startLevelUp()
	local gui = Ui.screen("VotgLevelUp", 15)
	local current = 0
	Net.get("LevelUp").OnClientEvent:Connect(function(level: number, before: number, after: number)
		current += 1
		local mine = current
		Ui.clear(gui)
		local box = Ui.frame(gui, "LevelUp", UDim2.fromOffset(560, 150))
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.3)
		local scale = Ui.autoScale(box)
		local title = Ui.text(box, `LEVEL {level}!`, 64, C.goldLight, 5)
		title.Size = UDim2.new(1, 0, 0, 80)
		local detail = Ui.text(box, `Damage {before} > {after}`, 34, C.white, 4)
		detail.Size = UDim2.new(1, 0, 0, 44)
		detail.Position = UDim2.fromOffset(0, 82)
		Ui.pop(scale, scale.Scale)
		task.wait(LEVEL_SECONDS)
		if current == mine then
			box:Destroy()
		end
	end)
end

function Hud.start(): ScreenGui
	local player = Players.LocalPlayer
	local gui = Ui.screen("VotgHud", 0)

	local stats = addColumn(gui, "Stats", Vector2.new(170, 160), 1, 14)
	local setCoins = addStat(stats, "Coins", "coin", C.gold, 0)
	local function refreshCoins()
		setCoins(Format.number(Inventory.coins()))
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refreshCoins)
	refreshCoins()

	-- Caisses : progression vers le prochain niveau de force.
	local setCrates = addStat(stats, "Crates", "crate", C.orange, 1)
	local function refreshCrates()
		local opened = Inventory.stat("CratesOpened")
		local nextLevel = Pricing.strength(opened) + 1
		setCrates(`{opened}/{Pricing.cratesFor(nextLevel)}`)
	end
	player:GetAttributeChangedSignal("CratesOpened"):Connect(refreshCrates)
	refreshCrates()
	local setDamage = addStat(stats, "Damage", "click", C.red, 2)
	local function refreshDamage()
		local damage = player:GetAttribute("Damage")
		setDamage(tostring(if typeof(damage) == "number" then damage else Config.BaseDamage))
	end
	player:GetAttributeChangedSignal("Damage"):Connect(refreshDamage)
	refreshDamage()

	local showMessage = startMessages()
	local buttons = addColumn(gui, "Buttons", Vector2.new(BUTTON, 340), 0, 26)
	local function addButton(name: string, icon: string, colors: { Color3 }, order: number, go: () -> ())
		Ui.round(buttons, name, BUTTON, colors, icon, go).LayoutOrder = order
	end
	addButton("Shop", "shop", { C.blue, C.blueDark }, 1, function()
		if not Teleport.toShop() then
			showMessage("Step on a green pad to claim a shop first!")
		end
	end)
	addButton("Plaza", "pin", { C.green, C.greenDark }, 2, Teleport.toSpawn)
	addButton("Auction", "gavel", { C.purple, C.purpleDark }, 3, Teleport.toAuction)

	Net.get("Notify").OnClientEvent:Connect(showMessage)
	startLevelUp()
	return gui
end

return Hud
