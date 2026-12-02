-- LevelUpShowcase.server.lua (ServerScriptService)
-- Levelling the garden used to happen in silence. Now it is a moment: the
-- screen stops, the new level lands, and the player is shown one thing they
-- have not found yet, turning on the spot, to go and look for.
--
-- FlowerGrowthEngine calls _G.OnGardenLevelUp(player, newLevel) when the
-- level changes. Everything else is here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
-- Polish only, so a missing module turns the cue off rather than the levels
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or nil
if not WorldCues then
	warn("[LevelUpShowcase] ServerStorage.WorldCues is missing, so the level up burst is off")
end
local GardenLevelUp = Remotes:FindFirstChild("GardenLevelUp") or Instance.new("RemoteEvent")
GardenLevelUp.Name = "GardenLevelUp"
GardenLevelUp.Parent = Remotes

-- What the level itself opens up. Levels not listed simply show a teaser.
local UNLOCKS = {
	[5] = "Cats start noticing rarer flowers in your garden.",
	[10] = "Butterflies are drawn to a wider range of blooms now.",
	[15] = "Rarer seeds begin appearing in the shop.",
	[20] = "Your garden is deep enough for the trickier hybrids.",
	[30] = "The Solstice Crown can be crossed at this level.",
	[40] = "Rebirth is close. Ten more levels.",
	[50] = "You can Rebirth now. Start again with permanent bonuses.",
}

-- Lower rarities first, so the thing dangled always looks reachable
local RARITY_WEIGHT = { Common = 40, Uncommon = 30, Rare = 18, Epic = 8, Legendary = 3, Mythic = 1 }

-- What a level pays. A little of each, so every level gives something to
-- spend, something to plant, and now and then something that feels special.
local PETALS_PER_LEVEL = 50          -- Multiplied by the level reached
local DEWDROPS_EVERY = 5             -- Levels between Dewdrop payouts
local DEWDROPS_AMOUNT = 20
local SEED_RARITY_BY_LEVEL = {       -- The best seed rarity a level can pay
	{ level = 40, rarity = "Legendary" },
	{ level = 25, rarity = "Epic" },
	{ level = 12, rarity = "Rare" },
	{ level = 5, rarity = "Uncommon" },
	{ level = 1, rarity = "Common" },
}

-- A seed of the best rarity this level has earned, picked from what can
-- actually be planted from a seed rather than crossed
local function pickSeed(level)
	local wanted = "Common"
	for _, step in ipairs(SEED_RARITY_BY_LEVEL) do
		if level >= step.level then
			wanted = step.rarity
			break
		end
	end
	local choices = {}
	for _, flower in pairs(FlowerDatabase.GetAll()) do
		if type(flower) == "table" and flower.id and flower.rarity == wanted and flower.obtainedBy == "Shop" then
			table.insert(choices, flower)
		end
	end
	-- Nothing of that rarity comes from seed, so fall back to anything buyable
	if #choices == 0 then
		for _, flower in pairs(FlowerDatabase.GetAll()) do
			if type(flower) == "table" and flower.id and flower.obtainedBy == "Shop" then
				table.insert(choices, flower)
			end
		end
	end
	if #choices == 0 then
		return nil
	end
	local flower = choices[math.random(1, #choices)]
	return { id = FlowerDatabase.GetSeedId(flower.id), flowerId = flower.id, name = flower.name, rarity = flower.rarity }
end

-- Pays the level and returns what was handed over, for the card to show
local function payLevel(player, level)
	local reward = { petals = PETALS_PER_LEVEL * level }
	_G.PlayerData.AddCurrency(player, "petals", reward.petals)

	local seed = pickSeed(level)
	if seed then
		_G.PlayerData.AddItem(player, "seeds", seed.id)
		reward.seed = seed
	end

	if level % DEWDROPS_EVERY == 0 then
		reward.dewdrops = DEWDROPS_AMOUNT
		_G.PlayerData.AddCurrency(player, "dewdrops", reward.dewdrops)
	end
	return reward
end

local function discoveredSet(data, key)
	local set = {}
	for _, id in pairs(data and data.collection and data.collection[key] or {}) do
		if type(id) == "string" then
			set[id] = true
		end
	end
	return set
end

-- One species the player has not found, picked by rarity so it feels close
local function pickTeaser(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	local pools = {
		{ category = "flowers", key = "discoveredFlowers", items = FlowerDatabase.GetAll(), word = "flower" },
		{ category = "cats", key = "discoveredCats", items = CatDatabase.GetAll(), word = "cat" },
		{ category = "butterflies", key = "discoveredButterflies", items = ButterflyDatabase.GetAll(), word = "butterfly" },
	}
	local choices, total = {}, 0
	for _, pool in ipairs(pools) do
		local found = discoveredSet(data, pool.key)
		for _, item in pairs(pool.items) do
			if type(item) == "table" and item.id and not found[item.id] then
				local weight = RARITY_WEIGHT[item.rarity] or 5
				total = total + weight
				table.insert(choices, { item = item, pool = pool, weight = weight })
			end
		end
	end
	if total == 0 then
		return nil
	end
	local roll, running = math.random() * total, 0
	for _, choice in ipairs(choices) do
		running = running + choice.weight
		if roll <= running then
			local item = choice.item
			return {
				category = choice.pool.category,
				word = choice.pool.word,
				id = item.id,
				name = item.name,
				rarity = item.rarity,
				hint = item.description,
			}
		end
	end
	return nil
end

-- How many of everything the player has found, for the line under the level
local function progress(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local found, total = 0, 0
	for key, database in pairs({ discoveredFlowers = FlowerDatabase, discoveredCats = CatDatabase, discoveredButterflies = ButterflyDatabase }) do
		local set = discoveredSet(data, key)
		for _, item in pairs(database.GetAll()) do
			if type(item) == "table" and item.id then
				total = total + 1
				if set[item.id] then
					found = found + 1
				end
			end
		end
	end
	return found, total
end

_G.OnGardenLevelUp = function(player, newLevel)
	if not player or not player.Parent or type(newLevel) ~= "number" then
		return
	end
	local found, total = progress(player)
	local reward = _G.PlayerData and payLevel(player, newLevel) or nil
	GardenLevelUp:FireClient(player, {
		level = newLevel,
		unlock = UNLOCKS[newLevel],
		teaser = pickTeaser(player),
		discovered = found,
		totalSpecies = total,
		reward = reward,
	})
	-- A ring of gold where they stand, for anyone in the garden to see
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and WorldCues then
		pcall(WorldCues.Play, "levelUp", { to = player, parent = workspace, at = root.Position - Vector3.new(0, 2, 0) })
	end
	if _G.NotifyLevelUp then
		_G.NotifyLevelUp(player, newLevel)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("GardenLevelUp", player, { level = newLevel })
	end
	if _G.BroadcastActivity and newLevel % 10 == 0 then
		_G.BroadcastActivity(player, "LevelUp", "reached garden level " .. newLevel)
	end
end

print("[LevelUpShowcase] Ready")
