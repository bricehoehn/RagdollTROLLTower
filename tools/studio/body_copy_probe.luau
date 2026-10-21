-- Client (Play): after the next throw (remote Launch), records 6 s of what this screen shows of the thrown body (its
-- smooth copy while there, else the real body) and writes workspace attributes:
--   ProbeRes   frames, biggest move in one frame, biggest change of that move between frames ("jerk": a snap or a
--              stall), frames with a jerk over 0.4 studs, how far it rose after its lowest point (a second fling;
--              getting up counts too), when the copy ended and how far the picture jumped then, when it froze
--   ProbeLag   how far behind the real body the copy plays (for each frame the copy shows, when within the last second
--              the real body was closest to where the copy is): median and worst, in seconds
--   ProbeTrail copy and real torso height / Z every 3rd frame for the first 1.5 s (c = copy, r = real)
--   ProbeJerks each jerk over 0.4 studs: when, how big, copy or real body shown, height
-- Throw with the Dev switches (docs/STUDIO_TESTING.md): DevPlayerGrab = "Noob" then DevPlayerLetGo = "Throw" (you
-- throw it), or DevDummyGrab = "Noob" then DevDummyThrow = "Noob" (it throws you). Fake lag first:
-- settings().Network.IncomingReplicationLag = 0.2 in Edit before Play (back to 0 after).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local rec = nil
ReplicatedStorage.Remotes.Launch.OnClientEvent:Connect(function(character)
	rec = { character = character, at = os.clock(), frames = {}, trail = {} }
end)
RunService:BindToRenderStep("BodyCopyProbe", Enum.RenderPriority.Last.Value, function()
	if not rec then
		return
	end
	local t = os.clock() - rec.at
	local real = rec.character:FindFirstChild("UpperTorso") or rec.character:FindFirstChild("Torso")
	local copyModel = workspace:FindFirstChild("BodyCopies") and workspace.BodyCopies:FindFirstChildWhichIsA("Model")
	local copyTorso = copyModel and (copyModel:FindFirstChild("UpperTorso") or copyModel:FindFirstChild("Torso"))
	local copyShown = copyTorso ~= nil and real.LocalTransparencyModifier > 0.5
	local shown = if copyShown then copyTorso else real
	table.insert(rec.frames, { t = t, p = shown.Position, copy = copyShown, anchored = real.Anchored, real = real.Position })
	if t < 1.5 and #rec.frames % 3 == 0 then
		table.insert(rec.trail, string.format("%.2f c%s r%.1f/%.1f", t,
			if copyTorso then string.format("%.1f/%.1f", copyTorso.Position.Y, copyTorso.Position.Z) else "-",
			real.Position.Y, real.Position.Z))
	end
	if t <= 6 then
		return
	end
	local f = rec.frames
	local trail = rec.trail
	rec = nil
	local maxStep, maxJerk, jerks, lowest, rise = 0, 0, 0, math.huge, 0
	local copyEnd, endJump, frozenAt = nil, nil, nil
	local jerkList = {}
	local last: Vector3? = nil
	for i = 2, #f do
		local d = f[i].p - f[i - 1].p
		maxStep = math.max(maxStep, d.Magnitude)
		if last then
			local jerk = (d - last).Magnitude
			maxJerk = math.max(maxJerk, jerk)
			if jerk > 0.4 then
				jerks += 1
				table.insert(jerkList, string.format("t=%.3f %.2f %s y=%.1f", f[i].t, jerk,
					if f[i].copy then "copy" else "real", f[i].p.Y))
			end
		end
		last = d
		lowest = math.min(lowest, f[i].p.Y)
		rise = math.max(rise, f[i].p.Y - lowest)
		if f[i - 1].copy and not f[i].copy and not copyEnd then
			copyEnd, endJump = f[i].t, d.Magnitude
		end
		if f[i].anchored and not frozenAt then
			frozenAt = f[i].t
		end
	end
	workspace:SetAttribute("ProbeRes", string.format(
		"frames %d, max step %.2f, max jerk %.2f, jerks>0.4: %d, rise after lowest %.2f, copy ended %s (jump %.2f), frozen %s",
		#f, maxStep, maxJerk, jerks, rise, if copyEnd then string.format("%.2f", copyEnd) else "-", endJump or 0,
		if frozenAt then string.format("%.2f", frozenAt) else "-"))
	workspace:SetAttribute("ProbeTrail", table.concat(trail, " | "))
	workspace:SetAttribute("ProbeJerks", table.concat(jerkList, " | "))
	local lags = {}
	for i, frame in f do
		if frame.copy and not frame.anchored then
			local best, bestT = math.huge, frame.t
			for j = i, 1, -1 do
				if frame.t - f[j].t > 1 then
					break
				end
				local d = (f[j].real - frame.p).Magnitude
				if d < best then
					best, bestT = d, f[j].t
				end
			end
			table.insert(lags, frame.t - bestT)
		end
	end
	table.sort(lags)
	workspace:SetAttribute("ProbeLag", string.format("copy behind the real body: median %.2f s, worst %.2f s",
		lags[math.max(1, #lags // 2)] or 0, lags[#lags] or 0))
end)
return "probe on"
