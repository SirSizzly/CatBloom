-- CatSpawner.server.lua (ServerScriptService)
-- Cats wander into gardens based on what flowers the player is growing.
-- Rarer flowers attract rarer cats. Cats provide passive AFK bonuses.
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CatSpawnedRemote = Remotes:WaitForChild("CatSpawned")
local InteractWithCatRemote = Remotes:WaitForChild("InteractWithCat")
local CatFriendshipRemote = Remotes:WaitForChild("CatFriendshipUpdate")
local GetCatsRemote = Remotes:WaitForChild("GetCats")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local CAT_CHECK_INTERVAL = 60        -- Check for a new cat every minute
local CAT_SPAWN_BASE_CHANCE = 0.35   -- 35% base chance per check
local MAX_GARDEN_CATS = 5            -- Max cats in garden at once
local FRIENDSHIP_PER_INTERACT = 5    -- Friendship points per pet/interact
local INTERACT_COOLDOWN = 30         -- Seconds between interactions with same cat
local MAX_FRIENDSHIP = 100           -- Max friendship level
local VISIT_TIME = 180               -- Seconds a visiting cat stays before wandering off
local PET_COOLDOWN = 1.5             -- Seconds between pets while befriending
-- Pets needed to win a visiting cat over. Rarer cats take more convincing.
local TRUST_NEEDED = { Common = 3, Uncommon = 4, Rare = 5, Epic = 6, Legendary = 8, Mythic = 10 }

------------------------------------------------------------------------
-- Per-player cat state
------------------------------------------------------------------------

local playerGardenCats = {}      -- userId -> list of cat instances in their garden
local lastInteractTimes = {}      -- userId -> { catInstanceId -> lastInteractTime }

------------------------------------------------------------------------
-- Determine which cats can spawn based on player's current flowers
------------------------------------------------------------------------

local function getAttractableCats(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return {}
	end

	-- Collect all flower IDs currently in the garden
	local activeFlowers = {}
	for _, plot in pairs(data.garden.plots) do
		if plot.flowerId then
			activeFlowers[plot.flowerId] = true
		end
	end

	-- Find cats attracted by any active flower
	local attractable = {}
	local allCats = CatDatabase.GetAll()

	for _, catData in ipairs(allCats) do
		for _, attractFlower in ipairs(catData.attractedByFlowers or {}) do
			if activeFlowers[attractFlower] then
				table.insert(attractable, catData)
				break
			end
		end
	end

	return attractable
end

------------------------------------------------------------------------
-- Spawn a cat into the player's garden
------------------------------------------------------------------------

local function spawnCat(player, catData)
	local userId = player.UserId
	if not playerGardenCats[userId] then
		playerGardenCats[userId] = {}
	end

	-- Check cap
	if #playerGardenCats[userId] >= MAX_GARDEN_CATS then
		return nil
	end

	-- Check if this species is already in the garden
	for _, existing in ipairs(playerGardenCats[userId]) do
		if existing.species == catData.id then
			return nil  -- Already have this cat in garden
		end
	end

	-- Pick a random variant
	local variant = nil
	if catData.variants and #catData.variants > 0 then
		variant = catData.variants[math.random(1, #catData.variants)]
	end

	local catInstance = {
		instanceId = tostring(os.time()) .. "_" .. tostring(math.random(10000, 99999)),
		species = catData.id,
		name = catData.name,
		rarity = catData.rarity,
		personalityTrait = catData.personalityTrait,
		passiveBonus = catData.passiveBonus,
		variant = variant,
		friendship = 0,
		spawnedAt = os.time(),
	}

	table.insert(playerGardenCats[userId], catInstance)

	-- A visiting cat is not yours yet. Befriend it before it wanders off.
	-- A species you already own just comes home.
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local owned = false
	for _, invCat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		if invCat.species == catData.id or invCat.id == catData.id then
			owned = true
			catInstance.friendship = invCat.friendship or 0
			break
		end
	end
	catInstance.adopted = owned
	catInstance.trust = 0
	catInstance.trustNeeded = TRUST_NEEDED[catData.rarity] or 3
	catInstance.leaveAt = os.time() + VISIT_TIME
	local isNewDiscovery = false

	-- Give the cat a body in the garden (GardenCatRenderer)
	if _G.OnCatSpawned then
		task.spawn(_G.OnCatSpawned, player, catInstance)
	end

	-- Notify client
	CatSpawnedRemote:FireClient(player, {
		instanceId = catInstance.instanceId,
		name = catData.name,
		species = catData.id,
		rarity = catData.rarity,
		personalityTrait = catData.personalityTrait,
		variant = variant,
		isNewDiscovery = isNewDiscovery,
	})

	-- Check 5 cats achievement
	if #playerGardenCats[userId] >= 5 and _G.AchievementCheck then
		_G.AchievementCheck.Event(player, "fiveCatsSimultaneous")
	end

	return catInstance
end

-- In Studio only: fire ServerStorage.DebugSpawnCat with (player, catId) to test a cat arriving
if game:GetService("RunService"):IsStudio() then
	local debugSpawn = Instance.new("BindableEvent")
	debugSpawn.Name = "DebugSpawnCat"
	debugSpawn.Parent = game:GetService("ServerStorage")
	debugSpawn.Event:Connect(function(player, catId)
		local catData = CatDatabase.GetById(catId)
		if player and catData then
			spawnCat(player, catData)
		end
	end)
end

------------------------------------------------------------------------
-- Cat spawn check loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(CAT_CHECK_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do
			local userId = player.UserId
			local gardenCats = playerGardenCats[userId] or {}

			if #gardenCats < MAX_GARDEN_CATS then
				-- Get attractable cats
				local attractable = getAttractableCats(player)
				if #attractable > 0 then
					-- Apply luck multiplier to spawn chance
					local rebirthMult = _G.PlayerData and _G.PlayerData.GetRebirthMultipliers(player) or {}
					local luckMult = rebirthMult.luck or 1
					local chance = CAT_SPAWN_BASE_CHANCE * luckMult

					if math.random() <= chance then
						-- Weighted random by rarity
						local totalWeight = 0
						for _, cat in ipairs(attractable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(cat.rarity)
							local weight = rarityData and rarityData.weight or 10
							totalWeight = totalWeight + weight
						end

						local roll = math.random() * totalWeight
						local cumulative = 0
						for _, cat in ipairs(attractable) do
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(cat.rarity)
							local weight = rarityData and rarityData.weight or 10
							cumulative = cumulative + weight
							if roll <= cumulative then
								spawnCat(player, cat)
								break
							end
						end
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Cat interaction (petting / friendship)
------------------------------------------------------------------------

local BONUS_WORDS = {
	growthSpeed = "faster growth", luck = "hybrid luck", sellBonus = "Petals from harvests",
	seedBonus = "chance to get the seed back", harvestBonus = "chance of a second bloom", allStats = "to everything",
	friendshipSpeed = "chance a pet counts twice", rebirthXp = "garden experience",
}

local function describeBonus(bonus)
	if type(bonus) ~= "table" or not bonus.value then
		return "good company"
	end
	local value = bonus.value
	local amount = value < 1 and ("+" .. math.floor(value * 100 + 0.5) .. "%") or ("+" .. tostring(value))
	return amount .. " " .. (BONUS_WORDS[bonus.type] or tostring(bonus.type))
end

-- The visitor has been won over: it joins the collection and its bonus switches on
local function adoptCat(player, cat)
	cat.adopted = true
	local catData = CatDatabase.GetById(cat.species)
	_G.PlayerData.AddItem(player, "cats", {
		id = cat.species, species = cat.species, name = cat.name, rarity = cat.rarity,
		personalityTrait = cat.personalityTrait, passiveBonus = cat.passiveBonus,
		variant = cat.variant, friendship = 0, acquiredAt = os.time(),
	})
	local isNew = _G.PlayerData.AddDiscovery(player, "Cats", cat.species)
	if isNew and _G.AchievementCheck then
		_G.AchievementCheck.Snapshot(player, "uniqueCatsDiscovered", _G.PlayerData.GetDiscoveryCount(player, "Cats"))
	end
	if _G.QuestProgress then
		_G.QuestProgress(player, "BefriendCat", 1, {})
	end
	if _G.Notify then
		_G.Notify(player, {
			type = "success", title = cat.name .. " moved in!",
			message = "Bonus: " .. describeBonus(catData and catData.passiveBonus or cat.passiveBonus), priority = 2,
		})
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("CatAdopted", player, { species = cat.species, rarity = cat.rarity })
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
end

InteractWithCatRemote.OnServerEvent:Connect(function(player, catInstanceId)
	if type(catInstanceId) ~= "string" then
		return
	end

	local userId = player.UserId
	local gardenCats = playerGardenCats[userId]
	if not gardenCats then
		return
	end

	-- Find the cat
	local catInstance = nil
	for _, cat in ipairs(gardenCats) do
		if cat.instanceId == catInstanceId then
			catInstance = cat
			break
		end
	end

	if not catInstance then
		return
	end

	-- Still a visitor: each pet builds trust until it decides to stay
	if not catInstance.adopted then
		lastInteractTimes[userId] = lastInteractTimes[userId] or {}
		local last = lastInteractTimes[userId][catInstanceId] or 0
		if os.clock() - last < PET_COOLDOWN then
			return
		end
		lastInteractTimes[userId][catInstanceId] = os.clock()
		catInstance.trust = catInstance.trust + 1
		-- Friendly cats put in a good word: a pet can count twice
		local friendly = _G.GetCatBonuses and _G.GetCatBonuses(player).friendshipSpeed or 0
		if friendly > 0 and math.random() < friendly then
			catInstance.trust = catInstance.trust + 1
		end
		catInstance.leaveAt = math.max(catInstance.leaveAt, os.time() + 30)
		if catInstance.trust >= catInstance.trustNeeded then
			adoptCat(player, catInstance)
			lastInteractTimes[userId][catInstanceId] = 0
		end
		if _G.OnCatUpdated then
			_G.OnCatUpdated(player, catInstance)
		end
		return
	end

	-- Check cooldown
	if not lastInteractTimes[userId] then
		lastInteractTimes[userId] = {}
	end
	local lastTime = lastInteractTimes[userId][catInstanceId] or 0
	if os.time() - lastTime < INTERACT_COOLDOWN then
		return
	end
	lastInteractTimes[userId][catInstanceId] = os.time()

	-- Increase friendship
	local oldFriendship = catInstance.friendship
	catInstance.friendship = math.min(catInstance.friendship + FRIENDSHIP_PER_INTERACT, MAX_FRIENDSHIP)
	local reachedMax = oldFriendship < MAX_FRIENDSHIP and catInstance.friendship >= MAX_FRIENDSHIP

	-- Update the cat in permanent inventory too
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.inventory and data.inventory.cats then
		for _, invCat in ipairs(data.inventory.cats) do
			if invCat.species == catInstance.species then
				invCat.friendship = catInstance.friendship
				break
			end
		end
	end

	-- Notify systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "BefriendCat", 1, {})
	end

	if reachedMax and _G.AchievementCheck then
		_G.AchievementCheck.Event(player, "maxFriendshipCat")

		-- Count total cats at max friendship for the multi-cat achievement
		local maxFriendshipCount = 0
		if data and data.inventory and data.inventory.cats then
			for _, invCat in ipairs(data.inventory.cats) do
				if (invCat.friendship or 0) >= MAX_FRIENDSHIP then
					maxFriendshipCount = maxFriendshipCount + 1
				end
			end
		end
		_G.AchievementCheck.Snapshot(player, "catsAtMaxFriendship", maxFriendshipCount)
	end

	-- Notify client
	CatFriendshipRemote:FireClient(player, {
		instanceId = catInstanceId,
		species = catInstance.species,
		friendship = catInstance.friendship,
		maxFriendship = MAX_FRIENDSHIP,
		reachedMax = reachedMax,
	})
end)

------------------------------------------------------------------------
-- Client requesting cat list
------------------------------------------------------------------------

GetCatsRemote.OnServerInvoke = function(player)
	local userId = player.UserId
	local gardenCats = playerGardenCats[userId] or {}

	local result = {}
	for _, cat in ipairs(gardenCats) do
		table.insert(result, {
			instanceId = cat.instanceId,
			species = cat.species,
			name = cat.name,
			rarity = cat.rarity,
			personalityTrait = cat.personalityTrait,
			variant = cat.variant,
			friendship = cat.friendship,
			maxFriendship = MAX_FRIENDSHIP,
		})
	end

	return result
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	playerGardenCats[player.UserId] = {}
	lastInteractTimes[player.UserId] = {}
end)

Players.PlayerRemoving:Connect(function(player)
	playerGardenCats[player.UserId] = nil
	lastInteractTimes[player.UserId] = nil
end)

print("[CatSpawner] Cat system initialized")

-- Hook for AdminSystem (server only)
_G.AdminSpawnCat = function(player, catId)
	local catData = CatDatabase.GetById(catId)
	if catData then
		return spawnCat(player, catData)
	end
	return nil
end

------------------------------------------------------------------------
-- Visitors that were never befriended wander off
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(10)
		local now = os.time()
		for userId, cats in pairs(playerGardenCats) do
			for index = #cats, 1, -1 do
				local cat = cats[index]
				if not cat.adopted and cat.leaveAt and now >= cat.leaveAt then
					table.remove(cats, index)
					local owner = Players:GetPlayerByUserId(userId)
					if owner and _G.OnCatLeft then
						_G.OnCatLeft(owner, cat.instanceId)
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Bonuses from every cat species the player has befriended
------------------------------------------------------------------------

local BONUS_CAPS = {
	growthSpeed = 0.6, luck = 0.6, sellBonus = 1,
	harvestBonus = 0.35, seedBonus = 0.35, friendshipSpeed = 0.5, gardenExp = 0.5,
}
-- Database names that differ from the totals they feed
local BONUS_ALIASES = { rebirthXp = "gardenExp" }

_G.GetCatBonuses = function(player)
	local totals = { growthSpeed = 0, luck = 0, sellBonus = 0, harvestBonus = 0, seedBonus = 0, friendshipSpeed = 0, gardenExp = 0 }
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local counted = {}
	for _, invCat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		local species = invCat.species or invCat.id
		if species and not counted[species] then
			counted[species] = true
			local catData = CatDatabase.GetById(species)
			local bonus = catData and catData.passiveBonus
			if bonus and type(bonus.value) == "number" then
				if bonus.type == "allStats" then
					for key in pairs(totals) do
						totals[key] = totals[key] + bonus.value
					end
				else
					local key = BONUS_ALIASES[bonus.type] or bonus.type
					if totals[key] ~= nil then
						totals[key] = totals[key] + bonus.value
					end
				end
			end
		end
	end
	for key, cap in pairs(BONUS_CAPS) do
		totals[key] = math.min(totals[key], cap)
	end
	return totals
end

-- Lets the client show what a player's cats are doing for them
local bonusRemote = Remotes:FindFirstChild("GetCatBonusSummary") or Instance.new("RemoteFunction")
bonusRemote.Name = "GetCatBonusSummary"
bonusRemote.Parent = Remotes
bonusRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local species = {}
	local count = 0
	for _, invCat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		local id = invCat.species or invCat.id
		if id and not species[id] then
			species[id] = true
			count = count + 1
		end
	end
	return { cats = count, bonuses = _G.GetCatBonuses(player) }
end

