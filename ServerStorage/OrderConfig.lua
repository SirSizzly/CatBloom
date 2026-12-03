-- OrderConfig.lua (ServerStorage)
-- Flower orders from the villagers: who wants what, by when, and for how much.
--
-- This is the fix for the thing the playtester actually complained about. A
-- new save has eight squares and flowers that take two to five minutes, so the
-- first half hour is thirty seconds of tapping and then nothing. Every idea in
-- his notes (mining, cooking, crafting, quest givers, exploring) was a guess at
-- filling that wait. Orders fill it with the thing the game is already about:
-- you now have a reason to plant a particular flower rather than whichever one
-- is cheapest, and a reason to walk out of your gate.
--
-- What an order is: a villager wants a few of one to three species, by a
-- deadline in real time, for Petals at a premium over selling them. You carry
-- at most three at once and you choose which to take, so taking one is a
-- decision about what your garden will be growing for the next hour.
--
-- Rules that are not negotiable:
--   Delivery is in person, out of your own bag. The cats pick and the fairy
--   sows, and neither of them ever delivers, because the automation runs the
--   task and does not trade. That is James's rule from December 2 and orders
--   are exactly the place it would be tempting to break it.
--
--   An order that runs out of time lapses quietly. Nothing is lost, nothing is
--   taken, no streak breaks. A deadline that punishes you turns a cozy game
--   into a job, and the tester's complaint was boredom, not a lack of pressure.
--
-- The maths lives here rather than in the service so a run can require it and
-- feed it a hand-built save without starting a server, which is how most of
-- the bugs in this game have been found. Anything that rolls dice takes the
-- random source as an argument so a test can hand it one that always wins.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local OrderConfig = {}

local SECONDS_PER_DAY = 86400

------------------------------------------------------------------------
-- The numbers, all in one place
------------------------------------------------------------------------

-- How many orders a player may hold at once. Three is enough to plan a garden
-- around and few enough that choosing one means not choosing another.
OrderConfig.MaxHeld = 3

-- What an order pays, as a multiple of what the same flowers would sell for.
-- A premium rather than a windfall: the point is to make planting on purpose
-- better than planting whatever, not to make selling pointless.
--
-- NEEDS JAMES: 1.35 is a first guess. Lower and nobody bothers walking out;
-- much higher and selling flowers stops being worth doing at all.
OrderConfig.PayMultiplier = 1.35

-- A flat handful on top, so a Common order is still worth taking early on when
-- 35 percent of very little is nothing.
OrderConfig.PayFloor = 40

-- How long you get, as a multiple of the time it takes to grow the order from
-- nothing. Generous on purpose: the deadline is there to make you choose, not
-- to make you hurry.
OrderConfig.DeadlineSlack = 2.4

-- Whatever the maths says, no order is ever shorter than this or longer than
-- this. The floor keeps a Common order from expiring while you walk to the
-- board; the ceiling keeps a Rare one from sitting in the list for a week.
OrderConfig.MinDeadline = 15 * 60
OrderConfig.MaxDeadline = 3 * SECONDS_PER_DAY

-- How many flowers an order asks for, by the rarity of the species asked for.
-- Commons come in handfuls, a Rare is one or two.
OrderConfig.CountByRarity = {
	Common = { 3, 6 },
	Uncommon = { 2, 4 },
	Rare = { 1, 2 },
	Epic = { 1, 1 },
	Legendary = { 1, 1 },
	Mythic = { 1, 1 },
}

------------------------------------------------------------------------
-- The villagers
------------------------------------------------------------------------

-- Four of them, each with a trade that explains what they ask for, because an
-- order from "Villager 3" is a quest menu with extra steps. James's rule from
-- December 1 is that a design matches the name, so the look of each one is
-- written down here next to what they want.
--
-- `rarities` is what this villager's orders are drawn from. Between them they
-- cover the whole ladder, so a new player always has someone to serve and a
-- player with a full book always has someone worth serving.
OrderConfig.Villagers = {
	{
		id = "Marigold",
		name = "Marigold",
		trade = "baker",
		blurb = "Keeps the bakery window full. Wants whatever is bright.",
		look = "Round and cheerful in a flour-dusted apron, a headscarf the colour of egg yolk, sleeves pushed up.",
		-- Everything she asks for is buyable on day one, so the first order a
		-- new player ever sees is one they can actually take
		rarities = { "Common" },
		species = 1,
		accent = Color3.fromRGB(250, 206, 120),
	},
	{
		id = "Thistle",
		name = "Thistle",
		trade = "dyer",
		blurb = "Dyes cloth in the yard behind the shop. Wants colour, in quantity.",
		look = "Thin and tall, forearms stained blue to the elbow, a leather apron and a rag at the belt.",
		rarities = { "Common", "Uncommon" },
		species = 2,
		accent = Color3.fromRGB(150, 160, 230),
	},
	{
		id = "Rowan",
		name = "Rowan",
		trade = "beekeeper",
		blurb = "Keeps the hives past the fountain. Wants what the butterflies want.",
		look = "Broad hat with netting pushed back off the face, pale canvas coat, smoker hanging from one hand.",
		rarities = { "Uncommon", "Rare" },
		species = 2,
		-- Rowan asks only for species that actually attract something, which
		-- is a thing the database already knows and nothing has ever used
		butterfliesOnly = true,
		accent = Color3.fromRGB(246, 196, 108),
	},
	{
		id = "Clementine",
		name = "Clementine",
		trade = "collector",
		blurb = "Has a glasshouse and too much time. Wants what is hard to get.",
		look = "Old, upright, half-moon glasses, a good coat gone shabby, secateurs in the breast pocket.",
		rarities = { "Rare", "Epic", "Legendary", "Mythic" },
		species = 1,
		accent = Color3.fromRGB(196, 150, 220),
	},
}

OrderConfig.VillagerById = {}
for _, villager in ipairs(OrderConfig.Villagers) do
	OrderConfig.VillagerById[villager.id] = villager
end

------------------------------------------------------------------------
-- Friendship
------------------------------------------------------------------------

-- Delivering to the same villager over and over is how you get to know them.
-- The steps are deliberately far apart: the reward for serving Clementine
-- twenty five times should feel like a thing you did, not a thing you passed.
--
-- NEEDS JAMES: the rewards are named here but the decoration and title ids
-- have to exist before this can pay out. Until then a step pays its Petals and
-- says so, which is honest rather than silently dropping the good part.
OrderConfig.FriendshipSteps = {
	{ deliveries = 3, petals = 250, title = nil },
	{ deliveries = 8, petals = 800, title = nil },
	{ deliveries = 15, petals = 2500, title = nil },
	{ deliveries = 25, petals = 8000, title = nil },
}

------------------------------------------------------------------------
-- What a player can actually be asked for
------------------------------------------------------------------------

-- An order for a species you have no way of getting is not a goal, it is a
-- wall. So the pool is what the shop sells plus what you have already found:
-- anything else and the order board turns into a list of things you cannot do.
function OrderConfig.PoolFor(data, rarities, butterfliesOnly)
	local discovered = {}
	local collection = data and data.collection
	for _, id in ipairs((collection and collection.discoveredFlowers) or {}) do
		discovered[id] = true
	end
	-- A table keyed by id rather than a list is also in use in places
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
		local reachable = FlowerDatabase.ShopRarities[flower.rarity] or discovered[flower.id]
		local attracts = (not butterfliesOnly)
			or (flower.butterflyAttraction and #flower.butterflyAttraction > 0)
		if wanted[flower.rarity] and reachable and attracts and not flower.isVariant then
			-- A seasonal variant retires with its event, so an order for one
			-- could outlive the only way of growing it
			table.insert(pool, flower)
		end
	end
	table.sort(pool, function(a, b)
		return a.id < b.id
	end)
	return pool
end

------------------------------------------------------------------------
-- Dealing the orders
------------------------------------------------------------------------

-- The same hash the daily garden deals from, kept locally because that one is
-- a local function and reaching into another module for it would break the
-- moment somebody tidied it.
local function hash(value)
	local n = value % 4294967296
	n = (n * 2654435761) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 15))
	n = (n * 2246822519) % 4294967296
	n = bit32.bxor(n, bit32.rshift(n, 13))
	return n
end

-- Orders are worked out rather than stored, so a player's four offers are the
-- same on every server all day and nobody has to write anything down. The
-- player's own id goes into the salt, so two people at the same board see
-- different orders, which is the thing that makes swapping flowers with each
-- other worth doing.
local function pick(list, salt, index)
	if #list == 0 then
		return nil
	end
	return list[(hash(salt + index * 7919) % #list) + 1]
end

local function countFor(rarity, salt)
	local band = OrderConfig.CountByRarity[rarity] or { 1, 2 }
	local span = band[2] - band[1]
	if span <= 0 then
		return band[1]
	end
	return band[1] + (salt % (span + 1))
end

-- What an order is worth and how long it runs. Both come from the flowers
-- themselves, so a retune of the flower prices carries straight through and an
-- order can never be worth less than selling what it asks for.
function OrderConfig.Pay(lines)
	local total = 0
	for _, line in ipairs(lines) do
		local flower = FlowerDatabase.GetById and FlowerDatabase.GetById(line.flowerId)
		local sell = (flower and flower.sellPrice) or 0
		total = total + sell * line.count
	end
	return math.floor(total * OrderConfig.PayMultiplier + OrderConfig.PayFloor)
end

function OrderConfig.Deadline(lines)
	local longest = 0
	for _, line in ipairs(lines) do
		local flower = FlowerDatabase.GetById and FlowerDatabase.GetById(line.flowerId)
		local grow = (flower and flower.growthTime) or 120
		-- One square at a time is the pessimistic read and the fair one: a new
		-- player has eight squares and may well be using them for something
		longest = math.max(longest, grow * line.count)
	end
	return math.clamp(math.floor(longest * OrderConfig.DeadlineSlack),
		OrderConfig.MinDeadline, OrderConfig.MaxDeadline)
end

-- The offer a villager is making to this player today. One each, stable all
-- day, and gone tomorrow whether or not it was taken.
function OrderConfig.OfferFor(data, villagerId, now, userId)
	local villager = OrderConfig.VillagerById[villagerId]
	if not villager then
		return nil
	end
	local day = DailyGardenConfig.DayNumber(now)
	-- The save does not hold the player's id, so it is passed in. Without it
	-- every player in the game would be shown the same four orders.
	--
	-- The delivered count goes in too, so filling an order rolls the next one
	-- instead of the villager asking for the same flowers again until
	-- tomorrow. That was the whole reason the board went stale after one
	-- round. The count only ever rises, so an order already on the board
	-- cannot change under a player who is out picking for it.
	local filled = OrderConfig.Read(data).friendship[villagerId] or 0
	local salt = day * 31 + (userId or 0) % 100003 + filled * 7919

	local pool = OrderConfig.PoolFor(data, villager.rarities, villager.butterfliesOnly)
	if #pool == 0 then
		return nil
	end

	local lines, seen = {}, {}
	for index = 1, math.min(villager.species, #pool) do
		local flower = pick(pool, salt + index * 101, index)
		if flower and not seen[flower.id] then
			seen[flower.id] = true
			table.insert(lines, {
				flowerId = flower.id,
				name = flower.name,
				rarity = flower.rarity,
				count = countFor(flower.rarity, salt + index * 37),
			})
		end
	end
	if #lines == 0 then
		return nil
	end

	return {
		villagerId = villager.id,
		villagerName = villager.name,
		day = day,
		lines = lines,
		petals = OrderConfig.Pay(lines),
		duration = OrderConfig.Deadline(lines),
	}
end

-- Every villager's offer at once, for the board by the fountain
function OrderConfig.OffersFor(data, now, userId)
	local offers = {}
	for _, villager in ipairs(OrderConfig.Villagers) do
		local offer = OrderConfig.OfferFor(data, villager.id, now, userId)
		if offer then
			table.insert(offers, offer)
		end
	end
	return offers
end

------------------------------------------------------------------------
-- What the player is carrying
------------------------------------------------------------------------

function OrderConfig.Read(data)
	data.orders = data.orders or {}
	data.orders.held = data.orders.held or {}
	data.orders.friendship = data.orders.friendship or {}
	data.orders.delivered = data.orders.delivered or 0
	return data.orders
end

-- The orders still standing, with anything past its deadline dropped. Lapsing
-- happens here rather than on a timer so it costs nothing and can never fire
-- while the player is offline and surprise them with a notification.
function OrderConfig.Active(data, now)
	now = now or os.time()
	local orders = OrderConfig.Read(data)
	local alive, lapsed = {}, {}
	for _, order in ipairs(orders.held) do
		if (order.dueAt or 0) > now then
			table.insert(alive, order)
		else
			table.insert(lapsed, order)
		end
	end
	orders.held = alive
	return alive, lapsed
end

function OrderConfig.Holding(data, villagerId, now)
	for _, order in ipairs(OrderConfig.Active(data, now)) do
		if order.villagerId == villagerId then
			return order
		end
	end
	return nil
end

-- Taking one. Returns the order, or nil and a reason the player can read.
function OrderConfig.Take(data, villagerId, now, userId)
	now = now or os.time()
	local orders = OrderConfig.Read(data)
	local alive = OrderConfig.Active(data, now)

	if #alive >= OrderConfig.MaxHeld then
		return nil, ("You are already carrying %d orders."):format(OrderConfig.MaxHeld)
	end
	if OrderConfig.Holding(data, villagerId, now) then
		return nil, "You are already doing one for them."
	end

	local offer = OrderConfig.OfferFor(data, villagerId, now, userId)
	if not offer then
		return nil, "They have nothing to ask for today."
	end

	local order = {
		villagerId = offer.villagerId,
		villagerName = offer.villagerName,
		lines = offer.lines,
		petals = offer.petals,
		takenAt = now,
		dueAt = now + offer.duration,
	}
	table.insert(orders.held, order)
	return order
end

------------------------------------------------------------------------
-- Delivering
------------------------------------------------------------------------

-- How many of a species are in the bag.
--
-- Flowers are NOT stored the way seeds are. A seed is a plain id string; a
-- picked flower is a table carrying its id, name, rarity and when it was
-- picked, because the museum and the collection book need all of that. Reading
-- the list as if it held strings counted zero of everything and a delivery
-- could never be made, which is what a test with one of every flower in the
-- bag turned up. Both shapes are accepted here so an older save cannot break.
local function flowerIdOf(entry)
	if type(entry) == "table" then
		return entry.id
	end
	return entry
end

function OrderConfig.CountInBag(data, flowerId)
	local held = 0
	for _, entry in ipairs(((data or {}).inventory or {}).flowers or {}) do
		if flowerIdOf(entry) == flowerId then
			held = held + 1
		end
	end
	return held
end

-- What is still missing, so the card can say "two more Petalune" rather than
-- just refusing
function OrderConfig.Missing(data, order)
	local short = {}
	for _, line in ipairs(order.lines) do
		local have = OrderConfig.CountInBag(data, line.flowerId)
		if have < line.count then
			table.insert(short, {
				flowerId = line.flowerId,
				name = line.name,
				need = line.count - have,
			})
		end
	end
	return short
end

function OrderConfig.CanDeliver(data, order)
	return #OrderConfig.Missing(data, order) == 0
end

-- Hands the flowers over. Takes them out of the bag, drops the order, counts
-- the friendship and says what it is worth. Does NOT touch currency: the
-- caller pays, because only the service has the player.
function OrderConfig.Deliver(data, villagerId, now)
	now = now or os.time()
	local orders = OrderConfig.Read(data)
	local order = OrderConfig.Holding(data, villagerId, now)
	if not order then
		return nil, "You are not carrying one for them."
	end
	local short = OrderConfig.Missing(data, order)
	if #short > 0 then
		local parts = {}
		for _, item in ipairs(short) do
			table.insert(parts, ("%d more %s"):format(item.need, item.name))
		end
		return nil, table.concat(parts, ", ")
	end

	-- Take the flowers out, exactly as many as were asked for. Oldest first,
	-- so a player keeps the ones they picked most recently, which are the ones
	-- they are most likely to be saving for the museum.
	local bag = data.inventory.flowers
	for _, line in ipairs(order.lines) do
		local taken = 0
		local index = 1
		while index <= #bag and taken < line.count do
			if flowerIdOf(bag[index]) == line.flowerId then
				table.remove(bag, index)
				taken = taken + 1
			else
				index = index + 1
			end
		end
	end

	-- Drop it from the held list
	for index, held in ipairs(orders.held) do
		if held == order then
			table.remove(orders.held, index)
			break
		end
	end

	orders.friendship[villagerId] = (orders.friendship[villagerId] or 0) + 1
	orders.delivered = (orders.delivered or 0) + 1

	-- Did that cross a friendship step?
	local reached = orders.friendship[villagerId]
	local step = nil
	for _, candidate in ipairs(OrderConfig.FriendshipSteps) do
		if candidate.deliveries == reached then
			step = candidate
		end
	end

	return {
		order = order,
		petals = order.petals,
		friendship = reached,
		step = step,
	}
end

------------------------------------------------------------------------
-- A self check, the way WorldCues does one
------------------------------------------------------------------------

-- Walks every villager against a hand-built save and reports anything that
-- cannot work, so a run can prove the shape of this without a server.
function OrderConfig.Check(data, now, userId)
	data = data or { collection = { discoveredFlowers = {} }, inventory = { flowers = {} } }
	now = now or os.time()
	local report = {}
	for _, villager in ipairs(OrderConfig.Villagers) do
		local pool = OrderConfig.PoolFor(data, villager.rarities, villager.butterfliesOnly)
		local offer = OrderConfig.OfferFor(data, villager.id, now, userId)
		if #pool == 0 then
			table.insert(report, ("%s: nothing in reach to ask for"):format(villager.id))
		elseif not offer then
			table.insert(report, ("%s: pool of %d but no offer came out"):format(villager.id, #pool))
		else
			local counts = {}
			for _, line in ipairs(offer.lines) do
				table.insert(counts, ("%dx %s (%s)"):format(line.count, line.name, line.rarity))
			end
			table.insert(report, ("%s: ok, pool %d, %s, %d Petals, %.1f hours")
				:format(villager.id, #pool, table.concat(counts, " and "),
					offer.petals, offer.duration / 3600))
		end
	end
	return table.concat(report, "\n")
end

return OrderConfig
