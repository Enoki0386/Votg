--!strict
-- Au retour du joueur : ce que sa boutique a vendu pendant son absence.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color

local OfflineUI = {}

function OfflineUI.start(gui: ScreenGui)
	local window = Window.new(gui, "Welcome!", Toy.coin(), Vector2.new(500, 330))
	local text = Ui.text(window.well, "", 26, C.white, 3)
	text.Size = UDim2.new(1, -40, 0, 140)
	text.Position = UDim2.fromOffset(20, 10)
	local colors = { C.green, C.greenDark }
	local button = Ui.button(window.well, "Nice!", UDim2.fromOffset(220, 62), colors, 30, window.close)
	button.base.AnchorPoint = Vector2.new(0.5, 1)
	button.base.Position = UDim2.new(0.5, 0, 1, -18)

	Net.get("OfflineSales").OnClientEvent:Connect(function(count: number, coins: number)
		local items = if count == 1 then "1 item" else `{count} items`
		text.Text = `While you were away, your shop sold {items} for {Format.coins(coins)}!`
		window.open()
	end)
end

return OfflineUI
