-- ButterflyCatchConfig.lua (ServerStorage)
-- The maths of catching a butterfly, with no instances in it, so a run can
-- prove it against hand-built numbers before any playtest.
--
-- A catch is one or more swings. For each swing the server starts a round:
-- a ring shrinks onto the butterfly over `period` seconds and reaches it at
-- `hitAt`. The player taps when the ring is inside the band around that
-- moment. The client reports only when it tapped, as seconds from the start
-- of the round it was given; the server decides whether that was clean.
--
-- Rarer species have a tighter band (from the database's catchDifficulty,
-- 5.0 for a Common down to 1.5 for a Mythic) and need more clean swings.
-- Cat luck widens the band, which is the first thing the luck stat does
-- that a player can feel.

local Config = {}

Config.PERIOD = 1.6           -- Seconds the ring takes to shrink all the way
Config.HIT_FRACTION = 0.72    -- Where in that time the ring meets the butterfly
Config.BAND_PER_POINT = 0.06  -- Seconds of band either side, per point of catchDifficulty
Config.BAND_MIN = 0.07        -- Never tighter than this, phones have frame time
Config.BAND_MAX = 0.40
Config.LUCK_WIDENS = 1.0      -- Band grows by luck * this (luck is 0 to 0.6)
Config.TOLERANCE = 0.25       -- Seconds between the client's clock and the server's a tap may differ by
Config.MAX_MISSES = 2         -- Second miss and it leaves
Config.APPROACH = 7           -- Studs from which the net can be readied
Config.FLIT_MIN = 4           -- Studs it flits between swings
Config.FLIT_MAX = 6

Config.SWINGS = { Common = 1, Uncommon = 1, Rare = 2, Epic = 2, Legendary = 3, Mythic = 3 }

function Config.Swings(rarity)
	return Config.SWINGS[rarity] or 1
end

-- Half width of the clean window, in seconds
-- `tool` is the Butterfly Net upgrade's multiplier, 1 when the player has
-- not bought any. It widens the ceiling with it rather than being applied
-- afterwards, because multiplying a clamped band would quietly take a top
-- tier Common past BAND_MAX and leave the cap meaning nothing.
function Config.Band(catchDifficulty, luck, tool)
	tool = math.clamp(tonumber(tool) or 1, 1, 2)
	local base = (tonumber(catchDifficulty) or 3) * Config.BAND_PER_POINT
	local widened = base * (1 + math.clamp(tonumber(luck) or 0, 0, 1) * Config.LUCK_WIDENS) * tool
	return math.clamp(widened, Config.BAND_MIN, Config.BAND_MAX * tool)
end

function Config.HitAt(period)
	return (period or Config.PERIOD) * Config.HIT_FRACTION
end

-- Judges one tap. `serverElapsed` is how long the server has had the round
-- open; `tapAt` is the client's claim of when it tapped, from its own start.
-- Returns "clean", "miss", or a refusal:
--   "future"  the tap claims a time the round has not reached yet
--   "stale"   the tap is older than the latency tolerance allows, which is
--             what a fabricated timestamp sent late looks like
--   "expired" the round's period has run out
function Config.Judge(serverElapsed, tapAt, period, band, tolerance)
	period = period or Config.PERIOD
	tolerance = tolerance or Config.TOLERANCE
	if type(tapAt) ~= "number" or tapAt ~= tapAt or tapAt < 0 then
		return "future"
	end
	if tapAt > serverElapsed + 0.02 then
		return "future"
	end
	if serverElapsed - tapAt > tolerance then
		return "stale"
	end
	if tapAt > period then
		return "expired"
	end
	local hitAt = Config.HitAt(period)
	-- A hair of slack, because a tap landing exactly on the edge of the band
	-- came out a miss by a few billionths of a second in the float maths
	if math.abs(tapAt - hitAt) <= band + 1e-6 then
		return "clean"
	end
	return "miss"
end

-- A readable table of the whole thing, for a run to print and check by eye
function Config.Check()
	local lines = {}
	for _, rarity in ipairs({ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }) do
		local difficulty = ({ Common = 5, Uncommon = 4, Rare = 3, Epic = 2.5, Legendary = 2, Mythic = 1.5 })[rarity]
		table.insert(lines, string.format("%-9s swings=%d band=%.3fs (luck 0) %.3fs (luck 0.6)",
			rarity, Config.Swings(rarity), Config.Band(difficulty, 0), Config.Band(difficulty, 0.6)))
	end
	table.insert(lines, string.format("period=%.2fs hitAt=%.2fs tolerance=%.2fs", Config.PERIOD, Config.HitAt(), Config.TOLERANCE))
	return table.concat(lines, "\n")
end

return Config
