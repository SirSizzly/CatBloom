-- GameInit.server.lua (ServerScriptService)
-- Master initialization script for CatBloom.
-- Sets up all RemoteEvents, then lets each system script self-initialize
-- via their own PlayerAdded connections. This script only creates the
-- shared communication layer (Remotes folder) and prints boot status.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

print("=== CatBloom Game Initializing ===")

------------------------------------------------------------------------
-- Step 1: Create the Remotes folder and all RemoteEvents/Functions
------------------------------------------------------------------------

local Remotes = Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = ReplicatedStorage

local function createRemoteEvent(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = Remotes
	return remote
end

local function createRemoteFunction(name)
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = Remotes
	return remote
end

-- Player Data
createRemoteFunction("GetPlayerData")
createRemoteEvent("PlayerDataUpdated")
createRemoteEvent("OfflineProgressReport")

-- Flower system
createRemoteEvent("PlantSeed")
createRemoteEvent("WaterPlant")
createRemoteEvent("HarvestFlower")
createRemoteEvent("HybridizeFlowers")
createRemoteEvent("GardenStateUpdate")
createRemoteFunction("GetGardenState")

-- Cat system
createRemoteEvent("CatSpawned")
createRemoteEvent("InteractWithCat")
createRemoteEvent("CatFriendshipUpdate")
createRemoteFunction("GetCats")

-- Butterfly system
createRemoteEvent("ButterflySpawned")
createRemoteEvent("AttemptCatch")
createRemoteEvent("ButterflyCaught")
createRemoteEvent("ButterflyCatchFailed")
createRemoteFunction("GetButterflies")
createRemoteFunction("ButterflyReady")       -- Start a swing round: the net comes out, the ring starts
createRemoteEvent("ButterflySwing")          -- The client says when it tapped
createRemoteEvent("ButterflySwingResult")    -- Clean or miss, and where the butterfly went
createRemoteEvent("HarvestStreak")           -- How long the harvest chain is, for the pill
createRemoteEvent("ServerBoosts")            -- The boosts running in this server, pushed on change
createRemoteFunction("GetServerBoosts")      -- The same, asked for on joining
createRemoteFunction("GetCompanionWear")     -- Wardrobe state for the bed card
createRemoteFunction("BuyCompanionWear")     -- Buy an item for Dewdrops
createRemoteFunction("EquipCompanionWear")   -- Put an owned item on or take it off
createRemoteFunction("GetTitles")            -- Earned titles for the picker
createRemoteFunction("SetTitle")             -- Wear a title over your name
createRemoteFunction("GetNextGoals")         -- The nearest few things worth doing
createRemoteFunction("GetGuestBook")         -- Who signed the book in the home you are in
createRemoteFunction("SignGuestBook")        -- A guest signs it, once a day

-- Museum system
createRemoteFunction("DonateToMuseum")
createRemoteFunction("GetMuseumState")
createRemoteEvent("MuseumUpdated")
createRemoteFunction("VisitMuseum")
createRemoteEvent("MuseumVisitStarted")
createRemoteEvent("CuratorDialogue")

-- Trading system
createRemoteEvent("TradeRequest")
createRemoteEvent("TradeResponse")
createRemoteEvent("TradeAddItem")
createRemoteEvent("TradeRemoveItem")
createRemoteEvent("TradeConfirm")
createRemoteEvent("TradeCancelled")
createRemoteEvent("TradeCompleted")
createRemoteFunction("GetTradeState")

-- Quest system
createRemoteFunction("GetQuests")
createRemoteFunction("ClaimQuestReward")
createRemoteEvent("QuestProgress")
createRemoteEvent("QuestCompleted")

-- Achievement system
createRemoteEvent("AchievementUnlocked")
createRemoteEvent("AchievementProgress")
createRemoteFunction("GetAchievements")

-- Decoration system
createRemoteFunction("PlaceDecoration")
createRemoteFunction("MoveDecoration")
createRemoteFunction("RotateDecoration")
createRemoteFunction("RemoveDecoration")
createRemoteFunction("GetDecorationLayout")
createRemoteEvent("DecorationUpdated")

-- Rebirth system
createRemoteFunction("RequestRebirthInfo")
createRemoteFunction("ConfirmRebirth")
createRemoteEvent("RebirthCompleted")

-- Tutorial system
createRemoteEvent("TutorialStep")
createRemoteEvent("TutorialAction")
createRemoteEvent("TutorialSkip")
createRemoteFunction("GetTutorialState")

-- Weather system
createRemoteEvent("WeatherUpdate")
createRemoteFunction("GetWeather")

-- Shop / Monetization
createRemoteFunction("BuySeed")
createRemoteFunction("BuyExchange")         -- Dewdrops for seeds or Petals
createRemoteFunction("BuyDecoration")
createRemoteFunction("BuyCosmetic")
createRemoteEvent("PurchaseCompleted")

-- Inventory
-- GetInventory was created here and no script ever answered it, so any
-- client that called it waited for ever. Nothing in the shipped client
-- does, and the Collection Book and the bag both have their own remotes,
-- so it is gone rather than given a handler nobody asked for.
-- createRemoteFunction("GetInventory")
createRemoteEvent("InventoryUpdated")

-- Collection book
createRemoteFunction("GetCollectionData")

-- Small sounds and puffs that mark a change in the world. Made here with the
-- rest of them so it is there before any client loads, because the first cue
-- a server fires is the cat walking in as the first player joins.
createRemoteEvent("WorldCue")

print("[GameInit] Remotes created: " .. #Remotes:GetChildren() .. " total")

------------------------------------------------------------------------
-- Step 2: Confirm system boot order
-- Each system script initializes itself via its own top-level code.
-- Roblox loads all ServerScriptService scripts in parallel, but they
-- WaitForChild on Remotes, which we just created. PlayerDataManager
-- is designed to load first (no remote dependencies). The others
-- wait for Remotes via WaitForChild, then connect their handlers.
------------------------------------------------------------------------

-- Print a checklist as globals become available
task.spawn(function()
	local systems = {
		{ name = "PlayerDataManager", global = "PlayerData" },
		{ name = "WeatherSystem", global = "GetWeather" },
		{ name = "QuestSystem", global = "QuestProgress" },
		{ name = "AchievementSystem", global = "AchievementCheck" },
		{ name = "RebirthSystem", global = "GetRebirthMultipliers" },
		{ name = "TutorialSystem", global = "TutorialAction" },
	}

	local maxWait = 15
	local waited = 0
	local allReady = false

	while waited < maxWait and not allReady do
		task.wait(1)
		waited = waited + 1
		allReady = true
		for _, sys in ipairs(systems) do
			if _G[sys.global] == nil then
				allReady = false
			end
		end
	end

	for _, sys in ipairs(systems) do
		local status = _G[sys.global] ~= nil and "OK" or "MISSING"
		print("[GameInit] " .. sys.name .. ": " .. status)
	end

	if allReady then
		print("=== CatBloom: All systems online ===")
	else
		warn("=== CatBloom: Some systems did not register in time ===")
	end
end)
