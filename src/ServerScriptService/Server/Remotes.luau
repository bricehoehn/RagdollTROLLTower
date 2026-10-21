-- Every RemoteEvent / RemoteFunction lives in ReplicatedStorage.Remotes, made here on first use.
-- Clients: ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name). Every handler validates its arguments.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = ReplicatedStorage:FindFirstChild("Remotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
end

function Remotes.event(name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing :: RemoteEvent
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

function Remotes.func(name: string): RemoteFunction
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing :: RemoteFunction
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	return remote
end

-- a short message on one player's screen: a studded pop-up at the top (Troll.local -> Shared/StudUI.toast); kind
-- "error" (red: not now / not allowed), "success" (green), else blue
function Remotes.notify(player: Player, text: string, kind: string?)
	Remotes.event("Notify"):FireClient(player, text, kind)
end

-- made up front: clients wait for these at start
for _, name in { "Notify", "Fx", "Grab", "Throw", "SetDown", "SaveSettings", "Escape", "GroupJoined", "GroupPrompt", "FallRagdoll", "UseItem", "PlaytimeSkip", "WatchAd", "Daily", "ShopBuy", "Trolled", "CashBuy", "Payback", "ThrowSelf", "Launch" } do
	Remotes.event(name)
end

return Remotes
