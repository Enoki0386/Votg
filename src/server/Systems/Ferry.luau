--!strict
-- Bac vers World 2, au bout du quai. Le serveur pose l'invite ; l'écran du passage est côté client (FerryUI).
-- Tant que World 2 n'est pas ouvert, rien ne se vend et aucune pièce n'est prise.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Ferry = {}

function Ferry.init(harbor: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "FerryPrompt"
	prompt.ActionText = `Sail to {Config.Ferry.island}`
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 12
	prompt.Parent = harbor:WaitForChild("Gangway")
end

return Ferry
