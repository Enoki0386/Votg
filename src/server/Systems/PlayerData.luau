--!strict
-- Chargement et sauvegarde. ProfileStore gère le verrou de session, les reprises et l'arrêt du serveur.
-- Le reste du code ne touche qu'à la table renvoyée par PlayerData.get().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)
local Config = require(ReplicatedStorage.Shared.Config)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)

local MAX_RECEIPTS = 100

type PlayerCallback = (player: Player, data: Types.PlayerSave) -> ()

local TEMPLATE: Types.PlayerSave = {
	version = 5,
	coins = 0,
	cratesOpened = 0,
	itemsSold = 0,
	itemsRefined = 0,
	freeWashes = Config.FreeWashes,
	nextItemUid = 1,
	inventory = {},
	discovered = {},
	unlockedSteps = 1,
	benchGrade = 1,
	likes = 0,
	pets = {},
	receipts = {},
	settings = { pets = true, guide = true, shadows = true },
}

-- Les essais dans Studio n'écrivent jamais dans les données des vrais joueurs.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData"

local store = ProfileStore.New(STORE_NAME, TEMPLATE :: any)
local profiles: { [Player]: any } = {}
local loadedCallbacks: { PlayerCallback } = {}
local releasingCallbacks: { (player: Player) -> () } = {}

local PlayerData = {}

-- v1 -> v2 : « clean » (oui/non) devient « level » (niveau d'affinage).
local function migrate(data: any)
	if data.version == 1 then
		for _, item in data.inventory do
			item.level = if item.clean then 1 else 0
			item.clean = nil
		end
		data.version = 2
	end
	-- v2 -> v3 : livre des objets et étapes à débloquer. On garde ce que le joueur a déjà fait.
	if data.version == 2 then
		data.discovered = {}
		data.unlockedSteps = 1
		for _, item in data.inventory do
			data.discovered[item.id] = true
			data.unlockedSteps = math.max(data.unlockedSteps, item.level)
		end
		data.version = 3
	end
	-- v3 -> v4 : un objet équipé a un emplacement numéroté ; la vente à prix fixe sur pilier n'existe plus ;
	-- l'établi a un grade, au moins celui des objets déjà travaillés.
	if data.version == 3 then
		local slot = 0
		data.benchGrade = 1
		for _, item in data.inventory do
			if item.equipped then
				slot += 1
				item.equipped = if slot <= Config.EquipSlots then slot else nil
			end
			if item.listing and item.listing.kind == "pedestal" then
				item.listing = nil
			end
			if item.level > 0 then
				data.benchGrade = math.max(data.benchGrade, Pricing.benchGrade(item.id))
			end
		end
		data.version = 4
	end
	-- v4 -> v5 : effets tirés au hasard. Les objets déjà possédés gardent leur effet d'avant.
	if data.version == 4 then
		for _, item in data.inventory do
			item.effects = Pricing.legacyEffects(item.id)
		end
		data.version = 5
	end
end

-- Renvoie nil si les données ne sont pas (ou plus) modifiables sans risque de perte.
function PlayerData.get(player: Player): Types.PlayerSave?
	local profile = profiles[player]
	if profile and profile:IsActive() then
		return profile.Data :: any
	end
	return nil
end

-- Sauvegarde tout de suite, après un échange entre deux joueurs.
function PlayerData.saveNow(player: Player)
	local profile = profiles[player]
	if profile and profile:IsActive() then
		profile:Save()
	end
end

-- Livre un achat en Robux une seule fois, et renvoie true quand il est bien sauvegardé.
-- Tant que ce n'est pas le cas, Roblox représente le reçu : l'identifiant évite de livrer deux fois.
function PlayerData.grantOnce(
	player: Player,
	purchaseId: string,
	grant: (data: Types.PlayerSave) -> ()
): boolean
	while player.Parent == Players and not profiles[player] do
		task.wait(0.5)
	end
	local profile = profiles[player]
	if not profile or not profile:IsActive() then
		return false
	end
	local data: Types.PlayerSave = profile.Data
	if not table.find(data.receipts, purchaseId) then
		table.insert(data.receipts, purchaseId)
		if #data.receipts > MAX_RECEIPTS then
			table.remove(data.receipts, 1)
		end
		grant(data)
	end
	while profile:IsActive() do
		local last = profile.LastSavedData
		if last.receipts and table.find(last.receipts, purchaseId) then
			return true
		end
		profile:Save()
		if profile.LastSavedData == last then
			profile.OnAfterSave:Wait()
		end
		if profile.LastSavedData.receipts and table.find(profile.LastSavedData.receipts, purchaseId) then
			return true
		end
		task.wait(10)
	end
	return false
end

function PlayerData.onLoaded(callback: PlayerCallback)
	table.insert(loadedCallbacks, callback)
end

function PlayerData.onReleasing(callback: (player: Player) -> ())
	table.insert(releasingCallbacks, callback)
end

local function load(player: Player)
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		-- Ne jamais laisser jouer avec un profil vide : il écraserait la vraie sauvegarde.
		player:Kick("Could not load your save data. Please rejoin in a moment.")
		return
	end

	profile:AddUserId(player.UserId)
	migrate(profile.Data)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your save data was opened on another server. Please rejoin.")
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data :: any)
	end
end

local function release(player: Player)
	for _, callback in releasingCallbacks do
		task.spawn(callback, player)
	end
	local profile = profiles[player]
	if profile then
		profile:EndSession()
	end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return PlayerData
