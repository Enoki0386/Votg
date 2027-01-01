--!strict
-- Nombres lisibles : 950, 1,250, 12.5K, 3.2M.
local Format = {}

function Format.number(value: number): string
	local amount = math.floor(value)
	if amount >= 1e9 then
		return `{math.floor(amount / 1e8) / 10}B`
	elseif amount >= 1e6 then
		return `{math.floor(amount / 1e5) / 10}M`
	elseif amount >= 1e4 then
		return `{math.floor(amount / 100) / 10}K`
	elseif amount >= 1000 then
		return string.format("%d,%03d", amount // 1000, amount % 1000)
	end
	return tostring(amount)
end

function Format.coins(value: number): string
	return `{Format.number(value)} {if math.floor(value) == 1 then "coin" else "coins"}`
end

-- Probabilité entre 0 et 1, avec une décimale seulement quand elle est petite.
function Format.percent(chance: number): string
	local percent = chance * 100
	return if percent >= 10 then `{math.round(percent)}%` else `{math.round(percent * 10) / 10}%`
end

-- Durée approchée, arrondie vers le haut : « 45 sec », « 3 min ».
function Format.duration(seconds: number): string
	if seconds < 60 then
		return `{math.ceil(seconds)} sec`
	end
	return `{math.ceil(seconds / 60)} min`
end

return Format
