-- LeaderboardSystem.server.lua (ServerScriptService)
-- Multiple leaderboards using OrderedDataStore for Wildbloom
-- Batch updates to stay within DataStore budget

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create leaderboard remotes
local GetLeaderboardRemote = Remotes:FindFirstChild("GetLeaderboard")
if not GetLeaderboardRemote then
	GetLeaderboardRemote = Instance.new("RemoteFunction")
	GetLeaderboardRemote.Name = "GetLeaderboard"
	GetLeaderboardRemote.Parent = Remotes
end

local GetPlayerRankRemote = Remotes:FindFirstChild("GetPlayerRank")
if not GetPlayerRankRemote then
	GetPlayerRankRemote = Instance.new("RemoteFunction")
	GetPlayerRankRemote.Name = "GetPlayerRank"
	GetPlayerRankRemote.Parent = Remotes
end

-- Leaderboard categories
local CATEGORIES = {
	MuseumCompletion = {
		name = "Museum Completion",
		datastoreName = "LB_MuseumCompletion",
		displaySuffix = "%",
		descending = true,
	},
	TotalFlowersHarvested = {
		name = "Flowers Harvested",
		datastoreName = "LB_FlowersHarvested",
		displaySuffix = "",
		descending = true,
	},
	RebirthTier = {
		name = "Rebirth Tier",
		datastoreName = "LB_RebirthTier",
		displaySuffix = "",
		descending = true,
	},
	RarestItemScore = {
		name = "Rarest Collection",
		datastoreName = "LB_RarestScore",
		displaySuffix = " pts",
		descending = true,
	},
	TotalDonations = {
		name = "Museum Donations",
		datastoreName = "LB_Donations",
		displaySuffix = "",
		descending = true,
	},
	LongestStreak = {
		name = "Longest Streak",
		datastoreName = "LB_Streak",
		displaySuffix = " days",
		descending = true,
	},
}

-- OrderedDataStore references
local datastores = {}
for key, config in pairs(CATEGORIES) do
	local success, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(config.datastoreName)
	end)
	if success then
		datastores[key] = store
	else
		warn("Failed to get OrderedDataStore for " .. key .. ": " .. tostring(store))
	end
end

-- Cached leaderboard data
local cachedBoards = {} -- [category] = { data = {}, fetchedAt = 0 }
local CACHE_DURATION = 60 -- seconds

-- Pending updates to batch write
local pendingUpdates = {} -- [category] = { [userId] = value }

-- Fetch top entries for a category
local function fetchLeaderboard(category, count)
	count = count or 100

	-- Check cache
	local cached = cachedBoards[category]
	if cached and (os.time() - cached.fetchedAt) < CACHE_DURATION then
		return cached.data
	end

	local store = datastores[category]
	if not store then
		return {}
	end

	local success, pages = pcall(function()
		return store:GetSortedAsync(false, count)
	end)

	if not success then
		warn("Failed to fetch leaderboard " .. category .. ": " .. tostring(pages))
		return cached and cached.data or {}
	end

	local entries = {}
	local currentPage = pages:GetCurrentPage()

	for rank, entry in ipairs(currentPage) do
		local userId = tonumber(entry.key)
		local playerName = "Unknown"

		if userId then
			local nameSuccess, name = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			if nameSuccess then
				playerName = name
			end
		end

		table.insert(entries, {
			rank = rank,
			userId = userId,
			playerName = playerName,
			value = entry.value,
		})
	end

	-- Update cache
	cachedBoards[category] = {
		data = entries,
		fetchedAt = os.time(),
	}

	return entries
end

-- Get a player's rank in a category
local function getPlayerRank(player, category)
	local store = datastores[category]
	if not store then
		return nil
	end

	local userId = player.UserId
	local key = tostring(userId)

	-- Get the player's value
	local success, value = pcall(function()
		return store:GetAsync(key)
	end)

	if not success or not value then
		return { rank = nil, value = 0 }
	end

	-- Count how many entries are above this value to estimate rank
	-- (OrderedDataStore does not provide rank directly, so we use the cached board)
	local board = fetchLeaderboard(category, 100)
	local rank = nil
	for _, entry in ipairs(board) do
		if entry.userId == userId then
			rank = entry.rank
			break
		end
	end

	return { rank = rank, value = value }
end

-- Queue an update for batch processing
local function queueUpdate(player, category, value)
	if not CATEGORIES[category] then
		return
	end

	if not pendingUpdates[category] then
		pendingUpdates[category] = {}
	end

	local userId = player.UserId
	-- Keep the highest value for each player in the batch
	local existing = pendingUpdates[category][userId]
	if not existing or value > existing then
		pendingUpdates[category][userId] = value
	end
end

-- Process all pending updates (called periodically)
local function processPendingUpdates()
	for category, updates in pairs(pendingUpdates) do
		local store = datastores[category]
		if store then
			for userId, value in pairs(updates) do
				local key = tostring(userId)
				local success, err = pcall(function()
					store:SetAsync(key, math.floor(value))
				end)
				if not success then
					warn("Failed to update leaderboard " .. category .. " for user " .. key .. ": " .. tostring(err))
				end
			end
		end
	end

	-- Clear pending updates
	pendingUpdates = {}

	-- Invalidate caches so next fetch gets fresh data
	for category, cached in pairs(cachedBoards) do
		cached.fetchedAt = 0
	end
end

-- Expose global API for other systems
_G.UpdateLeaderboard = function(player, category, value)
	queueUpdate(player, category, value)
end

-- Calculate rarest item score from player data
local function calculateRarityScore(playerData)
	local RARITY_VALUES = {
		Common = 1,
		Uncommon = 3,
		Rare = 10,
		Epic = 30,
		Legendary = 100,
		Mythic = 500,
	}

	local score = 0
	local collection = playerData and playerData.collection or {}

	if collection.discoveredFlowers then
		for _, flowerId in ipairs(collection.discoveredFlowers) do
			-- Look up rarity from database if available
			score = score + 10 -- Default; in production hook into FlowerDatabase
		end
	end

	if collection.discoveredCats then
		for _, catId in ipairs(collection.discoveredCats) do
			score = score + 10
		end
	end

	if collection.discoveredButterflies then
		for _, butterflyId in ipairs(collection.discoveredButterflies) do
			score = score + 10
		end
	end

	return score
end

-- Update all leaderboards for a player based on their current data
local function updateAllForPlayer(player)
	if not _G.PlayerData or not _G.PlayerData.GetData then
		return
	end

	local data = _G.PlayerData.GetData(player)
	if not data then
		return
	end

	-- Museum completion (average of all wing percentages)
	local museum = data.museum or {}
	local wingProgress = museum.wingProgress or {}
	local totalProgress = 0
	local wingCount = 0
	for _, progress in pairs(wingProgress) do
		totalProgress = totalProgress + progress
		wingCount = wingCount + 1
	end
	local museumPercent = wingCount > 0 and math.floor(totalProgress / wingCount) or 0
	queueUpdate(player, "MuseumCompletion", museumPercent)

	-- Total flowers harvested
	local stats = data.achievements and data.achievements.stats or {}
	local flowersHarvested = stats.flowersHarvested or 0
	queueUpdate(player, "TotalFlowersHarvested", flowersHarvested)

	-- Rebirth tier
	local rebirth = data.rebirth or {}
	local rebirthCount = rebirth.count or 0
	queueUpdate(player, "RebirthTier", rebirthCount)

	-- Rarest item score
	local rarityScore = calculateRarityScore(data)
	queueUpdate(player, "RarestItemScore", rarityScore)

	-- Total donations
	local donations = stats.museumDonations or 0
	queueUpdate(player, "TotalDonations", donations)

	-- Longest streak
	local quests = data.quests or {}
	local streak = quests.streak or {}
	local streakCount = streak.count or 0
	queueUpdate(player, "LongestStreak", streakCount)
end

-- Client requests
GetLeaderboardRemote.OnServerInvoke = function(player, category)
	if not CATEGORIES[category] then
		return { entries = {}, config = nil }
	end

	local entries = fetchLeaderboard(category, 100)
	return {
		entries = entries,
		config = {
			name = CATEGORIES[category].name,
			displaySuffix = CATEGORIES[category].displaySuffix,
		},
	}
end

GetPlayerRankRemote.OnServerInvoke = function(player, category)
	if not CATEGORIES[category] then
		return nil
	end
	return getPlayerRank(player, category)
end

-- Periodic batch update (every 120 seconds)
task.spawn(function()
	while true do
		task.wait(120)

		-- Update all online players
		for _, player in ipairs(Players:GetPlayers()) do
			local success, err = pcall(function()
				updateAllForPlayer(player)
			end)
			if not success then
				warn("Failed to gather leaderboard data for " .. player.Name .. ": " .. tostring(err))
			end
		end

		-- Process the batch
		local success, err = pcall(function()
			processPendingUpdates()
		end)
		if not success then
			warn("Failed to process leaderboard batch: " .. tostring(err))
		end
	end
end)

-- Also update on player leave so their final stats are recorded
Players.PlayerRemoving:Connect(function(player)
	local success, err = pcall(function()
		updateAllForPlayer(player)
		processPendingUpdates()
	end)
	if not success then
		warn("Failed to update leaderboards on player leave: " .. tostring(err))
	end
end)

-- Expose category list for client
_G.LeaderboardCategories = {}
for key, config in pairs(CATEGORIES) do
	_G.LeaderboardCategories[key] = config.name
end

print("[Wildbloom] LeaderboardSystem initialized")
