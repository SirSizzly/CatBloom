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
--
-- The same day number also deals a cat. One species is passing through every
-- garden today and is gone tomorrow, which is the other half of a reason to
-- open the game this morning rather than next week.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))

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

-- The cat passing through.
--
-- No Petals and no items: the reward is the cat itself, and it only arrives
-- if the player does not already have that species. MEASURED on December 2
-- 2026 against the rest of the cat system, so the size of this is on the
-- record too.
--
-- The pool is Common and Uncommon only, sixteen of the thirty two cats. Those
-- cats give a passive bonus of 2 or 3 percent against caps of 35 to 100, and
-- only the five on the team count, so sixteen free Commons are worth about 15
-- percent on a team of five. That is a gentle on ramp for a new player and
-- nothing a long term player would notice.
--
-- The pool stops at Rare on purpose. Flowers attracting cats is the thing
-- this game has that no other garden game has, and dealing out the Epics and
-- Legendaries for free every month would quietly delete it. The rare cats
-- still have to be grown for.
DailyGardenConfig.CatRarities = { Common = true, Uncommon = true }

-- Where the patch stands, in lot space. Just inside the gate (which is at
-- x -9) and to the left of the flagstone walk, on the mown lawn in front of
-- the cottage, whose left wall is at x -18 and whose front is at z 7. Clear of
-- the decoration grid, which starts at x 2.4.
DailyGardenConfig.PatchCenter = Vector3.new(-16.4, 0, 3.6)
DailyGardenConfig.PatchRadius = 1.9

-- Where the same cat stands when it comes out of the garden and onto the
-- street, in world space. MEASURED in Studio on December 2 by raying the
-- ground: the south pavement runs from z -12 to z -8 at y 0.25, the street
-- itself starts at z -7, and the grass behind starts at z -13. Juniper and his
-- cart take x -15.7 to -10.7 of it, so the cat is put a few studs along at
-- x -6, which is clear of him and still the same spot a player walks to.
--
-- Six rather than seven and a half, which was the first number: at seven and a
-- half the cat could get within about half a stud of Juniper's elbow at the
-- near end of its patch, which read as crowding him. At six the closest it
-- gets is a little over two studs, and the pavement is clear out to x 6.
--
-- The reach is how far it may pad along the pavement and across it. Across is
-- the short one on purpose: 1.3 keeps every step of it on the flagstones
-- rather than out into the road.
DailyGardenConfig.StreetCatSpot = Vector3.new(-6, 1.7, -10.2)
DailyGardenConfig.StreetCatReach = Vector3.new(2.4, 0, 1.3)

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
--
-- `salt` keeps two pools apart. Flowers and cats both happen to hold sixteen
-- species, so without it they would share a cache entry and a deal, and the
-- Mossbell day would be the Snowpaw day for ever. Salt 0 is the flowers and
-- leaves their deal exactly as it was.
local orderCache = {}
local function cycleOrder(salt, cycle, size)
	local bySalt = orderCache[salt]
	if not bySalt then
		bySalt = {}
		orderCache[salt] = bySalt
	end
	local cached = bySalt[cycle]
	if cached and #cached == size then
		return cached
	end

	local order = {}
	for index = 1, size do
		order[index] = index
	end
	-- Fisher and Yates, drawing from the hash rather than math.random, because
	-- every server has to land on the same deal
	local roll = hash(cycle + salt * 1000003)
	for index = size, 2, -1 do
		roll = hash(roll + index)
		local swap = (roll % index) + 1
		order[index], order[swap] = order[swap], order[index]
	end

	-- A cycle must not open on the species the one before it closed on
	if size > 1 then
		local previous = bySalt[cycle - 1]
		if previous and previous[size] == order[1] then
			order[1], order[2] = order[2], order[1]
		end
	end

	bySalt[cycle] = order
	return order
end

-- Deals one entry of `list` for the day, the same way on every server
local function dealt(list, salt, now)
	local size = #list
	if size == 0 then
		return nil
	end
	local day = DailyGardenConfig.DayNumber(now)
	local cycle = math.floor(day / size)
	local position = day % size
	-- Deal the cycle before this one first, so the no-repeat check at the
	-- boundary has something to look at
	cycleOrder(salt, cycle - 1, size)
	local order = cycleOrder(salt, cycle, size)
	return list[order[position + 1]]
end

-- The same deal, for anything else in the game that wants one thing a day out
-- of a fixed list. Salt 0 is the flower of the day and salt 1 the cat, so a
-- caller picks a salt of its own and nothing drifts into anybody else's
-- rotation. The travelling merchant uses salts 2 to 5.
DailyGardenConfig.Deal = dealt

-- The species of the day, as the flower database entry. Never nil as long as
-- the database holds at least one Common.
function DailyGardenConfig.Species(now)
	return dealt(speciesPool(), 0, now)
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
-- Which cat is passing through
------------------------------------------------------------------------

-- Dealt exactly like the flower, from its own salt, so a Mossbell morning is
-- not always a Snowpaw morning.
local catPool
local function catSpeciesPool()
	if catPool then
		return catPool
	end
	catPool = {}
	for _, cat in ipairs(CatDatabase.GetAll()) do
		if DailyGardenConfig.CatRarities[cat.rarity] then
			table.insert(catPool, cat)
		end
	end
	table.sort(catPool, function(a, b)
		return a.id < b.id
	end)
	return catPool
end

DailyGardenConfig.CatPool = catSpeciesPool

function DailyGardenConfig.CatSpecies(now)
	return dealt(catSpeciesPool(), 1, now)
end

-- The second the day rolls over, which is when the cat leaves. Worked out
-- from the day number so it can never disagree with it.
function DailyGardenConfig.EndOfDay(now)
	return (DailyGardenConfig.DayNumber(now) + 1) * SECONDS_PER_DAY
end

-- Has this player already won this species over, by any route
function DailyGardenConfig.OwnsCat(data, catId)
	if not catId then
		return false
	end
	for _, owned in ipairs(data and data.inventory and data.inventory.cats or {}) do
		if owned.species == catId or owned.id == catId then
			return true
		end
	end
	return false
end

-- What the pill draws. nil when the pool is empty, which can only happen if
-- the cat database loses every Common and Uncommon.
function DailyGardenConfig.CatState(data, now)
	local cat = DailyGardenConfig.CatSpecies(now)
	if not cat then
		return nil
	end
	return {
		id = cat.id,
		name = cat.name,
		rarity = cat.rarity,
		meshName = cat.meshName,
		owned = DailyGardenConfig.OwnsCat(data, cat.id),
	}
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
		cat = DailyGardenConfig.CatState(data, now),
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
