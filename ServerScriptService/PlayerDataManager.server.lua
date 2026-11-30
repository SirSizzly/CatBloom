-- PlayerDataManager.server.lua (ServerScriptService)
-- Central data system for Wildbloom. All other scripts read and write through this.
-- Handles: loading, saving, offline progress, session locking, currency, inventory.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local DATA_STORE_NAME = "WildbloomPlayerData_v1"
local AUTO_SAVE_INTERVAL = 300  -- 5 minutes
local MAX_RETRIES = 3
local RETRY_DELAY = 2

local dataStore = DataStoreService:GetDataStore(DATA_STORE_NAME)

-- In-memory cache of loaded player data
local playerDataCache = {}
-- Session lock tokens to prevent double-writes
local sessionTokens = {}

------------------------------------------------------------------------
-- Default data template (every new player starts with this)
------------------------------------------------------------------------

local function getDefaultData()
	return {
		inventory = {
			flowers = {},
			cats = {},
			butterflies = {},
			seeds = { "DaisySeed", "DaisySeed", "DaisySeed" },
			cosmetics = {},
			decorations = {},
		},
		currency = {
			petals = 100,
			dewdrops = 0,
		},
		garden = {
			plots = {},
			level = 1,
			exp = 0,
		},
		museum = {
			donations = {},
			wingProgress = {
				BotanicalHall = 0,
				CatLounge = 0,
				ButterflyConservatory = 0,
				SeasonalGallery = 0,
			},
		},
		collection = {
			discoveredFlowers = {},
			discoveredCats = {},
			discoveredButterflies = {},
		},
		quests = {
			daily = nil,
			weekly = nil,
			streak = { count = 0, lastCompletedDay = 0 },
		},
		achievements = {
			unlocked = {},
			stats = {},
		},
		decorations = {
			placed = {},
			limit = 15,
		},
		rebirth = {
			count = 0,
			tier = "None",
			multipliers = { growthSpeed = 1, luck = 1, sellPrice = 1 },
		},
		tutorial = {
			completed = false,
			currentStep = 1,
		},
		settings = {
			musicVolume = 1,
			sfxVolume = 1,
		},
		lastOnline = os.time(),
	}
end

------------------------------------------------------------------------
-- Deep merge: fills in missing keys from defaults without overwriting
------------------------------------------------------------------------

local function deepMerge(saved, defaults)
	for key, defaultValue in pairs(defaults) do
		if saved[key] == nil then
			if type(defaultValue) == "table" then
				saved[key] = deepMerge({}, defaultValue)
			else
				saved[key] = defaultValue
			end
		elseif type(defaultValue) == "table" and type(saved[key]) == "table" then
			deepMerge(saved[key], defaultValue)
		end
	end
	return saved
end

------------------------------------------------------------------------
-- DataStore operations with retry logic
------------------------------------------------------------------------

local function loadFromDataStore(userId)
	local key = "player_" .. tostring(userId)
	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(function()
			return dataStore:GetAsync(key)
		end)
		if success then
			return result
		end
		warn("[PlayerData] Load attempt " .. attempt .. " failed for " .. userId .. ": " .. tostring(result))
		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY)
		end
	end
	warn("[PlayerData] All load attempts failed for " .. userId)
	return nil
end

local function saveToDataStore(userId, data)
	local key = "player_" .. tostring(userId)
	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(function()
			dataStore:UpdateAsync(key, function(oldData)
				-- Session lock check: only save if we still own the session
				local token = sessionTokens[userId]
				if oldData and oldData._sessionToken and oldData._sessionToken ~= token then
					return nil  -- Another session took over, abort
				end
				data._sessionToken = token
				data._savedAt = os.time()
				return data
			end)
		end)
		if success then
			return true
		end
		warn("[PlayerData] Save attempt " .. attempt .. " failed for " .. userId .. ": " .. tostring(result))
		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY)
		end
	end
	warn("[PlayerData] All save attempts failed for " .. userId)
	return false
end

------------------------------------------------------------------------
-- Offline progress calculation
------------------------------------------------------------------------

local function calculateOfflineProgress(data)
	local lastOnline = data.lastOnline or os.time()
	local now = os.time()
	local elapsed = math.max(0, now - lastOnline)

	if elapsed < 60 then
		return  -- Less than a minute away, skip
	end

	local rebirthMult = data.rebirth and data.rebirth.multipliers or { growthSpeed = 1, luck = 1, sellPrice = 1 }

	-- Advance flower growth in garden plots
	if data.garden and data.garden.plots then
		for _, plot in pairs(data.garden.plots) do
			if plot.flowerId and plot.plantedAt then
				-- Growth is handled by FlowerGrowthEngine reading plantedAt vs current time
				-- Nothing to do here; the growth engine calculates on the fly
			end
		end
	end

	-- Calculate cat passive bonuses earned while offline
	local catBonuses = { petals = 0, seeds = 0 }
	if data.inventory and data.inventory.cats then
		for _, cat in ipairs(data.inventory.cats) do
			-- Each cat gives a small passive bonus per hour offline
			local hoursAway = math.min(elapsed / 3600, 24)  -- Cap at 24 hours
			if cat.passiveBonus then
				if cat.passiveBonus.type == "seedBonus" then
					catBonuses.seeds = catBonuses.seeds + math.floor(cat.passiveBonus.value * hoursAway)
				elseif cat.passiveBonus.type == "sellBonus" then
					catBonuses.petals = catBonuses.petals + math.floor(cat.passiveBonus.value * hoursAway * 10)
				end
			end
		end
	end

	-- Apply cat offline bonuses
	if catBonuses.petals > 0 then
		data.currency.petals = (data.currency.petals or 0) + catBonuses.petals
	end

	data._offlineReport = {
		secondsAway = elapsed,
		catPetalsEarned = catBonuses.petals,
		catSeedsEarned = catBonuses.seeds,
	}

	data.lastOnline = now
end

------------------------------------------------------------------------
-- Public API (exposed through _G.PlayerData)
------------------------------------------------------------------------

local PlayerDataAPI = {}

function PlayerDataAPI.GetData(player)
	if not player or not player:IsA("Player") then
		return nil
	end
	return playerDataCache[player.UserId]
end

function PlayerDataAPI.SaveData(player)
	if not player or not player:IsA("Player") then
		return false
	end
	local data = playerDataCache[player.UserId]
	if not data then
		return false
	end
	data.lastOnline = os.time()
	return saveToDataStore(player.UserId, data)
end

function PlayerDataAPI.AddCurrency(player, currencyType, amount)
	local data = playerDataCache[player.UserId]
	if not data or not data.currency then
		return false
	end
	amount = math.max(0, amount or 0)
	local field = string.lower(currencyType)
	data.currency[field] = (data.currency[field] or 0) + amount
	return true
end

function PlayerDataAPI.RemoveCurrency(player, currencyType, amount)
	local data = playerDataCache[player.UserId]
	if not data or not data.currency then
		return false
	end
	amount = math.max(0, amount or 0)
	local field = string.lower(currencyType)
	local current = data.currency[field] or 0
	if current < amount then
		return false  -- Not enough
	end
	data.currency[field] = current - amount
	return true
end

function PlayerDataAPI.GetCurrency(player, currencyType)
	local data = playerDataCache[player.UserId]
	if not data or not data.currency then
		return 0
	end
	local field = string.lower(currencyType)
	return data.currency[field] or 0
end

function PlayerDataAPI.AddItem(player, category, item)
	local data = playerDataCache[player.UserId]
	if not data or not data.inventory then
		return false
	end
	if not data.inventory[category] then
		data.inventory[category] = {}
	end
	table.insert(data.inventory[category], item)
	return true
end

function PlayerDataAPI.RemoveItem(player, category, itemId)
	local data = playerDataCache[player.UserId]
	if not data or not data.inventory or not data.inventory[category] then
		return false
	end
	for i, item in ipairs(data.inventory[category]) do
		local id = type(item) == "table" and (item.id or item.species) or item
		if id == itemId then
			table.remove(data.inventory[category], i)
			return true
		end
	end
	return false
end

function PlayerDataAPI.HasItem(player, category, itemId)
	local data = playerDataCache[player.UserId]
	if not data or not data.inventory or not data.inventory[category] then
		return false
	end
	for _, item in ipairs(data.inventory[category]) do
		local id = type(item) == "table" and (item.id or item.species) or item
		if id == itemId then
			return true
		end
	end
	return false
end

function PlayerDataAPI.GetRebirthMultipliers(player)
	local data = playerDataCache[player.UserId]
	if not data or not data.rebirth then
		return { growthSpeed = 1, luck = 1, sellPrice = 1 }
	end
	return data.rebirth.multipliers or { growthSpeed = 1, luck = 1, sellPrice = 1 }
end

function PlayerDataAPI.AddDiscovery(player, category, speciesId)
	local data = playerDataCache[player.UserId]
	if not data or not data.collection then
		return false
	end
	local key = "discovered" .. category
	if not data.collection[key] then
		data.collection[key] = {}
	end
	if not table.find(data.collection[key], speciesId) then
		table.insert(data.collection[key], speciesId)
		return true  -- New discovery
	end
	return false  -- Already discovered
end

function PlayerDataAPI.GetDiscoveryCount(player, category)
	local data = playerDataCache[player.UserId]
	if not data or not data.collection then
		return 0
	end
	local key = "discovered" .. category
	if not data.collection[key] then
		return 0
	end
	return #data.collection[key]
end

-- Expose globally
_G.PlayerData = PlayerDataAPI

-- Legacy compatibility aliases used by some systems
_G.GetPlayerData = function(player)
	return PlayerDataAPI.GetData(player)
end

_G.SavePlayerData = function(player)
	return PlayerDataAPI.SaveData(player)
end

_G.AddCurrency = function(player, currencyType, amount)
	return PlayerDataAPI.AddCurrency(player, currencyType, amount)
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	local userId = player.UserId

	-- Generate a session token for locking
	sessionTokens[userId] = tostring(os.time()) .. "_" .. tostring(math.random(100000, 999999))

	-- Load saved data
	local savedData = loadFromDataStore(userId)
	local defaults = getDefaultData()

	if savedData then
		-- Merge saved data with defaults to fill any new fields
		local merged = deepMerge(savedData, defaults)
		playerDataCache[userId] = merged
	else
		-- Brand new player
		playerDataCache[userId] = defaults
	end

	-- Calculate offline progress
	calculateOfflineProgress(playerDataCache[userId])

	print("[PlayerData] Loaded data for " .. player.Name .. " (UserId: " .. userId .. ")")
end)

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	local data = playerDataCache[userId]
	if data then
		data.lastOnline = os.time()
		saveToDataStore(userId, data)
	end
	playerDataCache[userId] = nil
	sessionTokens[userId] = nil
end)

-- Auto-save loop
task.spawn(function()
	while true do
		task.wait(AUTO_SAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = playerDataCache[player.UserId]
			if data then
				data.lastOnline = os.time()
				task.spawn(function()
					saveToDataStore(player.UserId, data)
				end)
			end
		end
	end
end)

-- Save all on server shutdown
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = playerDataCache[player.UserId]
		if data then
			data.lastOnline = os.time()
			saveToDataStore(player.UserId, data)
		end
	end
end)

print("[PlayerData] PlayerDataManager initialized")
