-- PlayerDataManager.server.lua (ServerScriptService)
-- Central data system for CatBloom. All other scripts read and write through this.
-- Handles: loading, saving, offline progress, session locking, currency, inventory.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DATA_STORE_NAME = "WildbloomPlayerData_v1"
local AUTO_SAVE_INTERVAL = 300  -- 5 minutes
local MAX_RETRIES = 3
local RETRY_DELAY = 2
local SESSION_LOCK_TIMEOUT = 900     -- A lock older than 15 minutes belongs to a dead server
local SESSION_CLAIM_ATTEMPTS = 6     -- How many times to wait for another server to finish saving
local SESSION_CLAIM_DELAY = 4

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

local dataStore = openStore(function() return DataStoreService:GetDataStore(DATA_STORE_NAME) end, "PlayerData")

-- In-memory cache of loaded player data
local playerDataCache = {}
-- Players whose data lives only in memory this session (Studio with no DataStore access)
local saveDisabled = {}

------------------------------------------------------------------------
-- Default data template (every new player starts with this)
------------------------------------------------------------------------

-- Offline earnings tuning. A long absence pays for at most this many hours so
-- the garden still rewards coming back often rather than staying away.
local OFFLINE_HOURS_CAP = 24
local OFFLINE_SEED_CAP = 12
local OFFLINE_SEED_POOL = {
	"PetaluneSeed", "SunbrightSeed", "DewdropSeed", "CloverbloomSeed",
	"PuffroseSeed", "HoneyveilSeed", "MossbellSeed", "CoralbudSeed",
}

local function getDefaultData()
	return {
		inventory = {
			flowers = {},
			cats = {},
			butterflies = {},
			seeds = { "PetaluneSeed", "PetaluneSeed", "PetaluneSeed" },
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
			musicVolume = 80,
			sfxVolume = 80,
			language = "en",
			notificationsEnabled = true,
			tradeRequests = "Everyone",
			gardenVisitors = "Everyone",
			showFps = false,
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

-- SESSION LOCKING
-- A player's data may be loaded by only one server at a time. Joining a server
-- writes that server's JobId into the save as a lock. Every save refreshes the
-- lock, and leaving releases it. If another live server still holds the lock,
-- the new server waits for it to finish saving. This is what stops a player
-- from hopping servers to roll back a trade and duplicate items.

local function isLockedElsewhere(saved)
	local lock = saved and saved._sessionLock
	if not lock or lock.jobId == game.JobId then
		return false
	end
	return (os.time() - (lock.time or 0)) < SESSION_LOCK_TIMEOUT
end

-- Loads a player's data and claims the session lock in one atomic step.
-- Returns status, data. status is "ok", "locked" (another server holds it)
-- or "error" (the DataStore could not be reached).
local function claimAndLoad(userId)
	local key = "player_" .. tostring(userId)
	local lastStatus = "error"

	for attempt = 1, MAX_RETRIES do
		local loaded = nil
		local locked = false
		local success, result = pcall(function()
			dataStore:UpdateAsync(key, function(saved)
				if isLockedElsewhere(saved) then
					locked = true
					return nil
				end
				locked = false
				saved = saved or {}
				saved._sessionLock = { jobId = game.JobId, time = os.time() }
				saved._sessionToken = nil  -- Retired field from the first save format
				loaded = saved
				return saved
			end)
		end)

		if success then
			if locked then
				return "locked", nil
			end
			return "ok", loaded
		end

		lastStatus = "error"
		warn("[PlayerData] Load attempt " .. attempt .. " failed for " .. userId .. ": " .. tostring(result))
		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY)
		end
	end

	warn("[PlayerData] All load attempts failed for " .. userId)
	return lastStatus, nil
end

-- Saves a player's data. Refuses to write if another server has taken the
-- session. Pass release = true when the player is leaving to free the lock.
local function saveToDataStore(userId, data, release)
	if saveDisabled[userId] then
		return false
	end

	local key = "player_" .. tostring(userId)
	for attempt = 1, MAX_RETRIES do
		local lostSession = false
		local success, result = pcall(function()
			dataStore:UpdateAsync(key, function(saved)
				if isLockedElsewhere(saved) then
					lostSession = true
					return nil
				end
				lostSession = false
				if release then
					data._sessionLock = nil
				else
					data._sessionLock = { jobId = game.JobId, time = os.time() }
				end
				data._savedAt = os.time()
				return data
			end)
		end)

		if success then
			if lostSession then
				warn("[PlayerData] Save skipped for " .. userId .. ": another server owns this session")
				return false
			end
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

	data._offlineReport = nil

	if elapsed < 60 then
		data.lastOnline = now
		return  -- Less than a minute away, nothing worth reporting
	end

	-- Flower growth needs no catching up. The growth engine works out where a
	-- plot is from plantedAt against the clock, so time away is already counted.

	-- Cats on the team keep working while the garden is empty. Cats resting at
	-- home do not, which is the same rule the live bonuses follow.
	local team = {}
	if type(data.catTeam) == "table" then
		for _, species in ipairs(data.catTeam) do
			team[species] = true
		end
	end

	local hoursAway = math.min(elapsed / 3600, OFFLINE_HOURS_CAP)
	local catPetals = 0
	local catSeeds = 0
	local workers = 0

	if data.inventory and data.inventory.cats then
		for _, cat in ipairs(data.inventory.cats) do
			local species = cat.species or cat.id
			if species and team[species] and cat.passiveBonus then
				workers = workers + 1
				if cat.passiveBonus.type == "seedBonus" then
					catSeeds = catSeeds + math.floor(cat.passiveBonus.value * hoursAway)
				elseif cat.passiveBonus.type == "sellBonus" then
					catPetals = catPetals + math.floor(cat.passiveBonus.value * hoursAway * 10)
				end
			end
		end
	end

	if catPetals > 0 then
		data.currency.petals = (data.currency.petals or 0) + catPetals
	end

	-- Seeds were being worked out and then dropped on the floor. Hand them over.
	local seedsGiven = {}
	if catSeeds > 0 and data.inventory then
		data.inventory.seeds = data.inventory.seeds or {}
		local pool = OFFLINE_SEED_POOL
		for _ = 1, math.min(catSeeds, OFFLINE_SEED_CAP) do
			local seedId = pool[math.random(1, #pool)]
			table.insert(data.inventory.seeds, seedId)
			seedsGiven[seedId] = (seedsGiven[seedId] or 0) + 1
		end
	end

	data._offlineReport = {
		lastOnline = lastOnline,
		secondsAway = elapsed,
		catPetalsEarned = catPetals,
		catSeedsEarned = catSeeds,
		catsWorking = workers,
		seedsGiven = seedsGiven,
	}

	data.lastOnline = now
end

------------------------------------------------------------------------
-- Public API (exposed through _G.PlayerData)
------------------------------------------------------------------------

local PlayerDataAPI = {}

-- Filled in once the Remotes folder exists (see "Client access" below)
local pushCurrency = function(_player) end
local pushInventory = function(_player, _category) end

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
	return saveToDataStore(player.UserId, data, false)
end

function PlayerDataAPI.AddCurrency(player, currencyType, amount)
	local data = playerDataCache[player.UserId]
	if not data or not data.currency then
		return false
	end
	amount = math.max(0, amount or 0)
	local field = string.lower(currencyType)
	data.currency[field] = (data.currency[field] or 0) + amount
	pushCurrency(player)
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
	pushCurrency(player)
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
	pushInventory(player, category)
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
			pushInventory(player, category)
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
	local base = data and data.rebirth and data.rebirth.multipliers or {}
	-- Always a fresh table: the cats' bonuses are added on top of the rebirth ones
	local result = {
		growthSpeed = base.growthSpeed or 1,
		luck = base.luck or 1,
		sellPrice = base.sellPrice or 1,
	}
	if _G.GetCatBonuses then
		local cats = _G.GetCatBonuses(player)
		result.growthSpeed = result.growthSpeed * (1 + (cats.growthSpeed or 0))
		result.luck = result.luck * (1 + (cats.luck or 0))
		result.sellPrice = result.sellPrice * (1 + (cats.sellBonus or 0))
	end
	return result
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
		-- A newly discovered species goes straight on display in the museum
		if _G.MuseumAutoPlace then
			task.defer(_G.MuseumAutoPlace, player, category, speciesId)
		end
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

-- Wipes a save back to a brand new player. Only AdminSystem calls this.
-- The table is emptied in place so every system keeps pointing at the same data.
function PlayerDataAPI.ResetData(player)
	local data = playerDataCache[player.UserId]
	if not data then
		return false
	end
	local lock = data._sessionLock
	for key in pairs(data) do
		data[key] = nil
	end
	for key, value in pairs(getDefaultData()) do
		data[key] = value
	end
	data._sessionLock = lock
	pushCurrency(player)
	for _, category in ipairs({ "flowers", "cats", "butterflies", "seeds", "cosmetics", "decorations" }) do
		pushInventory(player, category)
	end
	return true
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
-- Client access
-- GetPlayerData      the client's read-only copy of its own save
-- CurrencyUpdate     pushed when Petals, Dewdrops or garden level change
-- InventoryUpdate    pushed when an inventory category changes
-- UpdateSettings     the settings screen saving its values
-- Runs in its own thread so loading never waits on the Remotes folder.
------------------------------------------------------------------------

local SETTING_RULES = {
	musicVolume = { kind = "number", min = 0, max = 100 },
	sfxVolume = { kind = "number", min = 0, max = 100 },
	language = { kind = "string", maxLength = 8 },
	notificationsEnabled = { kind = "boolean" },
	tradeRequests = { kind = "choice", choices = { "Everyone", "Friends Only", "Nobody" } },
	gardenVisitors = { kind = "choice", choices = { "Everyone", "Friends Only", "Nobody" } },
	showFps = { kind = "boolean" },
}

task.spawn(function()
	local Remotes = ReplicatedStorage:WaitForChild("Remotes")

	local function ensureRemote(name, className)
		local remote = Remotes:FindFirstChild(name)
		if not remote then
			remote = Instance.new(className)
			remote.Name = name
			remote.Parent = Remotes
		end
		return remote
	end

	local GetPlayerDataRemote = ensureRemote("GetPlayerData", "RemoteFunction")
	local CurrencyUpdateRemote = ensureRemote("CurrencyUpdate", "RemoteEvent")
	local InventoryUpdateRemote = ensureRemote("InventoryUpdate", "RemoteEvent")
	local UpdateSettingsRemote = ensureRemote("UpdateSettings", "RemoteEvent")

	GetPlayerDataRemote.OnServerInvoke = function(player)
		-- Wait briefly for a join that is still loading
		for _ = 1, 20 do
			if playerDataCache[player.UserId] then
				break
			end
			task.wait(0.25)
		end
		return playerDataCache[player.UserId]
	end

	-- Several changes in one frame (a harvest adds Petals, exp and an item) send one update
	local currencyQueued = {}
	pushCurrency = function(player)
		if currencyQueued[player] then
			return
		end
		currencyQueued[player] = true
		task.defer(function()
			currencyQueued[player] = nil
			local data = playerDataCache[player.UserId]
			if data and player.Parent then
				CurrencyUpdateRemote:FireClient(player, {
					petals = data.currency.petals or 0,
					dewdrops = data.currency.dewdrops or 0,
					level = data.garden and data.garden.level or 1,
					rebirthCount = data.rebirth and data.rebirth.count or 0,
				})
			end
		end)
	end

	local inventoryQueued = {}
	pushInventory = function(player, category)
		inventoryQueued[player] = inventoryQueued[player] or {}
		if inventoryQueued[player][category] then
			return
		end
		inventoryQueued[player][category] = true
		task.defer(function()
			if inventoryQueued[player] then
				inventoryQueued[player][category] = nil
			end
			local data = playerDataCache[player.UserId]
			if data and player.Parent then
				InventoryUpdateRemote:FireClient(player, { category = category, items = data.inventory[category] })
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		currencyQueued[player] = nil
		inventoryQueued[player] = nil
	end)

	UpdateSettingsRemote.OnServerEvent:Connect(function(player, newSettings)
		local data = playerDataCache[player.UserId]
		if not data or type(newSettings) ~= "table" then
			return
		end
		data.settings = data.settings or {}
		for key, rule in pairs(SETTING_RULES) do
			local value = newSettings[key]
			if rule.kind == "number" and type(value) == "number" and value == value then
				data.settings[key] = math.clamp(value, rule.min, rule.max)
			elseif rule.kind == "boolean" and type(value) == "boolean" then
				data.settings[key] = value
			elseif rule.kind == "string" and type(value) == "string" and #value <= rule.maxLength then
				data.settings[key] = value
			elseif rule.kind == "choice" and table.find(rule.choices, value) then
				data.settings[key] = value
			end
		end
	end)
end)

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

local function onPlayerAdded(player)
	local userId = player.UserId
	if playerDataCache[userId] then
		return
	end

	-- Load and claim the session. If another server still holds it, that server
	-- is most likely saving right now, so wait and try again.
	local status, savedData = "locked", nil
	for attempt = 1, SESSION_CLAIM_ATTEMPTS do
		status, savedData = claimAndLoad(userId)
		if status ~= "locked" then
			break
		end
		if attempt < SESSION_CLAIM_ATTEMPTS then
			task.wait(SESSION_CLAIM_DELAY)
		end
	end

	if not player.Parent then
		-- Left while loading. Free the lock we may have just taken.
		if status == "ok" and savedData then
			saveToDataStore(userId, savedData, true)
		end
		return
	end

	if status == "locked" then
		player:Kick("Your garden is still saving on another server. Please rejoin in a minute.")
		return
	end

	if status == "error" then
		if RunService:IsStudio() then
			-- Studio without DataStore access: play with fresh data that is never saved
			warn("[PlayerData] No DataStore access in Studio. Using temporary data for " .. player.Name .. ". Nothing will be saved.")
			saveDisabled[userId] = true
			savedData = {}
		else
			-- Never hand out blank data on a failed load. Saving it would wipe the real save.
			player:Kick("CatBloom could not load your garden. Your progress is safe. Please rejoin.")
			return
		end
	end

	-- Merge saved data with defaults to fill any new fields (a new player gets all defaults)
	playerDataCache[userId] = deepMerge(savedData, getDefaultData())

	-- Calculate offline progress
	calculateOfflineProgress(playerDataCache[userId])

	print("[PlayerData] Loaded data for " .. player.Name .. " (UserId: " .. userId .. ")")
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local userId = player.UserId
	local data = playerDataCache[userId]
	if data then
		data.lastOnline = os.time()
		saveToDataStore(userId, data, true)
	end
	-- Cleared after the save so other systems can still read the data while they shut down
	if playerDataCache[userId] == data then
		playerDataCache[userId] = nil
	end
	saveDisabled[userId] = nil
end)

-- Auto-save loop. Each save also refreshes the session lock.
task.spawn(function()
	while true do
		task.wait(AUTO_SAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = playerDataCache[player.UserId]
			if data then
				data.lastOnline = os.time()
				task.spawn(function()
					saveToDataStore(player.UserId, data, false)
				end)
			end
		end
	end
end)

-- Save everyone and release their locks on server shutdown
game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local data = playerDataCache[player.UserId]
		if data then
			playerDataCache[player.UserId] = nil
			data.lastOnline = os.time()
			pending = pending + 1
			task.spawn(function()
				saveToDataStore(player.UserId, data, true)
				pending = pending - 1
			end)
		end
	end
	local waited = 0
	while pending > 0 and waited < 25 do
		task.wait(0.5)
		waited = waited + 0.5
	end
end)

print("[PlayerData] PlayerDataManager initialized")
