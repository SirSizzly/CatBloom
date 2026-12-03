-- QuestDatabase.lua (ModuleScript in ServerStorage)
-- All quest templates for daily and weekly quests in CatBloom

local QuestDatabase = {}

-- Quest types define the action and how progress is tracked
QuestDatabase.Types = {
	HARVEST_FLOWERS = "HarvestFlowers",
	CATCH_BUTTERFLIES = "CatchButterflies",
	WATER_PLANTS = "WaterPlants",
	DONATE_TO_MUSEUM = "DonateToMuseum",
	VISIT_MUSEUM = "VisitMuseum",
	VISIT_HOME = "VisitHome",
	BUY_FROM_CART = "BuyFromCart",
	TRADE_WITH_PLAYER = "TradeWithPlayer",
	GROW_RARITY = "GrowRarity",
	BEFRIEND_CAT = "BefriendCat",
	SELL_FLOWERS = "SellFlowers",
	HYBRIDIZE = "Hybridize",
	COLLECT_PETALS = "CollectPetals",
	PLANT_SEEDS = "PlantSeeds",
	DELIVER_ORDERS = "DeliverOrders",
	FORAGE = "Forage",
}

-- Daily quest pool. Each entry is a template.
-- weight: higher = more likely to be picked
-- targetCount: how many times the action must be performed
-- params: extra filter data (e.g. minimum rarity)
QuestDatabase.DailyPool = {
	-- Foraging. Points a player at the countryside, which is most of the map
	-- and had nothing in it.
	{
		id = "forage_3",
		type = QuestDatabase.Types.FORAGE,
		title = "Out and About",
		description = "Find 3 things out in the countryside.",
		targetCount = 3,
		params = {},
		reward = { petals = 250 },
		weight = 16,
	},

	-- Villager orders. The first one is deliberately a single delivery, so a
	-- player who has never walked out of their gate is pointed at the street by
	-- a quest rather than having to find it.
	{
		id = "order_1",
		type = QuestDatabase.Types.DELIVER_ORDERS,
		title = "A Good Neighbour",
		description = "Fill an order for one of the villagers.",
		targetCount = 1,
		params = {},
		reward = { petals = 200 },
		weight = 20,
	},
	{
		id = "order_3",
		type = QuestDatabase.Types.DELIVER_ORDERS,
		title = "Village Supplier",
		description = "Fill 3 orders for the villagers.",
		targetCount = 3,
		params = {},
		reward = { petals = 700 },
		weight = 12,
	},

	-- Harvesting quests
	{
		id = "harvest_5",
		type = QuestDatabase.Types.HARVEST_FLOWERS,
		title = "Bountiful Harvest",
		description = "Harvest 5 flowers from your garden.",
		targetCount = 5,
		params = {},
		reward = { petals = 150, seeds = {} },
		weight = 20,
	},
	{
		id = "harvest_10",
		type = QuestDatabase.Types.HARVEST_FLOWERS,
		title = "Garden Bounty",
		description = "Harvest 10 flowers from your garden.",
		targetCount = 10,
		params = {},
		reward = { petals = 350 },
		weight = 15,
	},
	{
		id = "harvest_rare",
		type = QuestDatabase.Types.HARVEST_FLOWERS,
		title = "Rare Pickings",
		description = "Harvest 2 Rare or better flowers.",
		targetCount = 2,
		params = { minRarity = "Rare" },
		reward = { petals = 500, dewdrops = 20 },
		weight = 8,
	},

	-- Watering quests
	{
		id = "water_8",
		type = QuestDatabase.Types.WATER_PLANTS,
		title = "Gentle Rain",
		description = "Water 8 plants in your garden.",
		targetCount = 8,
		params = {},
		reward = { petals = 100 },
		weight = 20,
	},
	{
		id = "water_15",
		type = QuestDatabase.Types.WATER_PLANTS,
		title = "Sprinkler Duty",
		description = "Water 15 plants today.",
		targetCount = 15,
		params = {},
		reward = { petals = 250, seeds = { "SunbrightSeed" } },
		weight = 12,
	},

	-- Butterfly quests
	{
		id = "catch_3_butterflies",
		type = QuestDatabase.Types.CATCH_BUTTERFLIES,
		title = "Butterfly Chase",
		description = "Catch 3 butterflies.",
		targetCount = 3,
		params = {},
		reward = { petals = 200 },
		weight = 15,
	},
	{
		id = "catch_uncommon_butterfly",
		type = QuestDatabase.Types.CATCH_BUTTERFLIES,
		title = "Uncommon Wings",
		description = "Catch an Uncommon or better butterfly.",
		targetCount = 1,
		params = { minRarity = "Uncommon" },
		reward = { petals = 400, dewdrops = 12 },
		weight = 10,
	},
	{
		id = "catch_5_butterflies",
		type = QuestDatabase.Types.CATCH_BUTTERFLIES,
		title = "Net Master",
		description = "Catch 5 butterflies of any rarity.",
		targetCount = 5,
		params = {},
		reward = { petals = 350 },
		weight = 10,
	},

	-- Museum quests
	{
		id = "donate_2",
		type = QuestDatabase.Types.DONATE_TO_MUSEUM,
		title = "Museum Regular",
		description = "Visit your museum 2 times. A newly discovered species counts too.",
		targetCount = 2,
		params = {},
		reward = { petals = 300, dewdrops = 20 },
		weight = 12,
	},
	{
		id = "donate_1",
		type = QuestDatabase.Types.DONATE_TO_MUSEUM,
		title = "A Quiet Stroll",
		description = "Visit your museum. A newly discovered species counts too.",
		targetCount = 1,
		params = {},
		reward = { petals = 150 },
		weight = 18,
	},
	{
		id = "visit_museum",
		type = QuestDatabase.Types.VISIT_MUSEUM,
		title = "Museum Tour",
		description = "Visit another player's museum.",
		targetCount = 1,
		params = {},
		reward = { petals = 200 },
		weight = 15,
	},
	-- GuestBook has been firing VisitHome since it was built and no quest has
	-- ever had that type, so the call did nothing.
	{
		id = "visit_home",
		type = QuestDatabase.Types.VISIT_HOME,
		title = "Knock Knock",
		description = "Sign somebody's guest book.",
		targetCount = 1,
		params = {},
		reward = { petals = 200 },
		weight = 12,
	},
	-- The street is the part of the world nobody walks down, and the cart is
	-- the reason to. Until now nothing rewarded going out to it.
	{
		id = "buy_from_cart",
		type = QuestDatabase.Types.BUY_FROM_CART,
		title = "Something Off the Cart",
		description = "Buy something from a travelling trader.",
		targetCount = 1,
		params = {},
		reward = { petals = 250 },
		weight = 12,
	},

	-- Social quests
	{
		id = "trade_1",
		type = QuestDatabase.Types.TRADE_WITH_PLAYER,
		title = "Friendly Exchange",
		description = "Complete a trade with another player.",
		targetCount = 1,
		params = {},
		reward = { petals = 250, dewdrops = 12 },
		weight = 10,
	},
	{
		id = "trade_2",
		type = QuestDatabase.Types.TRADE_WITH_PLAYER,
		title = "Market Day",
		description = "Complete 2 trades with other players.",
		targetCount = 2,
		params = {},
		reward = { petals = 500, dewdrops = 20 },
		weight = 6,
	},

	-- Growing quests
	{
		id = "grow_uncommon",
		type = QuestDatabase.Types.GROW_RARITY,
		title = "Green Thumb",
		description = "Grow an Uncommon or better flower to full bloom.",
		targetCount = 1,
		params = { minRarity = "Uncommon" },
		reward = { petals = 200 },
		weight = 15,
	},
	{
		id = "grow_epic",
		type = QuestDatabase.Types.GROW_RARITY,
		title = "Epic Bloom",
		description = "Grow an Epic or better flower to full bloom.",
		targetCount = 1,
		params = { minRarity = "Epic" },
		reward = { petals = 800, dewdrops = 40 },
		weight = 4,
	},

	-- Cat quests
	{
		id = "befriend_cat",
		type = QuestDatabase.Types.BEFRIEND_CAT,
		title = "Warm Welcome",
		description = "Increase friendship with any cat.",
		targetCount = 1,
		params = {},
		reward = { petals = 200 },
		weight = 15,
	},
	{
		id = "befriend_cat_3",
		type = QuestDatabase.Types.BEFRIEND_CAT,
		title = "Cat Whisperer",
		description = "Increase friendship with 3 different cats.",
		targetCount = 3,
		params = {},
		reward = { petals = 400, dewdrops = 20 },
		weight = 8,
	},

	-- Planting quests
	{
		id = "plant_5",
		type = QuestDatabase.Types.PLANT_SEEDS,
		title = "Seed Scatter",
		description = "Plant 5 seeds in your garden.",
		targetCount = 5,
		params = {},
		reward = { petals = 100 },
		weight = 20,
	},
	{
		id = "plant_10",
		type = QuestDatabase.Types.PLANT_SEEDS,
		title = "Full Rows",
		description = "Plant 10 seeds today.",
		targetCount = 10,
		params = {},
		reward = { petals = 250 },
		weight = 12,
	},

	-- Selling quests
	{
		-- Was "Sell 5 flowers at the shop". No shop has ever bought a flower,
		-- and nothing fired SELL_FLOWERS, so this was 18 of 408 weight in the
		-- daily pool landing on a quest nobody could finish. It counts flowers
		-- handed to a villager now, which is the one real sale in the game.
		id = "sell_flowers_5",
		type = QuestDatabase.Types.SELL_FLOWERS,
		title = "Market Run",
		description = "Hand 5 flowers to the villagers.",
		targetCount = 5,
		params = {},
		reward = { petals = 100 },
		weight = 18,
	},
	{
		id = "collect_1000_petals",
		type = QuestDatabase.Types.COLLECT_PETALS,
		title = "Petal Stash",
		description = "Earn 1,000 Petals today.",
		targetCount = 1000,
		params = {},
		reward = { dewdrops = 20 },
		weight = 10,
	},

	-- Hybridization quests
	{
		id = "hybridize_1",
		type = QuestDatabase.Types.HYBRIDIZE,
		title = "Cross Pollinator",
		description = "Successfully hybridize a flower.",
		targetCount = 1,
		params = {},
		reward = { petals = 500, dewdrops = 20 },
		weight = 8,
	},
}

-- Weekly challenge pool (harder, 7 day window)
QuestDatabase.WeeklyPool = {
	{
		id = "weekly_legendary_3",
		type = QuestDatabase.Types.GROW_RARITY,
		title = "Legendary Gardener",
		description = "Grow 3 Legendary flowers this week.",
		targetCount = 3,
		params = { minRarity = "Legendary" },
		reward = { petals = 5000, dewdrops = 200, cosmetic = "GoldenWateringCan" },
		weight = 5,
	},
	{
		id = "weekly_harvest_50",
		type = QuestDatabase.Types.HARVEST_FLOWERS,
		title = "Master Harvester",
		description = "Harvest 50 flowers this week.",
		targetCount = 50,
		params = {},
		reward = { petals = 3000, dewdrops = 100 },
		weight = 15,
	},
	{
		id = "weekly_catch_15",
		type = QuestDatabase.Types.CATCH_BUTTERFLIES,
		title = "Butterfly Collector",
		description = "Catch 15 butterflies this week.",
		targetCount = 15,
		params = {},
		reward = { petals = 3000, dewdrops = 100, cosmetic = "ButterflyHairpin" },
		weight = 12,
	},
	{
		id = "weekly_donate_10",
		type = QuestDatabase.Types.DONATE_TO_MUSEUM,
		title = "Museum Patron",
		description = "Visit your museum 10 times this week. Newly discovered species count too.",
		targetCount = 10,
		params = {},
		reward = { petals = 4000, dewdrops = 120, cosmetic = "CuratorBadge" },
		weight = 10,
	},
	{
		id = "weekly_trades_5",
		type = QuestDatabase.Types.TRADE_WITH_PLAYER,
		title = "Social Butterfly",
		description = "Complete 5 trades this week.",
		targetCount = 5,
		params = {},
		reward = { petals = 3500, dewdrops = 100 },
		weight = 10,
	},
	{
		id = "weekly_hybridize_5",
		type = QuestDatabase.Types.HYBRIDIZE,
		title = "Botanical Scientist",
		description = "Hybridize 5 flowers this week.",
		targetCount = 5,
		params = {},
		reward = { petals = 5000, dewdrops = 160, seeds = { "EpicSeedPack" } },
		weight = 5,
	},
	{
		id = "weekly_befriend_5",
		type = QuestDatabase.Types.BEFRIEND_CAT,
		title = "Cat Colony",
		description = "Increase friendship with 5 cats this week.",
		targetCount = 5,
		params = {},
		reward = { petals = 3000, dewdrops = 80, cosmetic = "CatEars" },
		weight = 10,
	},
	{
		id = "weekly_water_100",
		type = QuestDatabase.Types.WATER_PLANTS,
		title = "Dedicated Gardener",
		description = "Water plants 100 times this week.",
		targetCount = 100,
		params = {},
		reward = { petals = 2500, dewdrops = 80 },
		weight = 12,
	},
}

-- Streak milestone rewards
QuestDatabase.StreakMilestones = {
	{ day = 3, reward = { petals = 500, dewdrops = 40 }, title = "3-Day Streak" },
	{ day = 7, reward = { petals = 1500, dewdrops = 100, cosmetic = "WeeklyGardenerBadge" }, title = "Week Warrior" },
	{ day = 14, reward = { petals = 3000, dewdrops = 200, cosmetic = "GoldenTrowel" }, title = "Two Week Tender" },
	{ day = 30, reward = { petals = 10000, dewdrops = 400, cosmetic = "MasterGardenerCrown" }, title = "Monthly Master" },
	{ day = 60, reward = { petals = 20000, dewdrops = 800, cosmetic = "DiamondWateringCan" }, title = "Devoted Botanist" },
	{ day = 100, reward = { petals = 50000, dewdrops = 2000, cosmetic = "LegendaryGardenAura" }, title = "Living Legend" },
}

return QuestDatabase
