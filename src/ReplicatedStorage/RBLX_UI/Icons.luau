--!strict
-- Original icon asset references, with configurable ui/fx/panel maps.
-- Substitute assets through Icons.configure({ ui = { settings = "rbxassetid://..." } }).
local Icons = {}

local function id(n: number): string return "rbxassetid://" .. tostring(n) end

Icons.ui = {
	axe = id(133801170173708), rod = id(114156651940009), can = id(85334118429804), bag = id(123191687596240),
	seed_oak = id(132160369164223), seed_maple = id(111827244530264), seed_birch = id(106653394012768),
	seed_cedar = id(111376261093433), seed_redwood = id(108264947684540),
	bank = id(110597563296829),
	check = id(78806740529597), clipboard = id(133317923568045), clock = id(114192458515949), coin = id(121546324007026),
	gift = id(116751191883500), globe = id(90334418038861), growth = id(74694414935608), hat = id(130400565049574),
	help = id(83910369946290), home = id(78828634932182), items = id(92430475672966), lock = id(132759451898954),
	pedestal = id(134266716289879), pin = id(98431105900855), search = id(102117625138381),
	seed = id(110309752726089), play = id(123174590836903), seedshop = id(109287493051231), settings = id(90321638010762), shop = id(94649203827345),
	showroom = id(137931636678886), sort = id(81755863598733), sparkle = id(140338333351031), star = id(118016856828320),
	target = id(133102288749828), trade = id(83143925947599), trophy = id(111391982065892), ufo = id(81177043678926),
	unlock = id(123340565081570), wardrobe = id(120289713054827), bolt = id(90226559451115),
} :: { [string]: string }

Icons.fx = { glow = id(73424962290848), rays = id(100253191499411) }

Icons.panel = {
	Shop = Icons.ui.seedshop, Sell = Icons.ui.bank, Items = Icons.ui.items, Pedestal = Icons.ui.pedestal,
	Wardrobe = Icons.ui.wardrobe, Settings = Icons.ui.settings, Water = Icons.ui.can, Fertilize = Icons.ui.bag,
	Showrooms = Icons.ui.showroom, Passes = Icons.ui.shop, Trade = Icons.ui.trade,
} :: { [string]: string? }

-- Construct an ImageLabel for a named icon; unknown names return nil.
function Icons.image(name: string, props: { [string]: any }?): ImageLabel?
	local image = Icons.ui[name]
	if not image then return nil end
	local l = Instance.new("ImageLabel")
	l.Name = "Icon"
	l.BackgroundTransparency = 1
	l.ScaleType = Enum.ScaleType.Fit
	l.Image = image
	for k, v in props or {} do (l :: any)[k] = v end
	return l
end

-- Override asset maps for subsequently created labels.
function Icons.configure(overrides: { [string]: any })
	for _, group in { "ui", "fx", "panel" } do
		local values = overrides[group]
		if type(values) == "table" then
			for name, value in values do
				assert(type(name) == "string" and type(value) == "string", "Icon overrides must be string asset references")
				local target: any = Icons
				target[group][name] = value
			end
		end
	end
end

return Icons

