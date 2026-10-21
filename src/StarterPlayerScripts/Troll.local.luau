-- Troll gameplay on the client: click / tap / R2 to grab (both arms swing out), hold and let go to throw, E / ButtonX /
-- the SET DOWN button (phones) to set them down on their feet, the throw tip at the top, the timer for the holder, ESCAPE (R$ 8) and no reset for the held player, the aim line, carry poses + the grab swing and
-- throw swing on every carrying / carried body, Trolls counts and bounties above heads, the PAYBACK marker over whoever
-- just trolled you, and the BONK / YEET pop-ups. The server decides everything (Server/Carry, Server/Throw,
-- Server/Trolls).
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local CarryPoses = require(Shared:WaitForChild("CarryPoses"))
local ThrowPath = require(Shared:WaitForChild("ThrowPath"))
local ShopItems = require(Shared:WaitForChild("ShopItems"))
local StudUI = require(Shared:WaitForChild("StudUI"))
local Prices = require(Shared:WaitForChild("Prices"))
local Money = require(Shared:WaitForChild("Money"))
local UI = require(ReplicatedStorage:WaitForChild("RBLX_UI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local grabRemote = remotes:WaitForChild("Grab") :: RemoteEvent
local throwRemote = remotes:WaitForChild("Throw") :: RemoteEvent
local setDownRemote = remotes:WaitForChild("SetDown") :: RemoteEvent
local escapeRemote = remotes:WaitForChild("Escape") :: RemoteEvent
local fxRemote = remotes:WaitForChild("Fx") :: RemoteEvent
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
local paybackRemote = remotes:WaitForChild("Payback") :: RemoteEvent

local G = GameConfig.Grab
local T = GameConfig.Throw
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Ragdoll.startClient()

local app = UI.new({ Name = "Troll", Theme = "light", DisplayOrder = 9 })
app:EnablePrompts({ Root = workspace })

-- the server's messages: a studded pop-up at the top (StudUI.toast; kind "error" red, "success" green, else blue)
-- (the same message again replaces the one showing instead of stacking: three "Not enough" stacked, Brice 2026-10-19)
local shownNotes: { [string]: () -> () } = {}
notifyRemote.OnClientEvent:Connect(function(text: string, kind: string?)
	if typeof(text) == "string" then
		local color = if kind == "error" then StudUI.TOAST_RED elseif kind == "success" then StudUI.TOAST_GREEN else nil
		local old = shownNotes[text]
		if old then
			old()
		end
		local dismiss = StudUI.toast(text, { Color = color, Duration = 2.5 })
		shownNotes[text] = dismiss
		task.delay(2.6, function()
			if shownNotes[text] == dismiss then
				shownNotes[text] = nil
			end
		end)
	end
end)

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function myCharacter(): Model?
	return player.Character
end

-- your throw charge: os.clock() when you started holding the click (screen / R2) to throw (nil = not holding)
local chargeStart: number? = nil
local function chargeAmount(): number
	return if chargeStart then ThrowPath.power(os.clock() - chargeStart) else 0
end

-- carry poses ----------------------------------------------------------------------------------------------------
-- Every client poses every carrying / carried body itself, after Roblox's animations each frame. The kicking and
-- waving run on server time, so every client (and the server: Server/Carry) shows the same moment. On top: the grab
-- swing (GrabAt: both arms flick up and slam down to clamp, a body they catch glides in), the throw swing (ThrowAt: arms and body swing up and
-- out, then the body flies) and, for your own throw, the wind-up while you hold the click. While carrying, the walk
-- animation's torso bob is softened (G.CarryBob); the body in your arms is welded to your torso and bobs with it.
local jointCache: { [Model]: { [string]: any } } = {}
local jointsBuilt: { [Model]: number } = {}
local posed: { [Model]: { [string]: CFrame } } = {} -- each joint's Transform as this script last wrote it

local function jointsOf(character: Model): { [string]: any }
	local cache = jointCache[character]
	if cache then
		return cache
	end
	cache = {}
	for _, d in character:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			cache[d.Name] = d
		end
	end
	jointCache[character] = cache
	jointsBuilt[character] = os.clock()
	return cache
end

-- a joint was missing or gone (still loading in, or rebuilt): look again, at most once a second
local function recheckJoints(character: Model)
	if os.clock() - (jointsBuilt[character] or 0) > 1 then
		jointCache[character] = nil
	end
end

-- a joint this script stops posing goes back to its rest pose, unless the body plays animations: they write every
-- joint fresh each frame, before this script (resetting that showed the rest pose for a frame: the arm snapped back
-- after a swing). A body with none (a noob) keeps whatever was written last, so it's reset. (Comparing the joint with
-- what was written can't tell: a Transform reads back rounded, ~0.001.)
local function animated(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	return animator ~= nil and #animator:GetPlayingAnimationTracks() > 0
end

local function rest(joint: any)
	if joint and joint.Parent then
		joint.Transform = CFrame.identity
	end
end

local function unpose(character: Model)
	local wrote = posed[character]
	if wrote then
		if not animated(character) then
			local joints = jointsOf(character)
			for name in wrote do
				rest(joints[name])
			end
		end
		posed[character] = nil
	end
end

local REST = { 0, 0, 0 }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function mix(a: { number }, b: { number }, k: number): { number }
	local out = { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
	if a[4] or b[4] then -- (a joint moved as well as turned)
		for i = 4, 6 do
			out[i] = (a[i] or 0) + ((b[i] or 0) - (a[i] or 0)) * k
		end
	end
	return out
end

-- the grab swing (Brice: the arms "come down to try to grab", not up like a throw; the body pushes off the legs and
-- leans in, a pose only: the character doesn't move): both arms flick up and apart with a small lean back
-- (RAISE_TIME), then slam down and in to clamp in front while the body lunges (lean forward, front leg bent forward,
-- back leg pushing; by CLAMP_TIME), then settle into the carry pose if they caught someone, else back to standing (by
-- G.Lunge). (Torso joints: x < 0 leans forward; the hips make up for the root's lean.) If the body was moving when the
-- swing started, the legs and hips are left to the walk animation for the whole swing (Brice: "the legs stop walking
-- when ur going to grab someone"): only the arms and the waist swing. (Decided once: checked every frame, a body
-- slowing down or speeding up mid-swing flickered between the lunge and the walk.) A swing that caught nobody starts
-- from, and eases back into, Roblox's animation (walk or idle, by blend weights) rather than a standing pose: the walk
-- then took the arms back in one frame, a jolt of up to ~70 degrees mid-stride (Brice: "abruptly resets ur arm
-- positions"). The throw's follow-through eases out the same way.
local RAISE_TIME = 0.08
local CLAMP_TIME = 0.2
local RAISED = {
	LeftShoulder = { 160, 0, -22 },
	RightShoulder = { 160, 0, 22 },
	LeftElbow = { 15, 0, 0 },
	RightElbow = { 15, 0, 0 },
	Waist = { 6, 0, 0 },
}
local CLAMPED = {
	LeftShoulder = { 62, -18, 0 },
	RightShoulder = { 62, 18, 0 },
	LeftElbow = { 20, 0, 0 },
	RightElbow = { 20, 0, 0 },
	Waist = { -14, 0, 0 },
	Root = { -14, 0, 0, 0, -0.3, -0.2 }, -- (hips drop a little and come forward, so the feet stay down)
	RightHip = { 52, 0, 0 },
	RightKnee = { -50, 0, 0 },
	LeftHip = { -10, 0, 0 },
	LeftKnee = { -8, 0, 0 },
}
-- the throw swing: from the hold up and out until the body leaves the hands (T.Swing), then the arms come down
local SWUNG = {
	LeftShoulder = { 120, -14, 0 },
	RightShoulder = { 120, 14, 0 },
	LeftElbow = REST,
	RightElbow = REST,
	Waist = { -12, 0, 0 },
}
local FOLLOW = 0.3
local LEGS = { Root = true, LeftHip = true, RightHip = true, LeftKnee = true, RightKnee = true }
local WALKING = 2 -- studs/s across the ground: faster than this when a grab swing starts, it leaves the legs alone

-- grab swings and throw swings start when this client first sees GrabAt / ThrowAt change; your own start at the click
-- (predicted), not when the server answers
type Moves = {
	grab: any,
	grabStart: number,
	grabMoving: boolean?, -- moving when the swing started: the legs keep walking
	grabPredicted: number,
	pullWeld: Weld?, -- the CarryWeld whose body is gliding in (from pullStart)
	pullStart: number,
	throw: any,
	throwStart: number,
	setDown: any, -- SetDownAt last seen: the body glides from the arms to standing (downStart: when it began here)
	downStart: number,
	downPredicted: number, -- your own SET DOWN: started here on the key press, before the server's SetDownAt
	predictDown: CFrame?, -- ...and where the body is going until the server's Down arrives
	predicted: number,
	lastAngles: { [string]: { number } }?, -- the arms just before a swing starts from them
	from: { [string]: { number } }?,
	lastC0: CFrame?, -- your wind-up's body spot, where your swing starts
	fromC0: CFrame?,
	wrote: boolean?, -- this client moved the body off the server's spot
	carried: any, -- the CarriedPose last seen: a new one blends in from the pose the body was in (carriedFrom, per
	carriedStart: number, -- joint, read on its first frame) over G.PullIn, with the glide into the arms
	carriedFrom: { [string]: CFrame }?,
	limp: { [string]: CFrame }?, -- while limp: each body part's spot as last shown (by part name)
	standStart: number, -- got up at: the body blends from how it lay (standFrom) to standing over Falls.StandBlend
	standFrom: { [string]: CFrame }?,
	standAxis: Vector3?, -- the way round the lower torso turns to stand (picked on the first frame)
}
local moves: { [Model]: Moves } = {}

local function walking(character: Model): boolean
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude > WALKING
end

local function movesOf(character: Model): Moves
	local m = moves[character]
	if not m then
		m = {
			grabStart = -math.huge,
			grabPredicted = -math.huge,
			pullStart = -math.huge,
			throwStart = -math.huge,
			downStart = -math.huge,
			downPredicted = -math.huge,
			predicted = -math.huge,
			carriedStart = -math.huge,
			standStart = -math.huge,
		}
		moves[character] = m
	end
	local grabAt = character:GetAttribute("GrabAt")
	if grabAt ~= m.grab then
		m.grab = grabAt
		if typeof(grabAt) == "number" and serverNow() - grabAt < 1 and os.clock() - m.grabPredicted > 0.6 then
			m.grabStart = os.clock()
			m.grabMoving = walking(character)
		end
	end
	local downAt = character:GetAttribute("SetDownAt")
	if downAt ~= m.setDown then
		m.setDown = downAt
		if typeof(downAt) == "number" and serverNow() - downAt < 1 and os.clock() - m.downPredicted > 0.6 then
			m.downStart = os.clock() -- (your own set down began on the key press: it carries on)
		end
	end
	local throwAt = character:GetAttribute("ThrowAt")
	if throwAt ~= m.throw then
		m.throw = throwAt
		if typeof(throwAt) == "number" and serverNow() - throwAt < 1 and os.clock() - m.predicted > 0.6 then
			m.throwStart = os.clock()
			m.from = m.lastAngles
			m.fromC0 = nil
		end
	end
	return m :: Moves
end

-- your throw: the swing starts on your screen right away
local function predictThrow(character: Model)
	local m = movesOf(character)
	m.throwStart = os.clock()
	m.predicted = m.throwStart
	m.from = m.lastAngles
	m.fromC0 = m.lastC0
end

-- a set down predicted on this screen (still within the time the server's answer takes): poses ease to standing
local function settingDown(character: Model, m: Moves): boolean
	return character:GetAttribute("SetDownAt") ~= nil or os.clock() - m.downPredicted < 1
end

-- your grab: the arms swing out on your screen right away
local function predictGrab(character: Model)
	local m = movesOf(character)
	m.downPredicted = -math.huge -- (a new hold: no set down from the last one)
	m.predictDown = nil
	m.grabStart = os.clock()
	m.grabPredicted = m.grabStart
	m.grabMoving = walking(character)
end

local function swinging(m: Moves, clock: number): boolean
	return clock - m.throwStart < T.Swing + FOLLOW
end

-- your wind-up while you hold the click to throw (amount 0..1): the arms pull the body up and back, a lean back, a
-- little shake once it's full
local function windUp(out: { [string]: { number } }, amount: number)
	local shake = if amount >= 1 then math.sin(os.clock() * 45) * 2 else 0
	for _, side in { "Left", "Right" } do
		local s = out[side .. "Shoulder"] or REST
		out[side .. "Shoulder"] = { s[1] + 22 * amount + shake, s[2], s[3] }
		local e = out[side .. "Elbow"] or REST
		out[side .. "Elbow"] = { e[1] + 25 * amount, e[2], e[3] }
	end
	out.Waist = { 10 * amount, 0, 0 } -- (a lean back)
end

-- a swing with nothing after it eases in from and out to Roblox's animation (blend weights), not a standing pose; not
-- on the carpet (its pose takes the arms after) or on a body with no animation playing (a noob)
local function eases(character: Model): boolean
	return not character:GetAttribute("Flying") and animated(character)
end

-- the arms: the grab swing (into the hold if it caught someone, else back down), your wind-up, the throw swing
-- (holding = they carry someone right now). Also returns blend weights (see overlay) for a swing easing in or out.
local function moveArms(
	character: Model,
	m: Moves,
	angles: { [string]: { number } }?,
	clock: number,
	holding: boolean
): ({ [string]: { number } }?, { [string]: number }?)
	local out = angles
	local weights: { [string]: number }? = nil
	local lunge = clock - m.grabStart
	if lunge < G.Lunge then
		out = out or {}
		local target = if holding then out else {} -- (the carry pose, read before it's written over)
		local moving = m.grabMoving == true
		local blend = if lunge < RAISE_TIME or (lunge >= CLAMP_TIME and not holding) then eases(character) else false
		local w = {}
		if lunge < RAISE_TIME then
			local k = smooth(lunge / RAISE_TIME)
			for name in CLAMPED do
				if not (moving and LEGS[name]) then
					if blend then
						out[name] = RAISED[name] or REST
						w[name] = k
					else
						out[name] = mix(REST, RAISED[name] or REST, k)
					end
				end
			end
		elseif lunge < CLAMP_TIME then
			local k = ((lunge - RAISE_TIME) / (CLAMP_TIME - RAISE_TIME)) ^ 2 -- speeds up on the way down
			for name, a in CLAMPED do
				if not (moving and LEGS[name]) then
					out[name] = mix(RAISED[name] or REST, a, k)
				end
			end
		else
			local k = smooth((lunge - CLAMP_TIME) / (G.Lunge - CLAMP_TIME))
			for name, a in CLAMPED do
				if not (moving and LEGS[name]) then
					if blend then
						out[name] = a
						w[name] = 1 - k
					else
						out[name] = mix(a, target[name] or REST, k)
					end
				end
			end
		end
		if blend then
			weights = w
		end
	end
	local swing = clock - m.throwStart
	if swing < T.Swing + FOLLOW then
		out = out or {}
		if swing < T.Swing then
			local from = m.from or {}
			local k = (swing / T.Swing) ^ 2 -- speeds up into the release
			for name, s in SWUNG do
				out[name] = mix(from[name] or REST, s, k)
			end
		else
			local k = smooth((swing - T.Swing) / FOLLOW)
			local blend = eases(character)
			local w = {}
			for name, s in SWUNG do
				if blend then
					out[name] = s
					w[name] = 1 - k
				else
					out[name] = mix(s, REST, k)
				end
			end
			weights = if blend then w else nil
		end
		return out, weights
	end
	if holding and chargeStart and character == myCharacter() then
		out = out or {}
		windUp(out, chargeAmount())
	end
	m.lastAngles = if holding then out else nil
	return out, weights
end

local function carryWeld(character: Model): Weld?
	for _, name in { "UpperTorso", "HumanoidRootPart" } do
		local part = character:FindFirstChild(name)
		local weld = part and part:FindFirstChild("CarryWeld")
		if weld and weld:IsA("Weld") then
			return weld
		end
	end
	return nil
end

-- the carried body's spot in the arms (the CarryWeld's C0, on this client only): it glides in after a grab, follows
-- your wind-up and swings out with the throw; otherwise it sits where the server put it
local function holdBody(character: Model, m: Moves, clock: number)
	local weld = carryWeld(character)
	local hold = weld and weld:GetAttribute("Hold")
	if not weld or typeof(hold) ~= "CFrame" then
		m.wrote = nil
		m.pullWeld = nil
		return
	end
	if weld ~= m.pullWeld then
		-- a new hold: glide the body in if the grab just happened
		m.pullWeld = weld
		m.downPredicted = -math.huge
		m.predictDown = nil
		local grabAt = character:GetAttribute("GrabAt")
		m.pullStart = if typeof(grabAt) == "number" and serverNow() - grabAt < 1 then clock else -math.huge
	end
	local from = weld:GetAttribute("From")
	local down = weld:GetAttribute("Down") or (if os.clock() - m.downPredicted < 1 then m.predictDown else nil)
	local c0: CFrame? = nil
	local swing = clock - m.throwStart
	local pull = clock - m.pullStart
	local scale = character:GetScale() -- (Admin Size: the swing and the lean grow with the body, like the hold)
	if typeof(down) == "CFrame" then
		-- SET DOWN: from the arms to standing in front (the server's Down), a little lift on the way: the pick-up's glide
		-- played backwards (G.SetDown; the server lets go a moment after it ends)
		local k = smooth((clock - m.downStart) / G.SetDown)
		c0 = CFrame.new(0, math.sin(k * math.pi) * 0.4 * scale, 0) * (m.lastC0 or hold):Lerp(down, k)
	elseif swing < T.Swing + FOLLOW then
		local release = CFrame.new(T.SwingMove * scale) * hold
		c0 = if swing < T.Swing then (m.fromC0 or hold):Lerp(release, (swing / T.Swing) ^ 2) else release
	elseif chargeStart and character == myCharacter() then
		local a = chargeAmount()
		c0 = CFrame.new(0, 0.25 * a * scale, 0.35 * a * scale) * hold
		m.lastC0 = c0
	elseif pull < G.PullIn and typeof(from) == "CFrame" then
		local k = smooth(pull / G.PullIn)
		c0 = CFrame.new(0, math.sin(k * math.pi) * 0.8, 0) * from:Lerp(hold, k) -- a little hop on the way in
		m.lastC0 = nil
	elseif m.wrote then
		c0 = hold
		m.lastC0 = nil
	end
	if c0 then
		weld.C0 = c0
		m.wrote = c0 ~= hold
	end
end

-- short code animations on top of everything: the frying pan and fly swatter held and swung, sitting on a flying carpet, pointing the grapple
-- hook at what it hooked (Server/Items.server.luau: GrappleAt / GrappleTo / GrappleFor), hanging from balloons
-- (Server/Group.server.luau holds the Tool upside down in the hand: this arm points straight up; the body hangs
-- straight under it instead of the falling animation's lean). Also returns blend weights (joint -> 0..1, nil = 1;
-- moveArms' come in as fade): a joint is mixed from Roblox's animation (its pose this frame) toward the overlay's, so a
-- swing eases in and out. A joint posed outright here drops its weight.
-- the frying pan (Brice, 2026-10-15). Held: resting on the right shoulder, the handle over it and the pan behind it,
-- beside the head (PAN_HOLD; held straight out in front "doesnt look natural" walking around; the first shoulder pose
-- put the pan "inside your head" with the wrist bent "almost 90 degrees"). While it rests, the handle also tips back
-- in the fist (PAN_GRIP_TILT, the RightGrip weld turned on every screen), so the wrist bends only 45; it straightens
-- in the fist as the arm lifts and tips back as the pan goes back on the shoulder. Pose picked by searching shoulder /
-- elbow / wrist / grip angles for: the handle on the shoulder top, no part of the pan in the head or torso, the hand
-- below the chin and right of the face, the least wrist. Its slam, from there and back: "pull it up then
-- push it down and let it go bong on contact", then "too linear ... the arm goes up and down only, not really a lot of
-- sway ... ur elbow is slightly bent, the item is facing towards the inside of ur body a little, and when u swing up
-- ur arm elbow kinda swings outwards from ur body in", "swing up a lil slower than when it swings down", "a little
-- lower", no slow drift back. Key poses (seconds after the click), each joint eased on its own between them: the body
-- leads, the elbow and the wrist trail (a whip); going up (0.30 s) the elbow swings out to the side (shoulder roll) and
-- the pan comes up over the head tipped in toward it (wrist); the slam (0.10 s) brings the elbow back in across the
-- body, speeds up onto the head of someone in front and stops dead on it (the bong), bounces up a little and lays the
-- pan back on the shoulder; it follows through to the top of their torso, the pan flat (Brice: stopping on the head
-- "looks odd when u arent hitting anything"). ease = { kind, from, to }: that joint moves over that part of the step only ("in":
-- speeding up; "out": slowing down; else both). Items.server's HitFrom / HitUntil frame the slam; the pan sits 10
-- degrees below the hand's line (Items.server Hold), these angles allow for that. Poses tuned on screenshots.
-- (Brice then: the whole arm "rotate clockwise" a few degrees, seen from behind on the right: the shoulder 10 back,
-- the handle 10 more in the fist so the pan stays put; the head clears it by 0.2 studs)
local PAN_HOLD = { RightShoulder = { 25, 20, 15 }, RightElbow = { 120, 0, 0 }, RightWrist = { 45, 0, 0 } }
local PAN_GRIP_TILT = 85 -- degrees the handle tips back in the fist while the pan rests on the shoulder
-- studs the forearm sits toward the body from the upper arm: bent, their side faces lay on one plane and flickered
-- between the shirt and the skin (Brice, 2026-10-15: "theyre on the same plane"); now the sleeve always draws on top.
-- 0.04 left a step he could see ("make this .1 stud not .4"): 0.01
local ELBOW_NUDGE = -0.01
local SLAM_JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "Waist" }
local SLAM_KEYS = {
	{ at = 0, RightShoulder = PAN_HOLD.RightShoulder, RightElbow = PAN_HOLD.RightElbow, RightWrist = PAN_HOLD.RightWrist, Waist = { 0, 0, 0 } },
	-- on the way up the elbow out widest...
	{ at = 0.15, RightShoulder = { 115, -8, 38 }, RightElbow = { 85, 0, 0 }, RightWrist = { 45, 0, -15 }, Waist = { 5, -7, 0 },
		ease = { RightShoulder = { "both", 0, 1 }, RightElbow = { "both", 0.1, 1 }, RightWrist = { "both", 0.2, 1 }, Waist = { "both", 0, 0.8 } } },
	-- ...lifted: the arm up and out, elbow bent, the pan over the head tipped in toward it, leaning back, turned right
	{ at = 0.3, RightShoulder = { 170, 0, 30 }, RightElbow = { 50, 0, 0 }, RightWrist = { 10, 0, -30 }, Waist = { 10, -12, 0 },
		ease = "both" },
	-- the slam: the elbow in across the body, through the head of someone in front (the hit) down to the top of their
	-- torso, the pan flat (125 just touches the head; 97 stopped at their face)
	{ at = 0.4, RightShoulder = { 85, 12, -8 }, RightElbow = { 6, 0, 0 }, RightWrist = { 20, 0, -8 }, Waist = { -13, 8, 0 },
		ease = { RightShoulder = { "in", 0, 1 }, RightElbow = { "in", 0.1, 1 }, RightWrist = { "in", 0.25, 1 }, Waist = { "both", 0, 0.9 } } },
	-- the bounce off the head...
	{ at = 0.46, RightShoulder = { 94, 8, -2 }, RightElbow = { 12, 0, 0 }, RightWrist = { 22, 0, -6 }, Waist = { -9, 5, 0 }, ease = "out" },
	-- ...and back onto the shoulder
	{ at = 0.66, RightShoulder = PAN_HOLD.RightShoulder, RightElbow = PAN_HOLD.RightElbow, RightWrist = PAN_HOLD.RightWrist, Waist = { 0, 0, 0 },
		ease = "both" },
}
local SLAM_TIME = 0.66
-- the fly swatter (Brice, 2026-10-15: "rather than rest on the shoulder we can just have the arm bent down, with the
-- swatter facing forward like it is, and when we click to slap itll raise the arm slap and lower the arm again"; then
-- "hold it lower down at my side"): held low at the side, the hand by the hip, the swatter pointing forward (SWAT_HOLD,
-- instead of Roblox's arm-out tool hold); the slap raises the arm out to the right, sweeps it across to the left (the
-- slap it always had, -70 to 65 with the body twisting, now at shoulder 85) and lowers it again (SWAT_KEYS)
local SWAT_HOLD = { RightShoulder = { -5, 0, 8 }, RightElbow = { 45, 0, 0 }, RightWrist = { 25, 0, 0 } }
local SWAT_KEYS = {
	{ at = 0, RightShoulder = SWAT_HOLD.RightShoulder, RightElbow = SWAT_HOLD.RightElbow, RightWrist = SWAT_HOLD.RightWrist, Waist = { 0, 0, 0 } },
	-- raised, out to the right (shoulder 85: at 92 it aimed "like half a stud too high", the net ~4.4 studs out)
	{ at = 0.15, RightShoulder = { 85, -70, 0 }, RightElbow = { 10, 0, 0 }, RightWrist = { 0, 0, 0 }, Waist = { 0, -14, 0 },
		ease = { RightShoulder = { "both", 0, 1 }, RightElbow = { "both", 0.1, 1 }, RightWrist = { "both", 0, 1 }, Waist = { "both", 0, 1 } } },
	-- the slap across to the left (fastest in the middle: Items.server HitUntil)
	{ at = 0.3, RightShoulder = { 85, 65, 0 }, RightElbow = { 10, 0, 0 }, RightWrist = { 0, 0, 0 }, Waist = { 0, 13, 0 }, ease = "both" },
	-- lowered to the side again
	{ at = 0.55, RightShoulder = SWAT_HOLD.RightShoulder, RightElbow = SWAT_HOLD.RightElbow, RightWrist = SWAT_HOLD.RightWrist, Waist = { 0, 0, 0 },
		ease = "both" },
}
local SWAT_TIME = 0.55
-- each held item's pose set, by its swing (the Tool's Swing attribute; the swatter has none: "Swat")
local HELD = {
	Slam = { hold = PAN_HOLD, keys = SLAM_KEYS, time = SLAM_TIME, gripTilt = PAN_GRIP_TILT },
	Swat = { hold = SWAT_HOLD, keys = SWAT_KEYS, time = SWAT_TIME },
}
local heldSince: { [Model]: { tool: Tool, at: number } } = {} -- (when each body took the item out: it eases into the hold)

local function eased(kind: string, x: number): number
	x = math.clamp(x, 0, 1)
	if kind == "in" then
		return x * x * x
	elseif kind == "out" then
		return 1 - (1 - x) * (1 - x)
	end
	return smooth(x)
end

local function keyPose(keys: { any }, age: number): { [string]: { number } }
	local out = {}
	for i = 2, #keys do
		local a, b = keys[i - 1] :: any, keys[i] :: any
		if age <= b.at or i == #keys then
			local x = math.clamp((age - a.at) / (b.at - a.at), 0, 1)
			for _, joint in SLAM_JOINTS do
				local spec = if typeof(b.ease) == "table" then b.ease[joint] else { b.ease, 0, 1 }
				out[joint] = mix(a[joint], b[joint], eased(spec[1], (x - spec[2]) / (spec[3] - spec[2])))
			end
			break
		end
	end
	return out
end
local function overlay(
	character: Model,
	angles: { [string]: { number } }?,
	fade: { [string]: number }?
): ({ [string]: { number } }?, { [string]: number }?)
	local out = angles
	local weights = fade
	local swingAt = character:GetAttribute("SwingAt")
	local tool = character:FindFirstChildOfClass("Tool")
	local kind = if tool and tool:GetAttribute("Use") == "Swat" then tool:GetAttribute("Swing") or "Swat" else nil
	local set = kind and HELD[kind]
	if tool and set then
		-- the frying pan / fly swatter: its hold (eased in over 0.2 s once it's out), its swing from there and back; the
		-- waist only during the swing
		local since = heldSince[character]
		if not since or since.tool ~= tool then
			since = { tool = tool, at = os.clock() }
			heldSince[character] = since
		end
		local held = smooth((os.clock() - since.at) / 0.2)
		local age = if typeof(swingAt) == "number" and character:GetAttribute("SwingKind") == kind
			then serverNow() - swingAt
			else nil
		local swinging = age ~= nil and age >= 0 and age < set.time
		if set.gripTilt then
			-- the pan's handle tipped back in the fist while it rests (PAN_GRIP_TILT): straight by the top of the
			-- lift, tipping back as it goes onto the shoulder
			local a = age or 0
			local rest = if not swinging then 1 elseif a < 0.3 then 1 - smooth(a / 0.18) elseif a < 0.46 then 0 else smooth((a - 0.46) / 0.18)
			local fist = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
			local weld = fist and fist:FindFirstChild("RightGrip")
			if weld and weld:IsA("Weld") then
				weld.C1 = tool.Grip * CFrame.Angles(math.rad(-set.gripTilt * rest * held), 0, 0)
			end
		end
		out = out or {}
		weights = weights or {}
		for joint, turn in if swinging then keyPose(set.keys, age :: number) else set.hold do
			if joint == "RightElbow" then
				turn = { turn[1], turn[2], turn[3], ELBOW_NUDGE, 0, 0 }
			end
			out[joint] = turn
			weights[joint] = if joint == "Waist"
				then held * smooth((age :: number) / 0.08) * (1 - smooth(((age :: number) - (set.time - 0.1)) / 0.1))
				else held
		end
	end
	if character:GetAttribute("Flying") then
		-- on the magic carpet (Brice's reference, 2026-10-12): upright, legs straight out forward along the carpet,
		-- arms down at the sides
		out = out or {}
		out.Root = { 0, 0, 0 }
		out.Waist = { 0, 0, 0 }
		out.LeftHip = { 88, 0, -4 }
		out.RightHip = { 88, 0, 4 }
		out.LeftKnee = { 0, 0, 0 }
		out.RightKnee = { 0, 0, 0 }
		out.LeftShoulder = out.LeftShoulder or { 0, 0, -10 }
		out.RightShoulder = out.RightShoulder or { 0, 0, 10 }
		out.LeftElbow = out.LeftElbow or { 0, 0, 0 }
		out.RightElbow = out.RightElbow or { 0, 0, 0 }
	end
	if character:GetAttribute("Balloons") then
		out = out or {}
		out.RightShoulder = { 180, 0, 4 }
		out.RightElbow = { 0, 0, 0 }
		out.LeftShoulder = { 12, 0, -10 }
		out.LeftElbow = { 18, 0, 0 }
		out.Root = { 0, 0, 0 }
		out.Waist = { 0, 0, 0 }
		out.Neck = { 8, 0, 0 } -- (looking up a little)
		out.LeftHip = { -4, 0, -4 }
		out.RightHip = { -4, 0, 4 }
		out.LeftKnee = { -14, 0, 0 }
		out.RightKnee = { -10, 0, 0 }
		weights = nil -- (every joint a swing moves is posed outright)
	end
	local grappleAt = character:GetAttribute("GrappleAt")
	local grappleTo = character:GetAttribute("GrappleTo")
	local grappleFor = character:GetAttribute("GrappleFor")
	if typeof(grappleAt) == "number" and typeof(grappleTo) == "Vector3" and typeof(grappleFor) == "number" then
		local age = serverNow() - grappleAt
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and age >= -0.05 and age < grappleFor + 0.15 then
			-- the arm points up or down at it (the body turned to face it)
			local to = grappleTo - root.Position
			local pitch = if to.Magnitude > 0.1 then math.deg(math.asin(math.clamp(to.Unit.Y, -1, 1))) else 0
			out = out or {}
			out.RightShoulder = { math.clamp(90 + pitch, 10, 175), 0, 0 }
			out.RightElbow = { 0, 0, 0 }
			if weights then
				weights.RightShoulder = nil
				weights.RightElbow = nil
			end
		end
	end
	return out, weights
end

-- a joint's two parts and its frame on each (part1 * f1 = part0 * f0 * Transform: an AnimationConstraint's
-- attachments, a Motor6D's C0 / C1)
local function jointFrames(joint: any): (BasePart?, CFrame, BasePart?, CFrame)
	if joint:IsA("Motor6D") then
		return joint.Part0, joint.C0, joint.Part1, joint.C1
	end
	local a0, a1 = joint.Attachment0, joint.Attachment1
	if not a0 or not a1 then
		return nil, CFrame.identity, nil, CFrame.identity
	end
	return a0.Parent, a0.CFrame, a1.Parent, a1.CFrame
end

-- getting up (Brice, 2026-10-13: "should be made and repaired so its a smooth look for both the player and those
-- watching"): the server stands the body up in one step (root part upright on the ground, joints back on), so every
-- screen blends each joint from how the body lay (the limp frame before) to its pose now over Falls.StandBlend. The
-- root joint is blended in the world, from where the lower torso lay to where it stands on the root part: the body
-- rises off the ground instead of popping up. (A body with no animation playing, a noob or one just getting up,
-- ends at rest.)
local STAND_TIME = GameConfig.Falls.StandBlend

-- k of the way from a to b, turning about the same axis every frame (hint: last frame's; CFrame:Lerp takes the
-- shortest way round, and a body lying face down turns ~180 degrees to stand: the shortest way flipped sides between
-- two frames, an 80-degree jump)
local function turnLerp(a: CFrame, b: CFrame, k: number, hint: Vector3?): (CFrame, Vector3)
	local axis, angle = (a:Inverse() * b):ToAxisAngle()
	if hint and angle > math.pi / 2 and axis:Dot(hint) < 0 then
		axis, angle = -axis, 2 * math.pi - angle -- (the same turn, the other way round; a small turn's axis can wobble)
	end
	return CFrame.new(a.Position:Lerp(b.Position, k)) * a.Rotation * CFrame.fromAxisAngle(axis, angle * k), axis
end

local function standUp(character: Model, m: Moves, clock: number)
	local lay = m.standFrom :: { [string]: CFrame }
	local p = (clock - m.standStart) / STAND_TIME
	local k = smooth(p)
	local still = not animated(character)
	local wrote = posed[character]
	for name, joint in jointsOf(character) do
		if not joint.Parent then
			continue
		end
		local part0, f0, part1, f1 = jointFrames(joint)
		local lay0 = part0 and lay[part0.Name]
		local lay1 = part1 and lay[part1.Name]
		if not part0 or not part1 or not lay0 or not lay1 then
			continue
		end
		local target = if still and not (wrote and wrote[name]) then CFrame.identity else joint.Transform
		if name == "Root" or name == "RootJoint" then
			local standing = part0.CFrame * f0 * target * f1:Inverse()
			local world, axis = turnLerp(lay1, standing, k, m.standAxis)
			m.standAxis = axis
			joint.Transform = (part0.CFrame * f0):Inverse() * world * f1
		else
			joint.Transform = ((lay0 * f0):Inverse() * (lay1 * f1)):Lerp(target, k)
		end
	end
	if p >= 1 then
		m.standFrom = nil
	end
end

RunService.PreSimulation:Connect(function()
	local t = serverNow()
	local clock = os.clock()
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if not character:IsA("Model") then
			continue
		end
		local carryPose = character:GetAttribute("CarryPose")
		local carriedPose = character:GetAttribute("CarriedPose")
		local m = movesOf(character)
		if carriedPose ~= m.carried then
			m.carried = carriedPose
			m.carriedStart = clock
			m.carriedFrom = if carriedPose then {} else nil
			if carriedPose then
				m.downPredicted = -math.huge -- (held again: no set down from the last hold)
			end
		end
		-- just grabbed: the held pose blends in from the pose the body was in, with the glide into the arms (Brice: it
		-- changed to the held pose before the grab began; measured: the arms jumped 138 degrees in one frame)
		local intro = if m.carriedFrom then smooth((clock - m.carriedStart) / G.PullIn) else 1
		-- SET DOWN: the held pose eases to standing, the holder's arms back to their animation, over G.SetDown
		local outro = if (carryPose or carriedPose) and settingDown(character, m)
			then smooth((clock - m.downStart) / G.SetDown)
			else 0
		if Ragdoll.isRagdolled(character) then
			local snap = m.limp or {}
			for _, part in character:GetChildren() do
				if part:IsA("BasePart") then
					snap[part.Name] = part.CFrame
				end
			end
			m.limp = snap
			m.standFrom = nil
		elseif m.limp then
			m.standFrom = if carriedPose then nil else m.limp
			m.standStart = clock
			m.standAxis = nil
			m.limp = nil
		end
		local angles = nil
		local weights = nil
		if not Ragdoll.isRagdolled(character) then
			if carryPose then
				angles = CarryPoses.get(carryPose).Carrier(t)
			elseif carriedPose then
				angles = CarryPoses.get(carriedPose).Target(t)
			end
			if not carriedPose then
				angles, weights = moveArms(character, m, angles, clock, carryPose ~= nil)
			end
			angles, weights = overlay(character, angles, weights)
		end
		if angles then
			local joints = jointsOf(character)
			local now = {}
			for name, cf in CarryPoses.transforms(angles) do
				local joint = joints[name]
				if joint and joint.Parent then
					local w = weights and weights[name]
					if w and w < 1 then
						cf = joint.Transform:Lerp(cf, w) -- (from the animation's pose this frame)
					end
					if intro < 1 then
						local before = m.carriedFrom :: { [string]: CFrame }
						local from = before[name] or joint.Transform
						before[name] = from
						cf = from:Lerp(cf, intro)
					end
					if outro > 0 then
						cf = cf:Lerp(if carriedPose then CFrame.identity else joint.Transform, outro)
					end
					joint.Transform = cf
					now[name] = cf
				else
					recheckJoints(character)
				end
			end
			local wrote = posed[character]
			if wrote then
				local stale: { string }? = nil
				for name in wrote do
					if not now[name] then
						stale = stale or {}
						table.insert(stale :: { string }, name)
					end
				end
				if stale and not animated(character) then
					for _, name in stale do
						rest(joints[name])
					end
				end
			end
			posed[character] = now
		elseif posed[character] then
			unpose(character)
		end
		if m.standFrom then
			if carriedPose or carryPose then
				m.standFrom = nil -- (grabbed or grabbing while getting up: the carry poses take over)
			else
				standUp(character, m, clock)
			end
		end
		if not carriedPose then
			local tool = if carryPose then nil else character:FindFirstChildOfClass("Tool")
			local swatter = tool ~= nil and tool:GetAttribute("Use") == "Swat"
			if (carryPose or swatter) and not Ragdoll.isRagdolled(character) then
				-- soften the walk animation's bob and torso rock (the animator writes these joints fresh every frame;
				-- a lunge / swing / wind-up that bends the waist itself keeps its own); holding the fly swatter too, so
				-- its long handle doesn't wave its head around (GameConfig.Swatter.HoldBob)
				local soften = if carryPose then G.CarryBob else GameConfig.Swatter.HoldBob
				local joints = jointsOf(character)
				local wrote = posed[character]
				for _, name in { "Root", "Waist" } do
					local joint = joints[name]
					if joint and joint.Parent and not (wrote and wrote[name]) then
						joint.Transform = CFrame.identity:Lerp(joint.Transform, soften)
					end
				end
			end
			holdBody(character, m, clock)
		end
	end
end)

CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	jointCache[character] = nil
	jointsBuilt[character] = nil
	posed[character] = nil
	moves[character] = nil
	heldSince[character] = nil
end)

-- grab and throw: click / tap / R2 ----------------------------------------------------------------------------------
-- Brice: click to grab (both arms swing out: it grabs the nearest player close in front, or nothing), then click and
-- hold to charge a throw, let go to throw (a longer hold throws farther). Touch: tap to grab, hold the screen and let
-- go to throw (a finger that moves turns the camera instead). Gamepad: R2 the same. No keys, no prompts, no THROW
-- button. The server decides (Server/Carry). Holding the fly swatter or the grapple hook, the same click / tap / R2 uses
-- it instead (their Tools only activate from here).
local lastSwing = 0
local lastRelease = 0

local function carryingNow(): boolean
	local me = myCharacter()
	return me ~= nil and me:GetAttribute("Carrying") ~= nil
end

local function carriedNow(): boolean
	local me = myCharacter()
	return me ~= nil and me:GetAttribute("Carried") == true
end

-- the nearest player you could grab: close, not behind you (a protected one only when nobody else is there, so the
-- server can say so)
local function grabTarget(): Model?
	local me = myCharacter()
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not me or not root then
		return nil
	end
	local look = root.CFrame.LookVector
	local now = serverNow()
	-- Admin Size (Brice, 2026-10-14: "a x2 person can grab a .5 person without affecting how a 1.0 would grab"): a big
	-- body's arms reach farther (the range grows with you, never shrinks), and roots are compared as if both stood on
	-- the same floor (a root sits ~3 studs x its scale up), so a tall root high above a small one isn't "too far"
	local myScale = me:GetScale()
	local range = G.GrabRange * math.max(1, myScale)
	local best, bestDistance = nil, math.huge
	local protected, protectedDistance = nil, math.huge
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other == me or not other:IsA("Model") or Ragdoll.isRagdolled(other) then
			continue
		end
		if other:GetAttribute("Carried") or other:GetAttribute("Carrying") or other:GetAttribute("Thrown") then
			continue
		end
		local humanoid = other:FindFirstChildOfClass("Humanoid")
		local otherRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or humanoid.Health <= 0 or not otherRoot then
			continue
		end
		local offset = otherRoot.Position - root.Position + Vector3.new(0, 3 * (myScale - other:GetScale()), 0)
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local distance = offset.Magnitude
		if distance > range or (flat.Magnitude > 1 and flat.Unit:Dot(look) < -0.3) then
			continue
		end
		if (other:GetAttribute("ProtectedUntil") or 0) > now or other:FindFirstChildOfClass("ForceField") then
			if distance < protectedDistance then
				protected, protectedDistance = other, distance
			end
		elseif distance < bestDistance then
			best, bestDistance = other, distance
		end
	end
	return best or protected
end

local function grabSwing()
	local me = myCharacter()
	local humanoid = me and me:FindFirstChildOfClass("Humanoid")
	if not me or not humanoid or humanoid.Health <= 0 or carriedNow() or carryingNow() then
		return
	end
	if Ragdoll.isRagdolled(me) then
		-- limp: only a held grapple works, to save yourself (Brice, 2026-10-14; Items.local fires it at walls / floors)
		local held = me:FindFirstChildOfClass("Tool")
		if held and held:GetAttribute("Use") == "Grapple" then
			held:Activate()
		end
		return
	end
	-- holding an item: the fly swatter always slaps; the grapple hook grabs someone close, else fires (Items.local.luau);
	-- no grabbing on the magic carpet (Brice, 2026-10-13: "when riding the carpet make it where you cant grab someone",
	-- but you can hold and throw someone you already had: press() throws before this)
	local tool = me:FindFirstChildOfClass("Tool")
	local use = tool and tool:GetAttribute("Use")
	if use == "Swat" or (use == "Grapple" and not grabTarget()) then
		(tool :: Tool):Activate()
		return
	end
	if me:GetAttribute("Balloons") or (tool and not tool:GetAttribute("CanGrab")) then
		return -- (hands full: floating on balloons, or holding something else)
	end
	if os.clock() - lastSwing < G.SwingCooldown then
		return
	end
	lastSwing = os.clock()
	predictGrab(me)
	grabRemote:FireServer(grabTarget())
end

-- a press: grab, or (holding someone) start charging a throw
local function press()
	if carriedNow() then
		return
	end
	local me = myCharacter()
	if me and settingDown(me, movesOf(me)) then
		return -- (setting them down)
	end
	if carryingNow() then
		if os.clock() - lastRelease > 0.4 then -- (not right after a throw, before the server has let go)
			chargeStart = chargeStart or os.clock()
		end
	else
		grabSwing()
	end
end

-- the press ends: throw as hard as it was held
local function release()
	if not chargeStart then
		return
	end
	local power = chargeAmount()
	chargeStart = nil
	local me = myCharacter()
	if me and carryingNow() then
		lastRelease = os.clock()
		throwRemote:FireServer(power)
		predictThrow(me)
	end
end

-- SET DOWN (E / ButtonX / the phone button): the server stands them in front of you, not limp (Server/Carry.setDown).
-- The glide starts on your screen on the key press (Brice, 2026-10-15: it "doesnt feel very responsive": it waited a
-- whole round trip for the server's SetDownAt): toward where the server will stand them (Server/Carry standSpot:
-- SetDownAhead in front of you, facing you, feet on your ground; the carry pose's hip raise taken back off), until
-- the server's Down arrives and the glide carries on to it
local function predictSetDown(me: Model)
	local weld = carryWeld(me)
	local part0 = weld and weld.Part0
	local targetRoot = weld and weld.Part1
	local target = targetRoot and targetRoot.Parent
	local myRoot = me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not weld or not part0 or not targetRoot or not target or not target:IsA("Model") or not myRoot then
		return
	end
	local myHumanoid = me:FindFirstChildOfClass("Humanoid")
	local targetHumanoid = target:FindFirstChildOfClass("Humanoid")
	local raise = (CarryPoses.get(me:GetAttribute("CarryPose")).CarrierHip or 0) * me:GetScale()
	local hip = (if myHumanoid then myHumanoid.HipHeight else 2) - raise
	local ground = myRoot.Position.Y - (hip + myRoot.Size.Y / 2)
	local y = ground + (if targetHumanoid then targetHumanoid.HipHeight else 2) + targetRoot.Size.Y / 2
	local spot = myRoot.CFrame * CFrame.new(0, 0, -G.SetDownAhead * me:GetScale())
	local at = Vector3.new(spot.Position.X, y, spot.Position.Z)
	local stand = CFrame.lookAt(at, Vector3.new(myRoot.Position.X, y, myRoot.Position.Z))
	local clock = os.clock()
	local m = movesOf(me)
	m.predictDown = part0.CFrame:ToObjectSpace(stand)
	m.downStart, m.downPredicted = clock, clock
	local tm = movesOf(target)
	tm.downStart, tm.downPredicted = clock, clock
end

local function setDown()
	local me = myCharacter()
	if not me or not carryingNow() or settingDown(me, movesOf(me)) then
		return
	end
	chargeStart = nil -- (no throw after it)
	setDownRemote:FireServer()
	predictSetDown(me)
end

-- a click / tap on something clickable (an outfit podium's BUY: a ClickDetector in reach) isn't a grab swing
local function onClickable(screen: Vector3): boolean
	local me = myCharacter()
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not me or not root then
		return false
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { me }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	local node: Instance? = hit and hit.Instance
	while hit and node and node ~= workspace do
		local detector = node:FindFirstChildOfClass("ClickDetector")
		if detector then
			return (root.Position - hit.Position).Magnitude <= detector.MaxActivationDistance
		end
		node = node.Parent
	end
	return false
end

local TAP_MOVE = 24 -- px: a touch that moves farther is a camera drag, not a grab / throw
local TAP_TIME = 0.35 -- s: a longer touch isn't a tap
local touch: { input: InputObject, start: Vector3, at: number, moved: boolean }? = nil

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return -- a button, the thumbstick, chat...
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if carryingNow() or not onClickable(input.Position) then
			press()
		end
	elseif input.UserInputType == Enum.UserInputType.Touch and not touch then
		touch = { input = input, start = input.Position, at = os.clock(), moved = false }
		if carryingNow() then
			press()
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	local t = touch
	if t and input == t.input and not t.moved and (input.Position - t.start).Magnitude > TAP_MOVE then
		t.moved = true
		chargeStart = nil -- turning the camera, not throwing
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		release()
	elseif touch and input == touch.input then
		local t = touch
		touch = nil
		if chargeStart then
			release()
		elseif not t.moved and os.clock() - t.at < TAP_TIME and not carryingNow() and not onClickable(t.start) then
			grabSwing()
		end
	end
end)

ContextActionService:BindAction("TrollAction", function(_, state)
	if state == Enum.UserInputState.Begin then
		press()
	elseif state == Enum.UserInputState.End then
		release()
	elseif state == Enum.UserInputState.Cancel then
		chargeStart = nil
	end
	return Enum.ContextActionResult.Sink
end, false, G.ActionPad)

-- bottom middle ------------------------------------------------------------------------------------------------------
-- While you hold someone: how long you can keep them (only the holder sees it: Brice) and, on phones, SET DOWN. While
-- you're held: ESCAPE (Shared/ShopItems Escape, R$ 8), and no reset button.
-- Lying limp: once the body has rested (Ragdoll GetUpDelay), how to get up (jump: Ragdoll.startClient sends it).
local holder = Instance.new("Frame")
holder.Name = "TrollHolder"
holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(0.5, 1)
holder.Position = UDim2.new(0.5, 0, 1, -18)
holder.Size = UDim2.fromOffset(300, 150)
holder.Parent = app.Gui
local holderScale = Instance.new("UIScale")
holderScale.Parent = holder

local timerLabel = app:Label(holder, {
	Text = "",
	TextScaled = true,
	Alignment = Enum.TextXAlignment.Center,
	Color = Color3.fromRGB(255, 255, 255),
	Position = UDim2.fromOffset(0, 66),
	Size = UDim2.new(1, 0, 0, 44),
	Visible = false,
})
local padHint = app:Label(holder, {
	Text = "Press X",
	TextScaled = true,
	Alignment = Enum.TextXAlignment.Center,
	Color = Color3.fromRGB(110, 235, 90),
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 40),
	Visible = false,
})
local getUpHint = app:Label(holder, {
	Text = "",
	TextScaled = true,
	Alignment = Enum.TextXAlignment.Center,
	Color = Color3.fromRGB(255, 255, 255),
	Position = UDim2.fromOffset(0, 100),
	Size = UDim2.new(1, 0, 0, 44),
	Visible = false,
})
-- ESCAPE and SET DOWN: Shared/StudUI's studded wide buttons, like every other button (Brice, 2026-10-14: "make this
-- button have studs like all other ui"), in the Shop's red / green. 300 x 104: a thumb-sized target on phones.
local BUTTON_SIZE = Vector2.new(300, 104)
local function bottomButton(name: string, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = StudUI.bar({ Name = name, Color = color, Text = text, Aspect = BUTTON_SIZE.X / BUTTON_SIZE.Y, OnClick = onClick })
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, 0)
	b.Size = UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y)
	b.Visible = false
	b.Parent = holder
	return b
end
-- escapes you already have: one button says how many, not the price (Brice, 2026-10-15: with the price on it "they
-- wont know they have any"); the server spends one of them first (Server/Carry). None: two buttons the same size
-- side by side (Brice, 2026-10-19), ESCAPE R$ (this player's price: Shared/Prices) | ESCAPE n $Trolls (remote
-- Escape("Cash"), grey while you can't afford it).
local HALF = Vector2.new(270, BUTTON_SIZE.Y)
local HALF_GAP = 12
local GOLD = Color3.fromRGB(255, 176, 32)
local escapeButton = bottomButton("Escape", "ESCAPE", Color3.fromRGB(235, 70, 70), function()
	escapeRemote:FireServer()
end)
local function halfButton(name: string, color: Color3, side: number, onClick: () -> ()): TextButton
	local b = StudUI.bar({ Name = name, Color = color, Text = "", Aspect = HALF.X / HALF.Y, OnClick = onClick })
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, side * (HALF.X + HALF_GAP) / 2, 1, 0)
	b.Size = UDim2.fromOffset(HALF.X, HALF.Y)
	b.Visible = false
	b.Parent = holder
	return b
end
local escapeRobux = halfButton("EscapeRobux", Color3.fromRGB(235, 70, 70), -1, function()
	escapeRemote:FireServer()
end)
local escapeCash: TextButton
local cashColor: Color3? = nil
local function cashButtonFor(color: Color3)
	if escapeCash and cashColor == color then
		return
	end
	local visible = escapeCash ~= nil and escapeCash.Visible
	if escapeCash then
		escapeCash:Destroy()
	end
	cashColor = color
	escapeCash = halfButton("EscapeCash", color, 1, function()
		escapeRemote:FireServer("Cash")
	end)
	escapeCash.Visible = visible
end
cashButtonFor(GOLD)
local escapeShown = false
local function labelOf(b: TextButton): TextLabel?
	return (b :: any).Body.Face:FindFirstChild("Label") :: TextLabel?
end
local function showEscape()
	local have = player:GetAttribute("Escapes") or 0
	local cost = GameConfig.Trolls.EscapeCash
	cashButtonFor(if (player:GetAttribute("Cash") or 0) >= cost then GOLD else Color3.fromRGB(150, 156, 168))
	local one, robux, cash = labelOf(escapeButton), labelOf(escapeRobux), labelOf(escapeCash)
	if one then
		one.Text = "ESCAPE (" .. have .. ")"
	end
	if robux then
		robux.Text = "ESCAPE\nR$ " .. Prices.text("Escape") -- (two lines each: both halves read alike)
	end
	if cash then
		cash.Text = "ESCAPE\n" .. Money.text(cost)
	end
	escapeButton.Visible = escapeShown and have > 0
	escapeRobux.Visible = escapeShown and have <= 0
	escapeCash.Visible = escapeShown and have <= 0
end
player:GetAttributeChangedSignal("Escapes"):Connect(showEscape)
player:GetAttributeChangedSignal("Cash"):Connect(showEscape)
Prices.watch(showEscape)
showEscape()
-- phones: SET DOWN while you hold someone (keyboard E, gamepad G.SetDownPad: no button on screen)
local setDownButton = bottomButton("SetDown", "SET DOWN", Color3.fromRGB(53, 199, 89), setDown)

local setDownBound = false
local function bindSetDown(on: boolean)
	if on == setDownBound then
		return
	end
	setDownBound = on
	-- (E is also the prompts' key: while you hold someone the prompts are off for you, so E only sets them down)
	ProximityPromptService.Enabled = not on
	if on then
		ContextActionService:BindActionAtPriority("TrollSetDown", function(_, state)
			if state == Enum.UserInputState.Begin then
				setDown()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.E, G.SetDownPad)
	else
		ContextActionService:UnbindAction("TrollSetDown")
	end
end

-- the throw tip: a pop-up at the top (StudUI.toast) for a few seconds when you pick someone up, your first TIP_TIMES
-- holds each visit (Brice, 2026-10-14: it sat under the hotbar; "a notification at the top that disappears after
-- shown"; then pop-ups "just like our buttons ... aside from the shadow")
local TIP_TIMES = 3
local TIP_SHOW = 3.5
local tipsShown = 0
local dismissTip: (() -> ())? = nil

local escapeBound = false
local function bindEscape(on: boolean)
	if on == escapeBound then
		return
	end
	escapeBound = on
	if on then
		ContextActionService:BindAction("TrollEscape", function(_, state)
			if state == Enum.UserInputState.Begin then
				escapeRemote:FireServer()
			end
			return Enum.ContextActionResult.Sink
		end, false, G.EscapePad)
	else
		ContextActionService:UnbindAction("TrollEscape")
	end
end

-- Brice: while you're held you can't reset to get out (pay or wait)
local resetAllowed = true
local function allowReset(on: boolean)
	if on ~= resetAllowed and pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", on) then
		resetAllowed = on -- (SetCore fails until Roblox's scripts are ready: tried again next frame)
	end
end

local function throwText(): string
	local kind = UI.Style.inputKind()
	if kind == "gamepad" then
		return "Hold R2, let go to throw\nPress X to set down"
	elseif kind == "touch" then
		return "Hold the screen, let go to throw\nSET DOWN puts them on their feet"
	end
	return "Hold click, let go to throw\nPress E to set down"
end

-- the tip appears (just picked someone up) and goes after TIP_SHOW, or at once when you stop holding
local function showTip()
	if tipsShown >= TIP_TIMES then
		return
	end
	tipsShown += 1
	dismissTip = StudUI.toast(throwText(), { Color = StudUI.TOAST_GREEN, Duration = TIP_SHOW })
end
local function hideTip()
	if dismissTip then
		dismissTip()
		dismissTip = nil
	end
end

local function getUpText(): string
	local kind = UI.Style.inputKind()
	if kind == "gamepad" then
		return "Press A to get up"
	elseif kind == "touch" then
		return "Tap jump to get up"
	end
	return "Press Space to get up"
end

local function heldBody(me: Model): Model?
	local name = me:GetAttribute("Carrying")
	for _, c in CollectionService:GetTagged("TrollCharacter") do
		if c.Name == name and c:GetAttribute("Carried") then
			return c
		end
	end
	return nil
end

local wasCarrying = false
local function refresh()
	local me = myCharacter()
	local carried = carriedNow()
	local carrying = carryingNow()
	if carried or not carrying then
		chargeStart = nil
	end
	allowReset(not carried)
	bindEscape(carried)
	escapeShown = carried
	showEscape()
	local downing = me ~= nil and me:GetAttribute("SetDownAt") ~= nil
	bindSetDown(carrying and not downing)
	setDownButton.Visible = carrying and not downing and UI.Style.inputKind() == "touch"
	if carrying ~= wasCarrying then
		wasCarrying = carrying
		if carrying then
			showTip()
		else
			hideTip()
		end
	end
	padHint.Visible = carried and UI.Style.inputKind() == "gamepad"
	local target = if me and carrying then heldBody(me) else nil
	local untilTime = target and target:GetAttribute("CarriedUntil")
	if untilTime then
		local left = math.max(0, math.ceil(untilTime - serverNow()))
		timerLabel.Text = string.format("%d:%02d", left // 60, left % 60)
	end
	timerLabel.Visible = untilTime ~= nil
	timerLabel.Position = UDim2.fromOffset(0, if setDownButton.Visible then 0 else 66)
	local canGetUp = me ~= nil and Ragdoll.isRagdolled(me) and me:GetAttribute("CanGetUp") == true
	if canGetUp then
		getUpHint.Text = getUpText()
	end
	getUpHint.Visible = canGetUp
end

local function layout()
	local size = app.Gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local phone = math.min(size.X, size.Y) < 600
	local fit = math.clamp(math.min(size.X / 1100, size.Y / 640), 0.55, 1.3)
	holderScale.Scale = if phone then fit * 0.62 else fit * 1.0 -- (PC 0.8 until Brice, 2026-10-19: a quarter bigger)
	-- (above Roblox's hotbar: held items live there)
	holder.Position = if phone then UDim2.new(0.5, 0, 1, -66) else UDim2.new(0.5, 0, 1, -86)
end
app.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

RunService.Heartbeat:Connect(refresh)

-- aim line: while you carry someone, a plain see-through line shows where the throw flies (Shared/ThrowPath, the
-- server's formula: toward where your character faces) and grows while you charge; it stops where the body would land
local aimStart = Instance.new("Attachment")
aimStart.Name = "ThrowAimStart"
aimStart.Parent = workspace.Terrain
local aimEnd = Instance.new("Attachment")
aimEnd.Name = "ThrowAimEnd"
aimEnd.Parent = workspace.Terrain
local aimLine = Instance.new("Beam")
aimLine.Name = "ThrowAim"
aimLine.Attachment0 = aimStart
aimLine.Attachment1 = aimEnd
aimLine.Color = ColorSequence.new(Color3.new(1, 1, 1))
aimLine.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.06, T.AimTransparency),
	NumberSequenceKeypoint.new(1, T.AimTransparency),
})
aimLine.Width0 = T.AimWidth
aimLine.Width1 = T.AimWidth
aimLine.FaceCamera = true
aimLine.LightInfluence = 0
aimLine.Segments = 40
aimLine.Enabled = false
aimLine.Parent = workspace.Terrain
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local AIM_STEP = 0.04

-- an attachment frame at `pos` whose axis points along `dir` (a beam curves along its attachments' axes)
local function along(pos: Vector3, dir: Vector3): CFrame
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
	local side = d:Cross(if math.abs(d.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis).Unit
	return CFrame.fromMatrix(pos, d, side)
end

RunService.RenderStepped:Connect(function()
	local me = myCharacter()
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not me
		or not root
		or not carryingNow()
		or me:GetAttribute("SetDownAt") ~= nil -- (setting them down: no throw coming)
		or Ragdoll.isRagdolled(me)
		or swinging(movesOf(me), os.clock())
		or player:GetAttribute("SettingAim") == false -- (Settings: aim line off)
	then
		aimLine.Enabled = false
		return
	end
	-- from where the body leaves your hands (the end of the throw swing)
	local weld = carryWeld(me)
	local hold = weld and weld:GetAttribute("Hold")
	local start = root.Position + Vector3.new(0, 2, 0)
	if weld and weld.Part0 and typeof(hold) == "CFrame" then
		start = (weld.Part0.CFrame * CFrame.new(T.SwingMove * me:GetScale()) * hold).Position
	end
	local velocity = ThrowPath.velocity(root.CFrame.LookVector, chargeAmount(), root.AssemblyLinearVelocity, ThrowPath.strength(player))
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	local ignore: { Instance } = { me }
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other:GetAttribute("Carried") then
			table.insert(ignore, other) -- the body in your arms
		end
	end
	aimParams.FilterDescendantsInstances = ignore
	local landAt = T.AimTime
	local last = start
	local t = 0
	while t < T.AimTime do
		local nextT = math.min(t + AIM_STEP, T.AimTime)
		local point = start + velocity * nextT + 0.5 * gravity * nextT * nextT
		local hit = workspace:Raycast(last, point - last, aimParams)
		if hit then
			local share = (hit.Position - last).Magnitude / math.max((point - last).Magnitude, 1e-3)
			landAt = t + (nextT - t) * share
			break
		end
		last = point
		t = nextT
	end
	-- the flight is a parabola: one beam draws it exactly as a curve between its start and its end
	local endVelocity = velocity + gravity * landAt
	aimStart.WorldCFrame = along(start, velocity)
	aimEnd.WorldCFrame = along(start + velocity * landAt + 0.5 * gravity * landAt * landAt, endVelocity)
	aimLine.CurveSize0 = velocity.Magnitude * landAt / 3
	aimLine.CurveSize1 = endVelocity.Magnitude * landAt / 3
	aimLine.Enabled = true
end)

-- Trolls counts above heads ------------------------------------------------------------------------------------
local counters: { [Model]: BillboardGui } = {}

local function tierColor(n: number): Color3
	if n >= 500 then
		return Color3.fromHSV((os.clock() * 0.25) % 1, 0.6, 1)
	elseif n >= 100 then
		return Color3.fromRGB(205, 140, 255)
	elseif n >= 50 then
		return Color3.fromRGB(110, 190, 255)
	elseif n >= 10 then
		return Color3.fromRGB(120, 240, 120)
	end
	return Color3.fromRGB(255, 255, 255)
end

local function addCounter(character: Instance)
	if not character:IsA("Model") or counters[character] then
		return
	end
	local owner = Players:GetPlayerFromCharacter(character)
	if not owner then
		return
	end
	local head = character:WaitForChild("Head", 10)
	if not head or not character.Parent then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TrollCount"
	gui.Adornee = head
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(4.4, 0.9)
	-- (StudsOffset: straight up on screen; the head's own up (StudsOffsetWorldSpace) slid the tags sideways while the
	-- body lay limp)
	gui.StudsOffset = Vector3.new(0, 2.85, 0)
	gui.MaxDistance = 90
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	label.Parent = gui
	-- Trolls this life (Server/Trolls.luau; Brice: nothing at 0, "1 Troll" once you've killed someone, back to 0 when
	-- you die)
	local function update()
		local n = owner:GetAttribute("Trolls") or 0
		label.Text = n .. (if n == 1 then " Troll" else " Trolls")
		label.TextColor3 = tierColor(n)
		gui.Enabled = n > 0
	end
	update()
	local conn = owner:GetAttributeChangedSignal("Trolls"):Connect(update)
	-- the bounty, above the Trolls count (Brice, 2026-10-20: in dollars; Server/Trolls sets attribute Bounty)
	local wanted = Instance.new("BillboardGui")
	wanted.Name = "BountyTag"
	wanted.Adornee = head
	wanted.LightInfluence = 0
	wanted.Size = UDim2.fromScale(4.4, 0.9)
	wanted.StudsOffset = Vector3.new(0, 3.75, 0)
	wanted.MaxDistance = 90
	wanted.ResetOnSpawn = false
	local price = Instance.new("TextLabel")
	price.BackgroundTransparency = 1
	price.Size = UDim2.fromScale(1, 1)
	price.Font = Enum.Font.FredokaOne
	price.TextScaled = true
	price.TextColor3 = Color3.fromRGB(255, 205, 50)
	price.TextStrokeTransparency = 0
	price.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	price.Parent = wanted
	-- the Admin pass's rainbow ADMIN tag, above the Trolls count (and the bounty) (Brice, 2026-10-14; Server/Admin.server.luau)
	local tag = Instance.new("BillboardGui")
	tag.Name = "AdminTag"
	tag.Adornee = head
	tag.LightInfluence = 0
	tag.Size = UDim2.fromScale(3.4, 0.8)
	tag.StudsOffset = Vector3.new(0, 3.75, 0)
	tag.MaxDistance = 90
	tag.ResetOnSpawn = false
	local word = Instance.new("TextLabel")
	word.BackgroundTransparency = 1
	word.Size = UDim2.fromScale(1, 1)
	word.Font = Enum.Font.FredokaOne
	word.TextScaled = true
	word.Text = "ADMIN"
	word.TextColor3 = Color3.new(1, 1, 1)
	word.TextStrokeTransparency = 0
	word.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	word.Parent = tag
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 90)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 170, 40)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 235, 60)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 225, 110)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 100, 255)),
	})
	rainbow.Offset = Vector2.new(-0.5, 0)
	rainbow.Parent = word
	TweenService:Create(rainbow, TweenInfo.new(1.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), { Offset = Vector2.new(0.5, 0) }):Play()
	local function admin()
		tag.Enabled = owner:GetAttribute("OwnsAdmin") == true
	end
	admin()
	local adminConn = owner:GetAttributeChangedSignal("OwnsAdmin"):Connect(admin)
	local function bounty()
		local units = owner:GetAttribute("Bounty") or 0
		price.Text = "BOUNTY " .. Money.text(units)
		wanted.Enabled = units > 0
		tag.StudsOffset = Vector3.new(0, if units > 0 then 4.65 else 3.75, 0)
	end
	bounty()
	local bountyConn = owner:GetAttributeChangedSignal("Bounty"):Connect(bounty)
	-- trying on an outfit with its own head swaps the Head part: follow the new one (pinned to the old, destroyed head
	-- the count floated at the map's middle, Brice's screenshot 2026-10-14)
	local function follow(child: Instance)
		if child.Name == "Head" then
			local now = character:FindFirstChild("Head")
			gui.Adornee = now
			tag.Adornee = now
			wanted.Adornee = now
		end
	end
	local addedConn = character.ChildAdded:Connect(follow)
	local removedConn = character.ChildRemoved:Connect(follow)
	-- (and gone with the body: a count left over from your last life must never float on after you respawn)
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) and counters[character] == gui then
			counters[character] = nil
			gui:Destroy()
		end
	end)
	tag.Parent = playerGui
	wanted.Parent = playerGui
	gui.Destroying:Connect(function()
		conn:Disconnect()
		adminConn:Disconnect()
		bountyConn:Disconnect()
		wanted:Destroy()
		addedConn:Disconnect()
		removedConn:Disconnect()
		tag:Destroy()
	end)
	gui.Parent = playerGui
	counters[character] = gui
end

-- PAYBACK: whoever just trolled you, marked on your screen only, until the window ends (Server/Trolls: remote
-- Payback(by, untilServerTime), nil = gone; Brice, 2026-10-20: "only the victim sees"). Seen through walls and from
-- anywhere so you can hunt them down; follows them when they respawn. (`by` may be a Model: Studio's test noob)
local payback: { gui: BillboardGui, conn: RBXScriptConnection?, untilTime: number }? = nil

local function clearPayback()
	if payback then
		if payback.conn then
			payback.conn:Disconnect()
		end
		payback.gui:Destroy()
		payback = nil
	end
end

local function markPayback(by: Instance?, untilTime: number?)
	clearPayback()
	if not by or typeof(untilTime) ~= "number" or not (by:IsA("Player") or by:IsA("Model")) then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PaybackMark"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(190, 72)
	gui.StudsOffset = Vector3.new(0, 4.3, 0)
	gui.MaxDistance = math.huge
	gui.ResetOnSpawn = false
	local word = Instance.new("TextLabel")
	word.BackgroundTransparency = 1
	word.Size = UDim2.fromScale(1, 0.6)
	word.Font = Enum.Font.FredokaOne
	word.TextScaled = true
	word.Text = "PAYBACK"
	word.TextColor3 = Color3.fromRGB(255, 70, 70)
	word.TextStrokeTransparency = 0
	word.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	word.Parent = gui
	local sub = word:Clone()
	sub.Position = UDim2.fromScale(0, 0.6)
	sub.Size = UDim2.fromScale(1, 0.4)
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.Parent = gui
	local mark = { gui = gui, conn = nil :: RBXScriptConnection?, untilTime = untilTime }
	payback = mark
	local function stick(character: Instance?)
		gui.Adornee = character and character:FindFirstChild("Head") or nil
	end
	if by:IsA("Player") then
		stick(by.Character)
		mark.conn = by.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 10)
			if payback == mark then
				stick(character)
			end
		end)
	else
		stick(by)
	end
	gui.Parent = playerGui
	task.spawn(function()
		while payback == mark do
			local left = math.ceil(untilTime - serverNow())
			if left <= 0 or not by.Parent then
				clearPayback()
				break
			end
			if not gui.Adornee or not gui.Adornee.Parent then
				stick(if by:IsA("Player") then by.Character else by)
			end
			sub.Text = "+" .. Money.text(GameConfig.Trolls.CashPayback) .. "  " .. left .. "s"
			task.wait(0.25)
		end
	end)
end
paybackRemote.OnClientEvent:Connect(markPayback)

-- the Admin pass's [ADMIN] tag in front of its owner's chat messages, in rainbow letters
local RAINBOW = { "#ff465a", "#ffaa28", "#ffeb3c", "#50e16e", "#3ca0ff" }
local adminPrefix = ""
for i, letter in { "A", "D", "M", "I", "N" } do
	adminPrefix ..= string.format('<font color="%s">%s</font>', RAINBOW[i], letter)
end
TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local source = message.TextSource
	local speaker = source and Players:GetPlayerByUserId(source.UserId)
	if speaker and speaker:GetAttribute("OwnsAdmin") == true then
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = "[" .. adminPrefix .. "] " .. message.PrefixText
		return properties
	end
	return nil
end

CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(function(character)
	task.spawn(addCounter, character)
end)
CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	local gui = counters[character]
	if gui then
		gui:Destroy()
		counters[character] = nil
	end
end)
for _, character in CollectionService:GetTagged("TrollCharacter") do
	task.spawn(addCounter, character)
end

-- pop-ups: YEET, SUPER THROW, BONK + stars, OOF, ESCAPED + locks -------------------------------------------------
local function headOf(character: Instance): BasePart?
	local head = character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local function popText(character: Instance, text: string, color: Color3, size: number)
	local head = headOf(character)
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TrollPop"
	gui.Adornee = head
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(size, size * 0.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
	gui.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	label.Rotation = math.random(-12, 12)
	label.Parent = gui
	gui.Parent = playerGui
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.2, function()
		gui:Destroy()
	end)
end

local stars: { [Instance]: { gui: BillboardGui, labels: { TextLabel }, untilTime: number } } = {}

local function addStars(character: Instance)
	local head = headOf(character)
	if not head then
		return
	end
	local existing = stars[character]
	if existing then
		existing.untilTime = os.clock() + 2.6
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BonkStars"
	gui.Adornee = head
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(4, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.1, 0)
	local labels = {}
	for i = 1, 5 do
		local star = Instance.new("TextLabel")
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromScale(0.22, 0.44)
		star.Font = Enum.Font.FredokaOne
		star.TextScaled = true
		star.Text = "★"
		star.TextColor3 = Color3.fromRGB(255, 225, 60)
		star.TextStrokeTransparency = 0
		star.TextStrokeColor3 = Color3.fromRGB(120, 80, 0)
		star.Parent = gui
		labels[i] = star
	end
	gui.Parent = playerGui
	stars[character] = { gui = gui, labels = labels, untilTime = os.clock() + 2.6 }
end

-- after an Escape: little locks pop out around them while nobody can grab them (G.EscapeProtection)
local locking: { [Instance]: number } = {}

local function popLock(root: BasePart)
	local angle = math.random() * math.pi * 2
	local from = Vector3.new(math.cos(angle) * 1.6, math.random() * 3 - 1, math.sin(angle) * 1.6)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EscapeLock"
	gui.Adornee = root
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Size = UDim2.fromScale(0, 0)
	gui.StudsOffsetWorldSpace = from
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = StudUI.Icons.Lock -- (Brice: the emoji was too blurry)
	label.Rotation = math.random(-20, 20)
	label.Parent = gui
	gui.Parent = playerGui
	local size = 0.9 + math.random() * 0.5
	TweenService:Create(gui, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(size, size),
	}):Play()
	TweenService:Create(gui, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffsetWorldSpace = Vector3.new(from.X * 1.8, from.Y + 1.5, from.Z * 1.8),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55), {
		ImageTransparency = 1,
	}):Play()
	task.delay(0.95, function()
		gui:Destroy()
	end)
end

local function addLocks(character: Instance)
	local running = locking[character] ~= nil
	locking[character] = os.clock() + G.EscapeProtection
	if running then
		return
	end
	task.spawn(function()
		while character.Parent and os.clock() < (locking[character] or 0) do
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				popLock(root)
			end
			task.wait(0.22)
		end
		locking[character] = nil
	end)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for character, s in stars do
		if t > s.untilTime or not character.Parent then
			s.gui:Destroy()
			stars[character] = nil
		else
			for i, star in s.labels do
				local a = t * 5 + i * (math.pi * 2 / #s.labels)
				star.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.38, 0.5 + math.sin(a) * 0.18)
				star.ZIndex = if math.sin(a) > 0 then 2 else 1
			end
		end
	end
end)

local YEETS = { "YEET!", "BYE!", "WHEEE!", "SEE YA!", "YEET!" }

-- a ring that grows and fades where the hammer lands
local function shockwave(character: Instance)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local ring = Instance.new("Part")
	ring.Name = "Shockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(140, 180, 255)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(torso.Position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, 22, 22),
		Transparency = 1,
	}):Play()
	task.delay(0.5, function()
		ring:Destroy()
	end)
end

-- a white flash and a camera shake (Ragdoll Everyone)
-- (its own screen layer over Roblox's top bar too: in app.Gui it left the top 58 px unflashed, Brice saw the bar)
local flashGui = Instance.new("ScreenGui")
flashGui.Name = "TrollFlash"
flashGui.IgnoreGuiInset = true
flashGui.ResetOnSpawn = false
flashGui.DisplayOrder = 30
flashGui.Parent = player:WaitForChild("PlayerGui")
local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Size = UDim2.fromScale(1, 1)
flash.Parent = flashGui
-- (the nuke: Brice, 2026-10-14, "more dramatic": a full white flash fading over 1.2 s, and a hard shake that rattles
-- and tilts the view for 1.8 s, dying away; it was 0.15 / 0.6 s and 0.6 studs for 0.6 s)
local SHAKE_TIME = 1.8
local function boom()
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	local camera = workspace.CurrentCamera
	local started = os.clock()
	local name = "TrollShake"
	RunService:UnbindFromRenderStep(name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local age = os.clock() - started
		if age > SHAKE_TIME then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local fade = (1 - age / SHAKE_TIME) ^ 2
		local move, turn = 2.4 * fade, math.rad(2.5) * fade
		camera.CFrame *= CFrame.new((math.random() - 0.5) * move, (math.random() - 0.5) * move, 0)
			* CFrame.Angles((math.random() - 0.5) * turn, (math.random() - 0.5) * turn, (math.random() - 0.5) * turn)
	end)
end

fxRemote.OnClientEvent:Connect(function(kind: string, character: Instance, text: string?)
	if kind == "Boom" then
		boom()
		return
	end
	if typeof(character) ~= "Instance" then
		return
	end
	if kind == "Hit" then
		popText(character, if typeof(text) == "string" then text else "SLAP!", Color3.fromRGB(255, 235, 120), 5)
	elseif kind == "Hammer" then
		popText(character, if typeof(text) == "string" then text else "BANNED!", Color3.fromRGB(255, 80, 80), 8)
		shockwave(character)
		addStars(character)
	elseif kind == "Throw" then
		popText(character, YEETS[math.random(#YEETS)], Color3.fromRGB(255, 255, 255), 5)
	elseif kind == "SuperThrow" then
		popText(character, "SUPER THROW!", Color3.fromRGB(255, 210, 60), 8)
	elseif kind == "Bonk" then
		popText(character, "BONK!", Color3.fromRGB(255, 120, 90), 5)
		addStars(character)
	elseif kind == "Knock" then
		popText(character, "OOF!", Color3.fromRGB(150, 210, 255), 4)
	elseif kind == "Escape" then
		popText(character, "ESCAPED!", Color3.fromRGB(120, 255, 140), 6)
		addLocks(character)
	elseif kind == "Grab" then
		popText(character, "GOTCHA!", Color3.fromRGB(255, 170, 230), 4.5)
	elseif kind == "Burn" then
		popText(character, "HOT HOT HOT!", Color3.fromRGB(255, 140, 40), 6)
	end
end)
