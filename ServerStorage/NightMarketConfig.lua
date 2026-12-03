-- NightMarketConfig.lua (ServerStorage)
-- The night market: a rat with a crate, and what is on it tonight.
--
-- Juniper works daylight hours and stops at Rare, because hybridization is the
-- deepest system in the game and a cart that sold Epics cheaply would quietly
-- delete it. That reasoning still stands, so the way an Epic reaches a cart at
-- all is this: it is sold by somebody who is only out after dark, one per
-- player per day, at a price that is never worth paying for the Petals.
--
-- The scarcity is the stock, not the hours. He is out every night, which is
-- ten minutes in every twenty, so nobody has to sit and wait for him. What is
-- scarce is that there is one Rare seed and one Epic seed with your name on
-- them each day, and when they are gone they are gone until tomorrow.
--
-- Everything is worked out from the day number alone, the same as the cart and
-- the flower of the day, so every server agrees without storing anything.
--
-- The maths lives here rather than in the service so a run can require it and
-- feed it a hand-built save without starting a server.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))
local MerchantConfig = require(ServerStorage:WaitForChild("MerchantConfig"))

local NightMarketConfig = {}

------------------------------------------------------------------------
-- The numbers, all in one place
------------------------------------------------------------------------

NightMarketConfig.Name = "Scrounge the Night Rat"
NightMarketConfig.Slots = 2
NightMarketConfig.StockPerSlot = 1

-- Which part of the day/night cycle he is out for. WeatherSystem reports
-- Dawn, Day, Dusk or Night, and the cycle is twenty minutes with night as the
-- back half of it.
NightMarketConfig.OpenDuring = { Night = true }

-- What he charges.
--
-- Rare is the same six times the seed price Juniper charges, on purpose. If
-- the rat were cheaper he would undercut the cart and there would be no reason
-- to visit it, and the rat's draw is meant to be the Epic rather than a
-- discount. Measured against the live prices on December 3 2026:
--
--   Rare seed, 6x:   1,290 to 4,740 Petals   (the same as the cart)
--   Epic seed, 8x:  16,400 to 39,600 Petals
--
-- For scale, an Epic flower sells for 5,400 to 13,000, so the seed costs about
-- three times what the grown flower is worth. Buying one can never pay for
-- itself. What it buys is the species, which is the point: it is a shortcut
-- past a hybridization chain, priced so that hybridizing is still the sane
-- way to get there.
--
-- The 8 is the number to argue about. Lower it and Epics stop being something
-- you hybridize for.
NightMarketConfig.SeedMarkup = { Rare = 6, Epic = 8 }
NightMarketConfig.SeedRarities = { "Rare", "Epic" }

-- Where he sets up. Measured in Studio on December 3: the south pavement near
-- the spawn end of the street, under a tree and beside a lamp post, with ten
-- studs of clear ground. Everybody walks past it on the way out of the plaza,
-- so he is met rather than hunted for.
NightMarketConfig.Pitch = Vector3.new(-134, 0.25, -9.6)
NightMarketConfig.Facing = 0              -- Degrees of yaw. 0 looks north, across the street.

------------------------------------------------------------------------
-- When he is out
------------------------------------------------------------------------

function NightMarketConfig.DayNumber(now)
	return MerchantConfig.DayNumber(now)
end

-- The caller passes what WeatherSystem says it is, rather than this module
-- reaching for a global, so a run can ask what happens at every hour of the
-- cycle without a server.
function NightMarketConfig.IsOpen(timeOfDay)
	return NightMarketConfig.OpenDuring[tostring(timeOfDay)] == true
end

------------------------------------------------------------------------
-- What is on the crate
------------------------------------------------------------------------

-- The same hybrid-only pool the cart draws from, so nothing here can be bought
-- in the shop and nothing here is a flower the ground would refuse to plant.
NightMarketConfig.SeedPool = MerchantConfig.SeedPool

function NightMarketConfig.SeedPrice(flower)
	local markup = NightMarketConfig.SeedMarkup[flower.rarity] or 6
	local base = flower.seedPrice or math.floor((flower.sellPrice or 100) * 0.35)
	return math.floor(base * markup)
end

-- Two offers for a given day, each dealt from its own salt. The salts are 11
-- and 12 so they do not land on the cart's 3, 4 and 5 and make the rat sell
-- the same Rare seed Juniper has out that morning.
function NightMarketConfig.Stock(day)
	day = day or NightMarketConfig.DayNumber()
	local at = day * 86400
	local offers = {}

	-- Both stalls deal their Rare from the same six hybrids, so one day in six
	-- the rat would be selling the seed Juniper had out that morning, which
	-- makes the walk to the far end of the street for nothing. If the deal
	-- lands on the cart's seed, step along the pool to the next one that is
	-- free. Still decided by the day number alone, so every server agrees.
	local onTheCart = {}
	for _, offer in ipairs(MerchantConfig.Stock(day)) do
		if offer.speciesId then
			onTheCart[offer.speciesId] = true
		end
	end

	for index, rarity in ipairs(NightMarketConfig.SeedRarities) do
		local pool = NightMarketConfig.SeedPool(rarity)
		local flower = DailyGardenConfig.Deal(pool, 10 + index, at)
		if flower and onTheCart[flower.id] and #pool > 1 then
			local from = table.find(pool, flower) or 1
			for step = 1, #pool - 1 do
				local alt = pool[((from - 1 + step) % #pool) + 1]
				if not onTheCart[alt.id] then
					flower = alt
					break
				end
			end
		end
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
				price = NightMarketConfig.SeedPrice(flower),
				currency = "petals",
				note = flower.rarity == "Epic" and "He will not say where he got it"
					or "Not sold anywhere else",
				description = flower.description,
			})
		end
	end
	return offers
end

-- Rarities and never names, the same as the cart. A name hands over a hybrid
-- the player has not discovered yet.
function NightMarketConfig.StockLine(day)
	local rarities = {}
	for _, offer in ipairs(NightMarketConfig.Stock(day)) do
		table.insert(rarities, tostring(offer.rarity))
	end
	if #rarities == 0 then
		return "Nothing tonight."
	end
	-- "a Epic seed" is the sort of thing a player notices and nobody fixes
	local function article(word)
		local first = string.lower(string.sub(tostring(word), 1, 1))
		return (string.find("aeiou", first, 1, true) and "an " or "a ") .. word
	end
	local parts = {}
	for index, rarity in ipairs(rarities) do
		parts[index] = article(rarity) .. " seed"
	end
	if #parts == 1 then
		return string.upper(string.sub(parts[1], 1, 1)) .. string.sub(parts[1], 2) .. " tonight."
	end
	local line = table.concat(parts, " and ", 1, #parts)
	return string.upper(string.sub(line, 1, 1)) .. string.sub(line, 2) .. " tonight."
end

------------------------------------------------------------------------
-- Reading the save
------------------------------------------------------------------------

-- The day he was last bought from and which slots were emptied on it. A save
-- that has never met him reads as a full crate, and when the day moves on the
-- slots fill back up with no reset anywhere.
function NightMarketConfig.Read(data)
	local saved = data and data.nightMarket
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
	local saved = NightMarketConfig.Read(data)
	if saved.day ~= day then
		return {}
	end
	return saved.bought
end

function NightMarketConfig.IsSold(data, slot, day)
	return boughtOn(data, day)[slot] == true
end

function NightMarketConfig.State(data, timeOfDay, now)
	now = now or os.time()
	local day = NightMarketConfig.DayNumber(now)
	local offers = NightMarketConfig.Stock(day)
	local sold = boughtOn(data, day)
	local left = 0
	for _, offer in ipairs(offers) do
		offer.sold = sold[offer.slot] == true
		if not offer.sold then
			left = left + 1
		end
	end
	local open = NightMarketConfig.IsOpen(timeOfDay)
	local line
	if not open then
		line = "Only out after dark."
	elseif left == 0 then
		line = "Crate is empty. He will have two more tomorrow."
	else
		line = "Gone at first light. One of each, then that is tonight's lot."
	end
	return {
		trader = "night",
		name = NightMarketConfig.Name,
		day = day,
		open = open,
		line = line,
		offers = offers,
		petals = data and data.currency and data.currency.petals or 0,
	}
end

function NightMarketConfig.Headline(timeOfDay)
	if not NightMarketConfig.IsOpen(timeOfDay) then
		return "Only out after dark"
	end
	return "Open until first light"
end

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

-- Checks a purchase and changes nothing. The service charges and hands over,
-- the same split the cart uses, so there is one place in the game that moves
-- currency.
function NightMarketConfig.Offer(data, slot, timeOfDay, now)
	now = now or os.time()
	if not data then
		return nil, "Your garden is still loading."
	end
	slot = tonumber(slot)
	if not slot then
		return nil, "That is not on the crate."
	end
	if not NightMarketConfig.IsOpen(timeOfDay) then
		return nil, NightMarketConfig.Name .. " only comes out after dark."
	end
	local day = NightMarketConfig.DayNumber(now)
	local offer = NightMarketConfig.Stock(day)[slot]
	if not offer or offer.slot ~= slot then
		return nil, "That is not on the crate."
	end
	if NightMarketConfig.IsSold(data, slot, day) then
		return nil, "You have had that one. He will have another tomorrow."
	end
	local held = data.currency and data.currency.petals or 0
	if held < offer.price then
		return nil, "Not enough Petals. That one is " .. offer.price .. " and you have " .. held .. "."
	end
	return offer, nil, day
end

function NightMarketConfig.MarkBought(data, slot, now)
	local day = NightMarketConfig.DayNumber(now)
	local saved = NightMarketConfig.Read(data)
	local bought = saved.day == day and saved.bought or {}
	bought[slot] = true
	data.nightMarket = { day = day, bought = bought }
	return true
end

return NightMarketConfig
