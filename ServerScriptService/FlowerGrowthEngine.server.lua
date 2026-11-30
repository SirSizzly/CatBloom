-- FlowerGrowthEngine.server.lua (ServerScriptService)
-- Core flower planting, growing, watering, harvesting, and hybridization.
-- Growth is real-time and persists through AFK / offline via os.time() delta.
-- Integrates with: Quests, Achievements, Tutorial, Collection, Rebirth.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlantSeedRemote = Remotes:WaitForChild("PlantSeed")
local WaterPlantRemote = Remotes:WaitForChild("WaterPlant")
local HarvestFlowerRemote = Remotes:WaitForChild("HarvestFlower")
local HybridizeRemote = Remotes:WaitForChild("HybridizeFlowers")
local GardenStateRemote = Remotes:WaitForChild("GardenStateUpdate")
local GetGardenStateRemote = Remotes:WaitForChild("GetGardenState")

------------------------------------------------------------------------
-- Constants
------------------------------------------------------------------------

local MAX_PLOTS_DEFAULT = 12
local MAX_PLOTS_EXPANDED = 24
local WATER_SPEED_BONUS = 0.15      -- 15% faster when watered
local WATER_COOLDOWN = 60            -- Can re-water every 60 seconds
local GROWTH_CHECK_INTERVAL = 5      -- Check growth every 5 seconds
local GARDEN_EXP_PER_HARVEST = 10

-- Growth stage thresholds (percentage of total growth time)
local GROWTH_STAGES = {
	{ name = "Seed", threshold = 0 },
	{ name = "Sprout", threshold = 0.25 },
	{ name = "Budding", threshold = 0.50 },
	{ name = "Blooming", threshold = 0.75 },
	{ name = "Harvestable", threshold = 1.0 },
}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function getGrowthStage(progress)
	local stageName = "Seed"
	for _, stage in ipairs(GROWTH_STAGES) do
		if progress >= stage.threshold then
			stageName = stage.name
		end
	end
	return stageName
end

local function getFlowerGrowthProgress(plot, rebirthMultipliers)
	if not plot or not plot.flowerId or not plot.plantedAt then
		return 0
	end

	local flowerData = FlowerDatabase.GetById(plot.flowerId)
	if not flowerData then
		return 0
	end

	local elapsed = os.time() - plot.plantedAt
	local growthTime = flowerData.growthTime

	-- Apply rebirth growth speed bonus
	local speedMult = rebirthMultipliers and rebirthMultipliers.growthSpeed or 1
	growthTime = growthTime / speedMult

	-- Apply watering bonus
	if plot.lastWatered and (os.time() - plot.lastWatered) < growthTime then
		growthTime = growthTime * (1 - WATER_SPEED_BONUS)
	end

	local progress = math.clamp(elapsed / growthTime, 0, 1)
	return progress
end

local function checkBloomConditions(flowerData)
	if not flowerData.bloomConditions then
		return true  -- No special conditions
	end

	local conditions = flowerData.bloomConditions

	-- Check weather condition
	if conditions.weather and _G.GetWeather then
		local currentWeather = _G.GetWeather()
		if currentWeather ~= conditions.weather then
			return false
		end
	end

	-- Check time of day condition
	if conditions.timeOfDay and _G.GetTimeOfDay then
		local currentTime = _G.GetTimeOfDay()
		if currentTime ~= conditions.timeOfDay then
			return false
		end
	end

	-- Check season condition
	if conditions.season and _G.GetSeason then
		local currentSeason = _G.GetSeason()
		if currentSeason ~= conditions.season then
			return false
		end
	end

	return true
end

local function getMaxPlots(player)
	-- Check for expanded garden game pass
	-- In production, check MarketplaceService:UserOwnsGamePassAsync
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.gamePasses and data.gamePasses.ExpandedGarden then
		return MAX_PLOTS_EXPANDED
	end
	return MAX_PLOTS_DEFAULT
end

------------------------------------------------------------------------
-- Build the garden state to send to client
------------------------------------------------------------------------

local function buildGardenStateForClient(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end

	local rebirthMult = _G.PlayerData.GetRebirthMultipliers(player)
	local plots = data.garden and data.garden.plots or {}
	local clientPlots = {}

	for slotIndex, plot in pairs(plots) do
		if plot.flowerId then
			local flowerData = FlowerDatabase.GetById(plot.flowerId)
			local progress = getFlowerGrowthProgress(plot, rebirthMult)
			local stage = getGrowthStage(progress)
			local canHarvest = progress >= 1.0 and checkBloomConditions(flowerData)

			clientPlots[slotIndex] = {
				slotIndex = slotIndex,
				flowerId = plot.flowerId,
				flowerName = flowerData and flowerData.name or "Unknown",
				rarity = flowerData and flowerData.rarity or "Common",
				color = flowerData and flowerData.color or nil,
				progress = progress,
				stage = stage,
				canHarvest = canHarvest,
				canWater = plot.lastWatered == nil or (os.time() - (plot.lastWatered or 0)) > WATER_COOLDOWN,
				bloomBlocked = progress >= 1.0 and not checkBloomConditions(flowerData),
			}
		end
	end

	return {
		plots = clientPlots,
		level = data.garden.level or 1,
		exp = data.garden.exp or 0,
		maxPlots = getMaxPlots(player),
	}
end

------------------------------------------------------------------------
-- PLANT a seed
------------------------------------------------------------------------

PlantSeedRemote.OnServerEvent:Connect(function(player, slotIndex, seedId)
	if type(slotIndex) ~= "number" or type(seedId) ~= "string" then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end

	-- Validate slot
	local maxPlots = getMaxPlots(player)
	if slotIndex < 1 or slotIndex > maxPlots then
		return
	end

	-- Check if slot is empty
	if not data.garden then
		data.garden = { plots = {}, level = 1, exp = 0 }
	end
	if not data.garden.plots then
		data.garden.plots = {}
	end

	local existingPlot = data.garden.plots[tostring(slotIndex)]
	if existingPlot and existingPlot.flowerId then
		return  -- Slot occupied
	end

	-- Check player has the seed
	if not _G.PlayerData.HasItem(player, "seeds", seedId) then
		return
	end

	-- Look up what flower this seed grows
	local flowerId = string.gsub(seedId, "Seed$", "")
	local flowerData = FlowerDatabase.GetById(flowerId)
	if not flowerData then
		return
	end

	-- Remove seed from inventory
	_G.PlayerData.RemoveItem(player, "seeds", seedId)

	-- Plant it
	data.garden.plots[tostring(slotIndex)] = {
		flowerId = flowerId,
		plantedAt = os.time(),
		lastWatered = nil,
		growthStage = "Seed",
	}

	-- Notify other systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "PlantSeeds", 1, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "seedsPlanted", 1)
	end
	if _G.TutorialAction then
		_G.TutorialAction(player, "planted_seed")
	end

	-- Send updated state to client
	GardenStateRemote:FireClient(player, buildGardenStateForClient(player))
end)

------------------------------------------------------------------------
-- WATER a plant
------------------------------------------------------------------------

WaterPlantRemote.OnServerEvent:Connect(function(player, slotIndex)
	if type(slotIndex) ~= "number" then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return
	end

	local plot = data.garden.plots[tostring(slotIndex)]
	if not plot or not plot.flowerId then
		return
	end

	-- Check water cooldown
	if plot.lastWatered and (os.time() - plot.lastWatered) < WATER_COOLDOWN then
		return
	end

	plot.lastWatered = os.time()

	-- Notify other systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "WaterPlants", 1, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "plantsWatered", 1)
	end
	if _G.TutorialAction then
		_G.TutorialAction(player, "watered_plant")
	end

	GardenStateRemote:FireClient(player, buildGardenStateForClient(player))
end)

------------------------------------------------------------------------
-- HARVEST a flower
------------------------------------------------------------------------

HarvestFlowerRemote.OnServerEvent:Connect(function(player, slotIndex)
	if type(slotIndex) ~= "number" then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return
	end

	local plot = data.garden.plots[tostring(slotIndex)]
	if not plot or not plot.flowerId then
		return
	end

	local flowerData = FlowerDatabase.GetById(plot.flowerId)
	if not flowerData then
		return
	end

	local rebirthMult = _G.PlayerData.GetRebirthMultipliers(player)
	local progress = getFlowerGrowthProgress(plot, rebirthMult)

	if progress < 1.0 then
		return  -- Not fully grown
	end

	if not checkBloomConditions(flowerData) then
		return  -- Bloom conditions not met
	end

	-- Calculate sell price with rebirth multiplier
	local sellPrice = math.floor(flowerData.sellPrice * (rebirthMult.sellPrice or 1))

	-- Add flower to inventory
	_G.PlayerData.AddItem(player, "flowers", {
		id = flowerData.id,
		name = flowerData.name,
		rarity = flowerData.rarity,
		harvestedAt = os.time(),
	})

	-- Add currency
	_G.PlayerData.AddCurrency(player, "petals", sellPrice)

	-- Check for new discovery
	local isNewDiscovery = _G.PlayerData.AddDiscovery(player, "Flowers", flowerData.id)

	-- Add garden exp
	data.garden.exp = (data.garden.exp or 0) + GARDEN_EXP_PER_HARVEST
	-- Level up check (every 100 exp)
	local expForLevel = data.garden.level * 100
	if data.garden.exp >= expForLevel then
		data.garden.level = data.garden.level + 1
		data.garden.exp = data.garden.exp - expForLevel
	end

	-- Clear the plot
	data.garden.plots[tostring(slotIndex)] = nil

	-- Notify other systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "HarvestFlowers", 1, { rarity = flowerData.rarity })
		_G.QuestProgress(player, "CollectPetals", sellPrice, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "flowersHarvested", 1)
		_G.AchievementCheck.Increment(player, "totalPetalsEarned", sellPrice)
		if isNewDiscovery then
			_G.AchievementCheck.Snapshot(player, "uniqueFlowersDiscovered",
				_G.PlayerData.GetDiscoveryCount(player, "Flowers"))
		end
		-- Rarity-specific tracking
		if flowerData.rarity == "Legendary" then
			_G.AchievementCheck.Increment(player, "legendaryFlowersGrown", 1)
		elseif flowerData.rarity == "Mythic" then
			_G.AchievementCheck.Increment(player, "mythicFlowersGrown", 1)
		end
		-- Weather-based secret achievements
		if _G.GetWeather and _G.GetWeather() == "Rain" then
			local stats = data.achievements and data.achievements.stats or {}
			local rainCount = (stats._rainHarvestCount or 0) + 1
			stats._rainHarvestCount = rainCount
			if rainCount >= 5 then
				_G.AchievementCheck.Event(player, "rainHarvest5")
			end
		end
		-- Night bloom secret achievement
		if _G.GetTimeOfDay and _G.GetTimeOfDay() == "Night" and flowerData.bloomConditions
			and flowerData.bloomConditions.timeOfDay == "Night" then
			_G.AchievementCheck.Event(player, "nightBloomHarvested")
		end
	end
	if _G.TutorialAction then
		_G.TutorialAction(player, "harvested_flower")
	end

	-- Check if garden is now fully planted (secret achievement)
	local allPlotsFull = true
	local maxPlots = getMaxPlots(player)
	for i = 1, maxPlots do
		if not data.garden.plots[tostring(i)] or not data.garden.plots[tostring(i)].flowerId then
			allPlotsFull = false
			break
		end
	end
	-- (We just cleared a plot, so this won't trigger here, but left for the plant handler)

	GardenStateRemote:FireClient(player, buildGardenStateForClient(player))
end)

------------------------------------------------------------------------
-- HYBRIDIZE two adjacent flowers
------------------------------------------------------------------------

HybridizeRemote.OnServerEvent:Connect(function(player, slotA, slotB)
	if type(slotA) ~= "number" or type(slotB) ~= "number" then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return
	end

	local plotA = data.garden.plots[tostring(slotA)]
	local plotB = data.garden.plots[tostring(slotB)]
	if not plotA or not plotA.flowerId or not plotB or not plotB.flowerId then
		return
	end

	-- Both must be harvestable
	local rebirthMult = _G.PlayerData.GetRebirthMultipliers(player)
	local progressA = getFlowerGrowthProgress(plotA, rebirthMult)
	local progressB = getFlowerGrowthProgress(plotB, rebirthMult)
	if progressA < 1.0 or progressB < 1.0 then
		return
	end

	-- Look up hybrid recipes
	local recipes = FlowerDatabase.GetHybridRecipes()
	local resultFlowerId = nil

	for _, recipe in ipairs(recipes) do
		local matchAB = (recipe.parentA == plotA.flowerId and recipe.parentB == plotB.flowerId)
		local matchBA = (recipe.parentA == plotB.flowerId and recipe.parentB == plotA.flowerId)
		if matchAB or matchBA then
			-- Roll probability with luck multiplier
			local chance = recipe.probability * (rebirthMult.luck or 1)
			if math.random() <= chance then
				resultFlowerId = recipe.result
			end
			break
		end
	end

	if not resultFlowerId then
		-- Hybridization failed, nothing happens
		return
	end

	local resultFlower = FlowerDatabase.GetById(resultFlowerId)
	if not resultFlower then
		return
	end

	-- Consume both parent flowers (clear the plots)
	data.garden.plots[tostring(slotA)] = nil
	data.garden.plots[tostring(slotB)] = nil

	-- Add the hybrid result as a seed in inventory
	_G.PlayerData.AddItem(player, "seeds", resultFlowerId .. "Seed")

	-- Notify systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "Hybridize", 1, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "flowersHybridized", 1)
		if resultFlower.rarity == "Legendary" then
			_G.AchievementCheck.Event(player, "hybridizedLegendary")
		end
	end

	GardenStateRemote:FireClient(player, buildGardenStateForClient(player))
end)

------------------------------------------------------------------------
-- Client requesting full garden state
------------------------------------------------------------------------

GetGardenStateRemote.OnServerInvoke = function(player)
	return buildGardenStateForClient(player)
end

------------------------------------------------------------------------
-- Periodic growth update broadcast (every few seconds for active players)
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(GROWTH_CHECK_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			local state = buildGardenStateForClient(player)
			if state then
				GardenStateRemote:FireClient(player, state)
			end
		end
	end
end)

------------------------------------------------------------------------
-- Check for full garden on planting (secret achievement)
------------------------------------------------------------------------

-- Hook into PlantSeed above already handles planting.
-- After a plant, re-check if all plots are now full.
-- This is handled via a deferred check.

task.spawn(function()
	while true do
		task.wait(10)
		for _, player in ipairs(Players:GetPlayers()) do
			local data = _G.PlayerData and _G.PlayerData.GetData(player)
			if data and data.garden and data.garden.plots then
				local maxPlots = getMaxPlots(player)
				local allFull = true
				for i = 1, maxPlots do
					local plot = data.garden.plots[tostring(i)]
					if not plot or not plot.flowerId then
						allFull = false
						break
					end
				end
				if allFull and maxPlots > 0 and _G.AchievementCheck then
					_G.AchievementCheck.Event(player, "gardenFullyPlanted")
				end
			end
		end
	end
end)

print("[FlowerGrowthEngine] Flower system initialized")
