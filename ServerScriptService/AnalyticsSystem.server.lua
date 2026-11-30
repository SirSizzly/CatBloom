-- AnalyticsSystem.server.lua (ServerScriptService)
-- Custom analytics logging for Wildbloom
-- Tracks game events, session data, and periodic summary stats

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

-- DataStore for analytics (rolling buffer)
local analyticsStore = nil
local summaryStore = nil

local storeSuccess, storeErr = pcall(function()
	analyticsStore = DataStoreService:GetDataStore("WildbloomAnalytics")
	summaryStore = DataStoreService:GetDataStore("WildbloomAnalyticsSummary")
end)

if not storeSuccess then
	warn("Failed to initialize analytics DataStores: " .. tostring(storeErr))
end

-- In-memory event buffer
local eventBuffer = {}
local MAX_BUFFER_SIZE = 200
local FLUSH_INTERVAL = 300 -- 5 minutes

-- Session tracking per player
local activeSessions = {} -- [userId] = { joinTime, deviceType, eventCounts }

-- Summary stats for the current period
local periodStats = {
	startTime = os.time(),
	sessionCount = 0,
	totalSessionSeconds = 0,
	flowerHarvests = {},  -- [flowerId] = count
	butterflyCatches = {}, -- [butterflyId] = count
	gamePassPurchases = {}, -- [passName] = count
	codeRedemptions = 0,
	trades = 0,
	museumDonations = 0,
	rebirths = 0,
	tutorialCompletes = 0,
	tutorialSkips = 0,
}

-- Determine device type from player
local function getDeviceType(player)
	-- Check UserInputService via a remote or guess from screen size
	-- Simplified approach: use GuiService or platform detection
	local success, result = pcall(function()
		local gui = player:FindFirstChildOfClass("PlayerGui")
		if gui then
			local screen = gui:FindFirstChildOfClass("ScreenGui")
			if screen and screen.AbsoluteSize then
				local width = screen.AbsoluteSize.X
				if width < 600 then
					return "Mobile"
				elseif width < 1200 then
					return "Tablet"
				end
			end
		end
		return "Desktop"
	end)

	if success then
		return result
	end
	return "Unknown"
end

-- Log an analytics event
local function logEvent(eventType, player, data)
	local event = {
		timestamp = os.time(),
		eventType = eventType,
		userId = player and player.UserId or 0,
		data = data or {},
	}

	-- Add to buffer
	table.insert(eventBuffer, event)

	-- Track in period stats
	if eventType == "FlowerHarvested" and data and data.flowerId then
		periodStats.flowerHarvests[data.flowerId] = (periodStats.flowerHarvests[data.flowerId] or 0) + 1
	elseif eventType == "ButterflyCaught" and data and data.butterflyId then
		periodStats.butterflyCatches[data.butterflyId] = (periodStats.butterflyCatches[data.butterflyId] or 0) + 1
	elseif eventType == "GamePassPurchased" and data and data.passName then
		periodStats.gamePassPurchases[data.passName] = (periodStats.gamePassPurchases[data.passName] or 0) + 1
	elseif eventType == "CodeRedeemed" then
		periodStats.codeRedemptions = periodStats.codeRedemptions + 1
	elseif eventType == "TradeMade" then
		periodStats.trades = periodStats.trades + 1
	elseif eventType == "MuseumDonation" then
		periodStats.museumDonations = periodStats.museumDonations + 1
	elseif eventType == "RebirthCompleted" then
		periodStats.rebirths = periodStats.rebirths + 1
	elseif eventType == "TutorialCompleted" then
		periodStats.tutorialCompletes = periodStats.tutorialCompletes + 1
	elseif eventType == "TutorialSkipped" then
		periodStats.tutorialSkips = periodStats.tutorialSkips + 1
	end

	-- Track per-session event counts
	if player then
		local session = activeSessions[player.UserId]
		if session then
			session.eventCounts[eventType] = (session.eventCounts[eventType] or 0) + 1
		end
	end

	-- Trim buffer if too large (keep most recent)
	if #eventBuffer > MAX_BUFFER_SIZE * 2 then
		local trimmed = {}
		for i = #eventBuffer - MAX_BUFFER_SIZE + 1, #eventBuffer do
			table.insert(trimmed, eventBuffer[i])
		end
		eventBuffer = trimmed
	end
end

-- Flush event buffer to DataStore
local function flushBuffer()
	if #eventBuffer == 0 or not analyticsStore then
		return
	end

	-- Batch events into a single DataStore entry keyed by timestamp
	local batchKey = "events_" .. tostring(os.time())
	local batch = {}

	-- Take up to MAX_BUFFER_SIZE events
	local count = math.min(#eventBuffer, MAX_BUFFER_SIZE)
	for i = 1, count do
		table.insert(batch, eventBuffer[i])
	end

	local success, err = pcall(function()
		analyticsStore:SetAsync(batchKey, batch)
	end)

	if success then
		-- Remove flushed events from buffer
		local remaining = {}
		for i = count + 1, #eventBuffer do
			table.insert(remaining, eventBuffer[i])
		end
		eventBuffer = remaining
	else
		warn("Failed to flush analytics buffer: " .. tostring(err))
	end
end

-- Save period summary stats
local function saveSummary()
	if not summaryStore then
		return
	end

	local now = os.time()
	local duration = now - periodStats.startTime

	-- Find the most popular flower
	local topFlower = nil
	local topFlowerCount = 0
	for flowerId, count in pairs(periodStats.flowerHarvests) do
		if count > topFlowerCount then
			topFlower = flowerId
			topFlowerCount = count
		end
	end

	-- Find the most caught butterfly
	local topButterfly = nil
	local topButterflyCount = 0
	for butterflyId, count in pairs(periodStats.butterflyCatches) do
		if count > topButterflyCount then
			topButterfly = butterflyId
			topButterflyCount = count
		end
	end

	-- Calculate average session length
	local avgSession = 0
	if periodStats.sessionCount > 0 then
		avgSession = math.floor(periodStats.totalSessionSeconds / periodStats.sessionCount)
	end

	local summary = {
		periodStart = periodStats.startTime,
		periodEnd = now,
		durationSeconds = duration,
		sessionsRecorded = periodStats.sessionCount,
		averageSessionSeconds = avgSession,
		topFlower = topFlower,
		topFlowerHarvests = topFlowerCount,
		topButterfly = topButterfly,
		topButterflyCatches = topButterflyCount,
		gamePassPurchases = periodStats.gamePassPurchases,
		codeRedemptions = periodStats.codeRedemptions,
		trades = periodStats.trades,
		museumDonations = periodStats.museumDonations,
		rebirths = periodStats.rebirths,
		tutorialCompletes = periodStats.tutorialCompletes,
		tutorialSkips = periodStats.tutorialSkips,
		currentPlayers = #Players:GetPlayers(),
	}

	local summaryKey = "summary_" .. tostring(now)
	local success, err = pcall(function()
		summaryStore:SetAsync(summaryKey, summary)
	end)

	if not success then
		warn("Failed to save analytics summary: " .. tostring(err))
	end

	-- Reset period stats
	periodStats.startTime = now
	periodStats.sessionCount = 0
	periodStats.totalSessionSeconds = 0
	periodStats.flowerHarvests = {}
	periodStats.butterflyCatches = {}
	periodStats.gamePassPurchases = {}
	periodStats.codeRedemptions = 0
	periodStats.trades = 0
	periodStats.museumDonations = 0
	periodStats.rebirths = 0
	periodStats.tutorialCompletes = 0
	periodStats.tutorialSkips = 0
end

-- Expose global API
_G.LogAnalytics = logEvent

-- Player session tracking
Players.PlayerAdded:Connect(function(player)
	local deviceType = getDeviceType(player)

	activeSessions[player.UserId] = {
		joinTime = os.time(),
		deviceType = deviceType,
		eventCounts = {},
	}

	logEvent("SessionStart", player, {
		deviceType = deviceType,
	})

	periodStats.sessionCount = periodStats.sessionCount + 1
end)

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	local session = activeSessions[userId]

	if session then
		local sessionDuration = os.time() - session.joinTime
		periodStats.totalSessionSeconds = periodStats.totalSessionSeconds + sessionDuration

		logEvent("SessionEnd", player, {
			durationSeconds = sessionDuration,
			deviceType = session.deviceType,
			eventCounts = session.eventCounts,
		})

		activeSessions[userId] = nil
	end
end)

-- Periodic flush and summary
task.spawn(function()
	while true do
		task.wait(FLUSH_INTERVAL)

		local success, err = pcall(flushBuffer)
		if not success then
			warn("Analytics flush error: " .. tostring(err))
		end
	end
end)

-- Save summary every 30 minutes
task.spawn(function()
	while true do
		task.wait(1800)

		local success, err = pcall(saveSummary)
		if not success then
			warn("Analytics summary error: " .. tostring(err))
		end
	end
end)

-- Flush on server shutdown
game:BindToClose(function()
	-- End all active sessions
	for userId, session in pairs(activeSessions) do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			local sessionDuration = os.time() - session.joinTime
			logEvent("SessionEnd", player, {
				durationSeconds = sessionDuration,
				deviceType = session.deviceType,
				eventCounts = session.eventCounts,
			})
		end
	end

	pcall(flushBuffer)
	pcall(saveSummary)
end)

print("[Wildbloom] AnalyticsSystem initialized")
