--!strict
-- Seul point d'accès aux RemoteEvents. Le serveur les crée, le client les attend.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type RemoteName =
	"InventoryChanged" -- serveur -> client : Types.Inventory, objets découverts
	| "CrateOpened" -- serveur -> client : { string } (objets déjà connus)
	| "CrateHit" -- serveur -> client : position, dégâts
	| "Notify" -- serveur -> client : string
	| "ShopVisit" -- serveur -> client : Types.Visit (à tous pour un achat, au vendeur pour un avis)
	| "OfflineSales" -- serveur -> client : nombre d'objets, pièces gagnées
	| "Discovered" -- serveur -> client : { string } (objets obtenus pour la première fois)
	| "EquipItem" -- client -> serveur : uid, équiper ou non
	| "HatchEgg" -- client -> serveur
	| "EggHatched" -- serveur -> client : id du pet, nouveau ou non
	| "EquipPet" -- client -> serveur : id du pet, équiper ou non
	| "UnlockStep" -- client -> serveur
	| "SetSetting" -- client -> serveur : nom, valeur
	| "BidContainer" -- client -> serveur : numéro, offre
	| "BuyLot" -- client -> serveur : numéro du lot, quantité
	| "LotOpened" -- serveur -> client : { string } (objets obtenus)
	| "UpgradeBench" -- client -> serveur
	| "LikeShop" -- client -> serveur : id du propriétaire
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
	"Discovered",
	"EquipItem",
	"HatchEgg",
	"EggHatched",
	"EquipPet",
	"UnlockStep",
	"SetSetting",
	"BidContainer",
	"BuyLot",
	"LotOpened",
	"UpgradeBench",
	"LikeShop",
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
