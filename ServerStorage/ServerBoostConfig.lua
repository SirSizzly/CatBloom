-- ServerBoostConfig.lua (ServerStorage)
-- Server boosts: one player buys, everyone in the server gets it, and the
-- buyer is named on the banner so the purchase is itself a flex. Numbers
-- and the small bit of maths live here so a run can prove them.
--
-- Rule from James: nothing here makes a paying player's garden better than
-- a patient one's, only faster for a while, and it is shared with everyone
-- standing in the server at the time.

local Config = {}

Config.DURATION = 15 * 60     -- Seconds a boost runs
Config.MAX_STACK = 60 * 60    -- Buying again extends, never past an hour ahead
Config.GROWTH_TICK = 30       -- Seconds between growth credits while Sunshower runs

-- `effect` names the multiplier other systems read through _G.ServerBoost.
Config.BOOSTS = {
	{ key = "GoldenHour", name = "Golden Hour", effect = "petals", multiplier = 2,
		robux = 79, line = "Double Petals from every harvest, for everyone here, 15 minutes." },
	{ key = "Sunshower", name = "Sunshower", effect = "growth", multiplier = 2,
		robux = 79, line = "Every garden in the server grows twice as fast, 15 minutes." },
	{ key = "CatParade", name = "Cat Parade", effect = "cats", multiplier = 3,
		robux = 59, line = "Cats come calling three times as often, 15 minutes." },
	{ key = "ButterflyBloom", name = "Butterfly Bloom", effect = "butterflies", multiplier = 3,
		robux = 59, line = "Butterflies land three times as often, 15 minutes." },
	{ key = "RainbowRain", name = "Rainbow Rain", effect = "hybridLuck", multiplier = 2,
		robux = 99, line = "Double the odds on every cross pollination, 15 minutes." },
}

function Config.Get(key)
	for _, boost in ipairs(Config.BOOSTS) do
		if boost.key == key then
			return boost
		end
	end
	return nil
end

-- Extends a boost. `state` is key -> { endsAt, by }. A boost already running
-- is lengthened from where it ends, never stacked in strength, and never
-- pushed more than MAX_STACK past now.
function Config.Extend(state, key, now, by, duration)
	duration = duration or Config.DURATION
	local current = state[key]
	local from = (current and current.endsAt > now) and current.endsAt or now
	local endsAt = math.min(from + duration, now + Config.MAX_STACK)
	state[key] = { endsAt = endsAt, by = by, extended = current ~= nil and current.endsAt > now }
	return state[key]
end

-- The multiplier for an effect right now, 1 when nothing is running
function Config.Multiplier(state, effect, now)
	for _, boost in ipairs(Config.BOOSTS) do
		if boost.effect == effect then
			local running = state[boost.key]
			if running and running.endsAt > now then
				return boost.multiplier
			end
		end
	end
	return 1
end

-- Drops boosts that have ended. Returns the keys that just ended.
function Config.Sweep(state, now)
	local ended = {}
	for key, running in pairs(state) do
		if running.endsAt <= now then
			state[key] = nil
			table.insert(ended, key)
		end
	end
	return ended
end

function Config.Check()
	local lines = {}
	for _, boost in ipairs(Config.BOOSTS) do
		lines[#lines + 1] = string.format("%-15s %-12s x%d  R$%d", boost.key, boost.effect, boost.multiplier, boost.robux)
	end
	lines[#lines + 1] = string.format("duration %d s, extends up to %d s ahead", Config.DURATION, Config.MAX_STACK)
	return table.concat(lines, "\n")
end

return Config
