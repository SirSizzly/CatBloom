-- AdminSystem.server.lua (ServerScriptService)
-- Testing tools for the game's owner. Every command is checked on the server
-- against the ADMINS list, so nobody else can use them even if they find the
-- remote. Add a UserId to ADMINS to give someone the panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local ADMINS = {
	[5247373436] = true,   -- SirSizzly21 (James)
}

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AdminCommand = Remotes:FindFirstChild("AdminCommand") or Instance.new("RemoteFunction")
AdminCommand.Name = "AdminCommand"
AdminCommand.Parent = Remotes

local function isAdmin(player)
	return ADMINS[player.UserId] == true
end

-- Other systems ask this so the admin list stays in one file. Set early, since
-- MonetizationManager reads it while a player is joining.
_G.IsAdmin = isAdmin

-- Published to the client as well, because two things an admin needs are
-- the local player's own business: the invisible walls, which collide on
-- their device rather than on the server, and anything else that has to
-- know before the first remote round trip. The attribute says nothing a
-- non admin could use; the commands themselves are still checked server
-- side on every call.
local function markAdmin(player)
	player:SetAttribute("Admin", isAdmin(player))
end
game:GetService("Players").PlayerAdded:Connect(markAdmin)
for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
	markAdmin(player)
end

local function each(list, callback)
	for _, item in pairs(list) do
		if type(item) == "table" and item.id then
			callback(item)
		end
	end
end

local commands = {}

commands.Petals = function(player)
	_G.PlayerData.AddCurrency(player, "petals", 1000000)
	_G.PlayerData.AddCurrency(player, "dewdrops", 5000)
	return "Added 1,000,000 Petals and 5,000 Dewdrops."
end

commands.Seeds = function(player)
	local count = 0
	each(FlowerDatabase.GetAll(), function(flower)
		for _ = 1, 3 do
			_G.PlayerData.AddItem(player, "seeds", FlowerDatabase.GetSeedId(flower.id))
		end
		count = count + 1
	end)
	return "Added 3 seeds of each of the " .. count .. " flowers."
end

commands.Flowers = function(player)
	local count = 0
	each(FlowerDatabase.GetAll(), function(flower)
		_G.PlayerData.AddItem(player, "flowers", { id = flower.id, name = flower.name, rarity = flower.rarity, harvestedAt = os.time() })
		_G.PlayerData.AddDiscovery(player, "Flowers", flower.id)
		count = count + 1
	end)
	return "Added one of each flower (" .. count .. ") and marked them discovered."
end

commands.Cats = function(player)
	local count = 0
	-- One of each species at most, so pressing this twice does not pile up copies
	local data = _G.PlayerData.GetData(player)
	local owned = {}
	for _, invCat in ipairs(data.inventory.cats or {}) do
		owned[invCat.species or invCat.id] = true
	end
	local kept = {}
	for _, invCat in ipairs(data.inventory.cats or {}) do
		local species = invCat.species or invCat.id
		if owned[species] ~= "kept" then
			owned[species] = "kept"
			table.insert(kept, invCat)
		end
	end
	data.inventory.cats = kept
	each(CatDatabase.GetAll(), function(cat)
		if owned[cat.id] then
			count = count + 1
			return
		end
		_G.PlayerData.AddItem(player, "cats", {
			id = cat.id, species = cat.id, name = cat.name, rarity = cat.rarity,
			personalityTrait = cat.personalityTrait, passiveBonus = cat.passiveBonus, friendship = 0, acquiredAt = os.time(),
		})
		_G.PlayerData.AddDiscovery(player, "Cats", cat.id)
		count = count + 1
	end)
	return "Added one of each cat (" .. count .. ") to your bag and collection."
end

commands.Butterflies = function(player)
	local count = 0
	each(ButterflyDatabase.GetAll(), function(butterfly)
		_G.PlayerData.AddItem(player, "butterflies", { id = butterfly.id, name = butterfly.name, rarity = butterfly.rarity, caughtAt = os.time() })
		_G.PlayerData.AddDiscovery(player, "Butterflies", butterfly.id)
		count = count + 1
	end)
	return "Added one of each butterfly (" .. count .. ")."
end

commands.Decor = function(player)
	local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))
	local count = 0
	for _, deco in ipairs(DecorationDatabase.Decorations) do
		if not _G.PlayerData.HasItem(player, "decorations", deco.id) then
			_G.PlayerData.AddItem(player, "decorations", deco.id)
			count = count + 1
		end
	end
	return "Added " .. count .. " decorations to your bag. Open More, then Decorate."
end

-- Sets how many squares the save has bought, for testing the purchase path.
-- `Squares 0` is a fresh garden of eight; `Squares 32` is every row without
-- the pass. landRows is zeroed so the older field cannot read higher.
commands.Squares = function(player, count)
	count = tonumber(count)
	if not count then
		return "Say how many: Squares 0 to Squares 32."
	end
	local data = _G.PlayerData.GetData(player)
	data.garden = data.garden or {}
	data.garden.plotsBought = math.clamp(math.floor(count), 0, WorldConfig.Lot.ExpandedPlots - WorldConfig.Lot.BasePlots)
	data.garden.landRows = 0
	if _G.RefreshPlayerLot then
		_G.RefreshPlayerLot(player)
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	return "Squares bought set to " .. data.garden.plotsBought .. "."
end

commands.Land = function(player)
	local data = _G.PlayerData.GetData(player)
	data.garden = data.garden or {}
	data.garden.landRows = #WorldConfig.Lot.LandRowPrices
	data.garden.plotsBought = WorldConfig.Lot.ExpandedPlots - WorldConfig.Lot.BasePlots
	if _G.RefreshPlayerLot then
		_G.RefreshPlayerLot(player)
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	return "All " .. WorldConfig.Lot.ExpandedPlots .. " plots are unlocked."
end

commands.Grow = function(player)
	local data = _G.PlayerData.GetData(player)
	local count = 0
	for _, plot in pairs(data.garden and data.garden.plots or {}) do
		if type(plot) == "table" and plot.flowerId and plot.plantedAt then
			plot.plantedAt = 0
			count = count + 1
		end
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	return count .. " planted flowers are now fully grown."
end

commands.PlantAll = function(player)
	-- Fill every empty unlocked plot with a different flower, fully grown, to see them all
	local data = _G.PlayerData.GetData(player)
	data.garden.plots = data.garden.plots or {}
	local maxPlots = _G.GetMaxPlots and _G.GetMaxPlots(player) or WorldConfig.Lot.BasePlots
	local flowers = {}
	each(FlowerDatabase.GetAll(), function(flower)
		table.insert(flowers, flower)
	end)
	local planted = 0
	for slot = 1, maxPlots do
		local key = tostring(slot)
		if not data.garden.plots[key] and not data.garden.plots[slot] then
			local flower = flowers[(planted % #flowers) + 1]
			data.garden.plots[key] = { flowerId = flower.id, plantedAt = 0, lastWatered = 0 }
			planted = planted + 1
		end
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	return "Planted " .. planted .. " fully grown flowers in your empty plots."
end

commands.ClearGarden = function(player)
	local data = _G.PlayerData.GetData(player)
	data.garden.plots = {}
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	return "Every plot is empty."
end

commands.ClearCats = function(player)
	-- Forget befriended cats so visiting cats have to be won over again
	local data = _G.PlayerData.GetData(player)
	data.inventory.cats = {}
	data.collection.discoveredCats = {}
	data.catTeam = {}
	if _G.SyncCatTeam then
		_G.SyncCatTeam(player)
	end
	return "Your cats are forgotten. New visitors must be befriended."
end

commands.FreshStart = function(player)
	-- Back to a brand new player: 100 Petals, 3 seeds, 8 plots, tutorial not done
	if not _G.PlayerData.ResetData or not _G.PlayerData.ResetData(player) then
		return "Could not reset the save."
	end
	if _G.RefreshPlayerLot then
		_G.RefreshPlayerLot(player)
	end
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	if _G.SyncCatTeam then
		_G.SyncCatTeam(player)
	end
	_G.PlayerData.SaveData(player)
	return "Save wiped to a new player. Rejoin to see the tutorial from the start."
end

commands.SpawnCats = function(player)
	if not _G.AdminSpawnCat then
		return "Cat spawner is not ready."
	end
	local all = {}
	each(CatDatabase.GetAll(), function(cat)
		table.insert(all, cat.id)
	end)
	local spawned = 0
	for _ = 1, 12 do
		if spawned >= 5 then
			break
		end
		if _G.AdminSpawnCat(player, all[math.random(1, #all)]) then
			spawned = spawned + 1
		end
	end
	return spawned .. " cats walked into your garden (5 at most can visit at once)."
end

-- A species id may be passed as the command's argument; otherwise one at random
commands.SpawnButterfly = function(player, species)
	if not _G.AdminSpawnButterfly then
		return "Butterfly spawner is not ready."
	end
	local id = type(species) == "string" and ButterflyDatabase.GetById(species) and species or nil
	if not id then
		local all = {}
		each(ButterflyDatabase.GetAll(), function(butterfly)
			table.insert(all, butterfly.id)
		end)
		id = all[math.random(1, #all)]
	end
	local spawned = _G.AdminSpawnButterfly(player, id)
	if not spawned then
		return "No room for another butterfly right now."
	end
	return "A " .. id .. " landed in your garden."
end

-- Lights a server boost for everyone, by key, without a purchase. Testing only.
commands.Boost = function(player, key)
	if not _G.ActivateServerBoost then
		return "Boosts are not ready."
	end
	key = type(key) == "string" and key or "GoldenHour"
	if not _G.ActivateServerBoost(key, player) then
		return "No boost called " .. key .. ". Try GoldenHour, Sunshower, CatParade, ButterflyBloom or RainbowRain."
	end
	return key .. " is running for everyone in this server."
end

commands.SkipTutorial = function(player)
	local data = _G.PlayerData.GetData(player)
	data.tutorial = data.tutorial or {}
	data.tutorial.completed = true
	data.tutorial.skipped = true
	local step = Remotes:FindFirstChild("TutorialStep")
	if step then
		step:FireClient(player, { action = "complete", skipped = true, totalSteps = 14 })
	end
	return "Tutorial marked complete."
end

-- Tool testing: put every tool back to tier 0 and hand back exactly what was
-- spent getting there, worked out from the tiers rather than from a record, so
-- it is right however the tiers were reached.
commands.ResetTools = function(player)
	local ToolUpgradeConfig = require(ServerStorage:WaitForChild("ToolUpgradeConfig"))
	local data = _G.PlayerData.GetData(player)
	local back = 0
	for _, track in ipairs(ToolUpgradeConfig.Tracks) do
		local tier = ToolUpgradeConfig.Tier(data, track.id)
		for index = 1, tier do
			back = back + (track.costs[index] or 0)
		end
	end
	data.toolUpgrades = {}
	if back > 0 then
		_G.PlayerData.AddCurrency(player, "dewdrops", back)
	end
	if _G.RefillWateringCan then
		pcall(_G.RefillWateringCan, player)
	end
	if _G.PushToolUpgrades then
		pcall(_G.PushToolUpgrades, player)
	end
	return "Tools back to tier 0, " .. back .. " Dewdrops returned."
end

-- Tutorial testing: run the onboarding again from the first step, then put
-- your own progress back. The saved copy goes into the save itself rather
-- than into a variable, because a Studio restart in the middle of a replay
-- would otherwise lose it, and the next Replay would then "back up" the
-- replayed state over the real one.
local REPLAY_KEY = "replayBackup"

commands.ReplayTutorial = function(player)
	local data = _G.PlayerData.GetData(player)
	data.tutorial = data.tutorial or {}
	if data.tutorial[REPLAY_KEY] == nil then
		local copy = {}
		for key, value in pairs(data.tutorial) do
			if key ~= REPLAY_KEY then
				copy[key] = value
			end
		end
		data.tutorial[REPLAY_KEY] = copy
	end
	local backup = data.tutorial[REPLAY_KEY]
	data.tutorial = {
		currentStep = 1,
		completed = false,
		stepStartedAt = os.time(),
		[REPLAY_KEY] = backup,
	}
	if _G.ShowTutorialStep then
		_G.ShowTutorialStep(player)
	end
	return "Tutorial restarted at step 1. Run End replay to put your progress back."
end

commands.EndReplay = function(player)
	local data = _G.PlayerData.GetData(player)
	local backup = data.tutorial and data.tutorial[REPLAY_KEY]
	if type(backup) ~= "table" then
		return "Nothing saved. You were not in a replay."
	end
	data.tutorial = backup
	data.tutorial[REPLAY_KEY] = nil
	local step = Remotes:FindFirstChild("TutorialStep")
	if step and data.tutorial.completed then
		step:FireClient(player, { action = "complete", skipped = true, totalSteps = 14 })
	elseif _G.ShowTutorialStep then
		_G.ShowTutorialStep(player)
	end
	return "Your tutorial progress is back where it was."
end

-- Home testing: grow the cottage one level without paying, or shrink it back
commands.HomeUp = function(player)
	local data = _G.PlayerData.GetData(player)
	local level = (data.home and data.home.level or 1) + 1
	if _G.SetHomeLevel and _G.SetHomeLevel(player, level) then
		return "Home level is now " .. data.home.level .. "."
	end
	return "Home system is not ready."
end
commands.HomeReset = function(player)
	if _G.SetHomeLevel and _G.SetHomeLevel(player, 1) then
		_G.PlayerData.GetData(player).home.trophies = {}
		_G.SetHomeLevel(player, 1)
		return "Home reset to the cozy cottage."
	end
	return "Home system is not ready."
end
-- Marks every achievement as earned (no rewards) so every trophy can be tried
commands.Trophies = function(player)
	local data = _G.PlayerData.GetData(player)
	data.achievements = data.achievements or { unlocked = {}, stats = {} }
	data.achievements.unlocked = data.achievements.unlocked or {}
	local database = require(game:GetService("ServerStorage"):WaitForChild("AchievementDatabase"))
	for _, achievement in ipairs(database.Achievements) do
		data.achievements.unlocked[achievement.id] = true
	end
	return "Every trophy is unlocked."
end

-- Sets the unlocked list to exactly what the player's stats support: anything
-- the stats have earned is unlocked, anything they have not is locked again.
--
-- Trophies unlocks the lot, which is what you want when you are looking at the
-- hall, and nothing in the game puts it back. This is how you put it back. It
-- is also the repair for a retuned target: move an achievement from 100 to 250
-- and the players already past 100 keep it, which is right, but a test account
-- that was handed it does not.
commands.RebuildTrophies = function(player)
	local data = _G.PlayerData.GetData(player)
	data.achievements = data.achievements or { unlocked = {}, stats = {} }
	local stats = data.achievements.stats or {}
	local database = require(game:GetService("ServerStorage"):WaitForChild("AchievementDatabase"))
	local rebuilt, kept, cleared = {}, 0, 0
	for _, achievement in ipairs(database.Achievements) do
		local earned = (stats[achievement.trackStat] or 0) >= achievement.target
		if earned then
			rebuilt[achievement.id] = true
			kept = kept + 1
		elseif data.achievements.unlocked[achievement.id] then
			cleared = cleared + 1
		end
	end
	data.achievements.unlocked = rebuilt
	-- Any trophy on display that is no longer earned has to come off the shelf
	local offShelf = 0
	local home = data.home
	if home and type(home.trophies) == "table" then
		for slotKey, achievementId in pairs(home.trophies) do
			if not rebuilt[achievementId] then
				home.trophies[slotKey] = nil
				offShelf = offShelf + 1
			end
		end
	end
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end
	return ("%d trophies earned, %d locked again, %d taken off the shelf."):format(kept, cleared, offShelf)
end

-- Takes every trophy off the shelves without touching what is unlocked, for
-- when you want to lay the hall out again from scratch.
commands.ClearShelves = function(player)
	local data = _G.PlayerData.GetData(player)
	local home = data.home
	local taken = 0
	if home and type(home.trophies) == "table" then
		for slotKey in pairs(home.trophies) do
			home.trophies[slotKey] = nil
			taken = taken + 1
		end
	end
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end
	return ("%d trophies put away."):format(taken)
end

commands.Day = function()
	if _G.AdminSetDayFraction then
		_G.AdminSetDayFraction(0.2)
	end
	return "Set to midday."
end
commands.Dusk = function()
	if _G.AdminSetDayFraction then
		_G.AdminSetDayFraction(0.46)
	end
	return "Set to dusk."
end
commands.Night = function()
	if _G.AdminSetDayFraction then
		_G.AdminSetDayFraction(0.7)
	end
	return "Set to night."
end

for _, weather in ipairs({ "Sunny", "Rain", "Storm", "Snow", "Fog", "Wind", "Overcast" }) do
	commands["Weather" .. weather] = function()
		if _G.AdminSetWeather and _G.AdminSetWeather(weather) then
			return "Weather set to " .. weather .. "."
		end
		return "Could not set the weather."
	end
end

commands.Everything = function(player)
	for _, name in ipairs({ "Petals", "Seeds", "Flowers", "Cats", "Butterflies", "Decor", "Land", "SkipTutorial" }) do
		commands[name](player)
	end
	return "Done: currency, every seed, flower, cat, butterfly and decoration, all land, tutorial skipped."
end

AdminCommand.OnServerInvoke = function(player, name, argument)
	if name == "IsAdmin" then
		return { admin = isAdmin(player) }
	end
	if not isAdmin(player) then
		return { success = false, message = "Not allowed." }
	end
	local command = type(name) == "string" and commands[name]
	if not command then
		return { success = false, message = "Unknown command." }
	end
	if not (_G.PlayerData and _G.PlayerData.GetData(player)) then
		return { success = false, message = "Your data is still loading." }
	end
	local ok, result = pcall(command, player, argument)
	if not ok then
		warn("[Admin] " .. tostring(name) .. " failed: " .. tostring(result))
		return { success = false, message = "That command hit an error. See the output log." }
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("AdminCommand", player, { command = name })
	end
	return { success = true, message = result }
end

print("[AdminSystem] Ready")
