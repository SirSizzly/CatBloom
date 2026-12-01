-- CodesSystem.server.lua (ServerScriptService)
-- Promo code redemption system for Wildbloom
-- Validates codes, tracks redemptions, grants rewards

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create code redemption remote
local RedeemCodeRemote = Remotes:FindFirstChild("RedeemCode")
if not RedeemCodeRemote then
	RedeemCodeRemote = Instance.new("RemoteFunction")
	RedeemCodeRemote.Name = "RedeemCode"
	RedeemCodeRemote.Parent = Remotes
end

-- DataStore for tracking global redemption counts
local codeRedemptionStore = nil
local storeSuccess, storeErr = pcall(function()
	codeRedemptionStore = DataStoreService:GetDataStore("WildbloomCodeRedemptions")
end)
if not storeSuccess then
	warn("Failed to get code redemption DataStore: " .. tostring(storeErr))
end

-- Code definitions
-- maxRedemptions: 0 = unlimited
-- expiresAt: 0 = never expires
local codeTable = {
	LAUNCH = {
		code = "LAUNCH",
		reward = { petals = 500 },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "500 Petals for launch day!",
	},
	WILDBLOOM = {
		code = "WILDBLOOM",
		reward = { seeds = { "MoonpetalSeed", "CrystalbloomSeed", "DuskbloomSeed" } },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "3 Rare flower seeds.",
	},
	COZY = {
		code = "COZY",
		reward = { dewdrops = 200 },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "200 Dewdrops to get cozy.",
	},
	MUSEUM = {
		code = "MUSEUM",
		reward = { cosmetics = { "CuratorsHat" } },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "Exclusive Curator's Hat cosmetic.",
	},
	BLOOM2026 = {
		code = "BLOOM2026",
		reward = { petals = 1000 },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "1,000 Petals to celebrate 2026!",
	},
	CATFRIEND = {
		code = "CATFRIEND",
		reward = { cats = { { id = "MoonbeamSiamese", rarity = "Uncommon" } } },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "A free Uncommon Moonbeam Siamese cat.",
	},
	BUTTERFLY = {
		code = "BUTTERFLY",
		reward = { petals = 100, seeds = { "PuffroseSeed" } },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "100 Petals and a Puffrose seed to attract butterflies.",
	},
	GARDEN = {
		code = "GARDEN",
		reward = { decorations = { "WoodenBench", "StoneLantern", "GardenGnome" } },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "3 garden decorations.",
	},
	WELCOME = {
		code = "WELCOME",
		reward = { petals = 300, seeds = { "PetaluneSeed", "SunbrightSeed", "DewdropSeed", "CloverbloomSeed", "PuffroseSeed" }, dewdrops = 50 },
		maxRedemptions = 0,
		expiresAt = 0,
		active = true,
		description = "Starter pack with seeds, Petals, and Dewdrops.",
	},
	SECRET = {
		code = "SECRET",
		reward = { seeds = { "VoidbloomSeed" } },
		maxRedemptions = 500,
		expiresAt = 0,
		active = true,
		description = "A Mythic Voidbloom seed. Limited to 500 redemptions!",
	},
}

-- Get global redemption count for a code
local function getGlobalRedemptionCount(codeKey)
	if not codeRedemptionStore then
		return 0
	end

	local success, count = pcall(function()
		return codeRedemptionStore:GetAsync("count_" .. codeKey)
	end)

	if success and count then
		return count
	end
	return 0
end

-- Increment global redemption count
local function incrementGlobalRedemptionCount(codeKey)
	if not codeRedemptionStore then
		return
	end

	local success, err = pcall(function()
		codeRedemptionStore:IncrementAsync("count_" .. codeKey, 1)
	end)

	if not success then
		warn("Failed to increment redemption count for " .. codeKey .. ": " .. tostring(err))
	end
end

-- Check if player has already redeemed a code
local function hasPlayerRedeemed(player, codeKey)
	if not _G.PlayerData or not _G.PlayerData.GetData then
		return false
	end

	local data = _G.PlayerData.GetData(player)
	if not data then
		return false
	end

	local redeemedCodes = data.redeemedCodes or {}
	for _, redeemed in ipairs(redeemedCodes) do
		if redeemed == codeKey then
			return true
		end
	end

	return false
end

-- Record that a player redeemed a code
local function recordRedemption(player, codeKey)
	if not _G.PlayerData or not _G.PlayerData.GetData then
		return
	end

	local data = _G.PlayerData.GetData(player)
	if not data then
		return
	end

	if not data.redeemedCodes then
		data.redeemedCodes = {}
	end

	table.insert(data.redeemedCodes, codeKey)
end

-- Grant rewards to a player
local function grantRewards(player, reward)
	local granted = {}

	if reward.petals and reward.petals > 0 then
		if _G.PlayerData and _G.PlayerData.AddCurrency then
			_G.PlayerData.AddCurrency(player, "petals", reward.petals)
		end
		granted.petals = reward.petals
	end

	if reward.dewdrops and reward.dewdrops > 0 then
		if _G.PlayerData and _G.PlayerData.AddCurrency then
			_G.PlayerData.AddCurrency(player, "dewdrops", reward.dewdrops)
		end
		granted.dewdrops = reward.dewdrops
	end

	if reward.seeds then
		if _G.PlayerData and _G.PlayerData.AddItem then
			for _, seedId in ipairs(reward.seeds) do
				_G.PlayerData.AddItem(player, "seeds", { id = seedId, quantity = 1 })
			end
		end
		granted.seeds = reward.seeds
	end

	if reward.cosmetics then
		if _G.PlayerData and _G.PlayerData.AddItem then
			for _, cosmeticId in ipairs(reward.cosmetics) do
				_G.PlayerData.AddItem(player, "cosmetics", { id = cosmeticId })
			end
		end
		granted.cosmetics = reward.cosmetics
	end

	if reward.decorations then
		if _G.PlayerData and _G.PlayerData.AddItem then
			for _, decoId in ipairs(reward.decorations) do
				_G.PlayerData.AddItem(player, "decorations", { id = decoId })
			end
		end
		granted.decorations = reward.decorations
	end

	if reward.cats then
		if _G.PlayerData and _G.PlayerData.AddItem then
			for _, catInfo in ipairs(reward.cats) do
				_G.PlayerData.AddItem(player, "cats", catInfo)
			end
		end
		granted.cats = reward.cats
	end

	return granted
end

-- Validate and redeem a code
local function redeemCode(player, inputCode)
	if not inputCode or type(inputCode) ~= "string" then
		return { success = false, message = "Please enter a code." }
	end

	-- Normalize: uppercase, trim whitespace
	local codeKey = string.upper(string.gsub(inputCode, "%s+", ""))

	-- Look up the code
	local codeData = codeTable[codeKey]
	if not codeData then
		return { success = false, message = "Invalid code." }
	end

	-- Check if active
	if not codeData.active then
		return { success = false, message = "This code is no longer active." }
	end

	-- Check expiration
	if codeData.expiresAt > 0 and os.time() > codeData.expiresAt then
		return { success = false, message = "This code has expired." }
	end

	-- Check if player already redeemed
	if hasPlayerRedeemed(player, codeKey) then
		return { success = false, message = "You have already redeemed this code." }
	end

	-- Check global redemption limit
	if codeData.maxRedemptions > 0 then
		local currentCount = getGlobalRedemptionCount(codeKey)
		if currentCount >= codeData.maxRedemptions then
			return { success = false, message = "This code has reached its redemption limit." }
		end
	end

	-- All checks passed. Grant rewards.
	local granted = grantRewards(player, codeData.reward)

	-- Record the redemption
	recordRedemption(player, codeKey)
	incrementGlobalRedemptionCount(codeKey)

	-- Send notification
	if _G.Notify then
		_G.Notify(player, {
			type = "RewardClaimed",
			title = "Code Redeemed!",
			message = codeData.description,
			priority = "Normal",
		})
	end

	-- Log to analytics
	if _G.LogAnalytics then
		_G.LogAnalytics("CodeRedeemed", player, { code = codeKey })
	end

	return {
		success = true,
		message = "Code redeemed successfully!",
		rewards = granted,
		description = codeData.description,
	}
end

-- Handle client requests
RedeemCodeRemote.OnServerInvoke = function(player, inputCode)
	-- Rate limit: one code attempt per 2 seconds
	if _G.RateCheck and not _G.RateCheck(player, "RedeemCode") then
		return { success = false, message = "Please wait a moment before trying again." }
	end

	return redeemCode(player, inputCode)
end

-- Global API for adding codes dynamically (for future events)
_G.AddCode = function(codeData)
	if not codeData or not codeData.code then
		return false
	end

	local key = string.upper(codeData.code)
	codeTable[key] = {
		code = key,
		reward = codeData.reward or {},
		maxRedemptions = codeData.maxRedemptions or 0,
		expiresAt = codeData.expiresAt or 0,
		active = codeData.active ~= false,
		description = codeData.description or "Promo code reward.",
	}

	return true
end

-- Global API for deactivating a code
_G.DeactivateCode = function(codeKey)
	local key = string.upper(codeKey)
	if codeTable[key] then
		codeTable[key].active = false
		return true
	end
	return false
end

print("[Wildbloom] CodesSystem initialized with " .. tostring(#(function() local c=0; for _ in pairs(codeTable) do c=c+1 end; return c end)()) .. " codes")
