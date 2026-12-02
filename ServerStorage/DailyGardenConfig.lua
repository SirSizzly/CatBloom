-- DailyGardenConfig.lua (ServerStorage)
-- The one thing that is different about the garden today.
--
-- Every garden grew the same yesterday as it will tomorrow, which is the
-- reason a player has nothing waiting for them in the morning. This gives the
-- day a shape: overnight a patch of wildflowers comes up on the lawn inside
-- the gate, of one species, in that species' own colours, and that species is
-- the flower of the day. Gathering the patch pays a seed of it. Planting it
-- today pays a little more than usual.
--
-- The species is worked out from the day number alone, so every server in the
-- game agrees without anybody storing anything. Two players who have never
-- met can say "it is a Mossbell day" and both be right.
--
-- The maths lives here rather than in the service so a run can require it and
-- feed it a hand-built save without starting a server. WelcomeBackReport and
-- GiftCalendarConfig are the same pattern, and it is how two offline bugs got
-- found.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))

local DailyGardenConfig = {}

local SECONDS_PER_DAY = 86400

------------------------------------------------------------------------
-- The numbers, all in one place
------------------------------------------------------------------------

-- New rewards, attached to a new feature, and deliberately small.
--
-- MEASURED against the rest of the economy on December 2 2026, so the size of
-- this is on the record. The species pool is Common and Uncommon only, which
-- sell for 10 to 90 Petals. So one day of this pays 30 Petals, one seed worth
-- 10 to 90, and at best 45 extra Petals on each harvest of that one species.
-- For scale: the gift calendar pays about 143 Petals a day, one Legendary
-- flower sells for 15,000, and the first row of land costs 500.
--
-- The pool stops at Uncommon on purpose. A free Rare seed every morning would
-- be worth 400 Petals a day, and a half price bonus on a Legendary would be
-- 7,500 a harvest. Neither is a daily gift, they are a different game.
DailyGardenConfig.PatchPetals = 30       -- Paid once a day for gathering the patch
DailyGardenConfig.PatchSeeds = 1         -- Seeds of the day's species, paid with it
DailyGardenConfig.HarvestBonus = 0.5     -- Extra Petals when harvesting the day's species
DailyGardenConfig.PatchBlooms = 5        -- How many flowers stand in the patch

-- Where the patch stands, in lot space. Just inside the gate (which is at
-- x -9) and to the left of the flagstone walk, on the mown lawn in front of
-- the cottage, whose left wall is at x -18 and whose front is at z 7. Clear of
-- the decoration grid, which starts at x 2.4.
DailyGardenConfig.PatchCenter = Vector3.new(-16.4, 0, 3.6)
DailyGardenConfig.PatchRadius = 1.9

------------------------------------------------------------------------
-- Which species today is
------------------------------------------------------------------------

-- A deterministic shuffle, so one day's species says nothing about the next
-- and the order does not repeat in a way a player would notice. Integer only,
-- because every server has to land on the same answer.
local function hash(value)
	local n = value % 4294967296
	n = (n * 2654435761) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 15))
	n = (n * 2246822519) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 13))
	return n
end

-- Common and Uncommon species, in a fixed order. Built once and cached,
-- because the answer can never change inside a session.
local pool
local function speciesPool()
	if pool then
		return pool
	end
	pool = {}
	for _, flower in ipairs(FlowerDatabase.GetAll()) do
		if not flower.isVariant
			and (flower.rarity == "Common" or flower.rarity == "Uncommon")
			and not flower.plantConditions
		then
			table.insert(pool, flower)
		end
	end
	table.sort(pool, function(a, b)
		return a.id < b.id
	end)
	return pool
end

DailyGardenConfig.SpeciesPool = speciesPool

function DailyGardenConfig.DayNumber(now)
	return math.floor((now or os.time()) / SECONDS_PER_DAY)
end

-- Days are dealt out rather than rolled.
--
-- Picking a species at random each morning sounded right and was not: over
-- thirty days it landed on the same species two mornings running twice, and
-- "the garden changed overnight" reading the same two days in a row is a flat
-- note. So the pool is shuffled once per cycle of sixteen days and dealt out
-- in that order. Every species gets its day, exactly once a fortnight, and a
-- player who missed Mossbell knows it will come round.
--
-- The shuffle is seeded from the cycle number, so it is the same on every
-- server without anybody storing it.
local orderCache = {}
local function cycleOrder(cycle, size)
	local cached = orderCache[cycle]
	if cached and #cached == size then
		return cached
	end

	local order = {}
	for index = 1, size do
		order[index] = index
	end
	-- Fisher and Yates, drawing from the hash rather than math.random, because
	-- every server has to land on the same deal
	local roll = hash(cycle)
	for index = size, 2, -1 do
		roll = hash(roll + index)
		local swap = (roll % index) + 1
		order[index], order[swap] = order[swap], order[index]
	end

	-- A cycle must not open on the species the one before it closed on
	if size > 1 then
		local previous = orderCache[cycle - 1]
		if previous and previous[size] == order[1] then
			order[1], order[2] = order[2], order[1]
		end
	end

	orderCache[cycle] = order
	return order
end

-- The species of the day, as the flower database entry. Never nil as long as
-- the database holds at least one Common.
function DailyGardenConfig.Species(now)
	local flowers = speciesPool()
	if #flowers == 0 then
		return nil
	end
	local day = DailyGardenConfig.DayNumber(now)
	local size = #flowers
	local cycle = math.floor(day / size)
	local position = day % size
	-- Deal the cycle before this one first, so the no-repeat check at the
	-- boundary has something to look at
	cycleOrder(cycle - 1, size)
	local order = cycleOrder(cycle, size)
	return flowers[order[position + 1]]
end

-- How much extra a harvest of `flowerId` pays today, as a fraction. 0 for
-- every species but today's, which keeps the caller's maths simple.
function DailyGardenConfig.HarvestBonusFor(flowerId, now)
	local species = DailyGardenConfig.Species(now)
	if species and flowerId == species.id then
		return DailyGardenConfig.HarvestBonus
	end
	return 0
end

------------------------------------------------------------------------
-- Reading the save
------------------------------------------------------------------------

-- Only one number is kept: the last day the patch was gathered. Nothing to
-- reset, nothing to lose, and a save that has never seen this feature reads
-- as a patch waiting to be found.
function DailyGardenConfig.Read(data)
	local saved = data and data.dailyGarden
	if type(saved) ~= "table" then
		return { lastGatherDay = 0 }
	end
	return { lastGatherDay = tonumber(saved.lastGatherDay) or 0 }
end

function DailyGardenConfig.IsWaiting(data, now)
	local saved = DailyGardenConfig.Read(data)
	return saved.lastGatherDay < DailyGardenConfig.DayNumber(now)
end

-- Everything the client needs to draw today's news. Changes nothing.
function DailyGardenConfig.State(data, now)
	now = now or os.time()
	local species = DailyGardenConfig.Species(now)
	if not species then
		return nil
	end
	return {
		day = DailyGardenConfig.DayNumber(now),
		id = species.id,
		name = species.name,
		rarity = species.rarity,
		meshName = species.meshName,
		color = species.color,
		bonus = DailyGardenConfig.HarvestBonus,
		waiting = DailyGardenConfig.IsWaiting(data, now),
		petals = DailyGardenConfig.PatchPetals,
		seeds = DailyGardenConfig.PatchSeeds,
		seedId = FlowerDatabase.GetSeedId(species.id),
	}
end

-- One line for the welcome back card and the pill at the top of the screen
function DailyGardenConfig.Headline(now)
	local species = DailyGardenConfig.Species(now)
	if not species then
		return ""
	end
	return species.name .. " day"
end

function DailyGardenConfig.Describe(data, now)
	local species = DailyGardenConfig.Species(now)
	if not species then
		return ""
	end
	if DailyGardenConfig.IsWaiting(data, now) then
		return "Wild " .. species.name .. " has come up by your gate."
	end
	return species.name .. " sells for half again today."
end

------------------------------------------------------------------------
-- Gathering it
------------------------------------------------------------------------

-- Moves the save on by one gathered day and reports what is owed. Returns nil
-- and a reason when there is nothing to gather, and changes nothing in that
-- case. The service hands the rewards over through the PlayerData API, the
-- same split GiftCalendarConfig uses, so the client is told the usual way.
function DailyGardenConfig.Gather(data, now)
	now = now or os.time()
	if not data then
		return nil, "nodata"
	end
	if not DailyGardenConfig.IsWaiting(data, now) then
		return nil, "gathered"
	end
	local species = DailyGardenConfig.Species(now)
	if not species then
		return nil, "nospecies"
	end

	data.dailyGarden = { lastGatherDay = DailyGardenConfig.DayNumber(now) }

	return {
		id = species.id,
		name = species.name,
		rarity = species.rarity,
		petals = DailyGardenConfig.PatchPetals,
		seedId = FlowerDatabase.GetSeedId(species.id),
		seeds = DailyGardenConfig.PatchSeeds,
	}
end

return DailyGardenConfig
