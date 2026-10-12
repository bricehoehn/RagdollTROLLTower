-- Climb bot (execute_luau, Client, during Play): hops piece to piece through sections like a player would
-- (walk to the edge, then jump toward the next piece's top) and reports where it falls.
-- A FAIL is a lead, not proof: the bot is clumsier than a person. Re-run a failed spot, then judge by eye.
-- Jumps use ChangeState(Jumping): the default controls reset Humanoid.Jump every frame, so setting it does nothing.
-- Fill in: SECTIONS.
local SECTIONS = { 1, 2, 3, 4, 5, 6 }

local p = game.Players.LocalPlayer
local char = p.Character
local hum = char.Humanoid
local hrp = char.HumanoidRootPart
local SKIP = { Bracket = true, Lava = true, Stripe = true, Truss = true, Sign = true, Landing = true }
local SLOPED = { Ramp = true, Ice = true, Conveyor = true, Beam = true }
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Map }

local function topOf(part)
	if SLOPED[part.Name] then
		local a = part.CFrame * Vector3.new(0, part.Size.Y / 2, part.Size.Z / 2 - 1.5)
		local b = part.CFrame * Vector3.new(0, part.Size.Y / 2, -part.Size.Z / 2 + 1.5)
		return if a.Y > b.Y then a else b
	end
	return part.Position + Vector3.new(0, part.Size.Y / 2, 0)
end

-- how far a part reaches along a flat direction from its center
local function reach(part, dir)
	local cf = part.CFrame
	return math.abs(dir:Dot(cf.RightVector)) * part.Size.X / 2
		+ math.abs(dir:Dot(cf.UpVector)) * part.Size.Y / 2
		+ math.abs(dir:Dot(cf.LookVector)) * part.Size.Z / 2
end

local function standingOn()
	local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -6, 0), params)
	return hit and hit.Instance
end

local function waitOn(piece, seconds)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		task.wait(0.05)
		if standingOn() == piece and hum.FloorMaterial ~= Enum.Material.Air then
			return true
		end
	end
	return false
end

local function nextLanding(n)
	local f = workspace.Map:FindFirstChild(string.format("Section%02d", n + 1)) or workspace.Map:FindFirstChild("Top")
	return f.Landing
end

local function run(n)
	local name = string.format("Section%02d", n)
	local folder = workspace.Map[name]
	local start, finish = folder.Landing.Position, nextLanding(n).Position
	local fwd = Vector3.new(finish.X - start.X, 0, finish.Z - start.Z).Unit
	local pieces = {}
	for _, c in folder:GetChildren() do
		if c:IsA("BasePart") and c.CanCollide and not SKIP[c.Name] then
			table.insert(pieces, c)
		end
	end
	table.sort(pieces, function(a, b)
		return (a.Position - start):Dot(fwd) < (b.Position - start):Dot(fwd)
	end)
	table.insert(pieces, nextLanding(n))
	char:PivotTo(CFrame.new(start + Vector3.new(0, 4, 0)))
	task.wait(0.8)
	local current = folder.Landing
	local log = {}
	for _, piece in pieces do
		local target = topOf(piece)
		local onIt = false
		for _ = 1, 2 do
			-- walk to the edge of where we stand, facing the next piece
			local here = topOf(current)
			local toward = Vector3.new(target.X - here.X, 0, target.Z - here.Z)
			if toward.Magnitude > 0.1 and not SLOPED[current.Name] then
				toward = toward.Unit
				local edge = Vector3.new(current.Position.X, here.Y, current.Position.Z)
					+ toward * math.max(0, reach(current, toward) - 1)
				hum:MoveTo(edge)
				task.wait(math.min(1, (edge - hrp.Position).Magnitude / 16 + 0.1))
			end
			hum:MoveTo(target)
			local gap = (target - hrp.Position) * Vector3.new(1, 0, 1)
			if target.Y > hrp.Position.Y - 2.2 or gap.Magnitude > reach(piece, -gap.Unit) + 1.5 then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			onIt = waitOn(piece, 2.5)
			if onIt or hrp.Position.Y < target.Y - 8 then
				break
			end
		end
		table.insert(log, piece.Name .. (if onIt then "" else string.format(" FAIL@%.0f,%.0f,%.0f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z)))
		if not onIt then
			break
		end
		current = piece
	end
	return name .. ": " .. table.concat(log, " > ")
end

local results = {}
for _, n in SECTIONS do
	table.insert(results, run(n))
end
return table.concat(results, "\n")
