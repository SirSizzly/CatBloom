-- WelcomeBackService.server.lua (ServerScriptService)
-- Flowers have always grown while the player was away, and nothing ever said
-- so. You rejoined to a garden that looked the same as when you left, except
-- some plots happened to be ready. The time away was invisible.
--
-- This builds a short report of what happened in the garden overnight and
-- hands it to the client, which shows it as a card on the way in:
--   what bloomed while you were gone
--   what the cats on your team brought back
--   whether your daily streak is still alive
--
-- PlayerDataManager does the earning in calculateOfflineProgress and leaves
-- the numbers in data._offlineReport. This reads them, works out the blooms,
-- and clears the report so it only shows once per visit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetWelcomeBack = remote("GetWelcomeBack", "RemoteFunction")

-- Below this there is nothing worth interrupting the player for
local MIN_SECONDS_AWAY = 10 * 60

local pending = {}   -- userId -> report built for the client

------------------------------------------------------------------------
-- What finished growing while they were away
------------------------------------------------------------------------

-- Mirrors FlowerGrowthEngine's growth maths. A plot's finish time is fixed
-- the moment it is planted and watered, so we can ask when it crossed the
-- line rather than only whether it is ready now.
local function finishTime(plot, speedMult)
	local flower = FlowerDatabase.GetById(plot.flowerId)
	if not flower or not plot.plantedAt then
		return nil, nil
	end
	local growthTime = flower.growthTime / (speedMult or 1)
	if plot.lastWatered and plot.lastWatered >= plot.plantedAt then
		growthTime = growthTime * 0.75
	end
	return plot.plantedAt + growthTime, flower
end

local function bloomsWhileAway(data, since, now)
	local speedMult = 1
	if data.rebirth and data.rebirth.multipliers then
		speedMult = data.rebirth.multipliers.growthSpeed or 1
	end

	local counts = {}
	local order = {}
	local total = 0

	for _, plot in pairs(data.garden and data.garden.plots or {}) do
		if plot.flowerId then
			local ready, flower = finishTime(plot, speedMult)
			if ready and flower and ready > since and ready <= now then
				total = total + 1
				if not counts[plot.flowerId] then
					counts[plot.flowerId] = { id = plot.flowerId, name = flower.name,
						rarity = flower.rarity, count = 0 }
					table.insert(order, counts[plot.flowerId])
				end
				counts[plot.flowerId].count = counts[plot.flowerId].count + 1
			end
		end
	end

	-- Rarest first, so the card leads with the one worth seeing
	local rank = { Mythic = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1 }
	table.sort(order, function(a, b)
		local ra, rb = rank[a.rarity] or 0, rank[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.count > b.count
	end)

	return order, total
end

------------------------------------------------------------------------
-- Where the daily streak stands
------------------------------------------------------------------------

local function streakState(data)
	local streak = data.quests and data.quests.streak
	if not streak then
		return nil
	end
	local today = math.floor(os.time() / 86400)
	local last = streak.lastCompletedDay or 0
	local count = streak.count or 0

	if count <= 0 then
		return nil
	end
	if last >= today then
		return { count = count, state = "safe" }
	end
	if last == today - 1 then
		-- Yesterday counted, so today is still theirs to claim
		return { count = count, state = "claimable" }
	end
	return { count = count, state = "broken" }
end

------------------------------------------------------------------------
-- Build and hold
------------------------------------------------------------------------

local function build(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end

	local offline = data._offlineReport
	data._offlineReport = nil   -- Shown once, then gone

	if not offline or (offline.secondsAway or 0) < MIN_SECONDS_AWAY then
		return nil
	end

	local now = os.time()
	local blooms, total = bloomsWhileAway(data, offline.lastOnline or now, now)

	local seeds = {}
	for seedId, count in pairs(offline.seedsGiven or {}) do
		local flower = FlowerDatabase.GetById(FlowerDatabase.GetFlowerIdFromSeed(seedId))
		table.insert(seeds, { id = seedId, name = flower and flower.name or seedId, count = count })
	end
	table.sort(seeds, function(a, b) return a.count > b.count end)

	local report = {
		secondsAway = offline.secondsAway,
		petals = offline.catPetalsEarned or 0,
		catsWorking = offline.catsWorking or 0,
		seeds = seeds,
		blooms = blooms,
		bloomTotal = total,
		streak = streakState(data),
		level = data.garden and data.garden.level or 1,
	}

	-- Nothing happened worth a card. Do not open one just to say so.
	if total == 0 and report.petals == 0 and #seeds == 0 and not report.streak then
		return nil
	end

	return report
end

GetWelcomeBack.OnServerInvoke = function(player)
	local report = pending[player.UserId]
	pending[player.UserId] = nil
	return report
end

local function onPlayerAdded(player)
	-- Give PlayerDataManager time to load the save and run its offline maths
	local waited = 0
	while waited < 20 do
		if _G.PlayerData and _G.PlayerData.GetData(player) then
			break
		end
		task.wait(0.25)
		waited = waited + 0.25
	end
	if not player.Parent then
		return
	end
	pending[player.UserId] = build(player)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	pending[player.UserId] = nil
end)

print("[WelcomeBack] Ready")
