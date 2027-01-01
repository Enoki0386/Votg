--!strict
-- Pose les objets en vente dans la boutique : étagères pour les PNJ, piliers pour les joueurs.
-- Les piliers portent aussi l'offre en attributs, lus par les clients pour acheter ou enchérir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Format = require(ReplicatedStorage.Shared.Format)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Types = require(ReplicatedStorage.Shared.Types)
local Inventory = require(script.Parent.Inventory)
local PlayerData = require(script.Parent.PlayerData)
local Plots = require(script.Parent.Plots)

local SHELF_SCALE, PEDESTAL_SCALE = 0.6, 0.95
local C = Style.Color

type Shown = { uid: string, level: number, model: Model, label: TextLabel, listing: Types.Listing }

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
	gui.Size = if onShelf then UDim2.fromScale(4, 0.9) else UDim2.fromScale(7, 2.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = if onShelf then 45 else 90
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
		Toy.build(model, Toy.item(item.id, item.level), top, if onShelf then SHELF_SCALE else PEDESTAL_SCALE)
		local _, size = model:GetBoundingBox()
		-- Sur une étagère, l'étiquette est collée au rebord, sous l'objet.
		local height = if onShelf then -0.5 else anchor.Size.Y / 2 + size.Y + 1.5
		local label = buildTag(model, anchor, height, onShelf)
		if onShelf then
			(label.Parent :: BillboardGui).StudsOffset = Vector3.new(0, 0, 1.4)
		end
		model.Parent = anchor
		shown[anchor] = { uid = uid, level = item.level, model = model, label = label, listing = listing }
	end
	shown[anchor].label.Text = tagText(listing)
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
			if index == 2 then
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
				if item.listing.kind == "auction" then
					item.label.Text = tagText(item.listing)
				end
			end
		end
	end)
end

return Display
