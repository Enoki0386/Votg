--!strict
-- Bac vers l'île 2, au bout du quai. Tant que l'île n'est pas ouverte, il annonce le prix
-- et ce qu'il reste à réunir : aucune pièce n'est prise.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

local Ferry = {}

function Ferry.init(harbor: Instance)
	local ferry = Config.Ferry
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = `{ferry.island}: {Format.number(ferry.price)} coins`
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Parent = harbor:WaitForChild("Gangway")

	local allowed = RateLimit.new(1)
	prompt.Triggered:Connect(function(player)
		local data = PlayerData.get(player)
		if not data or not allowed(player) then
			return
		end
		local missing = ferry.price - Wallet.available(player, data)
		local text = if missing > 0
			then `You need {Format.number(missing)} more coins to sail to {ferry.island}.`
			else `{ferry.island} opens soon. Keep your coins!`
		Net.get("Notify"):FireClient(player, text)
	end)
end

return Ferry
