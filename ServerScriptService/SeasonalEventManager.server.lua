-- SeasonalEventManager.server.lua (ServerScriptService)
-- Reusable seasonal event framework for CatBloom
-- Manages timed events with exclusive items, bonuses, and quest chains

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create remotes if they do not exist yet
local function ensureRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local EventSyncRemote = ensureRemote("EventSync", "RemoteEvent")
local GetEventInfoRemote = ensureRemote("GetEventInfo", "RemoteFunction")
local GetEventQuestsRemote = ensureRemote("GetEventQuests", "RemoteFunction")
local ClaimEventQuestRewardRemote = ensureRemote("ClaimEventQuestReward", "RemoteFunction")

------------------------------------------------------------
-- Event definitions
------------------------------------------------------------

local EventDefinitions = {
	{
		id = "CherryBlossomFestival",
		name = "Cherry Blossom Festival",
		startMonth = 3, startDay = 20,
		endMonth = 4, endDay = 10,
		theme = "Spring",
		themeColor = Color3.fromRGB(255, 183, 197),
		exclusiveFlowers = { "SakuraPetalune", "SpringMoonpetal" },
		exclusiveCats = { "pink_tabby_variant" },
		exclusiveButterflies = { "sakura_swallowtail" },
		exclusiveDecorations = { "blossom_arch", "lantern_pink", "sakura_bench" },
		exclusiveCosmetics = { "CherryBlossomCrown", "PetalTrail" },
		bonuses = {
			growthSpeed = 1.20,
			luck = 1.0,
			sellPrice = 1.0,
		},
		quests = {
			{
				id = "event_cherry_1",
				title = "Blossom Seeker",
				description = "Plant 5 Sakura Petalune seeds.",
				type = "PlantSeeds",
				targetCount = 5,
				params = { specificFlower = "SakuraPetalune" },
				reward = { petals = 500 },
			},
			{
				id = "event_cherry_2",
				title = "Pink Garden",
				description = "Harvest 3 Sakura Petalune flowers.",
				type = "HarvestFlowers",
				targetCount = 3,
				params = { specificFlower = "SakuraPetalune" },
				reward = { petals = 800, dewdrops = 40 },
			},
			{
				id = "event_cherry_3",
				title = "Sakura Wings",
				description = "Catch the Sakura Swallowtail butterfly.",
				type = "CatchButterflies",
				targetCount = 1,
				params = { specificButterfly = "sakura_swallowtail" },
				reward = { petals = 1000, dewdrops = 60 },
			},
			{
				id = "event_cherry_4",
				title = "Blossom Curator",
				description = "Donate a Sakura Petalune flower to your museum.",
				type = "DonateToMuseum",
				targetCount = 1,
				params = { specificFlower = "SakuraPetalune" },
				reward = { petals = 1500, cosmetic = "SakuraBadge" },
			},
			{
				id = "event_cherry_5",
				title = "Festival Spirit",
				description = "Place 3 Cherry Blossom decorations in your garden.",
				type = "PlaceDecoration",
				targetCount = 3,
				params = { specificDecorations = { "blossom_arch", "lantern_pink", "sakura_bench" } },
				reward = { petals = 2000, dewdrops = 100, cosmetic = "CherryBlossomCrown" },
			},
		},
	},

	{
		id = "SummerSolstice",
		name = "Summer Solstice",
		startMonth = 6, startDay = 15,
		endMonth = 7, endDay = 5,
		theme = "Summer",
		themeColor = Color3.fromRGB(255, 220, 100),
		exclusiveFlowers = { "GoldenSunbright", "TropicalCoralreefDahlia" },
		exclusiveCats = { "golden_cat" },
		exclusiveButterflies = { "monarch_swarm" },
		exclusiveDecorations = { "sun_dial", "golden_fountain", "summer_hammock" },
		exclusiveCosmetics = { "SunCrown", "GoldenTrail" },
		bonuses = {
			growthSpeed = 1.0,
			luck = 1.15,
			sellPrice = 1.0,
		},
		quests = {
			{
				id = "event_summer_1",
				title = "Sun Chaser",
				description = "Harvest 5 flowers during sunny weather.",
				type = "HarvestFlowers",
				targetCount = 5,
				params = { weather = "Sunny" },
				reward = { petals = 500 },
			},
			{
				id = "event_summer_2",
				title = "Golden Bloom",
				description = "Grow 2 Golden Sunbright flowers.",
				type = "GrowRarity",
				targetCount = 2,
				params = { specificFlower = "GoldenSunbright" },
				reward = { petals = 800, dewdrops = 40 },
			},
			{
				id = "event_summer_3",
				title = "Monarch Migration",
				description = "Catch the Monarch Swarm butterfly.",
				type = "CatchButterflies",
				targetCount = 1,
				params = { specificButterfly = "monarch_swarm" },
				reward = { petals = 1000, dewdrops = 60 },
			},
			{
				id = "event_summer_4",
				title = "Golden Friend",
				description = "Befriend the Golden Cat.",
				type = "BefriendCat",
				targetCount = 1,
				params = { specificCat = "golden_cat" },
				reward = { petals = 1500, cosmetic = "GoldenCollar" },
			},
			{
				id = "event_summer_5",
				title = "Solstice Celebration",
				description = "Complete all other Summer Solstice quests.",
				type = "EventChainComplete",
				targetCount = 4,
				params = {},
				reward = { petals = 3000, dewdrops = 200, cosmetic = "SunCrown" },
			},
		},
	},

	{
		id = "AutumnHarvest",
		name = "Autumn Harvest",
		startMonth = 9, startDay = 20,
		endMonth = 10, endDay = 10,
		theme = "Autumn",
		themeColor = Color3.fromRGB(210, 140, 60),
		exclusiveFlowers = { "AmberEmbervine", "HarvestCrown" },
		exclusiveCats = { "harvest_cat" },
		exclusiveButterflies = { "copper_wing" },
		exclusiveDecorations = { "hay_bale", "pumpkin_lantern", "scarecrow" },
		exclusiveCosmetics = { "HarvestWreath", "AutumnLeafTrail" },
		bonuses = {
			growthSpeed = 1.0,
			luck = 1.0,
			sellPrice = 1.25,
		},
		quests = {
			{
				id = "event_autumn_1",
				title = "Harvest Moon",
				description = "Harvest 10 flowers during the Autumn Harvest.",
				type = "HarvestFlowers",
				targetCount = 10,
				params = {},
				reward = { petals = 600 },
			},
			{
				id = "event_autumn_2",
				title = "Pumpkin Patch",
				description = "Grow 3 Amber Embervine flowers.",
				type = "GrowRarity",
				targetCount = 3,
				params = { specificFlower = "AmberEmbervine" },
				reward = { petals = 1000, dewdrops = 40 },
			},
			{
				id = "event_autumn_3",
				title = "Copper Wings",
				description = "Catch 2 Copper Wing butterflies.",
				type = "CatchButterflies",
				targetCount = 2,
				params = { specificButterfly = "copper_wing" },
				reward = { petals = 1200, dewdrops = 60 },
			},
			{
				id = "event_autumn_4",
				title = "Fall Decor",
				description = "Place a Scarecrow and a Pumpkin Lantern in your garden.",
				type = "PlaceDecoration",
				targetCount = 2,
				params = { specificDecorations = { "scarecrow", "pumpkin_lantern" } },
				reward = { petals = 1500, cosmetic = "HarvestWreath" },
			},
			{
				id = "event_autumn_5",
				title = "Harvest Champion",
				description = "Sell 5,000 Petals worth of flowers during the event.",
				type = "CollectPetals",
				targetCount = 5000,
				params = {},
				reward = { petals = 3000, dewdrops = 200, cosmetic = "AutumnLeafTrail" },
			},
		},
	},

	{
		id = "WinterBloom",
		name = "Winter Bloom",
		startMonth = 12, startDay = 15,
		endMonth = 1, endDay = 5,
		theme = "Winter",
		themeColor = Color3.fromRGB(180, 210, 240),
		exclusiveFlowers = { "FrostCelestine", "EvergreenMossbell" },
		exclusiveCats = { "snow_cat" },
		exclusiveButterflies = { "ice_crystal_butterfly" },
		exclusiveDecorations = { "ice_fountain", "snow_lantern", "frost_arch", "icicle_fence" },
		exclusiveCosmetics = { "WinterCrown", "SnowflakeTrail", "FrostAura" },
		bonuses = {
			growthSpeed = 1.10,
			luck = 1.10,
			sellPrice = 1.10,
		},
		quests = {
			{
				id = "event_winter_1",
				title = "First Frost",
				description = "Plant 3 Evergreen Mossbell seeds.",
				type = "PlantSeeds",
				targetCount = 3,
				params = { specificFlower = "EvergreenMossbell" },
				reward = { petals = 500 },
			},
			{
				id = "event_winter_2",
				title = "Frozen Beauty",
				description = "Harvest 5 winter exclusive flowers.",
				type = "HarvestFlowers",
				targetCount = 5,
				params = { eventExclusive = true },
				reward = { petals = 1000, dewdrops = 60 },
			},
			{
				id = "event_winter_3",
				title = "Crystal Wings",
				description = "Catch the Ice Crystal Butterfly.",
				type = "CatchButterflies",
				targetCount = 1,
				params = { specificButterfly = "ice_crystal_butterfly" },
				reward = { petals = 1500, dewdrops = 80 },
			},
			{
				id = "event_winter_4",
				title = "Winter Wonderland",
				description = "Place 4 winter decorations in your garden.",
				type = "PlaceDecoration",
				targetCount = 4,
				params = { specificDecorations = { "ice_fountain", "snow_lantern", "frost_arch", "icicle_fence" } },
				reward = { petals = 2000, dewdrops = 100, cosmetic = "WinterCrown" },
			},
			{
				id = "event_winter_5",
				title = "Winter Curator",
				description = "Donate 3 winter items to the Seasonal Gallery.",
				type = "DonateToMuseum",
				targetCount = 3,
				params = { eventExclusive = true },
				reward = { petals = 5000, dewdrops = 300, cosmetic = "FrostAura" },
			},
		},
	},
}

------------------------------------------------------------
-- State
------------------------------------------------------------

local currentEvent = nil
local playerEventQuests = {} -- userId -> { questId -> {progress, completed, claimed} }

------------------------------------------------------------
-- Helpers
------------------------------------------------------------

-- Check if a date range is currently active, handling year wraparound (Winter crosses Dec/Jan)
local function isDateInRange(startMonth, startDay, endMonth, endDay)
	local now = os.date("!*t")
	local month = now.month
	local day = now.day

	if startMonth <= endMonth then
		-- Normal range (e.g., Mar 20 to Apr 10)
		if month > startMonth and month < endMonth then
			return true
		elseif month == startMonth and day >= startDay then
			return true
		elseif month == endMonth and day <= endDay then
			return true
		end
		return false
	else
		-- Year-wrapping range (e.g., Dec 15 to Jan 5)
		if month > startMonth or month < endMonth then
			return true
		elseif month == startMonth and day >= startDay then
			return true
		elseif month == endMonth and day <= endDay then
			return true
		end
		return false
	end
end

-- Calculate days remaining in an event
local function getDaysRemaining(endMonth, endDay)
	local now = os.date("!*t")
	local currentYear = now.year

	-- If the end is in the next year (winter event wrapping)
	local endYear = currentYear
	if endMonth < now.month then
		endYear = currentYear + 1
	end

	local endTime = os.time({
		year = endYear, month = endMonth, day = endDay,
		hour = 23, min = 59, sec = 59,
	})
	local remaining = endTime - os.time()
	return math.max(0, math.ceil(remaining / 86400))
end

-- Determine which event (if any) is currently active
local function detectActiveEvent()
	for _, eventDef in ipairs(EventDefinitions) do
		if isDateInRange(eventDef.startMonth, eventDef.startDay, eventDef.endMonth, eventDef.endDay) then
			return eventDef
		end
	end
	return nil
end

------------------------------------------------------------
-- Event quest tracking
------------------------------------------------------------

local function initEventQuests(player)
	if not currentEvent then
		playerEventQuests[player.UserId] = nil
		return
	end

	local userId = player.UserId
	local playerData = _G.PlayerData and _G.PlayerData.GetData(player)
	local savedEventQuests = playerData and playerData.eventQuests or {}

	-- Check if saved quests are for the current event
	if savedEventQuests.eventId ~= currentEvent.id then
		savedEventQuests = { eventId = currentEvent.id, quests = {} }
	end

	local questStates = {}
	for _, questDef in ipairs(currentEvent.quests) do
		local saved = savedEventQuests.quests and savedEventQuests.quests[questDef.id]
		questStates[questDef.id] = {
			progress = saved and saved.progress or 0,
			completed = saved and saved.completed or false,
			claimed = saved and saved.claimed or false,
		}
	end

	playerEventQuests[userId] = questStates

	-- Save back
	if playerData then
		playerData.eventQuests = {
			eventId = currentEvent.id,
			quests = questStates,
		}
	end
end

-- Increment event quest progress (called by other systems via _G.EventQuestProgress)
local function incrementEventQuestProgress(player, actionType, amount, params)
	if not currentEvent then return end

	local userId = player.UserId
	local questStates = playerEventQuests[userId]
	if not questStates then return end

	amount = amount or 1
	params = params or {}

	for _, questDef in ipairs(currentEvent.quests) do
		local state = questStates[questDef.id]
		if not state or state.completed then continue end

		if questDef.type ~= actionType then continue end

		-- Check specific params
		local matches = true
		if questDef.params.specificFlower and params.flowerId then
			if params.flowerId ~= questDef.params.specificFlower then
				matches = false
			end
		end
		if questDef.params.specificButterfly and params.butterflyId then
			if params.butterflyId ~= questDef.params.specificButterfly then
				matches = false
			end
		end
		if questDef.params.specificCat and params.catId then
			if params.catId ~= questDef.params.specificCat then
				matches = false
			end
		end
		if questDef.params.weather and _G.GetWeather then
			if _G.GetWeather() ~= questDef.params.weather then
				matches = false
			end
		end

		if matches then
			state.progress = math.min(state.progress + amount, questDef.targetCount)
			if state.progress >= questDef.targetCount then
				state.completed = true
				-- Notify
				if _G.Notify then
					_G.Notify(player, {
						type = "QuestComplete",
						title = "Event Quest Complete!",
						message = questDef.title,
						priority = "High",
					})
				end
			end

			-- Sync to client
			EventSyncRemote:FireClient(player, {
				type = "questProgress",
				questId = questDef.id,
				progress = state.progress,
				targetCount = questDef.targetCount,
				completed = state.completed,
			})
		end
	end

	-- Check chain completion quest (if one exists)
	for _, questDef in ipairs(currentEvent.quests) do
		if questDef.type == "EventChainComplete" then
			local state = questStates[questDef.id]
			if state and not state.completed then
				local completedCount = 0
				for _, otherQuest in ipairs(currentEvent.quests) do
					if otherQuest.id ~= questDef.id then
						local otherState = questStates[otherQuest.id]
						if otherState and otherState.completed then
							completedCount = completedCount + 1
						end
					end
				end
				state.progress = completedCount
				if completedCount >= questDef.targetCount then
					state.completed = true
					if _G.Notify then
						_G.Notify(player, {
							type = "QuestComplete",
							title = "Event Chain Complete!",
							message = questDef.title,
							priority = "Critical",
						})
					end
				end
			end
		end
	end

	-- Save to player data
	local playerData = _G.PlayerData and _G.PlayerData.GetData(player)
	if playerData then
		playerData.eventQuests = {
			eventId = currentEvent.id,
			quests = questStates,
		}
	end
end

------------------------------------------------------------
-- Global API
------------------------------------------------------------

_G.GetActiveEvent = function()
	return currentEvent
end

_G.IsEventActive = function(eventId)
	return currentEvent ~= nil and currentEvent.id == eventId
end

_G.GetEventBonuses = function()
	if not currentEvent then
		return { growthSpeed = 1.0, luck = 1.0, sellPrice = 1.0 }
	end
	return currentEvent.bonuses
end

_G.IsEventExclusiveItem = function(itemId)
	if not currentEvent then return false end
	for _, id in ipairs(currentEvent.exclusiveFlowers or {}) do
		if id == itemId then return true end
	end
	for _, id in ipairs(currentEvent.exclusiveCats or {}) do
		if id == itemId then return true end
	end
	for _, id in ipairs(currentEvent.exclusiveButterflies or {}) do
		if id == itemId then return true end
	end
	for _, id in ipairs(currentEvent.exclusiveDecorations or {}) do
		if id == itemId then return true end
	end
	return false
end

_G.EventQuestProgress = incrementEventQuestProgress

------------------------------------------------------------
-- Remote handlers
------------------------------------------------------------

GetEventInfoRemote.OnServerInvoke = function(player)
	if not currentEvent then
		return { active = false }
	end

	return {
		active = true,
		id = currentEvent.id,
		name = currentEvent.name,
		theme = currentEvent.theme,
		themeColor = { currentEvent.themeColor.R, currentEvent.themeColor.G, currentEvent.themeColor.B },
		daysRemaining = getDaysRemaining(currentEvent.endMonth, currentEvent.endDay),
		bonuses = currentEvent.bonuses,
		exclusiveFlowers = currentEvent.exclusiveFlowers,
		exclusiveCats = currentEvent.exclusiveCats,
		exclusiveButterflies = currentEvent.exclusiveButterflies,
		exclusiveDecorations = currentEvent.exclusiveDecorations,
		exclusiveCosmetics = currentEvent.exclusiveCosmetics,
	}
end

GetEventQuestsRemote.OnServerInvoke = function(player)
	if not currentEvent then
		return { active = false }
	end

	local userId = player.UserId
	local questStates = playerEventQuests[userId]
	if not questStates then
		return { active = false }
	end

	local quests = {}
	for _, questDef in ipairs(currentEvent.quests) do
		local state = questStates[questDef.id] or { progress = 0, completed = false, claimed = false }
		table.insert(quests, {
			id = questDef.id,
			title = questDef.title,
			description = questDef.description,
			targetCount = questDef.targetCount,
			progress = state.progress,
			completed = state.completed,
			claimed = state.claimed,
			reward = questDef.reward,
		})
	end

	return {
		active = true,
		eventName = currentEvent.name,
		quests = quests,
	}
end

ClaimEventQuestRewardRemote.OnServerInvoke = function(player, questId)
	if not currentEvent then
		return { success = false, message = "No active event." }
	end

	local userId = player.UserId
	local questStates = playerEventQuests[userId]
	if not questStates then
		return { success = false, message = "No quest data." }
	end

	local state = questStates[questId]
	if not state then
		return { success = false, message = "Quest not found." }
	end
	if not state.completed then
		return { success = false, message = "Quest not completed." }
	end
	if state.claimed then
		return { success = false, message = "Already claimed." }
	end

	-- Find the quest definition
	local questDef = nil
	for _, qd in ipairs(currentEvent.quests) do
		if qd.id == questId then
			questDef = qd
			break
		end
	end
	if not questDef then
		return { success = false, message = "Quest definition not found." }
	end

	state.claimed = true

	-- Grant rewards
	local reward = questDef.reward or {}
	if reward.petals and _G.PlayerData then
		_G.PlayerData.AddCurrency(player, "petals", reward.petals)
	end
	if reward.dewdrops and _G.PlayerData then
		_G.PlayerData.AddCurrency(player, "dewdrops", reward.dewdrops)
	end
	if reward.cosmetic and _G.PlayerData then
		_G.PlayerData.AddItem(player, "cosmetics", { id = reward.cosmetic, obtainedAt = os.time() })
	end

	-- Log analytics
	if _G.LogAnalytics then
		_G.LogAnalytics("EventQuestClaimed", player, { eventId = currentEvent.id, questId = questId })
	end

	-- Save
	local playerData = _G.PlayerData and _G.PlayerData.GetData(player)
	if playerData then
		playerData.eventQuests = {
			eventId = currentEvent.id,
			quests = questStates,
		}
	end

	return { success = true, rewards = reward }
end

------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	-- Wait for the player's data to load rather than guessing how long it takes
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	initEventQuests(player)

	-- Notify player of active event
	if currentEvent then
		task.wait(2) -- Let UI finish loading
		EventSyncRemote:FireClient(player, {
			type = "eventActive",
			eventId = currentEvent.id,
			eventName = currentEvent.name,
			theme = currentEvent.theme,
			daysRemaining = getDaysRemaining(currentEvent.endMonth, currentEvent.endDay),
		})
	end
end)

Players.PlayerRemoving:Connect(function(player)
	playerEventQuests[player.UserId] = nil
end)

------------------------------------------------------------
-- Event detection loop (checks every 5 minutes)
------------------------------------------------------------

task.spawn(function()
	while true do
		local detectedEvent = detectActiveEvent()

		if detectedEvent and (not currentEvent or currentEvent.id ~= detectedEvent.id) then
			-- New event started
			currentEvent = detectedEvent
			print("[SeasonalEvent] Event started: " .. currentEvent.name)

			-- Notify all current players
			for _, player in ipairs(Players:GetPlayers()) do
				initEventQuests(player)
				EventSyncRemote:FireClient(player, {
					type = "eventStarted",
					eventId = currentEvent.id,
					eventName = currentEvent.name,
					theme = currentEvent.theme,
					daysRemaining = getDaysRemaining(currentEvent.endMonth, currentEvent.endDay),
				})
				if _G.Notify then
					_G.Notify(player, {
						type = "SeasonalEvent",
						title = currentEvent.name .. " has begun!",
						message = "Exclusive items and quests are now available. Check the event tab!",
						priority = "Critical",
					})
				end
			end
		elseif not detectedEvent and currentEvent then
			-- Event ended
			local endedName = currentEvent.name
			print("[SeasonalEvent] Event ended: " .. endedName)
			currentEvent = nil

			-- Notify all current players
			for _, player in ipairs(Players:GetPlayers()) do
				playerEventQuests[player.UserId] = nil
				EventSyncRemote:FireClient(player, {
					type = "eventEnded",
					eventName = endedName,
				})
				if _G.Notify then
					_G.Notify(player, {
						type = "SeasonalEvent",
						title = endedName .. " has ended.",
						message = "Exclusive items are now retired. They can only be obtained through trading.",
						priority = "High",
					})
				end
			end
		end

		task.wait(300) -- Check every 5 minutes
	end
end)

-- Initial detection on server start
currentEvent = detectActiveEvent()
if currentEvent then
	print("[SeasonalEvent] Active event on start: " .. currentEvent.name)
else
	print("[SeasonalEvent] No active event.")
end
