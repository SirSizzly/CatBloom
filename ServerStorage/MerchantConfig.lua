-- MerchantConfig.lua (ServerStorage)
-- The travelling merchant: who he is, when he is in town, and what is on the
-- cart today.
--
-- The street is the part of the world nobody walks down. It has an arch, carts,
-- bunting and a fountain, and no reason to be on it, so players spawn, find
-- their gate and never come back out. This gives it a reason: for part of
-- every day a merchant parks a cart on the pavement opposite the shop with
-- three things on it that the shop does not sell, and tomorrow he has three
-- different things.
--
-- The three slots, which is the whole of the offer:
--   1. A seed you cannot buy in the shop, at a fair price.
--   2. A rare seed at a price that stings.
--   3. A decoration worth saving up for.
--
-- As with the flower of the day, everything here is worked out from the day
-- number alone, so every server in the game agrees without storing anything,
-- and two players can say "he has Moonpetal today" and both be right. The
-- deal itself comes from DailyGardenConfig, under its own salts, so there is
-- one shuffle in the game rather than two that drift apart.
--
-- The maths lives here rather than in the service so a run can require it and
-- feed it a hand-built save without starting a server. WelcomeBackReport,
-- GiftCalendarConfig and DailyGardenConfig are the same pattern, and it is
-- how four bugs have been found so far.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local MerchantConfig = {}

local SECONDS_PER_HOUR = 3600
local SECONDS_PER_DAY = 86400

------------------------------------------------------------------------
-- The numbers, all in one place
------------------------------------------------------------------------

MerchantConfig.Name = "Juniper the Pedlar"
MerchantConfig.Slots = 3
MerchantConfig.StockPerSlot = 1          -- One of each per visit, so it is a treat and not a grind

-- When he is in town.
--
-- Two rounds a day, six hours each, on opposite sides of the clock. Roblox
-- clocks are UTC, so a single window shuts somebody's whole country out for
-- good, and two rounds twelve hours apart means every part of the world gets
-- one of them in its waking hours:
--
--   Round        UTC            Mountain        UK          Japan       Sydney
--   morning      04 to 10       21 to 03        04 to 10    13 to 19    15 to 21
--   afternoon    16 to 22       09 to 15        16 to 22    01 to 07    03 to 09
--
-- A walking window was tried first and thrown away. Dealing the start hour
-- from the day number let the window run past midnight, which meant some
-- calendar days held only three open hours and one held twenty one closed
-- ones, and a window still open after midnight went on showing yesterday's
-- stock. Fixed rounds give every day exactly twelve open hours, never wrap,
-- never overlap, and a player can learn them. The thing that changes from day
-- to day is the stock, which is what makes him worth coming back to.
--
-- These are hours of the UTC day, as whole hours. If James wants them moved it
-- is this one table.
MerchantConfig.Rounds = {
	{ from = 4, to = 10 },
	{ from = 16, to = 22 },
}

-- What the cart charges.
--
-- MEASURED against the rest of the economy on December 2 2026, so the size of
-- this is on the record. No existing price was changed to make room for it.
--
-- Nothing above Common is sold in the shop at all, so every seed on this cart
-- is one a player could otherwise only hybridize for. That is the draw and it
-- is also the risk: hybridizing is the deepest system in the game and a cart
-- that sold its results cheaply would quietly delete it. So the cart charges a
-- multiple of what the grown flower sells for, which makes it a convenience
-- and never an arbitrage:
--
--   Uncommon hybrid seed, 3x sell price:   180 to 270 Petals
--   Rare hybrid seed,     5x sell price:  2,000 to 3,000 Petals
--
-- For scale: the first row of land is 500 Petals, a Common shop seed is 10 to
-- 25 to 77, and the gift calendar pays about 143 Petals a day.
--
-- The markup is on the seed's own price, not on what the grown flower sells
-- for. Every flower has a real seed price now, so marking up the sell price
-- would charge twice for the same rarity. An Uncommon seed runs 80 to 204 and
-- a Rare seed 1,290 to 4,740, which is close to what the cart charged before
-- the prices were rescaled, and a Rare still costs about twice what the grown
-- flower sells for. It stings, which is what the queue asked for, and buying
-- one can never pay for itself. What it buys is the species, not the Petals.
--
-- The pool stops at Rare on purpose, the same place the cat and the flower of
-- the day stop. An Epic seed on the cart would be 8,000 to 20,000 Petals and
-- would be the only way most players ever saw one, and that is hybridization's
-- job.
MerchantConfig.SeedMarkup = { Uncommon = 4, Rare = 6 }
MerchantConfig.SeedRarities = { "Uncommon", "Rare" }

-- The decoration slot charges the listed price and not a Petal more. It is
-- not a markup and it is not a discount: it is a dear decoration put in front
-- of the player as something to want, which is the one thing a 51 item scrolling
-- shop cannot do. Rare and Epic only, for the same reason.
MerchantConfig.DecorRarities = { Rare = true, Epic = true }

-- Where the cart stands. Measured in Studio on December 2: the south pavement
-- in the middle of the street, directly opposite the shop door, with ten studs
-- of clear ground around it. On the walk between the spawn plaza and the park,
-- so it is passed rather than sought out.
MerchantConfig.Pitch = Vector3.new(-12, 0.25, -11)
MerchantConfig.Facing = 0                -- Degrees of yaw. 0 looks north, across the street.

------------------------------------------------------------------------
-- When he is in town
------------------------------------------------------------------------

function MerchantConfig.DayNumber(now)
	return DailyGardenConfig.DayNumber(now)
end

-- Every round of a given day, as absolute seconds, earliest first. No round
-- crosses midnight, which is the whole reason the rounds are fixed, so a round
-- always belongs to the day it opens on and the stock can never change under
-- a player's hands.
local function roundsFor(day)
	local midnight = day * SECONDS_PER_DAY
	local list = {}
	for _, round in ipairs(MerchantConfig.Rounds) do
		table.insert(list, {
			day = day,
			opensAt = midnight + round.from * SECONDS_PER_HOUR,
			closesAt = midnight + round.to * SECONDS_PER_HOUR,
		})
	end
	table.sort(list, function(a, b)
		return a.opensAt < b.opensAt
	end)
	return list
end

MerchantConfig.RoundsFor = roundsFor

-- The round `now` falls inside, or the next one if he is not here. Today and
-- tomorrow are enough to look at, because no round wraps.
function MerchantConfig.Visit(now)
	now = now or os.time()
	local today = MerchantConfig.DayNumber(now)
	for _, day in ipairs({ today, today + 1 }) do
		for _, round in ipairs(roundsFor(day)) do
			if now >= round.opensAt and now < round.closesAt then
				return { day = day, opensAt = round.opensAt, closesAt = round.closesAt, open = true }
			end
			if round.opensAt > now then
				return { day = day, opensAt = round.opensAt, closesAt = round.closesAt, open = false }
			end
		end
	end
	local round = roundsFor(today + 1)[1]
	return { day = today + 1, opensAt = round.opensAt, closesAt = round.closesAt, open = false }
end

function MerchantConfig.IsOpen(now)
	return MerchantConfig.Visit(now).open
end

------------------------------------------------------------------------
-- What is on the cart
------------------------------------------------------------------------

-- Hybrid only flowers of one rarity, in a fixed order, built once and cached.
-- Anything the ground refuses to plant is left out, because a seed that cannot
-- be planted is not a thing to sell anybody.
local seedPools = {}
local function seedPool(rarity)
	if seedPools[rarity] then
		return seedPools[rarity]
	end
	local pool = {}
	for _, flower in ipairs(FlowerDatabase.GetAll()) do
		if flower.rarity == rarity
			and not flower.isVariant
			and not flower.plantConditions
			and flower.obtainedBy == "Hybrid"
		then
			table.insert(pool, flower)
		end
	end
	table.sort(pool, function(a, b)
		return a.id < b.id
	end)
	seedPools[rarity] = pool
	return pool
end

local decorPool
local function decorations()
	if decorPool then
		return decorPool
	end
	decorPool = {}
	for _, decor in ipairs(DecorationDatabase.GetPermanent()) do
		if MerchantConfig.DecorRarities[decor.rarity]
			and (decor.costPetals or 0) > 0
			and (decor.costDewdrops or 0) == 0
		then
			table.insert(decorPool, decor)
		end
	end
	table.sort(decorPool, function(a, b)
		return a.id < b.id
	end)
	return decorPool
end

MerchantConfig.SeedPool = seedPool
MerchantConfig.DecorPool = decorations

function MerchantConfig.SeedPrice(flower)
	local markup = MerchantConfig.SeedMarkup[flower.rarity] or 4
	local base = flower.seedPrice or math.floor((flower.sellPrice or 100) * 0.35)
	return math.floor(base * markup)
end

-- The three offers for a given visit day. Each slot is dealt from its own
-- salt, so the Uncommon seed, the Rare seed and the decoration move
-- independently and the cart never reads the same two days running.
function MerchantConfig.Stock(day)
	day = day or MerchantConfig.DayNumber()
	local at = day * SECONDS_PER_DAY
	local offers = {}

	for index, rarity in ipairs(MerchantConfig.SeedRarities) do
		local flower = DailyGardenConfig.Deal(seedPool(rarity), 2 + index, at)
		if flower then
			table.insert(offers, {
				slot = #offers + 1,
				kind = "seed",
				category = "seeds",
				itemId = FlowerDatabase.GetSeedId(flower.id),
				speciesId = flower.id,
				name = flower.name .. " Seed",
				rarity = flower.rarity,
				meshName = flower.meshName,
				color = flower.color,
				price = MerchantConfig.SeedPrice(flower),
				currency = "petals",
				note = flower.rarity == "Rare" and "Not sold anywhere else" or "Hybrid only",
				description = flower.description,
			})
		end
	end

	local decor = DailyGardenConfig.Deal(decorations(), 5, at)
	if decor then
		table.insert(offers, {
			slot = #offers + 1,
			kind = "decoration",
			category = "decorations",
			itemId = decor.id,
			speciesId = decor.id,
			name = decor.name,
			rarity = decor.rarity,
			meshName = "Decor_" .. decor.id,
			price = decor.costPetals,
			currency = "petals",
			note = decor.category,
			description = decor.description,
		})
	end

	return offers
end

------------------------------------------------------------------------
-- What the signpost says he is bringing
------------------------------------------------------------------------

-- A closed cart used to say only when he was back, which tells a player when
-- to come and nothing about whether it is worth coming. The stock is dealt a
-- day ahead from the day number, so it costs nothing to say what is on it, and
-- a player who reads "Rare seed" four hours before he opens has four hours to
-- go and earn the Petals for it. That is the whole point of it.
--
-- Seeds by rarity and never by name, on purpose. A name would hand over a
-- hybrid the player has not discovered yet, and hybridization is the deepest
-- system in the game. A rarity is enough to plan around and gives nothing away.
--
-- The decoration is named outright, because a decoration is not a discovery:
-- all 51 of them are in the shop with their names on. Naming it is also what
-- makes this line worth reading twice, since the two seed slots are always an
-- Uncommon and a Rare and so always read the same, while the decoration is a
-- different one every day.
--
-- Both rounds of a day carry the same three things, so between the morning and
-- the afternoon round this reads back what he had this morning, which is true.

-- "a and b", "a, b and c", and so on. It leaves the list alone: the first
-- version of this took the last entry off with table.remove, which left the
-- caller counting one seed where there were two and the board reading
-- "Uncommon and Rare seed".
local function joined(list)
	local count = #list
	if count <= 1 then
		return list[1]
	end
	local head = {}
	for index = 1, count - 1 do
		head[index] = list[index]
	end
	return table.concat(head, ", ") .. " and " .. list[count]
end

function MerchantConfig.StockLine(day)
	local rarities, named = {}, {}
	for _, offer in ipairs(MerchantConfig.Stock(day)) do
		if offer.kind == "seed" then
			table.insert(rarities, tostring(offer.rarity))
		else
			table.insert(named, tostring(offer.name))
		end
	end
	local parts = {}
	if #rarities > 0 then
		table.insert(parts, joined(rarities) .. (#rarities == 1 and " seed" or " seeds"))
	end
	if #named > 0 then
		table.insert(parts, joined(named))
	end
	if #parts == 0 then
		return nil
	end
	return table.concat(parts, ", plus ")
end

------------------------------------------------------------------------
-- Reading the save
------------------------------------------------------------------------

-- Two things are kept: the visit the player last bought from, and which slots
-- they emptied on it. A save that has never seen the cart reads as a full one,
-- and when the visit day moves on the slots fill themselves back up with no
-- reset anywhere.
function MerchantConfig.Read(data)
	local saved = data and data.merchant
	if type(saved) ~= "table" then
		return { day = -1, bought = {} }
	end
	local bought = {}
	if type(saved.bought) == "table" then
		for key, value in pairs(saved.bought) do
			local slot = tonumber(key)
			if slot and value then
				bought[slot] = true
			end
		end
	end
	return { day = tonumber(saved.day) or -1, bought = bought }
end

local function boughtOn(data, day)
	local saved = MerchantConfig.Read(data)
	if saved.day ~= day then
		return {}
	end
	return saved.bought
end

function MerchantConfig.IsSold(data, slot, day)
	return boughtOn(data, day)[slot] == true
end

-- Everything the client needs to draw the cart. Changes nothing.
function MerchantConfig.State(data, now)
	now = now or os.time()
	local visit = MerchantConfig.Visit(now)
	local offers = MerchantConfig.Stock(visit.day)
	local sold = boughtOn(data, visit.day)
	for _, offer in ipairs(offers) do
		offer.sold = sold[offer.slot] == true
	end
	return {
		-- Named so the one card the client draws knows which trader it is
		-- showing, since the rat can be out at the same time
		trader = "cart",
		name = MerchantConfig.Name,
		day = visit.day,
		open = visit.open,
		opensAt = visit.opensAt,
		closesAt = visit.closesAt,
		secondsLeft = visit.open and math.max(0, visit.closesAt - now) or 0,
		secondsUntil = visit.open and 0 or math.max(0, visit.opensAt - now),
		offers = offers,
		petals = data and data.currency and data.currency.petals or 0,
	}
end

-- One line for the prompt and the top of the card
function MerchantConfig.Headline(now)
	local visit = MerchantConfig.Visit(now)
	if not visit.open then
		local away = math.max(0, visit.opensAt - (now or os.time()))
		if away < 3600 then
			return "Back within the hour"
		end
		return "On the road, back in " .. math.floor(away / 3600 + 0.5) .. " hours"
	end
	local hoursLeft = math.max(1, math.floor((visit.closesAt - (now or os.time())) / SECONDS_PER_HOUR))
	if hoursLeft == 1 then
		return "Leaving within the hour"
	end
	return "In town for " .. hoursLeft .. " more hours"
end

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

-- Checks a purchase and changes nothing. Returns the offer, or nil and a
-- reason the player can read. The service charges and hands over, the same
-- split GiftCalendarConfig and DailyGardenConfig use, so there is exactly one
-- place in the game that moves currency.
function MerchantConfig.Offer(data, slot, now)
	now = now or os.time()
	if not data then
		return nil, "Your garden is still loading."
	end
	slot = tonumber(slot)
	if not slot then
		return nil, "That is not on the cart."
	end
	local visit = MerchantConfig.Visit(now)
	if not visit.open then
		-- There is a second round later in the day, so "gone for today" would
		-- be a lie half of the time. Say when he is back instead.
		local away = math.max(0, visit.opensAt - now)
		if away < 3600 then
			return nil, MerchantConfig.Name .. " is back within the hour."
		end
		local hours = math.floor(away / 3600 + 0.5)
		return nil, MerchantConfig.Name .. " is on the road. Back in "
			.. hours .. (hours == 1 and " hour." or " hours.")
	end
	local offers = MerchantConfig.Stock(visit.day)
	local offer = offers[slot]
	if not offer or offer.slot ~= slot then
		return nil, "That is not on the cart."
	end
	if MerchantConfig.IsSold(data, slot, visit.day) then
		return nil, "You have had that one. He will have more tomorrow."
	end
	local held = data.currency and data.currency.petals or 0
	if held < offer.price then
		return nil, "Not enough Petals. That one is " .. offer.price .. " and you have " .. held .. "."
	end
	return offer, nil, visit
end

-- Writes the slot off the cart for this visit. Called only once the player has
-- actually been charged.
function MerchantConfig.MarkBought(data, slot, now)
	local visit = MerchantConfig.Visit(now)
	local saved = MerchantConfig.Read(data)
	local bought = saved.day == visit.day and saved.bought or {}
	bought[slot] = true
	data.merchant = { day = visit.day, bought = bought }
	return true
end

return MerchantConfig
