-- The outfit room's mannequins (Server/Outfits.server.luau): List[n] stands on the podium with Slot = n
-- (Workspace.Base.OutfitRoom.Podiums: 1-10 west wall from the entrance, 11-16 back wall west to east, 17-26 east wall
-- from the back). An outfit is a catalog bundle (Bundle = its id: a whole character, body and head and its own look;
-- Price = R$ shown on the prompt) and / or items (Items = { { catalog asset id, kind } }; kinds: Shirt, Pants, TShirt,
-- Face, HairAccessory, Hat, FaceAccessory, NeckAccessory, ShoulderAccessory, FrontAccessory, BackAccessory,
-- WaistAccessory). Buying prompts everything at once (at most 20). Skin: an items-only mannequin's skin (default
-- Skins, by slot); a bundle keeps its own colors.
-- Brice, 2026-10-14: "use the most popular presets ... that all the kids like", then "sell entire kits like sometimes
-- they come with diff body parts too": every outfit is a whole look (clothes, hair, accessories), some on a body style
-- (a bundle: blocky, doll, R6, Headless, Korblox); the girls' looks on the trending girl bodies (Brice: "make the
-- ladies have a diff body style with these clothes"). Body bundles come plain gray: a bundle look gets the mannequin's
-- skin (and the player's own skin colors when tried on). Built from the Marketplace's bestsellers of that week (paid classic
-- shirts / pants, hair, hats, face / neck / back accessories; picture sheets checked by eye): the emo / vkei / goth /
-- Y2K / cutecore trend, streetwear, maid, igari, cozy, preppy, a troll look, a Halloween one. Left out: knock-offs of
-- brands, games, shows and films. Every item was for sale (checked in Studio). Name = our label.
local Outfits = {}

export type Outfit = { Name: string, Skin: Color3?, Bundle: number?, Price: number?, Items: { { any } }? }

Outfits.Skins = {
	Color3.fromRGB(255, 204, 153),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(160, 95, 53),
	Color3.fromRGB(105, 64, 40),
}

Outfits.List = {
	{ Name = "Emo Boy", Items = {
		{ 71846498926163, "Shirt" }, -- Black emo shirt with chains and tattoos R$5
		{ 7581780596, "Pants" }, -- vamp emo cyber y2k streetwear grim rock evade vkei R$5
		{ 14892162637, "HairAccessory" }, -- Fluffy Messy Hair(Black) R$52
		{ 129055253489985, "NeckAccessory" }, -- cross chain R$44
		{ 94153674189964, "FaceAccessory" }, -- vkei goth black face piercings R$76
	} },
	{ Name = "Vkei", Items = {
		{ 123193711263166, "Shirt" }, -- vkei R$5
		{ 72540935611469, "Pants" }, -- vkei R$5
		{ 76105119216006, "HairAccessory" }, -- Black Gothic Messy Edgelord Emo Hair Moe Vkei 61. R$52
		{ 140127383196216, "Hat" }, -- [⏳] Black Steel Horns Of Conquest R$76
		{ 104825429338734, "NeckAccessory" }, -- Black Cute Gothic Laced Angel Choker R$44
	} },
	{ Name = "Goth Angel", Bundle = 48321281378187, Price = 175, Items = { -- body: Woman Doll Thin
		{ 124604403583635, "Shirt" }, -- black and white polka dot lace corset with sleeves R$5
		{ 18105944281, "Pants" }, -- cutecore black bow leg warmers skirt emo goth y2k R$5
		{ 128883646508213, "HairAccessory" }, -- ୨୧ cutecore anime long straight hair - black R$52
		{ 73456731323836, "Hat" }, -- Polka Dot Headband - Black/White R$76
		{ 13935777037, "BackAccessory" }, -- huge white angel wings R$112
	} },
	{ Name = "Cutecore", Bundle = 600698, Price = 175, Items = { -- body: Blush Fashion Doll
		{ 71456654300961, "Shirt" }, -- Black cute R$5
		{ 107307635972932, "Pants" }, -- cute girly skirt bunny outfit R$5
		{ 106955461098363, "HairAccessory" }, -- ♡ : swirly pigtail long hair in blonde+ pink bow R$52
		{ 90842937370582, "Hat" }, -- ♡ ꒰ kawaii black low droopy cat ears R$76
		{ 14365048863, "FaceAccessory" }, -- Low Droopy Kitty Glasses w/ Pink Bow in Black R$76
	} },
	{ Name = "Y2K Baddie", Bundle = 370445, Price = 175, Items = { -- body: Woman Revamped
		{ 12056153845, "Shirt" }, -- red y2k R$5
		{ 95982046269422, "Pants" }, -- y2k denim shorts da hood 2000s leg warmers R$5
		{ 88594255849181, "HairAccessory" }, -- ♡ gyaru y2k emo straight slick hair blonde R$52
		{ 18236318644, "NeckAccessory" }, -- Gold Clover Necklace 3.0 R$44
		{ 6239323549, "FaceAccessory" }, -- Celebrity Bling R$76
	} },
	{ Name = "Streetwear", Items = {
		{ 13707005008, "Shirt" }, -- tech fleece R$5
		{ 13063157758, "Pants" }, -- Jogging Pants R$5
		{ 111963259797542, "HairAccessory" }, -- Black Extreme Spiky Emo Messy Boy Hair 60. R$52
		{ 125892049886895, "Hat" }, -- Backwards Black Cap R$76
		{ 113936189730604, "NeckAccessory" }, -- Black Tactical Neck Gaiter Face Mask R$44
	} },
	{ Name = "Puffer Drip", Items = {
		{ 13307753670, "Shirt" }, -- black version realistic puffer R$5
		{ 15901064855, "Pants" }, -- black grunge dark y2k dh emo boy punk evade R$5
		{ 122001063383379, "HairAccessory" }, -- black spiky emo boy hair 81. R$52
		{ 83960657335506, "Hat" }, -- Worn Black Beanie R$76
		{ 124442197389942, "NeckAccessory" }, -- Black Headphones Neck R$44
	} },
	{ Name = "Maid", Bundle = 225300687639576, Price = 175, Items = { -- body: Woman Icon Doll
		{ 8565346973, "Shirt" }, -- 🤍 Maid Dress R$5
		{ 8565793393, "Pants" }, -- 🐾 Cat Girl Maid outfit dress [-] R$5
		{ 105513355809711, "HairAccessory" }, -- Black Y2K Buns Swept & Newside Bangs Hair R$52
		{ 85925973351261, "Hat" }, -- cute black kitty ears filter R$76
	} },
	{ Name = "Igari Girl", Bundle = 128273029481897, Price = 175, Items = { -- body: Luna Cutie Doll 2d
		{ 75616138850894, "Shirt" }, -- Igari R$5
		{ 136837175916492, "Pants" }, -- igari R$5
		{ 116805164568378, "HairAccessory" }, -- Wispy Straight Long Hair (Brown) R$52
		{ 109543446057602, "Hat" }, -- Brown Leather Beret Hat (Gold) R$76
		{ 86580378204047, "FaceAccessory" }, -- ۶ৎ kawaii doll 3d eyes with lashes R$72
	} },
	{ Name = "Moe Girl", Bundle = 71662481333347, Price = 175, Items = { -- body: Woman Doll v2
		{ 84122492000878, "Shirt" }, -- moe vkei girl R$5
		{ 110992506541382, "Pants" }, -- moe R$5
		{ 113164572673413, "HairAccessory" }, -- ♡ long straight y2k goth emo hair black R$52
		{ 105268898990071, "Hat" }, -- grunge distressed cat cap R$76
	} },
	{ Name = "Blocky Emo", Bundle = 39259882311944, Price = 175, Items = {
		{ 76997048714989, "Shirt" }, -- Shirt R$5
		{ 100035890346155, "Pants" }, -- vkei R$5
		{ 119633773761227, "HairAccessory" }, -- Gothic Black Messy Hair w/ Cross R$52
		{ 115050287111871, "NeckAccessory" }, -- Black Emo Ring Cross Grunge Gothic Neck Scarf R$44
	} },
	{ Name = "Blocky Doll", Bundle = 157779557703157, Price = 175, Items = {
		{ 18835449648, "Shirt" }, -- Y2k R$5
		{ 131112026644105, "Pants" }, -- blush R$5
		{ 112582167400793, "HairAccessory" }, -- Cute Space Buns Updo Hair (Blonde) R$52
		{ 118871368952031, "Hat" }, -- baby pastel pink heart tiara R$76
	} },
	{ Name = "Rich Headless", Bundle = 201, Price = 31000, Items = {
		{ 12142438478, "Shirt" }, -- suit R$5
		{ 91321960147976, "Pants" }, -- black pant R$5
		{ 96943282159690, "NeckAccessory" }, -- gold 67 chain necklace R$44
	} },
	{ Name = "Korblox King", Bundle = 192, Price = 17000, Items = {
		{ 125157548394108, "Shirt" }, -- ROCKSTAR Hoodie (Black) R$5
		{ 91151766440767, "Pants" }, -- Black R$5
		{ 134980470062677, "Hat" }, -- Black and White Crown R$76
		{ 84181171518044, "BackAccessory" }, -- Red and Black Angel Wings R$112
	} },
	{ Name = "Doll Baddie", Bundle = 238208798580824, Price = 175, Items = {
		{ 10632503818, "Shirt" }, -- Red Fang vampire lips haloween dracula diamond R$5
		{ 14876830197, "Pants" }, -- Mandraka baddie moe emo y2k R$7
		{ 97764448372214, "HairAccessory" }, -- Heavenly Swirly Wavy Curly Hair Black R$52
		{ 18925315079, "NeckAccessory" }, -- Gold Clover Pendant Necklace R$44
	} },
	{ Name = "R6 Scene", Bundle = 112514935746365, Price = 175, Items = {
		{ 114341248, "Shirt" }, -- black R$5
		{ 91321960147976, "Pants" }, -- black pant R$5
		{ 122044137491283, "HairAccessory" }, -- 🤍 long protagonist swept scene hair black R$52
		{ 93761718193971, "Hat" }, -- Studded Black Plaid Scene Snapback R$76
	} },
	{ Name = "Troll", Items = {
		{ 17044638424, "Shirt" }, -- dab-on-them-haters R$5
		{ 5706164157, "Pants" }, -- Black Shorts R$5
		{ 112805977332241, "Hat" }, -- clown party hat R$76
		{ 70671047184136, "FaceAccessory" }, -- Deal With It Meme Pixel Sunglasses R$76
		{ 96943282159690, "NeckAccessory" }, -- gold 67 chain necklace R$44
	} },
	{ Name = "Silly Duck", Items = {
		{ 12194571961, "Shirt" }, -- duck R$5
		{ 10546832797, "Pants" }, -- Heart Boxers R$5
		{ 80729225440249, "Hat" }, -- Pot Pan Hat R$76
		{ 121680243677819, "FaceAccessory" }, -- goofy square glasses R$76
		{ 83295904708963, "HairAccessory" }, -- messy cute short hair with tufts in black R$52
	} },
	{ Name = "Rockstar", Items = {
		{ 78689422308727, "Shirt" }, -- Zompe ☠️ R$5
		{ 88270342307378, "Pants" }, -- vkei R$5
		{ 87719366970131, "HairAccessory" }, -- Black Messy Punk Scene Hair R$52
		{ 128430656691718, "BackAccessory" }, -- Y2K Guitar w/ Chain R$112
		{ 75517793065233, "FaceAccessory" }, -- Rockstar Punk Silver Extreme Piercing Set R$76
	} },
	{ Name = "Blonde Prince", Items = {
		{ 15630817253, "Shirt" }, -- white baggy long sleeve tee matching set (m) R$5
		{ 15464582959, "Pants" }, -- white jeans 🕷 R$5
		{ 129445296727654, "HairAccessory" }, -- Celestial Prince Blonde & Gold Hair R$52
		{ 192557913, "BackAccessory" }, -- Sparkling Angel Wings R$800
	} },
	{ Name = "Anime Hero", Items = {
		{ 8852871235, "Shirt" }, -- dark tribal cross zip R$5
		{ 117436666145142, "Pants" }, -- White pants R$5
		{ 139101716417676, "HairAccessory" }, -- White Gothic Messy Edgelord Emo Boy Hair Vkei 34. R$52
		{ 99635836147253, "BackAccessory" }, -- Angelic White Ascended Champion's Cape R$116
	} },
	{ Name = "Witchy", Bundle = 246139859087279, Price = 175, Items = { -- body: Woman Revamped V2
		{ 9683332649, "Shirt" }, -- Black R$7
		{ 116066388451807, "Pants" }, -- Forest Witch Black Gothic Dress R$5
		{ 81736323124132, "HairAccessory" }, -- ♡ long straight y2k goth emo hair vampire red R$52
		{ 5231223671, "Hat" }, -- Black Tophead R$76
		{ 93982753124598, "BackAccessory" }, -- White Angelic Dirty Wings R$112
	} },
	{ Name = "Cozy", Items = {
		{ 86210949347519, "Shirt" }, -- fluffy striped winter hood (tan ver) onesie R$5
		{ 83921242743282, "Pants" }, -- gray aeropostale sweatpants with uggs R$5
		{ 12887272870, "HairAccessory" }, -- Super Messy Fluffy Boy Hair Brown R$52
		{ 70778765668873, "Hat" }, -- Cute Sleeping Cat Kitten on Head - Grey [3.0] R$76
		{ 104446747191536, "NeckAccessory" }, -- 3.0 Plaid Scarf Brown Snow Cozy Striped Knit Warm R$44
	} },
	{ Name = "Preppy", Items = {
		{ 11437157285, "Shirt" }, -- red striped polo y2k thrifted gyaru realistic R$5
		{ 17499068003, "Pants" }, -- Jorts R$7
		{ 81925899554541, "HairAccessory" }, -- Black Korean Idol 2 Block Hair R$52
		{ 102702422571506, "FaceAccessory" }, -- Glasses R$76
	} },
	{ Name = "Pumpkin", Items = {
		{ 121052388840520, "Shirt" }, -- vkei R$5
		{ 74827642361405, "Pants" }, -- vkei R$5
		{ 120623534897391, "HairAccessory" }, -- HALLOWEEN PUMPKIN HAT HAIR(BLACK ORANGE) R$52
		{ 134721172715164, "FaceAccessory" }, -- Dirty Bandage Blindfold R$76
	} },
	{ Name = "Fighter", Items = {
		{ 129483850477831, "Shirt" }, -- Boxing R$5
		{ 14285822913, "Pants" }, -- Kit bermuda black d'cria mandrake R$5
		{ 116773763268018, "HairAccessory" }, -- Black Messy Dragon Hunter Hair R$52
		{ 88233216369931, "NeckAccessory" }, -- Black Imperial Neck Fur 3.0 R$44
	} },
}

return Outfits
