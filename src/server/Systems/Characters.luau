--!strict
-- Personnages : tout le monde reçoit le même corps carré (voir Shared/Avatar), à une taille qui passe partout.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Avatar = require(ReplicatedStorage.Shared.Avatar)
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

local function dress(player: Player, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and not character:GetAttribute("Dressed") then
		character:SetAttribute("Dressed", true)
		-- L'apparence peut être prête avant que le personnage soit dans le monde.
		while player.Parent and not character:IsDescendantOf(Workspace) do
			character.AncestryChanged:Wait()
		end
		local description = humanoid:GetAppliedDescription()
		Avatar.simplify(description, player.UserId)
		-- L'appel dépend des serveurs de Roblox : en cas d'échec, le joueur garde son avatar.
		local ok, problem = pcall(function()
			humanoid:ApplyDescriptionAsync(description)
		end)
		if not ok then
			warn(`Avatar non simplifié : {problem}`)
		end
	end
	limit(character)
end

local function watch(player: Player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		dress(player, character)
	end)
	if player.Character and player:HasAppearanceLoaded() then
		task.spawn(dress, player, player.Character)
	end
end

function Characters.init()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Characters
