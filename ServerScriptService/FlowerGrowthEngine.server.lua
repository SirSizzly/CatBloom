-- FlowerGrowthEngine.server.lua (ServerScriptService)
-- Core flower planting, growing, watering, harvesting, and hybridization.
-- Growth is real-time and persists through AFK / offline via os.time() delta.
-- Integrates with: Quests, Achievements, Tutorial, Collection, Rebirth.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))
-- Required outright rather than reached through _G, because a global that is
-- not there yet fails silently as a zero bonus and nobody would ever notice
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlantSeedRemote = Remotes:WaitForChild("PlantSeed")
local WaterPlantRemote = Remotes:WaitForChild("WaterPlant")
local HarvestFlowerRemote = Remotes:WaitForChild("HarvestFlower")

-- Cues are polish. A missing module turns them off rather than stopping growth.
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }
if not cuesModule then
	warn("[FlowerGrowthEngine] ServerStorage.WorldCues is missing, so its cues are off")
end

-- Streaks and finds: the numbers live in ServerStorage.HarvestExtras. Polish,
-- so a missing module means plain harvests rather than no harvests.
local extrasModule = ServerStorage:WaitForChild("HarvestExtras", 10)
local HarvestExtras = extrasModule and require(extrasModule)
if not HarvestExtras then
	warn("[FlowerGrowthEngine] ServerStorage.HarvestExtras is missing, so streaks and finds are off")
end
local streaks = {}   -- userId -> { count, lastAt }, never saved
local HarvestStreakRemote = Remotes:WaitForChild("HarvestStreak", 10)

-- Where a square is in the world, for a cue to land on it
local function plotPosition(player, slotIndex)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	local plots = lot and lot:FindFirstChild("Plots")
	local plotPart = plots and plots:FindFirstChild("Plot_" .. tostring(slotIndex))
	if plotPart and plotPart:IsA("BasePart") then
		return plotPart.Position + Vector3.new(0, plotPart.Size.Y / 2 + 0.6, 0)
	end
	return nil
end
local HybridizeRemote = Remotes:WaitForChild("HybridizeFlowers")
local GardenStateRemote = Remotes:WaitForChild("GardenStateUpdate")
local GetGardenStateRemote = Remotes:WaitForChild("GetGardenState")

------------------------------------------------------------------------
-- Constants
------------------------------------------------------------------------

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

-- Only used by the Voidbloom clearance check. Loaded with a timeout and a
-- stub, because this script plants every flower in the game and a bare
-- WaitForChild on a module that did not sync would take the whole thing down.
-- Without them the check passes, which is how the game behaved until today.
local DecorLayout, DecorationDatabase
do
	local module = ReplicatedStorage:WaitForChild("DecorLayout", 10)
	DecorLayout = module and require(module) or { Footprint = function() return 3.2, 3.2 end }
	module = ServerStorage:WaitForChild("DecorationDatabase", 10)
	DecorationDatabase = module and require(module) or { GetById = function() return nil end }
	if not module then
		warn("[FlowerGrowthEngine] no DecorationDatabase, Voidbloom clearance will be approximate")
	end
end

local MAX_PLOTS_DEFAULT = WorldConfig.Lot.BasePlots
local MAX_PLOTS_EXPANDED = WorldConfig.Lot.ExpandedPlots
local WATER_SPEED_BONUS = 0.15      -- 15% faster when watered
local WATER_COOLDOWN = 60            -- Can re-water every 60 seconds
local GROWTH_CHECK_INTERVAL = 5      -- Check growth every 5 seconds
local ExpConfig = require(ServerStorage:WaitForChild("ExpConfig"))

-- Garden exp from anywhere: harvests here, cats and butterflies elsewhere.
-- Handles the level up, which LevelUpShowcase turns into a moment.
_G.AddGardenExp = function(player, amount, reason)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or type(amount) ~= "number" or amount <= 0 then
		return
	end
	data.garden = data.garden or { plots = {}, level = 1, exp = 0 }
	data.garden.level = data.garden.level or 1
	data.garden.exp = (data.garden.exp or 0) + math.floor(amount + 0.5)
	-- A big lump can cross more than one level
	local needed = ExpConfig.NeededFor(data.garden.level)
	while data.garden.exp >= needed do
		data.garden.level = data.garden.level + 1
		data.garden.exp = data.garden.exp - needed
		needed = ExpConfig.NeededFor(data.garden.level)
		if _G.OnGardenLevelUp then
			local reached = data.garden.level
			task.defer(_G.OnGardenLevelUp, player, reached)
		end
	end
	if _G.LogAnalytics and reason then
		_G.LogAnalytics("GardenExp", player, { amount = amount, reason = reason })
	end
end
local GRID_COLUMNS = WorldConfig.Lot.GridColumns  -- Plots per row, shared with the world builder
local HYBRID_ATTEMPT_COOLDOWN = 300  -- Seconds between hybrid attempts on the same parent plots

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

-- Slots that touch the given slot (up, down, left, right) on the plot grid
local function getNeighborSlots(slotIndex, maxPlots)
	local neighbors = {}
	local column = (slotIndex - 1) % GRID_COLUMNS
	if column > 0 then
		table.insert(neighbors, slotIndex - 1)
	end
	if column < GRID_COLUMNS - 1 and slotIndex + 1 <= maxPlots then
		table.insert(neighbors, slotIndex + 1)
	end
	if slotIndex - GRID_COLUMNS >= 1 then
		table.insert(neighbors, slotIndex - GRID_COLUMNS)
	end
	if slotIndex + GRID_COLUMNS <= maxPlots then
		table.insert(neighbors, slotIndex + GRID_COLUMNS)
	end
	return neighbors
end

-- True when no flower grows next to any of the given slots (the slots themselves are ignored)
-- True when nothing the player has put down is within reach of a plot.
--
-- Voidbloom asks for a plot with nothing built near it, and the rule has been
-- in FlowerDatabase since the start without anything checking it, because
-- decorations used to sit on a grid that had no relation to the plots. Since
-- December 2 both are real positions in lot studs, so it can be checked.
--
-- Measured from the edges, not the centres: a cat tower is 9.6 studs across,
-- and a centre to centre test would let one overhang the plot it is supposed
-- to be clear of.
local DECORATION_CLEARANCE = 4

local function isPlotClearOfDecorations(data, slotIndex)
	local placed = data.decorations and data.decorations.placed
	if not placed or #placed == 0 then
		return true
	end
	local plot = WorldConfig.GetPlotLocalPosition(slotIndex)
	if not plot then
		return true
	end
	local plotHalf = (WorldConfig.Lot and WorldConfig.Lot.PlotSize or 4) / 2
	for _, deco in ipairs(placed) do
		local x, z = tonumber(deco.x), tonumber(deco.z)
		if x and z then
			local decoData = DecorationDatabase.GetById and DecorationDatabase.GetById(deco.decoId)
			local w, d = DecorLayout.Footprint(decoData)
			-- Rotated footprints are not worth the trouble here: take the
			-- larger side, which errs toward telling the player it is too
			-- close rather than letting a Voidbloom through next to a bench.
			local reach = math.max(w, d) / 2 + plotHalf + DECORATION_CLEARANCE
			local dx, dz = x - plot.X, z - plot.Z
			if (dx * dx + dz * dz) < (reach * reach) then
				return false
			end
		end
	end
	return true
end

local function areSlotsIsolated(data, slots, maxPlots)
	for _, slotIndex in ipairs(slots) do
		for _, neighbor in ipairs(getNeighborSlots(slotIndex, maxPlots)) do
			if not table.find(slots, neighbor) then
				local plot = data.garden.plots[tostring(neighbor)]
				if plot and plot.flowerId then
					return false
				end
			end
		end
	end
	return true
end

-- Every given slot must touch at least one other given slot
local function areSlotsAdjacent(slots, maxPlots)
	for _, slotIndex in ipairs(slots) do
		local touches = false
		for _, neighbor in ipairs(getNeighborSlots(slotIndex, maxPlots)) do
			if table.find(slots, neighbor) then
				touches = true
				break
			end
		end
		if not touches then
			return false
		end
	end
	return true
end

local function countUniqueFlowers(data)
	local seen, count = {}, 0
	for _, plot in pairs(data.garden.plots) do
		if plot.flowerId and not seen[plot.flowerId] then
			seen[plot.flowerId] = true
			count = count + 1
		end
	end
	return count
end

-- Is this flower growing anywhere in the garden outside the given slots?
local function gardenHasFlowerOutside(data, flowerId, slots)
	for slotKey, plot in pairs(data.garden.plots) do
		if plot.flowerId == flowerId and not table.find(slots, tonumber(slotKey)) then
			return true
		end
	end
	return false
end

-- Extra hybrid requirements from FlowerDatabase.HybridRecipes[n].conditions
local function checkRecipeConditions(player, data, recipe, slots, maxPlots)
	local conditions = recipe.conditions
	if not conditions then
		return true
	end
	if conditions.weather and (not _G.GetWeather or _G.GetWeather() ~= conditions.weather) then
		return false
	end
	if conditions.timeOfDay and (not _G.GetTimeOfDay or _G.GetTimeOfDay() ~= conditions.timeOfDay) then
		return false
	end
	if conditions.moonPhase and (not _G.GetMoonPhase or _G.GetMoonPhase() ~= conditions.moonPhase) then
		return false
	end
	if conditions.isolated and not areSlotsIsolated(data, slots, maxPlots) then
		return false
	end
	if conditions.noDecoration then
		for _, slot in ipairs(slots) do
			if not isPlotClearOfDecorations(data, slot) then
				return false
			end
		end
	end
	if conditions.decoratedGarden then
		local placed = data.decorations and data.decorations.placed
		if not placed or #placed == 0 then
			return false
		end
	end
	if conditions.minGardenLevel and (data.garden.level or 1) < conditions.minGardenLevel then
		return false
	end
	if conditions.minUniqueFlowers and countUniqueFlowers(data) < conditions.minUniqueFlowers then
		return false
	end
	if conditions.requiresPreviousHarvest then
		local history = data.garden.plotHistory or {}
		local found = false
		for _, slotIndex in ipairs(slots) do
			if (history[tostring(slotIndex)] or 0) > 0 then
				found = true
				break
			end
		end
		if not found then
			return false
		end
	end
	if conditions.minFlowersDiscovered
		and _G.PlayerData.GetDiscoveryCount(player, "Flowers") < conditions.minFlowersDiscovered then
		return false
	end
	if conditions.requiresAllWingDonations then
		local progress = data.museum and data.museum.wingProgress or {}
		for _, wingId in ipairs({ "BotanicalHall", "CatLounge", "ButterflyConservatory", "SeasonalGallery" }) do
			if (progress[wingId] or 0) <= 0 then
				return false
			end
		end
	end
	return true
end

-- Success chance for a recipe (bible Part 5 table), before the rebirth luck multiplier
local function getHybridChance(player, data, recipe, slots)
	local chances = FlowerDatabase.HybridChance[recipe.resultRarity]
	if not chances then
		return 0
	end
	local chance = chances.base
	if gardenHasFlowerOutside(data, "Cloverbloom", slots) then
		chance = math.max(chance, chances.cloverbloom)
	end
	if gardenHasFlowerOutside(data, "Honeyveil", slots) then
		chance = math.max(chance, chances.honeyveil)
	end
	if _G.HasGamePass and _G.HasGamePass(player, "DoubleLuck") then
		chance = math.max(chance, chances.doubleLuck)
	end
	return chance
end

local function getMaxPlots(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return MAX_PLOTS_DEFAULT
	end
	local hasPass = data.gamePasses and data.gamePasses.ExpandedGarden
	return WorldConfig.GetMaxPlots(data.garden, hasPass)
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

-- Sends the garden to its owner and lets the world renderer redraw the lot.
-- Every change to a garden goes through here.
local function pushGardenState(player, state)
	state = state or buildGardenStateForClient(player)
	if not state then
		return
	end
	GardenStateRemote:FireClient(player, state)
	if _G.OnGardenStateChanged then
		_G.OnGardenStateChanged(player, state)
	end
end

-- Lets other systems redraw a garden after changing it (the tutorial time skip)
_G.RefreshGarden = function(player)
	pushGardenState(player)
end

local function tellPlayer(player, title, message)
	if _G.Notify then
		_G.Notify(player, { type = "Garden", title = title, message = message, priority = "Normal" })
	end
end

-- Remote arguments may arrive as a number or as a table such as { plotId = 3 }
local function readSlot(value)
	if type(value) == "table" then
		value = value.slotIndex or value.plotId
	end
	local slotIndex = tonumber(value)
	if not slotIndex or slotIndex % 1 ~= 0 then
		return nil
	end
	return slotIndex
end

------------------------------------------------------------------------
-- PLANT a seed
------------------------------------------------------------------------

PlantSeedRemote.OnServerEvent:Connect(function(player, slotIndex, seedId)
	if type(slotIndex) == "table" then
		seedId = seedId or slotIndex.seedId
	end
	slotIndex = readSlot(slotIndex)
	if not slotIndex or type(seedId) ~= "string" then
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

	-- Special planting requirements (Mythic chains in the Flower Design Bible).
	local plantConditions = flowerData.plantConditions
	if plantConditions then
		if plantConditions.isolated and not areSlotsIsolated(data, { slotIndex }, maxPlots) then
			tellPlayer(player, "Not here", "This seed needs space. Plant it away from other flowers.")
			return
		end
		if plantConditions.noDecoration and not isPlotClearOfDecorations(data, slotIndex) then
			tellPlayer(player, "Too crowded", "This seed wants bare ground. Move what is near this plot, or try one further out.")
			return
		end
		if plantConditions.requiresEvent and not (_G.GetActiveEvent and _G.GetActiveEvent()) then
			tellPlayer(player, "Not yet", "This seed will only take root during a seasonal event.")
			return
		end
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

	pcall(WorldCues.Play, "seedPlanted", { to = player, parent = workspace, at = plotPosition(player, slotIndex) })
	-- The packet in the hand, shaken out and pressed in. Server side so a
	-- visitor sees you planting rather than seeing you stand still.
	if _G.PlayActionAnimation then
		_G.PlayActionAnimation(player, "plant", plotPosition(player, slotIndex))
	end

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
	pushGardenState(player)
end)

------------------------------------------------------------------------
-- WATER a plant
------------------------------------------------------------------------

WaterPlantRemote.OnServerEvent:Connect(function(player, slotIndex)
	slotIndex = readSlot(slotIndex)
	if not slotIndex then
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

	-- Watering takes water from the can. The can is filled at a well (WateringWell).
	if _G.UseWater and not _G.UseWater(player) then
		tellPlayer(player, "Your watering can is empty", "Fill it at the well in your garden, then come back.")
		return
	end

	plot.lastWatered = os.time()
	pcall(WorldCues.Play, "plotWatered", { to = player, parent = workspace, at = plotPosition(player, slotIndex) })
	if _G.PlayActionAnimation then
		_G.PlayActionAnimation(player, "water", plotPosition(player, slotIndex))
	end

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

	pushGardenState(player)
end)

------------------------------------------------------------------------
-- HARVEST a flower
------------------------------------------------------------------------

HarvestFlowerRemote.OnServerEvent:Connect(function(player, slotIndex)
	slotIndex = readSlot(slotIndex)
	if not slotIndex then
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

	-- Calculate sell price with the rebirth multiplier, and with today's flower
	-- of the day bonus when this is the species the wildflowers came up as.
	-- The bonus is deliberately quiet: the pill at the top of the screen says
	-- which species it is, and a notice on every harvest would nag.
	local dayBonus = DailyGardenConfig.HarvestBonusFor(flowerData.id)
	-- A streak: harvests within a few seconds of each other chain, and each
	-- link pays a little more, capped. The client is told so the pill can show it.
	local streakMult, streakCount = 1, 1
	if HarvestExtras then
		-- The Gardener's Rhythm upgrade lengthens the window, so there is
		-- more time to reach the next plot before the chain breaks
		local window = _G.GetToolValue and _G.GetToolValue(player, "streak") or nil
		local state, mult = HarvestExtras.Streak(streaks[player.UserId], os.clock(), window)
		streaks[player.UserId] = state
		streakMult, streakCount = mult, state.count
		if HarvestStreakRemote then
			HarvestStreakRemote:FireClient(player, { count = streakCount, multiplier = streakMult, window = window or HarvestExtras.STREAK_WINDOW })
		end
		-- The longest chain ever reached. A snapshot rather than a running
		-- total, because the thing worth a trophy is the best run, not the
		-- number of harvests that happened to land inside a window.
		if _G.AchievementCheck and _G.AchievementCheck.Snapshot then
			pcall(_G.AchievementCheck.Snapshot, player, "bestHarvestStreak", streakCount)
		end
	end
	local boostMult = _G.ServerBoost and _G.ServerBoost("petals") or 1
	-- Bountiful Harvest pass: a quarter more on every harvest (and the cat
	-- helpers work twice as fast, which CatHelpers reads for itself)
	local passMult = (_G.HasGamePass and _G.HasGamePass(player, "BountifulHarvest")) and 1.25 or 1
	local sellPrice = math.floor(flowerData.sellPrice * (rebirthMult.sellPrice or 1) * (1 + dayBonus) * streakMult * boostMult * passMult)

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
	-- Seasonal variants are tracked separately so they never count toward the 32 flower collection
	local discoveryCategory = flowerData.isVariant and "FlowerVariants" or "Flowers"
	local isNewDiscovery = _G.PlayerData.AddDiscovery(player, discoveryCategory, flowerData.id)

	-- Cat bonuses: a chance of a second bloom, a chance the seed comes back, extra garden exp
	local catBonuses = _G.GetCatBonuses and _G.GetCatBonuses(player) or {}
	if (catBonuses.harvestBonus or 0) > 0 and math.random() < catBonuses.harvestBonus then
		_G.PlayerData.AddItem(player, "flowers", {
			id = flowerData.id,
			name = flowerData.name,
			rarity = flowerData.rarity,
			harvestedAt = os.time(),
		})
		tellPlayer(player, "Bonus bloom!", "Your cats found a second " .. flowerData.name .. ".")
	end
	-- A harvest does not return its seed. It did for a morning on December 2
	-- and James took it back: a seed neutral garden plus the fairy replanting
	-- made a garden that ran for ever with nobody in it. Seeds come from the
	-- shop, the cart, finds in the dirt and the cats' seed bonus below, so
	-- keeping a garden planted is a thing the player does.
	-- A cat with a seed bonus turns up a spare, which is what grows a stock.
	if (catBonuses.seedBonus or 0) > 0 and not flowerData.isVariant and math.random() < catBonuses.seedBonus then
		_G.PlayerData.AddItem(player, "seeds", FlowerDatabase.GetSeedId(flowerData.id))
		tellPlayer(player, "An extra seed", "Your cats dug up a spare " .. flowerData.name .. " seed.")
	end

	-- Garden exp follows rarity, and a first discovery pays a lump on top
	local exp = ExpConfig.ForHarvest(flowerData.rarity) * (1 + (catBonuses.gardenExp or 0))
	if isNewDiscovery then
		exp = exp + ExpConfig.Discovery
	end
	_G.AddGardenExp(player, exp, "harvest")

	pcall(WorldCues.Play, "flowerHarvested", { to = player, parent = workspace, at = plotPosition(player, slotIndex), color = flowerData.color })

	-- Now and then there is something in the dirt under the flower
	if HarvestExtras then
		local find = HarvestExtras.RollFind(math.random, catBonuses.luck or 0)
		if find then
			local message = ""
			if find.petals then
				local amount = HarvestExtras.PetalsFor(find, math.random)
				_G.PlayerData.AddCurrency(player, "petals", amount)
				message = amount .. " Petals were tucked under the roots."
			elseif find.seedRarities then
				local options = {}
				for _, candidate in ipairs(FlowerDatabase.GetAll()) do
					if not candidate.isVariant and table.find(find.seedRarities, candidate.rarity) then
						table.insert(options, candidate)
					end
				end
				local pick = options[math.random(#options)]
				if pick then
					_G.PlayerData.AddItem(player, "seeds", FlowerDatabase.GetSeedId(pick.id))
					message = "A " .. pick.name .. " seed, dropped by some bird."
				end
			elseif find.dewdrops then
				_G.PlayerData.AddCurrency(player, "dewdrops", find.dewdrops)
				message = "A cat's toy, lost and found. Worth " .. find.dewdrops .. " Dewdrops to the right cat."
			elseif find.page then
				data.journal = data.journal or {}
				local pagesModule = ReplicatedStorage:FindFirstChild("JournalPages")
				local total = pagesModule and require(pagesModule).Count() or 12
				if (data.journal.pages or 0) >= total then
					-- The whole journal is found; the dirt gives Petals instead
					local petals = HarvestExtras.PetalsFor(HarvestExtras.FINDS[1], math.random)
					_G.PlayerData.AddCurrency(player, "petals", petals)
					message = petals .. " Petals, in an old tin."
				else
					data.journal.pages = (data.journal.pages or 0) + 1
					message = "Page " .. data.journal.pages .. " of " .. total .. ", soil stained and half legible. Read it in your Book."
				end
			end
			tellPlayer(player, find.title, message)
			pcall(WorldCues.Play, "dirtFind", { to = player, parent = workspace, at = plotPosition(player, slotIndex) })
			if _G.LogAnalytics then
				_G.LogAnalytics("DirtFind", player, { kind = find.id, species = flowerData.id })
			end
			if _G.AchievementCheck then
				_G.AchievementCheck.Increment(player, "dirtFinds", 1)
			end
		end
	end

	-- Clear the plot and remember that it has been harvested (Phoenixfire needs this)
	data.garden.plots[tostring(slotIndex)] = nil
	data.garden.plotHistory = data.garden.plotHistory or {}
	data.garden.plotHistory[tostring(slotIndex)] = (data.garden.plotHistory[tostring(slotIndex)] or 0) + 1

	-- Notify other systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "HarvestFlowers", 1, { rarity = flowerData.rarity })
		_G.QuestProgress(player, "CollectPetals", sellPrice, {})
		-- A harvest is the proof that a flower reached full bloom, and nothing
		-- else in the game was firing GrowRarity. Three quests in the pool read
		-- it (Green Thumb, Epic Bloom and the Legendary weekly) and until now a
		-- player who rolled one could never finish it.
		_G.QuestProgress(player, "GrowRarity", 1, { rarity = flowerData.rarity })
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "flowersHarvested", 1)
		_G.AchievementCheck.Increment(player, "totalPetalsEarned", sellPrice)
		if isNewDiscovery then
			_G.AchievementCheck.Snapshot(player, "uniqueFlowersDiscovered",
				_G.PlayerData.GetDiscoveryCount(player, "Flowers"))
			if _G.HybridHintOnDiscovery then
				_G.HybridHintOnDiscovery(player, flowerData.id)
			end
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
		if _G.GetTimeOfDay and _G.GetTimeOfDay() == "Night" and flowerData.families
			and table.find(flowerData.families, "NightGarden") then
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

	pushGardenState(player)
end)

------------------------------------------------------------------------
-- HYBRIDIZE two or three adjacent flowers
------------------------------------------------------------------------
-- Two ways to call it:
--   * One slot: the server looks at that flower and the grown flowers next to
--     it and finds a recipe by itself. Three-parent recipes are tried first.
--     This is what the "Cross Pollinate" prompt uses, so players never have to
--     pick parents by hand and recipes stay a discovery.
--   * Two or three slots, as (slotA, slotB, slotC) or { plotId1, plotId2, plotId3 }.

local function isReadyParent(data, slotIndex, maxPlots, rebirthMult)
	if slotIndex < 1 or slotIndex > maxPlots then
		return false
	end
	local plot = data.garden.plots[tostring(slotIndex)]
	if not plot or not plot.flowerId then
		return false
	end
	return getFlowerGrowthProgress(plot, rebirthMult) >= 1.0
end

-- Finds the best recipe that uses startSlot plus grown flowers touching the group
local function findRecipeAround(data, startSlot, maxPlots, rebirthMult)
	local nearby = {}
	for _, neighbor in ipairs(getNeighborSlots(startSlot, maxPlots)) do
		if isReadyParent(data, neighbor, maxPlots, rebirthMult) then
			table.insert(nearby, neighbor)
		end
	end

	local function flowerIdsOf(slots)
		local ids = {}
		for _, slotIndex in ipairs(slots) do
			table.insert(ids, data.garden.plots[tostring(slotIndex)].flowerId)
		end
		return ids
	end

	-- Three parents: start + a neighbor + a flower touching either of them
	for _, second in ipairs(nearby) do
		local thirdOptions = {}
		for _, candidate in ipairs(getNeighborSlots(startSlot, maxPlots)) do
			table.insert(thirdOptions, candidate)
		end
		for _, candidate in ipairs(getNeighborSlots(second, maxPlots)) do
			table.insert(thirdOptions, candidate)
		end
		for _, third in ipairs(thirdOptions) do
			if third ~= startSlot and third ~= second and isReadyParent(data, third, maxPlots, rebirthMult) then
				local slots = { startSlot, second, third }
				local recipe = FlowerDatabase.FindHybridRecipe(flowerIdsOf(slots))
				if recipe then
					return recipe, slots
				end
			end
		end
	end

	-- Two parents
	for _, second in ipairs(nearby) do
		local slots = { startSlot, second }
		local recipe = FlowerDatabase.FindHybridRecipe(flowerIdsOf(slots))
		if recipe then
			return recipe, slots
		end
	end

	return nil, nil
end

HybridizeRemote.OnServerEvent:Connect(function(player, slotA, slotB, slotC)
	if type(slotA) == "table" then
		slotA, slotB, slotC = slotA.plotId1 or slotA.slotIndex or slotA.plotId, slotA.plotId2, slotA.plotId3
	end

	local slots = {}
	for _, raw in ipairs({ slotA, slotB, slotC }) do
		local slotIndex = tonumber(raw)
		if not slotIndex or slotIndex % 1 ~= 0 or table.find(slots, slotIndex) then
			return
		end
		table.insert(slots, slotIndex)
	end
	if #slots < 1 then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return
	end

	local maxPlots = getMaxPlots(player)
	local rebirthMult = _G.PlayerData.GetRebirthMultipliers(player)
	local now = os.time()

	local recipe = nil
	if #slots == 1 then
		if not isReadyParent(data, slots[1], maxPlots, rebirthMult) then
			return
		end
		recipe, slots = findRecipeAround(data, slots[1], maxPlots, rebirthMult)
		if not recipe then
			tellPlayer(player, "Nothing happened", "These flowers do not react to each other. Try different neighbors.")
			return
		end
	else
		for _, slotIndex in ipairs(slots) do
			if not isReadyParent(data, slotIndex, maxPlots, rebirthMult) then
				return
			end
		end
		-- Parents must be planted next to each other
		if not areSlotsAdjacent(slots, maxPlots) then
			return
		end
		local flowerIds = {}
		for _, slotIndex in ipairs(slots) do
			table.insert(flowerIds, data.garden.plots[tostring(slotIndex)].flowerId)
		end
		recipe = FlowerDatabase.FindHybridRecipe(flowerIds)
		if not recipe then
			tellPlayer(player, "Nothing happened", "These flowers do not react to each other. Try different neighbors.")
			return
		end
	end

	-- Parents must be off cooldown
	local plots = {}
	for _, slotIndex in ipairs(slots) do
		local plot = data.garden.plots[tostring(slotIndex)]
		if plot.lastHybridAttempt and (now - plot.lastHybridAttempt) < HYBRID_ATTEMPT_COOLDOWN then
			local minutes = math.ceil((HYBRID_ATTEMPT_COOLDOWN - (now - plot.lastHybridAttempt)) / 60)
			tellPlayer(player, "Still resting", "These flowers need about " .. minutes .. " more min before another try.")
			return
		end
		table.insert(plots, plot)
	end

	if not checkRecipeConditions(player, data, recipe, slots, maxPlots) then
		tellPlayer(player, "So close", "The flowers stirred, but something about this moment or place is not right.")
		return
	end

	local resultFlower = FlowerDatabase.GetById(recipe.result)
	if not resultFlower then
		return
	end

	-- One roll per cooldown window
	for _, plot in ipairs(plots) do
		plot.lastHybridAttempt = now
	end

	local chance = math.min(1, getHybridChance(player, data, recipe, slots) * (rebirthMult.luck or 1) * (_G.ServerBoost and _G.ServerBoost("hybridLuck") or 1))
	if math.random() > chance then
		-- Hybridization failed. Parents stay planted and can try again after the cooldown.
		tellPlayer(player, "No luck this time", "The pollen did not take. Try again in a few minutes.")
		pushGardenState(player)
		return
	end

	-- Consume the parent flowers (clear the plots)
	for _, slotIndex in ipairs(slots) do
		data.garden.plots[tostring(slotIndex)] = nil
	end

	-- Add the hybrid result as a seed in inventory
	_G.PlayerData.AddItem(player, "seeds", FlowerDatabase.GetSeedId(resultFlower.id))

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
	if _G.Notify then
		_G.Notify(player, {
			type = "Garden",
			title = "New hybrid seed!",
			message = "Your flowers produced a " .. resultFlower.name .. " seed.",
			priority = "High",
		})
	end

	pushGardenState(player)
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
			pushGardenState(player)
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
