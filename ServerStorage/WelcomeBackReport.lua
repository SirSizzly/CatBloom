-- WelcomeBackReport.lua (ServerStorage)
-- Works out what happened in a garden while its owner was away, from nothing
-- but their saved data. Kept separate from WelcomeBackService so the maths
-- can be checked against a hand-built save without starting a server.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local GiftCalendarConfig = require(ServerStorage:WaitForChild("GiftCalendarConfig"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local WelcomeBackReport = {}

-- Below this there is nothing worth interrupting the player for
WelcomeBackReport.MinSecondsAway = 10 * 60

local RARITY_RANK = {
	Mythic = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1,
}

-- Mirrors FlowerGrowthEngine's growth maths. A plot's finish time is fixed the
-- moment it is planted and watered, so we can ask when it crossed the line
-- rather than only whether it is ready now.
local function finishTime(plot, speedMult)
	local flower = FlowerDatabase.GetById(plot.flowerId)
	if not flower or not plot.plantedAt or not flower.growthTime then
		return nil, nil
	end
	local growthTime = flower.growthTime / (speedMult or 1)
	if plot.lastWatered and plot.lastWatered >= plot.plantedAt then
		growthTime = growthTime * 0.75
	end
	return plot.plantedAt + growthTime, flower
end

-- Every species that finished growing between the two times, rarest first
function WelcomeBackReport.Blooms(data, since, now)
	local speedMult = 1
	if data.rebirth and data.rebirth.multipliers then
		speedMult = data.rebirth.multipliers.growthSpeed or 1
	end

	local seen = {}
	local order = {}
	local total = 0

	for _, plot in pairs(data.garden and data.garden.plots or {}) do
		if plot.flowerId then
			local ready, flower = finishTime(plot, speedMult)
			if ready and flower and ready > since and ready <= now then
				total = total + 1
				if not seen[plot.flowerId] then
					seen[plot.flowerId] = { id = plot.flowerId, name = flower.name,
						rarity = flower.rarity, count = 0 }
					table.insert(order, seen[plot.flowerId])
				end
				seen[plot.flowerId].count = seen[plot.flowerId].count + 1
			end
		end
	end

	table.sort(order, function(a, b)
		local ra, rb = RARITY_RANK[a.rarity] or 0, RARITY_RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.id < b.id
	end)

	return order, total
end

-- Where the daily streak stands, or nil if they have never had one
function WelcomeBackReport.Streak(data)
	local streak = data.quests and data.quests.streak
	if not streak or (streak.count or 0) <= 0 then
		return nil
	end
	local today = math.floor(os.time() / 86400)
	local last = streak.lastCompletedDay or 0

	if last >= today then
		return { count = streak.count, state = "safe" }
	end
	if last == today - 1 then
		-- Yesterday counted, so today is still theirs to claim
		return { count = streak.count, state = "claimable" }
	end
	return { count = streak.count, state = "broken" }
end

-- Whether today's gift is still sitting there, so the streak line on the card
-- leads somewhere instead of just reporting a number. The calendar card opens
-- itself a few seconds later, which is where they collect it.
function WelcomeBackReport.Gift(data, now)
	local state = GiftCalendarConfig.State(data, now)
	if state.claimedToday then
		return nil
	end
	return { day = state.waiting, text = state.rewardText }
end

-- What is different about the garden today. There is always something, so on
-- its own this is never a reason to open the card. It earns its place when the
-- player was away over a change of day, which is exactly when the garden
-- really did change while they were gone.
function WelcomeBackReport.Today(data, now)
	local state = DailyGardenConfig.State(data, now)
	if not state then
		return nil
	end
	return {
		id = state.id,
		name = state.name,
		rarity = state.rarity,
		waiting = state.waiting,
		bonus = state.bonus,
	}
end

-- The whole card, or nil when nothing happened worth opening one for.
-- `offline` is the table PlayerDataManager leaves in data._offlineReport.
function WelcomeBackReport.Build(data, offline, now)
	if not data or not offline then
		return nil
	end
	if (offline.secondsAway or 0) < WelcomeBackReport.MinSecondsAway then
		return nil
	end
	now = now or os.time()

	local blooms, total = WelcomeBackReport.Blooms(data, offline.lastOnline or now, now)

	local seeds = {}
	for seedId, count in pairs(offline.seedsGiven or {}) do
		local flower = FlowerDatabase.GetById(FlowerDatabase.GetFlowerIdFromSeed(seedId))
		table.insert(seeds, { id = seedId, name = flower and flower.name or seedId, count = count })
	end
	table.sort(seeds, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.id < b.id
	end)

	-- Away over midnight means the garden genuinely changed overnight, which
	-- is worth a card on a night when nothing else happened
	local dayChanged = DailyGardenConfig.DayNumber(offline.lastOnline or now)
		< DailyGardenConfig.DayNumber(now)

	local report = {
		dayChanged = dayChanged,
		today = WelcomeBackReport.Today(data, now),
		secondsAway = offline.secondsAway,
		petals = offline.catPetalsEarned or 0,
		catsWorking = offline.catsWorking or 0,
		seeds = seeds,
		blooms = blooms,
		bloomTotal = total,
		streak = WelcomeBackReport.Streak(data),
		level = data.garden and data.garden.level or 1,
		gift = WelcomeBackReport.Gift(data, now),
	}

	if total == 0 and report.petals == 0 and #seeds == 0 and not report.streak
		and not dayChanged
	then
		return nil
	end
	return report
end

------------------------------------------------------------------------
-- What the garden earned while nobody was watching
------------------------------------------------------------------------

-- Offline income tuning, all in one place.
--
-- MEASURED Dec 2 2026, nothing changed: the best possible team of five
-- sellBonus cats pays 63 Petals for a full day away. One Moonpetal sells for
-- 400. A player harvesting on eight plots earns a few thousand an hour. So a
-- night offline is worth about a thousandth of an hour of play, which is why
-- nobody ever noticed it. Seeds are worse: only the single best seeder cat
-- clears the rounding at all, and the other three can never produce one.
--
-- These values are left exactly as they were found. Changing them is James's
-- call, and the recommendation is written up in claude/BUILD QUEUE. When he
-- decides, PetalsPerSellPoint is the one number to move.
WelcomeBackReport.HoursCap = 24          -- A longer absence pays no more
WelcomeBackReport.PetalsPerSellPoint = 10
WelcomeBackReport.SeedsPerSeedPoint = 1
WelcomeBackReport.SeedCap = 12
WelcomeBackReport.SeedPool = {
	"PetaluneSeed", "SunbrightSeed", "DewdropSeed", "CloverbloomSeed",
	"PuffroseSeed", "HoneyveilSeed", "MossbellSeed", "CoralbudSeed",
}

-- Pays the player for their time away and returns what was paid, or nil if
-- they were not gone long enough for it to matter. Changes `data` in place.
--
-- Flower growth needs no catching up. The growth engine works out where a
-- plot is from plantedAt against the clock, so time away is already counted.
-- Cats are different: they only earn when someone tallies it up.
function WelcomeBackReport.Earn(data, lastOnline, now)
	local elapsed = math.max(0, (now or os.time()) - (lastOnline or now or os.time()))
	if elapsed < 60 then
		return nil
	end

	-- Cats on the team keep working while the garden is empty. Cats resting
	-- at home do not, which is the same rule the live bonuses follow.
	local team = {}
	if type(data.catTeam) == "table" then
		for _, species in ipairs(data.catTeam) do
			team[species] = true
		end
	end

	local hoursAway = math.min(elapsed / 3600, WelcomeBackReport.HoursCap)
	local petals, seedCount, workers = 0, 0, 0

	for _, cat in ipairs(data.inventory and data.inventory.cats or {}) do
		local species = cat.species or cat.id
		if species and team[species] and cat.passiveBonus then
			workers = workers + 1
			if cat.passiveBonus.type == "seedBonus" then
				seedCount = seedCount + math.floor(cat.passiveBonus.value * hoursAway
					* WelcomeBackReport.SeedsPerSeedPoint)
			elseif cat.passiveBonus.type == "sellBonus" then
				petals = petals + math.floor(cat.passiveBonus.value * hoursAway
					* WelcomeBackReport.PetalsPerSellPoint)
			end
		end
	end

	if petals > 0 then
		data.currency = data.currency or {}
		data.currency.petals = (data.currency.petals or 0) + petals
	end

	-- Seeds used to be worked out here and then dropped on the floor without
	-- ever reaching the inventory. Hand them over.
	local seedsGiven = {}
	if seedCount > 0 then
		data.inventory = data.inventory or {}
		data.inventory.seeds = data.inventory.seeds or {}
		local pool = WelcomeBackReport.SeedPool
		for _ = 1, math.min(seedCount, WelcomeBackReport.SeedCap) do
			local seedId = pool[math.random(1, #pool)]
			table.insert(data.inventory.seeds, seedId)
			seedsGiven[seedId] = (seedsGiven[seedId] or 0) + 1
		end
	end

	return {
		lastOnline = lastOnline,
		secondsAway = elapsed,
		catPetalsEarned = petals,
		catSeedsEarned = seedCount,
		catsWorking = workers,
		seedsGiven = seedsGiven,
	}
end

return WelcomeBackReport
