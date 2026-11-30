-- PrivateServerManager.server.lua (ServerScriptService)
-- Private server detection and perks for Wildbloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create remote if it does not exist
local function getOrCreateRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local GetServerInfoRemote = getOrCreateRemote("GetServerInfo", "RemoteFunction")
local SetServerSettingRemote = getOrCreateRemote("SetServerSetting", "RemoteFunction")

-- Private server state
local isPrivateServer = game.PrivateServerId ~= "" and game.PrivateServerId ~= nil
local privateServerOwnerId = game.PrivateServerOwnerId

-- Server settings (defaults for private servers)
local serverSettings = {
	gardenVisiting = "anyone",   -- "anyone", "friends", "group", "nobody"
	tradeRequests = "anyone",    -- "anyone", "friends", "nobody"
}

-- Perks for private servers
local PRIVATE_SERVER_PERKS = {
	luckBoost = 0.10,                -- 10% luck boost
	exclusiveWeatherChance = 0.05,   -- 5% chance of special weather event per cycle
	peacefulMode = true,             -- no trade spam from strangers (owner controls who can trade)
}

-- Check if the current server is private
local function getIsPrivateServer()
	return isPrivateServer
end

-- Get the private server owner's UserId
local function getOwnerId()
	return privateServerOwnerId
end

-- Check if a player is the private server owner
local function isOwner(player)
	return isPrivateServer and player.UserId == privateServerOwnerId
end

-- Get the luck bonus from being in a private server
local function getPrivateServerLuckBonus()
	if isPrivateServer then
		return PRIVATE_SERVER_PERKS.luckBoost
	end
	return 0
end

-- Check if a player can visit gardens based on server settings
local function canVisitGarden(visitor, gardenOwner)
	if not isPrivateServer then
		return true -- public servers allow all visits
	end

	local setting = serverSettings.gardenVisiting

	if setting == "anyone" then
		return true
	elseif setting == "nobody" then
		return visitor.UserId == gardenOwner.UserId
	elseif setting == "friends" then
		local success, isFriend = pcall(function()
			return gardenOwner:IsFriendsWith(visitor.UserId)
		end)
		return success and isFriend
	elseif setting == "group" then
		-- Check if both are in the game's group
		if _G.IsGroupMember then
			return _G.IsGroupMember(visitor)
		end
		return true
	end

	return true
end

-- Check if trade requests are allowed between two players
local function canTradeWith(requester, target)
	if not isPrivateServer then
		return true
	end

	local setting = serverSettings.tradeRequests

	if setting == "anyone" then
		return true
	elseif setting == "nobody" then
		return false
	elseif setting == "friends" then
		local success, isFriend = pcall(function()
			return target:IsFriendsWith(requester.UserId)
		end)
		return success and isFriend
	end

	return true
end

-- Handle server info requests
GetServerInfoRemote.OnServerInvoke = function(player)
	return {
		isPrivate = isPrivateServer,
		isOwner = isOwner(player),
		ownerId = privateServerOwnerId,
		perks = isPrivateServer and PRIVATE_SERVER_PERKS or nil,
		settings = isOwner(player) and serverSettings or nil,
	}
end

-- Handle server setting changes (owner only)
SetServerSettingRemote.OnServerInvoke = function(player, settingName, value)
	if not isOwner(player) then
		return { success = false, message = "Only the server owner can change settings." }
	end

	if settingName == "gardenVisiting" then
		local valid = { anyone = true, friends = true, group = true, nobody = true }
		if not valid[value] then
			return { success = false, message = "Invalid option." }
		end
		serverSettings.gardenVisiting = value
		return { success = true }
	elseif settingName == "tradeRequests" then
		local valid = { anyone = true, friends = true, nobody = true }
		if not valid[value] then
			return { success = false, message = "Invalid option." }
		end
		serverSettings.tradeRequests = value
		return { success = true }
	end

	return { success = false, message = "Unknown setting." }
end

-- Special weather event for private servers
if isPrivateServer then
	task.spawn(function()
		while true do
			task.wait(600) -- check each weather cycle
			if math.random() < PRIVATE_SERVER_PERKS.exclusiveWeatherChance then
				-- Trigger special weather via the weather system
				if _G.TriggerSpecialWeather then
					_G.TriggerSpecialWeather("Aurora")
				end
			end
		end
	end)
end

-- Expose globals
_G.IsPrivateServer = getIsPrivateServer
_G.GetPrivateServerLuckBonus = getPrivateServerLuckBonus
_G.CanVisitGarden = canVisitGarden
_G.CanTradeWith = canTradeWith
_G.IsPrivateServerOwner = isOwner

-- Log on startup
if isPrivateServer then
	print("[PrivateServerManager] Running in private server. Owner: " .. tostring(privateServerOwnerId))
else
	print("[PrivateServerManager] Running in public server.")
end
