-- Moving and reacting map parts the server drives: vanishing tiles, sliding platforms, and server
-- ownership for every physics obstacle (spinners, hanging and sliding platforms) so all players see
-- the same motion. Bounce pads run on the client (StarterPlayerScripts/MapClient).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local MapConfig = require(script.Parent.Map.MapConfig)

local OB = MapConfig.Obstacles

local Mechanisms = {}

local function vanish(tile: BasePart)
	local busy = false
	local shown = tile.Transparency
	tile.Touched:Connect(function(hit)
		if busy or not Players:GetPlayerFromCharacter(hit.Parent) then
			return
		end
		busy = true
		task.wait(OB.VanishDelay)
		TweenService:Create(tile, TweenInfo.new(0.25), { Transparency = 0.85 }):Play()
		task.wait(0.25)
		tile.CanCollide = false
		task.wait(OB.VanishTime)
		tile.CanCollide = true
		TweenService:Create(tile, TweenInfo.new(0.3), { Transparency = shown }):Play()
		task.wait(0.3)
		busy = false
	end)
end

local function shuttle(plat: BasePart)
	local slider = plat:FindFirstChildOfClass("PrismaticConstraint")
	if not slider then
		return
	end
	local range = plat:GetAttribute("ShuttleRange") or 20
	local travel = range / slider.Speed
	task.spawn(function()
		local out = true
		while plat.Parent do
			slider.TargetPosition = if out then range else 0
			out = not out
			task.wait(travel + OB.ShuttlePause)
		end
	end)
end

function Mechanisms.Start(root: Folder)
	for _, part in CollectionService:GetTagged("ServerOwned") do
		if part:IsDescendantOf(root) and not part.Anchored then
			pcall(part.SetNetworkOwner, part, nil)
		end
	end
	for _, tile in CollectionService:GetTagged("Vanish") do
		if tile:IsDescendantOf(root) then
			vanish(tile)
		end
	end
	for _, plat in CollectionService:GetTagged("Shuttle") do
		if plat:IsDescendantOf(root) then
			shuttle(plat)
		end
	end
end

return Mechanisms
