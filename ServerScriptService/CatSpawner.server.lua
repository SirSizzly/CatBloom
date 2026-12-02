-- CatSpawner.server.lua (ServerScriptService)
-- Cats wander into gardens based on what flowers the player is growing.
-- Rarer flowers attract rarer cats. Cats provide passive AFK bonuses.
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CatSpawnedRemote = Remotes:WaitForChild("CatSpawned")
local InteractWithCatRemote = Remotes:WaitForChild("InteractWithCat")
local CatFriendshipRemote = Remotes:WaitForChild("CatFriendshipUpdate")
local GetCatsRemote = Remotes:WaitForChild("GetCats")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local CAT_CHECK_INTERVAL = 60        -- Check for a new cat every minute
local CAT_SPAWN_BASE_CHANCE = 0.35   -- 35% base chance per check
local MAX_GARDEN_CATS = 5            -- Max cats in garden at once
local FRIENDSHIP_PER_INTERACT = 5    -- Friendship points per pet/interact
local INTERACT_COOLDOWN = 30         -- Seconds between interactions with same cat
local MAX_FRIENDSHIP = 100           -- Max friendship level

------------------------------------------------------------------------
-- Per-player cat state
------------------------------------------------------------------------

local playerGardenCats = {}      -- userId -> list of cat instances in their garden
local lastInteractTimes = {}      -- userId -> { catInstanceId -> lastInteractTime }

------------------------------------------------------------------------
-- Determine which cats can spawn based on player's current flowers
------------------------------------------------------------------------

local function getAttractableCats(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return {}
	end

	-- Collect all flower IDs currently in the garden
	local activeFlowers = {}
	for _, plot in pairs(data.garden.plots) do
		if plot.flowerId then
			activeFlowers[plot.flowerId] = true
		end
	end

	-- Find cats attracted by any active flower
	local attractable = {}
	local allCats = CatDatabase.GetAll()

	for _, catData in ipairs(allCats) do
		for _, attractFlower in ipairs(catData.attractedByFlowers or {}) do
			if activeFlowers[attractFlower] then
				table.insert(attractable, catData)
				break
			end
		end
	end

	return attractable
end

------------------------------------------------------------------------
-- Spawn a cat into the player's garden
------------------------------------------------------------------------

local function spawnCat(player, catData)
	local userId = player.UserId
	if not playerGardenCats[userId] then
		playerGardenCats[userId] = {}
	end

	-- Check cap
	if #playerGardenCats[userId] >= MAX_GARDEN_CATS then
		return nil
	end

	-- Check if this species is already in the garden
	for _, existing in ipairs(playerGardenCats[userId]) do
		if existing.species == catData.id then
			return nil  -- Already have this cat in garden
		end
	end

	-- Pick a random variant
	local variant = nil
	if catData.variants and #catData.variants > 0 then
		variant = catData.variants[math.random(1, #catData.variants)]
	end

	local catInstance = {
		instanceId = tostring(os.time()) .. "_" .. tostring(math.random(10000, 99999)),
		species = catData.id,
		name = catData.name,
		rarity = catData.rarity,
		personalityTrait = catData.personalityTrait,
		passiveBonus = catData.passiveBonus,
		variant = variant,
		friendship = 0,
		spawnedAt = os.time(),
	}

	table.insert(playerGardenCats[userId], catInstance)

	-- Give the cat a body in the garden (GardenCatRenderer)
	if _G.OnCatSpawned then
		task.spawn(_G.OnCatSpawned, player, catInstance)
	end

	-- Add to player's permanent collection
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data then
		_G.PlayerData.AddItem(player, "cats", {
			id = catData.id,
			species = catData.id,
			name = catData.name,
			rarity = catData.rarity,
			personalityTrait = catData.personalityTrait,
			passiveBonus = catData.passiveBonus,
			variant = variant,
			friendship = 0,
			acquiredAt = os.time(),
		})
	end

	-- Check if new discovery
	local isNewDiscovery = _G.PlayerData and _G.PlayerData.AddDiscovery(player, "Cats", catData.id)

	-- Notify systems
	if isNewDiscovery and _G.AchievementCheck then
		_G.AchievementCheck.Snapshot(player, "uniqueCatsDiscovered",
			_G.PlayerData.GetDiscoveryCount(player, "Cats"))
	end

	-- Notify client
	CatSpawnedRemote:FireClient(player, {
		instanceId = catInstance.instanceId,
		name = catData.name,
		species = catData.id,
		rarity = catData.rarity,
		personalityTrait = catData.personalityTrait,
		variant = variant,
		isNewDiscovery = isNewDiscovery,
	})

	-- Check 5 cats achievement
	if #playerGardenCats[userId] >= 5 and _G.AchievementCheck then
		_G.AchievementCheck.Event(player, "fiveCatsSimultaneous")
	end

	return catInstance
end

-- In Studio only: fire ServerStorage.DebugSpawnCat with (player, catId) to test a cat arriving
if game:GetService("RunService"):IsStudio() then
	local debugSpawn = Instance.new("BindableEvent")
	debugSpawn.Name = "DebugSpawnCat"
	debugSpawn.Parent = game:GetService("ServerStorage")
	debugSpawn.Event:Connect(function(player, catId)
		local catData = CatDatabase.GetById(catId)
		if player and catData then
			spawnCat(player, catData)
		end
	end)
end

------------------------------------------------------------------------
-- Cat spawn check loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(CAT_CHECK_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do
			local userId = player.UserId
			local gardenCats = playerGardenCats[userId] or {}

			if #gardenCats < MAX_GARDEN_CATS then
				-- Get attractable cats
				local attractable = getAttractableCats(player)
				if #attractable > 0 then
					-- Apply luck multiplier to spawn chance
					local rebirthMult = _G.PlayerData and _G.PlayerData.GetRebirthMultipliers(player) or {}
					local luckMult = rebirthMult.luck or 1
					local chance = CAT_SPAWN_BASE_CHANCE * luckMult

					if math.random() <= chance then
						-- Weighted random by rarity
						local totalWeight = 0
						for _, cat in ipairs(attractable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(cat.rarity)
							local weight = rarityData and rarityData.weight or 10
							totalWeight = totalWeight + weight
						end

						local roll = math.random() * totalWeight
						local cumulative = 0
						for _, cat in ipairs(attractable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(cat.rarity)
							local weight = rarityData and rarityData.weight or 10
							cumulative = cumulative + weight
							if roll <= cumulative then
								spawnCat(player, cat)
								break
							end
						end
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Cat interaction (petting / friendship)
------------------------------------------------------------------------

InteractWithCatRemote.OnServerEvent:Connect(function(player, catInstanceId)
	if type(catInstanceId) ~= "string" then
		return
	end

	local userId = player.UserId
	local gardenCats = playerGardenCats[userId]
	if not gardenCats then
		return
	end

	-- Find the cat
	local catInstance = nil
	for _, cat in ipairs(gardenCats) do
		if cat.instanceId == catInstanceId then
			catInstance = cat
			break
		end
	end

	if not catInstance then
		return
	end

	-- Check cooldown
	if not lastInteractTimes[userId] then
		lastInteractTimes[userId] = {}
	end
	local lastTime = lastInteractTimes[userId][catInstanceId] or 0
	if os.time() - lastTime < INTERACT_COOLDOWN then
		return
	end
	lastInteractTimes[userId][catInstanceId] = os.time()

	-- Increase friendship
	local oldFriendship = catInstance.friendship
	catInstance.friendship = math.min(catInstance.friendship + FRIENDSHIP_PER_INTERACT, MAX_FRIENDSHIP)
	local reachedMax = oldFriendship < MAX_FRIENDSHIP and catInstance.friendship >= MAX_FRIENDSHIP

	-- Update the cat in permanent inventory too
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.inventory and data.inventory.cats then
		for _, invCat in ipairs(data.inventory.cats) do
			if invCat.species == catInstance.species then
				invCat.friendship = catInstance.friendship
				break
			end
		end
	end

	-- Notify systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "BefriendCat", 1, {})
	end

	if reachedMax and _G.AchievementCheck then
		_G.AchievementCheck.Event(player, "maxFriendshipCat")

		-- Count total cats at max friendship for the multi-cat achievement
		local maxFriendshipCount = 0
		if data and data.inventory and data.inventory.cats then
			for _, invCat in ipairs(data.inventory.cats) do
				if (invCat.friendship or 0) >= MAX_FRIENDSHIP then
					maxFriendshipCount = maxFriendshipCount + 1
				end
			end
		end
		_G.AchievementCheck.Snapshot(player, "catsAtMaxFriendship", maxFriendshipCount)
	end

	-- Notify client
	CatFriendshipRemote:FireClient(player, {
		instanceId = catInstanceId,
		species = catInstance.species,
		friendship = catInstance.friendship,
		maxFriendship = MAX_FRIENDSHIP,
		reachedMax = reachedMax,
	})
end)

------------------------------------------------------------------------
-- Client requesting cat list
------------------------------------------------------------------------

GetCatsRemote.OnServerInvoke = function(player)
	local userId = player.UserId
	local gardenCats = playerGardenCats[userId] or {}

	local result = {}
	for _, cat in ipairs(gardenCats) do
		table.insert(result, {
			instanceId = cat.instanceId,
			species = cat.species,
			name = cat.name,
			rarity = cat.rarity,
			personalityTrait = cat.personalityTrait,
			variant = cat.variant,
			friendship = cat.friendship,
			maxFriendship = MAX_FRIENDSHIP,
		})
	end

	return result
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	playerGardenCats[player.UserId] = {}
	lastInteractTimes[player.UserId] = {}
end)

Players.PlayerRemoving:Connect(function(player)
	playerGardenCats[player.UserId] = nil
	lastInteractTimes[player.UserId] = nil
end)

print("[CatSpawner] Cat system initialized")

-- Hook for AdminSystem (server only)
_G.AdminSpawnCat = function(player, catId)
	local catData = CatDatabase.GetById(catId)
	if catData then
		return spawnCat(player, catData)
	end
	return nil
end
