-- DailyQuestSystem.server.lua (ServerScriptService)
-- Daily quests, weekly challenges, and streak tracking for CatBloom.
-- Integrated with PlayerDataManager via _G.PlayerData.
-- Other systems call _G.QuestProgress(player, actionType, amount, params) to report actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local QuestDatabase = require(ServerStorage:WaitForChild("QuestDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetQuestsRemote = Remotes:WaitForChild("GetQuests")
local ClaimQuestRewardRemote = Remotes:WaitForChild("ClaimQuestReward")
local QuestProgressRemote = Remotes:WaitForChild("QuestProgress")
local QuestCompletedRemote = Remotes:WaitForChild("QuestCompleted")

local DAILY_QUEST_COUNT = 3
local SECONDS_PER_DAY = 86400

local function getCurrentDayNumber()
	return math.floor(os.time() / SECONDS_PER_DAY)
end

local function getCurrentWeekNumber()
	return math.floor(os.time() / (SECONDS_PER_DAY * 7))
end

local function pickWeightedRandom(pool, count)
	local available = {}
	local totalWeight = 0
	for _, entry in ipairs(pool) do
		table.insert(available, entry)
		totalWeight = totalWeight + (entry.weight or 10)
	end

	local picked = {}
	for _ = 1, math.min(count, #available) do
		local roll = math.random() * totalWeight
		local cumulative = 0
		for i, entry in ipairs(available) do
			cumulative = cumulative + (entry.weight or 10)
			if roll <= cumulative then
				table.insert(picked, entry)
				totalWeight = totalWeight - (entry.weight or 10)
				table.remove(available, i)
				break
			end
		end
	end
	return picked
end

local function generateDailyQuests()
	local pickedQuests = pickWeightedRandom(QuestDatabase.DailyPool, DAILY_QUEST_COUNT)
	local dailies = {}
	for _, template in ipairs(pickedQuests) do
		table.insert(dailies, {
			id = template.id, type = template.type,
			title = template.title, description = template.description,
			targetCount = template.targetCount, params = template.params,
			reward = template.reward, progress = 0,
			completed = false, claimed = false,
		})
	end
	return { dayNumber = getCurrentDayNumber(), quests = dailies }
end

local function generateWeeklyChallenge()
	local picked = pickWeightedRandom(QuestDatabase.WeeklyPool, 1)
	if #picked == 0 then return nil end
	local t = picked[1]
	return {
		weekNumber = getCurrentWeekNumber(), id = t.id, type = t.type,
		title = t.title, description = t.description,
		targetCount = t.targetCount, params = t.params,
		reward = t.reward, progress = 0,
		completed = false, claimed = false,
	}
end

local function initializeQuests(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return end
	if not data.quests then data.quests = {} end

	local q = data.quests
	local currentDay = getCurrentDayNumber()
	local currentWeek = getCurrentWeekNumber()

	if not q.daily or q.daily.dayNumber ~= currentDay then
		-- Streak check
		local previousDay = q.daily and q.daily.dayNumber or 0
		local allDone = false
		if previousDay == currentDay - 1 and q.daily and q.daily.quests then
			allDone = true
			for _, quest in ipairs(q.daily.quests) do
				if not quest.completed then allDone = false; break end
			end
		end
		if not q.streak then q.streak = { count = 0, lastCompletedDay = 0 } end
		if allDone then
			q.streak.count = q.streak.count + 1
		elseif previousDay ~= currentDay then
			q.streak.count = 0
		end
		-- Week Warrior, Monthly Devotion and Living Legend all read
		-- dailyQuestStreak and nothing had ever written it, so none of the
		-- three could be earned. The streak only moves here, once a day.
		if _G.AchievementCheck and _G.AchievementCheck.Snapshot then
			pcall(_G.AchievementCheck.Snapshot, player, "dailyQuestStreak", q.streak.count)
		end
		q.daily = generateDailyQuests()
	end

	if not q.weekly or q.weekly.weekNumber ~= currentWeek then
		q.weekly = generateWeeklyChallenge()
	end
	if not q.streak then q.streak = { count = 0, lastCompletedDay = 0 } end
end

local function questMatchesAction(quest, actionType, params)
	if quest.completed or quest.type ~= actionType then return false end
	if quest.params and quest.params.minRarity and params.rarity then
		local order = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
		if (order[params.rarity] or 0) < (order[quest.params.minRarity] or 0) then return false end
	end
	return true
end

-- Global hook for other systems
-- The daily quest closest to paying out, for the goal pill.
--
-- "One more and it pays" is the cheapest thing the pill can ever offer, so
-- it is worth surfacing. Returns nil when nothing is part done, because a
-- quest at zero is not a nudge, it is the quest panel.
_G.QuestsNearlyDone = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local quests = data and data.quests and data.quests.daily
	if type(quests) ~= "table" then
		return nil
	end
	local best
	for _, quest in ipairs(quests) do
		if type(quest) == "table" and not quest.completed
			and (quest.targetCount or 0) > 0 and (quest.progress or 0) > 0
		then
			local left = quest.targetCount - quest.progress
			if not best or left < best.left then
				best = {
					title = quest.title or "A daily quest",
					have = quest.progress,
					need = quest.targetCount,
					left = left,
				}
			end
		end
	end
	return best
end

_G.QuestProgress = function(player, actionType, amount, params)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.quests then return end
	params = params or {}; amount = amount or 1

	if data.quests.daily and data.quests.daily.quests then
		for _, quest in ipairs(data.quests.daily.quests) do
			if questMatchesAction(quest, actionType, params) then
				quest.progress = math.min(quest.progress + amount, quest.targetCount)
				if quest.progress >= quest.targetCount and not quest.completed then
					quest.completed = true
					QuestCompletedRemote:FireClient(player, { questId = quest.id, title = quest.title, isWeekly = false })
				end
				QuestProgressRemote:FireClient(player, { questId = quest.id, progress = quest.progress, targetCount = quest.targetCount, isWeekly = false })
			end
		end
	end

	if data.quests.weekly and questMatchesAction(data.quests.weekly, actionType, params) then
		local w = data.quests.weekly
		w.progress = math.min(w.progress + amount, w.targetCount)
		if w.progress >= w.targetCount and not w.completed then
			w.completed = true
			QuestCompletedRemote:FireClient(player, { questId = w.id, title = w.title, isWeekly = true })
		end
		QuestProgressRemote:FireClient(player, { questId = w.id, progress = w.progress, targetCount = w.targetCount, isWeekly = true })
	end
end

GetQuestsRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return nil end
	if not data.quests or not data.quests.daily then
		initializeQuests(player)
	end
	if not data.quests then return nil end
	local q = data.quests
	local nextMilestone = nil
	for _, m in ipairs(QuestDatabase.StreakMilestones) do
		if (q.streak and q.streak.count or 0) < m.day then
			nextMilestone = { day = m.day, title = m.title, remaining = m.day - (q.streak and q.streak.count or 0) }
			break
		end
	end
	return { daily = q.daily, weekly = q.weekly, streak = { count = q.streak and q.streak.count or 0, nextMilestone = nextMilestone } }
end

ClaimQuestRewardRemote.OnServerInvoke = function(player, questId, isWeekly)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.quests then return { success = false, message = "No quest data." } end

	local quest = nil
	if isWeekly then
		if data.quests.weekly and data.quests.weekly.id == questId then quest = data.quests.weekly end
	else
		if data.quests.daily and data.quests.daily.quests then
			for _, q in ipairs(data.quests.daily.quests) do
				if q.id == questId then quest = q; break end
			end
		end
	end
	if not quest then return { success = false, message = "Quest not found." } end
	if not quest.completed then return { success = false, message = "Not completed." } end
	if quest.claimed then return { success = false, message = "Already claimed." } end

	quest.claimed = true
	local r = quest.reward or {}
	local granted = {}
	if r.petals and r.petals > 0 then _G.PlayerData.AddCurrency(player, "petals", r.petals); granted.petals = r.petals end
	if r.dewdrops and r.dewdrops > 0 then _G.PlayerData.AddCurrency(player, "dewdrops", r.dewdrops); granted.dewdrops = r.dewdrops end
	if r.seeds then
		-- A reward such as "EpicSeedPack" becomes one random seed of that rarity
		local given = {}
		for _, seedId in ipairs(r.seeds) do
			local rarity = string.match(seedId, "^(%a+)SeedPack$")
			if rarity then
				local FlowerDatabase = require(game:GetService("ServerStorage"):WaitForChild("FlowerDatabase"))
				local pool = {}
				for _, flower in ipairs(FlowerDatabase.GetByRarity(rarity)) do
					if not flower.isVariant and not flower.plantConditions then
						table.insert(pool, flower)
					end
				end
				seedId = #pool > 0 and FlowerDatabase.GetSeedId(pool[math.random(1, #pool)].id) or nil
			end
			if seedId then
				_G.PlayerData.AddItem(player, "seeds", seedId)
				table.insert(given, seedId)
			end
		end
		granted.seeds = given
	end
	if r.cosmetic then _G.PlayerData.AddItem(player, "cosmetics", r.cosmetic); granted.cosmetic = r.cosmetic end

	-- Streak milestone check
	if not isWeekly and data.quests.daily and data.quests.daily.quests then
		local allClaimed = true
		for _, q in ipairs(data.quests.daily.quests) do if not q.claimed then allClaimed = false; break end end
		if allClaimed then
			for _, m in ipairs(QuestDatabase.StreakMilestones) do
				if (data.quests.streak.count + 1) == m.day then
					if m.reward.petals then _G.PlayerData.AddCurrency(player, "petals", m.reward.petals); granted.streakBonusPetals = m.reward.petals end
					if m.reward.dewdrops then _G.PlayerData.AddCurrency(player, "dewdrops", m.reward.dewdrops); granted.streakBonusDewdrops = m.reward.dewdrops end
					granted.streakMilestone = m.title; break
				end
			end
		end
	end
	return { success = true, rewards = granted }
end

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
	initializeQuests(player)
end)

-- Day rollover check
task.spawn(function()
	while true do
		task.wait(60)
		local currentDay = getCurrentDayNumber()
		for _, player in ipairs(Players:GetPlayers()) do
			local data = _G.PlayerData and _G.PlayerData.GetData(player)
			if data and data.quests and data.quests.daily and data.quests.daily.dayNumber ~= currentDay then
				initializeQuests(player)
				QuestProgressRemote:FireClient(player, { refreshed = true })
			end
		end
	end
end)

print("[DailyQuestSystem] Quest system initialized")
