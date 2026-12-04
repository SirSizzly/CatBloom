-- WelcomeBackReport.lua (ServerStorage)
-- Works out what happened in a garden while its owner was away, from nothing
-- but their saved data. Kept separate from WelcomeBackService so the maths
-- can be checked against a hand-built save without starting a server.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local GiftCalendarConfig = require(ServerStorage:WaitForChild("GiftCalendarConfig"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local CatHarvestConfig = require(ServerStorage:WaitForChild("CatHarvestConfig"))

local WelcomeBackReport = {}

-- Below this there is nothing worth interrupting the player for
WelcomeBackReport.MinSecondsAway = 10 * 60

local RARITY_RANK = {
	Mythic = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1,
}

-- Everything standing ready to pick right now, rarest first. Called after the
-- cats have been through, so what it finds is what they could not reach.
function WelcomeBackReport.ReadyNow(data, now)
	local speedMult = 1
	if data.rebirth and data.rebirth.multipliers then
		speedMult = data.rebirth.multipliers.growthSpeed or 1
	end

	local seen, order, total = {}, {}, 0
	for _, plot in pairs(data.garden and data.garden.plots or {}) do
		if plot.flowerId then
			local ready, flower = CatHarvestConfig.FinishTime(plot, speedMult)
			if ready and flower and ready <= (now or os.time()) then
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

-- What is going on in the village at this moment.
--
-- Everything here is read through a _G getter with a fallback, so a test
-- with no server running gets an empty table rather than an error, and a
-- system that failed to start costs the card one line instead of the card.
function WelcomeBackReport.Happening(data, now)
	now = now or os.time()
	local out = {}

	-- Juniper, and how long he is around for
	if _G.MerchantOpenUntil then
		local ok, until_ = pcall(_G.MerchantOpenUntil)
		if ok and until_ and until_ > now then
			out.merchantMinutes = math.max(1, math.floor((until_ - now) / 60))
		end
	end

	-- The rat, who is only ever out at night
	if _G.NightMarketOpen then
		local ok, open = pcall(_G.NightMarketOpen)
		if ok and open then
			out.nightMarket = true
		end
	end

	-- A boost somebody else paid for, which is the most time critical thing
	-- a returning player could possibly be told
	if _G.ServerBoostActive then
		local ok, list = pcall(_G.ServerBoostActive)
		if ok and type(list) == "table" and #list > 0 then
			out.boosts = list
		end
	end

	-- An order waiting to be filled, so the walk down the street has a point
	if _G.VillagerOrdersWaiting then
		local ok, count = pcall(_G.VillagerOrdersWaiting, data)
		if ok and type(count) == "number" and count > 0 then
			out.ordersWaiting = count
		end
	end

	-- The title they earned while they were away, which otherwise appears
	-- over their head with no explanation
	local titles = data.titles
	if type(titles) == "table" and titles.pending then
		out.newTitle = titles.pending
	end

	return out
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

	local harvest = offline.harvest
	local replant = offline.replant

	-- Anything the cats could not get to is still standing, ready to pick.
	-- Harvest has already emptied the plots it took, so this finds the rest.
	local standing, standingTotal = WelcomeBackReport.ReadyNow(data, now)

	-- Away over midnight means the garden genuinely changed overnight, which
	-- is worth a card on a night when nothing else happened
	local dayChanged = DailyGardenConfig.DayNumber(offline.lastOnline or now)
		< DailyGardenConfig.DayNumber(now)

	-- Who signed the guest book while they were away. GuestBook owns the
	-- list; a test with no server gets zero.
	local newGuests, newGuestName = 0, nil
	if _G.GuestBookSince then
		newGuests, newGuestName = _G.GuestBookSince(data, offline.lastOnline or now)
	end

	local report = {
		dayChanged = dayChanged,
		today = WelcomeBackReport.Today(data, now),
		secondsAway = offline.secondsAway,
		catsWorking = harvest and harvest.workers or 0,
		picked = harvest and harvest.picked or 0,
		bonusBlooms = harvest and harvest.bonusBlooms or 0,
		savedSeeds = harvest and harvest.savedSeeds or 0,
		returnedSeeds = harvest and harvest.returnedSeeds or 0,
		bestCat = harvest and harvest.bestCat or nil,
		-- What the fairy sowed again behind them, and what it ran out of seed for
		sown = replant and replant.sown or 0,
		sownSpecies = replant and replant.species or {},
		shortOf = replant and replant.shortOf or {},
		seedsLeft = replant and replant.seedsLeft or nil,
		-- The species the cats brought in, rarest first
		blooms = harvest and harvest.species or {},
		bloomTotal = harvest and harvest.picked or 0,
		-- What they ran out of time for
		standing = standing,
		standingTotal = standingTotal,
		-- Who signed the guest book while they were away
		newGuests = newGuests,
		newGuestName = newGuestName,
		streak = WelcomeBackReport.Streak(data),
		level = data.garden and data.garden.level or 1,
		gift = WelcomeBackReport.Gift(data, now),
		-- What is happening right now, rather than what happened while they
		-- were out. The card was a report on the night and said nothing about
		-- the day, so it told you to go back to sleep. "Juniper is in town
		-- until three and somebody has Golden Hour running" is the line that
		-- actually gets a player out of their own gate.
		happening = WelcomeBackReport.Happening(data, now),
	}

	if report.bloomTotal == 0 and standingTotal == 0 and not report.streak
		and not dayChanged
	then
		return nil
	end
	return report
end

------------------------------------------------------------------------
-- What the garden earned while nobody was watching
------------------------------------------------------------------------

-- The cats do the earning now. The flat formula that used to live here paid
-- 63 Petals for a whole day with the best possible team, against a Moonpetal
-- selling for 620, so it was replaced rather than retuned. See
-- ServerStorage.CatHarvestConfig for the reasoning and the work rates.
--
-- Pays the player for their time away and returns what happened, or nil if
-- they were not gone long enough for it to matter. Changes `data` in place.
--
-- Flower growth itself needs no catching up: the growth engine works out where
-- a plot is from plantedAt against the clock, so the time away is already in
-- the garden. What needs doing is picking what is standing ready.
function WelcomeBackReport.Earn(data, lastOnline, now, random)
	now = now or os.time()
	local elapsed = math.max(0, now - (lastOnline or now))
	if elapsed < 60 then
		return nil
	end

	local harvest = CatHarvestConfig.Harvest(data, lastOnline, now, random)

	-- The fairy follows the cats and sows the same species again, out of seeds
	-- already in the bag. Nothing happens here if the player never chose one.
	local replant = harvest and CatHarvestConfig.Replant(data, harvest.emptied, now) or nil

	return {
		lastOnline = lastOnline,
		secondsAway = elapsed,
		harvest = harvest,
		replant = replant,
		catsWorking = harvest and harvest.workers or 0,
	}
end

return WelcomeBackReport
