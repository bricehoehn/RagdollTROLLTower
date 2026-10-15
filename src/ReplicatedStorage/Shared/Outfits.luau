-- The outfit room's mannequins (Server/Outfits.server.luau): List[n] stands on the podium with Slot = n
-- (Workspace.Base.OutfitRoom.Podiums: 1-10 west wall from the entrance, 11-16 back wall west to east, 17-26 east wall
-- from the back). An outfit is a catalog bundle (Bundle = its id: a whole character, body and head and its own look;
-- Price = R$ shown on the prompt) and / or items (Items = { { catalog asset id, kind } }; kinds: Shirt, Pants, TShirt,
-- Face, HairAccessory, Hat, FaceAccessory, NeckAccessory, ShoulderAccessory, FrontAccessory, BackAccessory,
-- WaistAccessory). Face = a face bundle (its Bundle id and the dynamic Head asset in it): the look wears that head, and
-- buying adds the face bundle. Buying prompts everything at once (at most 20). Skin: the mannequin's skin (default
-- Skins, by slot).
-- Brice, 2026-10-14 (photos of the ones he likes; "the women bodies type is a hit"): the ones he didn't show were
-- replaced by 8 new women on doll bodies, each with a different popular cute face; every skin a shade of white. Then
-- the guys (Brice: "masculine, trendy, cool looking fits ... mostly r15 bodies ... same style as the women"): 5 new
-- (Flannel Grunge, Blue Y2K, Denim Fit, Varsity, Plaid Emo) for the weak ones; 14 women and 12 men, and they alternate
-- around the room ("have them oriented where they kind of alternate"; the last two by the entrance are women).
-- Brice, 2026-10-14: "use the most popular presets ... that all the kids like", then "sell entire kits like sometimes
-- they come with diff body parts too": every outfit is a whole look (clothes, hair, accessories), some on a body style
-- (a bundle: blocky, doll, R6, Headless, Korblox); the girls' looks on the trending girl bodies (Brice: "make the
-- ladies have a diff body style with these clothes"). Body bundles come plain gray: a bundle look gets the mannequin's
-- skin (and the player's own skin colors when tried on). Built from the Marketplace's bestsellers of that week (paid classic
-- shirts / pants, hair, hats, face / neck / back accessories; picture sheets checked by eye): the emo / vkei / goth /
-- Y2K / cutecore trend, streetwear, maid, igari, cozy, preppy, a troll look, a Halloween one. Left out: knock-offs of
-- brands, games, shows and films. Every item was for sale (checked in Studio). Name = our label.
local Outfits = {}

export type Outfit = { Name: string, Skin: Color3?, Bundle: number?, Price: number?, Face: { Bundle: number, Head: number }?, Items: { { any } }? }

Outfits.Skins = { -- (light skin only: Brice, 2026-10-14: "make all characters white skin colored"; the women each
	-- have their own Skin, all different shades: "make sure theyre all diff shades of white skin")
	Color3.fromRGB(255, 220, 190),
	Color3.fromRGB(241, 202, 168),
	Color3.fromRGB(250, 212, 184),
	Color3.fromRGB(234, 190, 156),
	Color3.fromRGB(246, 208, 176),
}

Outfits.List = {
	{ Name = "Blocky Doll", Skin = Color3.fromRGB(255, 228, 208), Bundle = 157779557703157, Price = 175, Items = {
		{ 18835449648, "Shirt" }, -- Y2k R$5
		{ 131112026644105, "Pants" }, -- blush R$5
		{ 112582167400793, "HairAccessory" }, -- Cute Space Buns Updo Hair (Blonde) R$52
		{ 118871368952031, "Hat" }, -- baby pastel pink heart tiara R$76
	} },
	{ Name = "Emo Boy", Items = {
		{ 71846498926163, "Shirt" }, -- Black emo shirt with chains and tattoos R$5
		{ 7581780596, "Pants" }, -- vamp emo cyber y2k streetwear grim rock evade vkei R$5
		{ 14892162637, "HairAccessory" }, -- Fluffy Messy Hair(Black) R$52
		{ 129055253489985, "NeckAccessory" }, -- cross chain R$44
		{ 94153674189964, "FaceAccessory" }, -- vkei goth black face piercings R$76
	} },
	{ Name = "Pink Princess", Bundle = 157779557703157, Price = 175, Skin = Color3.fromRGB(255, 226, 204),
		Face = { Bundle = 239205906921941, Head = 114182611404993 }, Items = { -- body: Woman Blocky Doll; face: kawaii doll puppy eyes
		{ 12531188286, "Shirt" }, -- Pink & white off shoulder kawaii shirt
		{ 15476545612, "Pants" }, -- Pink Soft Preppy Skirt
		{ 98757749181872, "HairAccessory" }, -- blonde wavy hair with a pink bow
		{ 108254553300342, "Hat" }, -- cute tiara with bows in pink
	} },
	{ Name = "Vkei", Items = {
		{ 123193711263166, "Shirt" }, -- vkei R$5
		{ 72540935611469, "Pants" }, -- vkei R$5
		{ 76105119216006, "HairAccessory" }, -- Black Gothic Messy Edgelord Emo Hair Moe Vkei 61. R$52
		{ 140127383196216, "Hat" }, -- [⏳] Black Steel Horns Of Conquest R$76
		{ 104825429338734, "NeckAccessory" }, -- Black Cute Gothic Laced Angel Choker R$44
	} },
	{ Name = "Goth Angel", Skin = Color3.fromRGB(255, 232, 214), Bundle = 48321281378187, Price = 175, Items = { -- body: Woman Doll Thin
		{ 124604403583635, "Shirt" }, -- black and white polka dot lace corset with sleeves R$5
		{ 18105944281, "Pants" }, -- cutecore black bow leg warmers skirt emo goth y2k R$5
		{ 128883646508213, "HairAccessory" }, -- ୨୧ cutecore anime long straight hair - black R$52
		{ 73456731323836, "Hat" }, -- Polka Dot Headband - Black/White R$76
		{ 13935777037, "BackAccessory" }, -- huge white angel wings R$112
	} },
	{ Name = "Streetwear", Items = {
		{ 13707005008, "Shirt" }, -- tech fleece R$5
		{ 13063157758, "Pants" }, -- Jogging Pants R$5
		{ 111963259797542, "HairAccessory" }, -- Black Extreme Spiky Emo Messy Boy Hair 60. R$52
		{ 125892049886895, "Hat" }, -- Backwards Black Cap R$76
		{ 113936189730604, "NeckAccessory" }, -- Black Tactical Neck Gaiter Face Mask R$44
	} },
	{ Name = "Y2K Hot Pink", Bundle = 238208798580824, Price = 175, Skin = Color3.fromRGB(246, 212, 182),
		Face = { Bundle = 214149416758720, Head = 113212944427848 }, Items = { -- body: Woman Doll; face: Freckled Mean Girl Makeup Light
		{ 91719057651828, "Shirt" }, -- hot pink
		{ 11887325491, "Pants" }, -- cute preppy jeans y2k
		{ 11886328486, "HairAccessory" }, -- long blonde hair
		{ 83899074355328, "FaceAccessory" }, -- Cute Hot Pink Nerdy Glasses
	} },
	{ Name = "Puffer Drip", Items = {
		{ 13307753670, "Shirt" }, -- black version realistic puffer R$5
		{ 15901064855, "Pants" }, -- black grunge dark y2k dh emo boy punk evade R$5
		{ 122001063383379, "HairAccessory" }, -- black spiky emo boy hair 81. R$52
		{ 83960657335506, "Hat" }, -- Worn Black Beanie R$76
		{ 124442197389942, "NeckAccessory" }, -- Black Headphones Neck R$44
	} },
	{ Name = "Maid", Skin = Color3.fromRGB(238, 200, 168), Bundle = 225300687639576, Price = 175, Items = { -- body: Woman Icon Doll
		{ 8565346973, "Shirt" }, -- 🤍 Maid Dress R$5
		{ 8565793393, "Pants" }, -- 🐾 Cat Girl Maid outfit dress [-] R$5
		{ 105513355809711, "HairAccessory" }, -- Black Y2K Buns Swept & Newside Bangs Hair R$52
		{ 85925973351261, "Hat" }, -- cute black kitty ears filter R$76
	} },
	{ Name = "Flannel Grunge", Items = { -- (Brice, 2026-10-14: trendy guys on R15, the women's vibe for boys)
		{ 12499718918, "Shirt" }, -- red and black flannel jacket
		{ 10011797171, "Pants" }, -- ripped jeans
		{ 16199722680, "HairAccessory" }, -- black messy wolf cut
		{ 6441016373, "Hat" }, -- black beanie
		{ 5355321395, "NeckAccessory" }, -- silver chain
	} },
	{ Name = "Lavender Doll", Bundle = 48321281378187, Price = 175, Skin = Color3.fromRGB(252, 220, 196),
		Face = { Bundle = 204196407768330, Head = 114942542260945 }, Items = { -- body: Woman Doll Thin; face: Cute Pouting Shy Girl
		{ 99997085945951, "Shirt" }, -- Lavender Coquette Off-Shoulder Top
		{ 11672256612, "Pants" }, -- blue ballet ruffle ribbon skirt
		{ 6849134538, "HairAccessory" }, -- blonde pigtails
		{ 71129384972010, "Hat" }, -- Cute Light Pink Coquette Bow
	} },
	{ Name = "Blue Y2K", Items = {
		{ 14362760972, "Shirt" }, -- light blue y2k graphic zip hoodie
		{ 5197702014, "Pants" }, -- light ripped jeans
		{ 6823411442, "HairAccessory" }, -- blonde fluffy boy hair
		{ 10943571579, "NeckAccessory" }, -- white headphones
	} },
	{ Name = "Igari Girl", Skin = Color3.fromRGB(245, 210, 180), Bundle = 128273029481897, Price = 175, Items = { -- body: Luna Cutie Doll 2d
		{ 75616138850894, "Shirt" }, -- Igari R$5
		{ 136837175916492, "Pants" }, -- igari R$5
		{ 116805164568378, "HairAccessory" }, -- Wispy Straight Long Hair (Brown) R$52
		{ 109543446057602, "Hat" }, -- Brown Leather Beret Hat (Gold) R$76
		{ 86580378204047, "FaceAccessory" }, -- ۶ৎ kawaii doll 3d eyes with lashes R$72
	} },
	{ Name = "Rich Headless", Bundle = 201, Price = 31000, Items = {
		{ 12142438478, "Shirt" }, -- suit R$5
		{ 91321960147976, "Pants" }, -- black pant R$5
		{ 96943282159690, "NeckAccessory" }, -- gold 67 chain necklace R$44
	} },
	{ Name = "Red Bow", Bundle = 225300687639576, Price = 175, Skin = Color3.fromRGB(240, 204, 172),
		Face = { Bundle = 240891176506857, Head = 77792514809793 }, Items = { -- body: Woman Icon Doll; face: Velvet Doll Makeup Cheeks
		{ 83502726229999, "Shirt" }, -- Cute Red Coquette Bow Blouse
		{ 15606382053, "Pants" }, -- y2k cute preppy red skirt
		{ 18346562972, "HairAccessory" }, -- long black hair
		{ 70967577255235, "Hat" }, -- Igari Red Plaid Headband Bow
	} },
	{ Name = "Denim Fit", Items = {
		{ 7673505279, "Shirt" }, -- denim jacket
		{ 12380638156, "Pants" }, -- dark grey jeans
		{ 12887272870, "HairAccessory" }, -- Super Messy Fluffy Boy Hair Brown
		{ 5315266872, "NeckAccessory" }, -- silver chain
		{ 8207724090, "FaceAccessory" }, -- black sunglasses
	} },
	{ Name = "Moe Girl", Skin = Color3.fromRGB(252, 224, 200), Bundle = 71662481333347, Price = 175, Items = { -- body: Woman Doll v2
		{ 84122492000878, "Shirt" }, -- moe vkei girl R$5
		{ 110992506541382, "Pants" }, -- moe R$5
		{ 113164572673413, "HairAccessory" }, -- ♡ long straight y2k goth emo hair black R$52
		{ 105268898990071, "Hat" }, -- grunge distressed cat cap R$76
	} },
	{ Name = "Shark Hoodie", Items = { -- (was Korblox King: its pack's own armor and wings didn't match, Brice 2026-10-14)
		{ 4928887068, "Shirt" }, -- black and white shark mouth hoodie
		{ 12598481285, "Pants" }, -- dark star jeans
		{ 16314636793, "HairAccessory" }, -- black messy hair
		{ 5270699726, "NeckAccessory" }, -- silver chain
		{ 12214970207, "FaceAccessory" }, -- face piercings
	} },
	{ Name = "Choco Doll", Bundle = 157779557703157, Price = 175, Skin = Color3.fromRGB(236, 196, 162),
		Face = { Bundle = 248730735947902, Head = 82678537255908 }, Items = { -- body: Woman Blocky Doll; face: Whimsy Mochi doll
		{ 79856508945814, "Shirt" }, -- brown lace babydoll ribbon coquette top
		{ 72883916701739, "Pants" }, -- brown ruffle lace bow skirt
		{ 76022636058247, "HairAccessory" }, -- brown pigtails with bows
		{ 74582153158320, "Hat" }, -- Brown Beret w Lace and Bows
	} },
	{ Name = "Varsity", Items = {
		{ 6768438209, "Shirt" }, -- white and black varsity
		{ 7189083561, "Pants" }, -- black pants
		{ 12593547548, "HairAccessory" }, -- Black to White Fluffy Messy Cool Boy Hair
		{ 16266640100, "NeckAccessory" }, -- black headphones
	} },
	{ Name = "Doll Baddie", Skin = Color3.fromRGB(232, 192, 158), Bundle = 238208798580824, Price = 175, Items = {
		{ 10632503818, "Shirt" }, -- Red Fang vampire lips haloween dracula diamond R$5
		{ 14876830197, "Pants" }, -- Mandraka baddie moe emo y2k R$7
		{ 97764448372214, "HairAccessory" }, -- Heavenly Swirly Wavy Curly Hair Black R$52
		{ 18925315079, "NeckAccessory" }, -- Gold Clover Pendant Necklace R$44
	} },
	{ Name = "Plaid Emo", Items = {
		{ 6672917832, "Shirt" }, -- blue plaid flannel
		{ 7191535915, "Pants" }, -- black jeans
		{ 10781702956, "HairAccessory" }, -- Black to White Fluffy Middle Swept Hair
		{ 5700137935, "FaceAccessory" }, -- black face mask
		{ 5164293213, "NeckAccessory" }, -- spiked chain
	} },
	{ Name = "Leopard Baddie", Bundle = 238208798580824, Price = 175, Skin = Color3.fromRGB(248, 216, 188),
		Face = { Bundle = 30621448371984, Head = 89240294630952 }, Items = { -- body: Woman Doll; face: Senzies cute ombre makeup
		{ 78686093721077, "Shirt" }, -- y2k leopard print gyaru
		{ 133014506442896, "Pants" }, -- hot pink gia leopard print tube set
		{ 5918940548, "HairAccessory" }, -- blonde half-up curls
		{ 137653755430123, "FaceAccessory" }, -- Raised Cute Heart Glasses (Beige)
	} },
	{ Name = "Fighter", Items = {
		{ 129483850477831, "Shirt" }, -- Boxing R$5
		{ 14285822913, "Pants" }, -- Kit bermuda black d'cria mandrake R$5
		{ 116773763268018, "HairAccessory" }, -- Black Messy Dragon Hunter Hair R$52
		{ 88233216369931, "NeckAccessory" }, -- Black Imperial Neck Fur 3.0 R$44
	} },
	{ Name = "Pink Sporty", Bundle = 48321281378187, Price = 175, Skin = Color3.fromRGB(243, 208, 178),
		Face = { Bundle = 13401868181425, Head = 86095318493446 }, Items = { -- body: Woman Doll Thin; face: Side Eye Woman Face v2
		{ 107705738604393, "Shirt" }, -- pink ribbed tank
		{ 100833434758078, "Pants" }, -- pink yoga set
		{ 7069883034, "HairAccessory" }, -- blonde high pigtails
		{ 14027730224, "Hat" }, -- kawaii baby pink pastel bow headband
	} },
	{ Name = "Strawberry", Bundle = 225300687639576, Price = 175, Skin = Color3.fromRGB(250, 218, 192),
		Face = { Bundle = 133764745333371, Head = 105276606958131 }, Items = { -- body: Woman Icon Doll; face: Chocolate Yum Girl Face
		{ 74397866309739, "Shirt" }, -- Light pink
		{ 15918427408, "Pants" }, -- Kawaii Pink Strawberry Overall Dress
		{ 10482969832, "HairAccessory" }, -- brown wavy hair
		{ 73573376093486, "Hat" }, -- Big Hair Bow Pastel Pink
	} },
}

return Outfits
