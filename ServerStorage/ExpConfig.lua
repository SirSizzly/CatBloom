-- ExpConfig.lua (ServerStorage)
-- What garden exp each thing is worth. Changed on December 2 at James's
-- direction: a harvest used to pay a flat 10, which made spamming a two
-- minute Petalune the fastest way to level and gave nothing for a day-long
-- Legendary. Now exp follows rarity, and befriending a cat, catching a
-- butterfly and discovering a species for the first time all count, so a
-- level tracks the collection rather than the number of clicks.
--
-- A level needs level x 100 (unchanged). The cats' overnight and in-session
-- picking pay no exp, so levelling stays a thing the player does.

local ExpConfig = {}

local RARITY = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }

-- Harvest by hand. Common is still 10 so a first harvest is unchanged.
ExpConfig.Harvest = { 10, 20, 40, 80, 160, 320 }
-- Befriending a cat. A visitor takes several pets and a flower to attract.
ExpConfig.Befriend = { 50, 100, 200, 400, 800, 1600 }
-- A clean catch. Rarer butterflies take more swings and a tighter band.
ExpConfig.Catch = { 25, 50, 100, 200, 400, 800 }
-- First discovery of any species, on top of the above
ExpConfig.Discovery = 100

local function byRarity(table_, rarity)
	return table_[RARITY[rarity] or 1] or table_[1]
end

function ExpConfig.ForHarvest(rarity)
	return byRarity(ExpConfig.Harvest, rarity)
end

function ExpConfig.ForBefriend(rarity)
	return byRarity(ExpConfig.Befriend, rarity)
end

function ExpConfig.ForCatch(rarity)
	return byRarity(ExpConfig.Catch, rarity)
end

function ExpConfig.NeededFor(level)
	return math.max(1, level) * 100
end

return ExpConfig
