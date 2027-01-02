--!strict
-- Objets en vente visibles dans la boutique : prix fixe sur les étagères, enchères sur les 4 piliers.
-- Chaque place porte aussi l'offre en attributs, lus par les clients pour acheter ou enchérir.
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

type Shown = {
	uid: string,
	level: number,
	model: Model,
	label: TextLabel,
	itemId: string,
	listing: Types.Listing,
}

local shown: { [BasePart]: Shown } = {}

local Display = {}

local function tagText(itemId: string, listing: Types.Listing): string
	if listing.kind ~= "auction" then
		return Format.coins(listing.price)
	end
	local left = math.max(0, math.ceil((listing.endsAt or 0) - Workspace:GetServerTimeNow()))
	return string.format(
		"%s\nBid %s - %d:%02d",
		Items[itemId].name,
		Format.coins(listing.price),
		left // 60,
		left % 60
	)
end

-- Étagère : une vraie étiquette, posée sur le rebord devant l'objet et penchée vers le client.
local function buildPlate(model: Model, anchor: BasePart): SurfaceGui
	local plate = Instance.new("Part")
	plate.Name = "PriceTag"
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanTouch = false
	plate.CanQuery = false
	plate.CastShadow = false
	plate.Color = C.ink
	plate.Material = Enum.Material.SmoothPlastic
	plate.Size = Vector3.new(5.4, 1.5, 0.15)
	plate.CFrame = anchor.CFrame * CFrame.new(0, -0.3, -1.75) * CFrame.Angles(math.rad(-10), 0, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.Parent = plate
	plate.Parent = model
	return gui
end

-- Pilier : texte au-dessus de l'objet, lisible depuis la rue.
local function buildBillboard(model: Model, anchor: BasePart, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "PriceTag"
	gui.Adornee = anchor
	gui.Size = UDim2.fromScale(9, 2.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 45
	-- Les montants de la vitrine coupaient le texte vu depuis la rue.
	gui.AlwaysOnTop = true
	gui.Parent = model
	return gui
end

local function addLabel(gui: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.94, 0.9)
	label.BackgroundTransparency = 1
	label.Font = Style.Font
	label.TextColor3 = C.goldLight
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.ink
	stroke.Thickness = 2.5
	stroke.Parent = label
	label.Parent = gui
	return label
end

local function setOffer(anchor: BasePart, uid: string?, item: Types.OwnedItem?)
	local listing = item and item.listing
	anchor:SetAttribute("ItemId", if item then item.id else nil)
	anchor:SetAttribute("Level", if item then item.level else nil)
	anchor:SetAttribute("Effects", if item then Pricing.encodeEffects(item.effects) else nil)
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

local function show(anchor: BasePart, uid: string, item: Types.OwnedItem, listing: Types.Listing)
	local current = shown[anchor]
	if not current or current.uid ~= uid or current.level ~= item.level or current.listing ~= listing then
		clear(anchor)
		local onShelf = listing.kind == "shelf"
		local model = Instance.new("Model")
		model.Name = "ForSale"
		local top = anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2, 0)
		local scale = if onShelf then SHELF_SCALE else PEDESTAL_SCALE
		local parts = Toy.build(model, Toy.item(item.id, item.level), top, scale)
		for _, part in parts do
			part.CastShadow = false
		end
		local _, size = model:GetBoundingBox()
		local label = addLabel(
			if onShelf
				then buildPlate(model, anchor)
				else buildBillboard(model, anchor, anchor.Size.Y / 2 + size.Y + 1.5)
		)
		if not onShelf then
			addAura(parts[1], item.id)
			label.TextColor3 = Config.Rarities[Items[item.id].rarity].color:Lerp(C.white, 0.35)
		end
		model.Parent = anchor
		shown[anchor] = {
			uid = uid,
			level = item.level,
			model = model,
			label = label,
			itemId = item.id,
			listing = listing,
		}
	end
	shown[anchor].label.Text = tagText(item.id, listing)
end

local function refresh(plot: Plots.Plot, data: Types.PlayerSave?)
	local shelves: { [number]: string }, pedestals: { [number]: string } = {}, {}
	if data then
		for uid, item in data.inventory do
			if item.listing then
				local slots = if item.listing.kind == "shelf" then shelves else pedestals
				slots[item.listing.slot] = uid
			end
		end
	end
	for index, group in { plot.shelves, plot.pedestals } do
		local slots = if index == 1 then shelves else pedestals
		for slot, anchor in group do
			local uid = slots[slot]
			local item = if data and uid then data.inventory[uid] else nil
			if uid and item and item.listing then
				show(anchor, uid, item, item.listing)
			else
				clear(anchor)
			end
			setOffer(anchor, uid, item)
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
				if listing.kind == "auction" then
					item.label.Text = tagText(item.itemId, listing)
				end
			end
		end
	end)
end

return Display
