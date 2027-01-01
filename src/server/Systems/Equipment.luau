--!strict
-- Objets équipés : ils restent dans l'inventaire et renforcent les coups. Un objet équipé ne se vend pas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)

local Equipment = {}

function Equipment.damage(data: Types.PlayerSave): number
	local boost = 0
	for _, item in data.inventory do
		if item.equipped then
			boost += Pricing.equipBoost(item.id, item.level)
		end
	end
	return math.round(Config.BaseDamage * (1 + boost))
end

local function equip(player: Player, uid: unknown, wanted: unknown)
	local data = PlayerData.get(player)
	if not data or typeof(uid) ~= "string" or typeof(wanted) ~= "boolean" then
		return
	end
	local item = data.inventory[uid]
	if not item or item.listing or (item.equipped == true) == wanted then
		return
	end
	if wanted then
		local count = 0
		for _, other in data.inventory do
			if other.equipped then
				count += 1
			end
		end
		if count >= Config.EquipSlots then
			Net.get("Notify"):FireClient(player, "All your equip slots are full.")
			return
		end
	end
	item.equipped = if wanted then true else nil
	Inventory.sync(player, data)
end

function Equipment.init()
	Inventory.onChanged(function(player, data)
		player:SetAttribute("Damage", Equipment.damage(data))
	end)
	local allowed = RateLimit.new(0.15)
	Net.get("EquipItem").OnServerEvent:Connect(function(player, uid, wanted)
		if allowed(player) then
			equip(player, uid, wanted)
		end
	end)
end

return Equipment
