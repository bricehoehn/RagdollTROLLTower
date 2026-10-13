-- Outfit podiums on your screen (Server/Outfits.server.luau): the Try On prompt of the outfit you're wearing says
-- Take Off (player attribute TryingOn = that podium's Slot).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local shown: { [ProximityPrompt]: boolean } = {}

local function label(prompt: ProximityPrompt)
	local podium = prompt:FindFirstAncestorWhichIsA("Model")
	local slot = podium and podium:GetAttribute("Slot")
	prompt.ActionText = if slot ~= nil and slot == player:GetAttribute("TryingOn") then "Take Off" else "Try On"
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name == "TryOn" then
		shown[prompt] = true
		label(prompt)
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	shown[prompt] = nil
end)
player:GetAttributeChangedSignal("TryingOn"):Connect(function()
	for prompt in shown do
		label(prompt)
	end
end)
