-- The playtime hall on your screen (Workspace.Base.PlaytimeRoom.Walls.Wall1-4: a Glass + a Blocker tagged
-- PlaytimeWall with Step 1-4): each wall opens GameConfig.Playtime.Unlocks[Step] seconds after you joined (player
-- attribute JoinedAt, server time: Server/Playtime.server.luau). The next wall to open counts down on its glass
-- ("Time Left 4:59", on the side you come from; the ones behind it stay plain glass: their text showed through and
-- overlapped); an open wall's glass and blocker go away for you only (others still see theirs).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local P = GameConfig.Playtime
local player = Players.LocalPlayer
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function text(parent: Instance, name: string, y: number, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = color
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(25, 25, 25)
	stroke.Thickness = 5
	stroke.Parent = label
	return label
end

-- the countdown on a wall's glass (made on your screen only)
local function countdown(glass: BasePart): SurfaceGui
	local gui = glass:FindFirstChild("PlaytimeCountdown") :: SurfaceGui?
	if gui then
		return gui
	end
	local made = Instance.new("SurfaceGui")
	made.Name = "PlaytimeCountdown"
	made.Face = Enum.NormalId.Left -- (the lobby side: you walk in along +x)
	made.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	made.PixelsPerStud = 40
	made.LightInfluence = 0
	text(made, "Title", 0.36, 0.09, Color3.fromRGB(120, 230, 60)).Text = "Time Left"
	text(made, "Time", 0.45, 0.16, Color3.new(1, 1, 1))
	made.Parent = glass
	return made
end

local function clock(seconds: number): string
	local s = math.ceil(seconds)
	return string.format("%d:%02d", s // 60, s % 60)
end

while true do
	local joined = player:GetAttribute("JoinedAt")
	local now = workspace:GetServerTimeNow()
	local nextStep = math.huge -- the first wall still closed
	for step, unlock in P.Unlocks do
		if typeof(joined) == "number" and joined + unlock > now then
			nextStep = step
			break
		end
	end
	for _, blocker in CollectionService:GetTagged("PlaytimeWall") do
		local step = blocker:GetAttribute("Step")
		local unlock = typeof(step) == "number" and P.Unlocks[step]
		if not blocker:IsA("BasePart") or not unlock or typeof(joined) ~= "number" then
			continue
		end
		local left = joined + unlock - now
		local open = left <= 0
		blocker.CanCollide = not open
		local glass = blocker.Parent and blocker.Parent:FindFirstChild("Glass")
		if glass and glass:IsA("BasePart") then
			glass.LocalTransparencyModifier = if open then 1 else 0
			local gui = countdown(glass)
			gui.Enabled = step == nextStep
			if not open then
				(gui:FindFirstChild("Time") :: TextLabel).Text = clock(left)
			end
		end
	end
	task.wait(0.2)
end
