-- SharedTypes.lua (ModuleScript in ReplicatedStorage)
-- Type definitions and constants shared between server and client for CatBloom

local SharedTypes = {}

-- Currency names
SharedTypes.Currency = {
	PETALS = "petals",
	DEWDROPS = "dewdrops",
}

-- Rarity tier names (order matters for comparison)
SharedTypes.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
SharedTypes.RarityOrder = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
}

-- Rarity display colors
SharedTypes.RarityColors = {
	Common = Color3.fromRGB(255, 255, 255),
	Uncommon = Color3.fromRGB(127, 217, 127),
	Rare = Color3.fromRGB(127, 179, 217),
	Epic = Color3.fromRGB(199, 127, 217),
	Legendary = Color3.fromRGB(245, 166, 35),
	Mythic = Color3.fromRGB(255, 127, 179),
}

-- Growth stages for flowers
SharedTypes.GrowthStages = {
	SEED = "Seed",
	SPROUT = "Sprout",
	BUDDING = "Budding",
	BLOOMING = "Blooming",
	HARVESTABLE = "Harvestable",
}

SharedTypes.GrowthStageOrder = {
	Seed = 0,
	Sprout = 0.25,
	Budding = 0.50,
	Blooming = 0.75,
	Harvestable = 1.0,
}

-- Weather types
SharedTypes.WeatherTypes = {
	SUNNY = "Sunny",
	RAIN = "Rain",
	OVERCAST = "Overcast",
	WIND = "Wind",
	SNOW = "Snow",
	FOG = "Fog",
}

-- Time of day periods
SharedTypes.TimePeriods = {
	DAWN = "Dawn",
	DAY = "Day",
	DUSK = "Dusk",
	NIGHT = "Night",
}

-- Seasons
SharedTypes.Seasons = {
	SPRING = "Spring",
	SUMMER = "Summer",
	AUTUMN = "Autumn",
	WINTER = "Winter",
}

-- Biome types for flowers
SharedTypes.Biomes = {
	MEADOW = "Meadow",
	FOREST = "Forest",
	TROPICAL = "Tropical",
	DESERT = "Desert",
	ARCTIC = "Arctic",
	ENCHANTED = "Enchanted",
}

-- Cat personality traits
SharedTypes.CatPersonalities = {
	"Playful", "Lazy", "Curious", "Shy", "Bold", "Mischievous",
}

-- Cat passive bonus types
SharedTypes.CatBonusTypes = {
	GROWTH_SPEED = "growthSpeed",
	LUCK = "luck",
	SEED_BONUS = "seedBonus",
	SELL_BONUS = "sellBonus",
	HARVEST_BONUS = "harvestBonus",
}

-- Butterfly wing patterns
SharedTypes.WingPatterns = {
	"Solid", "Spotted", "Striped", "Gradient", "Iridescent",
}

-- Museum wing names
SharedTypes.MuseumWings = {
	BOTANICAL_HALL = "BotanicalHall",
	CAT_LOUNGE = "CatLounge",
	BUTTERFLY_CONSERVATORY = "ButterflyConservatory",
	SEASONAL_GALLERY = "SeasonalGallery",
}

-- Decoration categories
SharedTypes.DecorationCategories = {
	"Fences", "Paths", "Seating", "Lighting", "WaterFeatures",
	"Statues", "Planters", "Arches", "Signs", "CatComforts",
}

-- Rebirth tier names
SharedTypes.RebirthTiers = {
	{ name = "None", minRebirths = 0 },
	{ name = "Seedling", minRebirths = 1 },
	{ name = "Sprout", minRebirths = 2 },
	{ name = "Gardener", minRebirths = 4 },
	{ name = "Botanist", minRebirths = 7 },
	{ name = "Master Curator", minRebirths = 11 },
}

-- Inventory categories
SharedTypes.InventoryCategories = {
	"flowers", "cats", "butterflies", "seeds", "cosmetics", "decorations",
}

-- Achievement categories
SharedTypes.AchievementCategories = {
	"Garden", "Collection", "Museum", "Social", "Mastery", "Dedication",
}

-- Trade status values
SharedTypes.TradeStatus = {
	PENDING = "Pending",
	ACCEPTED = "Accepted",
	DECLINED = "Declined",
	CANCELLED = "Cancelled",
	COMPLETED = "Completed",
}

-- Game pass IDs (replace with real IDs from Roblox Creator Dashboard)
SharedTypes.GamePassIds = {
	ExpandedGarden = 0001,
	BountifulHarvest = 0002,
	ExtraCatSlots = 0003,
	MuseumExpansion = 0004,
	VIPBundle = 0005,
	DoubleLuck = 0006,
}

-- Developer product IDs (replace with real IDs)
SharedTypes.DevProductIds = {
	SmallSeedPack = 0101,
	LargeSeedPack = 0102,
	CosmeticBundle = 0103,
	MuseumTheme = 0104,
	Dewdrops50 = 0105,
	Dewdrops200 = 0106,
	Dewdrops500 = 0107,
}

-- UI color palette (shared so all UIs use the same colors)
SharedTypes.UIColors = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	progressBg = Color3.fromRGB(230, 225, 215),
	progressFill = Color3.fromRGB(160, 210, 140),
	weeklyAccent = Color3.fromRGB(200, 170, 230),
	weeklyFill = Color3.fromRGB(180, 150, 210),
	streakGold = Color3.fromRGB(240, 200, 80),
	claimButton = Color3.fromRGB(140, 200, 120),
	completed = Color3.fromRGB(200, 230, 180),
	danger = Color3.fromRGB(220, 120, 120),
	overlay = Color3.fromRGB(0, 0, 0),
}

-- Helper: compare rarities (returns true if a >= b)
function SharedTypes.IsRarityAtLeast(rarity, minRarity)
	local a = SharedTypes.RarityOrder[rarity] or 0
	local b = SharedTypes.RarityOrder[minRarity] or 0
	return a >= b
end

-- Helper: get growth stage from percentage
function SharedTypes.GetGrowthStage(percent)
	if percent >= 1.0 then
		return SharedTypes.GrowthStages.HARVESTABLE
	elseif percent >= 0.75 then
		return SharedTypes.GrowthStages.BLOOMING
	elseif percent >= 0.50 then
		return SharedTypes.GrowthStages.BUDDING
	elseif percent >= 0.25 then
		return SharedTypes.GrowthStages.SPROUT
	else
		return SharedTypes.GrowthStages.SEED
	end
end

-- Helper: get rebirth tier from count
function SharedTypes.GetRebirthTier(rebirthCount)
	local tier = SharedTypes.RebirthTiers[1]
	for _, t in ipairs(SharedTypes.RebirthTiers) do
		if rebirthCount >= t.minRebirths then
			tier = t
		end
	end
	return tier.name
end

return SharedTypes
