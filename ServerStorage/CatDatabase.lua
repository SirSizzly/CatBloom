-- CatDatabase.lua (ModuleScript in ServerStorage)
-- Complete cat catalog for Wildbloom: 22 cats across 6 rarity tiers

local CatDatabase = {}

CatDatabase.Cats = {
	-- ============ COMMON (6 cats) ============
	{
		id = "tabby",
		name = "Tabby",
		rarity = "Common",
		personalityTrait = "Playful",
		passiveBonus = { type = "growthSpeed", value = 0.02 },
		attractedByFlowers = { "daisy", "buttercup" },
		description = "Striped and spirited. Always chasing something.",
		variants = { "Orange Tabby", "Brown Tabby", "Silver Tabby" },
		friendshipLevels = {
			{ threshold = 10, reward = "Tabby Paw Print badge" },
			{ threshold = 25, reward = "+1% growth speed bonus" },
			{ threshold = 50, reward = "Tabby Hat cosmetic" },
			{ threshold = 100, reward = "Tabby follows you around the garden" },
		},
	},
	{
		id = "calico",
		name = "Calico",
		rarity = "Common",
		personalityTrait = "Curious",
		passiveBonus = { type = "luck", value = 0.01 },
		attractedByFlowers = { "daisy", "poppy" },
		description = "Patches of color and patches of attitude.",
		variants = { "Classic Calico", "Dilute Calico", "Tortoiseshell" },
		friendshipLevels = {
			{ threshold = 10, reward = "Calico Paw Print badge" },
			{ threshold = 25, reward = "+1% luck bonus" },
			{ threshold = 50, reward = "Calico Bow cosmetic" },
			{ threshold = 100, reward = "Calico follows you around the garden" },
		},
	},
	{
		id = "tuxedo",
		name = "Tuxedo",
		rarity = "Common",
		personalityTrait = "Bold",
		passiveBonus = { type = "sellBonus", value = 0.02 },
		attractedByFlowers = { "bluebell", "violet" },
		description = "Always dressed for the occasion. Very distinguished.",
		variants = { "Classic Tuxedo", "Van Pattern", "Locket" },
		friendshipLevels = {
			{ threshold = 10, reward = "Tuxedo Paw Print badge" },
			{ threshold = 25, reward = "+2% sell price bonus" },
			{ threshold = 50, reward = "Top Hat cosmetic" },
			{ threshold = 100, reward = "Tuxedo follows you around the garden" },
		},
	},
	{
		id = "ginger",
		name = "Ginger",
		rarity = "Common",
		personalityTrait = "Lazy",
		passiveBonus = { type = "seedBonus", value = 0.03 },
		attractedByFlowers = { "dandelion", "poppy", "marigold" },
		description = "Big, warm, and always napping in the sunniest spot.",
		variants = { "Light Ginger", "Deep Ginger", "Cream Ginger" },
		friendshipLevels = {
			{ threshold = 10, reward = "Ginger Paw Print badge" },
			{ threshold = 25, reward = "+3% seed bonus" },
			{ threshold = 50, reward = "Sunhat cosmetic" },
			{ threshold = 100, reward = "Ginger follows you around the garden" },
		},
	},
	{
		id = "gray_shorthair",
		name = "Gray Shorthair",
		rarity = "Common",
		personalityTrait = "Shy",
		passiveBonus = { type = "growthSpeed", value = 0.02 },
		attractedByFlowers = { "clover", "violet" },
		description = "Quiet and gentle. Needs time to warm up to you.",
		variants = { "Blue Gray", "Charcoal", "Silver Mist" },
		friendshipLevels = {
			{ threshold = 10, reward = "Gray Paw Print badge" },
			{ threshold = 25, reward = "+2% growth speed" },
			{ threshold = 50, reward = "Cozy Scarf cosmetic" },
			{ threshold = 100, reward = "Gray Shorthair follows you around the garden" },
		},
	},
	{
		id = "white_persian",
		name = "White Persian",
		rarity = "Common",
		personalityTrait = "Lazy",
		passiveBonus = { type = "harvestBonus", value = 0.02 },
		attractedByFlowers = { "buttercup" },
		description = "Fluffy, regal, and completely unbothered.",
		variants = { "Pure White", "Cream", "Silver Shaded" },
		friendshipLevels = {
			{ threshold = 10, reward = "Persian Paw Print badge" },
			{ threshold = 25, reward = "+2% harvest bonus" },
			{ threshold = 50, reward = "Tiara cosmetic" },
			{ threshold = 100, reward = "White Persian follows you around the garden" },
		},
	},

	-- ============ UNCOMMON (4 cats) ============
	{
		id = "siamese",
		name = "Siamese",
		rarity = "Uncommon",
		personalityTrait = "Curious",
		passiveBonus = { type = "luck", value = 0.03 },
		attractedByFlowers = { "tulip", "lavender", "zinnia" },
		description = "Vocal, smart, and always getting into things.",
		variants = { "Seal Point", "Blue Point", "Chocolate Point", "Lilac Point" },
		friendshipLevels = {
			{ threshold = 15, reward = "Siamese Paw Print badge" },
			{ threshold = 35, reward = "+3% luck bonus" },
			{ threshold = 60, reward = "Sapphire Collar cosmetic" },
			{ threshold = 120, reward = "Siamese follows you around the garden" },
		},
	},
	{
		id = "maine_coon",
		name = "Maine Coon",
		rarity = "Uncommon",
		personalityTrait = "Bold",
		passiveBonus = { type = "harvestBonus", value = 0.04 },
		attractedByFlowers = { "iris", "snapdragon" },
		description = "Huge, fluffy, and surprisingly gentle. The gentle giant.",
		variants = { "Brown Tabby", "Red", "Silver", "Black Smoke" },
		friendshipLevels = {
			{ threshold = 15, reward = "Maine Coon Paw Print badge" },
			{ threshold = 35, reward = "+4% harvest bonus" },
			{ threshold = 60, reward = "Viking Helmet cosmetic" },
			{ threshold = 120, reward = "Maine Coon follows you around the garden" },
		},
	},
	{
		id = "ragdoll",
		name = "Ragdoll",
		rarity = "Uncommon",
		personalityTrait = "Lazy",
		passiveBonus = { type = "growthSpeed", value = 0.04 },
		attractedByFlowers = { "tulip", "lavender" },
		description = "Goes completely limp when you pick them up. Total trust.",
		variants = { "Blue Bicolor", "Seal Bicolor", "Mitted", "Colorpoint" },
		friendshipLevels = {
			{ threshold = 15, reward = "Ragdoll Paw Print badge" },
			{ threshold = 35, reward = "+4% growth speed" },
			{ threshold = 60, reward = "Cloud Pillow cosmetic" },
			{ threshold = 120, reward = "Ragdoll follows you around the garden" },
		},
	},
	{
		id = "bengal",
		name = "Bengal",
		rarity = "Uncommon",
		personalityTrait = "Mischievous",
		passiveBonus = { type = "seedBonus", value = 0.05 },
		attractedByFlowers = { "peony", "snapdragon" },
		description = "Wild markings, wild energy. Keeps things interesting.",
		variants = { "Brown Spotted", "Snow Spotted", "Silver Spotted", "Charcoal" },
		friendshipLevels = {
			{ threshold = 15, reward = "Bengal Paw Print badge" },
			{ threshold = 35, reward = "+5% seed bonus" },
			{ threshold = 60, reward = "Leopard Print Bandana cosmetic" },
			{ threshold = 120, reward = "Bengal follows you around the garden" },
		},
	},

	-- ============ RARE (4 cats) ============
	{
		id = "scottish_fold",
		name = "Scottish Fold",
		rarity = "Rare",
		personalityTrait = "Shy",
		passiveBonus = { type = "luck", value = 0.05 },
		attractedByFlowers = { "orchid", "gardenia" },
		description = "Folded ears and an irresistibly round face.",
		variants = { "Blue Fold", "Cream Fold", "Tabby Fold", "Lilac Fold" },
		friendshipLevels = {
			{ threshold = 20, reward = "Scottish Fold Paw Print badge" },
			{ threshold = 50, reward = "+5% luck bonus" },
			{ threshold = 80, reward = "Folded Ear Headband cosmetic" },
			{ threshold = 150, reward = "Scottish Fold follows you around the garden" },
		},
	},
	{
		id = "russian_blue",
		name = "Russian Blue",
		rarity = "Rare",
		personalityTrait = "Curious",
		passiveBonus = { type = "growthSpeed", value = 0.06 },
		attractedByFlowers = { "orchid", "jasmine" },
		description = "Shimmering silver-blue coat and striking green eyes.",
		variants = { "Classic Blue", "Dark Silver", "Pale Platinum" },
		friendshipLevels = {
			{ threshold = 20, reward = "Russian Blue Paw Print badge" },
			{ threshold = 50, reward = "+6% growth speed" },
			{ threshold = 80, reward = "Emerald Pendant cosmetic" },
			{ threshold = 150, reward = "Russian Blue follows you around the garden" },
		},
	},
	{
		id = "abyssinian",
		name = "Abyssinian",
		rarity = "Rare",
		personalityTrait = "Playful",
		passiveBonus = { type = "harvestBonus", value = 0.06 },
		attractedByFlowers = { "lily", "camellia" },
		description = "Athletic and agile. Loves climbing everything in sight.",
		variants = { "Ruddy", "Red", "Blue", "Fawn" },
		friendshipLevels = {
			{ threshold = 20, reward = "Abyssinian Paw Print badge" },
			{ threshold = 50, reward = "+6% harvest bonus" },
			{ threshold = 80, reward = "Climbing Harness cosmetic" },
			{ threshold = 150, reward = "Abyssinian follows you around the garden" },
		},
	},
	{
		id = "munchkin",
		name = "Munchkin",
		rarity = "Rare",
		personalityTrait = "Mischievous",
		passiveBonus = { type = "sellBonus", value = 0.06 },
		attractedByFlowers = { "gardenia", "camellia" },
		description = "Tiny legs, enormous personality. Surprisingly fast.",
		variants = { "Tabby Munchkin", "Calico Munchkin", "Solid White", "Tuxedo Munchkin" },
		friendshipLevels = {
			{ threshold = 20, reward = "Munchkin Paw Print badge" },
			{ threshold = 50, reward = "+6% sell bonus" },
			{ threshold = 80, reward = "Tiny Top Hat cosmetic" },
			{ threshold = 150, reward = "Munchkin follows you around the garden" },
		},
	},

	-- ============ EPIC (3 cats) ============
	{
		id = "sphinx",
		name = "Sphinx",
		rarity = "Epic",
		personalityTrait = "Bold",
		passiveBonus = { type = "luck", value = 0.08 },
		attractedByFlowers = { "lotus", "protea" },
		description = "Hairless, warm, and endlessly affectionate. A living hot water bottle.",
		variants = { "Classic Pink", "Gray", "Black", "Bicolor" },
		friendshipLevels = {
			{ threshold = 30, reward = "Sphinx Paw Print badge" },
			{ threshold = 60, reward = "+8% luck bonus" },
			{ threshold = 100, reward = "Egyptian Collar cosmetic" },
			{ threshold = 200, reward = "Sphinx follows you around the garden" },
		},
	},
	{
		id = "turkish_van",
		name = "Turkish Van",
		rarity = "Epic",
		personalityTrait = "Playful",
		passiveBonus = { type = "growthSpeed", value = 0.08 },
		attractedByFlowers = { "lotus", "protea" },
		description = "The swimming cat. Actually enjoys water. Very rare behavior.",
		variants = { "Classic Van", "Red Van", "Cream Van", "Blue Van" },
		friendshipLevels = {
			{ threshold = 30, reward = "Turkish Van Paw Print badge" },
			{ threshold = 60, reward = "+8% growth speed" },
			{ threshold = 100, reward = "Swimmer Goggles cosmetic" },
			{ threshold = 200, reward = "Turkish Van follows you around the garden" },
		},
	},
	{
		id = "savannah",
		name = "Savannah",
		rarity = "Epic",
		personalityTrait = "Bold",
		passiveBonus = { type = "harvestBonus", value = 0.10 },
		attractedByFlowers = { "bird_of_paradise", "passionflower" },
		description = "Part wild serval, part house cat. Tall, spotted, and majestic.",
		variants = { "Brown Spotted", "Silver Spotted", "Black Smoke", "Snow" },
		friendshipLevels = {
			{ threshold = 30, reward = "Savannah Paw Print badge" },
			{ threshold = 60, reward = "+10% harvest bonus" },
			{ threshold = 100, reward = "Safari Hat cosmetic" },
			{ threshold = 200, reward = "Savannah follows you around the garden" },
		},
	},

	-- ============ LEGENDARY (2 cats) ============
	{
		id = "snow_leopard_cat",
		name = "Snow Leopard Cat",
		rarity = "Legendary",
		personalityTrait = "Shy",
		passiveBonus = { type = "luck", value = 0.12 },
		attractedByFlowers = { "moonflower", "fire_lily" },
		description = "Silver-spotted fur like fresh snowfall. Appears only in the quietest gardens.",
		variants = { "Classic Snow", "Pale Moon", "Frostbite" },
		friendshipLevels = {
			{ threshold = 40, reward = "Snow Leopard Paw Print badge" },
			{ threshold = 80, reward = "+12% luck bonus" },
			{ threshold = 130, reward = "Frost Crown cosmetic" },
			{ threshold = 250, reward = "Snow Leopard Cat follows you everywhere" },
		},
	},
	{
		id = "golden_british",
		name = "Golden British",
		rarity = "Legendary",
		personalityTrait = "Lazy",
		passiveBonus = { type = "sellBonus", value = 0.15 },
		attractedByFlowers = { "ghost_orchid", "fire_lily" },
		description = "Plush golden fur and round copper eyes. The definition of luxury.",
		variants = { "Shaded Gold", "Tipped Gold", "Golden Tabby" },
		friendshipLevels = {
			{ threshold = 40, reward = "Golden British Paw Print badge" },
			{ threshold = 80, reward = "+15% sell bonus" },
			{ threshold = 130, reward = "Royal Cape cosmetic" },
			{ threshold = 250, reward = "Golden British follows you everywhere" },
		},
	},

	-- ============ MYTHIC (2 cats) ============
	{
		id = "crystal_cat",
		name = "Crystal Cat",
		rarity = "Mythic",
		personalityTrait = "Curious",
		passiveBonus = { type = "luck", value = 0.20 },
		attractedByFlowers = { "crystal_rose" },
		description = "Translucent fur that shimmers like cut diamond. Leaves tiny sparkles where it walks.",
		variants = { "Diamond", "Sapphire", "Emerald" },
		friendshipLevels = {
			{ threshold = 50, reward = "Crystal Paw Print badge" },
			{ threshold = 100, reward = "+20% luck bonus" },
			{ threshold = 175, reward = "Crystal Halo cosmetic" },
			{ threshold = 300, reward = "Crystal Cat follows you everywhere with sparkle trail" },
		},
	},
	{
		id = "aurora_cat",
		name = "Aurora Cat",
		rarity = "Mythic",
		personalityTrait = "Mischievous",
		passiveBonus = { type = "growthSpeed", value = 0.20 },
		attractedByFlowers = { "aurora_bloom" },
		description = "Fur shifts through northern lights colors. The most magical creature in any garden.",
		variants = { "Green Aurora", "Pink Aurora", "Blue Aurora" },
		friendshipLevels = {
			{ threshold = 50, reward = "Aurora Paw Print badge" },
			{ threshold = 100, reward = "+20% growth speed" },
			{ threshold = 175, reward = "Northern Lights Aura cosmetic" },
			{ threshold = 300, reward = "Aurora Cat follows you everywhere with color trail" },
		},
	},
}

-- Helper: get a cat by ID
function CatDatabase.GetById(id: string)
	for _, cat in ipairs(CatDatabase.Cats) do
		if cat.id == id then
			return cat
		end
	end
	return nil
end

-- Helper: get all cats of a specific rarity
function CatDatabase.GetByRarity(rarity: string)
	local results = {}
	for _, cat in ipairs(CatDatabase.Cats) do
		if cat.rarity == rarity then
			table.insert(results, cat)
		end
	end
	return results
end

-- Helper: find cats attracted by a specific flower
function CatDatabase.GetAttractedBy(flowerId: string)
	local results = {}
	for _, cat in ipairs(CatDatabase.Cats) do
		for _, attractFlower in ipairs(cat.attractedByFlowers) do
			if attractFlower == flowerId then
				table.insert(results, cat)
				break
			end
		end
	end
	return results
end

-- Helper: total cat count
function CatDatabase.GetTotalCount(): number
	return #CatDatabase.Cats
end

return CatDatabase
