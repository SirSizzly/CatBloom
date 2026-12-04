-- SitRewards.server.lua (ServerScriptService)
-- What sitting down gets you.
--
-- Seating.server.lua put 38 places to sit in the world and sitting in them did
-- nothing at all. This watches who is seated and where, and pays the three
-- quiet rewards in SitRewardConfig. It owns the watering can refill itself and
-- publishes the rest as state for the cat renderer and the butterfly spawner
-- to read, so neither of those has to know what a seat is.
--
-- Everything here is server side. The client is never asked how long it has
-- been sitting, because that is a clock a player can be judged by.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Config = require(ServerStorage:WaitForChild("SitRewardConfig"))

local TICK = 2

-- Per player: how long they have been on this seat, water seconds banked
-- toward the next pour, and whether we have already said anything about it.
local state = {}

local function blank()
	return { seated = false, since = 0, banked = 0, told = false, seat = nil }
end

------------------------------------------------------------------------
-- Where they are sitting
------------------------------------------------------------------------

-- The ponds are built by COUNTRYSIDE.lua as models called Pond, and there is
-- no folder promised to hold them, so they are gathered once and refreshed if
-- the countryside is rebuilt under us.
local ponds = {}
local pondsFound = false

local function gatherPonds()
	ponds = {}
	local world = Workspace:FindFirstChild(WorldConfig.WorldFolderName)
	if not world then
		return
	end
	for _, item in ipairs(world:GetDescendants()) do
		if item:IsA("Model") and item.Name == "Pond" then
			local pivot = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
			if pivot then
				table.insert(ponds, pivot.Position)
			end
		end
	end
	pondsFound = true
end

local function nearWater(position)
	if not pondsFound then
		gatherPonds()
	end
	local range = Config.WaterRange
	for _, at in ipairs(ponds) do
		local flat = Vector3.new(at.X - position.X, 0, at.Z - position.Z)
		if flat.Magnitude <= range then
			return true
		end
	end
	return false
end

-- Their own garden, not merely somebody's. A visitor sitting on a bench in
-- another player's yard is a guest, and their can stays where it was.
local function inOwnGarden(player, position)
	if not WorldConfig.InsideAnyLot(position) then
		return false
	end
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return false
	end
	local index = lot:GetAttribute("LotIndex")
	if not index then
		return false
	end
	local base = WorldConfig.GetLotCFrame(index)
	local local_ = base:PointToObjectSpace(position)
	return math.abs(local_.X) <= WorldConfig.Lot.Width / 2 + 2
		and local_.Z >= -4 and local_.Z <= WorldConfig.Lot.Depth + 4
end

local function seatOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not humanoid.Sit then
		return nil
	end
	local seat = humanoid.SeatPart
	if not seat then
		return nil
	end
	return seat
end

------------------------------------------------------------------------
-- The watering can, filling itself while you sit in your own garden
------------------------------------------------------------------------

local function pour(player, entry, seconds)
	entry.banked = entry.banked + seconds
	local pours, left = Config.Pours(entry.banked)
	if pours <= 0 then
		return
	end
	entry.banked = left

	local max = player:GetAttribute("WaterCanMax")
	local left_ = player:GetAttribute("WaterCan")
	if type(max) ~= "number" or type(left_) ~= "number" then
		return
	end
	if left_ >= max then
		-- Full already: bank nothing, so a player who sits with a full can and
		-- then waters does not get a free burst out of time served.
		entry.banked = 0
		return
	end

	local now = math.min(max, left_ + pours)
	player:SetAttribute("WaterCan", now)

	if not entry.told then
		entry.told = true
		if _G.Notify then
			_G.Notify(player, {
				type = "info",
				title = "Sitting a while",
				message = "The can fills itself while you sit in your own garden.",
				priority = 1,
			})
		end
	end
end

------------------------------------------------------------------------
-- State the other systems read
------------------------------------------------------------------------

-- Anything reading this gets a table it can trust the shape of, seated or not
_G.SitState = function(player)
	local entry = player and state[player]
	if not entry or not entry.seated then
		return { seated = false, since = 0, ownGarden = false, byWater = false }
	end
	local seat = entry.seat
	return {
		seated = true,
		since = entry.since,
		ownGarden = entry.ownGarden or false,
		byWater = entry.byWater or false,
		position = seat and seat.Parent and seat.Position or nil,
	}
end

-- The two narrow questions, so a caller does not have to know the shape
_G.SitByWater = function(player)
	local s = _G.SitState(player)
	return s.seated and s.byWater
end

-- Where a cat should come to, or nil if nobody is sitting still long enough
_G.SeatedInGarden = function(player)
	local s = _G.SitState(player)
	if s.seated and s.ownGarden and s.since >= Config.CatNoticeSeconds and s.position then
		return s.position
	end
	return nil
end

------------------------------------------------------------------------
-- The watch
------------------------------------------------------------------------

local function watch(player)
	state[player] = blank()
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	watch(player)
end
Players.PlayerRemoving:Connect(function(player)
	state[player] = nil
end)

task.spawn(function()
	Workspace:WaitForChild(WorldConfig.WorldFolderName, 40)
	task.wait(5)
	gatherPonds()
	print("[SitRewards] Ready, " .. #ponds .. " ponds to sit beside")

	while true do
		task.wait(TICK)
		for _, player in ipairs(Players:GetPlayers()) do
			local entry = state[player]
			if entry then
				local seat = seatOf(player)
				if not seat then
					if entry.seated then
						entry.seated = false
						entry.since = 0
						entry.seat = nil
						entry.told = false
					end
				else
					if entry.seat ~= seat then
						-- A different seat is a new sit: the clock restarts but
						-- the banked water does not, so moving along a bench
						-- costs nothing.
						entry.seat = seat
						entry.since = 0
					end
					entry.seated = true
					entry.since = entry.since + TICK
					local at = seat.Position
					entry.ownGarden = inOwnGarden(player, at)
					entry.byWater = nearWater(at)
					if entry.ownGarden then
						pour(player, entry, TICK)
					end
				end
			end
		end
	end
end)

-- A countryside rebuild moves the ponds, so let a run refresh them
_G.RefreshSitPonds = gatherPonds
