--!strict
-- Chaque joueur choisit sa parcelle en marchant sur sa dalle ; elle se libère à son départ.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)

local CLAIM_REACH = 16

type Plot = {
	model: Instance,
	pad: BasePart,
	label: TextLabel,
	billboard: BillboardGui,
	owner: Player?,
}

local plots: { Plot } = {}

local Plots = {}

local function setOwner(plot: Plot, owner: Player?)
	plot.owner = owner
	plot.model:SetAttribute("OwnerUserId", if owner then owner.UserId else nil)
	plot.label.Text = if owner then `{owner.DisplayName}'s Pawn Shop` else "Unclaimed"
	plot.pad.Transparency = if owner then 1 else 0
	plot.billboard.Enabled = owner == nil
end

local function owns(player: Player): boolean
	for _, plot in plots do
		if plot.owner == player then
			return true
		end
	end
	return false
end

local function onTouched(plot: Plot, part: BasePart)
	local character = part.Parent
	local player = character and character:IsA("Model") and Players:GetPlayerFromCharacter(character)
	if
		not character
		or not character:IsA("Model")
		or not player
		or plot.owner
		or owns(player)
		or not PlayerData.get(player)
	then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	if (root.Position - plot.pad.Position).Magnitude > CLAIM_REACH then
		return
	end
	setOwner(plot, player)
	Net.get("Notify"):FireClient(player, "This shop is yours!")
end

local function release(player: Player)
	for _, plot in plots do
		if plot.owner == player then
			setOwner(plot, nil)
		end
	end
end

function Plots.init(folder: Instance)
	for _, model in folder:GetChildren() do
		local pad = model:WaitForChild("ClaimPad") :: BasePart
		local sign = model:WaitForChild("Sign")
		local plot: Plot = {
			model = model,
			pad = pad,
			label = sign:FindFirstChild("Label", true) :: TextLabel,
			billboard = pad:WaitForChild("Billboard") :: BillboardGui,
			owner = nil,
		}
		table.insert(plots, plot)
		pad.Touched:Connect(function(part)
			onTouched(plot, part)
		end)
	end
	PlayerData.onReleasing(release)
end

return Plots
