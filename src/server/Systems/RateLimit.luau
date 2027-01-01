--!strict
-- Limite le rythme des demandes d'un joueur.
local RateLimit = {}

-- Renvoie une fonction : true si la demande passe, false si elle arrive trop tôt.
function RateLimit.new(seconds: number): (player: Player) -> boolean
	local lastByPlayer: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	return function(player)
		local now = os.clock()
		local last = lastByPlayer[player]
		if last and now - last < seconds then
			return false
		end
		lastByPlayer[player] = now
		return true
	end
end

return RateLimit
