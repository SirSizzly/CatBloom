-- WelcomeBackReport.lua (ServerStorage)
-- Works out what happened in a garden while its owner was away, from nothing
-- but their saved data. Kept separate from WelcomeBackService so the maths
-- can be checked against a hand-built save without starting a server.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))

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

	local report = {
		secondsAway = offline.secondsAway,
		petals = offline.catPetalsEarned or 0,
		catsWorking = offline.catsWorking or 0,
		seeds = seeds,
		blooms = blooms,
		bloomTotal = total,
		streak = WelcomeBackReport.Streak(data),
		level = data.garden and data.garden.level or 1,
	}

	if total == 0 and report.petals == 0 and #seeds == 0 and not report.streak then
		return nil
	end
	return report
end

return WelcomeBackReport
