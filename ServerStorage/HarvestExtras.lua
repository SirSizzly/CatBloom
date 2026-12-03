-- HarvestExtras.lua (ServerStorage)
-- Two small things that happen on a harvest, with the numbers in one place
-- and no instances in it, so a run can prove them with a hand-built state:
--
--   streak    harvests within a few seconds of each other chain, and each
--             link pays a little more, capped, so a row of ready flowers
--             becomes a rhythm rather than a chore
--   finds     now and then there is something in the dirt under the flower

local Extras = {}

------------------------------------------------------------------------
-- Streak
------------------------------------------------------------------------

Extras.STREAK_WINDOW = 6       -- Seconds between harvests to keep the chain
Extras.STREAK_STEP = 0.03      -- Each link past the first adds this to the price
Extras.STREAK_CAP = 10         -- Links past the first that count, so +30 percent at most

-- `state` is { count, lastAt } and is kept per player in memory, never saved.
-- `window` is the player's own window, which the Gardener's Rhythm upgrade
-- lengthens; leave it out for the base one. Returns the new state and the
-- multiplier for this harvest.
function Extras.Streak(state, now, window)
	state = state or { count = 0, lastAt = -math.huge }
	window = tonumber(window) or Extras.STREAK_WINDOW
	if now - state.lastAt <= window then
		state.count = state.count + 1
	else
		state.count = 1
	end
	state.lastAt = now
	return state, Extras.Multiplier(state.count)
end

function Extras.Multiplier(count)
	local links = math.clamp((count or 1) - 1, 0, Extras.STREAK_CAP)
	return 1 + links * Extras.STREAK_STEP
end

------------------------------------------------------------------------
-- Finds
------------------------------------------------------------------------

Extras.FIND_CHANCE = 0.06      -- Of any harvest
Extras.FIND_LUCK = 0.5         -- Chance grows by luck times this (luck is 0 to 0.6)

-- What can be under a flower. `weight` is relative. `petals` is a range, a
-- seed is drawn from the given rarities, a toy pays Dewdrops, a page is a
-- page of the gardener's journal for the story to spend later.
Extras.FINDS = {
	{ id = "petals", weight = 40, title = "A few Petals in the soil", petals = { 25, 75 } },
	{ id = "seed", weight = 30, title = "A stray seed", seedRarities = { "Common", "Uncommon" } },
	{ id = "toy", weight = 15, title = "A lost cat toy", dewdrops = 8 },
	{ id = "page", weight = 15, title = "A page from a gardener's journal", page = true },
}

-- Rolls whether there is a find and which. `random` is a function returning
-- 0 to 1, passed in so a test can force a result. Returns the find or nil.
function Extras.RollFind(random, luck)
	random = random or math.random
	local chance = Extras.FIND_CHANCE * (1 + math.clamp(tonumber(luck) or 0, 0, 1) * Extras.FIND_LUCK)
	if random() >= chance then
		return nil
	end
	local total = 0
	for _, find in ipairs(Extras.FINDS) do
		total = total + find.weight
	end
	local roll = random() * total
	local cumulative = 0
	for _, find in ipairs(Extras.FINDS) do
		cumulative = cumulative + find.weight
		if roll <= cumulative then
			return find
		end
	end
	return Extras.FINDS[#Extras.FINDS]
end

-- How many Petals a petal find pays, from the same random source
function Extras.PetalsFor(find, random)
	random = random or math.random
	local low, high = find.petals[1], find.petals[2]
	return low + math.floor(random() * (high - low + 1))
end

function Extras.Check()
	local lines = {}
	for count = 1, 13 do
		lines[#lines + 1] = string.format("streak %2d pays x%.2f", count, Extras.Multiplier(count))
	end
	lines[#lines + 1] = string.format("find chance %.1f%% at luck 0, %.1f%% at luck 0.6",
		Extras.FIND_CHANCE * 100, Extras.FIND_CHANCE * (1 + 0.6 * Extras.FIND_LUCK) * 100)
	return table.concat(lines, "\n")
end

return Extras
