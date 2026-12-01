-- EconomyManager.server.lua (ServerScriptService)
-- Tracks currency flow, prevents inflation, provides dynamic pricing for Wildbloom

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")

-- An unpublished place has no DataStore access. This stand-in fails every call so the
-- existing pcall paths handle it and the script keeps running.
local function openStore(getter, label)
	local ok, store = pcall(getter)
	if ok and store then
		return store
	end
	warn("[" .. label .. "] DataStore unavailable: " .. tostring(store))
	return setmetatable({}, { __index = function()
		return function()
			error("DataStore unavailable", 2)
		end
	end })
end

local economyStore = openStore(function() return DataStoreService:GetOrderedDataStore("WildbloomEconomy_v1") end, "Economy")
local snapshotStore = openStore(function() return DataStoreService:GetDataStore("WildbloomEconomySnapshots_v1") end, "Economy")

-- Economy state (server-wide, refreshed periodically)
local economyState = {
	totalPetalsInCirculation = 0,
	totalPetalsSources = 0,
	totalPetalsSinks = 0,
	inflationFactor = 1.0, -- multiplier applied to prices (1.0 = normal)
	playerCount = 0,
	lastSnapshotTime = 0,
}

-- Transaction types
local TransactionType = {
	-- Sources (petals entering)
	HARVEST_SELL = "harvest_sell",
	QUEST_REWARD = "quest_reward",
	ACHIEVEMENT_REWARD = "achievement_reward",
	CODE_REDEMPTION = "code_redemption",
	STREAK_REWARD = "streak_reward",
	MILESTONE_REWARD = "milestone_reward",

	-- Sinks (petals leaving)
	SEED_PURCHASE = "seed_purchase",
	DECORATION_PURCHASE = "decoration_purchase",
	COSMETIC_PURCHASE = "cosmetic_purchase",
	REBIRTH_COST = "rebirth_cost",
	TRADE_TAX = "trade_tax",
	GIFT_WRAP = "gift_wrap",
}

-- Session transaction log for analytics
local sessionTransactions = {}
local SESSION_LOG_MAX = 500

-- Rebirth cost scaling table
local REBIRTH_COSTS = {
	[1] = 0,       -- first rebirth is free
	[2] = 5000,
	[3] = 10000,
	[4] = 25000,
	[5] = 50000,
	[6] = 100000,
	[7] = 200000,
	[8] = 350000,
	[9] = 500000,
	[10] = 750000,
}

-- Trade tax rate
local TRADE_TAX_RATE = 0.05

-- Inflation thresholds
local INFLATION_CHECK_INTERVAL = 300 -- check every 5 minutes
local INFLATION_ADJUSTMENT_RATE = 0.01 -- 1% adjustment per check cycle
local MAX_INFLATION_FACTOR = 1.25 -- prices can go up to 25% above base
local MIN_INFLATION_FACTOR = 0.90 -- prices can drop to 10% below base
local TARGET_PETALS_PER_PLAYER = 5000 -- healthy average balance target

-- Snapshot interval (once per hour)
local SNAPSHOT_INTERVAL = 3600

-- Record a transaction
local function recordTransaction(player, transType, amount, source)
	local entry = {
		timestamp = os.time(),
		userId = player and player.UserId or 0,
		type = transType,
		amount = amount,
		source = source or "",
	}

	table.insert(sessionTransactions, entry)
	if #sessionTransactions > SESSION_LOG_MAX then
		table.remove(sessionTransactions, 1)
	end

	-- Update running totals
	if amount > 0 then
		economyState.totalPetalsSources = economyState.totalPetalsSources + amount
	else
		economyState.totalPetalsSinks = economyState.totalPetalsSinks + math.abs(amount)
	end

	-- Log to analytics if available
	if _G.LogAnalytics then
		_G.LogAnalytics("EconomyTransaction", player, {
			transType = transType,
			amount = amount,
			source = source,
		})
	end
end

-- Get the rebirth cost for a given rebirth count
local function getRebirthCost(rebirthNumber)
	if rebirthNumber <= 0 then
		return 0
	end

	if REBIRTH_COSTS[rebirthNumber] then
		return REBIRTH_COSTS[rebirthNumber]
	end

	-- Beyond the table, scale exponentially
	local lastKnown = REBIRTH_COSTS[#REBIRTH_COSTS]
	local extra = rebirthNumber - #REBIRTH_COSTS
	return math.floor(lastKnown * (1.5 ^ extra))
end

-- Calculate trade tax on a Petals amount
local function calculateTradeTax(petalsAmount)
	return math.floor(petalsAmount * TRADE_TAX_RATE)
end

-- Get the adjusted price for an item
local function getPrice(itemId, category)
	local basePrice = 0

	-- Look up base price from the appropriate database
	if category == "seeds" or category == "flowers" then
		local FlowerDB = ServerStorage:FindFirstChild("FlowerDatabase")
		if FlowerDB then
			local db = require(FlowerDB)
			local flower = db.GetById and db.GetById(itemId)
			if flower then
				basePrice = flower.seedPrice or flower.sellPrice or 100
			end
		end
	elseif category == "decorations" then
		local DecoDB = ServerStorage:FindFirstChild("DecorationDatabase")
		if DecoDB then
			local db = require(DecoDB)
			local deco = db.GetById and db.GetById(itemId)
			if deco then
				basePrice = deco.costPetals or 100
			end
		end
	elseif category == "rebirth" then
		local rebirthCount = tonumber(itemId) or 1
		return getRebirthCost(rebirthCount)
	end

	-- Apply inflation factor
	return math.floor(basePrice * economyState.inflationFactor)
end

-- Update inflation factor based on economy health
local function updateInflation()
	local playerCount = #Players:GetPlayers()
	if playerCount == 0 then
		return
	end

	-- Calculate average Petals per player
	local totalBalance = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if _G.PlayerData and _G.PlayerData.GetData then
			local data = _G.PlayerData.GetData(player)
			if data and data.currency then
				totalBalance = totalBalance + (data.currency.petals or 0)
			end
		end
	end

	local averageBalance = totalBalance / playerCount
	economyState.totalPetalsInCirculation = totalBalance
	economyState.playerCount = playerCount

	-- Adjust inflation factor
	if averageBalance > TARGET_PETALS_PER_PLAYER * 1.5 then
		-- Too much currency, increase prices slightly
		economyState.inflationFactor = math.min(
			economyState.inflationFactor + INFLATION_ADJUSTMENT_RATE,
			MAX_INFLATION_FACTOR
		)
	elseif averageBalance < TARGET_PETALS_PER_PLAYER * 0.5 then
		-- Too little currency, decrease prices slightly
		economyState.inflationFactor = math.max(
			economyState.inflationFactor - INFLATION_ADJUSTMENT_RATE,
			MIN_INFLATION_FACTOR
		)
	else
		-- Healthy range, slowly normalize back to 1.0
		if economyState.inflationFactor > 1.0 then
			economyState.inflationFactor = economyState.inflationFactor - (INFLATION_ADJUSTMENT_RATE * 0.5)
		elseif economyState.inflationFactor < 1.0 then
			economyState.inflationFactor = economyState.inflationFactor + (INFLATION_ADJUSTMENT_RATE * 0.5)
		end
	end
end

-- Save economy snapshot to DataStore
local function saveSnapshot()
	local now = os.time()
	if now - economyState.lastSnapshotTime < SNAPSHOT_INTERVAL then
		return
	end

	economyState.lastSnapshotTime = now

	local snapshot = {
		timestamp = now,
		totalInCirculation = economyState.totalPetalsInCirculation,
		totalSources = economyState.totalPetalsSources,
		totalSinks = economyState.totalPetalsSinks,
		inflationFactor = economyState.inflationFactor,
		playerCount = economyState.playerCount,
		averageBalance = economyState.playerCount > 0
			and math.floor(economyState.totalPetalsInCirculation / economyState.playerCount)
			or 0,
	}

	local ok, err = pcall(function()
		snapshotStore:SetAsync("snapshot_" .. tostring(now), snapshot)
		snapshotStore:SetAsync("latest_snapshot", snapshot)
	end)

	if not ok then
		warn("[EconomyManager] Failed to save snapshot: " .. tostring(err))
	end
end

-- Periodic economy health check
task.spawn(function()
	while true do
		task.wait(INFLATION_CHECK_INTERVAL)
		updateInflation()
		saveSnapshot()
	end
end)

-- Expose globals for other systems
_G.GetPrice = getPrice
_G.RecordTransaction = recordTransaction
_G.GetRebirthCost = getRebirthCost
_G.CalculateTradeTax = calculateTradeTax
_G.TransactionType = TransactionType

_G.GetEconomyState = function()
	return {
		inflationFactor = economyState.inflationFactor,
		totalInCirculation = economyState.totalPetalsInCirculation,
		playerCount = economyState.playerCount,
	}
end
