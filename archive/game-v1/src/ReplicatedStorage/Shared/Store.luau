-- Game passes (bought once, kept forever) and developer products (bought again and again).
-- Brice creates each one in Creator Hub (Monetization > Passes / Developer Products) and pastes its ID here; until
-- then Id = 0: in Studio buying grants it as a free test, in the live game the button says "Coming soon".
-- Price is only the fallback label: the real price is read from Roblox once an Id is set.
local Store = {}

Store.Passes = {
	Admin = { Id = 0, Price = 1499, Name = "Admin", Admin = "Admin" },
	MiniAdmin = { Id = 0, Price = 599, Name = "Mini Admin", Admin = "MiniAdmin" },
	RainbowCarpet = { Id = 0, Price = 399, Name = "Rainbow Carpet", Item = "Rainbow Carpet" },
	GoldenCarpet = { Id = 0, Price = 39, Name = "2x Faster Golden Carpet", Item = "Golden Carpet" },
	GrappleHook = { Id = 0, Price = 299, Name = "Grapple Hook", Item = "Grapple Hook" },
	BanHammer = { Id = 0, Price = 199, Name = "Ban Hammer", Item = "Ban Hammer" },
	SpeedCoil = { Id = 0, Price = 8, Name = "Speed Coil", Item = "Speed Coil" },
	JumpCoil = { Id = 0, Price = 99, Name = "Jump Coil", Item = "Jump Coil" },
	StarterPack = { Id = 0, Price = 48, Name = "Starter Pack", Escapes = 3, Pose = "Piggyback" },
	DragAnimation = { Id = 0, Price = 99, Name = "Drag Animation", Pose = "Drag" },
	BarrelAnimation = { Id = 0, Price = 99, Name = "Barrel Animation", Pose = "Barrel" },
	OverheadAnimation = { Id = 0, Price = 99, Name = "Overhead Animation", Pose = "Overhead" },
}

Store.Products = {
	RagdollEveryone = { Id = 0, Price = 99, Name = "Ragdoll Everyone" }, -- every other player in the server flies
	Escape = { Id = 0, Price = 19, Name = "Escape", Escapes = 1 }, -- used at once if you're being carried
	SkipPlaytime = { Id = 0, Price = 16, Name = "Skip Playtime Reward" }, -- unlocks the next playtime reward now
	SkipAnimation = { Id = 0, Price = 19, Name = "Skip Animation Timer" }, -- unlocks the next timed carry pose
}

-- the Roblox group for the like & join reward (0 = no group yet: anyone can claim the Balloons)
Store.GroupId = 0

-- the pass that sells a carry pose, if any
function Store.passForPose(pose: string): string?
	for key, pass in Store.Passes do
		if pass.Pose == pose then
			return key
		end
	end
	return nil
end

return Store
