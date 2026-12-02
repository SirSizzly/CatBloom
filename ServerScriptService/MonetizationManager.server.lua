-- MonetizationManager.server.lua (ServerScriptService)
-- Game pass and developer product handling for CatBloom.
-- Non-pushy: cosmetics and convenience only, never pay-to-win.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BuySeedRemote = Remotes:WaitForChild("BuySeed")
local BuyDecorationRemote = Remotes:WaitForChild("BuyDecoration")
local BuyCosmeticRemote = Remotes:WaitForChild("BuyCosmetic")
local PurchaseCompletedRemote = Remotes:WaitForChild("PurchaseCompleted")

local ServerStorage = game:GetService("ServerStorage")
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))

-- Seed IDs for every flower of a rarity, read from FlowerDatabase so the
-- lists can never drift from the flower catalog.
local function seedsOfRarity(rarity)
	local seeds = {}
	for _, flower in ipairs(FlowerDatabase.GetByRarity(rarity)) do
		table.insert(seeds, FlowerDatabase.GetSeedId(flower.id))
	end
	return seeds
end

------------------------------------------------------------------------
-- Game Pass IDs (replace these with real IDs from Roblox Creator Dashboard)
------------------------------------------------------------------------

local GAME_PASSES = {
	ExpandedGarden    = 0001,  -- More garden plots (12 -> 24)
	AutoHarvest       = 0002,  -- Flowers auto-harvest when ready
	ExtraCatSlots     = 0003,  -- Cat team of 7 instead of 5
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
	-- Dewdrop packs, on Grow a Garden's curve: the small pack is poor value
	-- and the big one nearly three times better per Robux, which is what
	-- moves a buyer up the ladder. 100 for 49, 250 for 99, 1,000 for 325,
	-- 5,000 for 895.
	Dewdrops100    = 0105,
	Dewdrops250    = 0106,
	Dewdrops1000   = 0107,
	Dewdrops5000   = 0113,
	-- Server boosts: one buyer, everyone in the server gets it. ServerBoosts
	-- runs them; these are only the product IDs that light them.
	GoldenHour     = 0108,
	Sunshower      = 0109,
	CatParade      = 0110,
	ButterflyBloom = 0111,
	RainbowRain    = 0112,
}
local BOOST_PRODUCTS = { "GoldenHour", "Sunshower", "CatParade", "ButterflyBloom", "RainbowRain" }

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

	if productId == DEV_PRODUCTS.Dewdrops100 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 100)
		handled = true

	elseif productId == DEV_PRODUCTS.Dewdrops250 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 250)
		handled = true

	elseif productId == DEV_PRODUCTS.Dewdrops1000 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 1000)
		handled = true

	elseif productId == DEV_PRODUCTS.Dewdrops5000 then
		_G.PlayerData.AddCurrency(player, "dewdrops", 5000)
		handled = true

	elseif productId == DEV_PRODUCTS.SmallSeedPack then
		-- 5 random Uncommon seeds
		local uncommonSeeds = seedsOfRarity("Uncommon")
		for _ = 1, 5 do
			local seedId = uncommonSeeds[math.random(1, #uncommonSeeds)]
			_G.PlayerData.AddItem(player, "seeds", seedId)
		end
		handled = true

	elseif productId == DEV_PRODUCTS.LargeSeedPack then
		-- 10 seeds: 4 Common, 3 Uncommon, 2 Rare, 1 Epic
		local commonSeeds = seedsOfRarity("Common")
		local uncommonSeeds = seedsOfRarity("Uncommon")
		local rareSeeds = seedsOfRarity("Rare")
		local epicSeeds = seedsOfRarity("Epic")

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
	else
		for _, key in ipairs(BOOST_PRODUCTS) do
			if productId == DEV_PRODUCTS[key] and _G.ActivateServerBoost then
				handled = _G.ActivateServerBoost(key, player) == true
				break
			end
		end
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

-- IDs below this are the placeholders above, not real passes or products.
-- Never send a placeholder to Roblox: ID 1 to 107 are other people's real assets.
local PLACEHOLDER_ID_LIMIT = 100000

local function isRealId(id)
	return type(id) == "number" and id >= PLACEHOLDER_ID_LIMIT
end

local PASS_INFO = {
	{ key = "ExpandedGarden", name = "Expanded Garden", robux = 299, description = "Grow in 24 plots, up from 12." },
	{ key = "AutoHarvest", name = "Auto Harvest", robux = 199, description = "Flowers harvest themselves when ready." },
	{ key = "ExtraCatSlots", name = "Extra Cat Slots", robux = 149, description = "Two more cats on your team: 7 instead of 5." },
	{ key = "MuseumExpansion", name = "Museum Expansion", robux = 249, description = "Extra display cases in your museum." },
	{ key = "DoubleLuck", name = "Double Luck", robux = 399, description = "Better odds for rare cats, butterflies and hybrids." },
	{ key = "VIPBundle", name = "VIP Bundle", robux = 699, description = "Every pass in one bundle." },
}

local ownedPasses = {}  -- userId -> { passKey = true }

-- Mirror ownership into the player's save so other systems can read data.gamePasses
local function applyPasses(player)
	local owned = ownedPasses[player.UserId] or {}
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data then
		data.gamePasses = data.gamePasses or {}
		for _, info in ipairs(PASS_INFO) do
			data.gamePasses[info.key] = (owned[info.key] or owned.VIPBundle) and true or nil
		end
	end
	if _G.RefreshPlayerLot then
		_G.RefreshPlayerLot(player)
	end
end

-- Asks Roblox which passes the player owns. Yields, so it runs once on join.
local function refreshPasses(player)
	local owned = {}
	for passKey, passId in pairs(GAME_PASSES) do
		if isRealId(passId) then
			local success, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			if success and owns then
				owned[passKey] = true
			end
		end
	end
	if not player.Parent then
		return
	end
	ownedPasses[player.UserId] = owned

	-- Player data may still be loading
	for _ = 1, 40 do
		if _G.PlayerData and _G.PlayerData.GetData(player) then
			break
		end
		task.wait(0.5)
	end
	applyPasses(player)
end

-- Instant answer from the cache. Safe to call from anywhere, never yields.
_G.HasGamePass = function(player, passName)
	local owned = ownedPasses[player.UserId]
	if not owned then
		return false
	end
	return (owned[passName] or owned.VIPBundle) and true or false
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	for passKey, id in pairs(GAME_PASSES) do
		if id == passId and isRealId(id) then
			ownedPasses[player.UserId] = ownedPasses[player.UserId] or {}
			ownedPasses[player.UserId][passKey] = true
			applyPasses(player)
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	task.spawn(refreshPasses, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(refreshPasses, player)
end
Players.PlayerRemoving:Connect(function(player)
	ownedPasses[player.UserId] = nil
end)

------------------------------------------------------------------------
-- Shop catalog for the shop screen
------------------------------------------------------------------------

local function ensureRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local GetShopInventoryRemote = ensureRemote("GetShopInventory", "RemoteFunction")

local DEWDROP_PACKS = {
	{ key = "Dewdrops100", name = "100 Dewdrops", robux = 49, description = "A small bottle of Dewdrops." },
	{ key = "Dewdrops250", name = "250 Dewdrops", robux = 99, description = "A jar of Dewdrops. 25% more per Robux." },
	{ key = "Dewdrops1000", name = "1,000 Dewdrops", robux = 325, description = "A whole barrel. 50% more per Robux." },
	{ key = "Dewdrops5000", name = "5,000 Dewdrops", robux = 895, description = "The rain barrel. Best value, 2.7x the small bottle." },
}

GetShopInventoryRemote.OnServerInvoke = function(player, tabName)
	local items = {}

	if tabName == "Seeds" then
		for _, flower in ipairs(FlowerDatabase.GetShopFlowers()) do
			table.insert(items, {
				id = FlowerDatabase.GetSeedId(flower.id),
				name = flower.name .. " Seed",
				rarity = flower.rarity,
				color = flower.color,
				costPetals = flower.seedPrice,
			})
		end

	elseif tabName == "Decor" then
		local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))
		local season = _G.GetSeason and _G.GetSeason() or nil
		for _, deco in ipairs(DecorationDatabase.Decorations) do
			if not deco.seasonal or deco.seasonal == season then
				table.insert(items, {
					id = deco.id,
					name = deco.name,
					rarity = deco.rarity,
					costPetals = deco.costPetals,
					costDewdrops = deco.costDewdrops,
				})
			end
		end

	elseif tabName == "Passes" then
		for _, info in ipairs(PASS_INFO) do
			local passId = GAME_PASSES[info.key]
			table.insert(items, {
				name = info.name,
				description = info.description,
				robux = info.robux,
				gamePassId = isRealId(passId) and passId or nil,
				owned = _G.HasGamePass(player, info.key),
			})
		end

	elseif tabName == "Dewdrops" then
		for _, pack in ipairs(DEWDROP_PACKS) do
			local productId = DEV_PRODUCTS[pack.key]
			table.insert(items, {
				name = pack.name,
				description = pack.description,
				robux = pack.robux,
				productId = isRealId(productId) and productId or nil,
				owned = false,
			})
		end

	elseif tabName == "Boosts" then
		for _, boost in ipairs(_G.ServerBoostCatalog and _G.ServerBoostCatalog() or {}) do
			local productId = DEV_PRODUCTS[boost.key]
			table.insert(items, {
				key = boost.key,
				name = boost.name,
				description = boost.line,
				robux = boost.robux,
				productId = isRealId(productId) and productId or nil,
				owned = false,
			})
		end
	end
	-- "Cosmetics" has no catalog yet and returns an empty list

	return items
end

BuyCosmeticRemote.OnServerInvoke = function(_player, _cosmeticId)
	return { success = false, message = "Cosmetics are not in the shop yet." }
end

------------------------------------------------------------------------
-- In-game shop: buy seeds with Petals
------------------------------------------------------------------------

-- Seed prices (Petals) for what the shop stocks: FlowerDatabase.ShopRarities
-- decides that (Common and Uncommon). Rare is the cart's; above that is
-- hybridization only, as set out in the Flower Design Bible.
local SEED_PRICES = {}
local BULK_COUNTS = { [1] = true, [5] = true }
for _, flower in ipairs(FlowerDatabase.GetShopFlowers()) do
	SEED_PRICES[FlowerDatabase.GetSeedId(flower.id)] = flower.seedPrice
end

BuySeedRemote.OnServerInvoke = function(player, seedId, count)
	if type(seedId) ~= "string" then
		return { success = false, message = "Invalid seed." }
	end
	count = (type(count) == "number" and BULK_COUNTS[count]) and count or 1

	local each = SEED_PRICES[seedId]
	if not each then
		return { success = false, message = "Unknown seed." }
	end
	local price = each * count

	local currentPetals = _G.PlayerData and _G.PlayerData.GetCurrency(player, "petals") or 0
	if currentPetals < price then
		return { success = false, message = "Not enough Petals. You need " .. price .. " but have " .. currentPetals .. "." }
	end

	_G.PlayerData.RemoveCurrency(player, "petals", price)
	for _ = 1, count do
		_G.PlayerData.AddItem(player, "seeds", seedId)
	end

	-- Tutorial check
	if _G.TutorialAction then
		_G.TutorialAction(player, "bought_seed")
	end

	return { success = true, seedId = seedId, count = count, priceCharged = price }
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

-- Ownership flags are kept by the pass cache earlier in this file. This only
-- tells the client to refresh its shop screen.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
	if wasPurchased then
		PurchaseCompletedRemote:FireClient(player, {
			gamePassId = gamePassId,
			success = true,
		})
	end
end)

print("[MonetizationManager] Monetization system initialized")
