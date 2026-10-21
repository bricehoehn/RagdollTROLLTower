--!strict
-- The game's studded UI look and feel (Brice, 2026-10-13: "make it studded, interactive, hovering over them has a click
-- sound, clicking them has a different prominent click sound ... when u press it it goes down like a button"; design:
-- the Figma file "TROLL Ragdoll Tower UI", docs/archive/HUD_PROMPT.md). Client only.
--   StudUI.button(props): a chunky tile (rounded face covered in Roblox's studs, a darker lip under it, dark
--     outline), an optional picture in its middle, centered text, a label under it and a tag; hover grows it with a soft
--     tick, a press sinks the face onto its lip with a loud click, letting go springs it back.
--   StudUI.window(layer, props): a popup (studded title bar, picture, title, red X, a body for contents) that pops up
--     from nothing and shrinks away; StudUI.windows(gui) makes the layer (dim backdrop: a click on it closes).
--   StudUI.plate(parent, color, aspect, rows): the same studded face for things that aren't buttons: no lip, no shadow
--     (Brice, 2026-10-14: pop-ups "just like our buttons ... aside from the shadow at the bottom since they arent
--     pressable"). StudUI.toast(text, opts): a pop-up on such a plate at the top middle of the screen (every notice,
--     tip and message), that pops in, stays opts.Duration, and shrinks away; returns a function that dismisses it.
-- Every part is sized by scale inside its holder, so callers only size the holder (outline widths follow the size).
local Lighting = game:GetService("Lighting")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local StudUI = {}

StudUI.FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
StudUI.DARK = Color3.fromRGB(25, 25, 25)
StudUI.WHITE = Color3.new(1, 1, 1)
StudUI.RED = Color3.fromRGB(255, 75, 75)

-- pictures (marketing/ui-icons/*.png), uploaded by Brice's account; Lock is Microsoft's Fluent 3D emoji (MIT license)
-- The classic noob doing each button's thing (Brice, 2026-10-15, picked "the noob ones" of four styles: Fluent emoji
-- swaps "all look the same"): made with Figma AI (marketing/ui-icons/concepts/D_noob.png), cut out and given the thin
-- dark outline and soft shadow every picture has (marketing/ui-icons/source/outline_emoji.py): marketing/ui-icons/*.png
StudUI.Icons = {
	StarterPack = "rbxassetid://132279094966532", -- (the noob popping out of a gift box)
	Shop = "rbxassetid://136108798631688", -- (the noob hugging a stuffed shopping bag)
	Daily = "rbxassetid://125353936391198", -- (the noob pointing at a prize wheel)
	Settings = "rbxassetid://122999958082282", -- (the noob with a big wrench and a gear)
	Animations = "rbxassetid://130897722062177", -- (the noob dancing: concepts/D_noob_dance.png; Brice: the Blender one's
	-- colors were off next to the others)
	Lock = "rbxassetid://134420485660399", -- (locked: pops around you after an Escape, Troll.local)
	-- (the HUD's Trolls and Cash rows and the Troll pop; Brice picked them 2026-10-20 from concepts/E_stats_noob.png and
	-- F_stats_3d.png: "use the noob sitting on money ... for the troll use the purple guy")
	Trolls = "rbxassetid://120923428001781", -- (a purple devil face with a sly smirk)
	Cash = "rbxassetid://128572342300608", -- (the noob sitting on a pile of cash, throwing bills)
	CashStack = "rbxassetid://98376691973978", -- (a banded stack of bills: the Troll pop when it pays, F_stats_3d.png #7)
}

-- Roblox's own UI sounds (the ones Brice's RBLX_UI kit uses): a soft tick on hover, a bright click on press
StudUI.Sounds = {
	-- (25% quieter: Brice, 2026-10-14, "make all sounds 25 percent quieter"; were 0.18 / 0.55 / 0.3 / 0.25)
	hover = { id = 15675032796, volume = 0.135, speed = 1.25 }, -- Roblox_UI_Small_Click
	click = { id = 15675059323, volume = 0.41, speed = 1 }, -- Roblox_UI_Bright_Click
	open = { id = 15675055424, volume = 0.225, speed = 1.08 }, -- Roblox_UI_Cute_Pop
	close = { id = 15675037413, volume = 0.19, speed = 1.2 }, -- Roblox_UI_Paper_Swipe
}

local HOVER_SCALE = 1.07
local PRESS_SCALE = 0.95
local LIP = 0.055 -- (the lip's drop under the face, of the tile's height; Brice, 2026-10-14: 0.12, then 0.085, looked too big)
StudUI.LIP = LIP
local SHADOW_DROP = 0.035 -- (the soft shadow's drop under the button, of the face's height)
-- the outline around a button, tag or window: thin, in a dark shade of its own color, not black (Brice, 2026-10-14:
-- "the lines around all the ui however are too strong"; it was 1/22 of the face, near-black)
local EDGE = 1 / 32
local function edgeColor(color: Color3): Color3
	return color:Lerp(Color3.new(0, 0, 0), 0.62)
end
-- corners, of the shorter side (Brice, 2026-10-14: "make the corners of the ui a little sharper": tiles were 0.22,
-- tags a full pill 0.5, windows 0.07)
local CORNER = 0.15
local TAG_CORNER = 0.3
local WINDOW_CORNER = 0.05
local ICON = 0.8 -- (a picture's size, of the tile's; Brice, 2026-10-14: flat ones this big hid the button; the 3D
-- emoji at 0.64 were too small to read: he picked 0.8)
local HOVER_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PRESS_INFO = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local OPEN_INFO = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local CLOSE_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In)
local FADE_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BACKDROP = 0.5 -- (the backdrop's transparency while a window is open)
local BLUR = 10

-- sounds -------------------------------------------------------------------------------------------------------------
local sounds: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}
StudUI.muted = false

function StudUI.play(kind: string)
	local def = StudUI.Sounds[kind]
	if StudUI.muted or not def then
		return
	end
	if kind == "hover" and os.clock() - (lastPlayed[kind] or 0) < 0.06 then
		return -- (sweeping across buttons ticks, it doesn't buzz)
	end
	lastPlayed[kind] = os.clock()
	local sound = sounds[kind]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "StudUI_" .. kind
		sound.SoundId = "rbxassetid://" .. def.id
		sound.Volume = def.volume
		sound.PlaybackSpeed = def.speed
		sound.Parent = SoundService
		sounds[kind] = sound
	end
	sound.TimePosition = 0
	sound:Play()
end

-- parts ----------------------------------------------------------------------------------------------------------------
local function round(frame: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = frame
end
StudUI.round = round

-- a dark outline whose width follows `ref`'s height on screen (ratio of it, at least 1 px). Around a rounded shape,
-- Roblox leaves a hairline between the fill's edge and the outline's inner edge on the curves, and the world showed
-- through it (Brice, 2026-10-14: "u can see thru it" at the corners): a backing in the outline's color, a pixel
-- bigger, sits right under the shape and fills that line.
local function outline(target: GuiObject, ref: GuiObject, ratio: number, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or StudUI.DARK
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	-- (a text's outline hugs its letters; a button with no text, like a window's body, gets a border)
	local text = target:IsA("TextLabel") or (target:IsA("TextButton") and target.Text ~= "")
	stroke.ApplyStrokeMode = if text then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	stroke.Parent = target
	local function fit()
		stroke.Thickness = math.max(1, math.floor(ref.AbsoluteSize.Y * ratio + 0.5))
	end
	ref:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local corner = target:FindFirstChildOfClass("UICorner")
	if not text and corner then
		local back = Instance.new("Frame")
		back.Name = target.Name .. "Backing"
		back.BorderSizePixel = 0
		back.BackgroundColor3 = stroke.Color
		back.ZIndex = target.ZIndex - 1
		corner:Clone().Parent = back
		local function follow()
			local a = target.AnchorPoint
			back.AnchorPoint = a
			back.Position = target.Position + UDim2.fromOffset(2 * a.X - 1, 2 * a.Y - 1)
			back.Size = target.Size + UDim2.fromOffset(2, 2)
			back.Rotation = target.Rotation
			back.Visible = target.Visible
		end
		for _, property in { "Position", "Size", "AnchorPoint", "Rotation", "Visible" } do
			target:GetPropertyChangedSignal(property):Connect(follow)
		end
		stroke:GetPropertyChangedSignal("Color"):Connect(function()
			back.BackgroundColor3 = stroke.Color
		end)
		follow()
		local function place()
			back.Parent = target.Parent
		end
		target:GetPropertyChangedSignal("Parent"):Connect(place) -- (outlined before it's parented)
		place()
	end
	return stroke
end
StudUI.outline = outline

-- white text with a dark outline (Fredoka One), scaled to fit its box. Over the world the outline is thick enough to fill
-- the holes in a / o / e (Brice, 2026-10-14: thinner, they were see-through); on a button, tag or title bar its own
-- color shows in them, so text there takes a cleaner, thinner one (ON_COLOR).
local TEXT_OUTLINE = 0.11 -- (of the box's height; Brice, 2026-10-14: too strong at 0.2, "too bold" at 0.16)
local ON_COLOR = 0.1

-- Roblox's text outline only draws a hairline inside the holes of 8 / o / e / a, so they showed the color behind
-- (Brice, 2026-10-14: "the inside of the 2 circles on the 8 doesnt have the black lining around it"): dark copies of the
-- text right behind it, nudged around a circle by half the outline's width, line the holes like the outside. They sit
-- in one frame beside the label (a child would draw over it: the guis sort siblings), matched to the label's box.
local LINING_COPIES = 8
local function lining(label: TextLabel, stroke: UIStroke)
	local box = Instance.new("Frame")
	box.Name = label.Name .. "Lining"
	box.BackgroundTransparency = 1
	local copies: { TextLabel } = {}
	for i = 1, LINING_COPIES do
		local copy = Instance.new("TextLabel")
		copy.Name = "Copy"
		copy.BackgroundTransparency = 1
		copy.AnchorPoint = Vector2.new(0.5, 0.5)
		copy.Size = UDim2.fromScale(1, 1)
		copy.Parent = box
		copies[i] = copy
	end
	local function place()
		box.AnchorPoint = label.AnchorPoint
		box.Position = label.Position
		box.Size = label.Size
		box.SizeConstraint = label.SizeConstraint
		box.Rotation = label.Rotation
		box.Visible = label.Visible
		box.ZIndex = label.ZIndex - 1
		box.Parent = label.Parent
	end
	local function look()
		local r = stroke.Thickness * 0.5
		for i, copy in copies do
			local a = (i - 1) / LINING_COPIES * 2 * math.pi
			copy.Position = UDim2.new(0.5, math.cos(a) * r, 0.5, math.sin(a) * r)
			copy.Text = label.Text
			copy.FontFace = label.FontFace
			copy.TextScaled = label.TextScaled
			copy.TextSize = label.TextSize
			copy.TextWrapped = label.TextWrapped
			copy.TextXAlignment = label.TextXAlignment
			copy.TextYAlignment = label.TextYAlignment
			copy.TextColor3 = stroke.Color
			copy.TextTransparency = label.TextTransparency
			copy.ZIndex = box.ZIndex
		end
	end
	for _, property in { "AnchorPoint", "Position", "Size", "SizeConstraint", "Rotation", "Visible", "ZIndex", "Parent" } do
		label:GetPropertyChangedSignal(property):Connect(place)
	end
	for _, property in { "Text", "FontFace", "TextScaled", "TextSize", "TextWrapped", "TextXAlignment", "TextYAlignment", "TextTransparency", "ZIndex" } do
		label:GetPropertyChangedSignal(property):Connect(look)
	end
	stroke:GetPropertyChangedSignal("Thickness"):Connect(look)
	stroke:GetPropertyChangedSignal("Color"):Connect(look)
	label.Destroying:Connect(function()
		box:Destroy()
	end)
	place()
	look()
end

function StudUI.text(parent: Instance, text: string, props: { [string]: any }?, outlineRatio: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.FontFace = StudUI.FONT
	label.TextScaled = true
	label.TextColor3 = StudUI.WHITE
	label.Text = text
	for key, value in props or {} do
		(label :: any)[key] = value
	end
	label.Parent = parent
	lining(label, outline(label, label, outlineRatio or TEXT_OUTLINE))
	return label
end

-- Roblox's own studs, 1 to 1 (Brice, 2026-10-14: "i want it to look 1-1 to roblox studs"): the Studs surface's tile
-- (2 x 2 studs, from the client's PlatformContent/pc/textures/studs.dds) made into a light / shadow overlay
-- (marketing/ui-icons/StudsOverlay.png: its flat grey is see-through, lighter = white, darker = black), so it shades any
-- color the way a studded part does. Tiled over `face`: `across` studs over its height, whole ones across.
StudUI.STUDS = "rbxassetid://124500078427869"
local function studs(face: GuiObject, across: number, aspect: number, corner: number, transparency: number?)
	local image = Instance.new("ImageLabel")
	image.Name = "Studs"
	image.BackgroundTransparency = 1
	image.Image = StudUI.STUDS
	image.ImageTransparency = transparency or 0
	image.ScaleType = Enum.ScaleType.Tile
	-- (whole studs both ways, never a half one at the right or bottom edge: Brice, 2026-10-14, they looked cut off;
	-- the image holds 2 x 2 studs, so a half image at the end is still a whole stud)
	local columns = math.max(1, math.floor(aspect * across + 0.5))
	image.TileSize = UDim2.fromScale(2 / columns, 2 / across)
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = face.ZIndex
	round(image, corner)
	image.Parent = face
end

-- Two-tone from one color (Brice, 2026-10-15: "the shine and two tone really nice adds depth", then on every button):
-- the top lighter, a little softer and turned a touch toward yellow; the bottom deeper, richer and turned away from it.
-- (Close to the HUD's hand-picked pairs; a tile given its own bottom color uses that instead.)
local WARM = 1 / 6 -- (yellow's hue)
function StudUI.twoTone(color: Color3): (Color3, Color3)
	local h, s, v = color:ToHSV()
	local d = (WARM - h + 0.5) % 1 - 0.5 -- (the shorter way round to yellow)
	local turn = math.sign(d) * math.min(0.03, math.abs(d))
	local top = Color3.fromHSV((h + turn) % 1, s * 0.8, math.min(1, v * 1.12 + 0.06))
	local bottom = Color3.fromHSV((h - turn) % 1, math.min(1, s * 1.15), v * 0.84)
	return top, bottom
end

-- A soft light over the top of a tile's face (Brice, 2026-10-15, picked "soft dome" of four gloss looks, "but a little
-- less strong whiteness"; a hard-edged white gloss was "poorly made"): a white sheet the face's shape, see-through but
-- for its top, fading out by the middle, so its edge is the face's own outline. Over the studs, under the picture.
-- Every tile and plate has it (Brice, 2026-10-15: the HUD's look on every button in the UI).
local function dome(face: Frame)
	local sheet = Instance.new("Frame")
	sheet.Name = "Dome"
	sheet.BackgroundColor3 = Color3.new(1, 1, 1)
	sheet.BorderSizePixel = 0
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.ZIndex = face.ZIndex
	round(sheet, CORNER)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.74),
		NumberSequenceKeypoint.new(0.3, 0.93),
		NumberSequenceKeypoint.new(0.55, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = sheet
	sheet.Parent = face:FindFirstChild("Studs") or face -- (a child of the studs: drawn over them)
end

-- A tile filling `parent`: the face on top (`1 / (1 + LIP)` of the height) and, under it, the base (the lip's color) that
-- shows as the lip below the face. One outline goes around the base, the whole button (Brice, 2026-10-14: an outline
-- on the face and another on the lip left messy notches at the bottom corners). The face shines a little toward its
-- top; a soft shadow sits under it all. Returns the base, the face and press(down): the face sinks onto the lip.
-- Two-tone: the face fades from `color` at the top to `bottom` (if not given: StudUI.twoTone(color)); the lip and the
-- outline take the bottom's shade. A soft dome of light over its top (dome).
local function tile(parent: GuiObject, color: Color3, aspect: number, across: number, bottom: Color3?): (Frame, Frame, (boolean) -> ())
	local h = 1 / (1 + LIP)
	-- (a corner's scale is of the shorter side: on a wide tile the base is taller than the face, so scale it down to
	-- give both the same corner)
	local baseCorner = if aspect >= 1 + LIP then CORNER * h else CORNER
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Position = UDim2.fromScale(0, SHADOW_DROP * h)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.82
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 0
	round(shadow, baseCorner)
	shadow.Parent = parent
	local base = Instance.new("Frame")
	base.Name = "Lip"
	base.Size = UDim2.fromScale(1, 1)
	local top, under = color, bottom
	if not under then
		top, under = StudUI.twoTone(color)
	end
	base.BackgroundColor3 = under:Lerp(Color3.new(0, 0, 0), 0.35)
	base.BorderSizePixel = 0
	base.ZIndex = 1
	round(base, baseCorner)
	base.Parent = parent
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, h)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	round(face, CORNER)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, top:Lerp(under, 0.5)),
		ColorSequenceKeypoint.new(1, under),
	})
	shine.Parent = face
	face.Parent = parent
	outline(base, face, EDGE, edgeColor(under))
	studs(face, across, aspect, CORNER)
	dome(face)
	local function press(down: boolean)
		local y = if down then 1 - h else 0
		face.Position = UDim2.fromScale(0, y)
		base.Position = UDim2.fromScale(0, y)
		base.Size = UDim2.fromScale(1, 1 - y)
		shadow.Position = UDim2.fromScale(0, y + SHADOW_DROP * h)
		shadow.Size = UDim2.fromScale(1, 1 - y)
	end
	return base, face, press
end
StudUI.tile = tile

-- A white glint that sweeps across a tile's face every few seconds (Brice, 2026-10-15: "the shine ... really nice adds
-- depth"): a white sheet the face's shape, see-through but for a slanted band (a UIGradient) that slides across it, so
-- it never shows outside the rounded corners. Over the studs, under the picture. First sweep after `delay` seconds.
local GLINT_EVERY = 4.8
local GLINT_INFO = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local function glint(face: Frame, delay: number)
	local sheet = Instance.new("Frame")
	sheet.Name = "Glint"
	sheet.BackgroundColor3 = Color3.new(1, 1, 1)
	sheet.BorderSizePixel = 0
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.ZIndex = face.ZIndex
	round(sheet, CORNER)
	local band = Instance.new("UIGradient")
	band.Rotation = 20
	band.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.29, 1), -- (a soft band ~0.4 of the face wide, like the look Brice picked)
		NumberSequenceKeypoint.new(0.5, 0.3),
		NumberSequenceKeypoint.new(0.71, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	band.Offset = Vector2.new(-1, 0)
	band.Parent = sheet
	sheet.Parent = face:FindFirstChild("Studs") or face -- (a child of the studs: drawn over them)
	local sweep = TweenService:Create(band, GLINT_INFO, { Offset = Vector2.new(1, 0) })
	task.delay(delay, function()
		while sheet.Parent do
			band.Offset = Vector2.new(-1, 0)
			sweep:Play()
			task.wait(GLINT_EVERY)
		end
	end)
end

-- buttons --------------------------------------------------------------------------------------------------------------
local noSelectionBox = Instance.new("Frame")
noSelectionBox.Name = "StudUI_NoSelectionBox"
noSelectionBox.BackgroundTransparency = 1

local function touchInput(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

export type ButtonProps = {
	Name: string,
	Color: Color3,
	Icon: string?, -- a picture in the middle of the tile (small enough that the studs show around it: Brice)
	Center: string?, -- text on the tile ("ADMIN", "X")
	Label: string?, -- white text under the tile
	LabelHeight: number?, -- (of the tile's width; default 0.27)
	Tag: string?, -- a small green tag over the top right corner ("x3 VALUE")
	Studs: number?, -- studs across the tile (default 3; Brice, 2026-10-14: 4 on the big HUD buttons)
	Bottom: Color3?, -- two-tone: the face fades from Color at the top to this (else StudUI.twoTone(Color) picks both)
	Shine: number?, -- a white glint crosses the face every few seconds, the first after this many seconds
	OnClick: () -> (),
}
export type Button = { Holder: TextButton, Body: Frame, Face: Frame, Tag: Frame? }

-- the feel shared by every button: mouse hover / gamepad selection grows it with a soft tick (selection also whitens
-- its outline), a press sinks the face onto the lip with a bright click, letting go springs it back
-- (attribute Disabled = true on the holder: no grow, no sound, no click, e.g. while it cools down)
local function feel(holder: GuiButton, scale: UIScale, press: (boolean) -> (), edge: UIStroke, onClick: () -> ())
	local hovered, selected, pressed = false, false, false
	local downAt = -math.huge
	local normal = edge.Color
	local function off(): boolean
		return holder:GetAttribute("Disabled") == true
	end
	local function show(info: TweenInfo)
		local live = not off()
		local target = if pressed and live then PRESS_SCALE elseif (hovered or selected) and live then HOVER_SCALE else 1
		TweenService:Create(scale, info, { Scale = target }):Play()
		press(pressed and live)
		edge.Color = if selected and live then StudUI.WHITE else normal
	end
	holder:GetAttributeChangedSignal("Disabled"):Connect(function()
		pressed = false
		show(RELEASE_INFO)
	end)
	holder.MouseEnter:Connect(function()
		if hovered or touchInput() or off() then
			return -- (already over it: one tick; a finger has no hover)
		end
		hovered = true
		show(HOVER_INFO)
		StudUI.play("hover")
	end)
	holder.MouseLeave:Connect(function()
		hovered, pressed = false, false
		show(RELEASE_INFO)
	end)
	holder.SelectionGained:Connect(function()
		selected = true
		show(HOVER_INFO)
		if not off() then
			StudUI.play("hover")
		end
	end)
	holder.SelectionLost:Connect(function()
		selected, pressed = false, false
		show(RELEASE_INFO)
	end)
	holder.MouseButton1Down:Connect(function()
		if off() then
			return
		end
		pressed = true
		downAt = os.clock()
		show(PRESS_INFO)
		StudUI.play("click")
	end)
	holder.MouseButton1Up:Connect(function()
		pressed = false
		show(RELEASE_INFO)
	end)
	holder.Activated:Connect(function()
		if off() then
			return
		end
		if os.clock() - downAt > 1 then
			-- (a gamepad press: no down / up came with it, so press and spring back here)
			StudUI.play("click")
			pressed = true
			show(PRESS_INFO)
			task.delay(0.08, function()
				pressed = false
				show(RELEASE_INFO)
			end)
		end
		if touchInput() then
			hovered = false
			pressed = false
			show(RELEASE_INFO)
		end
		onClick()
	end)
end

-- The holder is the hit box: a square tile (its width) + the lip + the label under it. Size only the holder: use
-- StudUI.buttonHeight(width, props) for its height.
function StudUI.buttonHeight(width: number, props: ButtonProps): number
	return width * (1 + LIP) + (if props.Label then width * (props.LabelHeight or 0.27) else 0)
end

function StudUI.button(props: ButtonProps): Button
	local labelH = if props.Label then (props.LabelHeight or 0.27) else 0
	local tileFrac = (1 + LIP) / (1 + LIP + labelH) -- (the tile's share of the holder's height)
	local holder = Instance.new("TextButton")
	holder.Name = props.Name
	holder.BackgroundTransparency = 1
	holder.Text = ""
	holder.AutoButtonColor = false
	holder.Selectable = true
	holder.SelectionImageObject = noSelectionBox
	-- the tile area (grows and shrinks around its middle)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, tileFrac / 2)
	body.Size = UDim2.fromScale(1, tileFrac)
	body.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = body
	local base, face, press = tile(body, props.Color, 1, props.Studs or 3, props.Bottom)
	local edge = base:FindFirstChildOfClass("UIStroke") :: UIStroke
	if props.Shine then
		glint(face, props.Shine)
	end
	if props.Icon then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.Image = props.Icon
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(ICON, ICON)
		image.ZIndex = 3
		image.Parent = face
	end
	if props.Center then
		StudUI.text(face, props.Center, {
			Name = "Center",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.86, if #props.Center <= 2 then 0.6 else 0.34),
			ZIndex = 3,
		}, ON_COLOR)
	end
	if props.Label then
		StudUI.text(body, props.Label, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 0),
			Size = UDim2.fromScale(1.75, labelH / (1 + LIP) * 0.95),
			TextYAlignment = Enum.TextYAlignment.Top, -- (right under the tile, whatever the box's height: rows line up)
			ZIndex = 3,
		})
	end
	local tagFrame: Frame? = nil
	if props.Tag then
		local tag = Instance.new("Frame")
		tag.Name = "Tag"
		tag.BackgroundColor3 = Color3.fromRGB(47, 203, 78)
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = UDim2.fromScale(0.92, -0.17 / (1 + LIP))
		tag.Size = UDim2.fromScale(0.98, 0.21 / (1 + LIP))
		tag.Rotation = -8
		tag.ZIndex = 4
		round(tag, TAG_CORNER)
		outline(tag, tag, 0.11, edgeColor(tag.BackgroundColor3))
		tag.Parent = body
		StudUI.text(tag, props.Tag, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.84, 0.74),
			ZIndex = 5,
		}, ON_COLOR)
		tagFrame = tag
	end

	feel(holder, scale, press, edge, props.OnClick)
	return { Holder = holder, Body = body, Face = face, Tag = tagFrame }
end

-- A red dot with a count over a button's top right corner (Brice, 2026-10-15: on Daily while a reward waits, "is a W"):
-- it stays still (Brice, 2026-10-15: its pulse "zooming in and out slightly ... looks ugly"). Returns set(count): shown
-- while count > 0 ("9+" past 9).
local DOT_COLOR = Color3.fromRGB(236, 56, 56)
function StudUI.dot(button: Button): (number) -> ()
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.BackgroundColor3 = DOT_COLOR
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.93, 0.07 / (1 + LIP))
	dot.Size = UDim2.fromScale(0.34, 0.34 / (1 + LIP))
	dot.ZIndex = 6
	dot.Visible = false
	round(dot, 0.5)
	outline(dot, dot, 0.09, edgeColor(DOT_COLOR))
	dot.Parent = button.Body
	local label = StudUI.text(dot, "", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.62),
		ZIndex = 7,
	}, ON_COLOR)
	return function(count: number)
		dot.Visible = count > 0
		local text = if count > 9 then "9+" else tostring(count)
		label.Text = text
		-- (Fredoka One's 1 draws a little right of its box's middle: Brice, 2026-10-15, "the 1 isnt centered"; 0.44 put it
		-- 2 px left; 0.48 measured dead center in the HUD's dot)
		label.Position = UDim2.fromScale(if text == "1" then 0.48 else 0.5, 0.5)
	end
end

-- A wide button (the playtime walls' R$ and WATCH AD: Brice, 2026-10-14, "the robux buttons to match"): the same tile,
-- two rows of studs, text in the middle (an icon just left of it). `aspect` = the holder's width / height. Size and
-- place the returned holder; it feels like every other button.
-- a dark cover over a button's or bar's whole tile (a cooldown, say): its shape, and it grows and sinks with it
function StudUI.cover(holder: GuiButton): Frame
	local body = holder:FindFirstChild("Body") :: Frame
	local lip = body:FindFirstChild("Lip") :: Frame
	local frame = Instance.new("Frame")
	frame.Name = "Cover"
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 8
	frame.Visible = false
	local corner = lip:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = frame
	end
	frame.Parent = body
	return frame
end

export type BarProps = { Name: string, Color: Color3, Text: string, Icon: string?, Aspect: number, OnClick: () -> () }
function StudUI.bar(props: BarProps): TextButton
	local holder = Instance.new("TextButton")
	holder.Name = props.Name
	holder.BackgroundTransparency = 1
	holder.Text = ""
	holder.AutoButtonColor = false
	holder.Selectable = true
	holder.SelectionImageObject = noSelectionBox
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = body
	local base, face, press = tile(body, props.Color, props.Aspect * (1 + LIP), 3) -- (3 rows; 2 until Brice, 2026-10-14:
	-- "make all ui have a lil more studs")
	local studs = face:FindFirstChild("Studs")
	if studs and studs:IsA("ImageLabel") then
		studs.ImageTransparency = 0.35 -- (softer behind the text: it stays easy to read)
	end
	local label = StudUI.text(face, props.Text, {
		AnchorPoint = Vector2.new(if props.Icon then 0 else 0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.84, 0.66),
		TextXAlignment = if props.Icon then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, ON_COLOR)
	label.Name = "Label"
	if props.Icon then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.Image = props.Icon
		image.SizeConstraint = Enum.SizeConstraint.RelativeYY
		image.Size = UDim2.fromScale(0.62, 0.62)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.ZIndex = 3
		image.Parent = face
		-- the icon and the text centered together as one group
		local function center()
			local width = face.AbsoluteSize.X
			if width <= 0 then
				return
			end
			local gap = face.AbsoluteSize.Y * 0.1
			local left = (width - (image.AbsoluteSize.X + gap + label.TextBounds.X)) / 2
			image.Position = UDim2.new(0, left, 0.5, 0)
			label.Position = UDim2.new(0, left + image.AbsoluteSize.X + gap, 0.5, 0)
		end
		face:GetPropertyChangedSignal("AbsoluteSize"):Connect(center)
		label:GetPropertyChangedSignal("TextBounds"):Connect(center)
		center()
	end
	feel(holder, scale, press, base:FindFirstChildOfClass("UIStroke") :: UIStroke, props.OnClick)
	return holder
end

-- plates and pop-ups ------------------------------------------------------------------------------------------------
-- a studded plate filling `parent`: a button's face (its shine, studs and thin outline) with no lip and no shadow
function StudUI.plate(parent: GuiObject, color: Color3, aspect: number, rows: number): Frame
	local face = Instance.new("Frame")
	face.Name = "Plate"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	round(face, CORNER)
	local top, under = StudUI.twoTone(color) -- (two-tone and a dome, like every tile)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, top:Lerp(under, 0.5)),
		ColorSequenceKeypoint.new(1, under),
	})
	shine.Parent = face
	face.Parent = parent
	outline(face, face, EDGE, edgeColor(under))
	studs(face, rows, aspect, CORNER, 0.35) -- (softer behind the text, like a bar's)
	dome(face)
	return face
end

StudUI.TOAST_BLUE = Color3.fromRGB(58, 160, 255) -- (the Daily button's blue: news, tips)
StudUI.TOAST_GREEN = Color3.fromRGB(53, 199, 89) -- (the Shop's green: you got something)
StudUI.TOAST_RED = Color3.fromRGB(235, 72, 72) -- (not now / not allowed)
local TOAST_LINE = 30 -- px per line of text before the screen's scale
local TOAST_MAX = 3 -- on screen at once (the oldest goes first)
local toastList: Frame? = nil
local toastTop = 10 -- px under Roblox's top bar (StudUI.toastTop moves it, e.g. under a HUD piece at the top)
local toastOrder = 0

-- the pop-ups' own layer: top middle, below Roblox's top bar, between the chat and the player list on PC; sized with
-- the screen like the HUD
local function toastLayer(): Frame
	if toastList and toastList.Parent and toastList.Parent.Parent then
		return toastList
	end
	local player = game:GetService("Players").LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "StudToasts"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.IgnoreGuiInset = false
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.new(0.5, 0, 0, toastTop)
	list.Size = UDim2.fromOffset(1000, 400)
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list
	local scale = Instance.new("UIScale")
	scale.Parent = list
	local function fit()
		local size = gui.AbsoluteSize
		if size.X < 1 then
			return
		end
		local phone = math.min(size.X, size.Y) < 600
		local s = math.clamp(math.min(size.X / 1100, size.Y / 640), 0.55, 1.3)
		scale.Scale = if phone then s * 0.62 else s * 1.0 -- (PC 0.8 until Brice, 2026-10-19: a quarter bigger)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	gui.Parent = player:WaitForChild("PlayerGui")
	fit()
	toastList = list
	return list
end

-- where the pop-ups start, in px under Roblox's top bar (10 unless something sits at the top middle)
function StudUI.toastTop(px: number)
	toastTop = px
	if toastList then
		toastList.Position = UDim2.new(0.5, 0, 0, px)
	end
end

function StudUI.toast(text: string, opts: { Color: Color3?, Duration: number? }?): () -> ()
	local o = opts or {}
	local list = toastLayer()
	local lines = select(2, string.gsub(text, "\n", "\n")) + 1
	local longest = 0
	for line in string.gmatch(text, "[^\n]+") do
		longest = math.max(longest, utf8.len(line) or #line)
	end
	local h = TOAST_LINE * lines + 24
	local w = math.clamp(longest * TOAST_LINE * 0.56 + 48, h * 2, 940)
	local holder = Instance.new("Frame")
	holder.Name = "Toast"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(w, h)
	toastOrder += 1
	holder.LayoutOrder = toastOrder
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = holder
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = body
	local plate = StudUI.plate(body, o.Color or StudUI.TOAST_BLUE, w / h, if lines > 1 then 4 else 3)
	StudUI.text(plate, text, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 1, -16),
		ZIndex = 3,
	}, ON_COLOR / lines)
	holder.Parent = list
	TweenService:Create(pop, OPEN_INFO, { Scale = 1 }):Play()
	-- too many: the oldest goes
	local shown = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") and child.Name == "Toast" then
			table.insert(shown, child)
		end
	end
	table.sort(shown, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #shown - TOAST_MAX do
		shown[i]:Destroy()
	end
	local gone = false
	local function dismiss()
		if gone then
			return
		end
		gone = true
		if holder.Parent then
			TweenService:Create(pop, CLOSE_INFO, { Scale = 0 }):Play()
			task.delay(CLOSE_INFO.Time, function()
				holder:Destroy()
			end)
		end
	end
	task.delay(o.Duration or 3, dismiss)
	return dismiss
end

-- windows --------------------------------------------------------------------------------------------------------------
export type Layer = { Frame: Frame, Backdrop: Frame, FreeMouse: TextButton, current: any? }
export type WindowProps = { Name: string, Title: string, Color: Color3, Icon: string?, Center: string? }
export type Window = {
	Root: Frame,
	Content: Frame,
	Close: TextButton,
	open: (self: Window) -> (),
	close: (self: Window, instant: boolean?) -> (),
	isOpen: (self: Window) -> boolean,
	setSize: (self: Window, width: number) -> (),
}

local blur: BlurEffect? = nil
local function setBlur(size: number)
	if not blur or not blur.Parent then
		local effect = Instance.new("BlurEffect")
		effect.Name = "StudUI_Blur"
		effect.Size = 0
		effect.Parent = Lighting
		blur = effect
	end
	TweenService:Create(blur :: BlurEffect, FADE_INFO, { Size = size }):Play()
end

-- the layer windows open in: fills the screen, a dim backdrop behind the open window (a click on it closes it)
function StudUI.windows(gui: ScreenGui): Layer
	local frame = Instance.new("Frame")
	frame.Name = "Windows"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 10
	frame.Visible = false
	frame.Parent = gui
	-- (only a dim: not a button, so a right-click drag on it still turns the camera; Brice, 2026-10-14: "when u have
	-- something up u should be able to still right click so u can turn")
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Parent = frame
	-- (Modal only works on a button: this one frees the mouse in first person / shift lock while a window is open)
	local freeMouse = Instance.new("TextButton")
	freeMouse.Name = "FreeMouse"
	freeMouse.Text = ""
	freeMouse.BackgroundTransparency = 1
	freeMouse.Selectable = false
	freeMouse.Size = UDim2.fromOffset(0, 0)
	freeMouse.Parent = frame
	local layer: Layer = { Frame = frame, Backdrop = backdrop, FreeMouse = freeMouse, current = nil }
	-- a click or tap on nothing (no button, no window under it) closes the window; a drag doesn't (it turns the
	-- camera: a phone's swipe starts as a touch too)
	local pressed: { [InputObject]: { at: Vector3, time: number } } = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		local kind = input.UserInputType
		local tap = kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
		if tap and not processed and layer.current then
			pressed[input] = { at = input.Position, time = os.clock() }
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local press = pressed[input]
		if not press then
			return
		end
		pressed[input] = nil
		if layer.current and (input.Position - press.at).Magnitude < 12 and os.clock() - press.time < 0.6 then
			layer.current:close()
		end
	end)
	return layer
end

local WINDOW_W, WINDOW_H, BAR_H = 760, 500, 80 -- (design size; the window keeps this shape)
local BAR_INSET = 8 -- (the title bar sits this far inside the window's edge)
local CLOSE = 38 -- (the red X's size)

function StudUI.window(layer: Layer, props: WindowProps, opener: GuiObject?): Window
	local root = Instance.new("Frame")
	root.Name = "Window_" .. props.Name
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.52)
	root.Size = UDim2.fromOffset(WINDOW_W, WINDOW_H)
	root.Visible = false
	root.ZIndex = 2
	root.Parent = layer.Frame
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = root
	-- body: a soft tint of the color with faint studs (a button, so clicks on it don't reach the backdrop behind it:
	-- an Active frame let them through)
	-- (the whole window, the title bar inside it: one outline all the way round; Brice, 2026-10-14: where a full-width
	-- title bar's round bottom corners met the body's sides, the lines didn't line up)
	local body = Instance.new("TextButton")
	body.Name = "Body"
	body.Text = ""
	body.AutoButtonColor = false
	body.Selectable = false
	body.Size = UDim2.fromScale(1, 1)
	body.BackgroundColor3 = props.Color:Lerp(StudUI.WHITE, 0.86)
	body.ClipsDescendants = true
	round(body, WINDOW_CORNER)
	outline(body, root, 4 / WINDOW_H, edgeColor(props.Color))
	body.Parent = root
	studs(body, 15, WINDOW_W / WINDOW_H, WINDOW_CORNER, 0.88) -- (15 down: 10 until Brice wanted more studs)
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0.04, 95 / WINDOW_H) -- (a 1.85-wide box: Shop / Starter Pack / Admin rely on it)
	content.Size = UDim2.fromScale(0.92, 378 / WINDOW_H)
	content.ZIndex = 2
	content.Parent = body
	-- title bar: a long studded tile with the picture poking out on the left and the title beside it
	local bar = Instance.new("TextButton")
	bar.Name = "TitleBar"
	bar.Text = ""
	bar.AutoButtonColor = false
	bar.Selectable = false
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.fromScale(BAR_INSET / WINDOW_W, BAR_INSET / WINDOW_H)
	bar.Size = UDim2.fromScale(1 - 2 * BAR_INSET / WINDOW_W, BAR_H / WINDOW_H)
	bar.ZIndex = 3
	bar.Parent = root
	tile(bar, props.Color, (WINDOW_W - 2 * BAR_INSET) / (BAR_H / (1 + LIP)), 3) -- (3 rows: Brice, 2026-10-14)
	local titleX = 30 / WINDOW_W
	if props.Icon then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.Image = props.Icon
		image.Position = UDim2.fromScale(14 / WINDOW_W, -24 / WINDOW_H)
		image.Size = UDim2.fromScale(104 / WINDOW_W, 104 / WINDOW_H)
		image.ZIndex = 5
		image.Parent = root
		titleX = 128 / WINDOW_W
	end
	StudUI.text(root, props.Title, {
		Name = "Title",
		Position = UDim2.fromScale(titleX, 18 / WINDOW_H),
		Size = UDim2.fromScale(0.6, 52 / WINDOW_H),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	}, ON_COLOR)
	local window: Window
	-- the red X: small, at the title bar's right end (Brice, 2026-10-14: "about 1/2 the size", it was 66 on the corner)
	local closeButton = StudUI.button({
		Name = "Close",
		Color = StudUI.RED,
		Center = "X",
		Studs = 2, -- (about the size of the other buttons' studs)
		OnClick = function()
			window:close()
		end,
	})
	closeButton.Holder.AnchorPoint = Vector2.new(0.5, 0.5)
	closeButton.Holder.Position = UDim2.fromScale(1 - (BAR_INSET + 30) / WINDOW_W, (BAR_INSET + 38) / WINDOW_H)
	closeButton.Holder.Size = UDim2.fromScale(CLOSE / WINDOW_W, CLOSE * (1 + LIP) / WINDOW_H)
	closeButton.Holder.ZIndex = 6
	closeButton.Holder.Parent = root
	StudUI.text(content, "COMING SOON!", { -- (capitals: an i's dot made a lump in the thick outline: Brice)
		Name = "ComingSoon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.6, 0.16),
		ZIndex = 3,
	}, ON_COLOR)

	local isOpen = false
	local closing: thread? = nil
	local actionName = "StudUI_Close_" .. props.Name
	window = {
		Root = root,
		Content = content,
		Close = closeButton.Holder,
	} :: any
	function window.isOpen(_self: Window): boolean
		return isOpen
	end
	function window.setSize(_self: Window, width: number)
		root.Size = UDim2.fromOffset(width, width * WINDOW_H / WINDOW_W)
	end
	function window.open(self: Window)
		if isOpen then
			return
		end
		if layer.current and layer.current ~= self then
			layer.current:close(true) -- (one window at a time: swap)
		end
		if closing then
			task.cancel(closing)
			closing = nil
		end
		isOpen = true
		layer.current = self
		layer.Frame.Visible = true
		layer.FreeMouse.Modal = true -- (frees the mouse in first person / shift lock)
		root.Visible = true
		pop.Scale = 0.2
		TweenService:Create(pop, OPEN_INFO, { Scale = 1 }):Play()
		TweenService:Create(layer.Backdrop, FADE_INFO, { BackgroundTransparency = BACKDROP }):Play()
		setBlur(BLUR)
		StudUI.play("open")
		if GuiService.SelectedObject then
			GuiService.SelectedObject = closeButton.Holder -- (a gamepad user lands on the X)
		end
		ContextActionService:BindActionAtPriority(actionName, function(_, state)
			if state == Enum.UserInputState.Begin then
				self:close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	function window.close(self: Window, instant: boolean?)
		if not isOpen then
			return
		end
		isOpen = false
		ContextActionService:UnbindAction(actionName)
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(root) then
			GuiService.SelectedObject = if opener and opener.Visible then opener else nil
		end
		if layer.current == self then
			layer.current = nil
		end
		local swapping = layer.current ~= nil or instant
		if not swapping then
			layer.FreeMouse.Modal = false
			TweenService:Create(layer.Backdrop, FADE_INFO, { BackgroundTransparency = 1 }):Play()
			setBlur(0)
		end
		if instant then
			pop.Scale = 0
			root.Visible = false
			if not layer.current then
				layer.Frame.Visible = false
			end
			return
		end
		StudUI.play("close")
		TweenService:Create(pop, CLOSE_INFO, { Scale = 0 }):Play()
		closing = task.delay(CLOSE_INFO.Time, function()
			closing = nil
			root.Visible = false
			if not layer.current then
				layer.Frame.Visible = false
			end
		end)
	end
	return window
end

return StudUI
