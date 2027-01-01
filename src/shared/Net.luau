--!strict
-- Seul point d'accès aux RemoteEvents. Le serveur les crée, le client les attend.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type RemoteName =
	"InventoryChanged" -- serveur -> client : Types.Inventory
	| "CrateOpened" -- serveur -> client : { string } (ids d'objets)
	| "CrateHit" -- serveur -> client : position, dégâts
	| "Notify" -- serveur -> client : string
	| "ShopVisit" -- serveur -> client : Types.Visit
	| "OfflineSales" -- serveur -> client : nombre d'objets, pièces gagnées
	| "RefineItem" -- client -> serveur : uid
	| "ListItem" -- client -> serveur : uid, Types.ListingKind, prix
	| "UnlistItem" -- client -> serveur : uid
	| "BuyItem" -- client -> serveur : id du vendeur, uid, prix affiché
	| "BidItem" -- client -> serveur : id du vendeur, uid, offre

local NAMES: { RemoteName } = {
	"InventoryChanged",
	"CrateOpened",
	"CrateHit",
	"Notify",
	"ShopVisit",
	"OfflineSales",
	"RefineItem",
	"ListItem",
	"UnlistItem",
	"BuyItem",
	"BidItem",
}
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
