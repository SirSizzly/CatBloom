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

print("[CollectionBookService] Ready")
