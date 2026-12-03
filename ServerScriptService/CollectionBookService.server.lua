-- CollectionBookService.server.lua (ServerScriptService)
-- Sends a player their Collection Book: every flower, cat and butterfly, and
-- which ones they have discovered. Undiscovered entries carry only their
-- rarity, so the book shows a silhouette without spoiling the name.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetCollectionBook = Remotes:FindFirstChild("GetCollectionBook")
if not GetCollectionBook then
	GetCollectionBook = Instance.new("RemoteFunction")
	GetCollectionBook.Name = "GetCollectionBook"
	GetCollectionBook.Parent = Remotes
end

local RARITY_ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }

local SOURCES = {
	{ page = "flowers", items = FlowerDatabase.GetAll(), key = "discoveredFlowers" },
	{ page = "cats", items = CatDatabase.GetAll(), key = "discoveredCats" },
	{ page = "butterflies", items = ButterflyDatabase.GetAll(), key = "discoveredButterflies" },
}

local function toSet(list)
	local set = {}
	for key, value in pairs(list or {}) do
		-- Discoveries are stored as a list of IDs. Accept a set as well.
		if type(value) == "string" then
			set[value] = true
		elseif value == true then
			set[key] = true
		end
	end
	return set
end

GetCollectionBook.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local collection = data and data.collection or {}
	local pages, discoveredCount, total = {}, 0, 0

	for _, source in ipairs(SOURCES) do
		local found = toSet(collection[source.key])
		local entries = {}
		for _, item in pairs(source.items) do
			if type(item) == "table" and item.id then
				total = total + 1
				local discovered = found[item.id] == true
				if discovered then
					discoveredCount = discoveredCount + 1
					table.insert(entries, {
						id = item.id, name = item.name, rarity = item.rarity,
						color = item.color, discovered = true,
					})
				else
					table.insert(entries, { id = item.id, rarity = item.rarity, discovered = false })
				end
			end
		end
		table.sort(entries, function(a, b)
			local ra, rb = RARITY_ORDER[a.rarity] or 0, RARITY_ORDER[b.rarity] or 0
			if ra ~= rb then
				return ra < rb
			end
			return a.id < b.id
		end)
		pages[source.page] = entries
	end

	-- The journal rides along as a count; the client holds the text
	local journalFound = data and data.journal and data.journal.pages or 0
	return { pages = pages, discovered = discoveredCount, total = total, journalFound = journalFound }
end

------------------------------------------------------------------------
-- Finishing a set
------------------------------------------------------------------------

-- Three achievements read setComplete_Common, setComplete_Rare and
-- setComplete_Mythic, and nothing in the game has ever written one, so
-- Common Ground, Rare Finds and Mythic Maven could never be earned.
--
-- Only the flower sets filtered by rarity are reported, because that is what
-- those three achievements describe ("Collect all Common flowers"); the cat
-- and butterfly sets share rarity names and would fire the wrong one.
--
-- Which sets a player has finished is kept on the save so a set announces
-- itself once and never again, and so somebody who finished one before this
-- existed gets it on their next discovery rather than every time.
--
-- The set's own reward is deliberately not granted here. The achievement
-- carries the same Petals and the same badge, so paying both would pay twice.
local CollectionBook = require(ReplicatedStorage:WaitForChild("CollectionBook"))

_G.CheckSetCompletion = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.collection then return end
	if not _G.AchievementCheck or not _G.AchievementCheck.Event then return end

	data.collection.setsCompleted = data.collection.setsCompleted or {}
	local done = data.collection.setsCompleted

	local discovered = {}
	for _, id in ipairs(data.collection.discoveredFlowers or {}) do
		discovered[id] = true
	end
	local allFlowers = FlowerDatabase.GetAll()

	for _, set in ipairs(CollectionBook.Sets) do
		if set.itemType == "flower" and set.filterKey == "rarity" and not done[set.id] then
			local progress = CollectionBook.CalculateSetProgress(discovered, allFlowers, set)
			if progress.isComplete then
				done[set.id] = true
				_G.AchievementCheck.Event(player, "setComplete_" .. tostring(set.filterValue))
			end
		end
	end
end

-- Checked on joining as well as on a discovery, because a player who finished
-- a set before this existed would otherwise have to discover something new to
-- be told, and somebody with every species discovered never will. Same
-- backfill as PlayerTitles, including the loop over players already in, since
-- in a Studio playtest the player joins before most server scripts have run.
local function watch(player)
	task.delay(6, function()
		if player.Parent then
			pcall(_G.CheckSetCompletion, player)
		end
	end)
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watch, player)
end

print("[CollectionBookService] Ready")
