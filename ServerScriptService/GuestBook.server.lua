-- GuestBook.server.lua (ServerScriptService)
-- The guest book on the lectern inside every home. A visitor signs it once
-- a day and leaves a line the owner reads later; the owner hears about it
-- when they come back. Signing pays the visitor a few Petals, once per home
-- per day, which is the first reason the game has given anyone to go and
-- look at somebody else's garden.
--
-- Saved on the OWNER as data.home.guestBook = { { userId, name, at }, ... },
-- newest first, capped. Saved on the VISITOR as data.guestSignings = {
-- [ownerUserId] = dayNumber } so a day's signing cannot be repeated.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remoteFunction(name)
	local found = Remotes:FindFirstChild(name) or Instance.new("RemoteFunction")
	found.Name = name
	found.Parent = Remotes
	return found
end
local SignBook = remoteFunction("SignGuestBook")
local GetBook = remoteFunction("GetGuestBook")

local MAX_ENTRIES = 40
local SIGN_REWARD = 25      -- Petals to the visitor, once per home per day

local function bookOf(data)
	data.home = type(data.home) == "table" and data.home or {}
	if type(data.home.guestBook) ~= "table" then
		data.home.guestBook = {}
	end
	return data.home.guestBook
end

-- Whose home the player is standing in, and that owner if they are here
local function hostOf(player)
	local ownerId = player:GetAttribute("ViewingHomeOf") or 0
	if ownerId == 0 then
		return nil, nil
	end
	local owner = Players:GetPlayerByUserId(ownerId)
	local data = owner and _G.PlayerData and _G.PlayerData.GetData(owner)
	return ownerId, owner, data
end

local function entriesFor(data, now)
	local list = {}
	for _, entry in ipairs(bookOf(data)) do
		table.insert(list, {
			name = entry.name, at = entry.at,
			ago = math.max(0, now - (entry.at or now)),
		})
	end
	return list
end

-- The welcome back card asks how many signed since the player was last on
_G.GuestBookSince = function(data, since)
	local count, latest = 0, nil
	for _, entry in ipairs(bookOf(data)) do
		if (entry.at or 0) > (since or 0) then
			count = count + 1
			latest = latest or entry.name
		end
	end
	return count, latest
end

GetBook.OnServerInvoke = function(player)
	local ownerId, owner, data = hostOf(player)
	if not ownerId then
		return { success = false, message = "You are not in a home." }
	end
	if not data then
		return { success = false, message = "The owner is not here, so the book is shut." }
	end
	local visitorData = _G.PlayerData and _G.PlayerData.GetData(player)
	local today = DailyGardenConfig.DayNumber(os.time())
	local signedToday = visitorData and visitorData.guestSignings
		and visitorData.guestSignings[tostring(ownerId)] == today or false
	return {
		success = true,
		ownerName = owner.DisplayName,
		isOwner = ownerId == player.UserId,
		signedToday = signedToday,
		entries = entriesFor(data, os.time()),
		total = #bookOf(data),
	}
end

SignBook.OnServerInvoke = function(player)
	if _G.RateCheck and not _G.RateCheck(player, "SignGuestBook") then
		return { success = false, message = "One moment." }
	end
	local ownerId, owner, data = hostOf(player)
	if not ownerId then
		return { success = false, message = "You are not in a home." }
	end
	if ownerId == player.UserId then
		return { success = false, message = "It is your own book. Guests sign it." }
	end
	if not data then
		return { success = false, message = "The owner is not here, so the book is shut." }
	end
	local visitorData = _G.PlayerData and _G.PlayerData.GetData(player)
	if not visitorData then
		return { success = false, message = "Still loading." }
	end
	local now = os.time()
	local today = DailyGardenConfig.DayNumber(now)
	visitorData.guestSignings = type(visitorData.guestSignings) == "table" and visitorData.guestSignings or {}
	if visitorData.guestSignings[tostring(ownerId)] == today then
		return { success = false, message = "You signed today already. Come back tomorrow." }
	end

	local book = bookOf(data)
	table.insert(book, 1, { userId = player.UserId, name = player.DisplayName, at = now })
	while #book > MAX_ENTRIES do
		table.remove(book)
	end
	visitorData.guestSignings[tostring(ownerId)] = today
	_G.PlayerData.AddCurrency(player, "petals", SIGN_REWARD)

	if _G.Notify then
		_G.Notify(owner, {
			type = "Info", title = player.DisplayName .. " signed your guest book",
			message = "Read it on the lectern by the door.", priority = "Normal",
		})
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(player, "guestBooksSigned", 1)
		_G.AchievementCheck.Increment(owner, "guestBookSignatures", 1)
	end
	if _G.QuestProgress then
		_G.QuestProgress(player, "VisitHome", 1, {})
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("GuestBookSigned", player, { owner = ownerId })
	end
	if _G.BroadcastActivity then
		_G.BroadcastActivity(player, "Visit", "signed " .. owner.DisplayName .. "'s guest book")
	end
	_G.PlayerData.SaveData(owner)
	_G.PlayerData.SaveData(player)

	return {
		success = true,
		message = "Signed. " .. SIGN_REWARD .. " Petals for the visit.",
		reward = SIGN_REWARD,
		entries = entriesFor(data, now),
		total = #book,
		ownerName = owner.DisplayName,
		isOwner = false,
		signedToday = true,
	}
end

print("[GuestBook] Ready")
