-- The outfit room's mannequins (Server/Outfits.server.luau): List[n] stands on the podium with Slot = n
-- (Workspace.Base.OutfitRoom.Podiums: 1-10 west wall from the entrance, 11-16 back wall west to east, 17-26 east wall
-- from the back). Each item: { catalog asset id, kind }; kinds: Shirt, Pants, TShirt, Face, HairAccessory, Hat,
-- FaceAccessory, NeckAccessory, ShoulderAccessory, FrontAccessory, BackAccessory, WaistAccessory. Buying an outfit
-- prompts every item at once (at most 20). Skin: the mannequin's skin (default Skins, by slot).
-- Picked from the catalog by the agent (2026-10-13, search by theme, paid items only, no brand / film names):
-- placeholders for Brice to swap (an item's id is the number in its catalog page's address).
local Outfits = {}

export type Outfit = { Name: string, Skin: Color3?, Items: { { any } } }

Outfits.Skins = {
	Color3.fromRGB(255, 204, 153),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(160, 95, 53),
	Color3.fromRGB(105, 64, 40),
}

Outfits.List = {
	{ Name = "All Black", Items = {
		{ 12536857735, "Shirt" }, -- black hoodie R$9
		{ 12800628933, "Pants" }, -- Black Cargo pants R$5
		{ 14390235242, "HairAccessory" }, -- Black messy hair R$52
		{ 16142251377, "Hat" }, -- Black Headphones R$76
	} },
	{ Name = "Angel", Items = {
		{ 11035256849, "Shirt" }, -- White Hoodie R$5
		{ 138693496451883, "Pants" }, -- white sweatpants R$6
		{ 78893264372119, "HairAccessory" }, -- White Fluffy Hair R$52
		{ 12382955238, "BackAccessory" }, -- White Angel Wings R$112
		{ 106360041707596, "Hat" }, -- Halo R$76
	} },
	{ Name = "Ocean", Items = {
		{ 14828576944, "Shirt" }, -- Blue Hawaiian Shirt R$7
		{ 6173258250, "Pants" }, -- white shorts R$5
		{ 92781335435326, "HairAccessory" }, -- Brown Curly Hair R$52
		{ 17200527603, "FaceAccessory" }, -- Pink Snorkel Goggles R$76
	} },
	{ Name = "Cozy Teddy", Items = {
		{ 118619806645581, "Shirt" }, -- teddy bear sweater R$7
		{ 97106401856296, "Pants" }, -- beige sweatpants R$5
		{ 112879467399928, "HairAccessory" }, -- Brown Messy Hair R$52
		{ 80718878123406, "Hat" }, -- Propeller Hat R$76
	} },
	{ Name = "Baddie", Items = {
		{ 5121029513, "Shirt" }, -- black crop top R$5
		{ 8989340934, "Pants" }, -- Black Flared Disco Suit Pants R$5
		{ 70512543840435, "HairAccessory" }, -- long black hair R$64
		{ 10998555883, "Hat" }, -- Heart Sunglasses R$76
	} },
	{ Name = "Pink Y2K", Items = {
		{ 14136046888, "Shirt" }, -- Pink Y2k Top R$5
		{ 11713159541, "Pants" }, -- pink mini skirt R$7
		{ 136575144708891, "HairAccessory" }, -- Pink Pigtails R$52
		{ 18934311447, "Hat" }, -- Pink Bow R$76
	} },
	{ Name = "Red Dress", Items = {
		{ 138657946501982, "Shirt" }, -- Red dress R$5
		{ 9350274535, "Pants" }, -- red heels R$7
		{ 101555578380127, "HairAccessory" }, -- Black long hair R$52
		{ 85428167412524, "Hat" }, -- gold earrings R$76
	} },
	{ Name = "Preppy", Items = {
		{ 98252749615721, "Shirt" }, -- White Polo Sweater R$5
		{ 5280612505, "Pants" }, -- Khaki Pants R$5
		{ 89620300476308, "HairAccessory" }, -- Side Parted Hair (Blonde) R$52
		{ 78688077482126, "Hat" }, -- glasses R$76
	} },
	{ Name = "Cowboy", Items = {
		{ 18750019473, "Shirt" }, -- Brown Cowboy Flannel R$7
		{ 18626059800, "Pants" }, -- Blue Cowboy Jeans R$5
		{ 13366425462, "HairAccessory" }, -- Brown Hair R$52
		{ 99461842102686, "Hat" }, -- Cowboy Hat R$76
	} },
	{ Name = "Goth", Items = {
		{ 104189875807881, "Shirt" }, -- goth corset top R$5
		{ 6394710129, "Pants" }, -- Black plaid skirt R$5
		{ 12773023518, "HairAccessory" }, -- Black Hair Bangs R$52
		{ 98306538090209, "NeckAccessory" }, -- Spiked Choker R$44
	} },
	{ Name = "Skater", Items = {
		{ 12053023256, "Shirt" }, -- graphic tee skater R$7
		{ 14561659777, "Pants" }, -- Baggy jeans R$5
		{ 12947672920, "HairAccessory" }, -- Messy Brown Hair R$52
		{ 98861485098664, "Hat" }, -- Beanie R$76
	} },
	{ Name = "Kawaii", Items = {
		{ 8636608401, "Shirt" }, -- Pastel Orange Cute Fox Hoodie R$7
		{ 5620958000, "Pants" }, -- pastel skirt R$5
		{ 112840386066137, "HairAccessory" }, -- pastel pink long hair R$52
		{ 127793465344241, "Hat" }, -- Bunny Ears R$76
	} },
	{ Name = "Sporty", Items = {
		{ 110609063459866, "Shirt" }, -- Basketball Jersey R$5
		{ 6411543526, "Pants" }, -- Basketball Shorts R$5
		{ 105034447346251, "HairAccessory" }, -- Short Black Hair R$52
		{ 18664013611, "Hat" }, -- Headband R$76
	} },
	{ Name = "Grunge", Items = {
		{ 126513202876134, "Shirt" }, -- grunge flannel R$5
		{ 11947779109, "Pants" }, -- Ripped Black Jeans R$5
		{ 13033796177, "HairAccessory" }, -- Messy Black Hair R$52
		{ 137529656030702, "Hat" }, -- Black Beanie R$76
	} },
	{ Name = "Vampire", Items = {
		{ 87091252247330, "Shirt" }, -- Vampire Suit R$5
		{ 16604905528, "Pants" }, -- Black Dress Pants R$5
		{ 6682451716, "HairAccessory" }, -- Black Slicked Back Hair R$60
		{ 98901301450783, "BackAccessory" }, -- vampire cape R$112
	} },
	{ Name = "Fairy", Items = {
		{ 7107234028, "Shirt" }, -- pink fairy dress R$7
		{ 7534855185, "Pants" }, -- Green Skirt R$5
		{ 13316870023, "HairAccessory" }, -- Long Blonde Hair R$52
		{ 118024733329759, "ShoulderAccessory" }, -- fairy wings R$44
	} },
	{ Name = "Summer", Items = {
		{ 17589532513, "Shirt" }, -- Summer Crop Top R$7
		{ 14262996290, "Pants" }, -- denim shorts R$5
		{ 14519900391, "HairAccessory" }, -- Blonde Wavy Hair R$52
		{ 18642027471, "Hat" }, -- Sun Hat R$76
	} },
	{ Name = "Winter", Items = {
		{ 107800122319224, "Shirt" }, -- puffer jacket R$5
		{ 1088738758, "Pants" }, -- Snowpants R$5
		{ 14091079344, "HairAccessory" }, -- Brown Hair R$52
		{ 78575066197062, "NeckAccessory" }, -- Winter Scarf R$44
	} },
	{ Name = "Gamer", Items = {
		{ 1099023157, "Shirt" }, -- Gamer hoodie R$5
		{ 95099994437833, "Pants" }, -- Black Joggers R$5
		{ 100199420486417, "HairAccessory" }, -- Messy Hair R$52
		{ 15063491407, "Hat" }, -- Red/Black Gaming Headset R$76
	} },
	{ Name = "Cat", Items = {
		{ 122046083774030, "Shirt" }, -- cat hoodie R$8
		{ 6603162554, "Pants" }, -- Black skirt R$5
		{ 72875316411983, "HairAccessory" }, -- Black Hair R$52
		{ 16545644338, "Hat" }, -- Cat Ears R$76
	} },
	{ Name = "Ninja", Items = {
		{ 3244509561, "Shirt" }, -- Shadowy Ninja Outfit R$5
		{ 7293882203, "Pants" }, -- Ninja pants R$5
		{ 92034779008896, "HairAccessory" }, -- Black Ponytail Hair R$52
		{ 14677432241, "WaistAccessory" }, -- Katana R$52
	} },
	{ Name = "Rich", Items = {
		{ 10506683964, "Shirt" }, -- Black Suit & Tie R$5
		{ 16419869728, "Pants" }, -- Black suit pants R$5
		{ 110296080053853, "HairAccessory" }, -- slick back hair R$52
		{ 12419967185, "NeckAccessory" }, -- gold chain R$44
	} },
	{ Name = "Hippie", Items = {
		{ 2323386172, "Shirt" }, -- Tie Dye Shirt R$5
		{ 72535811310756, "Pants" }, -- flare jeans R$5
		{ 13621444194, "HairAccessory" }, -- Long Brown Hair R$52
		{ 15101512570, "FaceAccessory" }, -- Round Sunglasses R$76
	} },
	{ Name = "Rocker", Items = {
		{ 6129656548, "Shirt" }, -- Leather Jacket R$5
		{ 5866746364, "Pants" }, -- black ripped jeans R$5
		{ 15908720766, "HairAccessory" }, -- Rock Candy Hair R$52
		{ 71651446732208, "BackAccessory" }, -- Guitar R$112
	} },
	{ Name = "Princess", Items = {
		{ 138665847565477, "Shirt" }, -- pink princess dress R$5
		{ 118225380888992, "Pants" }, -- princess skirt R$7
		{ 13621450158, "HairAccessory" }, -- Long Blonde Hair R$52
		{ 123961212569839, "Hat" }, -- Gold Crown R$76
	} },
	{ Name = "Pirate", Items = {
		{ 4982406475, "Shirt" }, -- PIRATE SHIRT R$5
		{ 128102144947875, "Pants" }, -- Pirate Pants R$5
		{ 12819326, "HairAccessory" }, -- Long Black Hair R$52
		{ 129890054002639, "Hat" }, -- Pirate Hat R$76
	} },
}

return Outfits
