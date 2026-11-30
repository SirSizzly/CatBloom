-- FlowerDatabase.lua (ModuleScript in ServerStorage)
-- Complete flower catalog for Wildbloom: 32 flowers across 6 rarity tiers

local FlowerDatabase = {}

FlowerDatabase.Flowers = {
	-- ============ COMMON (8 flowers) ============
	{
		id = "daisy",
		name = "Daisy",
		rarity = "Common",
		growthTime = 120,
		sellPrice = 10,
		bloomConditions = nil,
		catAttraction = { "tabby", "calico" },
		butterflyAttraction = { "cabbage_white", "painted_lady" },
		color = Color3.fromRGB(255, 255, 230),
		description = "A cheerful little flower that brightens any garden.",
		biome = "Meadow",
	},
	{
		id = "dandelion",
		name = "Dandelion",
		rarity = "Common",
		growthTime = 90,
		sellPrice = 8,
		bloomConditions = nil,
		catAttraction = { "ginger" },
		butterflyAttraction = { "clouded_yellow" },
		color = Color3.fromRGB(255, 220, 50),
		description = "Bright and sunny. Makes a wish when you blow the seeds.",
		biome = "Meadow",
	},
	{
		id = "clover",
		name = "Clover",
		rarity = "Common",
		growthTime = 150,
		sellPrice = 12,
		bloomConditions = nil,
		catAttraction = { "gray_shorthair" },
		butterflyAttraction = { "meadow_brown" },
		color = Color3.fromRGB(100, 180, 100),
		description = "Lucky if you find one with four leaves.",
		biome = "Meadow",
	},
	{
		id = "buttercup",
		name = "Buttercup",
		rarity = "Common",
		growthTime = 130,
		sellPrice = 10,
		bloomConditions = nil,
		catAttraction = { "tabby", "white_persian" },
		butterflyAttraction = { "cabbage_white" },
		color = Color3.fromRGB(255, 240, 80),
		description = "Hold it under your chin to see if you like butter.",
		biome = "Meadow",
	},
	{
		id = "bluebell",
		name = "Bluebell",
		rarity = "Common",
		growthTime = 180,
		sellPrice = 14,
		bloomConditions = nil,
		catAttraction = { "tuxedo" },
		butterflyAttraction = { "red_admiral" },
		color = Color3.fromRGB(100, 130, 220),
		description = "Delicate bell-shaped blooms that carpet forest floors.",
		biome = "Forest",
	},
	{
		id = "poppy",
		name = "Poppy",
		rarity = "Common",
		growthTime = 160,
		sellPrice = 12,
		bloomConditions = nil,
		catAttraction = { "ginger", "calico" },
		butterflyAttraction = { "painted_lady", "monarch" },
		color = Color3.fromRGB(230, 50, 50),
		description = "Vivid red petals that dance in the breeze.",
		biome = "Meadow",
	},
	{
		id = "marigold",
		name = "Marigold",
		rarity = "Common",
		growthTime = 200,
		sellPrice = 15,
		bloomConditions = nil,
		catAttraction = { "ginger" },
		butterflyAttraction = { "monarch" },
		color = Color3.fromRGB(240, 160, 30),
		description = "Warm golden blooms that smell like sunshine.",
		biome = "Meadow",
	},
	{
		id = "violet",
		name = "Violet",
		rarity = "Common",
		growthTime = 170,
		sellPrice = 13,
		bloomConditions = nil,
		catAttraction = { "gray_shorthair", "tuxedo" },
		butterflyAttraction = { "meadow_brown" },
		color = Color3.fromRGB(140, 100, 200),
		description = "Sweet and modest, a classic garden staple.",
		biome = "Forest",
	},

	-- ============ UNCOMMON (6 flowers) ============
	{
		id = "tulip",
		name = "Tulip",
		rarity = "Uncommon",
		growthTime = 360,
		sellPrice = 35,
		bloomConditions = nil,
		catAttraction = { "siamese", "ragdoll" },
		butterflyAttraction = { "swallowtail" },
		color = Color3.fromRGB(230, 80, 120),
		description = "Elegant cup-shaped petals in brilliant hues.",
		biome = "Meadow",
	},
	{
		id = "iris",
		name = "Iris",
		rarity = "Uncommon",
		growthTime = 420,
		sellPrice = 40,
		bloomConditions = nil,
		catAttraction = { "maine_coon" },
		butterflyAttraction = { "blue_morpho" },
		color = Color3.fromRGB(90, 70, 180),
		description = "Named after the goddess of rainbows.",
		biome = "Forest",
	},
	{
		id = "lavender",
		name = "Lavender",
		rarity = "Uncommon",
		growthTime = 480,
		sellPrice = 45,
		bloomConditions = nil,
		catAttraction = { "ragdoll", "siamese" },
		butterflyAttraction = { "peacock" },
		color = Color3.fromRGB(170, 140, 210),
		description = "Calming fragrance that makes cats sleepy.",
		biome = "Meadow",
	},
	{
		id = "peony",
		name = "Peony",
		rarity = "Uncommon",
		growthTime = 500,
		sellPrice = 50,
		bloomConditions = nil,
		catAttraction = { "bengal" },
		butterflyAttraction = { "comma" },
		color = Color3.fromRGB(240, 180, 200),
		description = "Lush, fluffy blooms like tiny clouds of petals.",
		biome = "Forest",
	},
	{
		id = "snapdragon",
		name = "Snapdragon",
		rarity = "Uncommon",
		growthTime = 380,
		sellPrice = 38,
		bloomConditions = nil,
		catAttraction = { "bengal", "maine_coon" },
		butterflyAttraction = { "swallowtail", "peacock" },
		color = Color3.fromRGB(220, 60, 90),
		description = "Squeeze the sides and the flower opens its mouth.",
		biome = "Desert",
	},
	{
		id = "zinnia",
		name = "Zinnia",
		rarity = "Uncommon",
		growthTime = 340,
		sellPrice = 35,
		bloomConditions = nil,
		catAttraction = { "siamese" },
		butterflyAttraction = { "blue_morpho", "comma" },
		color = Color3.fromRGB(255, 100, 50),
		description = "Bold, layered petals in fiery tones.",
		biome = "Tropical",
	},

	-- ============ RARE (5 flowers) ============
	{
		id = "orchid",
		name = "Orchid",
		rarity = "Rare",
		growthTime = 720,
		sellPrice = 120,
		bloomConditions = { weather = "Rain" },
		catAttraction = { "scottish_fold", "russian_blue" },
		butterflyAttraction = { "glasswing" },
		color = Color3.fromRGB(200, 100, 220),
		description = "Exotic and elegant. Loves humidity and gentle rain.",
		biome = "Tropical",
	},
	{
		id = "lily",
		name = "Lily",
		rarity = "Rare",
		growthTime = 800,
		sellPrice = 130,
		bloomConditions = nil,
		catAttraction = { "abyssinian" },
		butterflyAttraction = { "birdwing" },
		color = Color3.fromRGB(255, 240, 240),
		description = "Pure and graceful with a sweet, heady fragrance.",
		biome = "Forest",
	},
	{
		id = "gardenia",
		name = "Gardenia",
		rarity = "Rare",
		growthTime = 900,
		sellPrice = 150,
		bloomConditions = { weather = "Sunny" },
		catAttraction = { "munchkin", "scottish_fold" },
		butterflyAttraction = { "purple_emperor" },
		color = Color3.fromRGB(255, 255, 240),
		description = "Creamy white petals with the most intoxicating scent.",
		biome = "Tropical",
	},
	{
		id = "jasmine",
		name = "Jasmine",
		rarity = "Rare",
		growthTime = 850,
		sellPrice = 140,
		bloomConditions = { timeOfDay = "Night" },
		catAttraction = { "russian_blue" },
		butterflyAttraction = { "atlas_moth" },
		color = Color3.fromRGB(255, 255, 220),
		description = "Opens its petals at dusk, filling the air with sweetness.",
		biome = "Tropical",
	},
	{
		id = "camellia",
		name = "Camellia",
		rarity = "Rare",
		growthTime = 1000,
		sellPrice = 160,
		bloomConditions = nil,
		catAttraction = { "abyssinian", "munchkin" },
		butterflyAttraction = { "glasswing", "purple_emperor" },
		color = Color3.fromRGB(220, 60, 80),
		description = "Perfectly symmetrical petals, like a living sculpture.",
		biome = "Forest",
	},

	-- ============ EPIC (4 flowers) ============
	{
		id = "lotus",
		name = "Lotus",
		rarity = "Epic",
		growthTime = 1500,
		sellPrice = 400,
		bloomConditions = { weather = "Rain" },
		catAttraction = { "sphinx", "turkish_van" },
		butterflyAttraction = { "luna_moth" },
		color = Color3.fromRGB(240, 180, 210),
		description = "Rises from still water, a symbol of purity and peace.",
		biome = "Tropical",
	},
	{
		id = "bird_of_paradise",
		name = "Bird of Paradise",
		rarity = "Epic",
		growthTime = 1800,
		sellPrice = 450,
		bloomConditions = { weather = "Sunny" },
		catAttraction = { "savannah" },
		butterflyAttraction = { "sunset_moth" },
		color = Color3.fromRGB(255, 130, 30),
		description = "Looks like a tropical bird mid-flight. Stunning.",
		biome = "Tropical",
	},
	{
		id = "protea",
		name = "Protea",
		rarity = "Epic",
		growthTime = 2000,
		sellPrice = 500,
		bloomConditions = { weather = "Sunny", timeOfDay = "Day" },
		catAttraction = { "turkish_van", "sphinx" },
		butterflyAttraction = { "emerald_swallowtail" },
		color = Color3.fromRGB(200, 80, 100),
		description = "Ancient and dramatic. A flower fit for royalty.",
		biome = "Desert",
	},
	{
		id = "passionflower",
		name = "Passionflower",
		rarity = "Epic",
		growthTime = 2200,
		sellPrice = 550,
		bloomConditions = { weather = "Overcast" },
		catAttraction = { "savannah" },
		butterflyAttraction = { "luna_moth", "emerald_swallowtail" },
		color = Color3.fromRGB(130, 80, 200),
		description = "Intricate, alien-looking blooms that captivate all who see them.",
		biome = "Tropical",
	},

	-- ============ LEGENDARY (3 flowers) ============
	{
		id = "moonflower",
		name = "Moonflower",
		rarity = "Legendary",
		growthTime = 3600,
		sellPrice = 1500,
		bloomConditions = { timeOfDay = "Night" },
		catAttraction = { "snow_leopard_cat" },
		butterflyAttraction = { "ghost_moth" },
		color = Color3.fromRGB(220, 230, 255),
		description = "Unfurls only under moonlight, glowing faintly in the dark.",
		biome = "Enchanted",
	},
	{
		id = "ghost_orchid",
		name = "Ghost Orchid",
		rarity = "Legendary",
		growthTime = 4200,
		sellPrice = 1800,
		bloomConditions = { weather = "Fog" },
		catAttraction = { "golden_british" },
		butterflyAttraction = { "ghost_moth" },
		color = Color3.fromRGB(240, 250, 255),
		description = "Nearly translucent petals that appear to float in mid-air.",
		biome = "Enchanted",
	},
	{
		id = "fire_lily",
		name = "Fire Lily",
		rarity = "Legendary",
		growthTime = 4800,
		sellPrice = 2000,
		bloomConditions = { weather = "Sunny", timeOfDay = "Day" },
		catAttraction = { "snow_leopard_cat", "golden_british" },
		butterflyAttraction = { "diamond_blue" },
		color = Color3.fromRGB(255, 80, 20),
		description = "Blazing orange petals that shimmer with heat. Warm to the touch.",
		biome = "Desert",
	},

	-- ============ MYTHIC (2 flowers) ============
	{
		id = "crystal_rose",
		name = "Crystal Rose",
		rarity = "Mythic",
		growthTime = 6000,
		sellPrice = 5000,
		bloomConditions = { weather = "Snow", timeOfDay = "Night" },
		catAttraction = { "crystal_cat" },
		butterflyAttraction = { "prismatic_wing" },
		color = Color3.fromRGB(200, 230, 255),
		description = "Petals of living ice that never melt. Found only in the coldest, quietest nights.",
		biome = "Arctic",
	},
	{
		id = "aurora_bloom",
		name = "Aurora Bloom",
		rarity = "Mythic",
		growthTime = 7200,
		sellPrice = 8000,
		bloomConditions = { weather = "SpecialEvent" },
		catAttraction = { "aurora_cat" },
		butterflyAttraction = { "starlight_flutter" },
		color = Color3.fromRGB(100, 255, 200),
		description = "Shifts through every color of the northern lights. The rarest bloom in existence.",
		biome = "Enchanted",
	},
}

-- Hybridization recipes: combine two flowers for a chance at a rarer result
-- parent1 and parent2 are flower IDs, result is the output flower ID
-- probability is the chance of success (0.0 to 1.0); failure returns a random Common
FlowerDatabase.HybridRecipes = {
	-- Common + Common = Uncommon
	{ parent1 = "daisy", parent2 = "buttercup", result = "tulip", probability = 0.35 },
	{ parent1 = "poppy", parent2 = "marigold", result = "zinnia", probability = 0.30 },
	{ parent1 = "violet", parent2 = "bluebell", result = "iris", probability = 0.30 },
	{ parent1 = "clover", parent2 = "violet", result = "lavender", probability = 0.25 },
	{ parent1 = "dandelion", parent2 = "poppy", result = "snapdragon", probability = 0.25 },
	{ parent1 = "daisy", parent2 = "marigold", result = "peony", probability = 0.20 },

	-- Uncommon + Uncommon = Rare
	{ parent1 = "tulip", parent2 = "peony", result = "lily", probability = 0.20 },
	{ parent1 = "lavender", parent2 = "iris", result = "orchid", probability = 0.18 },
	{ parent1 = "zinnia", parent2 = "snapdragon", result = "camellia", probability = 0.15 },
	{ parent1 = "peony", parent2 = "lavender", result = "gardenia", probability = 0.15 },
	{ parent1 = "tulip", parent2 = "iris", result = "jasmine", probability = 0.15 },

	-- Rare + Rare = Epic
	{ parent1 = "orchid", parent2 = "lily", result = "lotus", probability = 0.12 },
	{ parent1 = "gardenia", parent2 = "jasmine", result = "passionflower", probability = 0.10 },
	{ parent1 = "camellia", parent2 = "orchid", result = "bird_of_paradise", probability = 0.10 },
	{ parent1 = "lily", parent2 = "camellia", result = "protea", probability = 0.08 },

	-- Epic + Epic = Legendary
	{ parent1 = "lotus", parent2 = "passionflower", result = "moonflower", probability = 0.05 },
	{ parent1 = "bird_of_paradise", parent2 = "protea", result = "fire_lily", probability = 0.04 },
	{ parent1 = "lotus", parent2 = "bird_of_paradise", result = "ghost_orchid", probability = 0.03 },

	-- Legendary + Legendary = Mythic
	{ parent1 = "moonflower", parent2 = "ghost_orchid", result = "crystal_rose", probability = 0.02 },
	{ parent1 = "fire_lily", parent2 = "moonflower", result = "aurora_bloom", probability = 0.01 },
}

-- Helper: get a flower by ID
function FlowerDatabase.GetById(id: string)
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.id == id then
			return flower
		end
	end
	return nil
end

-- Helper: get all flowers of a specific rarity
function FlowerDatabase.GetByRarity(rarity: string)
	local results = {}
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.rarity == rarity then
			table.insert(results, flower)
		end
	end
	return results
end

-- Helper: get all flowers in a biome
function FlowerDatabase.GetByBiome(biome: string)
	local results = {}
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.biome == biome then
			table.insert(results, flower)
		end
	end
	return results
end

-- Helper: find a hybrid recipe for two parent flowers (order does not matter)
function FlowerDatabase.FindHybridRecipe(flowerIdA: string, flowerIdB: string)
	for _, recipe in ipairs(FlowerDatabase.HybridRecipes) do
		if (recipe.parent1 == flowerIdA and recipe.parent2 == flowerIdB)
			or (recipe.parent1 == flowerIdB and recipe.parent2 == flowerIdA) then
			return recipe
		end
	end
	return nil
end

-- Helper: total flower count
function FlowerDatabase.GetTotalCount(): number
	return #FlowerDatabase.Flowers
end

return FlowerDatabase
