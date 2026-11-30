-- MuseumSystem.server.lua (ServerScriptService)
-- Animal Crossing style personal museum for Wildbloom.
-- Players donate flowers, cats, and butterflies to fill themed wings.
-- Other players can visit. Curator NPC reacts to donations.
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MuseumConfig = require(ServerStorage:WaitForChild("MuseumConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local DonateRemote = Remotes:WaitForChild("DonateToMuseum")
local GetMuseumStateRemote = Remotes:WaitForChild("GetMuseumState")
local MuseumUpdatedRemote = Remotes:WaitForChild("MuseumUpdated")
local VisitMuseumRemote = Remotes:WaitForChild("VisitMuseum")
local MuseumVisitStartedRemote = Remotes:WaitForChild("MuseumVisitStarted")
local CuratorDialogueRemote = Remotes:WaitForChild("CuratorDialogue")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local WING_IDS = { "BotanicalHall", "CatLounge", "ButterflyConservatory", "SeasonalGallery" }

-- Milestone percentages that grant rewards
local MILESTONE_THRESHOLDS = { 0.25, 0.50, 0.75, 1.00 }

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

-- Determine which wing an item belongs to
local function getWingForItem(itemType)
	if itemType == "flower" then
		return "BotanicalHall"
	elseif itemType == "cat" then
		return "CatLounge"
	elseif itemType == "butterfly" then
		return "ButterflyConservatory"
	elseif itemType == "seasonal" then
		return "SeasonalGallery"
	end
	return nil
end

-- Get total slots and filled slots for a wing
local function getWingProgress(data, wingId)
	local wingConfig = MuseumConfig.GetWing and MuseumConfig.GetWing(wingId)
	local totalSlots = wingConfig and wingConfig.totalSlots or 20
	local donations = data.museum and data.museum.donations or {}

	local filledSlots = 0
	for donationKey, _ in pairs(donations) do
		-- Donation keys are formatted as "wingId:speciesId"
		if string.find(donationKey, wingId .. ":", 1, true) then
			filledSlots = filledSlots + 1
		end
	end

	return filledSlots, totalSlots
end

-- Get a curator dialogue line for a donation
local function getCuratorDialogue(itemType, rarity)
	local dialogues = MuseumConfig.CuratorDialogue or {}
	local pool = dialogues[itemType] or dialogues["default"] or {
		"What a lovely addition to our collection!",
		"This will look wonderful on display.",
		"Our visitors will love seeing this.",
	}

	-- Rarer items get more excited dialogue
	local rarityPool = dialogues[rarity]
	if rarityPool and #rarityPool > 0 then
		return rarityPool[math.random(1, #rarityPool)]
	end

	return pool[math.random(1, #pool)]
end

-- Check and grant milestone rewards
local function checkMilestones(player, data, wingId)
	local filled, total = getWingProgress(data, wingId)
	if total == 0 then
		return
	end

	local percentage = filled / total
	local milestones = data.museum.milestonesClaimed or {}

	for _, threshold in ipairs(MILESTONE_THRESHOLDS) do
		local milestoneKey = wingId .. "_" .. tostring(math.floor(threshold * 100))
		if percentage >= threshold and not milestones[milestoneKey] then
			milestones[milestoneKey] = true

			-- Get milestone reward from config
			local rewardData = MuseumConfig.GetMilestoneReward and MuseumConfig.GetMilestoneReward(wingId, threshold)
			if rewardData then
				if rewardData.petals and _G.PlayerData then
					_G.PlayerData.AddCurrency(player, "petals", rewardData.petals)
				end
				if rewardData.dewdrops and _G.PlayerData then
					_G.PlayerData.AddCurrency(player, "dewdrops", rewardData.dewdrops)
				end
				if rewardData.cosmetic and _G.PlayerData then
					_G.PlayerData.AddItem(player, "cosmetics", rewardData.cosmetic)
				end
			end

			-- Notify client about milestone
			MuseumUpdatedRemote:FireClient(player, {
				type = "milestone",
				wingId = wingId,
				threshold = threshold,
				reward = rewardData,
			})

			-- Achievement checks for wing completion
			if threshold >= 1.0 and _G.AchievementCheck then
				_G.AchievementCheck.Event(player, "museumWingComplete_" .. wingId)

				-- Check if ALL wings are complete
				local allComplete = true
				for _, wId in ipairs(WING_IDS) do
					local f, t = getWingProgress(data, wId)
					if t > 0 and f < t then
						allComplete = false
						break
					end
				end
				if allComplete then
					_G.AchievementCheck.Event(player, "museumFullyComplete")
				end
			end
		end
	end

	data.museum.milestonesClaimed = milestones
end

------------------------------------------------------------------------
-- DONATE an item to the museum
------------------------------------------------------------------------

DonateRemote.OnServerInvoke = function(player, itemType, speciesId)
	if type(itemType) ~= "string" or type(speciesId) ~= "string" then
		return { success = false, message = "Invalid input." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Player data not loaded." }
	end

	-- Determine which wing
	local wingId = getWingForItem(itemType)
	if not wingId then
		return { success = false, message = "Unknown item type." }
	end

	-- Initialize museum data if needed
	if not data.museum then
		data.museum = { donations = {}, wingProgress = {}, milestonesClaimed = {} }
	end
	if not data.museum.donations then
		data.museum.donations = {}
	end

	-- Check if already donated
	local donationKey = wingId .. ":" .. speciesId
	if data.museum.donations[donationKey] then
		return { success = false, message = "This species is already in your museum." }
	end

	-- Check player has the item in inventory
	local inventoryCategory = nil
	if itemType == "flower" then
		inventoryCategory = "flowers"
	elseif itemType == "butterfly" then
		inventoryCategory = "butterflies"
	elseif itemType == "cat" then
		-- Cats are special: donating puts them in the lounge but doesn't remove from inventory
		-- (you keep the cat, it just also shows up in the museum)
		inventoryCategory = nil
	end

	-- For flowers and butterflies, remove from inventory
	if inventoryCategory then
		if not _G.PlayerData.HasItem(player, inventoryCategory, speciesId) then
			return { success = false, message = "You do not have this item." }
		end
		_G.PlayerData.RemoveItem(player, inventoryCategory, speciesId)
	end

	-- For cats, just verify they have one
	if itemType == "cat" then
		if not _G.PlayerData.HasItem(player, "cats", speciesId) then
			return { success = false, message = "You do not have this cat." }
		end
	end

	-- Record the donation
	data.museum.donations[donationKey] = {
		speciesId = speciesId,
		itemType = itemType,
		donatedAt = os.time(),
	}

	-- Update wing progress
	local filled, total = getWingProgress(data, wingId)
	if not data.museum.wingProgress then
		data.museum.wingProgress = {}
	end
	data.museum.wingProgress[wingId] = total > 0 and (filled / total) or 0

	-- Get rarity for dialogue
	local rarity = "Common"
	-- Could look up from databases, but for curator dialogue generic works

	-- Get curator dialogue
	local dialogue = getCuratorDialogue(itemType, rarity)

	-- Send curator dialogue
	CuratorDialogueRemote:FireClient(player, {
		dialogue = dialogue,
		itemType = itemType,
		speciesId = speciesId,
	})

	-- Check milestones
	checkMilestones(player, data, wingId)

	-- Notify other systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "DonateToMuseum", 1, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "museumDonations", 1)
	end
	if _G.TutorialAction then
		_G.TutorialAction(player, "donated_to_museum")
	end

	-- Notify client of update
	MuseumUpdatedRemote:FireClient(player, {
		type = "donation",
		wingId = wingId,
		speciesId = speciesId,
		wingProgress = data.museum.wingProgress[wingId],
	})

	return { success = true, wingId = wingId, dialogue = dialogue }
end

------------------------------------------------------------------------
-- GET museum state
------------------------------------------------------------------------

GetMuseumStateRemote.OnServerInvoke = function(player, targetUserId)
	-- If no target, show own museum
	targetUserId = targetUserId or player.UserId

	local targetPlayer = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == targetUserId then
			targetPlayer = p
			break
		end
	end

	if not targetPlayer then
		return { success = false, message = "Player not found." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(targetPlayer)
	if not data or not data.museum then
		return { success = false, message = "Museum data not available." }
	end

	-- Build wing data
	local wings = {}
	for _, wingId in ipairs(WING_IDS) do
		local filled, total = getWingProgress(data, wingId)
		local donations = {}
		for donationKey, donationData in pairs(data.museum.donations or {}) do
			if string.find(donationKey, wingId .. ":", 1, true) then
				table.insert(donations, {
					speciesId = donationData.speciesId,
					itemType = donationData.itemType,
					donatedAt = donationData.donatedAt,
				})
			end
		end

		wings[wingId] = {
			id = wingId,
			filled = filled,
			total = total,
			percentage = total > 0 and math.floor((filled / total) * 100) or 0,
			donations = donations,
		}
	end

	return {
		success = true,
		isOwner = targetUserId == player.UserId,
		ownerName = targetPlayer.Name,
		wings = wings,
	}
end

------------------------------------------------------------------------
-- VISIT another player's museum
------------------------------------------------------------------------

VisitMuseumRemote.OnServerInvoke = function(player, targetUserId)
	if type(targetUserId) ~= "number" then
		return { success = false, message = "Invalid player." }
	end

	if targetUserId == player.UserId then
		return { success = true, message = "Opening your own museum." }
	end

	-- Find target player
	local targetPlayer = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == targetUserId then
			targetPlayer = p
			break
		end
	end

	if not targetPlayer then
		return { success = false, message = "That player is not online." }
	end

	-- Track visit for achievements
	if _G.QuestProgress then
		_G.QuestProgress(player, "VisitMuseum", 1, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "museumsVisited", 1)
		-- Notify the host they got a visitor
		_G.AchievementCheck.Increment(targetPlayer, "museumVisitorsReceived", 1)
	end

	-- Notify both players
	MuseumVisitStartedRemote:FireClient(player, {
		hostName = targetPlayer.Name,
		hostUserId = targetUserId,
	})
	MuseumVisitStartedRemote:FireClient(targetPlayer, {
		visitorName = player.Name,
		visitorUserId = player.UserId,
	})

	return { success = true }
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	task.wait(2)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and not data.museum then
		data.museum = {
			donations = {},
			wingProgress = {},
			milestonesClaimed = {},
		}
	end
end)

print("[MuseumSystem] Museum system initialized")
