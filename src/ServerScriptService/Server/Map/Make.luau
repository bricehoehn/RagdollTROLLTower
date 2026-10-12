-- Part helpers for the map builder: anchored, studded plastic parts. Painted parts (tag "Paint") are
-- re-colored over time by the client (StarterPlayerScripts/MapClient); their hue offset is an attribute.
local CollectionService = game:GetService("CollectionService")

local MapConfig = require(script.Parent.MapConfig)

local Make = {}

local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local SKIP = { ClassName = true, Parent = true, Studs = true, Paint = true, Tags = true, Attributes = true }

function Make.paint(part: BasePart, hue: number, sat: number?, val: number?)
	local s = sat or MapConfig.Colors.Saturation
	local v = val or MapConfig.Colors.Value
	part:SetAttribute("PaintHue", hue)
	part:SetAttribute("PaintSat", s)
	part:SetAttribute("PaintVal", v)
	part.Color = Color3.fromHSV(hue % 1, s, v)
	CollectionService:AddTag(part, "Paint")
end

-- props: Size, CFrame and any BasePart property, plus
--   ClassName (default "Part"), Parent, Studs = false (smooth faces), Paint = {hue, sat?, val?},
--   Tags = {..}, Attributes = {..}
function Make.part(props): BasePart
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	if props.Shape then
		p.Shape = props.Shape -- before Size: changing Shape resizes the part
	end
	p.Size = props.Size
	p.CFrame = props.CFrame
	local surface = if props.Studs == false then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	for _, face in FACES do
		p[face] = surface
	end
	for key, value in props do
		if not SKIP[key] and key ~= "Shape" and key ~= "Size" and key ~= "CFrame" then
			p[key] = value
		end
	end
	if props.Paint then
		Make.paint(p, props.Paint[1], props.Paint[2], props.Paint[3])
	end
	if props.Tags then
		for _, tag in props.Tags do
			CollectionService:AddTag(p, tag)
		end
	end
	if props.Attributes then
		for name, value in props.Attributes do
			p:SetAttribute(name, value)
		end
	end
	p.Parent = props.Parent
	return p
end

-- A flat sign: big outlined text on the part's front face (the side its CFrame looks toward).
function Make.sign(parent: Instance, cf: CFrame, size: Vector2, text: string, opts: { [string]: any }?)
	local o = opts or {}
	local board = Make.part({
		Name = "Sign",
		Size = Vector3.new(size.X, size.Y, 0.5),
		CFrame = cf,
		Parent = parent,
		Studs = false,
		Material = Enum.Material.SmoothPlastic,
		Transparency = if o.Board == false then 1 else 0,
		CanCollide = false, -- flat on walls; never something to bump your head on
		CanQuery = o.Board ~= false,
		Paint = o.Paint,
		Color = o.Color,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- TextScaled stops at 100 px: pick the resolution so 100 px is ~80% of the sign's height
	gui.PixelsPerStud = 100 / (size.Y * 0.8)
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = o.TextColor or MapConfig.Colors.Text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = o.Stroke or 6
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = label
	return board
end

return Make
