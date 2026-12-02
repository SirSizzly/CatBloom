-- GiftCalendarConfig.lua (ServerStorage)
-- The seven day gift calendar. What each day pays, and the small amount of
-- saved state that decides which box is open today.
--
-- The maths lives here rather than inside the service so a run can require it
-- and feed it a hand-built save without starting a server. WelcomeBackReport
-- is the same pattern, and it is how two offline bugs got found.
--
-- One rule shapes all of it: the calendar never takes anything back. Missing a
-- day does not wipe the row, it only means that day went uncollected. The row
-- is a promise the game keeps, so the card is something to look forward to
-- rather than something to keep up with. The streak count beside it is what
-- resets, and on its own it pays nothing.

local ServerStorage = game:GetService("ServerStorage")
local QuestDatabase = require(ServerStorage:WaitForChild("QuestDatabase"))

local GiftCalendarConfig = {}

local SECONDS_PER_DAY = 86400

GiftCalendarConfig.CycleLength = 7

-- One modest gift a day with the seventh standing out.
--
-- Measured against the rest of the economy on December 2, so the size of this
-- is on the record: a full week here pays 1,000 Petals and 20 Dewdrops. The
-- existing three day quest milestone pays 500 Petals and 10 Dewdrops in a
-- single hit, one Legendary flower sells for 15,000, and the first row of land
-- costs 500. So a week of gifts is worth a little under three Rare flowers. It
-- is a reason to open the game, not a way to get rich.
--
-- Species are fixed rather than rolled. A player has to be able to look at
-- Saturday and want it, which a random seed cannot do.
GiftCalendarConfig.Days = {
	{ petals = 100 },
	{ seed = "PetaluneSeed", species = "Petalune", label = "Petalune seed" },
	{ petals = 150 },
	{ dewdrops = 20 },
	{ petals = 250 },
	{ seed = "BlushpetalSeed", species = "Blushpetal", label = "Blushpetal seed" },
	{
		petals = 500,
		dewdrops = 60,
		seed = "MoonpetalSeed",
		species = "Moonpetal",
		label = "Week prize",
		big = true,
	},
}

------------------------------------------------------------------------
-- Reading the save
------------------------------------------------------------------------

function GiftCalendarConfig.DayNumber(now)
	return math.floor((now or os.time()) / SECONDS_PER_DAY)
end

-- `cycleDay` counts the boxes already collected in the current row, 0 to 6.
-- The box waiting to be opened is therefore always cycleDay + 1.
function GiftCalendarConfig.Read(data)
	local saved = data and data.giftCalendar
	if type(saved) ~= "table" then
		return { lastClaimDay = 0, cycleDay = 0, cycles = 0, streak = 0 }
	end
	local cycleDay = tonumber(saved.cycleDay) or 0
	return {
		lastClaimDay = tonumber(saved.lastClaimDay) or 0,
		cycleDay = cycleDay % GiftCalendarConfig.CycleLength,
		cycles = tonumber(saved.cycles) or 0,
		streak = tonumber(saved.streak) or 0,
	}
end

-- Describes one day's reward in a few words, for the box under the day number
function GiftCalendarConfig.Describe(reward)
	if not reward then
		return ""
	end
	if reward.label then
		return reward.label
	end
	if reward.petals then
		return reward.petals .. " Petals"
	end
	if reward.dewdrops then
		return reward.dewdrops .. " Dewdrops"
	end
	return "A gift"
end

-- The same reward written out in full, for the line under the row
function GiftCalendarConfig.DescribeFully(reward)
	if not reward then
		return ""
	end
	local parts = {}
	if reward.petals then
		table.insert(parts, reward.petals .. " Petals")
	end
	if reward.dewdrops then
		table.insert(parts, reward.dewdrops .. " Dewdrops")
	end
	if reward.species then
		table.insert(parts, "a " .. reward.species .. " seed")
	end
	if #parts == 0 then
		return "A gift"
	end
	if #parts == 1 then
		return parts[1]
	end
	return table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
end

------------------------------------------------------------------------
-- What is claimable
------------------------------------------------------------------------

-- The box that can be opened right now, or nil and the reason why not.
-- Changes nothing.
function GiftCalendarConfig.Pending(data, now)
	now = now or os.time()
	local saved = GiftCalendarConfig.Read(data)
	local today = GiftCalendarConfig.DayNumber(now)

	if saved.lastClaimDay >= today then
		return nil, "claimed"
	end

	local index = saved.cycleDay + 1
	return index, GiftCalendarConfig.Days[index]
end

-- The whole row as the card draws it. Changes nothing.
function GiftCalendarConfig.State(data, now)
	now = now or os.time()
	local saved = GiftCalendarConfig.Read(data)
	local today = GiftCalendarConfig.DayNumber(now)
	local claimedToday = saved.lastClaimDay >= today

	-- The box after the last one collected. Open today if they have not
	-- collected yet, otherwise it is tomorrow's, and showing it is the whole
	-- point of the card.
	local waiting = saved.cycleDay + 1

	local days = {}
	for index = 1, GiftCalendarConfig.CycleLength do
		local state
		if index < waiting then
			state = "taken"
		elseif index == waiting then
			state = claimedToday and "next" or "open"
		else
			state = "locked"
		end
		days[index] = {
			index = index,
			state = state,
			reward = GiftCalendarConfig.Days[index],
			text = GiftCalendarConfig.Describe(GiftCalendarConfig.Days[index]),
		}
	end

	-- A streak of 1 means they have only turned up once, which is not worth
	-- announcing. Two days running is.
	local streak = saved.streak
	if saved.lastClaimDay < today - 1 then
		streak = 0
	end

	return {
		days = days,
		waiting = waiting,
		claimedToday = claimedToday,
		streak = streak,
		cycles = saved.cycles,
		reward = GiftCalendarConfig.Days[waiting],
		rewardText = GiftCalendarConfig.DescribeFully(GiftCalendarConfig.Days[waiting]),
		questStreak = GiftCalendarConfig.QuestStreak(data),
	}
end

-- Moves the save on by one collected day. Only touches data.giftCalendar: the
-- currency and the seed are handed over by the service through the PlayerData
-- API, so the client gets told about them the usual way.
function GiftCalendarConfig.Advance(data, now)
	now = now or os.time()
	local saved = GiftCalendarConfig.Read(data)
	local today = GiftCalendarConfig.DayNumber(now)

	local streak = 1
	if saved.lastClaimDay == today - 1 then
		streak = saved.streak + 1
	end

	local cycleDay = saved.cycleDay + 1
	local cycles = saved.cycles
	if cycleDay >= GiftCalendarConfig.CycleLength then
		cycleDay = 0
		cycles = cycles + 1
	end

	data.giftCalendar = {
		lastClaimDay = today,
		cycleDay = cycleDay,
		cycles = cycles,
		streak = streak,
	}
	return data.giftCalendar
end

------------------------------------------------------------------------
-- The quest streak, read only
------------------------------------------------------------------------

-- DailyQuestSystem pays the milestones at days 3, 7, 14, 30, 60 and 100 and
-- always has. Nothing here changes or pays them. They are reported next to the
-- calendar because until now a player had no way of seeing one coming, which
-- is half of why the queue asked for this card.
function GiftCalendarConfig.QuestStreak(data)
	local streak = data and data.quests and data.quests.streak
	local count = (streak and tonumber(streak.count)) or 0

	for _, milestone in ipairs(QuestDatabase.StreakMilestones) do
		if count < milestone.day then
			return {
				count = count,
				nextDay = milestone.day,
				nextTitle = milestone.title,
				remaining = milestone.day - count,
				petals = milestone.reward and milestone.reward.petals,
				dewdrops = milestone.reward and milestone.reward.dewdrops,
			}
		end
	end
	return { count = count }
end

return GiftCalendarConfig
