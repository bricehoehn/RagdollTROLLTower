--!strict
-- What THIS player pays, for every price the game shows (client only; Brice, 2026-10-15: "all areas of the game
-- showing a price should reflect the price THEY pay, if they have a discount. if they dont, it should show the regular
-- price"). Roblox's MarketplaceService:GetProductInfoAsync, asked from the player's own game, answers PriceInRobux =
-- what they pay after their discounts (a Roblox Plus subscription and the like; UserBasePriceInRobux is the price
-- before them). Until it answers, or if it fails, the list price from Shared/ShopItems shows.
--   Prices.of("Nuke") -> 89 (or less)     Prices.text("Nuke") -> "89"
--   Prices.watch(function() ... end)        runs now and again whenever a price comes in
--   Prices.ofBundle(bundleId, listPrice)   a catalog bundle (the outfit room), fetched on first ask
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local ShopItems = require(script.Parent:WaitForChild("ShopItems"))

local Prices = {}

local known: { [string]: number } = {} -- ("Pass:<id>" / "Product:<id>" / "Bundle:<id>") -> what this player pays
local asked: { [string]: boolean } = {}
local changed = Instance.new("BindableEvent")
Prices.Changed = changed.Event

local INFO_TYPE = {
	Pass = Enum.InfoType.GamePass,
	Product = Enum.InfoType.Product,
	Bundle = Enum.InfoType.Bundle,
}

-- ask Roblox (one at a time, a few tries: it's rate-limited) and remember the answer
local queue: { { kind: string, id: number } } = {}
local running = false
local function pump()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			local job = table.remove(queue, 1) :: { kind: string, id: number }
			for try = 1, 3 do
				local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, job.id, INFO_TYPE[job.kind])
				local paid: number? = nil
				if ok and typeof(info) == "table" then
					if typeof(info.PriceInRobux) == "number" then
						paid = info.PriceInRobux
					elseif typeof(info.UserBasePriceInRobux) == "number" then
						-- (a bundle answers only its base price and the discounts: measured 2026-10-15, Woman Blocky Doll:
						-- base 175, RobloxPlusSubscription -35)
						local p = info.UserBasePriceInRobux
						for _, discount in (if typeof(info.PriceDiscountDetails) == "table" then info.PriceDiscountDetails else {}) do
							if typeof(discount) == "table" and typeof(discount.AmountInRobux) == "number" then
								p -= discount.AmountInRobux
							end
						end
						paid = math.max(0, p)
					end
				end
				if paid then
					local k = job.kind .. ":" .. job.id
					if known[k] ~= paid then
						known[k] = paid
						changed:Fire(k)
					end
					break
				end
				task.wait(2 * try)
			end
			task.wait(0.1)
		end
		running = false
	end)
end

local function ask(kind: string, id: number)
	local k = kind .. ":" .. id
	if asked[k] or RunService:IsServer() then
		return
	end
	asked[k] = true
	table.insert(queue, { kind = kind, id = id })
	pump()
end

-- what this player pays for a Shared/ShopItems item (its list price until Roblox answers)
function Prices.of(key: string): number
	local item = ShopItems[key]
	if not item then
		return 0
	end
	local kind = item.Kind
	if (kind == "Pass" or kind == "Product") and item.Id and item.Id ~= 0 then
		local paid = known[kind .. ":" .. item.Id]
		if paid then
			return paid
		end
		ask(kind, item.Id)
	end
	return item.Price or 0
end

function Prices.text(key: string): string
	return tostring(Prices.of(key))
end

-- a catalog bundle's price for this player (`listPrice` until Roblox answers)
function Prices.ofBundle(id: number, listPrice: number): number
	local paid = known["Bundle:" .. id]
	if paid then
		return paid
	end
	ask("Bundle", id)
	return listPrice
end

-- run `fn` now and whenever a price comes in (for labels that show prices)
function Prices.watch(fn: () -> ()): RBXScriptConnection
	local connection = Prices.Changed:Connect(fn)
	task.spawn(fn)
	return connection
end

-- ask for every sold item at the start, so the windows open with the right prices
if not RunService:IsServer() then
	for _, item in ShopItems do
		if (item.Kind == "Pass" or item.Kind == "Product") and item.Id and item.Id ~= 0 then
			ask(item.Kind, item.Id)
		end
	end
end

return Prices
