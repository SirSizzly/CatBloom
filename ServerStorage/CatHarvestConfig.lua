-- CatHarvestConfig.lua (ServerStorage)
-- The cats on your team pick the garden while you are away.
--
-- This replaces the old offline formula, which paid a flat few Petals per cat
-- per hour and came to 63 Petals for a whole day with the best possible team.
-- Measured against a Moonpetal selling for 620, that was not progression, it
-- was a rounding error, and it is why nobody ever noticed the garden kept
-- growing offline.
--
-- The new rule is the obvious one: a flower that finished growing while you
-- were out gets picked, by a cat, and it goes in your bag. Nothing is invented
-- and nothing is sold. What a night away produces is exactly the garden you
-- planted before you left, which means it scales by itself as a player
-- progresses and will never need rebalancing.
--
-- The cats do not sell. James was explicit about this: the automation runs the
-- task, it does not trade on your behalf. Picked flowers sit in the bag and
-- what they are worth is still the player's decision when they get back, which
-- is also the only thing a returning player still has to do.
--
-- Two things make the team matter.
--
-- Rarer cats work faster. A Common takes three hours to pick one flower and a
-- Mythic takes twenty minutes, so a good team clears a big garden overnight
-- and a poor one gets through a handful. That is the reason to care which five
-- cats are on the team beyond their passive percentages.
--
-- Rarer cats are also luckier while working. Their bonus bloom and saved seed
-- chances are multiplied, so a Mythic on the night shift is better than twice
-- as likely to turn up a second flower as it is standing in the garden.
--
-- Plots are left empty, and the fairy fills them again out of the bag. A pick
-- does not return its seed (nor does a harvest by hand; James withdrew that
-- on December 2 because it made a garden that ran for ever unattended), so
-- the fairy sows only what the player has bought or found, and a bag runs
-- down over nights away unless a seed cat is on the team. The cap is the
-- number of squares planted, which is why there is no time limit: time stops
-- mattering once everything ready has been picked.

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))

local CatHarvestConfig = {}

local RARITY_RANK = {
	Mythic = 6, Legendary = 5, Epic = 4, Rare = 3, Uncommon = 2, Common = 1,
}

-- How long one cat takes to pick one flower, in minutes.
-- Sized so a team of five Commons clears a starter garden of eight plots in a
-- night, and a full garden of forty needs better cats than that.
CatHarvestConfig.MinutesPerFlower = {
	Common = 180,
	Uncommon = 120,
	Rare = 80,
	Epic = 50,
	Legendary = 30,
	Mythic = 20,
}

-- How much a cat's bonus bloom and saved seed chances are multiplied while it
-- is working the night shift.
CatHarvestConfig.LuckWhileWorking = {
	Common = 1,
	Uncommon = 1.1,
	Rare = 1.25,
	Epic = 1.5,
	Legendary = 1.8,
	Mythic = 2.2,
}

-- The same ceilings the live bonuses use, from CatSpawner's BONUS_CAPS. The
-- cap is applied after the working multiplier, so a night shift can reach the
-- ceiling that standing in the garden cannot, but never go past it. Without
-- this a Mythic team would pick a second bloom two times in three.
CatHarvestConfig.ChanceCap = 0.35

-- A cat with no rarity on it is treated as the slowest and least lucky
local DEFAULT_MINUTES = 180
local DEFAULT_LUCK = 1

-- Nobody wakes up to one flower picked. Below this the cats are counted as
-- having been asleep too, and the garden is left alone.
CatHarvestConfig.MinSecondsAway = 10 * 60

------------------------------------------------------------------------
-- Reading the team
------------------------------------------------------------------------

local function rarityOf(cat)
	if cat.rarity then
		return cat.rarity
	end
	local species = cat.species or cat.id
	local entry = species and CatDatabase.GetById(species)
	return entry and entry.rarity or nil
end

-- The five cats actually on the team, with their work rate and luck worked out.
-- Cats resting at home do not work, which is the same rule the live bonuses
-- and the old offline formula both followed.
function CatHarvestConfig.Workers(data)
	local onTeam = {}
	if type(data.catTeam) == "table" then
		for _, species in ipairs(data.catTeam) do
			onTeam[species] = true
		end
	end

	local workers = {}
	local counted = {}
	for _, cat in ipairs(data.inventory and data.inventory.cats or {}) do
		local species = cat.species or cat.id
		if species and onTeam[species] and not counted[species] then
			counted[species] = true
			local rarity = rarityOf(cat)
			table.insert(workers, {
				species = species,
				name = cat.name or species,
				rarity = rarity,
				minutesPerFlower = CatHarvestConfig.MinutesPerFlower[rarity] or DEFAULT_MINUTES,
				luck = CatHarvestConfig.LuckWhileWorking[rarity] or DEFAULT_LUCK,
				passiveBonus = cat.passiveBonus,
			})
		end
	end
	return workers
end

-- How many flowers the team can get through in the time away, and the luck
-- that applies to them. Luck is averaged over the cats doing the work rather
-- than taken from the best one, so a team is worth building rather than
-- carrying one good cat.
function CatHarvestConfig.Capacity(workers, secondsAway)
	local minutes = secondsAway / 60
	local total = 0
	local luckSum, harvestSum, seedSum = 0, 0, 0

	for _, worker in ipairs(workers) do
		local picked = minutes / worker.minutesPerFlower
		total = total + picked
		luckSum = luckSum + worker.luck * picked
		-- allStats counts towards everything, which is how _G.GetCatBonuses
		-- treats it. Without this the Legendary and Mythic cats, which is
		-- where allStats lives, would work faster and bring no extra luck.
		local bonus = worker.passiveBonus
		if bonus then
			local value = bonus.value or 0
			if bonus.type == "harvestBonus" or bonus.type == "allStats" then
				harvestSum = harvestSum + value
			end
			if bonus.type == "seedBonus" or bonus.type == "allStats" then
				seedSum = seedSum + value
			end
		end
	end

	local luck = total > 0 and (luckSum / total) or 1
	local cap = CatHarvestConfig.ChanceCap
	return {
		flowers = math.floor(total),
		luck = luck,
		harvestChance = math.min(harvestSum * luck, cap),
		seedChance = math.min(seedSum * luck, cap),
	}
end

------------------------------------------------------------------------
-- What was ready to pick
------------------------------------------------------------------------

-- Mirrors FlowerGrowthEngine's growth maths, the same way WelcomeBackReport
-- does. A plot's finish time is fixed when it is planted and watered.
function CatHarvestConfig.FinishTime(plot, speedMult)
	local flower = FlowerDatabase.GetById(plot.flowerId)
	if not flower or not plot.plantedAt or not flower.growthTime then
		return nil, nil
	end
	local growthTime = flower.growthTime / (speedMult or 1)
	if plot.lastWatered and plot.lastWatered >= plot.plantedAt then
		growthTime = growthTime * 0.75
	end
	return plot.plantedAt + growthTime, flower
end

------------------------------------------------------------------------
-- The night's work
------------------------------------------------------------------------

-- Picks what the team could reach and pays for it. Changes `data` in place:
-- flowers go into the inventory, Petals are added, plots are emptied. Returns
-- what happened, or nil if there was nothing to do.
--
-- `random` is injectable so the bonus rolls can be checked against a fixed
-- sequence rather than hoped at.
-- `options` is for the cats working while the player is in the garden
-- (CatHelpers): minSeconds overrides MinSecondsAway, readyBefore only picks
-- flowers that finished before that time so the player gets first go at a
-- fresh one, and speed multiplies the team's work rate (the Bountiful
-- Harvest pass).
function CatHarvestConfig.Harvest(data, lastOnline, now, random, options)
	now = now or os.time()
	random = random or math.random
	options = options or {}
	local secondsAway = math.max(0, now - (lastOnline or now))
	if secondsAway < (options.minSeconds or CatHarvestConfig.MinSecondsAway) then
		return nil
	end
	local readyBefore = options.readyBefore or now

	local workers = CatHarvestConfig.Workers(data)
	if #workers == 0 then
		return nil
	end

	local speedMult = 1
	if data.rebirth and data.rebirth.multipliers then
		speedMult = data.rebirth.multipliers.growthSpeed or 1
	end

	-- Everything that finished growing, oldest first, so a flower that has been
	-- standing ready all night is picked before one that came good at dawn.
	local ready = {}
	for slotKey, plot in pairs(data.garden and data.garden.plots or {}) do
		if plot.flowerId then
			local finish, flower = CatHarvestConfig.FinishTime(plot, speedMult)
			if finish and flower and finish <= readyBefore then
				table.insert(ready, { key = slotKey, finish = finish, flower = flower })
			end
		end
	end
	if #ready == 0 then
		return nil
	end
	table.sort(ready, function(a, b)
		if a.finish ~= b.finish then
			return a.finish < b.finish
		end
		return tostring(a.key) < tostring(b.key)
	end)

	local capacity = CatHarvestConfig.Capacity(workers, secondsAway * (options.speed or 1))
	local toPick = math.min(capacity.flowers, #ready)
	if toPick <= 0 then
		return nil
	end

	data.inventory = data.inventory or {}
	data.inventory.flowers = data.inventory.flowers or {}
	data.inventory.seeds = data.inventory.seeds or {}

	local counts, order = {}, {}
	local bonusBlooms, savedSeeds, returnedSeeds = 0, 0, 0
	local emptied = {}

	for index = 1, toPick do
		local pick = ready[index]
		local flower = pick.flower

		table.insert(data.inventory.flowers, {
			id = flower.id, name = flower.name, rarity = flower.rarity,
			harvestedAt = now, pickedByCat = true,
		})

		-- A second bloom, and the seed dug back up, both more likely from a
		-- rarer cat. Same two rolls the live harvest makes.
		if capacity.harvestChance > 0 and random() < capacity.harvestChance then
			table.insert(data.inventory.flowers, {
				id = flower.id, name = flower.name, rarity = flower.rarity,
				harvestedAt = now, pickedByCat = true,
			})
			bonusBlooms = bonusBlooms + 1
		end
		-- A cat with a seed bonus turns up a spare. Seasonal variants retire
		-- with their event and never seed themselves. (returnedSeeds stays
		-- in the report at zero so an older card still reads it.)
		if capacity.seedChance > 0 and not flower.isVariant and random() < capacity.seedChance then
			table.insert(data.inventory.seeds, FlowerDatabase.GetSeedId(flower.id))
			savedSeeds = savedSeeds + 1
		end

		if not counts[flower.id] then
			counts[flower.id] = { id = flower.id, name = flower.name,
				rarity = flower.rarity, count = 0 }
			table.insert(order, counts[flower.id])
		end
		counts[flower.id].count = counts[flower.id].count + 1

		-- The plot is left bare. The cats pick and do not replant. If the
		-- player has chosen a fairy it comes along behind them and sows the
		-- same species again, but only out of seeds already in the bag, so
		-- the bag is the cap and running dry is the reason to come back.
		data.garden.plots[pick.key] = nil
		table.insert(emptied, { key = pick.key, flowerId = flower.id, name = flower.name })
	end

	table.sort(order, function(a, b)
		local ra, rb = RARITY_RANK[a.rarity] or 0, RARITY_RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.id < b.id
	end)

	return {
		emptied = emptied,
		secondsAway = secondsAway,
		workers = #workers,
		capacity = capacity.flowers,
		picked = toPick,
		leftStanding = #ready - toPick,
		bonusBlooms = bonusBlooms,
		savedSeeds = savedSeeds,
		returnedSeeds = returnedSeeds,
		species = order,
		bestCat = (function()
			local best, rank = nil, -1
			for _, w in ipairs(workers) do
				local r = RARITY_RANK[w.rarity] or 0
				if r > rank then
					best, rank = w, r
				end
			end
			return best and { name = best.name, rarity = best.rarity } or nil
		end)(),
	}
end

------------------------------------------------------------------------
-- The fairy sows again behind them
------------------------------------------------------------------------

-- A fairy only replants out of seeds the player already has. That is the whole
-- of the balance: the bag is the cap, so a garden can run itself exactly as
-- long as its owner has stocked it for, and running dry is what brings them
-- back. It also gives seeds a use they never had, since nothing in the game
-- spent them except planting by hand.
--
-- What goes in each plot is the player's choice, kept in `data.garden.replant`
-- keyed by the same slot key the plots use:
--   nil or "same"  sow whatever was just lifted, which is the default
--   "none"         leave that square bare
--   "<id>Seed"     always sow this species there, whatever was lifted
-- The standing order is kept on the garden rather than on the plot, because
-- the plot itself is deleted the moment the cats pick it.
--
-- A flower with `plantConditions` is left alone. Those are the Mythic chains
-- that want an isolated plot or a seasonal event, and a fairy cannot judge
-- either, so it does not try.

-- What the player has asked for in one square. Exposed so the UI and the
-- server can agree without either of them restating the rule.
function CatHarvestConfig.OrderFor(data, slotKey, pickedId)
	local order = data.garden and data.garden.replant and data.garden.replant[tostring(slotKey)]
	if order == "none" then
		return nil
	end
	if type(order) == "string" and order ~= "same" and order ~= "" then
		return FlowerDatabase.GetFlowerIdFromSeed(order)
	end
	return pickedId
end

function CatHarvestConfig.Replant(data, emptied, now)
	now = now or os.time()
	if not data.fairy or not data.fairy.type then
		return nil
	end
	if type(emptied) ~= "table" or #emptied == 0 then
		return nil
	end

	data.inventory = data.inventory or {}
	local seeds = data.inventory.seeds or {}

	-- Count the bag once rather than scanning it per plot
	local stock = {}
	for _, seedId in ipairs(seeds) do
		stock[seedId] = (stock[seedId] or 0) + 1
	end

	local sown, order, counts = 0, {}, {}
	local shortOf, shortOrder = {}, {}
	local skipped = 0

	local leftBare = 0

	for _, plot in ipairs(emptied) do
		local wanted = CatHarvestConfig.OrderFor(data, plot.key, plot.flowerId)
		local flower = wanted and FlowerDatabase.GetById(wanted) or nil
		if not wanted then
			leftBare = leftBare + 1
		elseif flower and flower.plantConditions then
			skipped = skipped + 1
		elseif flower then
			local seedId = FlowerDatabase.GetSeedId(flower.id)
			if (stock[seedId] or 0) > 0 then
				stock[seedId] = stock[seedId] - 1
				data.garden.plots[plot.key] = {
					flowerId = flower.id,
					plantedAt = now,
					lastWatered = nil,
					growthStage = "Seed",
					sownByFairy = true,
				}
				sown = sown + 1
				if not counts[flower.id] then
					counts[flower.id] = { id = flower.id, name = flower.name,
						rarity = flower.rarity, count = 0 }
					table.insert(order, counts[flower.id])
				end
				counts[flower.id].count = counts[flower.id].count + 1
			else
				if not shortOf[flower.id] then
					shortOf[flower.id] = { id = flower.id, name = flower.name,
						rarity = flower.rarity, count = 0 }
					table.insert(shortOrder, shortOf[flower.id])
				end
				shortOf[flower.id].count = shortOf[flower.id].count + 1
			end
		end
	end

	if sown == 0 and #shortOrder == 0 then
		return nil
	end

	-- Take the seeds actually used back out of the bag
	if sown > 0 then
		local keep = {}
		local toRemove = {}
		for _, entry in ipairs(order) do
			toRemove[FlowerDatabase.GetSeedId(entry.id)] = entry.count
		end
		for _, seedId in ipairs(seeds) do
			if (toRemove[seedId] or 0) > 0 then
				toRemove[seedId] = toRemove[seedId] - 1
			else
				table.insert(keep, seedId)
			end
		end
		data.inventory.seeds = keep
	end

	table.sort(order, function(a, b)
		local ra, rb = RARITY_RANK[a.rarity] or 0, RARITY_RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.id < b.id
	end)
	table.sort(shortOrder, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.id < b.id
	end)

	return {
		fairy = data.fairy.type,
		sown = sown,
		species = order,
		shortOf = shortOrder,
		skipped = skipped,
		leftBare = leftBare,
		seedsLeft = #data.inventory.seeds,
	}
end

return CatHarvestConfig
