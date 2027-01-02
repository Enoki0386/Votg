--!strict
-- Pets : achat en pièces du jeu, puis choix de ceux qui suivent le joueur. Leurs bonus sont comptés par Pricing.boost.
-- Les modèles sont dessinés par chaque client (PetFollow), à partir de l'attribut « Pets ».
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Types = require(ReplicatedStorage.Shared.Types)
local Equipment = require(script.Parent.Equipment)
local PlayerData = require(script.Parent.PlayerData)
local RateLimit = require(script.Parent.RateLimit)
local Wallet = require(script.Parent.Wallet)

local PetShop = {}

local function publish(player: Player, data: Types.PlayerSave)
	player:SetAttribute("Pets", Pets.encode(data.pets))
	Equipment.publish(player, data)
end

local function buy(player: Player, id: unknown)
	local data = PlayerData.get(player)
	local def = if typeof(id) == "string" then Pets.find(id) else nil
	if not data or not def or data.pets[def.id] ~= nil then
		return
	end
	if not Wallet.spend(player, data, def.price) then
		Net.get("Notify"):FireClient(player, "Not enough coins yet.")
		return
	end
	-- Il suit le joueur tout de suite s'il reste une place.
	data.pets[def.id] = #Pets.equipped(data.pets) < Config.PetSlots
	publish(player, data)
	Net.get("Notify"):FireClient(player, `{def.name} joined you!`)
end

local function equip(player: Player, id: unknown, wanted: unknown)
	local data = PlayerData.get(player)
	if not data or typeof(id) ~= "string" or typeof(wanted) ~= "boolean" then
		return
	end
	if not Pets.find(id) or data.pets[id] == nil or data.pets[id] == wanted then
		return
	end
	if wanted and #Pets.equipped(data.pets) >= Config.PetSlots then
		Net.get("Notify"):FireClient(player, `Only {Config.PetSlots} pets can follow you.`)
		return
	end
	data.pets[id] = wanted
	publish(player, data)
end

function PetShop.init()
	PlayerData.onLoaded(publish)
	local mayBuy = RateLimit.new(0.3)
	Net.get("BuyPet").OnServerEvent:Connect(function(player, id)
		if mayBuy(player) then
			buy(player, id)
		end
	end)
	local mayEquip = RateLimit.new(0.15)
	Net.get("EquipPet").OnServerEvent:Connect(function(player, id, wanted)
		if mayEquip(player) then
			equip(player, id, wanted)
		end
	end)
end

return PetShop
