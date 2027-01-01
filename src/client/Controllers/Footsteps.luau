--!strict
-- Coupe les bruits de pas (ancien système Sound et nouveau système AudioPlayer).
local Players = game:GetService("Players")

local MUTED = { Running = true, Climbing = true }

local Footsteps = {}

local function mute(instance: Instance)
	if not MUTED[instance.Name] then
		return
	end
	if instance:IsA("Sound") or instance.ClassName == "AudioPlayer" then
		(instance :: any).Volume = 0
	end
end

local function onCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	root.ChildAdded:Connect(mute)
	for _, child in root:GetChildren() do
		mute(child)
	end
end

function Footsteps.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return Footsteps
