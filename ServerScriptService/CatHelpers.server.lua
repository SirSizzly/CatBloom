-- CatHelpers.server.lua (ServerScriptService)
-- The cats on your team pick ready flowers while you are in the garden, the
-- same way they do overnight, at the same work rates, for free. James
-- decided on December 2 that auto harvest is a free to play feature, and
-- that what gets sold is better production (the Bountiful Harvest pass,
-- which makes the cats work twice as fast and pays more per harvest).
--
-- Every TICK seconds each player's team is given the time since its last
-- pick; CatHarvestConfig turns that into a number of flowers by cat rarity
-- (a Common cat picks one every three hours, a Mythic one every twenty
-- minutes), so a starter team picks a flower every ten or fifteen minutes
-- and a Mythic team keeps a full garden moving. A flower is left standing
-- for GRACE seconds after it comes ready, so the beacon lights and the
-- player gets first go at it; the cats only take what was left.
--
-- Picked flowers go in the bag, never sold, and the fairy sows again out of
-- the bag, exactly as offline. Quest and achievement credit stays with the
-- player's own harvests, as it does overnight.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local CatHarvestConfig = require(ServerStorage:WaitForChild("CatHarvestConfig"))
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or nil

local TICK = 60          -- seconds between looks
local GRACE = 180        -- a ready flower stands this long before a cat takes it
local PASS_SPEED = 2     -- Bountiful Harvest: the team works twice as fast

-- When each player's cats last picked (or started counting)
local since = {}

local function speedFor(player)
	if _G.HasGamePass and _G.HasGamePass(player, "BountifulHarvest") then
		return PASS_SPEED
	end
	return 1
end

local function tick(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end
	local now = os.time()
	since[player.UserId] = since[player.UserId] or now
	local harvest = CatHarvestConfig.Harvest(data, since[player.UserId], now, math.random, {
		minSeconds = 0,
		readyBefore = now - GRACE,
		speed = speedFor(player),
	})
	if not harvest or (harvest.picked or 0) == 0 then
		return
	end
	since[player.UserId] = now

	local replant = CatHarvestConfig.Replant(data, harvest.emptied, now)

	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	-- A small puff on each square the cats cleared, so it reads as work done
	if WorldCues and _G.GetPlayerLot then
		for _, slotKey in ipairs(harvest.emptied or {}) do
			local lot = _G.GetPlayerLot(player)
			local plot = lot and lot:FindFirstChild("Plots") and lot.Plots:FindFirstChild("Plot_" .. tostring(slotKey))
			if plot then
				pcall(WorldCues.Play, "flowerHarvested", { to = player, parent = workspace, at = plot.Position + Vector3.new(0, 1.2, 0), color = Color3.fromRGB(255, 240, 230) })
			end
		end
	end
	if _G.Notify then
		local what = harvest.species and harvest.species[1]
		local line = harvest.picked == 1
			and ("Your cats picked a " .. ((what and what.name) or "flower") .. " for you.")
			or ("Your cats picked " .. harvest.picked .. " flowers for you.")
		if replant and (replant.sown or 0) > 0 then
			line = line .. " The fairy sowed " .. replant.sown .. " again."
		end
		_G.Notify(player, { type = "Info", title = "Cat helpers", message = line, priority = "Low" })
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("CatHelpersPicked", player, { picked = harvest.picked, sown = replant and replant.sown or 0, speed = speedFor(player) })
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(player, "catPicked", harvest.picked)
	end
end

Players.PlayerRemoving:Connect(function(player)
	since[player.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(TICK)
		for _, player in ipairs(Players:GetPlayers()) do
			local ok, err = pcall(tick, player)
			if not ok then
				warn("[CatHelpers] " .. tostring(err))
			end
		end
	end
end)

print("[CatHelpers] Ready")
