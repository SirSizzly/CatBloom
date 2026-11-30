-- CollectionBook.lua (ModuleScript in ReplicatedStorage)
-- Collection tracking system shared between server and client
-- Tracks discovered species, set completion, and progress toward rewards

local CollectionBook = {}

-- Set definitions: groups of items that earn a reward when fully collected
-- Each set has an id, display name, type (flower/cat/butterfly), filter criteria, and reward
CollectionBook.Sets = {
	-- Flower sets by rarity
	{
		id = "common_flowers",
		name = "Common Garden",
		description = "Collect all Common flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Common",
		reward = { petals = 500, cosmetic = "CommonSetBadge" },
	},
	{
		id = "uncommon_flowers",
		name = "Uncommon Blooms",
		description = "Collect all Uncommon flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Uncommon",
		reward = { petals = 1500, dewdrops = 10, cosmetic = "UncommonSetBadge" },
	},
	{
		id = "rare_flowers",
		name = "Rare Petals",
		description = "Collect all Rare flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Rare",
		reward = { petals = 3000, dewdrops = 25, cosmetic = "RareSetBadge" },
	},
	{
		id = "epic_flowers",
		name = "Epic Blossoms",
		description = "Collect all Epic flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Epic",
		reward = { petals = 6000, dewdrops = 50, cosmetic = "EpicSetBadge" },
	},
	{
		id = "legendary_flowers",
		name = "Legendary Flora",
		description = "Collect all Legendary flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Legendary",
		reward = { petals = 15000, dewdrops = 100, cosmetic = "LegendarySetBadge" },
	},
	{
		id = "mythic_flowers",
		name = "Mythic Garden",
		description = "Collect all Mythic flowers.",
		itemType = "flower",
		filterKey = "rarity",
		filterValue = "Mythic",
		reward = { petals = 50000, dewdrops = 250, cosmetic = "MythicAura" },
	},

	-- Flower sets by biome
	{
		id = "meadow_flowers",
		name = "Meadow Collection",
		description = "Collect all Meadow biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Meadow",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "MeadowFrame" },
	},
	{
		id = "forest_flowers",
		name = "Forest Collection",
		description = "Collect all Forest biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Forest",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "ForestFrame" },
	},
	{
		id = "tropical_flowers",
		name = "Tropical Collection",
		description = "Collect all Tropical biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Tropical",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "TropicalFrame" },
	},
	{
		id = "desert_flowers",
		name = "Desert Collection",
		description = "Collect all Desert biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Desert",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "DesertFrame" },
	},
	{
		id = "arctic_flowers",
		name = "Arctic Collection",
		description = "Collect all Arctic biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Arctic",
		reward = { petals = 2500, dewdrops = 20, cosmetic = "ArcticFrame" },
	},
	{
		id = "enchanted_flowers",
		name = "Enchanted Collection",
		description = "Collect all Enchanted biome flowers.",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Enchanted",
		reward = { petals = 5000, dewdrops = 40, cosmetic = "EnchantedFrame" },
	},

	-- Cat sets by rarity
	{
		id = "common_cats",
		name = "Neighborhood Cats",
		description = "Befriend all Common cats.",
		itemType = "cat",
		filterKey = "rarity",
		filterValue = "Common",
		reward = { petals = 500, cosmetic = "CatLoverBadge" },
	},
	{
		id = "rare_cats",
		name = "Special Felines",
		description = "Befriend all Rare cats.",
		itemType = "cat",
		filterKey = "rarity",
		filterValue = "Rare",
		reward = { petals = 3000, dewdrops = 25, cosmetic = "RareCatBadge" },
	},
	{
		id = "all_cats",
		name = "Complete Cat Collection",
		description = "Befriend every cat species.",
		itemType = "cat",
		filterKey = nil,
		filterValue = nil,
		reward = { petals = 25000, dewdrops = 150, cosmetic = "CatWhiskerMask" },
	},

	-- Butterfly sets by season
	{
		id = "spring_butterflies",
		name = "Spring Wings",
		description = "Catch all spring butterflies.",
		itemType = "butterfly",
		filterKey = "seasonCondition",
		filterValue = "Spring",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "SpringWings" },
	},
	{
		id = "summer_butterflies",
		name = "Summer Wings",
		description = "Catch all summer butterflies.",
		itemType = "butterfly",
		filterKey = "seasonCondition",
		filterValue = "Summer",
		reward = { petals = 2000, dewdrops = 15, cosmetic = "SummerWings" },
	},
	{
		id = "all_butterflies",
		name = "Complete Butterfly Collection",
		description = "Catch every butterfly species.",
		itemType = "butterfly",
		filterKey = nil,
		filterValue = nil,
		reward = { petals = 25000, dewdrops = 150, cosmetic = "ButterflyWings" },
	},

	-- Grand collections
	{
		id = "all_flowers",
		name = "Master Botanist",
		description = "Collect every flower species.",
		itemType = "flower",
		filterKey = nil,
		filterValue = nil,
		reward = { petals = 100000, dewdrops = 500, cosmetic = "BotanistLabCoat", title = "Master Botanist" },
	},
}

-- Page definitions for the collection book UI
CollectionBook.Pages = {
	{
		id = "flowers_meadow",
		name = "Meadow Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Meadow",
		icon = "Meadow",
	},
	{
		id = "flowers_forest",
		name = "Forest Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Forest",
		icon = "Forest",
	},
	{
		id = "flowers_tropical",
		name = "Tropical Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Tropical",
		icon = "Tropical",
	},
	{
		id = "flowers_desert",
		name = "Desert Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Desert",
		icon = "Desert",
	},
	{
		id = "flowers_arctic",
		name = "Arctic Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Arctic",
		icon = "Arctic",
	},
	{
		id = "flowers_enchanted",
		name = "Enchanted Flowers",
		itemType = "flower",
		filterKey = "biome",
		filterValue = "Enchanted",
		icon = "Enchanted",
	},
	{
		id = "cats_all",
		name = "Cat Collection",
		itemType = "cat",
		filterKey = nil,
		filterValue = nil,
		icon = "Cat",
	},
	{
		id = "butterflies_all",
		name = "Butterfly Collection",
		itemType = "butterfly",
		filterKey = nil,
		filterValue = nil,
		icon = "Butterfly",
	},
}

-- Calculate progress for a specific set given the player's discovered items
-- discoveredItems: table of item IDs the player has found (e.g. {daisy=true, tulip=true})
-- allItems: the full item database table (e.g. all flowers from FlowerDatabase)
-- set: one entry from CollectionBook.Sets
function CollectionBook.CalculateSetProgress(discoveredItems, allItems, set)
	local totalInSet = 0
	local discoveredInSet = 0

	for _, item in ipairs(allItems) do
		local matchesFilter = true
		if set.filterKey and set.filterValue then
			matchesFilter = (item[set.filterKey] == set.filterValue)
		end

		if matchesFilter then
			totalInSet = totalInSet + 1
			if discoveredItems[item.id] then
				discoveredInSet = discoveredInSet + 1
			end
		end
	end

	return {
		discovered = discoveredInSet,
		total = totalInSet,
		percent = totalInSet > 0 and (discoveredInSet / totalInSet) or 0,
		isComplete = discoveredInSet >= totalInSet and totalInSet > 0,
	}
end

-- Calculate overall collection progress across all types
function CollectionBook.CalculateOverallProgress(discoveredFlowers, discoveredCats, discoveredButterflies, flowerDB, catDB, butterflyDB)
	local totalItems = #flowerDB + #catDB + #butterflyDB
	local discoveredCount = 0

	for _, flower in ipairs(flowerDB) do
		if discoveredFlowers[flower.id] then
			discoveredCount = discoveredCount + 1
		end
	end

	for _, cat in ipairs(catDB) do
		if discoveredCats[cat.id] then
			discoveredCount = discoveredCount + 1
		end
	end

	for _, butterfly in ipairs(butterflyDB) do
		if discoveredButterflies[butterfly.id] then
			discoveredCount = discoveredCount + 1
		end
	end

	return {
		discovered = discoveredCount,
		total = totalItems,
		percent = totalItems > 0 and (discoveredCount / totalItems) or 0,
	}
end

-- Get items for a specific page, marking which are discovered
-- Returns list of {item, isDiscovered} sorted by rarity then name
function CollectionBook.GetPageItems(allItems, discoveredItems, page)
	local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
	local pageItems = {}

	for _, item in ipairs(allItems) do
		local matchesFilter = true
		if page.filterKey and page.filterValue then
			matchesFilter = (item[page.filterKey] == page.filterValue)
		end

		if matchesFilter then
			table.insert(pageItems, {
				item = item,
				isDiscovered = discoveredItems[item.id] == true,
			})
		end
	end

	-- Sort by rarity (common first) then by name
	table.sort(pageItems, function(a, b)
		local rarityA = rarityOrder[a.item.rarity] or 0
		local rarityB = rarityOrder[b.item.rarity] or 0
		if rarityA ~= rarityB then
			return rarityA < rarityB
		end
		return a.item.name < b.item.name
	end)

	return pageItems
end

-- Check which sets are newly completed given updated discovery data
-- previouslyCompleted: table of set IDs that were already complete
-- Returns list of newly completed set definitions
function CollectionBook.CheckNewCompletions(discoveredItems, allItems, previouslyCompleted)
	local newlyCompleted = {}

	for _, set in ipairs(CollectionBook.Sets) do
		if not previouslyCompleted[set.id] then
			local progress = CollectionBook.CalculateSetProgress(discoveredItems, allItems, set)
			if progress.isComplete then
				table.insert(newlyCompleted, set)
			end
		end
	end

	return newlyCompleted
end

return CollectionBook
