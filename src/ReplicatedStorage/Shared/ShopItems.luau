-- Items sold or given on pedestals. A pedestal = any Model in Workspace tagged ItemPedestal with an Item attribute set
-- to a key below (Server/Shop.server.luau shows the item floating and turning over it, with a Buy / Take prompt and a
-- label). Kind: "Free" (take it), "Pass" (game pass: owned for good), "Product" (developer product: bought again each
-- time), "Group" (free for members of Brice's group, GameConfig.Group; taken again each time). Id = the pass /
-- product id from Creator Hub; 0 until it's created (Studio then gives it free as a test, the live game says "coming
-- soon"). Art = the model in ServerStorage.Art. Price = the label's price (R$). Tilt = degrees
-- the display leans forward (optional). Names and prices are the reference's for now: Brice sets ours.
-- Equip = a held item (a hotbar Tool named Name): bought, the pedestal's prompt turns to Equip for you, and pressing it
-- puts the item in your hand (Brice, 2026-10-13: "u simply grab them from the pedistool to equipt"); kept until you
-- die, then grabbed again. Nothing is handed out on spawn.
-- Items with no Art are never on a pedestal (other code sells them through ServerStorage.ShopUse).
local ShopItems = {
	Nuke = { Name = "KILL EVERYONE", Kind = "Product", Id = 0, Price = 99, Art = "Nuke" },
	-- free at the top of the tower (Brice, 2026-10-13: "centered in the box at the top of the tower, free to grab once
	-- u make it to the top"; was a 399 pass in the lobby)
	MagicCarpet = { Name = "Magic Carpet", Kind = "Free", Art = "MagicCarpet", Tilt = 20, Equip = true },
	-- the lobby row's second pedestal (where the carpet was; Brice: "8 robux same as in photo")
	SpeedCoil = { Name = "Speed Coil", Kind = "Pass", Id = 0, Price = 8, Art = "SpeedCoil", Equip = true },
	-- lobby pedestals 3 and 4 (Brice, 2026-10-13: "on pedestals for sale"); 199 = the reference's Ban Hammer for now
	FlySwatter = { Name = "Fly Swatter", Kind = "Pass", Id = 0, Price = 199, Art = "FlySwatter", Equip = true },
	GrappleHook = { Name = "Grapple Hook", Kind = "Pass", Id = 0, Price = 199, Art = "GrappleHook", Equip = true },
	-- in the group room: they float you up to the top (Server/Group.server.luau)
	Balloons = { Name = "Balloons", Kind = "Group", Art = "Balloons" },
	-- the ESCAPE button while you're held (Brice: 19 R$; Server/Carry uses it right away)
	Escape = { Name = "Escape", Kind = "Product", Id = 0, Price = 19 },
}

return ShopItems
