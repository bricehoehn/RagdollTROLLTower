-- Posts every saved player's playtime and Trolls to the leaderboard's store once (run it in the Server of a Studio
-- Play test, via execute_luau: from Edit, the store's writes all hung after ~300, 2026-10-15; Brice,
-- 2026-10-15: the board should show "all existing time", not only players who rejoin after it came out). Reads the
-- saves (read-only: nothing in them changes) and posts each to both lists like Server/TrollsBoard.server.luau does
-- (Playtime * 1e7 + Trolls; Trolls * 1e8 + Playtime when they have a troll; the higher of old and new kept), skipping
-- GameConfig.Board.Hidden. (The Trolls list was filled 2026-10-15 from the playtime list instead: 359 posted.) Runs in the background, within
-- the DataStore budgets (~1 save a second); progress in Workspace attribute ProbeBackfill. Done 2026-10-15 for the
-- 825 saves then (824 posted: Brice hidden); running it again is harmless (the higher value is kept).
-- Live: PlayerData_v1 -> PlaytimeBoard_v1 + TrollsBoard_v1 (Studio's own: the _Studio_v1 names).
local DataStoreService = game:GetService("DataStoreService")

local SOURCE = "PlayerData_v1"
local TARGET = "PlaytimeBoard_v1"
local TROLLS_TARGET = "TrollsBoard_v1"
local HIDDEN = { [24843474] = true }

local source = DataStoreService:GetDataStore(SOURCE)
local target = DataStoreService:GetOrderedDataStore(TARGET)
local trollsTarget = DataStoreService:GetOrderedDataStore(TROLLS_TARGET)

local function budget(kind: Enum.DataStoreRequestType)
	while DataStoreService:GetRequestBudgetForRequestType(kind) < 1 do
		task.wait(0.5)
	end
end

task.spawn(function()
	local seen, posted, failed = 0, 0, 0
	local function report(state: string)
		workspace:SetAttribute("ProbeBackfill", string.format("%s: %d saves seen, %d posted, %d failed", state, seen, posted, failed))
	end
	local ok, err = pcall(function()
		local pages = source:ListKeysAsync("u", 50)
		while true do
			for _, info in pages:GetCurrentPage() do
				seen += 1
				local key = info.KeyName
				local id = tonumber(string.match(key, "^u(%d+)$"))
				if id and not HIDDEN[id] then
					budget(Enum.DataStoreRequestType.GetAsync)
					local got, data = pcall(source.GetAsync, source, key)
					if not got then
						failed += 1
					elseif typeof(data) == "table" then
						local playtime = math.floor(tonumber(data.Playtime) or 0)
						local trolls = math.floor(tonumber(data.Trolls) or 0)
						if playtime > 0 then
							local value = math.clamp(playtime, 0, 9e8 - 1) * 1e7 + math.clamp(trolls, 0, 1e7 - 1)
							budget(Enum.DataStoreRequestType.UpdateAsync)
							local put = pcall(target.UpdateAsync, target, key, function(old)
								return if typeof(old) == "number" and old >= value then nil else value
							end)
							if trolls > 0 then
								local byTrolls = trolls * 1e8 + math.clamp(playtime, 0, 1e8 - 1)
								budget(Enum.DataStoreRequestType.UpdateAsync)
								put = put and pcall(trollsTarget.UpdateAsync, trollsTarget, key, function(old)
									return if typeof(old) == "number" and old >= byTrolls then nil else byTrolls
								end)
							end
							if put then
								posted += 1
							else
								failed += 1
							end
						end
					end
				end
				report("running")
			end
			if pages.IsFinished then
				break
			end
			budget(Enum.DataStoreRequestType.ListAsync)
			pages:AdvanceToNextPageAsync()
		end
	end)
	report(if ok then "done" else "stopped (" .. tostring(err) .. ")")
end)
return "started"
