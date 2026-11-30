-- MuseumConfig.lua (ModuleScript in ServerStorage)
-- Museum layout, display slots, milestones, and curator dialogue for Wildbloom

local MuseumConfig = {}

-- ============ WING DEFINITIONS ============

MuseumConfig.Wings = {
	-- BOTANICAL HALL: organized by biome, one display slot per flower
	{
		id = "BotanicalHall",
		name = "Botanical Hall",
		description = "A grand hall showcasing every flower species, organized by the biome where each one grows.",
		acceptsType = "flower",
		sections = {
			{
				sectionId = "biome_meadow",
				label = "Meadow Collection",
				displaySlots = {
					{ slotId = "bh_daisy", label = "Daisy", acceptsItemId = "daisy" },
					{ slotId = "bh_dandelion", label = "Dandelion", acceptsItemId = "dandelion" },
					{ slotId = "bh_clover", label = "Clover", acceptsItemId = "clover" },
					{ slotId = "bh_buttercup", label = "Buttercup", acceptsItemId = "buttercup" },
					{ slotId = "bh_poppy", label = "Poppy", acceptsItemId = "poppy" },
					{ slotId = "bh_marigold", label = "Marigold", acceptsItemId = "marigold" },
					{ slotId = "bh_tulip", label = "Tulip", acceptsItemId = "tulip" },
					{ slotId = "bh_lavender", label = "Lavender", acceptsItemId = "lavender" },
					{ slotId = "bh_peony", label = "Peony", acceptsItemId = "peony" },
					{ slotId = "bh_snapdragon", label = "Snapdragon", acceptsItemId = "snapdragon" },
				},
			},
			{
				sectionId = "biome_forest",
				label = "Forest Collection",
				displaySlots = {
					{ slotId = "bh_bluebell", label = "Bluebell", acceptsItemId = "bluebell" },
					{ slotId = "bh_violet", label = "Violet", acceptsItemId = "violet" },
					{ slotId = "bh_iris", label = "Iris", acceptsItemId = "iris" },
					{ slotId = "bh_lily", label = "Lily", acceptsItemId = "lily" },
					{ slotId = "bh_camellia", label = "Camellia", acceptsItemId = "camellia" },
				},
			},
			{
				sectionId = "biome_tropical",
				label = "Tropical Collection",
				displaySlots = {
					{ slotId = "bh_zinnia", label = "Zinnia", acceptsItemId = "zinnia" },
					{ slotId = "bh_orchid", label = "Orchid", acceptsItemId = "orchid" },
					{ slotId = "bh_gardenia", label = "Gardenia", acceptsItemId = "gardenia" },
					{ slotId = "bh_jasmine", label = "Jasmine", acceptsItemId = "jasmine" },
					{ slotId = "bh_lotus", label = "Lotus", acceptsItemId = "lotus" },
					{ slotId = "bh_bird_of_paradise", label = "Bird of Paradise", acceptsItemId = "bird_of_paradise" },
					{ slotId = "bh_passionflower", label = "Passionflower", acceptsItemId = "passionflower" },
				},
			},
			{
				sectionId = "biome_desert",
				label = "Desert Collection",
				displaySlots = {
					{ slotId = "bh_protea", label = "Protea", acceptsItemId = "protea" },
					{ slotId = "bh_fire_lily", label = "Fire Lily", acceptsItemId = "fire_lily" },
				},
			},
			{
				sectionId = "biome_arctic",
				label = "Arctic Collection",
				displaySlots = {
					{ slotId = "bh_crystal_rose", label = "Crystal Rose", acceptsItemId = "crystal_rose" },
				},
			},
			{
				sectionId = "biome_enchanted",
				label = "Enchanted Collection",
				displaySlots = {
					{ slotId = "bh_moonflower", label = "Moonflower", acceptsItemId = "moonflower" },
					{ slotId = "bh_ghost_orchid", label = "Ghost Orchid", acceptsItemId = "ghost_orchid" },
					{ slotId = "bh_aurora_bloom", label = "Aurora Bloom", acceptsItemId = "aurora_bloom" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "BotanistApron", title = "Budding Botanist" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 25, cosmetic = "FloralCrown" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 50, cosmetic = "BotanicalLens" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 100, cosmetic = "BotanicalHallPlaque", title = "Master Botanist" } },
		},
	},

	-- CAT LOUNGE: one spot per cat species
	{
		id = "CatLounge",
		name = "Cat Lounge",
		description = "A cozy room where your befriended cats relax and play. Visitors love watching them.",
		acceptsType = "cat",
		sections = {
			{
				sectionId = "cats_all",
				label = "Cat Collection",
				displaySlots = {
					{ slotId = "cl_tabby", label = "Tabby", acceptsItemId = "tabby" },
					{ slotId = "cl_calico", label = "Calico", acceptsItemId = "calico" },
					{ slotId = "cl_tuxedo", label = "Tuxedo", acceptsItemId = "tuxedo" },
					{ slotId = "cl_ginger", label = "Ginger", acceptsItemId = "ginger" },
					{ slotId = "cl_gray_shorthair", label = "Gray Shorthair", acceptsItemId = "gray_shorthair" },
					{ slotId = "cl_white_persian", label = "White Persian", acceptsItemId = "white_persian" },
					{ slotId = "cl_siamese", label = "Siamese", acceptsItemId = "siamese" },
					{ slotId = "cl_maine_coon", label = "Maine Coon", acceptsItemId = "maine_coon" },
					{ slotId = "cl_ragdoll", label = "Ragdoll", acceptsItemId = "ragdoll" },
					{ slotId = "cl_bengal", label = "Bengal", acceptsItemId = "bengal" },
					{ slotId = "cl_scottish_fold", label = "Scottish Fold", acceptsItemId = "scottish_fold" },
					{ slotId = "cl_russian_blue", label = "Russian Blue", acceptsItemId = "russian_blue" },
					{ slotId = "cl_abyssinian", label = "Abyssinian", acceptsItemId = "abyssinian" },
					{ slotId = "cl_munchkin", label = "Munchkin", acceptsItemId = "munchkin" },
					{ slotId = "cl_sphinx", label = "Sphinx", acceptsItemId = "sphinx" },
					{ slotId = "cl_turkish_van", label = "Turkish Van", acceptsItemId = "turkish_van" },
					{ slotId = "cl_savannah", label = "Savannah", acceptsItemId = "savannah" },
					{ slotId = "cl_snow_leopard_cat", label = "Snow Leopard Cat", acceptsItemId = "snow_leopard_cat" },
					{ slotId = "cl_golden_british", label = "Golden British", acceptsItemId = "golden_british" },
					{ slotId = "cl_crystal_cat", label = "Crystal Cat", acceptsItemId = "crystal_cat" },
					{ slotId = "cl_aurora_cat", label = "Aurora Cat", acceptsItemId = "aurora_cat" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "CatPawSlippers", title = "Cat Friend" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 25, cosmetic = "CatEarHeadband" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 50, cosmetic = "CatWhiskerFacePaint" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 100, cosmetic = "CatLoungeKey", title = "Cat Whisperer" } },
		},
	},

	-- BUTTERFLY CONSERVATORY: glass cases for each butterfly
	{
		id = "ButterflyConservatory",
		name = "Butterfly Conservatory",
		description = "A glass-domed room where your caught butterflies are preserved in beautiful display cases.",
		acceptsType = "butterfly",
		sections = {
			{
				sectionId = "butterflies_all",
				label = "Butterfly Collection",
				displaySlots = {
					{ slotId = "bc_cabbage_white", label = "Cabbage White", acceptsItemId = "cabbage_white" },
					{ slotId = "bc_painted_lady", label = "Painted Lady", acceptsItemId = "painted_lady" },
					{ slotId = "bc_monarch", label = "Monarch", acceptsItemId = "monarch" },
					{ slotId = "bc_clouded_yellow", label = "Clouded Yellow", acceptsItemId = "clouded_yellow" },
					{ slotId = "bc_red_admiral", label = "Red Admiral", acceptsItemId = "red_admiral" },
					{ slotId = "bc_meadow_brown", label = "Meadow Brown", acceptsItemId = "meadow_brown" },
					{ slotId = "bc_swallowtail", label = "Swallowtail", acceptsItemId = "swallowtail" },
					{ slotId = "bc_blue_morpho", label = "Blue Morpho", acceptsItemId = "blue_morpho" },
					{ slotId = "bc_peacock", label = "Peacock Butterfly", acceptsItemId = "peacock" },
					{ slotId = "bc_comma", label = "Comma Butterfly", acceptsItemId = "comma" },
					{ slotId = "bc_glasswing", label = "Glasswing", acceptsItemId = "glasswing" },
					{ slotId = "bc_birdwing", label = "Birdwing", acceptsItemId = "birdwing" },
					{ slotId = "bc_purple_emperor", label = "Purple Emperor", acceptsItemId = "purple_emperor" },
					{ slotId = "bc_atlas_moth", label = "Atlas Moth", acceptsItemId = "atlas_moth" },
					{ slotId = "bc_luna_moth", label = "Luna Moth", acceptsItemId = "luna_moth" },
					{ slotId = "bc_sunset_moth", label = "Sunset Moth", acceptsItemId = "sunset_moth" },
					{ slotId = "bc_emerald_swallowtail", label = "Emerald Swallowtail", acceptsItemId = "emerald_swallowtail" },
					{ slotId = "bc_ghost_moth", label = "Ghost Moth", acceptsItemId = "ghost_moth" },
					{ slotId = "bc_diamond_blue", label = "Diamond Blue", acceptsItemId = "diamond_blue" },
					{ slotId = "bc_prismatic_wing", label = "Prismatic Wing", acceptsItemId = "prismatic_wing" },
					{ slotId = "bc_starlight_flutter", label = "Starlight Flutter", acceptsItemId = "starlight_flutter" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "ButterflyNet", title = "Bug Catcher" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 25, cosmetic = "ButterflyHairpin" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 50, cosmetic = "ButterflyWings" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 100, cosmetic = "ConservatoryKey", title = "Lepidopterist" } },
		},
	},

	-- SEASONAL GALLERY: rotating exhibits for limited items
	{
		id = "SeasonalGallery",
		name = "Seasonal Gallery",
		description = "A rotating exhibition space for limited-time items from seasonal events.",
		acceptsType = "seasonal",
		sections = {
			{
				sectionId = "seasonal_displays",
				label = "Seasonal Exhibits",
				displaySlots = {
					{ slotId = "sg_1", label = "Exhibit 1", acceptsItemId = nil },
					{ slotId = "sg_2", label = "Exhibit 2", acceptsItemId = nil },
					{ slotId = "sg_3", label = "Exhibit 3", acceptsItemId = nil },
					{ slotId = "sg_4", label = "Exhibit 4", acceptsItemId = nil },
					{ slotId = "sg_5", label = "Exhibit 5", acceptsItemId = nil },
					{ slotId = "sg_6", label = "Exhibit 6", acceptsItemId = nil },
					{ slotId = "sg_7", label = "Exhibit 7", acceptsItemId = nil },
					{ slotId = "sg_8", label = "Exhibit 8", acceptsItemId = nil },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 1000 } },
			{ percent = 50, reward = { petals = 3000, dewdrops = 15 } },
			{ percent = 75, reward = { petals = 5000, dewdrops = 30 } },
			{ percent = 100, reward = { petals = 15000, dewdrops = 75, cosmetic = "SeasonalGalleryFrame", title = "Season Keeper" } },
		},
	},
}

-- ============ CURATOR NPC DIALOGUE ============
-- Warm, enthusiastic, cozy tone. Random selection from the list each time.

MuseumConfig.CuratorDialogue = {
	-- Greetings (when player enters museum)
	greeting = {
		"Welcome back to the museum! I was just arranging some displays.",
		"Oh, hello there! Come to admire the collection?",
		"The museum feels a little brighter with you here.",
		"Good to see you! Have you found anything new for us?",
		"Welcome, welcome! Every visit makes this place feel more alive.",
	},

	-- Reactions to flower donations
	flower = {
		Common = {
			"Every collection starts somewhere. This one is lovely.",
			"A wonderful addition. Even the simplest flowers have their charm.",
			"Thank you! This will look perfect in the Botanical Hall.",
		},
		Uncommon = {
			"Oh, how nice! You do not see these every day.",
			"What a find. The colors are quite striking up close.",
			"This one will catch visitors' eyes, I am sure of it.",
		},
		Rare = {
			"My goodness, a rare specimen! This is going front and center.",
			"Remarkable. The detail on these petals is extraordinary.",
			"I have been hoping someone would bring one of these in. Thank you.",
		},
		Epic = {
			"I can hardly believe it. An epic bloom, right here in our museum!",
			"This is the kind of flower botanists travel the world to see.",
			"Absolutely stunning. This deserves its own spotlight.",
		},
		Legendary = {
			"A legendary flower... I need a moment. This is breathtaking.",
			"In all my years of curating, I have seen very few of these.",
			"The museum will be famous for this exhibit alone. Thank you.",
		},
		Mythic = {
			"I... I am speechless. A mythic bloom. Right here. In our museum.",
			"This changes everything. People will travel from across the world to see this.",
			"I have read about these in old botanical texts. I never thought I would see one in person.",
		},
	},

	-- Reactions to cat additions
	cat = {
		Common = {
			"A new friend for the lounge! The others will be happy.",
			"Welcome, little one. Make yourself comfortable.",
			"The Cat Lounge just got cozier.",
		},
		Uncommon = {
			"What a beautiful cat. The visitors will adore this one.",
			"Look at those markings. Quite the distinguished guest.",
			"The other cats seem curious about the newcomer. Good sign.",
		},
		Rare = {
			"A rare breed! The Cat Lounge is becoming quite exclusive.",
			"I have never seen one this close before. Magnificent.",
			"This cat has an air of mystery about it. How fitting for a museum.",
		},
		Epic = {
			"An epic cat... the lounge will never be the same. In the best way.",
			"I think this one might become the star of the whole museum.",
			"The other cats are both impressed and slightly jealous, I think.",
		},
		Legendary = {
			"A legendary cat in our humble museum. I could cry.",
			"This creature is the stuff of stories. And it is here, with us.",
			"The Cat Lounge has officially become the museum's main attraction.",
		},
		Mythic = {
			"A mythic cat. I am witnessing something that happens once in a lifetime.",
			"The sparkle in its fur... this is not just a cat. This is magic.",
			"Our museum will be spoken of for generations because of this moment.",
		},
	},

	-- Reactions to butterfly donations
	butterfly = {
		Common = {
			"A lovely butterfly for the conservatory. The glass case is waiting.",
			"Simple and beautiful. Nature's everyday art.",
			"The collection grows! Each one adds something special.",
		},
		Uncommon = {
			"The wing pattern on this one is remarkable. Well caught.",
			"Not many people notice these in the wild. Good eye.",
			"This will look wonderful under the conservatory lights.",
		},
		Rare = {
			"A rare butterfly! The conservatory needed exactly this.",
			"The iridescence on these wings is something else entirely.",
			"Visitors will press their noses right up to this case. I guarantee it.",
		},
		Epic = {
			"An epic butterfly. The conservatory is becoming world-class.",
			"I have only ever seen these in photographs. Until now.",
			"The other butterflies look almost plain next to this one. Almost.",
		},
		Legendary = {
			"A legendary butterfly... displayed right here. I am overcome.",
			"These wings tell a story of patience and perfect timing. Thank you.",
			"The conservatory has reached a level I never dared dream of.",
		},
		Mythic = {
			"A mythic butterfly. The conservatory will glow with its presence.",
			"I did not think one of these could be caught. You proved me wrong.",
			"This is the crown jewel of our entire museum. Truly.",
		},
	},

	-- Reactions to seasonal item donations
	seasonal = {
		"A seasonal treasure! These become more valuable with every passing year.",
		"Limited items like this make the gallery truly special.",
		"Visitors will love seeing what the seasons have brought us.",
		"This piece captures a moment in time. That is what museums are for.",
	},

	-- Museum milestone reactions
	milestone = {
		"You have reached a milestone! The museum thanks you from the bottom of its halls.",
		"Look how far we have come. The collection is growing beautifully.",
		"Another milestone reached! You are building something truly wonderful here.",
		"I could not be prouder of this museum. And it is all thanks to you.",
	},

	-- Museum fully complete
	complete = {
		"Every display is filled. Every wing is complete. This museum is a masterpiece.",
		"You did it. A complete museum. I do not have the words. Thank you.",
	},
}

-- ============ HELPERS ============

-- Get a wing config by ID
function MuseumConfig.GetWing(wingId: string)
	for _, wing in ipairs(MuseumConfig.Wings) do
		if wing.id == wingId then
			return wing
		end
	end
	return nil
end

-- Get total display slot count for a wing
function MuseumConfig.GetSlotCount(wingId: string): number
	local wing = MuseumConfig.GetWing(wingId)
	if not wing then return 0 end

	local count = 0
	for _, section in ipairs(wing.sections) do
		count = count + #section.displaySlots
	end
	return count
end

-- Get total display slot count across all wings
function MuseumConfig.GetTotalSlotCount(): number
	local total = 0
	for _, wing in ipairs(MuseumConfig.Wings) do
		total = total + MuseumConfig.GetSlotCount(wing.id)
	end
	return total
end

-- Get a random curator dialogue for a donation
function MuseumConfig.GetDonationDialogue(itemType: string, rarity: string): string
	local dialoguePool = nil

	if itemType == "flower" and MuseumConfig.CuratorDialogue.flower[rarity] then
		dialoguePool = MuseumConfig.CuratorDialogue.flower[rarity]
	elseif itemType == "cat" and MuseumConfig.CuratorDialogue.cat[rarity] then
		dialoguePool = MuseumConfig.CuratorDialogue.cat[rarity]
	elseif itemType == "butterfly" and MuseumConfig.CuratorDialogue.butterfly[rarity] then
		dialoguePool = MuseumConfig.CuratorDialogue.butterfly[rarity]
	elseif itemType == "seasonal" then
		dialoguePool = MuseumConfig.CuratorDialogue.seasonal
	end

	if dialoguePool and #dialoguePool > 0 then
		return dialoguePool[math.random(1, #dialoguePool)]
	end

	return "Thank you for this wonderful donation."
end

-- Get a random greeting
function MuseumConfig.GetGreeting(): string
	local pool = MuseumConfig.CuratorDialogue.greeting
	return pool[math.random(1, #pool)]
end

return MuseumConfig
