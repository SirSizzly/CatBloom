-- ToolUpgradeConfig.lua (ServerStorage)
-- The three tools a player can upgrade, and what each tier costs.
--
-- James chose Dewdrops for these on December 3. That is a deliberate step past
-- the Exchange: a tool upgrade is a small permanent advantage rather than a
-- hat, so it has to sit inside his standing rule that nothing bought beats a
-- patient player. Three things keep it there.
--
-- They are small. A full watering can is more time between trips to the well,
-- not more flowers. A wider net band is a kinder tap, not a free catch, and
-- cat luck already widens it by more than every tier here put together. A
-- longer streak window gives you more seconds to reach the next plot, and the
-- cap on what a streak pays does not move at all.
--
-- They are earnable. Dewdrops come free at 20 every fifth level, 100 to 400 a
-- museum wing milestone and 20 a full gift calendar row, so every tier here is
-- reachable without paying. The whole set is 1,235, which is about the same as
-- the whole wardrobe.
--
-- They are capped. Four tiers each and then nothing, so there is no ladder
-- that rewards spending without end.
--
-- As with every other config in ServerStorage this is pure, so a run can
-- require it and feed it a hand-built save without starting a server.

local ToolUpgradeConfig = {}

ToolUpgradeConfig.MaxTier = 4

-- `values` is what the tool is worth at tier 0, 1, 2, 3, 4, so index tier + 1.
-- `costs` is the Dewdrops to move from the tier before it to this one.
ToolUpgradeConfig.Tracks = {
	{
		id = "can",
		name = "Watering Can",
		blurb = "Holds more before you walk back to the well.",
		unit = "pours",
		values = { 6, 8, 10, 12, 15 },
		costs = { 30, 60, 110, 200 },
	},
	{
		id = "net",
		name = "Butterfly Net",
		blurb = "A wider gold band, so the tap is kinder.",
		unit = "band",
		-- A multiplier on the catch band. Cat luck already widens it by up to
		-- the same again, so this never turns a Mythic into a sure thing.
		values = { 1, 1.1, 1.2, 1.3, 1.45 },
		-- "1 to 1.1 band" means nothing to anybody. The code uses the
		-- multiplier, the card shows this.
		labels = { "normal", "10% wider", "20% wider", "30% wider", "45% wider" },
		costs = { 35, 70, 130, 240 },
	},
	{
		id = "streak",
		name = "Gardener's Rhythm",
		blurb = "Longer between harvests before the chain breaks.",
		unit = "seconds",
		values = { 6, 7, 8, 9, 10 },
		costs = { 25, 55, 100, 180 },
	},
}

local byId = {}
for _, track in ipairs(ToolUpgradeConfig.Tracks) do
	byId[track.id] = track
end

function ToolUpgradeConfig.Track(id)
	return byId[tostring(id)]
end

------------------------------------------------------------------------
-- Reading the save
------------------------------------------------------------------------

-- `data.toolUpgrades` is { can = 2, net = 0, streak = 1 }. A save that has
-- never bought one reads as every track at tier 0, so there is no migration.
function ToolUpgradeConfig.Tier(data, trackId)
	local saved = data and data.toolUpgrades
	if type(saved) ~= "table" then
		return 0
	end
	local tier = tonumber(saved[tostring(trackId)]) or 0
	return math.clamp(math.floor(tier), 0, ToolUpgradeConfig.MaxTier)
end

-- What the tool is actually worth for this player right now. Everything that
-- uses a tool reads it through here rather than from its own constant.
function ToolUpgradeConfig.Value(data, trackId)
	local track = byId[tostring(trackId)]
	if not track then
		return nil
	end
	return track.values[ToolUpgradeConfig.Tier(data, trackId) + 1] or track.values[1]
end

-- What the next tier costs, or nil when the track is finished.
function ToolUpgradeConfig.NextCost(data, trackId)
	local track = byId[tostring(trackId)]
	if not track then
		return nil
	end
	local tier = ToolUpgradeConfig.Tier(data, trackId)
	if tier >= ToolUpgradeConfig.MaxTier then
		return nil
	end
	return track.costs[tier + 1]
end

-- Everything the card draws. Changes nothing.
function ToolUpgradeConfig.State(data)
	local tracks = {}
	for _, track in ipairs(ToolUpgradeConfig.Tracks) do
		local tier = ToolUpgradeConfig.Tier(data, track.id)
		local labels = track.labels
		table.insert(tracks, {
			id = track.id,
			name = track.name,
			blurb = track.blurb,
			-- A track with its own labels says it in words and wants no unit
			unit = labels and "" or track.unit,
			tier = tier,
			maxTier = ToolUpgradeConfig.MaxTier,
			now = labels and labels[tier + 1] or track.values[tier + 1],
			next = labels and labels[tier + 2] or track.values[tier + 2],
			cost = ToolUpgradeConfig.NextCost(data, track.id),
		})
	end
	return {
		tracks = tracks,
		dewdrops = data and data.currency and data.currency.dewdrops or 0,
	}
end

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

-- Checks and changes nothing. The service charges and writes, the same split
-- every other config here uses, so one place in the game moves currency.
function ToolUpgradeConfig.CanBuy(data, trackId)
	if not data then
		return nil, "Your garden is still loading."
	end
	local track = byId[tostring(trackId)]
	if not track then
		return nil, "There is no such tool."
	end
	local tier = ToolUpgradeConfig.Tier(data, trackId)
	if tier >= ToolUpgradeConfig.MaxTier then
		return nil, "Your " .. track.name .. " is as good as it gets."
	end
	local cost = track.costs[tier + 1]
	local held = data.currency and data.currency.dewdrops or 0
	if held < cost then
		return nil, "That one is " .. cost .. " Dewdrops and you have " .. held .. "."
	end
	return { track = track, tier = tier, cost = cost, nextValue = track.values[tier + 2] }, nil
end

-- Writes the new tier. Called only once the player has actually been charged.
function ToolUpgradeConfig.MarkBought(data, trackId)
	local track = byId[tostring(trackId)]
	if not track then
		return false
	end
	data.toolUpgrades = type(data.toolUpgrades) == "table" and data.toolUpgrades or {}
	local tier = ToolUpgradeConfig.Tier(data, trackId)
	data.toolUpgrades[track.id] = math.min(tier + 1, ToolUpgradeConfig.MaxTier)
	return true
end

------------------------------------------------------------------------
-- Self check
------------------------------------------------------------------------

-- Run with ToolUpgradeConfig.Check(). Catches a tier list that does not line
-- up with its costs, which is the one mistake that would sell a tier that
-- does nothing.
function ToolUpgradeConfig.Check()
	local problems = {}
	for _, track in ipairs(ToolUpgradeConfig.Tracks) do
		if #track.values ~= ToolUpgradeConfig.MaxTier + 1 then
			table.insert(problems, track.id .. " has " .. #track.values
				.. " values, wants " .. (ToolUpgradeConfig.MaxTier + 1))
		end
		if track.labels and #track.labels ~= ToolUpgradeConfig.MaxTier + 1 then
			table.insert(problems, track.id .. " has " .. #track.labels
				.. " labels, wants " .. (ToolUpgradeConfig.MaxTier + 1))
		end
		if #track.costs ~= ToolUpgradeConfig.MaxTier then
			table.insert(problems, track.id .. " has " .. #track.costs
				.. " costs, wants " .. ToolUpgradeConfig.MaxTier)
		end
		for index = 2, #track.values do
			if track.values[index] <= track.values[index - 1] then
				table.insert(problems, track.id .. " tier " .. (index - 1) .. " is not an upgrade")
			end
		end
		for index = 2, #track.costs do
			if track.costs[index] <= track.costs[index - 1] then
				table.insert(problems, track.id .. " tier " .. index .. " is not dearer than the one before")
			end
		end
	end
	return #problems == 0, problems
end

return ToolUpgradeConfig
