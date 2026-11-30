-- FriendActivitySystem.server.lua (ServerScriptService)
-- Tracks and broadcasts notable friend activities across servers in Wildbloom

local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

local GetFriendActivityRemote = getOrCreateRemote("GetFriendActivity", "RemoteFunction")
local FriendActivityUpdateRemote = getOrCreateRemote("FriendActivityUpdate", "RemoteEvent")

-- Activity types that are worth broadcasting
local ActivityType = {
	CAUGHT_MYTHIC_BUTTERFLY = "caught_mythic_butterfly",
	CAUGHT_LEGENDARY_BUTTERFLY = "caught_legendary_butterfly",
	GREW_MYTHIC_FLOWER = "grew_mythic_flower",
	GREW_LEGENDARY_FLOWER = "grew_legendary_flower",
	COMPLETED_MUSEUM_WING = "completed_museum_wing",
	COMPLETED_MUSEUM = "completed_museum",
	REBIRTHED = "rebirthed",
	RARE_ACHIEVEMENT = "rare_achievement",
	HYBRIDIZED_LEGENDARY = "hybridized_legendary",
	FIRST_MYTHIC_CAT = "first_mythic_cat",
	STREAK_MILESTONE = "streak_milestone",
}

-- Description templates for activities
local ActivityDescriptions = {
	[ActivityType.CAUGHT_MYTHIC_BUTTERFLY] = "caught a Mythic butterfly: %s!",
	[ActivityType.CAUGHT_LEGENDARY_BUTTERFLY] = "caught a Legendary butterfly: %s!",
	[ActivityType.GREW_MYTHIC_FLOWER] = "grew a Mythic flower: %s!",
	[ActivityType.GREW_LEGENDARY_FLOWER] = "grew a Legendary flower: %s!",
	[ActivityType.COMPLETED_MUSEUM_WING] = "completed the %s wing of their museum!",
	[ActivityType.COMPLETED_MUSEUM] = "completed their entire museum! Amazing!",
	[ActivityType.REBIRTHED] = "reached Rebirth %s!",
	[ActivityType.RARE_ACHIEVEMENT] = "unlocked the achievement: %s!",
	[ActivityType.HYBRIDIZED_LEGENDARY] = "hybridized a Legendary flower: %s!",
	[ActivityType.FIRST_MYTHIC_CAT] = "befriended a Mythic cat: %s!",
	[ActivityType.STREAK_MILESTONE] = "reached a %s-day quest streak!",
}

-- Per-player activity feed (in memory, loaded from DataStore on join)
local playerFeeds = {}
local MAX_FEED_SIZE = 20

-- Topic name for cross-server messaging
local TOPIC = "WildbloomFriendActivity"

-- Get a player's friend list
local function getFriendIds(player)
	local friendIds = {}
	local success, err = pcall(function()
		local pages = Players:GetFriendsAsync(player.UserId)
		while true do
			for _, item in ipairs(pages:GetCurrentPage()) do
				table.insert(friendIds, item.Id)
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)

	if not success then
		warn("[FriendActivity] Failed to get friends for " .. player.Name .. ": " .. tostring(err))
	end

	return friendIds
end

-- Cache friend lists to avoid repeated API calls
local friendListCache = {}
local FRIEND_CACHE_DURATION = 300 -- 5 minutes

local function getCachedFriendIds(player)
	local cache = friendListCache[player.UserId]
	if cache and os.time() - cache.timestamp < FRIEND_CACHE_DURATION then
		return cache.friends
	end

	local friends = getFriendIds(player)
	friendListCache[player.UserId] = {
		friends = friends,
		timestamp = os.time(),
	}
	return friends
end

-- Check if two users are friends
local function areFriends(userId1, userId2)
	-- Check from cached friend lists of online players
	for _, player in ipairs(Players:GetPlayers()) do
		if player.UserId == userId1 then
			local friends = getCachedFriendIds(player)
			for _, fId in ipairs(friends) do
				if fId == userId2 then
					return true
				end
			end
			return false
		end
	end
	return false
end

-- Add an activity to a player's feed
local function addToFeed(userId, activityEntry)
	if not playerFeeds[userId] then
		playerFeeds[userId] = {}
	end

	table.insert(playerFeeds[userId], 1, activityEntry) -- newest first

	if #playerFeeds[userId] > MAX_FEED_SIZE then
		table.remove(playerFeeds[userId])
	end
end

-- Broadcast an activity to friends on this server and across servers
local function broadcastActivity(player, actionType, detail)
	if not player or not ActivityDescriptions[actionType] then
		return
	end

	local entry = {
		fromUserId = player.UserId,
		fromName = player.Name,
		actionType = actionType,
		detail = detail or "",
		description = string.format(ActivityDescriptions[actionType], tostring(detail)),
		timestamp = os.time(),
	}

	-- Deliver to online friends on this server
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer.UserId ~= player.UserId then
			if areFriends(otherPlayer.UserId, player.UserId) then
				addToFeed(otherPlayer.UserId, entry)
				FriendActivityUpdateRemote:FireClient(otherPlayer, entry)
			end
		end
	end

	-- Broadcast to other servers via MessagingService
	local messageData = {
		fromUserId = player.UserId,
		fromName = player.Name,
		actionType = actionType,
		detail = detail or "",
		timestamp = os.time(),
	}

	pcall(function()
		MessagingService:PublishAsync(TOPIC, messageData)
	end)
end

-- Listen for cross-server activity broadcasts
pcall(function()
	MessagingService:SubscribeAsync(TOPIC, function(message)
		local data = message.Data
		if not data or not data.fromUserId then
			return
		end

		local entry = {
			fromUserId = data.fromUserId,
			fromName = data.fromName,
			actionType = data.actionType,
			detail = data.detail or "",
			description = ActivityDescriptions[data.actionType]
				and string.format(ActivityDescriptions[data.actionType], tostring(data.detail))
				or (data.fromName .. " did something notable!"),
			timestamp = data.timestamp or os.time(),
		}

		-- Deliver to friends of the broadcaster on this server
		for _, player in ipairs(Players:GetPlayers()) do
			if player.UserId ~= data.fromUserId then
				if areFriends(player.UserId, data.fromUserId) then
					addToFeed(player.UserId, entry)
					FriendActivityUpdateRemote:FireClient(player, entry)
				end
			end
		end
	end)
end)

-- Handle activity feed requests from client
GetFriendActivityRemote.OnServerInvoke = function(player)
	return playerFeeds[player.UserId] or {}
end

-- Initialize feed on join
Players.PlayerAdded:Connect(function(player)
	playerFeeds[player.UserId] = {}
	-- Pre-cache friend list
	task.spawn(function()
		getCachedFriendIds(player)
	end)
end)

-- Cleanup on leave
Players.PlayerRemoving:Connect(function(player)
	playerFeeds[player.UserId] = nil
	friendListCache[player.UserId] = nil
end)

-- Expose globals
_G.BroadcastActivity = broadcastActivity
_G.ActivityType = ActivityType
