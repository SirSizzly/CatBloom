-- LocalizationManager.lua (ModuleScript in ReplicatedStorage)
-- Multi-language string table system for Wildbloom
-- Usage: LocalizationManager.Get("ui", "inventory_title") or _G.Localize("ui", "inventory_title")

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

local LocalizationManager = {}

-- Supported language codes
LocalizationManager.SupportedLanguages = {
	"en",    -- English (default)
	"es",    -- Spanish
	"pt",    -- Portuguese
	"fr",    -- French
	"ja",    -- Japanese
	"ko",    -- Korean
	"zh-cn", -- Chinese (Simplified)
}

-- Detect player locale
local function detectLocale()
	local success, locale = pcall(function()
		return LocalizationService.RobloxLocaleId
	end)

	if success and locale then
		local lang = string.lower(string.sub(locale, 1, 2))
		if lang == "zh" then
			return "zh-cn"
		end
		for _, supported in ipairs(LocalizationManager.SupportedLanguages) do
			if string.sub(supported, 1, 2) == lang then
				return supported
			end
		end
	end

	return "en"
end

local currentLocale = detectLocale()

-- String tables organized by category
-- English is the complete reference. Other languages use [TODO] prefix for untranslated strings.
local StringTables = {
	-- ===== UI LABELS =====
	ui = {
		en = {
			-- Main HUD
			inventory_title = "Inventory",
			collection_book = "Collection Book",
			museum_button = "Museum",
			quests_button = "Quests",
			shop_button = "Shop",
			settings_button = "Settings",
			social_button = "Social",

			-- Tabs
			tab_flowers = "Flowers",
			tab_cats = "Cats",
			tab_butterflies = "Butterflies",
			tab_seeds = "Seeds",
			tab_cosmetics = "Cosmetics",
			tab_decorations = "Decorations",

			-- Currency
			petals = "Petals",
			dewdrops = "Dewdrops",

			-- Actions
			plant = "Plant",
			water = "Water",
			harvest = "Harvest",
			donate = "Donate",
			trade = "Trade",
			visit_museum = "Visit Museum",
			send_gift = "Send Gift",
			buy = "Buy",
			sell = "Sell",
			confirm = "Confirm",
			cancel = "Cancel",
			close = "Close",
			claim = "Claim",
			redeem = "Redeem",
			skip = "Skip",
			next_step = "Next",
			back = "Back",
			refresh = "Refresh",

			-- States
			locked = "Locked",
			unlocked = "Unlocked",
			completed = "Completed",
			in_progress = "In Progress",
			empty = "Empty",
			owned = "Owned",
			not_enough = "Not enough",
			max_reached = "Maximum reached",

			-- Misc
			level = "Level",
			rank = "Rank",
			progress = "Progress",
			reward = "Reward",
			rewards = "Rewards",
			rarity = "Rarity",
			loading = "Loading...",
			no_results = "Nothing here yet.",
			garden_level = "Garden Level",
			rebirth_tier = "Rebirth Tier",
		},
		es = {
			inventory_title = "[TODO] Inventario",
			collection_book = "[TODO] Libro de Coleccion",
			museum_button = "[TODO] Museo",
			quests_button = "[TODO] Misiones",
			shop_button = "[TODO] Tienda",
			settings_button = "[TODO] Ajustes",
			petals = "[TODO] Petalos",
			dewdrops = "[TODO] Gotas de Rocio",
			plant = "[TODO] Plantar",
			water = "[TODO] Regar",
			harvest = "[TODO] Cosechar",
			confirm = "[TODO] Confirmar",
			cancel = "[TODO] Cancelar",
		},
		pt = {
			inventory_title = "[TODO] Inventario",
			museum_button = "[TODO] Museu",
			shop_button = "[TODO] Loja",
			petals = "[TODO] Petalas",
			plant = "[TODO] Plantar",
			water = "[TODO] Regar",
			harvest = "[TODO] Colher",
		},
		fr = {
			inventory_title = "[TODO] Inventaire",
			museum_button = "[TODO] Musee",
			shop_button = "[TODO] Boutique",
			petals = "[TODO] Petales",
			plant = "[TODO] Planter",
			water = "[TODO] Arroser",
			harvest = "[TODO] Recolter",
		},
		ja = {
			inventory_title = "[TODO] インベントリ",
			museum_button = "[TODO] 博物館",
			shop_button = "[TODO] ショップ",
			petals = "[TODO] 花びら",
		},
		ko = {
			inventory_title = "[TODO] 인벤토리",
			museum_button = "[TODO] 박물관",
			shop_button = "[TODO] 상점",
		},
		["zh-cn"] = {
			inventory_title = "[TODO] 背包",
			museum_button = "[TODO] 博物馆",
			shop_button = "[TODO] 商店",
		},
	},

	-- ===== RARITY NAMES =====
	rarity = {
		en = {
			Common = "Common",
			Uncommon = "Uncommon",
			Rare = "Rare",
			Epic = "Epic",
			Legendary = "Legendary",
			Mythic = "Mythic",
		},
		es = {
			Common = "[TODO] Comun",
			Uncommon = "[TODO] Poco Comun",
			Rare = "[TODO] Raro",
			Epic = "[TODO] Epico",
			Legendary = "[TODO] Legendario",
			Mythic = "[TODO] Mitico",
		},
		pt = {
			Common = "[TODO] Comum",
			Rare = "[TODO] Raro",
			Legendary = "[TODO] Lendario",
		},
	},

	-- ===== WEATHER =====
	weather = {
		en = {
			Sunny = "Sunny",
			Rain = "Rain",
			Overcast = "Overcast",
			Wind = "Windy",
			Snow = "Snow",
			Fog = "Fog",
			Aurora = "Aurora",
		},
		es = {
			Sunny = "[TODO] Soleado",
			Rain = "[TODO] Lluvia",
			Snow = "[TODO] Nieve",
		},
	},

	-- ===== SEASONS =====
	seasons = {
		en = {
			Spring = "Spring",
			Summer = "Summer",
			Autumn = "Autumn",
			Winter = "Winter",
		},
		es = {
			Spring = "[TODO] Primavera",
			Summer = "[TODO] Verano",
			Autumn = "[TODO] Otono",
			Winter = "[TODO] Invierno",
		},
	},

	-- ===== GROWTH STAGES =====
	growth = {
		en = {
			Seed = "Seed",
			Sprout = "Sprout",
			Budding = "Budding",
			Blooming = "Blooming",
			Harvestable = "Harvestable",
		},
	},

	-- ===== REBIRTH TIERS =====
	rebirth = {
		en = {
			None = "None",
			Seedling = "Seedling",
			Sprout = "Sprout",
			Gardener = "Gardener",
			Botanist = "Botanist",
			MasterCurator = "Master Curator",
		},
	},

	-- ===== MUSEUM =====
	museum = {
		en = {
			botanical_hall = "Botanical Hall",
			cat_lounge = "Cat Lounge",
			butterfly_conservatory = "Butterfly Conservatory",
			seasonal_gallery = "Seasonal Gallery",
			wing_complete = "%s wing complete!",
			museum_complete = "Museum 100%% complete! You are a true curator!",
			donate_confirm = "Donate this %s? This is permanent.",
			donate_success = "Donated successfully!",
			visiting_header = "Visiting %s's Museum",
			completion = "%d%% Complete",
			empty_slot = "Empty Display",
			curator_greeting = "Welcome to the museum! What will you share today?",
		},
		es = {
			botanical_hall = "[TODO] Salon Botanico",
			cat_lounge = "[TODO] Sala de Gatos",
			butterfly_conservatory = "[TODO] Conservatorio de Mariposas",
			seasonal_gallery = "[TODO] Galeria Estacional",
		},
	},

	-- ===== TUTORIAL DIALOGUE =====
	tutorial = {
		en = {
			step_1 = "Welcome to Wildbloom! I am the Curator, and I will be your guide. This garden is yours to tend and grow.",
			step_2 = "Let us start by walking over to your garden plot. See that patch of soil over there?",
			step_3 = "Wonderful! Here is a free Petalune seed to get you started. Tap the soil to plant it.",
			step_4 = "Now give it some water. Tap the watering can icon or walk close and use the prompt.",
			step_5 = "Look at that! Your flower is growing. Flowers grow over time, even when you are away.",
			step_6 = "Your flower is ready! Tap it to harvest. You will add it to your collection and earn some Petals.",
			step_7 = "Great harvest! Now head over to the shop to sell your flower or buy new seeds.",
			step_8 = "Pick a seed that catches your eye. Each one grows into a different flower with its own rarity.",
			step_9 = "Now for the best part. Walk to the museum and donate your first flower to start your collection.",
			step_10 = "Your collection book tracks every species you discover. Try to find them all!",
			step_11 = "One more thing: check your daily quests for bonus rewards. They refresh every day.",
			step_12 = "You are all set! Grow flowers, attract cats and butterflies, fill your museum, and make it your own. Enjoy!",
			skip_button = "Skip Tutorial",
			complete_title = "Tutorial Complete!",
			complete_message = "Here are some starter supplies to get you going.",
		},
		es = {
			step_1 = "[TODO] Bienvenido a Wildbloom! Soy el Curador y sere tu guia.",
			skip_button = "[TODO] Saltar Tutorial",
		},
	},

	-- ===== QUEST TITLES AND DESCRIPTIONS =====
	quests = {
		en = {
			-- Daily quest titles
			harvest_5_title = "Bountiful Harvest",
			harvest_5_desc = "Harvest 5 flowers from your garden.",
			harvest_10_title = "Garden Bounty",
			harvest_10_desc = "Harvest 10 flowers from your garden.",
			harvest_rare_title = "Rare Pickings",
			harvest_rare_desc = "Harvest 2 Rare or better flowers.",
			water_8_title = "Gentle Rain",
			water_8_desc = "Water 8 plants in your garden.",
			water_15_title = "Sprinkler Duty",
			water_15_desc = "Water 15 plants today.",
			catch_3_title = "Butterfly Chase",
			catch_3_desc = "Catch 3 butterflies.",
			catch_uncommon_title = "Uncommon Wings",
			catch_uncommon_desc = "Catch an Uncommon or better butterfly.",
			catch_5_title = "Net Master",
			catch_5_desc = "Catch 5 butterflies of any rarity.",
			donate_2_title = "Curator's Gift",
			donate_2_desc = "Donate 2 items to your museum.",
			donate_1_title = "New Exhibit",
			donate_1_desc = "Donate 1 item to your museum.",
			visit_museum_title = "Museum Tour",
			visit_museum_desc = "Visit another player's museum.",
			trade_1_title = "Friendly Exchange",
			trade_1_desc = "Complete a trade with another player.",
			trade_2_title = "Market Day",
			trade_2_desc = "Complete 2 trades with other players.",
			grow_uncommon_title = "Green Thumb",
			grow_uncommon_desc = "Grow an Uncommon or better flower to full bloom.",
			grow_epic_title = "Epic Bloom",
			grow_epic_desc = "Grow an Epic or better flower to full bloom.",
			befriend_cat_title = "Warm Welcome",
			befriend_cat_desc = "Increase friendship with any cat.",
			befriend_cat_3_title = "Cat Whisperer",
			befriend_cat_3_desc = "Increase friendship with 3 different cats.",
			plant_5_title = "Seed Scatter",
			plant_5_desc = "Plant 5 seeds in your garden.",
			plant_10_title = "Full Rows",
			plant_10_desc = "Plant 10 seeds today.",
			sell_5_title = "Market Run",
			sell_5_desc = "Sell 5 flowers at the shop.",
			collect_1000_title = "Petal Stash",
			collect_1000_desc = "Earn 1,000 Petals today.",
			hybridize_1_title = "Cross Pollinator",
			hybridize_1_desc = "Successfully hybridize a flower.",

			-- Weekly quest titles
			weekly_legendary_3_title = "Legendary Gardener",
			weekly_legendary_3_desc = "Grow 3 Legendary flowers this week.",
			weekly_harvest_50_title = "Master Harvester",
			weekly_harvest_50_desc = "Harvest 50 flowers this week.",
			weekly_catch_15_title = "Butterfly Collector",
			weekly_catch_15_desc = "Catch 15 butterflies this week.",
			weekly_donate_10_title = "Museum Patron",
			weekly_donate_10_desc = "Donate 10 items to your museum this week.",
			weekly_trades_5_title = "Social Butterfly",
			weekly_trades_5_desc = "Complete 5 trades this week.",
			weekly_hybridize_5_title = "Botanical Scientist",
			weekly_hybridize_5_desc = "Hybridize 5 flowers this week.",
			weekly_befriend_5_title = "Cat Colony",
			weekly_befriend_5_desc = "Increase friendship with 5 cats this week.",
			weekly_water_100_title = "Dedicated Gardener",
			weekly_water_100_desc = "Water plants 100 times this week.",

			-- Streak labels
			streak_label = "Streak: %d days",
			streak_next = "Next: %s (%d days away)",

			-- Section headers
			daily_header = "Today's Quests",
			weekly_header = "Weekly Challenge",
		},
	},

	-- ===== NOTIFICATIONS =====
	notifications = {
		en = {
			flower_ready = "Your %s is ready to harvest!",
			cat_arrived = "A %s has wandered into your garden!",
			butterfly_spotted = "A %s butterfly appeared nearby!",
			trade_request = "%s wants to trade with you.",
			museum_visitor = "%s is visiting your museum!",
			quest_complete = "Quest Complete: %s",
			achievement_unlocked = "Achievement Unlocked: %s",
			reward_claimed = "Reward claimed!",
			level_up = "Garden Level Up! Now level %d.",
			rebirth_available = "You have reached level 50! Rebirth is available.",
			gift_received = "You received a gift from %s!",
			gifts_pending = "You have %d gifts waiting!",
			seasonal_event = "The %s event has started!",
			code_success = "Code redeemed successfully!",
			code_invalid = "That code is invalid or has expired.",
			code_already_used = "You have already used this code.",
		},
	},

	-- ===== SHOP =====
	shop = {
		en = {
			seeds_tab = "Seeds",
			cosmetics_tab = "Cosmetics",
			decorations_tab = "Decorations",
			game_passes_tab = "Game Passes",
			dewdrops_tab = "Dewdrops",
			purchased = "Purchased!",
			cannot_afford = "Not enough currency.",
			already_owned = "Already owned.",
		},
	},

	-- ===== TRADING =====
	trading = {
		en = {
			trade_request_title = "Trade Request",
			trade_request_message = "%s wants to trade!",
			accept = "Accept",
			decline = "Decline",
			waiting_for_other = "Waiting for the other player...",
			both_confirmed = "Both confirmed!",
			trade_complete = "Trade complete!",
			trade_cancelled = "Trade cancelled.",
			your_items = "Your Items",
			their_items = "Their Items",
			add_item = "Add Item",
			confirm_trade = "Confirm Trade",
		},
	},

	-- ===== SETTINGS =====
	settings = {
		en = {
			title = "Settings",
			music_volume = "Music Volume",
			sfx_volume = "Sound Effects",
			language = "Language",
			notifications_toggle = "Notifications",
			trade_requests = "Trade Requests",
			trade_everyone = "Everyone",
			trade_friends = "Friends Only",
			trade_nobody = "Nobody",
			garden_visitors = "Garden Visitors",
			visitors_yes = "Everyone",
			visitors_friends = "Friends Only",
			visitors_no = "Nobody",
			show_fps = "Show FPS",
			promo_codes = "Promo Codes",
			credits = "Credits",
			game_info = "Wildbloom is a cozy garden collector game.\nGrow flowers, attract cats and butterflies,\ncurate your museum, and trade with friends!",
		},
	},

	-- ===== FLOWER NAMES =====
	flowers = {
		en = {
			Petalune = "Petalune", Sunbright = "Sunbright", Dewdrop = "Dewdrop",
			Cloverbloom = "Cloverbloom", Puffrose = "Puffrose", Honeyveil = "Honeyveil",
			Mossbell = "Mossbell", Coralbud = "Coralbud", Starwisp = "Starwisp",
			Frostbell = "Frostbell", Embervine = "Embervine", TwilightRose = "Twilight Rose",
			VelvetOrchid = "Velvet Orchid", Windchime = "Windchime", HoneydewLily = "Honeydew Lily",
			Blushpetal = "Blushpetal", Moonpetal = "Moonpetal", Crystalbloom = "Crystalbloom",
			Duskbloom = "Duskbloom", Cinderflare = "Cinderflare", Mistwalker = "Mistwalker",
			CoralreefDahlia = "Coralreef Dahlia", AuroraBlossom = "Aurora Blossom", Dreamweaver = "Dreamweaver",
			Thunderpetal = "Thunderpetal", Silkveil = "Silkveil", AbyssalLotus = "Abyssal Lotus",
			SolsticeCrown = "Solstice Crown", EtherealWisteria = "Ethereal Wisteria", Phoenixfire = "Phoenixfire",
			Voidbloom = "Voidbloom", Celestine = "Celestine", SakuraPetalune = "Sakura Petalune",
			SpringMoonpetal = "Spring Moonpetal", GoldenSunbright = "Golden Sunbright", TropicalCoralreefDahlia = "Tropical Coralreef Dahlia",
			AmberEmbervine = "Amber Embervine", HarvestCrown = "Harvest Crown", FrostCelestine = "Frost Celestine",
			EvergreenMossbell = "Evergreen Mossbell",
		},
	},

	-- ===== CAT NAMES =====
	cats = {
		en = {
			MeadowTabby = "Meadow Tabby", Marmalade = "Marmalade", RaindropShorthair = "Raindrop Shorthair",
			LuckyCalico = "Lucky Calico", PersianFloof = "Persian Floof", HoneybeeCat = "Honeybee Cat",
			ForestMau = "Forest Mau", PeachMunchkin = "Peach Munchkin", MoonbeamSiamese = "Moonbeam Siamese",
			Snowpaw = "Snowpaw", CinderBobtail = "Cinder Bobtail", DuskRagdoll = "Dusk Ragdoll",
			RoyalBengalMix = "Royal Bengal Mix", BreezeScottishFold = "Breeze Scottish Fold", GardenSphinx = "Garden Sphinx",
			SakuraBobtail = "Sakura Bobtail", PhantomWhisper = "Phantom Whisper", DiamondShorthair = "Diamond Shorthair",
			NebulaCat = "Nebula Cat", AshBengal = "Ash Bengal", GhostCurl = "Ghost Curl",
			TidePoolTabby = "Tide Pool Tabby", AuroraRex = "Aurora Rex", SandmanSphinx = "Sandman Sphinx",
			StormChaser = "Storm Chaser", SilkPersian = "Silk Persian", DeepCurrent = "Deep Current",
			Equinox = "Equinox", WisteriaSpirit = "Wisteria Spirit", PhoenixCat = "Phoenix Cat",
			VoidWalker = "Void Walker", Celestial = "Celestial",
		},
	},

	-- ===== BUTTERFLY NAMES =====
	butterflies = {
		en = {
			PaintedLady = "Painted Lady", Monarch = "Monarch", BlueMorpho = "Blue Morpho",
			GreenHairstreak = "Green Hairstreak", CabbageWhite = "Cabbage White", Swallowtail = "Swallowtail",
			SpeckledWood = "Speckled Wood", LunarMoth = "Lunar Moth", ArcticFritillary = "Arctic Fritillary",
			ScarletTanagerMoth = "Scarlet Tanager Moth", PurpleEmperor = "Purple Emperor", OrchidMantisMoth = "Orchid Mantis Moth",
			CloudlessSulphur = "Cloudless Sulphur", Glasswing = "Glasswing", RoseSkipper = "Rose Skipper",
			LunaMoth = "Luna Moth", GlassSwallowtail = "Glass Swallowtail", StarflightMoth = "Starflight Moth",
			PhoenixWing = "Phoenix Wing", PhantomSkipper = "Phantom Skipper", SeaSprite = "Sea Sprite",
			PrismMonarch = "Prism Monarch", DreamersWing = "Dreamer's Wing", VoltWing = "Volt Wing",
			GossamerWing = "Gossamer Wing", AbyssalBlue = "Abyssal Blue", SolsticeMorpho = "Solstice Morpho",
			SpiritDancer = "Spirit Dancer", InfernoMoth = "Inferno Moth", EventHorizon = "Event Horizon",
			InfinityWing = "Infinity Wing",
		},
	},

	-- ===== CURATOR NPC REACTIONS =====
	curator = {
		en = {
			-- By rarity
			common_reaction = "Every collection starts with the basics. Thank you for this lovely addition!",
			uncommon_reaction = "Oh, how charming! This one has a special quality about it.",
			rare_reaction = "What a find! This will look wonderful on display.",
			epic_reaction = "Incredible! Visitors will come from far and wide to see this.",
			legendary_reaction = "I am speechless! A truly legendary specimen. The museum is honored.",
			mythic_reaction = "In all my years... I never thought I would see one of these. This is extraordinary!",

			-- General
			greeting = "Welcome to the museum! Take a look around.",
			thank_you = "Thank you for your generous donation!",
			come_back = "Come back anytime! There is always room for more discoveries.",
			wing_progress = "The %s is coming along nicely. Keep it up!",
		},
	},
}

-- Get a localized string
function LocalizationManager.Get(category, key, locale)
	locale = locale or currentLocale

	local categoryTable = StringTables[category]
	if not categoryTable then
		return "[" .. category .. "." .. key .. "]"
	end

	-- Try requested locale
	local localeTable = categoryTable[locale]
	if localeTable and localeTable[key] then
		local value = localeTable[key]
		-- Strip [TODO] prefix for display (it is a marker for translators)
		if string.sub(value, 1, 6) == "[TODO]" then
			return string.sub(value, 8)
		end
		return value
	end

	-- Fallback to English
	local enTable = categoryTable["en"]
	if enTable and enTable[key] then
		return enTable[key]
	end

	-- Key not found
	return "[" .. category .. "." .. key .. "]"
end

-- Format a localized string with arguments (string.format style)
function LocalizationManager.Format(category, key, locale, ...)
	local template = LocalizationManager.Get(category, key, locale)
	local success, result = pcall(string.format, template, ...)
	if success then
		return result
	end
	return template
end

-- Set the current locale
function LocalizationManager.SetLocale(locale)
	for _, supported in ipairs(LocalizationManager.SupportedLanguages) do
		if supported == locale then
			currentLocale = locale
			return true
		end
	end
	return false
end

-- Get current locale
function LocalizationManager.GetLocale()
	return currentLocale
end

-- Get all supported language names for the settings dropdown
function LocalizationManager.GetLanguageNames()
	return {
		{ code = "en", name = "English" },
		{ code = "es", name = "Espanol" },
		{ code = "pt", name = "Portugues" },
		{ code = "fr", name = "Francais" },
		{ code = "ja", name = "日本語" },
		{ code = "ko", name = "한국어" },
		{ code = "zh-cn", name = "简体中文" },
	}
end

-- Global shorthand
_G.Localize = function(category, key, ...)
	if select("#", ...) > 0 then
		return LocalizationManager.Format(category, key, currentLocale, ...)
	end
	return LocalizationManager.Get(category, key, currentLocale)
end

return LocalizationManager
