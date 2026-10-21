-- Cash as players see it (Brice, 2026-10-20: "just have trolls and cash and each troll is 100 cash"): the saved balance
-- (player attribute Cash, save field Cash) counts in Troll units; on screen each unit is GameConfig.Trolls.CashValue
-- dollars. Prices and payouts stay in units in GameConfig (EscapeCash 30 = $3,000).
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

local Money = {}

function Money.dollars(units: number): number
	return math.floor(units) * GameConfig.Trolls.CashValue
end

-- 3200 -> "3,200"
function Money.commas(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (if n < 0 then "-" else "") .. out
end

-- units -> "$3,200"
function Money.text(units: number): string
	return "$" .. Money.commas(Money.dollars(units))
end

return Money
