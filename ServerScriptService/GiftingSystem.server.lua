-- GiftingSystem.server.lua (ServerScriptService)
-- Send flowers, seeds, or decorations to friends (online or offline) in Wildbloom

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- An unpublished place has no DataStore access. This stand-in fails every call so the
-- existing pcall paths handle it and the script keeps running.
local function openStore(getter, label)
	local ok, store = pcall(getter)
	if ok and store then
		return store
	end
	warn("[" .. label .. "] DataStore unavailable: " .. tostring(store))
	return setmetatable({}, { __index = function()
		return function()
			error("DataStore unavailable", 2)
		end
	end })
end

local giftStore = openStore(function() return DataStoreService:GetDataStore("WildbloomGifts_v1") end, "Gifting")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create remotes if they do not exist
local function getOrCreateRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local SendGiftRemote = getOrCreateRemote("SendGift", "RemoteFunction")
local ReceiveGiftsRemote = getOrCreateRemote("ReceiveGifts", "RemoteFunction")
local GiftNotificationRemote = getOrCreateRemote("GiftNotification", "RemoteEvent")

-- Constants
local MAX_DAILY_GIFTS = 5
local FANCY_WRAP_COST = 10 -- Dewdrops
local GIFTABLE_CATEGORIES = { flowers = true, seeds = true, decorations = true }

-- Track daily gift counts per player (resets at UTC midnight)
local dailyGiftCounts = {}

local function getDayNumber()
	return math.floor(os.time() / 86400)
end

local function getDailyCount(userId)
	local entry = dailyGiftCounts[userId]
	if not entry or entry.day ~= getDayNumber() then
		dailyGiftCounts[userId] = { day = getDayNumber(), count = 0 }
		return 0
	end
	return entry.count
end

local function incrementDailyCount(userId)
	local entry = dailyGiftCounts[userId]
	if not entry or entry.day ~= getDayNumber() then
		dailyGiftCounts[userId] = { day = getDayNumber(), count = 1 }
	else
		entry.count = entry.count + 1
	end
end

-- Store a gift for an offline player
local function storeOfflineGift(recipientUserId, giftData)
	local key = "gifts_" .. tostring(recipientUserId)
	local success, err = pcall(function()
		giftStore:UpdateAsync(key, function(oldData)
			local gifts = oldData or {}
			table.insert(gifts, giftData)
			-- Cap at 50 pending gifts to prevent abuse
			if #gifts > 50 then
				table.remove(gifts, 1)
			end
			return gifts
		end)
	end)
	if not success then
		warn("[GiftingSystem] Failed to store offline gift: " .. tostring(err))
	end
	return success
end

-- Retrieve and clear pending gifts for a player
local function retrievePendingGifts(userId)
	local key = "gifts_" .. tostring(userId)
	local gifts = nil
	local success, err = pcall(function()
		gifts = giftStore:GetAsync(key)
		if gifts and #gifts > 0 then
			giftStore:RemoveAsync(key)
		end
	end)
	if not success then
		warn("[GiftingSystem] Failed to retrieve gifts: " .. tostring(err))
		return {}
	end
	return gifts or {}
end

-- Validate that a player owns the item they want to gift
local function validateOwnership(player, category, itemId)
	if not _G.PlayerData or not _G.PlayerData.GetData then
		return false
	end

	local data = _G.PlayerData.GetData(player)
	if not data or not data.inventory then
		return false
	end

	local categoryItems = data.inventory[category]
	if not categoryItems then
		return false
	end

	-- Check if the item exists in their inventory
	for i, item in ipairs(categoryItems) do
		local id = type(item) == "table" and (item.id or item.itemId) or item
		if id == itemId then
			return true, i
		end
	end

	return false
end

-- Remove item from sender's inventory
local function removeFromInventory(player, category, itemIndex)
	if _G.PlayerData and _G.PlayerData.RemoveItemAtIndex then
		return _G.PlayerData.RemoveItemAtIndex(player, category, itemIndex)
	end

	-- Fallback: manual removal
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.inventory and data.inventory[category] then
		table.remove(data.inventory[category], itemIndex)
		return true
	end
	return false
end

-- Add item to recipient's inventory
local function addToInventory(player, category, itemData)
	if _G.PlayerData and _G.PlayerData.AddItem then
		return _G.PlayerData.AddItem(player, category, itemData)
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.inventory then
		if not data.inventory[category] then
			data.inventory[category] = {}
		end
		table.insert(data.inventory[category], itemData)
		return true
	end
	return false
end

-- Handle gift sending
SendGiftRemote.OnServerInvoke = function(sender, recipientUserId, category, itemId, fancyWrap)
	-- Validate category
	if not GIFTABLE_CATEGORIES[category] then
		return { success = false, message = "That item type cannot be gifted." }
	end

	-- Validate daily limit
	local dailyCount = getDailyCount(sender.UserId)
	if dailyCount >= MAX_DAILY_GIFTS then
		return { success = false, message = "You have reached your daily gift limit (5 per day)." }
	end

	-- Validate ownership
	local owns, itemIndex = validateOwnership(sender, category, itemId)
	if not owns then
		return { success = false, message = "You do not own that item." }
	end

	-- Cannot gift to yourself
	if recipientUserId == sender.UserId then
		return { success = false, message = "You cannot send a gift to yourself." }
	end

	-- Handle fancy wrap cost
	if fancyWrap then
		local senderData = _G.PlayerData and _G.PlayerData.GetData(sender)
		if not senderData or (senderData.currency.dewdrops or 0) < FANCY_WRAP_COST then
			return { success = false, message = "Not enough Dewdrops for fancy wrapping." }
		end
		if _G.PlayerData and _G.PlayerData.RemoveCurrency then
			_G.PlayerData.RemoveCurrency(sender, "dewdrops", FANCY_WRAP_COST)
		end
	end

	-- Build gift data
	local senderData = _G.PlayerData and _G.PlayerData.GetData(sender)
	local itemData = nil
	if senderData and senderData.inventory and senderData.inventory[category] then
		itemData = senderData.inventory[category][itemIndex]
	end

	local giftData = {
		fromUserId = sender.UserId,
		fromName = sender.Name,
		category = category,
		itemId = itemId,
		itemData = itemData,
		fancyWrap = fancyWrap or false,
		timestamp = os.time(),
	}

	-- Remove from sender
	local removed = removeFromInventory(sender, category, itemIndex)
	if not removed then
		return { success = false, message = "Failed to remove item from your inventory." }
	end

	-- Increment daily count
	incrementDailyCount(sender.UserId)

	-- Check if recipient is online
	local recipient = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == recipientUserId then
			recipient = p
			break
		end
	end

	if recipient then
		-- Deliver directly
		addToInventory(recipient, category, itemData)
		GiftNotificationRemote:FireClient(recipient, {
			type = "received",
			fromName = sender.Name,
			category = category,
			itemId = itemId,
			fancyWrap = fancyWrap or false,
		})
	else
		-- Store for offline delivery
		local stored = storeOfflineGift(recipientUserId, giftData)
		if not stored then
			-- Rollback: return item to sender
			addToInventory(sender, category, itemData)
			return { success = false, message = "Could not deliver the gift. Please try again." }
		end
	end

	-- Track for achievements and analytics
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(sender, "giftsSent", 1)
	end

	if _G.LogAnalytics then
		_G.LogAnalytics("GiftSent", sender, {
			recipientId = recipientUserId,
			category = category,
			itemId = itemId,
			fancyWrap = fancyWrap,
		})
	end

	if _G.RecordTransaction then
		_G.RecordTransaction(sender, "gift_sent", 0, category .. ":" .. tostring(itemId))
	end

	local remaining = MAX_DAILY_GIFTS - getDailyCount(sender.UserId)
	return {
		success = true,
		message = "Gift sent successfully!",
		giftsRemaining = remaining,
	}
end

-- Handle retrieving pending gifts on login
ReceiveGiftsRemote.OnServerInvoke = function(player)
	local gifts = retrievePendingGifts(player.UserId)

	local delivered = {}
	for _, gift in ipairs(gifts) do
		local added = addToInventory(player, gift.category, gift.itemData or gift.itemId)
		if added then
			table.insert(delivered, {
				fromName = gift.fromName or "Unknown",
				category = gift.category,
				itemId = gift.itemId,
				fancyWrap = gift.fancyWrap,
				timestamp = gift.timestamp,
			})
		end
	end

	return delivered
end

-- Deliver pending gifts on player join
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

	local gifts = retrievePendingGifts(player.UserId)
	if #gifts > 0 then
		local delivered = {}
		for _, gift in ipairs(gifts) do
			local added = addToInventory(player, gift.category, gift.itemData or gift.itemId)
			if added then
				table.insert(delivered, {
					fromName = gift.fromName or "Unknown",
					category = gift.category,
					itemId = gift.itemId,
					fancyWrap = gift.fancyWrap,
				})
			end
		end

		if #delivered > 0 then
			GiftNotificationRemote:FireClient(player, {
				type = "pending",
				gifts = delivered,
			})
		end
	end
end)

-- Cleanup on leave
Players.PlayerRemoving:Connect(function(player)
	dailyGiftCounts[player.UserId] = nil
end)
