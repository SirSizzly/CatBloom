-- RebirthSystem.server.lua (ServerScriptService)
-- Prestige/rebirth mechanic for Wildbloom. Integrated with PlayerDataManager.
-- Exposes _G.GetRebirthMultipliers(player) for other systems.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RequestRebirthInfoRemote = Remotes:WaitForChild("RequestRebirthInfo")
local ConfirmRebirthRemote = Remotes:WaitForChild("ConfirmRebirth")
local RebirthCompletedRemote = Remotes:WaitForChild("RebirthCompleted")

local REQUIRED_LEVEL = 50
local GROWTH_SPEED_BONUS = 0.10
local LUCK_BONUS = 0.05
local SELL_PRICE_BONUS = 0.15

local REBIRTH_TIERS = {
	{ name = "Seedling", minRebirths = 1, maxRebirths = 1, aura = "SeedlingAura", cosmetics = { "SeedlingBadge", "SeedlingHat" }, seeds = { "GoldenPetaluneSeed" } },
	{ name = "Sprout", minRebirths = 2, maxRebirths = 3, aura = "SproutAura", cosmetics = { "SproutBadge", "SproutScarf" }, seeds = { "GoldenPetaluneSeed", "CrystalbloomSeed" } },
	{ name = "Gardener", minRebirths = 4, maxRebirths = 6, aura = "GardenerAura", cosmetics = { "GardenerBadge", "GardenerApron" }, seeds = { "GoldenPetaluneSeed", "CrystalbloomSeed", "StarbloomSeed" } },
	{ name = "Botanist", minRebirths = 7, maxRebirths = 10, aura = "BotanistAura", cosmetics = { "BotanistBadge", "BotanistLabCoat" }, seeds = { "GoldenPetaluneSeed", "CrystalbloomSeed", "StarbloomSeed", "NebulaPetalSeed" } },
	{ name = "Master Curator", minRebirths = 11, maxRebirths = math.huge, aura = "MasterCuratorAura", cosmetics = { "MasterCuratorCrown", "MasterCuratorCape" }, seeds = { "GoldenPetaluneSeed", "CrystalbloomSeed", "StarbloomSeed", "NebulaPetalSeed", "EternalBloomSeed" } },
}

local function getTier(count)
	for _, tier in ipairs(REBIRTH_TIERS) do
		if count >= tier.minRebirths and count <= tier.maxRebirths then return tier end
	end
	return REBIRTH_TIERS[#REBIRTH_TIERS]
end

local function calcMultipliers(count)
	return {
		growthSpeed = 1 + (count * GROWTH_SPEED_BONUS),
		luck = 1 + (count * LUCK_BONUS),
		sellPrice = 1 + (count * SELL_PRICE_BONUS),
	}
end

_G.GetRebirthMultipliers = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.rebirth then return { growthSpeed = 1, luck = 1, sellPrice = 1 } end
	return data.rebirth.multipliers or calcMultipliers(data.rebirth.count or 0)
end

_G.GetRebirthCount = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	return data and data.rebirth and data.rebirth.count or 0
end

RequestRebirthInfoRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return { eligible = false, reason = "Data not loaded." } end

	local level = data.garden and data.garden.level or 0
	local count = data.rebirth and data.rebirth.count or 0

	if level < REQUIRED_LEVEL then
		return { eligible = false, reason = "Need garden level " .. REQUIRED_LEVEL .. ". You are level " .. level .. ".", currentLevel = level, requiredLevel = REQUIRED_LEVEL }
	end

	local next = count + 1
	local curMult = calcMultipliers(count)
	local nextMult = calcMultipliers(next)
	local nextTier = getTier(next)
	local curTier = count > 0 and getTier(count) or nil

	return {
		eligible = true, currentRebirths = count, nextRebirthNumber = next,
		currentTier = curTier and curTier.name or "None", nextTier = nextTier.name,
		tierChanged = curTier == nil or curTier.name ~= nextTier.name,
		willReset = { "Planted flowers (plots cleared)", "Petals (reset to 0)", "Garden level (reset to 1)", "Decorations (returned to inventory)" },
		willKeep = { "Museum donations", "Collection progress", "Cats and butterflies", "Cosmetics and achievements", "Dewdrops", "Quest streak" },
		currentMultipliers = { growthSpeed = string.format("%.0f%%", (curMult.growthSpeed - 1) * 100), luck = string.format("%.0f%%", (curMult.luck - 1) * 100), sellPrice = string.format("%.0f%%", (curMult.sellPrice - 1) * 100) },
		nextMultipliers = { growthSpeed = string.format("+%.0f%%", (nextMult.growthSpeed - 1) * 100), luck = string.format("+%.0f%%", (nextMult.luck - 1) * 100), sellPrice = string.format("+%.0f%%", (nextMult.sellPrice - 1) * 100) },
		newSeeds = nextTier.seeds, newCosmetics = nextTier.cosmetics, newAura = nextTier.aura,
	}
end

ConfirmRebirthRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return { success = false, message = "Data not loaded." } end

	local level = data.garden and data.garden.level or 0
	if level < REQUIRED_LEVEL then return { success = false, message = "Garden level too low." } end

	local count = data.rebirth and data.rebirth.count or 0
	local newCount = count + 1
	local tier = getTier(newCount)
	local multipliers = calcMultipliers(newCount)

	-- Reset garden
	data.garden.level = 1
	data.garden.exp = 0
	data.garden.plots = {}

	-- Reset Petals
	data.currency.petals = 0

	-- Return decorations to inventory
	if data.decorations and data.decorations.placed then
		for _, decoration in ipairs(data.decorations.placed) do
			_G.PlayerData.AddItem(player, "decorations", decoration.decoId)
		end
		data.decorations.placed = {}
	end

	-- Set rebirth data
	data.rebirth = { count = newCount, tier = tier.name, multipliers = multipliers }

	-- Unlock cosmetics
	for _, cosmetic in ipairs(tier.cosmetics) do
		_G.PlayerData.AddItem(player, "cosmetics", cosmetic)
	end

	-- Unlock exclusive seeds
	for _, seed in ipairs(tier.seeds) do
		_G.PlayerData.AddItem(player, "seeds", seed)
	end

	-- Achievement tracking
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "rebirthCount", 1)
	end

	-- Save
	if _G.PlayerData then _G.PlayerData.SaveData(player) end

	-- Notify client
	RebirthCompletedRemote:FireClient(player, { rebirthNumber = newCount, tierName = tier.name, multipliers = multipliers, aura = tier.aura })
	return { success = true, rebirthNumber = newCount, tierName = tier.name, multipliers = multipliers }
end

print("[RebirthSystem] Rebirth system initialized")
