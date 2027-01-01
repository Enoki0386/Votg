--!strict
-- Seul point d'accès aux RemoteEvents. Le serveur les crée, le client les attend.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type RemoteName =
	"InventoryChanged" -- serveur -> client : Types.Inventory
	| "CrateOpened" -- serveur -> client : { string } (ids d'objets)
	| "Notify" -- serveur -> client : string
	| "Teleport" -- client -> serveur : Types.Destination

local NAMES: { RemoteName } = { "InventoryChanged", "CrateOpened", "Notify", "Teleport" }
local FOLDER_NAME = "Remotes"

local Net = {}

function Net.createAll()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Net.get(name: RemoteName): RemoteEvent
	return ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name) :: RemoteEvent
end

return Net
