--!strict
-- What the HUD's Shop window shows (StarterPlayerScripts/Hud.local.luau, Shared/StoreUI.luau): the items in order and
-- one short line each for their cards (Creator Hub's longer descriptions: marketing/store-items.md). Names, kinds,
-- prices and ids come from Shared/ShopItems.
local Store = {}

Store.Order = { "Nuke", "MagicCarpet", "GrappleHook", "StrongThrow", "FlySwatter", "FryingPan", "SpeedCoil", "JumpCoil", "Escape", "Escape20" }

Store.Blurb = {
	Nuke = "Blast everyone off the tower!",
	MagicCarpet = "Fly anywhere. Yours forever.",
	GrappleHook = "Zip to walls, yank players.",
	StrongThrow = "Throw players twice as far.",
	FlySwatter = "SWAT players off the tower.",
	FryingPan = "BONK! Slam players on the head.",
	SpeedCoil = "Run twice as fast.",
	JumpCoil = "Jump way higher.",
	Escape = "Break free when grabbed.",
	Escape20 = "20 Escapes, half price!",
}

-- the Starter Pack's worth if bought one by one (its window and the HUD tag)
function Store.packWorth(items: any): number
	local pack = items.StarterPack
	local worth = (pack.Escapes or 0) * items.Escape.Price
	for _, key in pack.Includes or {} do
		worth += items[key].Price
	end
	return worth
end

return Store
