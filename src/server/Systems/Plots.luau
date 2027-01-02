--!strict
-- Chaque joueur choisit sa parcelle en marchant sur sa dalle ; elle se libère à son départ.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(script.Parent.PlayerData)

local CLAIM_REACH = 16

export type Plot = {
	model: Instance,
	pad: BasePart,
	claimDecor: { BasePart }, -- visible tant que la parcelle est libre
	label: TextLabel,
	benchLabel: TextLabel,
	billboard: BillboardGui,
	owner: Player?,
	floor: BasePart,
	shelves: { BasePart },
	pedestals: { BasePart },
}

local plots: { Plot } = {}
local ownerCallbacks: { (plot: Plot, owner: Player?) -> () } = {}

local Plots = {}

local function setOwner(plot: Plot, owner: Player?)
	plot.owner = owner
	plot.model:SetAttribute("OwnerUserId", if owner then owner.UserId else nil)
	plot.label.Text = if owner then `{owner.DisplayName}'s Pawn Shop` else "For Rent"
	for _, part in plot.claimDecor do
		part.Transparency = if owner then 1 else 0
	end
	plot.billboard.Enabled = owner == nil
	for _, callback in ownerCallbacks do
		callback(plot, owner)
	end
end

function Plots.of(player: Player): Plot?
	for _, plot in plots do
		if plot.owner == player then
			return plot
		end
	end
	return nil
end

-- Le personnage est-il vivant et dans cette boutique (ou juste devant) ?
function Plots.isAt(player: Player, plot: Plot): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - plot.floor.Position).Magnitude <= Config.ShopReach
end

-- Le joueur est-il entre les murs de sa boutique ? Repère de la parcelle : X -27..27, Z -10..28.
function Plots.isInside(player: Player, plot: Plot): boolean
	local character = player.Character
	if not character then
		return false
	end
	local spot = plot.floor.CFrame:PointToObjectSpace(character:GetPivot().Position)
	return math.abs(spot.X) <= 28 and spot.Z >= -12 and spot.Z <= 29 and math.abs(spot.Y) <= 30
end

function Plots.onOwnerChanged(callback: (plot: Plot, owner: Player?) -> ())
	table.insert(ownerCallbacks, callback)
end

local function onTouched(plot: Plot, part: BasePart)
	local character = part.Parent
	local player = character and character:IsA("Model") and Players:GetPlayerFromCharacter(character)
	if
		not character
		or not character:IsA("Model")
		or not player
		or plot.owner
		or Plots.of(player)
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

local function anchors(model: Instance, name: string, count: number): { BasePart }
	local list: { BasePart } = {}
	for slot = 1, count do
		table.insert(list, model:WaitForChild(`{name}{slot}`) :: BasePart)
	end
	return list
end

function Plots.init(folder: Instance)
	for _, model in folder:GetChildren() do
		local pad = model:WaitForChild("ClaimPad") :: BasePart
		local sign = model:WaitForChild("Sign")
		local claimDecor: { BasePart } = {}
		for _, part in model:WaitForChild("ClaimDecor"):GetChildren() do
			if part:IsA("BasePart") then
				table.insert(claimDecor, part)
			end
		end
		local plot: Plot = {
			model = model,
			pad = pad,
			claimDecor = claimDecor,
			label = sign:FindFirstChild("Label", true) :: TextLabel,
			benchLabel = model:WaitForChild("BenchSign"):FindFirstChild("Label", true) :: TextLabel,
			billboard = pad:WaitForChild("Billboard") :: BillboardGui,
			owner = nil,
			floor = model:WaitForChild("Floor") :: BasePart,
			shelves = anchors(model, "Shelf", Config.ShelvesPerPlot),
			pedestals = anchors(model, "Pedestal", Config.PedestalsPerPlot),
		}
		table.insert(plots, plot)
		pad.Touched:Connect(function(part)
			onTouched(plot, part)
		end)
	end
	PlayerData.onReleasing(release)
end

return Plots
