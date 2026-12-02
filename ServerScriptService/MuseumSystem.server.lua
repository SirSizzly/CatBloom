-- MuseumSystem.server.lua (ServerScriptService)
-- Animal Crossing style personal museum for CatBloom.
-- Players donate flowers, cats, and butterflies to fill themed wings.
-- Other players can visit. Curator NPC reacts to donations.
-- Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MuseumConfig = require(ServerStorage:WaitForChild("MuseumConfig"))
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))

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

-- Name, rarity and color of a species, for display
local BONUS_WORDS = {
	growthSpeed = "faster growth", luck = "hybrid luck", sellBonus = "more Petals from harvests",
	seedBonus = "chance to get the seed back", harvestBonus = "chance of a second bloom", allStats = "to everything",
	friendshipSpeed = "chance a pet counts twice", rebirthXp = "garden experience",
}

local function describeDuration(seconds)
	if type(seconds) ~= "number" then
		return nil
	end
	if seconds < 3600 then
		return math.max(1, math.floor(seconds / 60 + 0.5)) .. " minutes"
	elseif seconds < 86400 then
		local hours = math.floor(seconds / 360 + 0.5) / 10
		return hours .. (hours == 1 and " hour" or " hours")
	end
	local days = math.floor(seconds / 8640 + 0.5) / 10
	return days .. (days == 1 and " day" or " days")
end

-- Display names for a list of species ids, such as the cats a flower attracts
local function namesOf(ids, database)
	local names = {}
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		local entry = database.GetById(id)
		table.insert(names, entry and entry.name or id)
	end
	return #names > 0 and table.concat(names, ", ") or nil
end

local function addFact(facts, label, value)
	if value and value ~= "" then
		table.insert(facts, { label = label, value = tostring(value) })
	end
end

-- What a display shows about its species: name, rarity, a line of lore and a few facts
local function lookupSpecies(itemType, speciesId)
	local entry = nil
	local facts = {}
	if itemType == "flower" or itemType == "seasonal" then
		entry = FlowerDatabase.GetById(speciesId)
		if entry then
			addFact(facts, "Grows in", describeDuration(entry.growthTime))
			addFact(facts, "Found by", entry.obtainedBy)
			addFact(facts, "Shape", entry.shape)
			addFact(facts, "Loved by", namesOf(entry.catAttraction, CatDatabase))
			addFact(facts, "Visited by", namesOf(entry.butterflyAttraction, ButterflyDatabase))
		end
	elseif itemType == "cat" then
		entry = CatDatabase.GetById(speciesId)
		if entry then
			addFact(facts, "Personality", entry.personalityTrait)
			local bonus = entry.passiveBonus
			if type(bonus) == "table" and type(bonus.value) == "number" then
				addFact(facts, "Gift", "+" .. math.floor(bonus.value * 100 + 0.5) .. "% " .. (BONUS_WORDS[bonus.type] or tostring(bonus.type)))
			end
			addFact(facts, "Drawn to", namesOf(entry.attractedByFlowers, FlowerDatabase))
		end
	elseif itemType == "butterfly" then
		entry = ButterflyDatabase.GetById(speciesId)
		if entry then
			addFact(facts, "Wings", entry.wingPattern)
			addFact(facts, "Drawn to", namesOf(entry.attractedByFlowers, FlowerDatabase))
			addFact(facts, "Weather", entry.weatherCondition)
			addFact(facts, "Season", entry.seasonCondition)
			addFact(facts, "Time", entry.timeCondition)
		end
	end
	if not entry then
		return { id = speciesId, name = speciesId, rarity = "Common", facts = facts }
	end
	return {
		id = speciesId, name = entry.name, rarity = entry.rarity, color = entry.color or entry.wingColor,
		description = entry.description, facts = facts,
	}
end

-- Find a display slot by its ID. Returns the wing and the slot.
local function findSlot(slotId)
	for _, wing in ipairs(MuseumConfig.Wings) do
		for _, section in ipairs(wing.sections) do
			for _, slot in ipairs(section.displaySlots) do
				if slot.slotId == slotId then
					return wing, slot
				end
			end
		end
	end
	return nil, nil
end

local INVENTORY_FOR_TYPE = { flower = "flowers", cat = "cats", butterfly = "butterflies" }

-- Get total slots and filled slots for a wing
local function getWingProgress(data, wingId)
	local totalSlots = MuseumConfig.GetSlotCount(wingId)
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
local DEFAULT_CURATOR_LINES = {
	"What a lovely addition to our collection!",
	"This will look wonderful on display.",
	"Our visitors will love seeing this.",
}

-- MuseumConfig groups the lines by item type and then by rarity. Any level may
-- be missing, so fall back step by step rather than picking from an empty list.
local function getCuratorDialogue(itemType, rarity)
	local dialogues = MuseumConfig.CuratorDialogue or {}
	local byType = dialogues[itemType]
	local pool = nil
	if type(byType) == "table" then
		if #byType > 0 then
			pool = byType
		elseif type(byType[rarity]) == "table" and #byType[rarity] > 0 then
			pool = byType[rarity]
		elseif type(byType.Common) == "table" and #byType.Common > 0 then
			pool = byType.Common
		end
	end
	if not pool or #pool == 0 then
		pool = DEFAULT_CURATOR_LINES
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
	-- The museum screen donates by display slot: { slotId = "bh_Petalune" }
	if type(itemType) == "table" then
		local wing, slot = findSlot(itemType.slotId)
		if not wing or not slot or not slot.acceptsItemId then
			return { success = false, message = "This display cannot take a donation yet." }
		end
		itemType, speciesId = wing.acceptsType, slot.acceptsItemId
	end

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

	_G.PlayerData.SaveData(player)

	return { success = true, wingId = wingId, dialogue = dialogue, curatorMessage = dialogue }
end

------------------------------------------------------------------------
-- GET museum state
------------------------------------------------------------------------

-- Whose museum? An explicit UserId or player name wins. Otherwise, a player
-- standing inside a museum sees that museum, and anyone else sees their own.
local function resolveMuseumOwner(player, target)
	if type(target) == "number" then
		return Players:GetPlayerByUserId(target)
	elseif type(target) == "string" and target ~= "" then
		return Players:FindFirstChild(target)
	end
	local viewing = player:GetAttribute("ViewingMuseumOf")
	if type(viewing) == "number" and viewing ~= 0 then
		return Players:GetPlayerByUserId(viewing) or player
	end
	return player
end

-- Returns:
--   wings[wingId]        list of display slots: { slotId, label, acceptsType,
--                        acceptsItemId, donatedItem = { id, name, rarity, color } or nil,
--                        canDonate = the viewer owns this museum and holds the item }
--   wingProgress[wingId] 0 to 1
GetMuseumStateRemote.OnServerInvoke = function(player, target)
	local targetPlayer = resolveMuseumOwner(player, target)
	if not targetPlayer or not targetPlayer:IsA("Player") then
		return { success = false, message = "Player not found." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(targetPlayer)
	if not data or not data.museum then
		return { success = false, message = "Museum data not available." }
	end

	local isOwner = targetPlayer == player
	local donations = data.museum.donations or {}
	local wings, wingProgress, wingSummary = {}, {}, {}

	for _, wing in ipairs(MuseumConfig.Wings) do
		local slots = {}
		for _, section in ipairs(wing.sections) do
			for _, slot in ipairs(section.displaySlots) do
				local donatedItem = nil
				local canDonate = false
				if slot.acceptsItemId then
					local donation = donations[wing.id .. ":" .. slot.acceptsItemId]
					if donation then
						donatedItem = lookupSpecies(wing.acceptsType, slot.acceptsItemId)
						donatedItem.donatedAt = type(donation) == "table" and donation.donatedAt or nil
					elseif isOwner then
						local category = INVENTORY_FOR_TYPE[wing.acceptsType]
						canDonate = category ~= nil and _G.PlayerData.HasItem(player, category, slot.acceptsItemId)
					end
				end
				table.insert(slots, {
					slotId = slot.slotId,
					-- Names stay hidden until the species is donated or in hand
					label = (donatedItem or canDonate) and slot.label or nil,
					section = section.label,
					acceptsType = wing.acceptsType,
					acceptsItemId = slot.acceptsItemId,
					donatedItem = donatedItem,
					canDonate = canDonate,
				})
			end
		end
		wings[wing.id] = slots

		local filled, total = getWingProgress(data, wing.id)
		wingProgress[wing.id] = total > 0 and (filled / total) or 0
		wingSummary[wing.id] = { filled = filled, total = total }
	end

	return {
		success = true,
		isOwner = isOwner,
		ownerName = targetPlayer.DisplayName,
		wings = wings,
		wingProgress = wingProgress,
		wingSummary = wingSummary,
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
	-- Wait for the player's data to load rather than guessing how long it takes
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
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
