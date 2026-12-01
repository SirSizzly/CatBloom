-- RarityConfig.lua (ModuleScript in ServerStorage)
-- Rarity tier definitions for all collectibles in Wildbloom

local RarityConfig = {}

RarityConfig.Tiers = {
	Common = {
		name = "Common",
		displayName = "Common",
		color = Color3.fromRGB(255, 255, 255),
		particleColor = Color3.fromRGB(220, 220, 220),
		weight = 40,
		glowEnabled = false,
		order = 1,
	},
	Uncommon = {
		name = "Uncommon",
		displayName = "Uncommon",
		color = Color3.fromRGB(127, 217, 127),
		particleColor = Color3.fromRGB(100, 200, 100),
		weight = 25,
		glowEnabled = false,
		order = 2,
	},
	Rare = {
		name = "Rare",
		displayName = "Rare",
		color = Color3.fromRGB(127, 179, 217),
		particleColor = Color3.fromRGB(100, 160, 220),
		weight = 18,
		glowEnabled = true,
		order = 3,
	},
	Epic = {
		name = "Epic",
		displayName = "Epic",
		color = Color3.fromRGB(199, 127, 217),
		particleColor = Color3.fromRGB(180, 100, 210),
		weight = 10,
		glowEnabled = true,
		order = 4,
	},
	Legendary = {
		name = "Legendary",
		displayName = "Legendary",
		color = Color3.fromRGB(245, 166, 35),
		particleColor = Color3.fromRGB(255, 180, 50),
		weight = 5,
		glowEnabled = true,
		order = 5,
	},
	Mythic = {
		name = "Mythic",
		displayName = "Mythic",
		color = Color3.fromRGB(255, 127, 179),
		particleColor = Color3.fromRGB(255, 150, 200),
		weight = 2,
		glowEnabled = true,
		order = 6,
	},
}

-- Ordered list for comparison operations
RarityConfig.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- Get the numeric order for a rarity name (1 = Common, 6 = Mythic)
function RarityConfig.GetOrder(rarityName: string): number
	local tier = RarityConfig.Tiers[rarityName]
	if tier then
		return tier.order
	end
	return 0
end

-- Check if rarityA is at least as rare as rarityB
function RarityConfig.IsAtLeast(rarityA: string, rarityB: string): boolean
	return RarityConfig.GetOrder(rarityA) >= RarityConfig.GetOrder(rarityB)
end

-- Pick a random rarity using the weight distribution
function RarityConfig.RollRarity(): string
	local totalWeight = 0
	for _, tier in pairs(RarityConfig.Tiers) do
		totalWeight = totalWeight + tier.weight
	end

	local roll = math.random() * totalWeight
	local cumulative = 0
	for _, rarityName in ipairs(RarityConfig.Order) do
		cumulative = cumulative + RarityConfig.Tiers[rarityName].weight
		if roll <= cumulative then
			return rarityName
		end
	end

	return "Common"
end

-- Get the full tier table (color, weight, order and so on) for a rarity name
function RarityConfig.GetByName(rarityName: string)
	return RarityConfig.Tiers[rarityName]
end

return RarityConfig
