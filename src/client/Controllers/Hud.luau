--!strict
-- Compteurs, boutons de gauche et messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local Ui = require(script.Parent.Parent.Ui)
local Teleport = require(script.Parent.Teleport)

local C = Style.Color
local MESSAGE_SECONDS = 3
local MAX_MESSAGES = 4
local TILE = 92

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

-- Compteur : pastille foncée, icône 3D qui déborde à gauche. Renvoie la fonction de mise à jour.
local function addStat(
	parent: Instance,
	name: string,
	icon: { Toy.Piece },
	order: number
): (text: string) -> ()
	local pill = Ui.frame(parent, name, UDim2.fromOffset(122, 36), Color3.fromRGB(74, 48, 118))
	pill.LayoutOrder = order
	Ui.corner(pill, 18)
	Ui.outline(pill, 4)
	local view = Ui.icon(pill, icon, UDim2.fromOffset(50, 50))
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.new(0, 16, 0.5, -2)
	view.ZIndex = 2
	local label = Ui.text(pill, "", 23)
	label.Position = UDim2.fromOffset(40, 0)
	label.Size = UDim2.new(1, -46, 1, 0)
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

-- Gros bouton carré : icône 3D qui déborde en haut, nom en bas.
function Hud.addTile(
	parent: Instance,
	name: string,
	icon: { Toy.Piece },
	colors: { Color3 },
	order: number,
	onActivated: () -> ()
)
	local plate = Ui.plate(parent, name, UDim2.fromOffset(TILE, TILE), colors[1], colors[2], 20)
	plate.base.LayoutOrder = order
	local view = Ui.icon(plate.face, icon, UDim2.fromOffset(88, 88))
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.new(0.5, 0, 0.5, -11)
	view.ZIndex = 2
	local label = Ui.text(plate.face, name, 24, C.white, 3.5)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, 5)
	label.Size = UDim2.new(1, 20, 0, 28)
	label.ZIndex = 3
	Ui.clickable(plate, onActivated)
end

function Hud.start(): ScreenGui
	local player = Players.LocalPlayer
	local gui = Ui.screen("VotgHud", 0)

	local column = Ui.frame(gui, "Buttons", UDim2.fromOffset(130, 490))
	column.AnchorPoint = Vector2.new(0, 0.5)
	column.Position = UDim2.new(0, 26, 0.5, -10) -- remonté pour laisser la place aux effets (Buffs)
	Ui.autoScale(column)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 17)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = column

	local setCoins = addStat(column, "Coins", Toy.coin(), 0)
	local function refreshCoins()
		setCoins(Format.number(Inventory.coins()))
	end
	player:GetAttributeChangedSignal("Coins"):Connect(refreshCoins)
	refreshCoins()

	local setCrates = addStat(column, "Crates", Toy.crate(), 1)
	local function refreshCrates()
		local opened = player:GetAttribute("CratesOpened")
		setCrates(tostring(if typeof(opened) == "number" then opened else 0))
	end
	player:GetAttributeChangedSignal("CratesOpened"):Connect(refreshCrates)
	refreshCrates()
	local setDamage = addStat(column, "Damage", Toy.glove(), 2)
	local function refreshDamage()
		local damage = player:GetAttribute("Damage")
		setDamage(tostring(if typeof(damage) == "number" then damage else Config.BaseDamage))
	end
	player:GetAttributeChangedSignal("Damage"):Connect(refreshDamage)
	refreshDamage()

	local showMessage = startMessages()
	Hud.addTile(column, "Shop", Toy.shopIcon(), { C.blueLight, C.blueDark }, 4, function()
		if not Teleport.toShop() then
			showMessage("Step on a green pad to claim a shop first!")
		end
	end)
	Hud.addTile(column, "Plaza", Toy.plazaIcon(), { C.green, C.greenDark }, 5, Teleport.toSpawn)
	Hud.addTile(column, "Auction", Toy.gavel(), { C.purple, C.purpleDark }, 6, Teleport.toAuction)

	Net.get("Notify").OnClientEvent:Connect(showMessage)
	return gui
end

return Hud
