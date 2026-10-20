-- Items sold or given on pedestals. A pedestal = any Model in Workspace tagged ItemPedestal with an Item attribute set
-- to a key below (Server/Shop.server.luau shows the item floating and turning over it, with a Buy / Take prompt and a
-- label). Kind: "Free" (take it), "Pass" (game pass: owned for good), "Product" (developer product: bought again each
-- time), "Group" (free for members of Brice's group, GameConfig.Group; taken again each time). Id = the pass /
-- product id from Creator Hub; 0 until it's created (Studio then gives it free as a test, the live game says "coming
-- soon"). Art = the model in ServerStorage.Art. Price = the label's price (R$): the same as Creator Hub's (Brice set
-- them there; ids in 2026-10-14; change both together). Check them logged out (Roblox's public API): Creator Hub and
-- Studio show Brice his Premium discount, not what players pay. Tilt = degrees the display leans forward (optional).
-- Equip = a held item (a hotbar Tool named Name): bought, the pedestal's prompt turns to Equip for you, and pressing it
-- puts the item in your hand (Brice, 2026-10-13: "u simply grab them from the pedistool to equipt"); kept until you
-- die, then grabbed again. Nothing is handed out on spawn.
-- Kind "Playtime" = a playtime hall room's item (Shared/Playtime.luau): free to take once wall Step is open for you
-- (by playtime this visit, or skipped), Gives = the held item's key (its Tool); kept until you die, taken again while
-- the wall stays open (Brice, 2026-10-13: "these only last until death ... it isnt perm like the buyable").
-- Items with no Art are never on a pedestal (other code sells them through ServerStorage.ShopUse).
local ShopItems = {
	Nuke = { Name = "KILL EVERYONE", Kind = "Product", Id = 3718508624, Price = 89, Art = "Nuke" },
	-- the carpet two ways (Brice, 2026-10-13): bought on the lobby row (yours for good, taken from that pedestal), or
	-- free from the pedestal in the middle of the top room ("u can claim it for free but u have to get to the top").
	-- Both give the same Tool (Server/Carpet.server.luau).
	MagicCarpet = { Name = "Magic Carpet", Kind = "Pass", Id = 2037614312, Price = 399, Art = "MagicCarpet", Tilt = 20, Equip = true },
	MagicCarpetTop = { Name = "Magic Carpet", Kind = "Free", Art = "MagicCarpet", Tilt = 20, Equip = true },
	-- the troll course's prize, in the box at its end (Brice, 2026-10-13): "a poor mans carpet, make it brown, look
	-- raggety, old. and make it 1/2 the speed" (GameConfig.Carpet.PoorScale)
	PoorCarpet = { Name = "Poor Man's Carpet", Kind = "Free", Art = "PoorCarpet", Tilt = 20, Equip = true },
	-- the coils (Brice: Roblox's classic coil, "red one for speed blue one for larger jump both 8 robux"), on their own
	-- pair of pedestals on the ground floor; Tilt 90 stands the spring up
	SpeedCoil = { Name = "Speed Coil", Kind = "Pass", Id = 2036498332, Price = 8, Art = "SpeedCoil", Equip = true, Tilt = 90 },
	JumpCoil = { Name = "Jump Coil", Kind = "Pass", Id = 2038076312, Price = 8, Art = "JumpCoil", Equip = true, Tilt = 90 },
	-- free ones in the box at the coil course's end (Brice, 2026-10-13): Gives = the coil's Tool, kept until you die
	SpeedCoilFree = { Name = "Speed Coil", Kind = "Free", Gives = "SpeedCoil", Art = "SpeedCoil", Tilt = 90 },
	JumpCoilFree = { Name = "Jump Coil", Kind = "Free", Gives = "JumpCoil", Art = "JumpCoil", Tilt = 90 },
	-- lobby pedestals 3 and 4 (Brice, 2026-10-13: "on pedestals for sale")
	-- (the swatter R$ 49 since 2026-10-15: "ima change the swatter price to 49 not 89")
	FlySwatter = { Name = "Fly Swatter", Kind = "Pass", Id = 2036072321, Price = 49, Art = "FlySwatter", Equip = true },
	-- the frying pan for good, on the pedestal beside the swatter's (Brice, 2026-10-15: "2037032574 make one sellable
	-- beside the swatter"; the pass he made is "Painful Pan", R$ 89); free until you die in the playtime hall's room 3
	FryingPan = { Name = "Painful Pan", Kind = "Pass", Id = 2037032574, Price = 89, Art = "FryingPan", Equip = true },
	GrappleHook = { Name = "Grapple Hook", Kind = "Pass", Id = 2038094297, Price = 399, Art = "GrappleHook", Equip = true },
	-- the playtime hall (Brice, 2026-10-13): room 1 (5 min) has the fly swatter
	PlaytimeSwatter = { Name = "Fly Swatter", Kind = "Playtime", Step = 1, Gives = "FlySwatter", Art = "FlySwatter" },
	-- rooms 2-4 (Brice, 2026-10-14): "second can be a jump coil, third can be speed coil, fourth can be a rusty grapple
	-- hook that only goes 50 studs and has a 5 second cooldown"; room 3 the frying pan instead of the speed coil
	-- (Brice, 2026-10-15: "put this item in the timer box, 2nd to last behind the rusty gun ... replace one of the coils")
	PlaytimeJumpCoil = { Name = "Jump Coil", Kind = "Playtime", Step = 2, Gives = "JumpCoil", Art = "JumpCoil", Tilt = 90 },
	PlaytimeFryingPan = { Name = "Painful Pan", Kind = "Playtime", Step = 3, Gives = "FryingPan", Art = "FryingPan" },
	PlaytimeRustyGrapple = { Name = "Rusty Grapple", Kind = "Playtime", Step = 4, Gives = "RustyGrapple", Art = "RustyGrapple" },
	-- the rusty grapple itself (only from the playtime hall: no pedestal sells it)
	RustyGrapple = { Name = "Rusty Grapple", Kind = "Free", Art = "RustyGrapple", Equip = true },
	-- the R$ button (and the rewarded ad: the same product) on the playtime hall's next closed wall: opens it now
	-- (also the rewarded ad's reward: Creator Hub > Monetization > Ads)
	PlaytimeSkip = { Name = "Unlock Now", Kind = "Product", Id = 3718508721, Price = 16 },
	-- in the group room: they float you up to the top (Server/Group.server.luau)
	Balloons = { Name = "Balloons", Kind = "Group", Art = "Balloons" },
	-- the ESCAPE button while you're held (Server/Carry uses it right away; bought outside a hold it's kept
	-- for the next one, saved: Server/Saves)
	-- the Admin pass (Brice, 2026-10-14: R$ 799): the HUD's ADMIN button opens its panel (Shared/AdminUI.luau,
	-- Server/Admin.server.luau)
	Admin = { Name = "Admin", Kind = "Pass", Id = 2037182315, Price = 799 },
	-- x2 Throw (Brice, 2026-10-14: "a sellable for x2 throw strength permanent for 49"): your throws fly twice as far
	-- (GameConfig.Throw.PassBoost, Shared/ThrowPath.strength); sold in the HUD's Shop window (Shared/Store). Icon = an
	-- image id for a Shop card with no 3D model (StoreUI): the pass icon Brice uploaded (its displayIconImageAssetId)
	StrongThrow = { Name = "x2 Throw", Kind = "Pass", Id = 2037842320, Price = 49, Icon = 111380216989857 },
	Escape = { Name = "Escape", Kind = "Product", Id = 3718508664, Price = 8, Escapes = 1 }, -- (Escapes: saved with its receipt)
	-- 20 Escapes at half price (Brice, 2026-10-19: "50% off when buying 20 escapes": 20 x 8 = 160 -> 80)
	Escape20 = { Name = "20 Escapes", Kind = "Product", Id = 3720190551, Price = 80, Escapes = 20 },
	-- daily wheel spins (Brice, 2026-10-14: "1 for R$ 25, 5 for R$ 99"; Server/Daily adds Spins): paid random items, so
	-- the wheel shows its odds before buying and the buy is refused where PolicyService says ArePaidRandomItemsRestricted
	Spins1 = { Name = "1 Spin", Kind = "Product", Id = 3718533179, Price = 25, Spins = 1, PaidRandom = true },
	Spins5 = { Name = "5 Spins", Kind = "Product", Id = 3718533265, Price = 99, Spins = 5, PaidRandom = true },
	-- the HUD's Starter Pack (Brice, 2026-10-14: "Both coils + 3 Escapes, R$ 29"): a pass; owning it owns Includes (as if
	-- bought) and hands out Escapes once ever (saved: Server/Saves)
	StarterPack = { Name = "Starter Pack", Kind = "Pass", Id = 2037188308, Price = 29, Includes = { "SpeedCoil", "JumpCoil" }, Escapes = 3 },
}

return ShopItems
