-- Troll gameplay on the client: getting up cleanly after a ragdoll.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))

Ragdoll.startClient()
