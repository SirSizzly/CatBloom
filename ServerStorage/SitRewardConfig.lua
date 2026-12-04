-- SitRewardConfig.lua (ServerStorage)
-- The numbers behind sitting down, kept pure so a run can require this and
-- check them without standing a character on a bench.
--
-- Sitting already worked and did nothing. James's standing direction is
-- somewhere to sit, something to watch, something small to find, so sitting
-- now pays three quiet ways, none of which asks the player to do anything
-- except stay put:
--
--   in your own garden, the watering can fills itself
--   anywhere a garden cat can reach, a cat comes over
--   by the water, the rarer butterflies start showing up
--
-- Nothing here is a currency and nothing here stacks with a purchase. A
-- player who never sits down loses nothing they can count.

local SitRewardConfig = {}

-- One pour per this many seconds seated in your own garden. A six pour can
-- fills from empty in 72 seconds, which is about as long as somebody sits
-- before they get up again, and the well is still the fast way to do it.
SitRewardConfig.PourSeconds = 12

-- How close a seat has to be to a pond before the butterflies notice. The
-- countryside ponds are roughly 18 studs across, so this is a bank and a
-- little beyond it rather than the whole field.
SitRewardConfig.WaterRange = 26

-- How much of a stretch of sitting a cat will cross the garden for. Below
-- this it is a player passing through and the cat carries on as it was.
SitRewardConfig.CatNoticeSeconds = 6

-- How often the cat's next spot is chosen near a seated owner rather than
-- anywhere on the lot. Not 1, because a cat that beelines every time reads
-- as a magnet rather than a cat.
SitRewardConfig.CatComeOverChance = 0.68

-- How close it settles. Near enough to pet without standing up.
SitRewardConfig.CatSitRadius = 5.5

-- How many whole pours a stretch of seated seconds has earned. Takes the
-- seconds already banked so a player who gets up at 11 seconds and sits
-- back down does not lose them.
function SitRewardConfig.Pours(bankedSeconds)
	if type(bankedSeconds) ~= "number" or bankedSeconds <= 0 then
		return 0, 0
	end
	local pours = math.floor(bankedSeconds / SitRewardConfig.PourSeconds)
	return pours, bankedSeconds - pours * SitRewardConfig.PourSeconds
end

-- The tilt toward the rare tail when somebody is sitting by the water.
--
-- A flat multiplier on the rare weights was the first idea and it is the
-- wrong shape: it either barely moves a Mythic or it floods the garden with
-- them, depending on the number, and the answer changes every time a weight
-- in RarityConfig changes. Raising every weight to a power below one flattens
-- the whole distribution instead, which lifts the tail by a bounded amount
-- whatever the weights happen to be.
--
-- At the live weights (40, 25, 18, 10, 5, 2) this takes Common from 40 to
-- about 30 percent and Mythic from 2 to about 5.6. Noticeable, and a long way
-- short of making the pond the only place worth standing.
SitRewardConfig.WaterTilt = 0.55

function SitRewardConfig.TiltWeight(weight, byWater)
	local w = tonumber(weight) or 10
	if w <= 0 then
		return 0
	end
	if not byWater then
		return w
	end
	return w ^ SitRewardConfig.WaterTilt
end

-- The share each rarity would get from a list of weights, with and without
-- the tilt. Here so the tilt can be checked rather than argued about.
function SitRewardConfig.Shares(weights, byWater)
	local total = 0
	local tilted = {}
	for key, weight in pairs(weights) do
		local w = SitRewardConfig.TiltWeight(weight, byWater)
		tilted[key] = w
		total = total + w
	end
	local shares = {}
	for key, w in pairs(tilted) do
		shares[key] = total > 0 and w / total or 0
	end
	return shares
end

return SitRewardConfig
