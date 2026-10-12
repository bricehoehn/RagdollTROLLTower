-- Items on the client: using held tools (UseItem to the server), flying carpets, the grapple pull and rope, floaty
-- balloons. The server owns items and hits (Server/Items); movement items move your own body, which your client
-- simulates anyway.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local ItemsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local useRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UseItem") :: RemoteEvent

local player = Players.LocalPlayer

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- where the player points: the mouse / last touch, or the screen middle on a gamepad
local function aimPoint(range: number): Vector3?
	local camera = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local ray
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		local size = camera.ViewportSize
		ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	else
		local pos = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(pos.X, pos.Y)
	end
	local result = workspace:Raycast(ray.Origin, ray.Direction * (range + 60), params)
	return result and result.Position
end

-- tools ----------------------------------------------------------------------------------------------------------
local hooked: { [Tool]: boolean } = {}

local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	local def = ItemsConfig.List[tool.Name]
	if not def then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		if def.Kind == "Hit" then
			useRemote:FireServer(tool.Name)
		elseif def.Kind == "Grapple" then
			local point = aimPoint(def.Range)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if point and root and (point - root.Position).Magnitude <= def.Range then
				useRemote:FireServer(tool.Name, point)
			end
		end
	end)
	tool.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			hooked[tool] = nil
		end
	end)
end

local function watchContainer(container: Instance)
	for _, child in container:GetChildren() do
		hookTool(child)
	end
	container.ChildAdded:Connect(hookTool)
end

player.CharacterAdded:Connect(watchContainer)
if player.Character then
	watchContainer(player.Character)
end
watchContainer(player:WaitForChild("Backpack"))
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		watchContainer(child)
	end
end)

-- movement items: flying, grapple pull, floating ------------------------------------------------------------------
type Mover = { attachment: Attachment, velocity: LinearVelocity?, align: AlignOrientation?, force: VectorForce? }
local mover: Mover? = nil

local function clearMover()
	if mover then
		mover.attachment:Destroy()
		if mover.velocity then
			mover.velocity:Destroy()
		end
		if mover.align then
			mover.align:Destroy()
		end
		if mover.force then
			mover.force:Destroy()
		end
		mover = nil
	end
end

local function newMover(root: BasePart): Mover
	clearMover()
	local attachment = Instance.new("Attachment")
	attachment.Name = "ItemMover"
	attachment.Parent = root
	mover = { attachment = attachment }
	return mover :: Mover
end

local function massOf(character: Model): number
	local total = 0
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then
			total += d:GetMass()
		end
	end
	return total
end

local mode: string? = nil -- "Fly", "Grapple", "Float"
local grappleStarted = 0
local lastGrappleAt = 0

local function setMode(new: string?, character: Model?, humanoid: Humanoid?)
	if new == mode then
		return
	end
	mode = new
	clearMover()
	if humanoid then
		humanoid.PlatformStand = new == "Fly"
	end
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not new then
		return
	end
	local m = newMover(root)
	if new == "Fly" or new == "Grapple" then
		local velocity = Instance.new("LinearVelocity")
		velocity.Attachment0 = m.attachment
		velocity.RelativeTo = Enum.ActuatorRelativeTo.World
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.MaxForce = math.huge
		velocity.VectorVelocity = root.AssemblyLinearVelocity
		velocity.Parent = root
		m.velocity = velocity
	end
	if new == "Fly" then
		local align = Instance.new("AlignOrientation")
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.Attachment0 = m.attachment
		align.MaxTorque = math.huge
		align.Responsiveness = 18
		align.CFrame = root.CFrame.Rotation
		align.Parent = root
		m.align = align
	elseif new == "Float" then
		local force = Instance.new("VectorForce")
		force.Attachment0 = m.attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = Vector3.new(0, massOf(character :: Model) * workspace.Gravity * ItemsConfig.List.Balloons.Lift, 0)
		force.Parent = root
		m.force = force
	end
end

local flyTilt = 0

RunService.PreSimulation:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root or humanoid.Health <= 0 or Ragdoll.isRagdolled(character) or character:GetAttribute("Carried") then
		setMode(nil, character, humanoid)
		return
	end
	-- grapple: a fresh GrappleTo from the server starts a pull
	local grappleAt = character:GetAttribute("GrappleAt")
	local grappleTo = character:GetAttribute("GrappleTo")
	local def = ItemsConfig.List["Grapple Hook"]
	if typeof(grappleAt) == "number" and grappleAt ~= lastGrappleAt and typeof(grappleTo) == "Vector3" then
		lastGrappleAt = grappleAt
		grappleStarted = os.clock()
		setMode("Grapple", character, humanoid)
	end
	local flying = character:GetAttribute("Flying")
	if mode == "Grapple" then
		local target = grappleTo :: Vector3
		local offset = target - root.Position
		if offset.Magnitude < 5 or os.clock() - grappleStarted > def.MaxTime or typeof(target) ~= "Vector3" then
			local m = mover
			local keep = if m and m.velocity then m.velocity.VectorVelocity * 0.35 else Vector3.zero
			setMode(nil, character, humanoid)
			root.AssemblyLinearVelocity = keep + Vector3.new(0, 25, 0)
		elseif mover and mover.velocity then
			mover.velocity.VectorVelocity = offset.Unit * def.Speed
		end
		return
	end
	if typeof(flying) == "string" then
		setMode("Fly", character, humanoid)
		local speed = (ItemsConfig.List[flying] or ItemsConfig.List["Rainbow Carpet"]).Speed
		local camera = workspace.CurrentCamera
		local look = camera.CFrame.LookVector
		local move = humanoid.MoveDirection
		local velocity = Vector3.zero
		if move.Magnitude > 0.05 then
			-- fly where you look: the horizontal input, tipped up or down with the camera
			local flatLook = Vector3.new(look.X, 0, look.Z)
			local forwardness = if flatLook.Magnitude > 0.01 then move:Dot(flatLook.Unit) else 0
			velocity = move * speed + Vector3.new(0, look.Y * speed * math.max(forwardness, 0), 0)
		end
		if humanoid.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			velocity += Vector3.new(0, speed * 0.6, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.ButtonL2) then
			velocity -= Vector3.new(0, speed * 0.6, 0)
		end
		if mover and mover.velocity and mover.align then
			local current = mover.velocity.VectorVelocity
			mover.velocity.VectorVelocity = current:Lerp(velocity, math.clamp(dt * 6, 0, 1))
			local flat = Vector3.new(look.X, 0, look.Z)
			local yaw = if flat.Magnitude > 0.01 then CFrame.lookAt(Vector3.zero, flat) else root.CFrame.Rotation
			local wantTilt = math.clamp(-move:Dot(yaw.RightVector) * 0.35, -0.35, 0.35)
			flyTilt += (wantTilt - flyTilt) * math.clamp(dt * 5, 0, 1)
			mover.align.CFrame = yaw * CFrame.Angles(0, 0, flyTilt)
		end
		return
	end
	if character:GetAttribute("Floating") then
		setMode("Float", character, humanoid)
		return
	end
	setMode(nil, character, humanoid)
end)

player.CharacterAdded:Connect(function()
	mode = nil
	mover = nil
end)

-- every client draws everyone's grapple ropes ----------------------------------------------------------------------
local ropes: { [Model]: { beam: Beam, anchor: Attachment, at: number } } = {}
local ropeHolder = Instance.new("Part")
ropeHolder.Name = "GrappleAnchors"
ropeHolder.Anchored = true
ropeHolder.CanCollide = false
ropeHolder.CanQuery = false
ropeHolder.CanTouch = false
ropeHolder.Transparency = 1
ropeHolder.Size = Vector3.new(0.2, 0.2, 0.2)
ropeHolder.CFrame = CFrame.new()
ropeHolder.Parent = workspace

local function dropRope(character: Model)
	local rope = ropes[character]
	if rope then
		rope.beam:Destroy()
		rope.anchor:Destroy()
		ropes[character] = nil
	end
end

RunService.Heartbeat:Connect(function()
	local t = serverNow()
	local maxTime = ItemsConfig.List["Grapple Hook"].MaxTime
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if not character:IsA("Model") then
			continue
		end
		local at = character:GetAttribute("GrappleAt")
		local to = character:GetAttribute("GrappleTo")
		local live = typeof(at) == "number" and typeof(to) == "Vector3" and t - at < maxTime and not Ragdoll.isRagdolled(character)
		local rope = ropes[character]
		if live and character == player.Character and mode ~= "Grapple" and t - at > 0.3 then
			live = false -- our own pull already ended
		end
		if live then
			if not rope or rope.at ~= at then
				dropRope(character)
				local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
				local handAttachment = hand and hand:FindFirstChild("RightGripAttachment")
				if handAttachment then
					local anchor = Instance.new("Attachment")
					anchor.WorldPosition = to
					anchor.Parent = ropeHolder
					local beam = Instance.new("Beam")
					beam.Attachment0 = handAttachment :: Attachment
					beam.Attachment1 = anchor
					beam.Width0 = 0.25
					beam.Width1 = 0.25
					beam.FaceCamera = true
					beam.Color = ColorSequence.new(Color3.fromRGB(40, 40, 50))
					beam.LightInfluence = 0.5
					beam.Parent = ropeHolder
					ropes[character] = { beam = beam, anchor = anchor, at = at }
				end
			end
		elseif rope then
			dropRope(character)
		end
	end
	for character in ropes do
		if not character.Parent then
			dropRope(character)
		end
	end
end)
