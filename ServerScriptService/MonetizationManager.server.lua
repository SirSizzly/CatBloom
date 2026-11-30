-- MonetizationManager.server.lua (ServerScriptService)
-- Game pass and developer product handling for Wildbloom.
-- Non-pushy: cosmetics and convenience only, never pay-to-win.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BuySeedRemote = Remotes:WaitForChild("BuySeed")
local BuyDecorationRemote = Remotes:WaitForChild("BuyDecoration")
local BuyCosmeticRemote = Remotes:WaitForChild("BuyCosmetic")
local PurchaseCompletedRemote = Remotes:WaitForChild("PurchaseCompleted")

------------------------------------------------------------------------
-- Game Pass IDs (replace these with real IDs from Roblox Creator Dashboard)
------------------------------------------------------------------------

local GAME_PASSES = {
	ExpandedGarden    = 0001,  -- More garden plots (12 -> 24)
	AutoHarvest       = 0002,  -- Flowers auto-harvest when ready
	ExtraCatSlots     = 0003,  -- More cats in garden at once (5 -> 10)
	MuseumExpansion   = 0004,  -- Extra display cases in museum
	VIPBundle         = 0005,  -- All passes combined at a discount
	DoubleLuck        = 0006,  -- 2x luck for rarer spawns
}

------------------------------------------------------------------------
-- Developer Product IDs (consumable purchases)
------------------------------------------------------------------------

local DEV_PRODUCTS = {
	SmallSeedPack  = 0101,  -- 5 random Uncommon seeds
	LargeSeedPack  = 0102,  -- 10 random seeds (mix of rarities)
	CosmeticBundle = 0103,  -- 3 random cosmetics
	MuseumTheme    = 0104,  -- Unlock a museum decoration theme
	Dewdrops50     = 0105,  -- 50 Dewdrops
	Dewdrops200    = 0106,  -- 200 Dewdrops
	Dewdrops500    = 0107,  -- 500 Dewdrops
}

------------------------------------------------------------------------
-- Process developer product receipts
------------------------------------------------------------------------

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local productId = receiptInfo.ProductId
	local handled = false

	if productId == DEV_PRODUCTS.Dewdrops50 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 50)
		handled = true

	elseif productId == DEV_PRODUCTS.Dewdrops200 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 200)
		handled = true

	elseif productId == DEV_PRODUCTS.Dewdrops500 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 500)
		handled = true

	elseif productId == DEV_PRODUCTS.SmallSeedPack then
		-- 5 random Uncommon seeds
		local uncommonSeeds = { "TulipSeed", "IrisSeed", "LavenderSeed", "PeonySeed", "SnapdragonSeed", "ZinniaSeed" }
		for _ = 1, 5 do
			local seedId = uncommonSeeds[math.random(1, #uncommonSeeds)]
			_G.PlayerData.AddItem(player, "seeds", seedId)
		end
		handled = true

	elseif productId == DEV_PRODUCTS.LargeSeedPack then
		-- 10 seeds: 4 Common, 3 Uncommon, 2 Rare, 1 Epic
		local commonSeeds = { "DaisySeed", "DandelionSeed", "CloverSeed", "ButtercupSeed", "BluebellSeed", "PoppySeed" }
		local uncommonSeeds = { "TulipSeed", "IrisSeed", "LavenderSeed", "PeonySeed", "SnapdragonSeed" }
		local rareSeeds = { "OrchidSeed", "LilySeed", "GardeniaSeed", "JasmineSeed" }
		local epicSeeds = { "LotusSeed", "BirdOfParadiseSeed", "ProteaSeed", "PassionflowerSeed" }

		for _ = 1, 4 do _G.PlayerData.AddItem(player, "seeds", commonSeeds[math.random(1, #commonSeeds)]) end
		for _ = 1, 3 do _G.PlayerData.AddItem(player, "seeds", uncommonSeeds[math.random(1, #uncommonSeeds)]) end
		for _ = 1, 2 do _G.PlayerData.AddItem(player, "seeds", rareSeeds[math.random(1, #rareSeeds)]) end
		_G.PlayerData.AddItem(player, "seeds", epicSeeds[math.random(1, #epicSeeds)])
		handled = true

	elseif productId == DEV_PRODUCTS.CosmeticBundle then
		local cosmetics = { "FlowerCrown", "GardenGloves", "ButterflyBow", "PastelOveralls", "CatEarHeadband", "BloomBackpack" }
		for _ = 1, 3 do
			_G.PlayerData.AddItem(player, "cosmetics", cosmetics[math.random(1, #cosmetics)])
		end
		handled = true

	elseif productId == DEV_PRODUCTS.MuseumTheme then
		_G.PlayerData.AddItem(player, "cosmetics", "MuseumTheme_Enchanted")
		handled = true
	end

	if handled then
		_G.PlayerData.SaveData(player)
		PurchaseCompletedRemote:FireClient(player, {
			productId = productId,
			success = true,
		})
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

MarketplaceService.ProcessReceipt = processReceipt

------------------------------------------------------------------------
-- Game pass ownership check (called by other systems)
------------------------------------------------------------------------

_G.HasGamePass = function(player, passName)
	local passId = GAME_PASSES[passName]
	if not passId or passId == 0 then
		return false
	end
	local success, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	return success and owns
end

------------------------------------------------------------------------
-- In-game shop: buy seeds with Petals
------------------------------------------------------------------------

-- Seed prices (Petals)
local SEED_PRICES = {
	DaisySeed = 10, DandelionSeed = 10, CloverSeed = 10, ButtercupSeed = 15,
	BluebellSeed = 15, PoppySeed = 15, MarigoldSeed = 20, VioletSeed = 20,
	TulipSeed = 50, IrisSeed = 50, LavenderSeed = 60, PeonySeed = 60,
	SnapdragonSeed = 70, ZinniaSeed = 70,
	OrchidSeed = 200, LilySeed = 200, GardeniaSeed = 250, JasmineSeed = 250, CamelliaSeed = 300,
	LotusSeed = 800, BirdOfParadiseSeed = 800, ProteaSeed = 1000, PassionflowerSeed = 1000,
	MoonflowerSeed = 3000, GhostOrchidSeed = 3000, FireLilySeed = 3500,
	CrystalRoseSeed = 10000, AuroraBloomSeed = 12000,
}

BuySeedRemote.OnServerInvoke = function(player, seedId)
	if type(seedId) ~= "string" then
		return { success = false, message = "Invalid seed." }
	end

	local price = SEED_PRICES[seedId]
	if not price then
		return { success = false, message = "Unknown seed." }
	end

	local currentPetals = _G.PlayerData and _G.PlayerData.GetCurrency(player, "petals") or 0
	if currentPetals < price then
		return { success = false, message = "Not enough Petals. You need " .. price .. " but have " .. currentPetals .. "." }
	end

	_G.PlayerData.RemoveCurrency(player, "petals", price)
	_G.PlayerData.AddItem(player, "seeds", seedId)

	-- Tutorial check
	if _G.TutorialAction then
		_G.TutorialAction(player, "bought_seed")
	end

	return { success = true, seedId = seedId, priceCharged = price }
end

------------------------------------------------------------------------
-- Buy decorations with Petals or Dewdrops
------------------------------------------------------------------------

BuyDecorationRemote.OnServerInvoke = function(player, decoId)
	if type(decoId) ~= "string" then
		return { success = false, message = "Invalid decoration." }
	end

	local ServerStorage = game:GetService("ServerStorage")
	local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))
	local decoData = DecorationDatabase.GetById(decoId)

	if not decoData then
		return { success = false, message = "Unknown decoration." }
	end

	-- Check seasonal availability
	if decoData.seasonal then
		local currentSeason = _G.GetSeason and _G.GetSeason() or "Spring"
		if decoData.seasonal ~= currentSeason then
			return { success = false, message = "This decoration is only available during " .. decoData.seasonal .. "." }
		end
	end

	-- Check Petals cost
	if decoData.costPetals and decoData.costPetals > 0 then
		local petals = _G.PlayerData and _G.PlayerData.GetCurrency(player, "petals") or 0
		if petals < decoData.costPetals then
			return { success = false, message = "Not enough Petals." }
		end
		_G.PlayerData.RemoveCurrency(player, "petals", decoData.costPetals)
	end

	-- Check Dewdrops cost
	if decoData.costDewdrops and decoData.costDewdrops > 0 then
		local dewdrops = _G.PlayerData and _G.PlayerData.GetCurrency(player, "dewdrops") or 0
		if dewdrops < decoData.costDewdrops then
			-- Refund Petals if already deducted
			if decoData.costPetals and decoData.costPetals > 0 then
				_G.PlayerData.AddCurrency(player, "petals", decoData.costPetals)
			end
			return { success = false, message = "Not enough Dewdrops." }
		end
		_G.PlayerData.RemoveCurrency(player, "dewdrops", decoData.costDewdrops)
	end

	_G.PlayerData.AddItem(player, "decorations", decoId)

	return { success = true, decoId = decoId }
end

------------------------------------------------------------------------
-- Game pass prompt handling
------------------------------------------------------------------------

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
	if wasPurchased then
		-- Notify the client to refresh UI
		PurchaseCompletedRemote:FireClient(player, {
			gamePassId = gamePassId,
			success = true,
		})

		-- Set game pass flag in player data for fast checks
		local data = _G.PlayerData and _G.PlayerData.GetData(player)
		if data then
			if not data.gamePasses then data.gamePasses = {} end
			for name, id in pairs(GAME_PASSES) do
				if id == gamePassId then
					data.gamePasses[name] = true
					break
				end
			end
		end
	end
end)

-- Cache game pass ownership on join
Players.PlayerAdded:Connect(function(player)
	task.wait(3)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return end
	if not data.gamePasses then data.gamePasses = {} end

	for name, id in pairs(GAME_PASSES) do
		if id > 0 then
			local success, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if success and owns then
				data.gamePasses[name] = true
			end
		end
	end
end)

print("[MonetizationManager] Monetization system initialized")
