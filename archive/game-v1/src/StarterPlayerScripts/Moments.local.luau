-- Big moments on the client: how-to-play tips in your first minute, a celebration banner when you reach the top
-- or finish the lava run, and a toast when anyone else does.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage:WaitForChild("RBLX_UI"))

local player = Players.LocalPlayer
local app = UI.new({ Name = "Moments", Theme = "light", DisplayOrder = 12 })

local function inputKind(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return "touch"
	elseif string.find(tostring(last), "Gamepad") then
		return "gamepad"
	end
	return "keyboard"
end

-- tips ------------------------------------------------------------------------------------------------------------
task.spawn(function()
	task.wait(4)
	local kind = inputKind()
	local grab = if kind == "touch" then "tap Grab" elseif kind == "gamepad" then "press X" else "press E"
	local throw = if kind == "touch" then "tap THROW" elseif kind == "gamepad" then "press R2" else "press Q"
	local tips = {
		"Welcome to TROLL Ragdoll Tower! Climb to the top for the Rainbow Carpet!",
		"Walk up to any player and " .. grab .. " to GRAB them!",
		"Then " .. throw .. " to THROW them off the tower!",
		"White stairs vanish after you step on them. Watch out for lava!",
	}
	for _, tip in tips do
		app:Notify({ Text = tip, Icon = UI.Icons.ui.sparkle, Duration = 4.5 })
		task.wait(5)
	end
end)

-- celebration banner ----------------------------------------------------------------------------------------------
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 235, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 255)),
})

local function banner(title: string, sub: string)
	local frame = Instance.new("Frame")
	frame.Name = "Celebration"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.32)
	frame.Size = UDim2.fromScale(0.7, 0.2)
	frame.Parent = app.Gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = frame
	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.fromScale(1, 0.65)
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.Text = title
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.Parent = frame
	local gradient = Instance.new("UIGradient")
	gradient.Color = RAINBOW
	gradient.Parent = titleLabel
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Color = Color3.fromRGB(30, 30, 45)
	stroke.Parent = titleLabel
	local subLabel = Instance.new("TextLabel")
	subLabel.BackgroundTransparency = 1
	subLabel.Position = UDim2.fromScale(0.1, 0.65)
	subLabel.Size = UDim2.fromScale(0.8, 0.32)
	subLabel.Font = Enum.Font.FredokaOne
	subLabel.TextScaled = true
	subLabel.Text = sub
	subLabel.TextColor3 = Color3.new(1, 1, 1)
	subLabel.Parent = frame
	local subStroke = Instance.new("UIStroke")
	subStroke.Thickness = 3
	subStroke.Color = Color3.fromRGB(30, 30, 45)
	subStroke.Parent = subLabel
	TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.spawn(function()
		local started = os.clock()
		while os.clock() - started < 4 do
			gradient.Offset = Vector2.new(math.sin((os.clock() - started) * 3) * 0.3, 0)
			task.wait()
		end
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.wait(0.35)
		frame:Destroy()
	end)
	-- confetti falling over the screen
	for _ = 1, 60 do
		local bit = Instance.new("Frame")
		bit.BorderSizePixel = 0
		bit.BackgroundColor3 = Color3.fromHSV(math.random(), 0.6, 1)
		bit.Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22))
		bit.Position = UDim2.new(math.random(), 0, -0.05, 0)
		bit.Rotation = math.random(0, 360)
		bit.ZIndex = 5
		bit.Parent = app.Gui
		local time = 2 + math.random() * 1.5
		TweenService:Create(bit, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(bit.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.05, 0),
			Rotation = bit.Rotation + math.random(-360, 360),
		}):Play()
		task.delay(time, function()
			bit:Destroy()
		end)
	end
	-- a quick camera kick
	local camera = workspace.CurrentCamera
	local fov = camera.FieldOfView
	camera.FieldOfView = fov + 12
	TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = fov }):Play()
end

local MOMENTS = {
	ReachedTop = { "YOU REACHED THE TOP!", "The Rainbow Carpet is yours: hold it to fly!", "reached the TOP!" },
	ReachedRunEnd = { "LAVA RUN COMPLETE!", "The Golden Carpet is yours: hold it to fly!", "finished the Lava Run!" },
}

local function watchPlayer(other: Player)
	for attribute, text in MOMENTS do
		other:GetAttributeChangedSignal(attribute):Connect(function()
			if other:GetAttribute(attribute) ~= true then
				return
			end
			if other == player then
				banner(text[1], text[2])
			else
				app:Notify({ Text = other.DisplayName .. " " .. text[3], Icon = UI.Icons.ui.sparkle, Duration = 3.5 })
			end
		end)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, other in Players:GetPlayers() do
	watchPlayer(other)
end
