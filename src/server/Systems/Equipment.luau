--!strict
-- Objets équipés : 4 au plus, chacun donne son bonus en permanence.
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
	local base = Pricing.baseDamage(Pricing.strength(data.cratesOpened))
	return math.round(base * (1 + Pricing.boost(data, "power")))
end

-- Dégâts affichés à l'écran, à refaire quand un objet ou un pet change.
function Equipment.publish(player: Player, data: Types.PlayerSave)
	player:SetAttribute("Damage", Equipment.damage(data))
end

local function equip(player: Player, uid: unknown, wanted: unknown)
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
	if item.equipped then
		return
	end
	local used: { [number]: boolean } = {}
	for _, other in data.inventory do
		if other.equipped then
			used[other.equipped] = true
		end
	end
	for index = 1, Config.EquipSlots do
		if not used[index] then
			item.equipped = index
			Inventory.sync(player, data)
			return
		end
	end
	Net.get("Notify"):FireClient(player, `You can only equip {Config.EquipSlots} items.`)
end

function Equipment.init()
	Inventory.onChanged(Equipment.publish)
	local allowed = RateLimit.new(0.15)
	Net.get("EquipItem").OnServerEvent:Connect(function(player, uid, wanted)
		if allowed(player) then
			equip(player, uid, wanted)
		end
	end)
end

return Equipment
