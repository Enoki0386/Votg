--!strict
-- Grille de cartes d'objets. Une carte n'est recréée que si son objet a changé, et les nouvelles arrivent
-- quelques-unes par image. Les suivantes ne sont créées qu'en faisant défiler : un sac de 100 objets ne coûte pas
-- plus cher à afficher qu'un sac de 20.
local RunService = game:GetService("RunService")

local Inventory = require(script.Parent.Inventory)
local ItemCard = require(script.Parent.ItemCard)
local Ui = require(script.Parent.Ui)

local PER_FRAME = 4
local FIRST = 20 -- cartes créées à l'ouverture
local MORE = 15 -- puis par tranche, en approchant du bas
local MARGIN = 250 -- pixels avant le bas

type Card = { frame: Frame, level: number, itemId: string }

export type CardGrid = {
	scroll: ScrollingFrame,
	update: (entries: { Inventory.Entry }) -> (),
}

local CardGrid = {}

-- decorate est appelé à chaque mise à jour, pour poser une pastille ou un cadenas sur la carte.
function CardGrid.new(
	parent: Instance,
	onClick: (entry: Inventory.Entry) -> (),
	decorate: ((frame: Frame, entry: Inventory.Entry) -> ())?
): CardGrid
	local scroll = Ui.grid(parent, Vector2.new(ItemCard.Width, ItemCard.Height))
	local cards: { [string]: Card } = {}
	local version = 0
	local limit = FIRST
	local latest: { Inventory.Entry } = {}
	local onDecorate = decorate or function() end

	local function update(entries: { Inventory.Entry })
		version += 1
		local mine = version
		latest = entries
		local wanted: { [string]: Inventory.Entry } = {}
		for _, entry in entries do
			wanted[entry.uid] = entry
		end
		for uid, card in cards do
			local entry = wanted[uid]
			if not entry or entry.item.level ~= card.level or entry.item.id ~= card.itemId then
				card.frame:Destroy()
				cards[uid] = nil
			end
		end
		task.spawn(function()
			local built = 0
			for index, entry in entries do
				if index > limit then
					break
				end
				local card = cards[entry.uid]
				if not card then
					if built >= PER_FRAME then
						built = 0
						RunService.Heartbeat:Wait()
						-- Une mise à jour plus récente a pris le relais.
						if version ~= mine or not scroll.Parent then
							return
						end
					end
					built += 1
					local frame = ItemCard.new(scroll, entry.item, function()
						onClick(entry)
					end)
					card = { frame = frame, level = entry.item.level, itemId = entry.item.id }
					cards[entry.uid] = card
				end
				card.frame.LayoutOrder = index
				onDecorate(card.frame, entry)
			end
		end)
	end

	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local bottom = scroll.CanvasPosition.Y + scroll.AbsoluteWindowSize.Y
		if limit < #latest and bottom > scroll.AbsoluteCanvasSize.Y - MARGIN then
			limit += MORE
			update(latest)
		end
	end)

	return { scroll = scroll, update = update }
end

return CardGrid
