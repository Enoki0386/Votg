--!strict
-- Objets équipés : chacun est exposé sur un pilier de la boutique et donne son bonus.
-- Ils restent dans l'inventaire. Un objet équipé ne se vend pas.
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
	return math.round(Config.BaseDamage * (1 + Pricing.totalEffect(data.inventory, "power")))
end

-- Un pilier choisi et déjà occupé échange son objet ; sans choix, on prend le premier pilier libre.
local function equip(player: Player, uid: unknown, wanted: unknown, slot: unknown)
	local data = PlayerData.get(player)
	if not data or typeof(uid) ~= "string" or typeof(wanted) ~= "boolean" then
		return
	end
	local item = data.inventory[uid]
	if not item or item.listing then
		return
	end
	if not wanted then
		item.equipped = nil
		Inventory.sync(player, data)
		return
	end
	local used: { [number]: Types.OwnedItem } = {}
	for _, other in data.inventory do
		if other.equipped then
			used[other.equipped] = other
		end
	end
	local target: number? = nil
	if typeof(slot) == "number" then
		if slot % 1 ~= 0 or slot < 1 or slot > Config.EquipSlots then
			return
		end
		target = slot
	elseif item.equipped then
		return
	else
		for index = 1, Config.EquipSlots do
			if not used[index] then
				target = index
				break
			end
		end
	end
	if not target then
		Net.get("Notify"):FireClient(player, "Your 4 pedestals are full.")
		return
	end
	local previous = used[target]
	if previous then
		previous.equipped = nil
	end
	item.equipped = target
	Inventory.sync(player, data)
end

function Equipment.init()
	Inventory.onChanged(function(player, data)
		player:SetAttribute("Damage", Equipment.damage(data))
	end)
	local allowed = RateLimit.new(0.15)
	Net.get("EquipItem").OnServerEvent:Connect(function(player, uid, wanted, slot)
		if allowed(player) then
			equip(player, uid, wanted, slot)
		end
	end)
end

return Equipment
