--!strict
-- Grille de cartes d'objets. Une carte n'est recréée que si son objet a changé, et les nouvelles arrivent
-- quelques-unes par image : ouvrir un sac plein ne fige plus le jeu.
local RunService = game:GetService("RunService")

local Inventory = require(script.Parent.Inventory)
local ItemCard = require(script.Parent.ItemCard)
local Ui = require(script.Parent.Ui)

local PER_FRAME = 4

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
	local onDecorate = decorate or function() end

	local function update(entries: { Inventory.Entry })
		version += 1
		local mine = version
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

	return { scroll = scroll, update = update }
end

return CardGrid
