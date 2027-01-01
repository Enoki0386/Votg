--!strict
-- Réglages du joueur, sauvegardés et publiés en attributs « Setting_nom ».
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)

local Settings = {}

function Settings.init()
	PlayerData.onLoaded(function(player, data)
		for name, value in data.settings :: any do
			player:SetAttribute(`Setting_{name}`, value)
		end
	end)
	local allowed = RateLimit.new(0.1)
	Net.get("SetSetting").OnServerEvent:Connect(function(player, name, value)
		local data = PlayerData.get(player)
		if not data or not allowed(player) or typeof(name) ~= "string" or typeof(value) ~= "boolean" then
			return
		end
		local settings = data.settings :: any
		-- Seulement les réglages existants : un client ne peut rien ajouter à la sauvegarde.
		if settings[name] == nil then
			return
		end
		settings[name] = value
		player:SetAttribute(`Setting_{name}`, value)
	end)
end

return Settings
