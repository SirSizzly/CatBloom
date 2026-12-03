-- ForageConfig.lua (ServerStorage)
-- What is out in the countryside to be found, and what it is worth.
--
-- The world is 540 by 340 and nearly all of it is scenery nobody has a reason
-- to walk to: 47 meadow trees, 24 bushes and 19 flower patches, placed to look
-- at. The playtester asked for a bigger map and somewhere to explore for rare
-- seeds, and the map is already big. What it is missing is anything in it.
--
-- So each player gets a handful of spots a day, out among that scenery, found
-- by walking up to them and gathering the same way the wildflower patch by the
-- gate is gathered. No new currency, no new verb.
--
-- Two things shape how this is built:
--
--   The countryside is shared ground. A spot belongs to one player, so it
--   cannot be a body standing in the world or everyone would see everyone
--   else's. The spots are worked out here, sent to their owner, and drawn on
--   that player's own device. The server keeps none of it: it recomputes the
--   same list when a gather comes in and checks the player is standing there.
--
--   A spot is anchored to something that is already there. A patch of berries
--   grows under a bush, mushrooms at the foot of a tree. Dropping them on open
--   grass would read as litter, and the scenery finally gets a job.
--
-- Pure maths, no instances, random passed in where it is rolled, so a run can
-- check a year of days against a hand-built save without starting a server.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local ForageConfig = {}

------------------------------------------------------------------------
-- The numbers
------------------------------------------------------------------------

-- How many spots a player gets a day. Few enough that finding one is worth
-- something, enough that a walk out is never wasted.
--
-- NEEDS JAMES: 5 is a first guess, and it is the number that decides whether
-- the countryside is a daily errand or an occasional treat.
ForageConfig.SpotsPerDay = 5

-- How far from a spot you can gather it. Generous, because the ground out
-- there is uneven and nobody should have to hunt for the exact stud.
ForageConfig.Reach = 14

-- What each kind of spot is, where it grows and what it gives.
--
-- `anchor` names the scenery it attaches to. `weather` and `time` gate a spot
-- to conditions, which is what makes a rainy evening worth going out in
-- rather than just being a filter on the screen.
ForageConfig.Kinds = {
	{
		id = "berries",
		name = "Wild berries",
		anchor = "Bush",
		found = "You picked a handful of berries.",
		petals = { 20, 45 },
		seeds = 1,
		rarities = { "Common" },
		weight = 10,
		color = Color3.fromRGB(206, 108, 140),
	},
	{
		id = "mushrooms",
		name = "Toadstool ring",
		anchor = "MeadowTree",
		found = "A ring of toadstools, right at the roots.",
		petals = { 30, 60 },
		seeds = 1,
		rarities = { "Common", "Uncommon" },
		weight = 10,
		color = Color3.fromRGB(226, 148, 120),
	},
	{
		id = "seedhead",
		name = "Gone to seed",
		anchor = "FlowerPatch",
		found = "Seed heads, dry and ready.",
		petals = { 15, 35 },
		seeds = 2,
		rarities = { "Common", "Uncommon" },
		weight = 10,
		color = Color3.fromRGB(226, 206, 140),
	},
	{
		id = "moonmoss",
		name = "Moonmoss",
		anchor = "MeadowTree",
		found = "Moss, glowing faintly on the north side.",
		petals = { 60, 120 },
		seeds = 1,
		rarities = { "Uncommon" },
		-- Only after dark, which is the whole point of it. Weighted low so a
		-- night is an ordinary night with a little moonmoss in it, not a
		-- moonmoss night: at equal weight four of five spots came up moonmoss
		-- and the gating stopped being a treat and became the weather.
		time = "Night",
		weight = 3,
		color = Color3.fromRGB(168, 196, 248),
	},
	{
		id = "rainpool",
		name = "Rain pool",
		anchor = "Bush",
		found = "A pool held in the leaves, with something floating in it.",
		petals = { 50, 100 },
		seeds = 1,
		rarities = { "Uncommon" },
		weather = "Rain",
		weight = 3,
		color = Color3.fromRGB(150, 200, 230),
	},
}

ForageConfig.KindById = {}
for _, kind in ipairs(ForageConfig.Kinds) do
	ForageConfig.KindById[kind.id] = kind
end

-- The chance a spot gives something better than its own band: one Rare seed
-- instead of what it promised. Low, because the point is the walk, and a
-- countryside that reliably pays Rares makes hybridising pointless.
--
-- NEEDS JAMES: 8 percent. The Rare band is 620 to 2,250 Petals a flower, so
-- this is the single most valuable number here.
ForageConfig.LuckyChance = 0.08

------------------------------------------------------------------------
-- The day's deal
------------------------------------------------------------------------

local function hash(value)
	local n = value % 4294967296
	n = (n * 2654435761) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 15))
	n = (n * 2246822519) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 13))
	return n
end

function ForageConfig.DayNumber(now)
	return DailyGardenConfig.DayNumber(now)
end

-- Is this kind of spot out today, given the weather and the hour? A gated kind
-- that does not match simply is not dealt, so a player never sees a spot they
-- cannot take.
function ForageConfig.Allowed(kind, weather, timeOfDay)
	if kind.weather and kind.weather ~= weather then
		return false
	end
	if kind.time and kind.time ~= timeOfDay then
		return false
	end
	return true
end

-- The spots this player has today.
--
-- `anchors` is a list of { name = "Bush", position = Vector3 } collected from
-- the world by the caller, because this module never touches instances. The
-- same day and the same player always produce the same list, so the server can
-- recompute it to check a gather rather than remembering anything.
function ForageConfig.SpotsFor(data, anchors, now, userId, weather, timeOfDay)
	local day = ForageConfig.DayNumber(now)
	local salt = day * 7919 + (userId or 0) % 100003

	-- Which kinds are out at all right now, each listed as many times as its
	-- weight, so drawing one at random respects the weighting
	local live = {}
	for _, kind in ipairs(ForageConfig.Kinds) do
		if ForageConfig.Allowed(kind, weather, timeOfDay) then
			for _ = 1, (kind.weight or 10) do
				table.insert(live, kind)
			end
		end
	end
	if #live == 0 or #anchors == 0 then
		return {}
	end

	-- Group the anchors by what they are, so a berry spot lands under a bush
	local byName = {}
	for _, anchor in ipairs(anchors) do
		byName[anchor.name] = byName[anchor.name] or {}
		table.insert(byName[anchor.name], anchor)
	end

	local spots, usedAnchor = {}, {}
	local attempts = 0
	while #spots < ForageConfig.SpotsPerDay and attempts < ForageConfig.SpotsPerDay * 12 do
		attempts = attempts + 1
		local kind = live[(hash(salt + attempts * 31) % #live) + 1]
		local pool = byName[kind.anchor]
		if pool and #pool > 0 then
			local pick = (hash(salt + attempts * 104729) % #pool) + 1
			local anchor = pool[pick]
			local key = kind.anchor .. ":" .. pick
			if not usedAnchor[key] then
				usedAnchor[key] = true
				table.insert(spots, {
					index = #spots + 1,
					kindId = kind.id,
					name = kind.name,
					position = anchor.position,
					color = kind.color,
				})
			end
		end
	end
	return spots
end

------------------------------------------------------------------------
-- Gathering
------------------------------------------------------------------------

function ForageConfig.Read(data)
	data.forage = data.forage or {}
	data.forage.taken = data.forage.taken or {}
	data.forage.day = data.forage.day or 0
	data.forage.total = data.forage.total or 0
	return data.forage
end

-- Yesterday's list is thrown away rather than kept, so the save never grows
function ForageConfig.RollOver(data, now)
	local forage = ForageConfig.Read(data)
	local day = ForageConfig.DayNumber(now)
	if forage.day ~= day then
		forage.day = day
		forage.taken = {}
	end
	return forage
end

function ForageConfig.AlreadyTaken(data, index, now)
	local forage = ForageConfig.RollOver(data, now)
	return forage.taken[tostring(index)] == true
end

-- Seeds of the rarities this kind gives, in a fixed order so a test can
-- predict them. Only species the shop would ever carry or that the player has
-- already discovered, for the same reason an order is never for the
-- unreachable.
function ForageConfig.SeedPool(data, rarities)
	local discovered = {}
	local collection = data and data.collection
	for _, id in ipairs((collection and collection.discoveredFlowers) or {}) do
		discovered[id] = true
	end
	if collection and type(collection.discoveredFlowers) == "table" then
		for key, value in pairs(collection.discoveredFlowers) do
			if type(key) == "string" and value then
				discovered[key] = true
			end
		end
	end
	local wanted = {}
	for _, rarity in ipairs(rarities) do
		wanted[rarity] = true
	end
	local pool = {}
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if wanted[flower.rarity] and not flower.isVariant
			and (FlowerDatabase.ShopRarities[flower.rarity] or discovered[flower.id]) then
			table.insert(pool, flower.id)
		end
	end
	table.sort(pool)
	return pool
end

-- What one spot pays. `random` is passed in so a test can hand it one that
-- always rolls lucky and one that never does.
function ForageConfig.Reward(data, kindId, now, userId, index, random)
	random = random or math.random
	local kind = ForageConfig.KindById[kindId]
	if not kind then
		return nil
	end
	local salt = ForageConfig.DayNumber(now) * 7919 + (userId or 0) % 100003 + index * 577

	local low, high = kind.petals[1], kind.petals[2]
	local petals = low + (hash(salt) % math.max(1, high - low + 1))

	local lucky = random() < ForageConfig.LuckyChance
	local rarities = lucky and { "Rare" } or kind.rarities
	local pool = ForageConfig.SeedPool(data, rarities)
	if #pool == 0 and lucky then
		-- No Rare in reach yet, so fall back rather than paying nothing
		lucky = false
		pool = ForageConfig.SeedPool(data, kind.rarities)
	end

	-- A lucky find is one good thing, not a handful of them. A seedhead gives
	-- two seeds normally, and two Rare seeds at 620 to 2,250 Petals a flower
	-- would make an 8 percent roll worth more than a day in the garden.
	local howMany = lucky and 1 or kind.seeds
	local seeds = {}
	for seedIndex = 1, howMany do
		if #pool > 0 then
			table.insert(seeds, pool[(hash(salt + seedIndex * 7717) % #pool) + 1])
		end
	end

	return {
		petals = petals,
		seeds = seeds,
		lucky = lucky,
		name = kind.name,
		found = kind.found,
	}
end

-- Marks a spot gathered. The caller pays; this only records.
function ForageConfig.Take(data, index, now)
	local forage = ForageConfig.RollOver(data, now)
	if forage.taken[tostring(index)] then
		return false, "You have already been there today."
	end
	forage.taken[tostring(index)] = true
	forage.total = (forage.total or 0) + 1
	return true
end

------------------------------------------------------------------------
-- A self check
------------------------------------------------------------------------

function ForageConfig.Check(data, anchors, now, userId)
	data = data or { collection = { discoveredFlowers = {} }, inventory = {} }
	anchors = anchors or {}
	local report = {}
	for _, weather in ipairs({ "Sunny", "Rain" }) do
		for _, timeOfDay in ipairs({ "Day", "Night" }) do
			local spots = ForageConfig.SpotsFor(data, anchors, now, userId, weather, timeOfDay)
			local kinds = {}
			for _, spot in ipairs(spots) do
				kinds[spot.kindId] = (kinds[spot.kindId] or 0) + 1
			end
			local parts = {}
			for id, n in pairs(kinds) do
				table.insert(parts, ("%s x%d"):format(id, n))
			end
			table.sort(parts)
			table.insert(report, ("%-6s %-5s -> %d spots: %s"):format(weather, timeOfDay,
				#spots, #parts > 0 and table.concat(parts, ", ") or "none"))
		end
	end
	return table.concat(report, "\n")
end

return ForageConfig
