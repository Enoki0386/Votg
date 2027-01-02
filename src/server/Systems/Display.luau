--!strict
-- Objets visibles dans la boutique : ceux en vente sur les étagères, ceux équipés sur les 4 piliers.
-- Les étagères portent aussi l'offre en attributs, lus par les clients pour acheter ou enchérir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Items = require(ReplicatedStorage.Shared.Items)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)

local SHELF_SCALE, PEDESTAL_SCALE = 0.8, 0.95
local C = Style.Color

type Shown = { uid: string, level: number, model: Model, label: TextLabel, listing: Types.Listing? }

local shown: { [BasePart]: Shown } = {}

local Display = {}

local function tagText(listing: Types.Listing): string
	if listing.kind ~= "auction" then
		return Format.coins(listing.price)
	end
	local left = math.max(0, math.ceil((listing.endsAt or 0) - Workspace:GetServerTimeNow()))
	return string.format("Bid %s\n%d:%02d", Format.coins(listing.price), left // 60, left % 60)
end

local function buildTag(model: Model, adornee: BasePart, height: number, onShelf: boolean): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "PriceTag"
	gui.Adornee = adornee
	gui.Size = if onShelf then UDim2.fromScale(6, 1.5) else UDim2.fromScale(9, 2.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = if onShelf then 70 else 45
	-- Les montants de la vitrine coupaient le texte vu depuis la rue.
	gui.AlwaysOnTop = not onShelf
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Style.Font
	label.TextColor3 = C.goldLight
	label.TextScaled = true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.ink
	stroke.Thickness = 2.5
	stroke.Parent = label
	gui.Parent = model
	return label
end

local function setOffer(anchor: BasePart, uid: string?, item: Types.OwnedItem?)
	local listing = item and item.listing
	anchor:SetAttribute("ItemId", if item then item.id else nil)
	anchor:SetAttribute("Level", if item then item.level else nil)
	anchor:SetAttribute("Kind", if listing then listing.kind else nil)
	anchor:SetAttribute("Price", if listing then listing.price else nil)
	anchor:SetAttribute("EndsAt", if listing then listing.endsAt else nil)
	anchor:SetAttribute("Bidder", if listing then listing.bidder else nil)
	-- En dernier : c'est lui que les clients surveillent.
	anchor:SetAttribute("Uid", uid)
end

-- Étincelles à la couleur de la rareté, à partir de Rare.
local function addAura(part: BasePart, itemId: string)
	local rarity = Config.Rarities[Items[itemId].rarity]
	if rarity.order < Config.Rarities.Rare.order then
		return
	end
	local aura = Instance.new("ParticleEmitter")
	aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	aura.Color = ColorSequence.new(rarity.color, C.white)
	aura.Size = NumberSequence.new(0.5, 0)
	aura.Lifetime = NumberRange.new(0.8, 1.4)
	aura.Speed = NumberRange.new(1, 3)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.LightEmission = 0.5
	aura.Rate = 3 * (rarity.order - 2)
	aura.Parent = part
end

local function clear(anchor: BasePart)
	local current = shown[anchor]
	if current then
		shown[anchor] = nil
		current.model:Destroy()
	end
end

local function show(anchor: BasePart, uid: string, item: Types.OwnedItem)
	local listing = item.listing
	local current = shown[anchor]
	if not current or current.uid ~= uid or current.level ~= item.level or current.listing ~= listing then
		clear(anchor)
		local onShelf = listing ~= nil
		local model = Instance.new("Model")
		model.Name = if onShelf then "ForSale" else "Equipped"
		local top = anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2, 0)
		local scale = if onShelf then SHELF_SCALE else PEDESTAL_SCALE
		local parts = Toy.build(model, Toy.item(item.id, item.level), top, scale)
		for _, part in parts do
			part.CastShadow = false
		end
		local _, size = model:GetBoundingBox()
		-- Sur une étagère, l'étiquette est collée au rebord, sous l'objet.
		local height = if onShelf then -0.9 else anchor.Size.Y / 2 + size.Y + 1.5
		local label = buildTag(model, anchor, height, onShelf)
		if onShelf then
			(label.Parent :: BillboardGui).StudsOffset = Vector3.new(0, 0, 1.4)
		else
			addAura(parts[1], item.id)
			label.TextColor3 = Config.Rarities[Items[item.id].rarity].color:Lerp(C.white, 0.35)
			label.Text = `{Items[item.id].name}\n{Pricing.effectText(item.id, item.level)}`
		end
		model.Parent = anchor
		shown[anchor] = { uid = uid, level = item.level, model = model, label = label, listing = listing }
	end
	if listing then
		shown[anchor].label.Text = tagText(listing)
	end
end

local function refresh(plot: Plots.Plot, data: Types.PlayerSave?)
	local shelves: { [number]: string }, pedestals: { [number]: string } = {}, {}
	if data then
		for uid, item in data.inventory do
			if item.listing then
				shelves[item.listing.slot] = uid
			elseif item.equipped then
				pedestals[item.equipped] = uid
			end
		end
	end
	for index, group in { plot.shelves, plot.pedestals } do
		local slots = if index == 1 then shelves else pedestals
		for slot, anchor in group do
			local uid = slots[slot]
			local item = if data and uid then data.inventory[uid] else nil
			if uid and item then
				show(anchor, uid, item)
			else
				clear(anchor)
			end
			if index == 1 then
				setOffer(anchor, uid, item)
			end
		end
	end
end

function Display.init()
	Inventory.onChanged(function(player, data)
		local plot = Plots.of(player)
		if plot then
			refresh(plot, data)
		end
	end)
	Plots.onOwnerChanged(function(plot, owner)
		refresh(plot, if owner then PlayerData.get(owner) else nil)
	end)
end

-- Compte à rebours des enchères.
function Display.start()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, item in shown do
				local listing = item.listing
				if listing and listing.kind == "auction" then
					item.label.Text = tagText(listing)
				end
			end
		end
	end)
end

return Display
