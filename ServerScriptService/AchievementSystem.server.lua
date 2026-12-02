-- AchievementSystem.server.lua (ServerScriptService)
-- Tracks player stats and unlocks achievements. Integrated with PlayerDataManager.
-- Other systems call _G.AchievementCheck.Increment/Snapshot/Event/FullScan.

local Players = game:GetService("Players")
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AchievementDatabase = require(ServerStorage:WaitForChild("AchievementDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AchievementUnlockedRemote = Remotes:WaitForChild("AchievementUnlocked")
local GetAchievementsRemote = Remotes:WaitForChild("GetAchievements")
local AchievementProgressRemote = Remotes:WaitForChild("AchievementProgress")

-- Badge IDs mapped to achievement IDs (replace with real IDs from Roblox dashboard)
local BADGE_MAP = {
	plant_500 = 0, harvest_1000 = 0, discover_all_flowers = 0,
	discover_all_cats = 0, discover_all_butterflies = 0,
	museum_100_percent = 0, trade_100 = 0, streak_100 = 0, rebirth_10 = 0,
}

------------------------------------------------------------------------
-- Data access through PlayerDataManager
------------------------------------------------------------------------

local function getStats(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return {} end
	if not data.achievements then data.achievements = { unlocked = {}, stats = {} } end
	if not data.achievements.stats then data.achievements.stats = {} end
	return data.achievements.stats
end

local function getUnlocked(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return {} end
	if not data.achievements then data.achievements = { unlocked = {}, stats = {} } end
	if not data.achievements.unlocked then data.achievements.unlocked = {} end
	return data.achievements.unlocked
end

------------------------------------------------------------------------
-- Achievement evaluation and unlocking
------------------------------------------------------------------------

local function evaluateAchievement(player, achievement)
	local unlocked = getUnlocked(player)
	if unlocked[achievement.id] then return false end

	local stats = getStats(player)
	local statValue = stats[achievement.trackStat] or 0
	return statValue >= achievement.target
end

local function unlockAchievement(player, achievement)
	local unlocked = getUnlocked(player)
	if unlocked[achievement.id] then return end
	unlocked[achievement.id] = true

	-- Award Roblox badge
	local badgeId = BADGE_MAP[achievement.id]
	if badgeId and badgeId > 0 then
		pcall(function()
			if not BadgeService:UserHasBadgeAsync(player.UserId, badgeId) then
				BadgeService:AwardBadge(player.UserId, badgeId)
			end
		end)
	end

	-- Grant rewards
	local reward = achievement.reward or {}
	if reward.petals and reward.petals > 0 then _G.PlayerData.AddCurrency(player, "petals", reward.petals) end
	if reward.dewdrops and reward.dewdrops > 0 then _G.PlayerData.AddCurrency(player, "dewdrops", reward.dewdrops) end
	if reward.cosmetic then _G.PlayerData.AddItem(player, "cosmetics", reward.cosmetic) end
	if reward.title and _G.GrantTitle then _G.GrantTitle(player, reward.title, "achievement:" .. achievement.id) end

	-- Every achievement is also a trophy for the player's home
	if _G.Notify then
		_G.Notify(player, { type = "Info", title = "New trophy", message = "\"" .. achievement.title .. "\" is ready to display in your cottage.", priority = "Normal" })
	end

	-- Notify client
	AchievementUnlockedRemote:FireClient(player, {
		id = achievement.id, title = achievement.title,
		description = achievement.description, category = achievement.category,
		tier = achievement.tier, reward = reward, hidden = achievement.hidden,
	})
end

local function checkAchievementsForStat(player, statName)
	for _, achievement in ipairs(AchievementDatabase.Achievements) do
		if achievement.trackStat == statName then
			if evaluateAchievement(player, achievement) then
				unlockAchievement(player, achievement)
			else
				local unlocked = getUnlocked(player)
				if not unlocked[achievement.id] then
					local stats = getStats(player)
					local progress = math.min(stats[achievement.trackStat] or 0, achievement.target)
					if progress > 0 then
						AchievementProgressRemote:FireClient(player, { id = achievement.id, progress = progress, target = achievement.target })
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- Public API
------------------------------------------------------------------------

local function reportIncrement(player, statName, amount)
	if not player or not player:IsA("Player") then return end
	local stats = getStats(player)
	stats[statName] = (stats[statName] or 0) + (amount or 1)
	checkAchievementsForStat(player, statName)
end

local function reportSnapshot(player, statName, currentValue)
	if not player or not player:IsA("Player") then return end
	local stats = getStats(player)
	stats[statName] = currentValue
	checkAchievementsForStat(player, statName)
end

local function reportEvent(player, statName)
	if not player or not player:IsA("Player") then return end
	local stats = getStats(player)
	stats[statName] = 1
	checkAchievementsForStat(player, statName)
end

local function fullScan(player)
	for _, achievement in ipairs(AchievementDatabase.Achievements) do
		if evaluateAchievement(player, achievement) then
			unlockAchievement(player, achievement)
		end
	end
end

_G.AchievementCheck = {
	Increment = reportIncrement,
	Snapshot = reportSnapshot,
	Event = reportEvent,
	FullScan = fullScan,
}

------------------------------------------------------------------------
-- Client requests
------------------------------------------------------------------------

GetAchievementsRemote.OnServerInvoke = function(player)
	local unlocked = getUnlocked(player)
	local stats = getStats(player)
	local result = {}
	for _, a in ipairs(AchievementDatabase.Achievements) do
		local isUnlocked = unlocked[a.id] == true
		local progress = math.min(stats[a.trackStat] or 0, a.target)
		table.insert(result, {
			id = a.id, category = a.category,
			title = isUnlocked and a.title or (a.hidden and "???" or a.title),
			description = isUnlocked and a.description or (a.hidden and "Keep exploring to discover this." or a.description),
			tier = a.tier, target = a.target, progress = progress,
			unlocked = isUnlocked, hidden = a.hidden, reward = a.reward,
		})
	end
	return result
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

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
	fullScan(player)
end)

-- Playtime tracker
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			reportIncrement(player, "totalPlaytimeMinutes", 1)
		end
	end
end)

print("[AchievementSystem] Achievement system initialized")
