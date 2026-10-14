-- The throw's launch velocity, one formula for the server's throw (Server/Throw) and the client's aim line: toward
-- where the thrower's character faces, as strong as the button was held (GameConfig.Throw).
local GameConfig = require(script.Parent.GameConfig)

local T = GameConfig.Throw

local ThrowPath = {}

-- seconds the button was held -> power 0..1
function ThrowPath.power(held: number): number
	return math.clamp(held / T.ChargeTime, 0, 1)
end

-- power 0..1 -> share of the farthest distance (a tap throws MinPower of it)
function ThrowPath.reach(power: number): number
	return T.MinPower + (1 - T.MinPower) * math.clamp(power, 0, 1)
end

-- how much harder `player` throws: GameConfig.Throw.PassBoost with the x2 Throw pass (player attribute
-- OwnsStrongThrow, set by Shop's pass check), else 1
function ThrowPath.strength(player: Player?): number
	return if player and player:GetAttribute("OwnsStrongThrow") == true then T.PassBoost else 1
end

-- launch velocity for a throw toward `facing` (the thrower's HumanoidRootPart look vector) at `power` 0..1. The
-- distance grows evenly with the power (distance ~ speed squared). `boost` scales it (SUPER throws); the thrower's
-- own motion carries over by half, but only along the way they face (and up / down): strafing sideways (shift lock
-- + A / D) moved the throw and its aim line off to the side (Brice, 2026-10-13: "it should only ever throw them
-- exactly where ur player is facing").
function ThrowPath.velocity(facing: Vector3, power: number, throwerVelocity: Vector3?, boost: number?): Vector3
	local flat = Vector3.new(facing.X, 0, facing.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
	local velocity = (flat * T.Speed + Vector3.new(0, T.Up, 0)) * math.sqrt(ThrowPath.reach(power)) * (boost or 1)
	if throwerVelocity then
		velocity += (flat * throwerVelocity:Dot(flat) + Vector3.new(0, throwerVelocity.Y, 0)) * 0.5
	end
	return velocity
end

return ThrowPath
