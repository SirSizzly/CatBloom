-- NOTE (Dec 2026): this module is NOT used at runtime and nothing requires it.
-- Remotes are created by ServerScriptService/GameInit.server.lua, and newer
-- systems create their own. The list below is an early draft whose names
-- differ from the real ones. Do not write client code against it.

-- RemoteSetup.lua (ModuleScript in ReplicatedStorage)
-- Creates all RemoteEvents and RemoteFunctions used by Wildbloom
-- Call RemoteSetup.Init() from GameInit.server.lua on the server

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteSetup = {}

-- All remote definitions grouped by system
-- "Event" creates a RemoteEvent, "Function" creates a RemoteFunction
local REMOTES = {
	-- Garden system
	{ name = "PlantSeed", type = "Event" },
	{ name = "WaterPlant", type = "Event" },
	{ name = "HarvestFlower", type = "Event" },
	{ name = "HybridizeFlowers", type = "Event" },
	{ name = "GetGardenState", type = "Function" },
	{ name = "GardenUpdate", type = "Event" },

	-- Cat system
	{ name = "InteractCat", type = "Event" },
	{ name = "GetCats", type = "Function" },
	{ name = "CatSpawned", type = "Event" },
	{ name = "CatUpdate", type = "Event" },

	-- Butterfly system
	{ name = "AttemptCatch", type = "Event" },
	{ name = "ButterflySpawned", type = "Event" },
	{ name = "ButterflyResult", type = "Event" },

	-- Museum system
	{ name = "DonateItem", type = "Function" },
	{ name = "GetMuseumState", type = "Function" },
	{ name = "VisitMuseum", type = "Event" },
	{ name = "LeaveMuseum", type = "Event" },
	{ name = "MuseumUpdate", type = "Event" },

	-- Trading system
	{ name = "RequestTrade", type = "Event" },
	{ name = "AcceptTrade", type = "Event" },
	{ name = "DeclineTrade", type = "Event" },
	{ name = "CancelTrade", type = "Event" },
	{ name = "SetTradeItems", type = "Event" },
	{ name = "ConfirmTrade", type = "Event" },
	{ name = "TradeComplete", type = "Event" },
	{ name = "TradeUpdate", type = "Event" },

	-- Quest system
	{ name = "GetQuests", type = "Function" },
	{ name = "ClaimQuestReward", type = "Function" },
	{ name = "QuestProgress", type = "Event" },
	{ name = "QuestCompleted", type = "Event" },

	-- Achievement system
	{ name = "GetAchievements", type = "Function" },
	{ name = "AchievementUnlocked", type = "Event" },
	{ name = "AchievementProgress", type = "Event" },

	-- Decoration system
	{ name = "PlaceDecoration", type = "Function" },
	{ name = "MoveDecoration", type = "Function" },
	{ name = "RotateDecoration", type = "Function" },
	{ name = "RemoveDecoration", type = "Function" },
	{ name = "GetDecorationLayout", type = "Function" },

	-- Shop system
	{ name = "BuySeed", type = "Function" },
	{ name = "BuyCosmetic", type = "Function" },
	{ name = "BuyDecoration", type = "Function" },
	{ name = "GetShopInventory", type = "Function" },

	-- Rebirth system
	{ name = "RequestRebirth", type = "Function" },
	{ name = "ConfirmRebirth", type = "Function" },
	{ name = "GetRebirthInfo", type = "Function" },

	-- Tutorial system
	{ name = "TutorialStep", type = "Event" },
	{ name = "SkipTutorial", type = "Event" },
	{ name = "TutorialAction", type = "Event" },

	-- Weather system
	{ name = "WeatherSync", type = "Event" },
	{ name = "GetWeather", type = "Function" },

	-- General
	{ name = "GetPlayerData", type = "Function" },
	{ name = "CurrencyUpdate", type = "Event" },
	{ name = "InventoryUpdate", type = "Event" },
	{ name = "NotifyPlayer", type = "Event" },
}

function RemoteSetup.Init()
	-- Create the Remotes folder if it does not exist
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	-- Create each remote
	for _, remoteDef in ipairs(REMOTES) do
		if not remotesFolder:FindFirstChild(remoteDef.name) then
			local remote
			if remoteDef.type == "Event" then
				remote = Instance.new("RemoteEvent")
			elseif remoteDef.type == "Function" then
				remote = Instance.new("RemoteFunction")
			end
			if remote then
				remote.Name = remoteDef.name
				remote.Parent = remotesFolder
			end
		end
	end

	print("[RemoteSetup] Created " .. #REMOTES .. " remote events and functions")
end

-- Helper: get a remote by name (for use by other modules)
function RemoteSetup.Get(name)
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if remotesFolder then
		return remotesFolder:FindFirstChild(name)
	end
	return nil
end

-- Helper: wait for a remote by name (client side)
function RemoteSetup.WaitFor(name)
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	return remotesFolder:WaitForChild(name)
end

-- Get the full list of remote names (for debugging)
function RemoteSetup.GetAllNames()
	local names = {}
	for _, remoteDef in ipairs(REMOTES) do
		table.insert(names, remoteDef.name .. " (" .. remoteDef.type .. ")")
	end
	return names
end

return RemoteSetup
