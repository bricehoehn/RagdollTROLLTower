-- Every item a player can hold (Tools). The server builds the tools (Server/ItemTools) and decides who owns what
-- (Server/Items); clients read these numbers for flying, grappling and floating. Units: studs, seconds, studs/s.
local Items = {}

-- hotbar order
Items.Order = {
	"Slap",
	"Fire Slap",
	"Ban Hammer",
	"Speed Coil",
	"Jump Coil",
	"Rainbow Coil",
	"Grapple Hook",
	"Rainbow Carpet",
	"Golden Carpet",
	"Balloons",
}

Items.List = {
	-- hits: a slap ragdolls whoever is in front of you and knocks them away (Power forward, Up upward)
	Slap = { Kind = "Hit", Power = 55, Up = 35, Cooldown = 0.8, Range = 7, Pop = "SLAP!" },
	["Fire Slap"] = { Kind = "Hit", Power = 80, Up = 45, Cooldown = 1, Range = 7.5, Fire = true, Pop = "FIRE SLAP!" },
	["Ban Hammer"] = { Kind = "Hit", Power = 125, Up = 90, Cooldown = 2, Range = 9, Pop = "BANNED!", Big = true },

	-- coils: held = faster and / or higher jumps
	["Speed Coil"] = { Kind = "Coil", WalkSpeed = 30 },
	["Jump Coil"] = { Kind = "Coil", JumpHeight = 18 },
	["Rainbow Coil"] = { Kind = "Coil", WalkSpeed = 25, JumpHeight = 14 },

	-- click / tap a surface: a rope pulls you there
	["Grapple Hook"] = { Kind = "Grapple", Range = 150, Speed = 110, Cooldown = 0.6, MaxTime = 2 },

	-- fly: move where the camera looks, jump to rise
	["Rainbow Carpet"] = { Kind = "Carpet", Speed = 48 },
	["Golden Carpet"] = { Kind = "Carpet", Speed = 96 }, -- "2x faster"

	-- the like & join group reward: floaty, extra-high jumps
	Balloons = { Kind = "Float", Lift = 0.55 }, -- cancels this much of gravity (jumps about 2x as high)
}

function Items.get(name: string)
	return Items.List[name]
end

return Items
