-- DecorationDatabase.lua (ModuleScript in ServerStorage)
-- All garden decorations for CatBloom: 57 items across 10 categories

local DecorationDatabase = {}

DecorationDatabase.Decorations = {
	-- ============ FENCES (6) ============
	{
		id = "picket_fence",
		name = "Picket Fence",
		category = "Fences",
		rarity = "Common",
		costPetals = 100,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A classic white picket fence. Keeps the garden tidy.",
		seasonal = nil,
	},
	{
		id = "stone_wall",
		name = "Stone Wall",
		category = "Fences",
		rarity = "Common",
		costPetals = 200,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Stacked fieldstone that ages beautifully.",
		seasonal = nil,
	},
	{
		id = "bamboo_fence",
		name = "Bamboo Fence",
		category = "Fences",
		rarity = "Uncommon",
		costPetals = 600,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Warm, natural bamboo poles tied with twine.",
		seasonal = nil,
	},
	{
		id = "wrought_iron_fence",
		name = "Wrought Iron Fence",
		category = "Fences",
		rarity = "Rare",
		costPetals = 2000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Elegant scrollwork in dark iron.",
		seasonal = nil,
	},
	{
		id = "hedge_wall",
		name = "Hedge Wall",
		category = "Fences",
		rarity = "Uncommon",
		costPetals = 800,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A neatly trimmed living wall of green.",
		seasonal = nil,
	},
	{
		id = "rose_trellis_fence",
		name = "Rose Trellis Fence",
		category = "Fences",
		rarity = "Rare",
		costPetals = 2500,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "White lattice draped with climbing roses.",
		seasonal = nil,
	},

	-- ============ PATHS (5) ============
	{
		id = "dirt_path",
		name = "Dirt Path",
		category = "Paths",
		rarity = "Common",
		costPetals = 50,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A simple trampled earth walkway.",
		seasonal = nil,
	},
	{
		id = "cobblestone_path",
		name = "Cobblestone Path",
		category = "Paths",
		rarity = "Common",
		costPetals = 150,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Rounded river stones set into the ground.",
		seasonal = nil,
	},
	{
		id = "stepping_stones",
		name = "Stepping Stones",
		category = "Paths",
		rarity = "Uncommon",
		costPetals = 500,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Flat stones spaced for a leisurely stroll.",
		seasonal = nil,
	},
	{
		id = "brick_path",
		name = "Brick Path",
		category = "Paths",
		rarity = "Uncommon",
		costPetals = 700,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Warm red bricks in a herringbone pattern.",
		seasonal = nil,
	},
	{
		id = "crystal_path",
		name = "Crystal Path",
		category = "Paths",
		rarity = "Epic",
		costPetals = 5000,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Translucent crystal tiles that glow softly at night.",
		seasonal = nil,
	},

	-- ============ SEATING (6) ============
	{
		id = "wooden_bench",
		name = "Wooden Bench",
		category = "Seating",
		rarity = "Common",
		costPetals = 200,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A sturdy bench. Perfect for sitting and watching flowers grow.",
		seasonal = nil,
	},
	{
		id = "garden_chair",
		name = "Garden Chair",
		category = "Seating",
		rarity = "Common",
		costPetals = 150,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A simple chair for quiet mornings in the garden.",
		seasonal = nil,
	},
	{
		id = "tree_swing",
		name = "Tree Swing",
		category = "Seating",
		rarity = "Uncommon",
		costPetals = 800,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 2 },
		description = "A rope swing hanging from a sturdy branch.",
		seasonal = nil,
	},
	{
		id = "hammock",
		name = "Hammock",
		category = "Seating",
		rarity = "Rare",
		costPetals = 2000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Sway gently between two posts. The cats love it too.",
		seasonal = nil,
	},
	{
		id = "picnic_blanket",
		name = "Picnic Blanket",
		category = "Seating",
		rarity = "Uncommon",
		costPetals = 600,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 2 },
		description = "A checkered blanket with a little basket. Cozy.",
		seasonal = nil,
	},
	{
		id = "mushroom_stool",
		name = "Mushroom Stool",
		category = "Seating",
		rarity = "Rare",
		costPetals = 1800,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A whimsical red-capped mushroom you can sit on.",
		seasonal = nil,
	},


	-- ============ CAT COMFORTS (6) ============
	-- Things for the cats rather than the garden. A cat on the team will go and
	-- use a bed or a perch if one is placed, which is what separates these from
	-- ordinary decorations: they change what the cats do, not just how the lot
	-- looks. Prices sit below the Seating range because the point is that a new
	-- player with one cat can afford one.
	{
		id = "cat_bed",
		name = "Cat Bed",
		category = "CatComforts",
		rarity = "Common",
		costPetals = 220,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A soft round bed. A cat will curl up in it and sleep.",
		seasonal = nil,
	},
	{
		id = "cat_bowl",
		name = "Feeding Bowls",
		category = "CatComforts",
		rarity = "Common",
		costPetals = 150,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Two little bowls on a mat. Cats drift over for a drink.",
		seasonal = nil,
	},
	{
		id = "yarn_basket",
		name = "Basket of Yarn",
		category = "CatComforts",
		rarity = "Common",
		costPetals = 280,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A tipped basket with the yarn spilling out. Cats cannot leave it alone.",
		seasonal = nil,
	},
	{
		id = "scratching_post",
		name = "Scratching Post",
		category = "CatComforts",
		rarity = "Uncommon",
		costPetals = 640,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Carpeted, with a ball on a string. Cats stop here on their rounds.",
		seasonal = nil,
	},
	{
		id = "window_perch",
		name = "Window Perch",
		category = "CatComforts",
		rarity = "Uncommon",
		costPetals = 820,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A cushioned shelf. The best seat in the garden for watching butterflies.",
		seasonal = nil,
	},
	{
		id = "cat_tower",
		name = "Cat Tower",
		category = "CatComforts",
		rarity = "Rare",
		costPetals = 2400,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Two levels, a cushion on top and a cubby below. Room for two cats.",
		seasonal = nil,
	},

	-- ============ LIGHTING (6) ============
	{
		id = "garden_lantern",
		name = "Garden Lantern",
		category = "Lighting",
		rarity = "Common",
		costPetals = 250,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A warm glow to light your paths at night.",
		seasonal = nil,
	},
	{
		id = "fairy_lights",
		name = "Fairy Lights",
		category = "Lighting",
		rarity = "Uncommon",
		costPetals = 900,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Tiny twinkling lights strung between posts. Magical.",
		seasonal = nil,
	},
	{
		id = "candle_cluster",
		name = "Candle Cluster",
		category = "Lighting",
		rarity = "Uncommon",
		costPetals = 700,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A cluster of melting candles in glass jars.",
		seasonal = nil,
	},
	{
		id = "paper_lanterns",
		name = "Paper Lanterns",
		category = "Lighting",
		rarity = "Rare",
		costPetals = 1500,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Colorful paper lanterns that sway in the breeze.",
		seasonal = nil,
	},
	{
		id = "firefly_jar",
		name = "Firefly Jar",
		category = "Lighting",
		rarity = "Epic",
		costPetals = 6000,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A mason jar full of gently blinking fireflies.",
		seasonal = nil,
	},
	{
		id = "aurora_lamp",
		name = "Aurora Lamp",
		category = "Lighting",
		rarity = "Legendary",
		costPetals = 0,
		costDewdrops = 600,
		gridSize = { width = 1, depth = 1 },
		description = "Projects shifting northern lights colors across your garden.",
		seasonal = nil,
	},

	-- ============ WATER FEATURES (5) ============
	{
		id = "small_fountain",
		name = "Small Fountain",
		category = "WaterFeatures",
		rarity = "Uncommon",
		costPetals = 1000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 2 },
		description = "A bubbling stone fountain. Cats love drinking from it.",
		seasonal = nil,
	},
	{
		id = "koi_pond",
		name = "Koi Pond",
		category = "WaterFeatures",
		rarity = "Rare",
		costPetals = 3000,
		costDewdrops = 0,
		gridSize = { width = 3, depth = 3 },
		description = "A peaceful pond with colorful koi swimming lazily.",
		seasonal = nil,
	},
	{
		id = "birdbath",
		name = "Birdbath",
		category = "WaterFeatures",
		rarity = "Common",
		costPetals = 300,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A stone basin where birds come to splash.",
		seasonal = nil,
	},
	{
		id = "stream_bridge",
		name = "Stream Bridge",
		category = "WaterFeatures",
		rarity = "Epic",
		costPetals = 8000,
		costDewdrops = 0,
		gridSize = { width = 3, depth = 2 },
		description = "A small wooden bridge over a babbling brook.",
		seasonal = nil,
	},
	{
		id = "wishing_well",
		name = "Wishing Well",
		category = "WaterFeatures",
		rarity = "Legendary",
		costPetals = 15000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 2 },
		description = "Toss a coin and make a wish. Sometimes wishes come true.",
		seasonal = nil,
	},

	-- ============ STATUES (5) ============
	{
		id = "garden_gnome",
		name = "Garden Gnome",
		category = "Statues",
		rarity = "Common",
		costPetals = 200,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A jolly little fellow with a pointy red hat.",
		seasonal = nil,
	},
	{
		id = "cat_statue",
		name = "Cat Statue",
		category = "Statues",
		rarity = "Uncommon",
		costPetals = 800,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A stone cat with a knowing smile.",
		seasonal = nil,
	},
	{
		id = "butterfly_sculpture",
		name = "Butterfly Sculpture",
		category = "Statues",
		rarity = "Rare",
		costPetals = 2500,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Copper butterfly on a thin rod. Turns green with age.",
		seasonal = nil,
	},
	{
		id = "angel_statue",
		name = "Angel Statue",
		category = "Statues",
		rarity = "Epic",
		costPetals = 7000,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 2 },
		description = "A serene stone angel watching over the garden.",
		seasonal = nil,
	},
	{
		id = "crystal_obelisk",
		name = "Crystal Obelisk",
		category = "Statues",
		rarity = "Mythic",
		costPetals = 0,
		costDewdrops = 1200,
		gridSize = { width = 1, depth = 1 },
		description = "A tall crystal pillar that refracts light into rainbows.",
		seasonal = nil,
	},

	-- ============ PLANTERS (5) ============
	{
		id = "terracotta_pot",
		name = "Terracotta Pot",
		category = "Planters",
		rarity = "Common",
		costPetals = 100,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A simple clay pot. Good for extra planting space.",
		seasonal = nil,
	},
	{
		id = "raised_bed",
		name = "Raised Bed",
		category = "Planters",
		rarity = "Uncommon",
		costPetals = 600,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Wooden boards forming a raised planting bed.",
		seasonal = nil,
	},
	{
		id = "hanging_basket",
		name = "Hanging Basket",
		category = "Planters",
		rarity = "Uncommon",
		costPetals = 500,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Overflowing with trailing flowers. Hangs from a hook.",
		seasonal = nil,
	},
	{
		id = "vine_trellis",
		name = "Vine Trellis",
		category = "Planters",
		rarity = "Rare",
		costPetals = 1800,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A wooden frame for climbing vines and flowers.",
		seasonal = nil,
	},
	{
		id = "floating_planter",
		name = "Floating Planter",
		category = "Planters",
		rarity = "Epic",
		costPetals = 5000,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A pot that hovers gently above the ground. How does it do that?",
		seasonal = nil,
	},

	-- ============ ARCHES (4) ============
	{
		id = "wooden_arbor",
		name = "Wooden Arbor",
		category = "Arches",
		rarity = "Uncommon",
		costPetals = 1200,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A simple wooden arch for the entrance to your garden.",
		seasonal = nil,
	},
	{
		id = "rose_arch",
		name = "Rose Arch",
		category = "Arches",
		rarity = "Rare",
		costPetals = 3000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "An iron arch covered in climbing roses.",
		seasonal = nil,
	},
	{
		id = "garden_gate",
		name = "Garden Gate",
		category = "Arches",
		rarity = "Rare",
		costPetals = 3500,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A welcoming gate with a little latch. Purely decorative.",
		seasonal = nil,
	},
	{
		id = "moongate",
		name = "Moongate",
		category = "Arches",
		rarity = "Legendary",
		costPetals = 20000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "A perfect circular stone archway. Walk through for good luck.",
		seasonal = nil,
	},

	-- ============ SIGNS (3) ============
	{
		id = "garden_sign",
		name = "Garden Sign",
		category = "Signs",
		rarity = "Common",
		costPetals = 100,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A small wooden sign. Name your garden.",
		seasonal = nil,
	},
	{
		id = "welcome_sign",
		name = "Welcome Sign",
		category = "Signs",
		rarity = "Common",
		costPetals = 150,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "A warm greeting for visitors.",
		seasonal = nil,
	},
	{
		id = "museum_signpost",
		name = "Museum Signpost",
		category = "Signs",
		rarity = "Uncommon",
		costPetals = 500,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Points visitors toward your museum. Classy.",
		seasonal = nil,
	},

	-- ============ SEASONAL EXCLUSIVES (6) ============
	{
		id = "cherry_blossom_tree",
		name = "Cherry Blossom Tree",
		category = "Statues",
		rarity = "Epic",
		costPetals = 8000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 2 },
		description = "Pink petals drift gently down. Only available during Spring Festival.",
		seasonal = "Spring",
	},
	{
		id = "summer_hammock",
		name = "Tropical Hammock",
		category = "Seating",
		rarity = "Rare",
		costPetals = 3000,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 1 },
		description = "Bright striped fabric between palm trunks. Summer vibes.",
		seasonal = "Summer",
	},
	{
		id = "pumpkin_patch",
		name = "Pumpkin Patch",
		category = "Planters",
		rarity = "Rare",
		costPetals = 2500,
		costDewdrops = 0,
		gridSize = { width = 2, depth = 2 },
		description = "A cluster of orange pumpkins nestled in straw. Autumn only.",
		seasonal = "Autumn",
	},
	{
		id = "snow_globe_lamp",
		name = "Snow Globe Lamp",
		category = "Lighting",
		rarity = "Epic",
		costPetals = 0,
		costDewdrops = 320,
		gridSize = { width = 1, depth = 1 },
		description = "A glowing snow globe with tiny flakes swirling inside. Winter exclusive.",
		seasonal = "Winter",
	},
	{
		id = "autumn_leaf_path",
		name = "Autumn Leaf Path",
		category = "Paths",
		rarity = "Uncommon",
		costPetals = 800,
		costDewdrops = 0,
		gridSize = { width = 1, depth = 1 },
		description = "Golden and red leaves scattered underfoot.",
		seasonal = "Autumn",
	},
	{
		id = "ice_sculpture",
		name = "Ice Sculpture",
		category = "Statues",
		rarity = "Legendary",
		costPetals = 0,
		costDewdrops = 800,
		gridSize = { width = 1, depth = 2 },
		description = "A shimmering cat carved from enchanted ice. Never melts. Winter exclusive.",
		seasonal = "Winter",
	},
}

-- Helper: get a decoration by ID
function DecorationDatabase.GetById(id: string)
	for _, deco in ipairs(DecorationDatabase.Decorations) do
		if deco.id == id then
			return deco
		end
	end
	return nil
end

-- Helper: get all decorations in a category
function DecorationDatabase.GetByCategory(category: string)
	local results = {}
	for _, deco in ipairs(DecorationDatabase.Decorations) do
		if deco.category == category then
			table.insert(results, deco)
		end
	end
	return results
end

-- Helper: get seasonal decorations for a given season
function DecorationDatabase.GetSeasonal(season: string)
	local results = {}
	for _, deco in ipairs(DecorationDatabase.Decorations) do
		if deco.seasonal == season then
			table.insert(results, deco)
		end
	end
	return results
end

-- Helper: get all non-seasonal decorations
function DecorationDatabase.GetPermanent()
	local results = {}
	for _, deco in ipairs(DecorationDatabase.Decorations) do
		if deco.seasonal == nil then
			table.insert(results, deco)
		end
	end
	return results
end

-- Helper: total decoration count
function DecorationDatabase.GetTotalCount(): number
	return #DecorationDatabase.Decorations
end

-- All category names
DecorationDatabase.Categories = {
	"Fences", "Paths", "Seating", "Lighting", "WaterFeatures",
	"Statues", "Planters", "Arches", "Signs", "CatComforts",
}

return DecorationDatabase
