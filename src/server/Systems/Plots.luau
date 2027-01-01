--!strict
-- Attribue une parcelle libre à chaque joueur et la libère à son départ.
local Players = game:GetService("Players")

local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.Parent.World)

type Plot = {
	refs: World.PlotRefs,
	owner: Player?,
}

local plots: { Plot } = {}
local waiting: { Player } = {}

local Plots = {}

local function setOwner(plot: Plot, owner: Player?)
	plot.owner = owner
	plot.refs.model:SetAttribute("OwnerUserId", if owner then owner.UserId else nil)
	plot.refs.signLabel.Text = if owner then `Pawn shop de {owner.DisplayName}` else "Parcelle libre"
end

function Plots.getPlot(player: Player): World.PlotRefs?
	for _, plot in plots do
		if plot.owner == player then
			return plot.refs
		end
	end
	return nil
end

local function assign(player: Player)
	if player.Parent ~= Players then
		return
	end
	for _, plot in plots do
		if not plot.owner then
			setOwner(plot, player)
			return
		end
	end
	-- Plus de joueurs que de parcelles : attend la prochaine qui se libère.
	warn(`[Plots] aucune parcelle libre pour {player.Name}`)
	table.insert(waiting, player)
end

local function release(player: Player)
	local index = table.find(waiting, player)
	if index then
		table.remove(waiting, index)
	end
	for _, plot in plots do
		if plot.owner == player then
			setOwner(plot, table.remove(waiting, 1))
			return
		end
	end
end

function Plots.init(plotRefs: { World.PlotRefs })
	for _, refs in plotRefs do
		table.insert(plots, { refs = refs, owner = nil })
	end
	PlayerData.onLoaded(assign)
	PlayerData.onReleasing(release)
end

return Plots
