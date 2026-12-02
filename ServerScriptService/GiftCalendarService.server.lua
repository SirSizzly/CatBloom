-- GiftCalendarService.server.lua (ServerScriptService)
-- The seven day gift calendar.
--
-- The game already rewarded a streak at days 3, 7, 14, 30, 60 and 100, and a
-- player had no way of seeing any of it coming. A reward nobody knows about
-- brings nobody back. This puts the next seven days on screen as a row of
-- boxes: what each one pays, today's open, tomorrow's in plain sight.
--
-- The quest streak milestones are untouched. DailyQuestSystem still pays them
-- exactly as it did. This card shows them, and adds its own small daily gift
-- on top, which is the thing that gives every day something in it.
--
-- All of the maths is in ServerStorage.GiftCalendarConfig so it can be run
-- against a hand-built save without a server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GiftCalendarConfig = require(ServerStorage:WaitForChild("GiftCalendarConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetGiftCalendar = remote("GetGiftCalendar", "RemoteFunction")
local ClaimGiftCalendar = remote("ClaimGiftCalendar", "RemoteFunction")
local ShowGiftCalendar = remote("ShowGiftCalendar", "RemoteEvent")

------------------------------------------------------------------------
-- Reading
------------------------------------------------------------------------

GetGiftCalendar.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	return GiftCalendarConfig.State(data)
end

------------------------------------------------------------------------
-- Collecting
------------------------------------------------------------------------

-- Everything is decided here from the server's own clock and the server's own
-- copy of the save. The client sends nothing but the request.
ClaimGiftCalendar.OnServerInvoke = function(player)
	if _G.RateCheck and _G.RateCheck(player, "ClaimDailyGift") == false then
		return { success = false, message = "One moment." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end

	local index, reward = GiftCalendarConfig.Pending(data)
	if not index then
		return {
			success = false,
			message = "Today's gift is already collected. Come back tomorrow.",
			state = GiftCalendarConfig.State(data),
		}
	end
	if not reward then
		warn("[GiftCalendar] no reward defined for day " .. tostring(index))
		return { success = false, message = "That gift is missing." }
	end

	-- Move the save on before handing anything over, so a failure part way
	-- through cannot pay the same day twice
	GiftCalendarConfig.Advance(data)

	local granted = { day = index }
	if reward.petals then
		_G.PlayerData.AddCurrency(player, "petals", reward.petals)
		granted.petals = reward.petals
	end
	if reward.dewdrops then
		_G.PlayerData.AddCurrency(player, "dewdrops", reward.dewdrops)
		granted.dewdrops = reward.dewdrops
	end
	if reward.seed then
		_G.PlayerData.AddItem(player, "seeds", reward.seed)
		granted.seed = reward.seed
		granted.species = reward.species
	end

	local state = GiftCalendarConfig.State(data)
	granted.text = GiftCalendarConfig.DescribeFully(reward)

	if _G.LogAnalytics then
		_G.LogAnalytics("DailyGiftClaimed", player, {
			day = index,
			streak = state.streak,
			cycles = state.cycles,
		})
	end

	return { success = true, granted = granted, state = state }
end

------------------------------------------------------------------------
-- Opening it on join, when there is something in it
------------------------------------------------------------------------

-- Held in case the client's script starts after the push, which happens on a
-- slow phone. Same arrangement as WelcomeBackService.
local pending = {}

local function onPlayerAdded(player)
	local waited = 0
	while waited < 20 do
		if _G.PlayerData and _G.PlayerData.GetData(player) then
			break
		end
		task.wait(0.25)
		waited = waited + 0.25
	end
	if not player.Parent then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end

	local state = GiftCalendarConfig.State(data)
	if state.claimedToday then
		-- Nothing waiting, so nothing opens. The card is still there under
		-- More for anyone who wants to look at the week ahead.
		return
	end

	pending[player.UserId] = state

	-- The welcome back card lands at about two and a half seconds. Wait well
	-- past it so two cards never stack up on top of each other, and let the
	-- client hold off further if that card is still open.
	task.wait(7)
	if player.Parent and pending[player.UserId] then
		pending[player.UserId] = nil
		ShowGiftCalendar:FireClient(player, state)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	pending[player.UserId] = nil
end)

print("[GiftCalendar] Ready")
