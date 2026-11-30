-- ButterflyDatabase.lua (ModuleScript in ServerStorage)
-- Complete butterfly catalog for Wildbloom: 22 butterflies across 6 rarity tiers

local ButterflyDatabase = {}

ButterflyDatabase.Butterflies = {
	-- ============ COMMON (6 butterflies) ============
	{
		id = "cabbage_white",
		name = "Cabbage White",
		rarity = "Common",
		attractedByFlowers = { "daisy", "buttercup", "clover" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Small and plain, but cheerful. The most common garden visitor.",
		wingColor = Color3.fromRGB(240, 245, 230),
		wingPattern = "Solid",
		catchDifficulty = 5.0,
	},
	{
		id = "painted_lady",
		name = "Painted Lady",
		rarity = "Common",
		attractedByFlowers = { "daisy", "poppy", "marigold" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Orange and black patterning. Travels incredible distances.",
		wingColor = Color3.fromRGB(230, 150, 80),
		wingPattern = "Spotted",
		catchDifficulty = 5.0,
	},
	{
		id = "monarch",
		name = "Monarch",
		rarity = "Common",
		attractedByFlowers = { "poppy", "marigold" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Iconic orange wings with bold black veins. A true classic.",
		wingColor = Color3.fromRGB(240, 140, 30),
		wingPattern = "Striped",
		catchDifficulty = 5.0,
	},
	{
		id = "clouded_yellow",
		name = "Clouded Yellow",
		rarity = "Common",
		attractedByFlowers = { "dandelion", "buttercup" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Bright yellow with a dusting of soft green edges.",
		wingColor = Color3.fromRGB(240, 220, 80),
		wingPattern = "Gradient",
		catchDifficulty = 5.0,
	},
	{
		id = "red_admiral",
		name = "Red Admiral",
		rarity = "Common",
		attractedByFlowers = { "bluebell", "violet" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Dark wings crossed with striking red bands.",
		wingColor = Color3.fromRGB(180, 40, 40),
		wingPattern = "Striped",
		catchDifficulty = 5.0,
	},
	{
		id = "meadow_brown",
		name = "Meadow Brown",
		rarity = "Common",
		attractedByFlowers = { "clover", "violet", "dandelion" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Soft brown wings with tiny eyespots. Blends into meadow grass.",
		wingColor = Color3.fromRGB(160, 120, 80),
		wingPattern = "Spotted",
		catchDifficulty = 5.0,
	},

	-- ============ UNCOMMON (4 butterflies) ============
	{
		id = "swallowtail",
		name = "Swallowtail",
		rarity = "Uncommon",
		attractedByFlowers = { "tulip", "snapdragon" },
		weatherCondition = nil,
		seasonCondition = "Spring",
		description = "Elegant tail-like extensions on the hindwings. A spring favorite.",
		wingColor = Color3.fromRGB(250, 240, 120),
		wingPattern = "Striped",
		catchDifficulty = 4.0,
	},
	{
		id = "blue_morpho",
		name = "Blue Morpho",
		rarity = "Uncommon",
		attractedByFlowers = { "iris", "zinnia" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Brilliant iridescent blue that flashes when it flies.",
		wingColor = Color3.fromRGB(50, 120, 230),
		wingPattern = "Iridescent",
		catchDifficulty = 4.0,
	},
	{
		id = "peacock",
		name = "Peacock Butterfly",
		rarity = "Uncommon",
		attractedByFlowers = { "lavender", "peony" },
		weatherCondition = nil,
		seasonCondition = "Summer",
		description = "Large eyespots mimic an owl's gaze to scare off predators.",
		wingColor = Color3.fromRGB(160, 50, 60),
		wingPattern = "Spotted",
		catchDifficulty = 4.0,
	},
	{
		id = "comma",
		name = "Comma Butterfly",
		rarity = "Uncommon",
		attractedByFlowers = { "peony", "zinnia" },
		weatherCondition = nil,
		seasonCondition = "Autumn",
		description = "Ragged wing edges look like a dried leaf. Perfect camouflage.",
		wingColor = Color3.fromRGB(200, 130, 50),
		wingPattern = "Spotted",
		catchDifficulty = 4.0,
	},

	-- ============ RARE (4 butterflies) ============
	{
		id = "glasswing",
		name = "Glasswing",
		rarity = "Rare",
		attractedByFlowers = { "orchid", "camellia" },
		weatherCondition = "Rain",
		seasonCondition = nil,
		description = "Transparent wings that seem to disappear. Like living stained glass.",
		wingColor = Color3.fromRGB(220, 240, 255),
		wingPattern = "Gradient",
		catchDifficulty = 3.0,
	},
	{
		id = "birdwing",
		name = "Birdwing",
		rarity = "Rare",
		attractedByFlowers = { "lily", "gardenia" },
		weatherCondition = "Sunny",
		seasonCondition = nil,
		description = "One of the largest butterflies. Wings span wider than your hand.",
		wingColor = Color3.fromRGB(50, 180, 80),
		wingPattern = "Gradient",
		catchDifficulty = 3.0,
	},
	{
		id = "purple_emperor",
		name = "Purple Emperor",
		rarity = "Rare",
		attractedByFlowers = { "gardenia", "camellia" },
		weatherCondition = nil,
		seasonCondition = "Summer",
		description = "Deep purple sheen visible only at certain angles. Regal.",
		wingColor = Color3.fromRGB(100, 50, 160),
		wingPattern = "Iridescent",
		catchDifficulty = 3.0,
	},
	{
		id = "atlas_moth",
		name = "Atlas Moth",
		rarity = "Rare",
		attractedByFlowers = { "jasmine", "orchid" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Enormous wings with snake-head patterns at the tips. Impressive.",
		wingColor = Color3.fromRGB(180, 100, 60),
		wingPattern = "Spotted",
		catchDifficulty = 3.0,
	},

	-- ============ EPIC (3 butterflies) ============
	{
		id = "luna_moth",
		name = "Luna Moth",
		rarity = "Epic",
		attractedByFlowers = { "lotus", "passionflower" },
		weatherCondition = nil,
		seasonCondition = "Spring",
		description = "Pale green with long, trailing tails. Only flies at night.",
		wingColor = Color3.fromRGB(180, 240, 200),
		wingPattern = "Gradient",
		catchDifficulty = 2.5,
	},
	{
		id = "sunset_moth",
		name = "Sunset Moth",
		rarity = "Epic",
		attractedByFlowers = { "bird_of_paradise", "protea" },
		weatherCondition = "Sunny",
		seasonCondition = "Summer",
		description = "Every color of a sunset painted across its wings.",
		wingColor = Color3.fromRGB(255, 100, 60),
		wingPattern = "Iridescent",
		catchDifficulty = 2.5,
	},
	{
		id = "emerald_swallowtail",
		name = "Emerald Swallowtail",
		rarity = "Epic",
		attractedByFlowers = { "protea", "passionflower" },
		weatherCondition = nil,
		seasonCondition = nil,
		description = "Bands of brilliant emerald green across jet-black wings.",
		wingColor = Color3.fromRGB(30, 200, 100),
		wingPattern = "Striped",
		catchDifficulty = 2.5,
	},

	-- ============ LEGENDARY (2 butterflies) ============
	{
		id = "ghost_moth",
		name = "Ghost Moth",
		rarity = "Legendary",
		attractedByFlowers = { "moonflower", "ghost_orchid" },
		weatherCondition = "Fog",
		seasonCondition = nil,
		description = "Nearly invisible white wings that glow faintly. Appears only in fog after dark.",
		wingColor = Color3.fromRGB(240, 245, 255),
		wingPattern = "Solid",
		catchDifficulty = 2.0,
	},
	{
		id = "diamond_blue",
		name = "Diamond Blue",
		rarity = "Legendary",
		attractedByFlowers = { "fire_lily", "crystal_rose" },
		weatherCondition = "Snow",
		seasonCondition = "Winter",
		description = "Tiny wings that sparkle like frozen diamonds. Only braves the cold.",
		wingColor = Color3.fromRGB(150, 200, 255),
		wingPattern = "Iridescent",
		catchDifficulty = 2.0,
	},

	-- ============ MYTHIC (2 butterflies) ============
	{
		id = "prismatic_wing",
		name = "Prismatic Wing",
		rarity = "Mythic",
		attractedByFlowers = { "crystal_rose", "aurora_bloom" },
		weatherCondition = "SpecialEvent",
		seasonCondition = nil,
		description = "Wings split light into rainbows. Leaves a prismatic trail as it flies.",
		wingColor = Color3.fromRGB(255, 200, 255),
		wingPattern = "Iridescent",
		catchDifficulty = 1.5,
	},
	{
		id = "starlight_flutter",
		name = "Starlight Flutter",
		rarity = "Mythic",
		attractedByFlowers = { "aurora_bloom", "moonflower" },
		weatherCondition = "Clear",
		seasonCondition = nil,
		description = "Wings dotted with tiny points of light, like a piece of the night sky come alive.",
		wingColor = Color3.fromRGB(30, 20, 80),
		wingPattern = "Spotted",
		catchDifficulty = 1.5,
	},
}

-- Helper: get a butterfly by ID
function ButterflyDatabase.GetById(id: string)
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		if butterfly.id == id then
			return butterfly
		end
	end
	return nil
end

-- Helper: get all butterflies of a specific rarity
function ButterflyDatabase.GetByRarity(rarity: string)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		if butterfly.rarity == rarity then
			table.insert(results, butterfly)
		end
	end
	return results
end

-- Helper: find butterflies attracted by a specific flower
function ButterflyDatabase.GetAttractedBy(flowerId: string)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		for _, attractFlower in ipairs(butterfly.attractedByFlowers) do
			if attractFlower == flowerId then
				table.insert(results, butterfly)
				break
			end
		end
	end
	return results
end

-- Helper: find butterflies that match current weather and season
function ButterflyDatabase.GetAvailableNow(currentWeather: string, currentSeason: string)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		local weatherOk = (butterfly.weatherCondition == nil) or (butterfly.weatherCondition == currentWeather)
		local seasonOk = (butterfly.seasonCondition == nil) or (butterfly.seasonCondition == currentSeason)
		if weatherOk and seasonOk then
			table.insert(results, butterfly)
		end
	end
	return results
end

-- Helper: total butterfly count
function ButterflyDatabase.GetTotalCount(): number
	return #ButterflyDatabase.Butterflies
end

return ButterflyDatabase
