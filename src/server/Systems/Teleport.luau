--!strict
-- Le client ne choisit qu'un nom de destination ; le serveur décide de la position.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Plots = require(script.Parent.Plots)

local COOLDOWN = 2
local lastUse: { [Player]: number } = {}

local Teleport = {}

local function resolve(player: Player, destination: unknown): CFrame?
	if destination == "Spawn" then
		return CFrame.new(Config.SpawnPosition + Vector3.new(0, 4, 0))
	elseif destination == "Plot" then
		local plot = Plots.getPlot(player)
		return if plot then plot.arrival else nil
	end
	return nil
end

local function onRequest(player: Player, destination: unknown)
	local now = os.clock()
	local last = lastUse[player]
	if last and now - last < COOLDOWN then
		return
	end
	lastUse[player] = now

	local target = resolve(player, destination)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if target and character and humanoid and humanoid.Health > 0 then
		character:PivotTo(target)
	end
end

function Teleport.init()
	Net.get("Teleport").OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return Teleport
