-- ButterflySpawner.server.lua (ServerScriptService)
-- Butterflies are attracted by specific flower combinations, weather, and seasons.
-- Players catch them with a timed net mechanic. Purely collectible (museum/trading).
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ButterflySpawnedRemote = Remotes:WaitForChild("ButterflySpawned")
local AttemptCatchRemote = Remotes:WaitForChild("AttemptCatch")
local ButterflyCaughtRemote = Remotes:WaitForChild("ButterflyCaught")
local ButterflyCatchFailedRemote = Remotes:WaitForChild("ButterflyCatchFailed")
local GetButterfliesRemote = Remotes:WaitForChild("GetButterflies")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local BUTTERFLY_CHECK_INTERVAL = 90   -- Check for spawn every 90 seconds
local SPAWN_BASE_CHANCE = 0.35        -- 35% base chance per check
local MAX_ACTIVE_BUTTERFLIES = 3      -- Max butterflies visible at once per player
local DESPAWN_TIME = 30               -- Butterfly leaves after 30 seconds if not caught

------------------------------------------------------------------------
-- Per-player butterfly state
------------------------------------------------------------------------

-- activeButterflies[userId] = { { instanceId, species, spawnedAt, catchWindow, caught } }
local activeButterflies = {}

------------------------------------------------------------------------
-- Determine which butterflies can spawn based on garden and conditions
------------------------------------------------------------------------

local function getSpawnableButterflies(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return {}
	end

	-- Collect active flower IDs
	local activeFlowers = {}
	for _, plot in pairs(data.garden.plots) do
		if plot.flowerId then
			activeFlowers[plot.flowerId] = true
		end
	end

	-- Current conditions
	local currentWeather = _G.GetWeather and _G.GetWeather() or "Sunny"
	local currentSeason = _G.GetSeason and _G.GetSeason() or "Spring"
	local currentTimeOfDay = _G.GetTimeOfDay and _G.GetTimeOfDay() or "Day"

	local spawnable = {}
	local allButterflies = ButterflyDatabase.GetAll()

	for _, bfData in ipairs(allButterflies) do
		-- Check if attracted by any active flower
		local flowerMatch = false
		for _, attractFlower in ipairs(bfData.attractedByFlowers or {}) do
			if activeFlowers[attractFlower] then
				flowerMatch = true
				break
			end
		end

		if flowerMatch then
			-- Check weather condition
			local weatherOk = true
			if bfData.weatherCondition and bfData.weatherCondition ~= currentWeather then
				weatherOk = false
			end

			-- Check season condition
			local seasonOk = true
			if bfData.seasonCondition and bfData.seasonCondition ~= currentSeason then
				seasonOk = false
			end

			-- Check time of day condition (night moths and similar)
			local timeOk = true
			if bfData.timeCondition and bfData.timeCondition ~= currentTimeOfDay then
				timeOk = false
			end

			if weatherOk and seasonOk and timeOk then
				table.insert(spawnable, bfData)
			end
		end
	end

	return spawnable
end

------------------------------------------------------------------------
-- Spawn a butterfly for a player
------------------------------------------------------------------------

local function spawnButterfly(player, bfData)
	local userId = player.UserId
	if not activeButterflies[userId] then
		activeButterflies[userId] = {}
	end

	if #activeButterflies[userId] >= MAX_ACTIVE_BUTTERFLIES then
		return nil
	end

	local instance = {
		instanceId = "bf_" .. tostring(os.time()) .. "_" .. tostring(math.random(10000, 99999)),
		species = bfData.id,
		name = bfData.name,
		rarity = bfData.rarity,
		catchWindow = bfData.catchDifficulty or 3,
		spawnedAt = os.time(),
		caught = false,
		expired = false,
	}

	table.insert(activeButterflies[userId], instance)

	-- The butterfly hovers somewhere over the player's own garden lot
	local position = nil
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if lot and lot:GetAttribute("LotIndex") then
		-- Somewhere over the land the player owns, never out in the wild meadow
		local WorldConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("WorldConfig"))
		local maxPlots = _G.GetMaxPlots and _G.GetMaxPlots(player) or WorldConfig.Lot.BasePlots
		local backZ = WorldConfig.GetGardenBackZ(maxPlots)
		position = (WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex")) * CFrame.new(
			(math.random() - 0.5) * 30, 5.5, 22 + math.random() * math.max(backZ - 24, 2))).Position
	elseif player.Character then
		position = player.Character:GetPivot().Position + Vector3.new(0, 5, 0)
	end
	instance.position = position

	-- Notify client
	ButterflySpawnedRemote:FireClient(player, {
		instanceId = instance.instanceId,
		position = position,
		name = bfData.name,
		species = bfData.id,
		rarity = bfData.rarity,
		wingColor = bfData.wingColor,
		wingPattern = bfData.wingPattern,
		catchWindow = instance.catchWindow,
		despawnTime = DESPAWN_TIME,
	})

	-- Auto-despawn after timeout
	task.delay(DESPAWN_TIME, function()
		if not instance.caught and not instance.expired then
			instance.expired = true
			-- Remove from active list
			local list = activeButterflies[userId]
			if list then
				for i, bf in ipairs(list) do
					if bf.instanceId == instance.instanceId then
						table.remove(list, i)
						break
					end
				end
			end
		end
	end)

	return instance
end

------------------------------------------------------------------------
-- Catch attempt from client
------------------------------------------------------------------------

AttemptCatchRemote.OnServerEvent:Connect(function(player, instanceId)
	if type(instanceId) ~= "string" then
		return
	end

	local userId = player.UserId
	local list = activeButterflies[userId]
	if not list then
		return
	end

	-- Find the butterfly
	local bfInstance = nil
	local bfIndex = nil
	for i, bf in ipairs(list) do
		if bf.instanceId == instanceId then
			bfInstance = bf
			bfIndex = i
			break
		end
	end

	if not bfInstance then
		ButterflyCatchFailedRemote:FireClient(player, {
			instanceId = instanceId,
			reason = "Butterfly has already left.",
		})
		return
	end

	if bfInstance.caught then
		return
	end

	if bfInstance.expired then
		ButterflyCatchFailedRemote:FireClient(player, {
			instanceId = instanceId,
			reason = "Too slow! The butterfly flew away.",
		})
		return
	end

	-- Validate timing: player must attempt within the catch window from spawn
	local elapsed = os.time() - bfInstance.spawnedAt
	if elapsed > DESPAWN_TIME then
		bfInstance.expired = true
		ButterflyCatchFailedRemote:FireClient(player, {
			instanceId = instanceId,
			reason = "The butterfly already flew away.",
		})
		return
	end

	-- Success! Apply luck multiplier to make rarer catches slightly easier
	-- (The catch window was already set by difficulty; luck could add bonus time)
	bfInstance.caught = true

	-- Remove from active list
	table.remove(list, bfIndex)

	-- Get butterfly data
	local bfData = ButterflyDatabase.GetById(bfInstance.species)

	-- Add to inventory
	if _G.PlayerData then
		_G.PlayerData.AddItem(player, "butterflies", {
			id = bfInstance.species,
			name = bfInstance.name,
			rarity = bfInstance.rarity,
			caughtAt = os.time(),
		})
	end

	-- Check for new discovery
	local isNewDiscovery = _G.PlayerData and _G.PlayerData.AddDiscovery(player, "Butterflies", bfInstance.species)

	-- Notify systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "CatchButterflies", 1, { rarity = bfInstance.rarity })
	end

	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "butterfliesCaught", 1)
		if isNewDiscovery then
			_G.AchievementCheck.Snapshot(player, "uniqueButterfliesDiscovered",
				_G.PlayerData.GetDiscoveryCount(player, "Butterflies"))
		end
		-- Rarity-specific
		local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
		if (rarityOrder[bfInstance.rarity] or 0) >= 3 then
			_G.AchievementCheck.Increment(player, "rareButterfliesCaught", 1)
		end
		if bfInstance.rarity == "Mythic" then
			_G.AchievementCheck.Event(player, "mythicButterflyCaught")
		end
	end

	if _G.TutorialAction then
		_G.TutorialAction(player, "caught_butterfly")
	end

	-- Notify client
	ButterflyCaughtRemote:FireClient(player, {
		instanceId = instanceId,
		name = bfInstance.name,
		species = bfInstance.species,
		rarity = bfInstance.rarity,
		isNewDiscovery = isNewDiscovery,
	})
end)

------------------------------------------------------------------------
-- Butterfly spawn check loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(BUTTERFLY_CHECK_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do
			local userId = player.UserId
			local active = activeButterflies[userId] or {}

			if #active < MAX_ACTIVE_BUTTERFLIES then
				local spawnable = getSpawnableButterflies(player)
				if #spawnable > 0 then
					local rebirthMult = _G.PlayerData and _G.PlayerData.GetRebirthMultipliers(player) or {}
					local luckMult = rebirthMult.luck or 1
					local chance = SPAWN_BASE_CHANCE * luckMult

					if math.random() <= chance then
						-- Weighted random by rarity
						local totalWeight = 0
						for _, bf in ipairs(spawnable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(bf.rarity)
							local weight = rarityData and rarityData.weight or 10
							totalWeight = totalWeight + weight
						end

						local roll = math.random() * totalWeight
						local cumulative = 0
						for _, bf in ipairs(spawnable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(bf.rarity)
							local weight = rarityData and rarityData.weight or 10
							cumulative = cumulative + weight
							if roll <= cumulative then
								spawnButterfly(player, bf)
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
-- Client requesting butterfly collection
------------------------------------------------------------------------

GetButterfliesRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.inventory then
		return {}
	end
	return data.inventory.butterflies or {}
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	activeButterflies[player.UserId] = {}
end)

Players.PlayerRemoving:Connect(function(player)
	activeButterflies[player.UserId] = nil
end)

print("[ButterflySpawner] Butterfly system initialized")

-- Hook for AdminSystem (server only)
_G.AdminSpawnButterfly = function(player, butterflyId)
	local bfData = ButterflyDatabase.GetById(butterflyId)
	if bfData then
		return spawnButterfly(player, bfData)
	end
	return nil
end
