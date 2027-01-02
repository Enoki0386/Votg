--!strict
-- Taille des personnages : un avatar trop grand est réduit, pour passer partout dans les boutiques.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Characters = {}

-- Hauteur du corps, sans les accessoires (chapeaux, ailes...).
local function bodyHeight(character: Model): number
	local low, high = math.huge, -math.huge
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			low = math.min(low, part.Position.Y - part.Size.Y / 2)
			high = math.max(high, part.Position.Y + part.Size.Y / 2)
		end
	end
	return math.max(0, high - low)
end

local function limit(character: Model)
	local height = bodyHeight(character)
	if height > Config.MaxCharacterHeight and height < math.huge then
		character:ScaleTo(character:GetScale() * Config.MaxCharacterHeight / height)
	end
end

local function watch(player: Player)
	player.CharacterAppearanceLoaded:Connect(limit)
	if player.Character and player:HasAppearanceLoaded() then
		limit(player.Character)
	end
end

function Characters.init()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Characters
