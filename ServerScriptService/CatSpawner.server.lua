-- CatSpawner.server.lua (ServerScriptService)
-- Cats wander into gardens based on what flowers the player is growing.
-- Rarer flowers attract rarer cats. Cats provide passive AFK bonuses.
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ExpConfig = require(ServerStorage:WaitForChild("ExpConfig"))
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))
local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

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
local TEAM_SIZE = 5                  -- Cats a player can have on their team. Only the team gives bonuses.
local MAX_EXTRA_SLOTS = 5            -- Bought one at a time, up to ten cats on the team
local MAX_VISITORS = 2               -- Cats waiting to be befriended at one time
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
-- The cat team
-- A player keeps every cat they befriend, but only the cats on their team
-- live in the garden and give their bonus. The player picks the team.
------------------------------------------------------------------------

-- Extra slots are bought one at a time (data.catTeam.extraSlots). Anyone who
-- held the old Extra Cat Slots pass keeps its two.
local function getTeamLimit(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local extra = data and data.catTeam and data.catTeam.extraSlots or 0
	if _G.HasGamePass and _G.HasGamePass(player, "ExtraCatSlots") then
		extra = math.max(extra, 2)
	end
	return TEAM_SIZE + math.clamp(extra, 0, MAX_EXTRA_SLOTS)
end

_G.GetCatTeamLimit = getTeamLimit
_G.MaxExtraCatSlots = MAX_EXTRA_SLOTS

-- Every species the player has befriended, in the order they were won
-- The name its owner gave it, if any. PetNaming stores it on the inventory
-- entry, and the species name underneath never changes.
local function customNameFor(data, species)
	for _, cat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		if (cat.species or cat.id) == species then
			local custom = cat.customName
			if type(custom) == "string" and custom ~= "" then
				return custom
			end
			return nil
		end
	end
	return nil
end

local function getOwnedSpecies(data)
	local list, seen = {}, {}
	for _, invCat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		local species = invCat.species or invCat.id
		if species and not seen[species] then
			seen[species] = invCat
			table.insert(list, species)
		end
	end
	return list, seen
end

-- The player's team, tidied: only cats they own, no repeats, within the limit.
-- A save from before teams existed starts with the first cats befriended.
local function getTeam(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return {}
	end
	local owned, ownedMap = getOwnedSpecies(data)
	local limit = getTeamLimit(player)
	local team, seen = {}, {}
	if type(data.catTeam) == "table" then
		for _, species in ipairs(data.catTeam) do
			if ownedMap[species] and not seen[species] and #team < limit then
				seen[species] = true
				table.insert(team, species)
			end
		end
	else
		for _, species in ipairs(owned) do
			if #team < limit then
				table.insert(team, species)
			end
		end
	end
	data.catTeam = team
	return team
end

local function isOnTeam(player, species)
	return table.find(getTeam(player), species) ~= nil
end

local function countVisitors(cats)
	local visitors = 0
	for _, cat in ipairs(cats or {}) do
		if not cat.adopted then
			visitors = visitors + 1
		end
	end
	return visitors
end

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

	-- Find cats attracted by any active flower. Cats the player already has
	-- do not come visiting: team cats live here and the rest are resting.
	local attractable = {}
	local allCats = CatDatabase.GetAll()
	local _, ownedMap = getOwnedSpecies(data)

	for _, catData in ipairs(allCats) do
		for _, attractFlower in ipairs(catData.attractedByFlowers or {}) do
			if activeFlowers[attractFlower] and not ownedMap[catData.id] then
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

-- comingHome is set for a team cat taking its place in the garden. Those
-- skip the visitor limit and the "a cat appeared" notice.
-- `daily` marks the cat that is passing through every garden today. It is not
-- rolled for and it is not turned away at the door, so it skips the visitor
-- cap. It still counts towards the cap afterwards, which means a day with a
-- passing cat has one random visitor rather than two, and the garden stays
-- quiet.
local function spawnCat(player, catData, comingHome, daily)
	local userId = player.UserId
	if not playerGardenCats[userId] then
		playerGardenCats[userId] = {}
	end

	-- Only a couple of visitors wait to be befriended at once
	if not comingHome and not daily and countVisitors(playerGardenCats[userId]) >= MAX_VISITORS then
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
		customName = customNameFor(_G.PlayerData and _G.PlayerData.GetData(player), catData.id),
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
	-- A passing cat stays all day instead of three minutes, because the point
	-- of it is that it is here today and gone tomorrow
	catInstance.daily = daily and true or nil
	catInstance.leaveAt = daily and DailyGardenConfig.EndOfDay() or (os.time() + VISIT_TIME)
	local isNewDiscovery = false

	-- Give the cat a body in the garden (GardenCatRenderer)
	if _G.OnCatSpawned then
		task.spawn(_G.OnCatSpawned, player, catInstance)
	end

	-- Notify client
	if not comingHome then
		CatSpawnedRemote:FireClient(player, {
			instanceId = catInstance.instanceId,
			name = catData.name,
			customName = catInstance.customName,
			species = catData.id,
			rarity = catData.rarity,
			personalityTrait = catData.personalityTrait,
			variant = variant,
			isNewDiscovery = isNewDiscovery,
		})
	end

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

			if countVisitors(gardenCats) < MAX_VISITORS then
				-- Get attractable cats
				local attractable = getAttractableCats(player)
				if #attractable > 0 then
					-- Apply luck multiplier to spawn chance
					local rebirthMult = _G.PlayerData and _G.PlayerData.GetRebirthMultipliers(player) or {}
					local luckMult = rebirthMult.luck or 1
					local chance = CAT_SPAWN_BASE_CHANCE * luckMult * (_G.ServerBoost and _G.ServerBoost("cats") or 1)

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
-- The cat passing through
--
-- One species, dealt from the day number in ServerStorage.DailyGardenConfig
-- the same way the flower of the day is, walks into every garden in the game
-- for that day and is gone tomorrow. It does not have to be attracted by a
-- flower, which is the whole point: a brand new player with eight plots of
-- Petalune still has a cat to meet this morning.
--
-- It never arrives for a player who already has that species, because then
-- there is nothing to win and a cat they already own turning up for one day
-- would read as a bug.
------------------------------------------------------------------------

local function hasSpeciesInGarden(player, species)
	for _, cat in ipairs(playerGardenCats[player.UserId] or {}) do
		if cat.species == species then
			return true
		end
	end
	return false
end

-- Clears out a passing cat from an earlier day. A cat that was befriended is
-- left alone: it lives here now.
local function clearStaleDailyCats(player, keepSpecies)
	local cats = playerGardenCats[player.UserId]
	if not cats then
		return
	end
	for index = #cats, 1, -1 do
		local cat = cats[index]
		if cat.daily and not cat.adopted and cat.species ~= keepSpecies then
			table.remove(cats, index)
			if _G.OnCatLeft then
				_G.OnCatLeft(player, cat.instanceId)
			end
		end
	end
end

local function spawnDailyCat(player)
	local species = DailyGardenConfig.CatSpecies()
	if not species then
		return nil
	end
	clearStaleDailyCats(player, species.id)

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or DailyGardenConfig.OwnsCat(data, species.id) then
		return nil
	end
	if hasSpeciesInGarden(player, species.id) then
		return nil
	end

	local cat = spawnCat(player, species, false, true)
	if not cat then
		return nil
	end
	if _G.Notify then
		_G.Notify(player, {
			type = "Info",
			title = species.name .. " is passing through",
			message = "In your garden until tomorrow. Win it over before it moves on.",
			priority = "Normal",
		})
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("DailyCatArrived", player, { species = species.id, rarity = species.rarity })
	end
	return cat
end

-- Waits for the save and the lot, because the renderer needs a lot to put the
-- cat on and the save says whether the player already has this species
local function bringDailyCat(player)
	local waited = 0
	while waited < 25 do
		if _G.PlayerData and _G.PlayerData.GetData(player)
			and _G.GetPlayerLot and _G.GetPlayerLot(player)
		then
			break
		end
		task.wait(0.25)
		waited = waited + 0.25
	end
	if not player.Parent then
		return
	end
	spawnDailyCat(player)
	if _G.PushDailyGarden then
		_G.PushDailyGarden(player)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(bringDailyCat, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(bringDailyCat, player)
end

-- Midnight comes round while people are still playing. Checked once a minute
-- rather than slept until, so a server that has been up for days still lands
-- on the right day.
task.spawn(function()
	local day = DailyGardenConfig.DayNumber()
	while true do
		task.wait(60)
		local now = DailyGardenConfig.DayNumber()
		if now ~= day then
			day = now
			for _, player in ipairs(Players:GetPlayers()) do
				spawnDailyCat(player)
				if _G.PushDailyGarden then
					_G.PushDailyGarden(player)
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
	-- Garden exp for a new friend, by rarity, with a lump for a first of its kind
	if _G.AddGardenExp then
		_G.AddGardenExp(player, ExpConfig.ForBefriend(cat.rarity) + (isNew and ExpConfig.Discovery or 0), "befriend")
	end
	if _G.QuestProgress then
		_G.QuestProgress(player, "BefriendCat", 1, {})
	end
	-- A new friend joins the team if there is room. Otherwise it rests until swapped in.
	local team = getTeam(player)
	local joined = false
	if not table.find(team, cat.species) and #team < getTeamLimit(player) then
		table.insert(team, cat.species)
		joined = true
	end
	if _G.Notify then
		if joined then
			_G.Notify(player, {
				type = "success", title = cat.name .. " moved in!",
				message = "Bonus: " .. describeBonus(catData and catData.passiveBonus or cat.passiveBonus), priority = 2,
			})
		else
			_G.Notify(player, {
				type = "success", title = cat.name .. " is your friend!",
				message = "Your team is full, so " .. cat.name .. " is resting. Swap cats any time in More, My cats.", priority = 2,
			})
		end
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("CatAdopted", player, { species = cat.species, rarity = cat.rarity, joinedTeam = joined })
	end
	if not joined and _G.SyncCatTeam then
		-- Let the player enjoy the moment before the cat heads off to rest
		task.delay(6, function()
			if player.Parent then
				_G.SyncCatTeam(player)
			end
		end)
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	-- The pill says which cat is passing through today, so it has to stop
	-- saying it the moment the cat stops passing through
	if cat.daily and _G.PushDailyGarden then
		_G.PushDailyGarden(player)
	end
end

------------------------------------------------------------------------
-- One pet
--
-- The same pet whether the player reached the cat in their own garden or met
-- it out on the street, because it is the same cat either way. Returns what
-- happened so a caller can match the feedback to it: `petted` is false when a
-- cooldown turned the pet away, and `adopted` is true on the one pet that won
-- a visitor over.
------------------------------------------------------------------------

local function petCat(player, catInstance)
	local userId = player.UserId
	local catInstanceId = catInstance.instanceId

	-- Still a visitor: each pet builds trust until it decides to stay
	if not catInstance.adopted then
		lastInteractTimes[userId] = lastInteractTimes[userId] or {}
		local last = lastInteractTimes[userId][catInstanceId] or 0
		if os.clock() - last < PET_COOLDOWN then
			return { petted = false, reason = "cooldown" }
		end
		lastInteractTimes[userId][catInstanceId] = os.clock()
		catInstance.trust = catInstance.trust + 1
		-- Friendly cats put in a good word: a pet can count twice
		local friendly = _G.GetCatBonuses and _G.GetCatBonuses(player).friendshipSpeed or 0
		if friendly > 0 and math.random() < friendly then
			catInstance.trust = catInstance.trust + 1
		end
		catInstance.leaveAt = math.max(catInstance.leaveAt, os.time() + 30)
		local wonOver = false
		if catInstance.trust >= catInstance.trustNeeded then
			adoptCat(player, catInstance)
			lastInteractTimes[userId][catInstanceId] = 0
			wonOver = true
		end
		if _G.OnCatUpdated then
			_G.OnCatUpdated(player, catInstance)
		end
		return { petted = true, adopted = wonOver }
	end

	-- Check cooldown
	if not lastInteractTimes[userId] then
		lastInteractTimes[userId] = {}
	end
	local lastTime = lastInteractTimes[userId][catInstanceId] or 0
	if os.time() - lastTime < INTERACT_COOLDOWN then
		return { petted = false, reason = "cooldown" }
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

	-- Hearts off the cat, the same as while befriending
	if _G.OnCatPetted then
		_G.OnCatPetted(player, catInstance, reachedMax)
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
	return { petted = true, adopted = false, friendship = catInstance.friendship }
end

InteractWithCatRemote.OnServerEvent:Connect(function(player, catInstanceId)
	if type(catInstanceId) ~= "string" then
		return
	end
	for _, cat in ipairs(playerGardenCats[player.UserId] or {}) do
		if cat.instanceId == catInstanceId then
			petCat(player, cat)
			return
		end
	end
end)

------------------------------------------------------------------------
-- Petting the day's cat out on the street
--
-- The cat passing through is also out exploring the village, and petting it
-- there has to build the same trust as petting it at home, because it is the
-- same cat. That is the whole point of putting it out there: a player who
-- walks down the street gets on with winning it over instead of having to go
-- back through their own gate.
--
-- The body on the street is one body shared by everyone in the server, so its
-- prompt cannot carry a cat id: an id belonging to one player would be
-- refused for every other player standing at it. The prompt sends nothing at
-- all and the server looks up the caller's own passing cat, which is the
-- honest way round anyway.
--
-- A player who already owns today's species never had a passing cat, so there
-- is nothing to find and nothing to win. The street cat is still petted, it
-- just pays in hearts and no more, which is what the caller does with this.
------------------------------------------------------------------------

_G.PetDailyCat = function(player)
	if not player or not player.Parent then
		return { petted = false, reason = "gone" }
	end
	-- Counted whether or not there is trust to win, because meeting the cat
	-- out on the street is the thing worth acknowledging, and a player who
	-- already owns today's species would otherwise never get credit for it
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		pcall(_G.AchievementCheck.Increment, player, "streetCatPets", 1)
	end
	for _, cat in ipairs(playerGardenCats[player.UserId] or {}) do
		if cat.daily then
			return petCat(player, cat)
		end
	end
	return { petted = false, reason = "nothing to win" }
end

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

-- Only filled in if it is not there already. The passing cat is brought in by
-- its own handler further up, and a bare assignment here would throw it away.
Players.PlayerAdded:Connect(function(player)
	playerGardenCats[player.UserId] = playerGardenCats[player.UserId] or {}
	lastInteractTimes[player.UserId] = lastInteractTimes[player.UserId] or {}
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
-- Bonuses from the cats on the player's team
------------------------------------------------------------------------

local BONUS_CAPS = {
	growthSpeed = 0.6, luck = 0.6, sellBonus = 1,
	harvestBonus = 0.35, seedBonus = 0.35, friendshipSpeed = 0.5, gardenExp = 0.5,
}
-- Database names that differ from the totals they feed
local BONUS_ALIASES = { rebirthXp = "gardenExp" }

_G.GetCatBonuses = function(player)
	local totals = { growthSpeed = 0, luck = 0, sellBonus = 0, harvestBonus = 0, seedBonus = 0, friendshipSpeed = 0, gardenExp = 0 }
	local counted = {}
	for _, species in ipairs(getTeam(player)) do
		if not counted[species] then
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
	return { cats = #getTeam(player), bonuses = _G.GetCatBonuses(player) }
end

------------------------------------------------------------------------
-- Keeping the garden in step with the team
------------------------------------------------------------------------

-- Team cats live in the garden. Friends who are not on the team go to rest.
local function syncTeam(player)
	local userId = player.UserId
	local cats = playerGardenCats[userId]
	if not cats then
		return
	end
	local team = getTeam(player)
	local onTeam = {}
	for _, species in ipairs(team) do
		onTeam[species] = true
	end
	local present = {}
	for index = #cats, 1, -1 do
		local cat = cats[index]
		if cat.adopted and (not onTeam[cat.species] or present[cat.species]) then
			table.remove(cats, index)
			if _G.OnCatLeft then
				_G.OnCatLeft(player, cat.instanceId)
			end
		elseif cat.adopted then
			present[cat.species] = true
		end
	end
	for _, species in ipairs(team) do
		if not present[species] then
			local catData = CatDatabase.GetById(species)
			if catData then
				spawnCat(player, catData, true)
			end
		end
	end
end
_G.SyncCatTeam = syncTeam

local function teamState(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	local owned = getOwnedSpecies(data)
	local team = getTeam(player)
	local cats = {}
	for _, species in ipairs(owned) do
		local catData = CatDatabase.GetById(species)
		if catData then
			table.insert(cats, {
				species = species,
				name = catData.name,
				customName = customNameFor(data, species),
				rarity = catData.rarity,
				bonus = describeBonus(catData.passiveBonus),
				onTeam = table.find(team, species) ~= nil,
			})
		end
	end
	return { limit = getTeamLimit(player), team = team, cats = cats, bonuses = _G.GetCatBonuses(player) }
end

local function teamRemote(name)
	local found = Remotes:FindFirstChild(name) or Instance.new("RemoteFunction")
	found.Name = name
	found.Parent = Remotes
	return found
end

teamRemote("GetCatTeam").OnServerInvoke = function(player)
	return teamState(player)
end

-- The player sends the full list of species they want on their team
local saveTickets = {}
teamRemote("SetCatTeam").OnServerInvoke = function(player, wanted)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or type(wanted) ~= "table" then
		return { success = false, message = "Your cats are still loading." }
	end
	local _, ownedMap = getOwnedSpecies(data)
	local limit = getTeamLimit(player)
	local team, seen = {}, {}
	for index, species in ipairs(wanted) do
		if index > 20 then
			break
		end
		if type(species) == "string" and ownedMap[species] and not seen[species] then
			if #team >= limit then
				return { success = false, message = "Your team holds " .. limit .. " cats. Rest one first.", state = teamState(player) }
			end
			seen[species] = true
			table.insert(team, species)
		end
	end
	data.catTeam = team
	syncTeam(player)
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	-- Swapping is a burst of taps, so save once shortly after the last one
	saveTickets[player] = (saveTickets[player] or 0) + 1
	local ticket = saveTickets[player]
	task.delay(8, function()
		if saveTickets[player] == ticket and player.Parent then
			saveTickets[player] = nil
			_G.PlayerData.SaveData(player)
		end
	end)
	return { success = true, state = teamState(player) }
end

-- Team cats take their places once the player's save and garden are ready
Players.PlayerAdded:Connect(function(player)
	for _ = 1, 60 do
		local ready = _G.PlayerData and _G.PlayerData.GetData(player) and _G.GetPlayerLot and _G.GetPlayerLot(player)
		if ready or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	task.wait(2)
	if player.Parent then
		syncTeam(player)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	saveTickets[player] = nil
end)

