-- MuseumConfig.lua (ModuleScript in ServerStorage)
-- Museum layout, display slots, milestones, and curator dialogue for CatBloom

local MuseumConfig = {}

-- ============ WING DEFINITIONS ============

MuseumConfig.Wings = {
	-- BOTANICAL HALL: organized by thematic family (bible Part 6), one display slot per flower
	{
		id = "BotanicalHall",
		name = "Botanical Hall",
		description = "A grand hall showcasing every flower species, arranged in themed family displays.",
		acceptsType = "flower",
		sections = {
			{
				sectionId = "family_meadow",
				label = "Cottage Garden: The Meadow Basics",
				displaySlots = {
					{ slotId = "bh_Petalune", label = "Petalune", acceptsItemId = "Petalune" },
					{ slotId = "bh_Sunbright", label = "Sunbright", acceptsItemId = "Sunbright" },
					{ slotId = "bh_Cloverbloom", label = "Cloverbloom", acceptsItemId = "Cloverbloom" },
					{ slotId = "bh_Puffrose", label = "Puffrose", acceptsItemId = "Puffrose" },
				},
			},
			{
				sectionId = "family_night",
				label = "Night Garden Alcove",
				displaySlots = {
					{ slotId = "bh_Starwisp", label = "Starwisp", acceptsItemId = "Starwisp" },
					{ slotId = "bh_Moonpetal", label = "Moonpetal", acceptsItemId = "Moonpetal" },
					{ slotId = "bh_Duskbloom", label = "Duskbloom", acceptsItemId = "Duskbloom" },
					{ slotId = "bh_AbyssalLotus", label = "Abyssal Lotus", acceptsItemId = "AbyssalLotus" },
					{ slotId = "bh_Voidbloom", label = "Voidbloom", acceptsItemId = "Voidbloom" },
				},
			},
			{
				sectionId = "family_ember",
				label = "Volcanic Rock Display: The Ember Collection",
				displaySlots = {
					{ slotId = "bh_Embervine", label = "Embervine", acceptsItemId = "Embervine" },
					{ slotId = "bh_Cinderflare", label = "Cinderflare", acceptsItemId = "Cinderflare" },
					{ slotId = "bh_Thunderpetal", label = "Thunderpetal", acceptsItemId = "Thunderpetal" },
					{ slotId = "bh_Phoenixfire", label = "Phoenixfire", acceptsItemId = "Phoenixfire" },
				},
			},
			{
				sectionId = "family_gossamer",
				label = "Floating Silk Display: The Gossamer Set",
				displaySlots = {
					{ slotId = "bh_Windchime", label = "Windchime", acceptsItemId = "Windchime" },
					{ slotId = "bh_Mistwalker", label = "Mistwalker", acceptsItemId = "Mistwalker" },
					{ slotId = "bh_Silkveil", label = "Silkveil", acceptsItemId = "Silkveil" },
					{ slotId = "bh_EtherealWisteria", label = "Ethereal Wisteria", acceptsItemId = "EtherealWisteria" },
				},
			},
			{
				sectionId = "family_crystal",
				label = "Crystal Cave: The Crystal Garden",
				displaySlots = {
					{ slotId = "bh_Frostbell", label = "Frostbell", acceptsItemId = "Frostbell" },
					{ slotId = "bh_Crystalbloom", label = "Crystalbloom", acceptsItemId = "Crystalbloom" },
					{ slotId = "bh_Celestine", label = "Celestine", acceptsItemId = "Celestine" },
				},
			},
			{
				sectionId = "family_waters",
				label = "Aquatic Display: The Deep Waters",
				displaySlots = {
					{ slotId = "bh_Dewdrop", label = "Dewdrop", acceptsItemId = "Dewdrop" },
					{ slotId = "bh_CoralreefDahlia", label = "Coralreef Dahlia", acceptsItemId = "CoralreefDahlia" },
				},
			},
			{
				sectionId = "grand_gallery",
				label = "Grand Gallery",
				displaySlots = {
					{ slotId = "bh_Honeyveil", label = "Honeyveil", acceptsItemId = "Honeyveil" },
					{ slotId = "bh_Mossbell", label = "Mossbell", acceptsItemId = "Mossbell" },
					{ slotId = "bh_Coralbud", label = "Coralbud", acceptsItemId = "Coralbud" },
					{ slotId = "bh_TwilightRose", label = "Twilight Rose", acceptsItemId = "TwilightRose" },
					{ slotId = "bh_VelvetOrchid", label = "Velvet Orchid", acceptsItemId = "VelvetOrchid" },
					{ slotId = "bh_HoneydewLily", label = "Honeydew Lily", acceptsItemId = "HoneydewLily" },
					{ slotId = "bh_Blushpetal", label = "Blushpetal", acceptsItemId = "Blushpetal" },
					{ slotId = "bh_AuroraBlossom", label = "Aurora Blossom", acceptsItemId = "AuroraBlossom" },
					{ slotId = "bh_Dreamweaver", label = "Dreamweaver", acceptsItemId = "Dreamweaver" },
					{ slotId = "bh_SolsticeCrown", label = "Solstice Crown", acceptsItemId = "SolsticeCrown" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "BotanistApron", title = "Budding Botanist" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 100, cosmetic = "FloralCrown" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 200, cosmetic = "BotanicalLens" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 400, cosmetic = "BotanicalHallPlaque", title = "Master Botanist" } },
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
					{ slotId = "cl_MeadowTabby", label = "Meadow Tabby", acceptsItemId = "MeadowTabby" },
					{ slotId = "cl_Marmalade", label = "Marmalade", acceptsItemId = "Marmalade" },
					{ slotId = "cl_RaindropShorthair", label = "Raindrop Shorthair", acceptsItemId = "RaindropShorthair" },
					{ slotId = "cl_LuckyCalico", label = "Lucky Calico", acceptsItemId = "LuckyCalico" },
					{ slotId = "cl_PersianFloof", label = "Persian Floof", acceptsItemId = "PersianFloof" },
					{ slotId = "cl_HoneybeeCat", label = "Honeybee Cat", acceptsItemId = "HoneybeeCat" },
					{ slotId = "cl_ForestMau", label = "Forest Mau", acceptsItemId = "ForestMau" },
					{ slotId = "cl_PeachMunchkin", label = "Peach Munchkin", acceptsItemId = "PeachMunchkin" },
					{ slotId = "cl_MoonbeamSiamese", label = "Moonbeam Siamese", acceptsItemId = "MoonbeamSiamese" },
					{ slotId = "cl_Snowpaw", label = "Snowpaw", acceptsItemId = "Snowpaw" },
					{ slotId = "cl_CinderBobtail", label = "Cinder Bobtail", acceptsItemId = "CinderBobtail" },
					{ slotId = "cl_DuskRagdoll", label = "Dusk Ragdoll", acceptsItemId = "DuskRagdoll" },
					{ slotId = "cl_RoyalBengalMix", label = "Royal Bengal Mix", acceptsItemId = "RoyalBengalMix" },
					{ slotId = "cl_BreezeScottishFold", label = "Breeze Scottish Fold", acceptsItemId = "BreezeScottishFold" },
					{ slotId = "cl_GardenSphinx", label = "Garden Sphinx", acceptsItemId = "GardenSphinx" },
					{ slotId = "cl_SakuraBobtail", label = "Sakura Bobtail", acceptsItemId = "SakuraBobtail" },
					{ slotId = "cl_PhantomWhisper", label = "Phantom Whisper", acceptsItemId = "PhantomWhisper" },
					{ slotId = "cl_DiamondShorthair", label = "Diamond Shorthair", acceptsItemId = "DiamondShorthair" },
					{ slotId = "cl_NebulaCat", label = "Nebula Cat", acceptsItemId = "NebulaCat" },
					{ slotId = "cl_AshBengal", label = "Ash Bengal", acceptsItemId = "AshBengal" },
					{ slotId = "cl_GhostCurl", label = "Ghost Curl", acceptsItemId = "GhostCurl" },
					{ slotId = "cl_TidePoolTabby", label = "Tide Pool Tabby", acceptsItemId = "TidePoolTabby" },
					{ slotId = "cl_AuroraRex", label = "Aurora Rex", acceptsItemId = "AuroraRex" },
					{ slotId = "cl_SandmanSphinx", label = "Sandman Sphinx", acceptsItemId = "SandmanSphinx" },
					{ slotId = "cl_StormChaser", label = "Storm Chaser", acceptsItemId = "StormChaser" },
					{ slotId = "cl_SilkPersian", label = "Silk Persian", acceptsItemId = "SilkPersian" },
					{ slotId = "cl_DeepCurrent", label = "Deep Current", acceptsItemId = "DeepCurrent" },
					{ slotId = "cl_Equinox", label = "Equinox", acceptsItemId = "Equinox" },
					{ slotId = "cl_WisteriaSpirit", label = "Wisteria Spirit", acceptsItemId = "WisteriaSpirit" },
					{ slotId = "cl_PhoenixCat", label = "Phoenix Cat", acceptsItemId = "PhoenixCat" },
					{ slotId = "cl_VoidWalker", label = "Void Walker", acceptsItemId = "VoidWalker" },
					{ slotId = "cl_Celestial", label = "Celestial", acceptsItemId = "Celestial" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "CatPawSlippers", title = "Cat Friend" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 100, cosmetic = "CatEarHeadband" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 200, cosmetic = "CatWhiskerFacePaint" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 400, cosmetic = "CatLoungeKey", title = "Cat Whisperer" } },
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
					{ slotId = "bc_PaintedLady", label = "Painted Lady", acceptsItemId = "PaintedLady" },
					{ slotId = "bc_Monarch", label = "Monarch", acceptsItemId = "Monarch" },
					{ slotId = "bc_BlueMorpho", label = "Blue Morpho", acceptsItemId = "BlueMorpho" },
					{ slotId = "bc_GreenHairstreak", label = "Green Hairstreak", acceptsItemId = "GreenHairstreak" },
					{ slotId = "bc_CabbageWhite", label = "Cabbage White", acceptsItemId = "CabbageWhite" },
					{ slotId = "bc_Swallowtail", label = "Swallowtail", acceptsItemId = "Swallowtail" },
					{ slotId = "bc_SpeckledWood", label = "Speckled Wood", acceptsItemId = "SpeckledWood" },
					{ slotId = "bc_LunarMoth", label = "Lunar Moth", acceptsItemId = "LunarMoth" },
					{ slotId = "bc_ArcticFritillary", label = "Arctic Fritillary", acceptsItemId = "ArcticFritillary" },
					{ slotId = "bc_ScarletTanagerMoth", label = "Scarlet Tanager Moth", acceptsItemId = "ScarletTanagerMoth" },
					{ slotId = "bc_PurpleEmperor", label = "Purple Emperor", acceptsItemId = "PurpleEmperor" },
					{ slotId = "bc_OrchidMantisMoth", label = "Orchid Mantis Moth", acceptsItemId = "OrchidMantisMoth" },
					{ slotId = "bc_CloudlessSulphur", label = "Cloudless Sulphur", acceptsItemId = "CloudlessSulphur" },
					{ slotId = "bc_Glasswing", label = "Glasswing", acceptsItemId = "Glasswing" },
					{ slotId = "bc_RoseSkipper", label = "Rose Skipper", acceptsItemId = "RoseSkipper" },
					{ slotId = "bc_LunaMoth", label = "Luna Moth", acceptsItemId = "LunaMoth" },
					{ slotId = "bc_GlassSwallowtail", label = "Glass Swallowtail", acceptsItemId = "GlassSwallowtail" },
					{ slotId = "bc_StarflightMoth", label = "Starflight Moth", acceptsItemId = "StarflightMoth" },
					{ slotId = "bc_PhoenixWing", label = "Phoenix Wing", acceptsItemId = "PhoenixWing" },
					{ slotId = "bc_PhantomSkipper", label = "Phantom Skipper", acceptsItemId = "PhantomSkipper" },
					{ slotId = "bc_SeaSprite", label = "Sea Sprite", acceptsItemId = "SeaSprite" },
					{ slotId = "bc_PrismMonarch", label = "Prism Monarch", acceptsItemId = "PrismMonarch" },
					{ slotId = "bc_DreamersWing", label = "Dreamer's Wing", acceptsItemId = "DreamersWing" },
					{ slotId = "bc_VoltWing", label = "Volt Wing", acceptsItemId = "VoltWing" },
					{ slotId = "bc_GossamerWing", label = "Gossamer Wing", acceptsItemId = "GossamerWing" },
					{ slotId = "bc_AbyssalBlue", label = "Abyssal Blue", acceptsItemId = "AbyssalBlue" },
					{ slotId = "bc_SolsticeMorpho", label = "Solstice Morpho", acceptsItemId = "SolsticeMorpho" },
					{ slotId = "bc_SpiritDancer", label = "Spirit Dancer", acceptsItemId = "SpiritDancer" },
					{ slotId = "bc_InfernoMoth", label = "Inferno Moth", acceptsItemId = "InfernoMoth" },
					{ slotId = "bc_EventHorizon", label = "Event Horizon", acceptsItemId = "EventHorizon" },
					{ slotId = "bc_InfinityWing", label = "Infinity Wing", acceptsItemId = "InfinityWing" },
				},
			},
		},
		milestones = {
			{ percent = 25, reward = { petals = 2000, cosmetic = "ButterflyNet", title = "Bug Catcher" } },
			{ percent = 50, reward = { petals = 5000, dewdrops = 100, cosmetic = "ButterflyHairpin" } },
			{ percent = 75, reward = { petals = 10000, dewdrops = 200, cosmetic = "ButterflyWings" } },
			{ percent = 100, reward = { petals = 25000, dewdrops = 400, cosmetic = "ConservatoryKey", title = "Lepidopterist" } },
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
			{ percent = 50, reward = { petals = 3000, dewdrops = 60 } },
			{ percent = 75, reward = { petals = 5000, dewdrops = 120 } },
			{ percent = 100, reward = { petals = 15000, dewdrops = 300, cosmetic = "SeasonalGalleryFrame", title = "Season Keeper" } },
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

-- Get the reward for reaching a completion milestone in a wing.
-- threshold is a fraction: 0.25, 0.5, 0.75 or 1.
function MuseumConfig.GetMilestoneReward(wingId: string, threshold: number)
	local wing = MuseumConfig.GetWing(wingId)
	if not wing or not wing.milestones then
		return nil
	end
	local percent = math.floor(threshold * 100 + 0.5)
	for _, milestone in ipairs(wing.milestones) do
		if milestone.percent == percent then
			return milestone.reward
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
