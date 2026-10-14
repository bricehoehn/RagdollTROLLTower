-- Moving floor arrows (looks only, made on each client): along every part tagged ChevronPath, white chevrons glide
-- toward the part's front (its LookVector), fading in at the back end and out at the front, like the reference's.
-- Path part: its top is where the arrows lie, Size.Z is the path's length. Attributes: Speed (studs a second,
-- default 5; read every frame: below 0 the arrows run and point backward, like a reversed conveyor belt), Spacing
-- (studs between arrows, default 6). The lobby's (paths inside Workspace.Base) only while LOBBY_ARROWS is true (Brice,
-- 2026-10-14: "remove the arrows but keep it in code to use later maybe"); the coil course belt's always show.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local LOBBY_ARROWS = false

local IMAGE = "rbxassetid://705372919" -- a white chevron (Creator Store decal 705372923)
local ARROW = Vector3.new(6, 0.05, 3.5) -- width, thickness, length
local SHOWN = 0.25 -- transparency at full strength
local FADE = 0.3 -- part of the path spent fading in, and fading out

type Path = { holders: { BasePart }, decals: { Decal }, offset: number, spacing: number }
local paths: { [BasePart]: Path } = {}

local function add(part: Instance)
	if not part:IsA("BasePart") or paths[part] then
		return
	end
	local base = workspace:FindFirstChild("Base")
	if not LOBBY_ARROWS and base and part:IsDescendantOf(base) then
		return -- (the lobby's arrows are off)
	end
	local spacing = part:GetAttribute("Spacing") or 6
	local entry: Path = { holders = {}, decals = {}, offset = 0, spacing = spacing }
	for i = 1, math.ceil(part.Size.Z / spacing) do
		local holder = Instance.new("Part")
		holder.Name = "Chevron"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.CastShadow = false
		holder.Transparency = 1
		holder.Size = ARROW
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Top
		decal.Texture = IMAGE
		decal.Transparency = 1
		decal.Parent = holder
		holder.Parent = part
		entry.holders[i] = holder
		entry.decals[i] = decal
	end
	paths[part] = entry
end

local function remove(part: Instance)
	local entry = paths[part :: BasePart]
	if entry then
		for _, holder in entry.holders do
			holder:Destroy()
		end
		paths[part :: BasePart] = nil
	end
end

CollectionService:GetInstanceAddedSignal("ChevronPath"):Connect(add)
CollectionService:GetInstanceRemovedSignal("ChevronPath"):Connect(remove)
for _, part in CollectionService:GetTagged("ChevronPath") do
	add(part)
end

RunService.RenderStepped:Connect(function(dt)
	for part, entry in paths do
		local speed = part:GetAttribute("Speed")
		speed = if typeof(speed) == "number" then speed else 5
		entry.offset += dt * speed
		local facing = if speed < 0 then CFrame.identity else CFrame.Angles(0, math.pi, 0)
		local length = part.Size.Z
		local cycle = #entry.holders * entry.spacing
		local back = part.CFrame * CFrame.new(0, part.Size.Y / 2 + 0.03, length / 2) -- the back end, on the top
		for i, holder in entry.holders do
			local s = (entry.offset + (i - 1) * entry.spacing) % cycle -- distance from the back end
			local strength = 0
			if s <= length then
				strength = math.clamp(math.min(s, length - s) / (length * FADE), 0, 1)
			end
			-- the image points toward its bottom edge: turn the arrow around so it points along the path
			holder.CFrame = back * CFrame.new(0, 0, -s) * facing
			entry.decals[i].Transparency = 1 - (1 - SHOWN) * strength
		end
	end
end)
