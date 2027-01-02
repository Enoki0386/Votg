--!strict
-- Pets : œuf payé en pièces du jeu et tiré ici, puis choix de ceux qui suivent le joueur. Leurs bonus sont comptés par Pricing.boost.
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

local rng = Random.new()
local egg: BasePart

local PetShop = {}

local function random(): number
	-- NextNumber() peut renvoyer exactement 1 ; Pets.roll attend [0, 1[.
	return math.min(rng:NextNumber(), 1 - 1e-9)
end

local function publish(player: Player, data: Types.PlayerSave)
	player:SetAttribute("Pets", Pets.encode(data.pets))
	Equipment.publish(player, data)
end

local function isNear(player: Player): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - egg.Position).Magnitude <= Config.Egg.reach
end

local function hatch(player: Player)
	local data = PlayerData.get(player)
	if not data or not isNear(player) then
		return
	end
	if not Wallet.spend(player, data, Config.Egg.price) then
		Net.get("Notify"):FireClient(player, "Not enough coins yet.")
		return
	end
	local def = Pets.roll(random)
	local isNew = data.pets[def.id] == nil
	if isNew then
		-- Il suit le joueur tout de suite s'il reste une place.
		data.pets[def.id] = #Pets.equipped(data.pets) < Config.PetSlots
		publish(player, data)
	else
		Wallet.add(player, data, Config.Egg.refund)
	end
	Net.get("EggHatched"):FireClient(player, def.id, isNew)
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

function PetShop.init(model: Instance)
	egg = model:WaitForChild("Shell") :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EggPrompt"
	prompt.ActionText = "Hatch a pet"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 13
	prompt.Parent = egg
	PlayerData.onLoaded(publish)
	local mayHatch = RateLimit.new(0.8)
	Net.get("HatchEgg").OnServerEvent:Connect(function(player)
		if mayHatch(player) then
			hatch(player)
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
