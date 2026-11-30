-- NotificationSystem.server.lua (ServerScriptService)
-- Central notification manager for Wildbloom
-- Handles in-game notifications, queuing, cooldowns, and cross-server messaging

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create notification remote if it does not exist
local NotificationRemote = Remotes:FindFirstChild("NotifyPlayer")
if not NotificationRemote then
	NotificationRemote = Instance.new("RemoteEvent")
	NotificationRemote.Name = "NotifyPlayer"
	NotificationRemote.Parent = Remotes
end

-- Priority durations (seconds)
local PRIORITY_CONFIG = {
	Low = { duration = 3, playSound = false },
	Normal = { duration = 5, playSound = false },
	High = { duration = 8, playSound = true },
	Critical = { duration = 0, playSound = true }, -- 0 = stays until dismissed
}

-- Cooldowns per notification type (seconds). Prevents spam.
local TYPE_COOLDOWNS = {
	FlowerReady = 30,
	CatArrived = 20,
	ButterflySpotted = 15,
	TradeRequest = 5,
	MuseumVisitor = 30,
	QuestComplete = 0,
	AchievementUnlocked = 0,
	RewardClaimed = 2,
	LevelUp = 0,
	RebirthAvailable = 60,
	SeasonalEvent = 120,
}

-- Per-player cooldown tracking
local playerCooldowns = {} -- [userId] = { [type] = lastSentTime }

-- Cross-server messaging topic
local CROSS_SERVER_TOPIC = "WildbloomNotifications"

-- Check if a notification type is on cooldown for a player
local function isOnCooldown(player, notificationType)
	local userId = player.UserId
	if not playerCooldowns[userId] then
		return false
	end

	local lastSent = playerCooldowns[userId][notificationType]
	if not lastSent then
		return false
	end

	local cooldown = TYPE_COOLDOWNS[notificationType] or 0
	if cooldown <= 0 then
		return false
	end

	return (os.time() - lastSent) < cooldown
end

-- Record that a notification was sent
local function recordCooldown(player, notificationType)
	local userId = player.UserId
	if not playerCooldowns[userId] then
		playerCooldowns[userId] = {}
	end
	playerCooldowns[userId][notificationType] = os.time()
end

-- Send a notification to a player
-- notifData: { type, title, message, icon (optional), priority (optional), data (optional) }
local function sendNotification(player, notifData)
	if not player or not player.Parent then
		return false
	end

	local notifType = notifData.type or "General"
	local priority = notifData.priority or "Normal"

	-- Check cooldown
	if isOnCooldown(player, notifType) then
		return false
	end

	-- Get priority config
	local priorityConfig = PRIORITY_CONFIG[priority] or PRIORITY_CONFIG.Normal

	-- Build the notification payload for the client
	local payload = {
		id = tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999)),
		type = notifType,
		title = notifData.title or "Notification",
		message = notifData.message or "",
		icon = notifData.icon or "",
		priority = priority,
		duration = notifData.duration or priorityConfig.duration,
		playSound = priorityConfig.playSound,
		data = notifData.data or {},
		timestamp = os.time(),
	}

	-- Fire to client
	NotificationRemote:FireClient(player, payload)

	-- Record cooldown
	recordCooldown(player, notifType)

	-- Log to analytics if available
	if _G.LogAnalytics then
		_G.LogAnalytics("NotificationSent", player, {
			type = notifType,
			priority = priority,
		})
	end

	return true
end

-- Send notification to all players in the server
local function broadcastNotification(notifData)
	for _, player in ipairs(Players:GetPlayers()) do
		sendNotification(player, notifData)
	end
end

-- Cross-server notification (e.g., someone visited your museum from another server)
local function sendCrossServerNotification(targetUserId, notifData)
	local success, err = pcall(function()
		MessagingService:PublishAsync(CROSS_SERVER_TOPIC, {
			targetUserId = targetUserId,
			notifData = notifData,
		})
	end)

	if not success then
		warn("Failed to send cross-server notification: " .. tostring(err))
	end
end

-- Listen for cross-server notifications
local subscribeSuccess, subscribeErr = pcall(function()
	MessagingService:SubscribeAsync(CROSS_SERVER_TOPIC, function(message)
		local data = message.Data
		if not data or not data.targetUserId or not data.notifData then
			return
		end

		-- Find the target player in this server
		local targetPlayer = Players:GetPlayerByUserId(data.targetUserId)
		if targetPlayer then
			sendNotification(targetPlayer, data.notifData)
		end
	end)
end)

if not subscribeSuccess then
	warn("Failed to subscribe to cross-server notifications: " .. tostring(subscribeErr))
end

-- Expose the global API
_G.Notify = sendNotification
_G.BroadcastNotify = broadcastNotification
_G.CrossServerNotify = sendCrossServerNotification

-- Convenience functions for common notification types
_G.NotifyFlowerReady = function(player, flowerName)
	sendNotification(player, {
		type = "FlowerReady",
		title = "Flower Ready!",
		message = "Your " .. flowerName .. " is ready to harvest.",
		priority = "Normal",
		data = { action = "openGarden" },
	})
end

_G.NotifyCatArrived = function(player, catName, catRarity)
	local priority = "Normal"
	if catRarity == "Legendary" or catRarity == "Mythic" then
		priority = "High"
	end
	sendNotification(player, {
		type = "CatArrived",
		title = "A cat appeared!",
		message = "A " .. catRarity .. " " .. catName .. " wandered into your garden.",
		priority = priority,
		data = { action = "openGarden" },
	})
end

_G.NotifyButterflySpotted = function(player, butterflyName, butterflyRarity)
	local priority = "Normal"
	if butterflyRarity == "Legendary" or butterflyRarity == "Mythic" then
		priority = "High"
	end
	sendNotification(player, {
		type = "ButterflySpotted",
		title = "Butterfly spotted!",
		message = "A " .. butterflyRarity .. " " .. butterflyName .. " is nearby. Quick, catch it!",
		priority = priority,
		data = { action = "catchButterfly" },
	})
end

_G.NotifyMuseumVisitor = function(player, visitorName)
	sendNotification(player, {
		type = "MuseumVisitor",
		title = "Museum Visitor",
		message = visitorName .. " is visiting your museum!",
		priority = "Normal",
		data = { action = "openMuseum" },
	})
end

_G.NotifyLevelUp = function(player, newLevel)
	local priority = "Normal"
	local message = "Your garden reached level " .. tostring(newLevel) .. "!"
	if newLevel == 50 then
		priority = "High"
		message = message .. " You can now Rebirth!"
	end
	sendNotification(player, {
		type = "LevelUp",
		title = "Level Up!",
		message = message,
		priority = priority,
		data = { action = "none" },
	})
end

_G.NotifySeasonalEvent = function(eventName, eventDescription)
	broadcastNotification({
		type = "SeasonalEvent",
		title = eventName,
		message = eventDescription,
		priority = "High",
		data = { action = "none" },
	})
end

-- Cleanup on player leave
Players.PlayerRemoving:Connect(function(player)
	playerCooldowns[player.UserId] = nil
end)

print("[Wildbloom] NotificationSystem initialized")
