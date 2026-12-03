-- HomeRoomGuard.server.lua (ServerScriptService)
-- Keeps everyone out of the rooms a home has not built yet.
--
-- The boards across a closed doorway are only collision, and collision is
-- decided on the player's own device: a jump against the boards with a
-- little lag, or a device that simply turns the collision off, walks
-- straight through. The server never trusted the boards for anything
-- that matters (trophies past the home's slot count are refused in
-- HomeSystem), but standing in a room you have not paid for is a thing
-- players will show each other, so it is closed here too.
--
-- Every few tenths of a second, anyone inside a home is checked against
-- HomeConfig.RoomBounds for the home they are visiting. Inside a room that
-- home does not have, they are set down just inside the living room by the
-- closed door and told why, once. The owner's level is read on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HomeConfig = require(ReplicatedStorage:WaitForChild("HomeConfig"))

local CHECK_EVERY = 0.4
local NOTICE_COOLDOWN = 6
local ROOT_ABOVE_FLOOR = 3.2
local ORIGIN = HomeConfig.Origin
local FLOOR_Y = ORIGIN.Y + 1

local lastNotice = {}
local strikes = {}

local function homeLevelOf(ownerUserId)
	if _G.GetHomeLevel then
		return _G.GetHomeLevel(ownerUserId)
	end
	return 1
end

local function sendBack(player, root, room, ownerUserId)
	local hold = room.holdAt
	local target = Vector3.new(ORIGIN.X + hold.X, FLOOR_Y + ROOT_ABOVE_FLOOR, ORIGIN.Z + hold.Z)
	-- Face back into the living room, away from the closed door
	local away = Vector3.new(ORIGIN.X, FLOOR_Y + ROOT_ABOVE_FLOOR, ORIGIN.Z)
	if (away - target).Magnitude < 0.5 then
		away = target + Vector3.new(0, 0, 1)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	-- Move the whole character, the way PortalSystem does; a bare CFrame
	-- write on the root was seen to lose to the player's own simulation
	local character = root.Parent
	if character then
		character:PivotTo(CFrame.lookAt(target, away))
	else
		root.CFrame = CFrame.lookAt(target, away)
	end

	local now = os.clock()
	if (lastNotice[player] or 0) + NOTICE_COOLDOWN < now then
		lastNotice[player] = now
		local isOwner = ownerUserId == player.UserId
		local message = isOwner
			and ("The " .. room.name .. " is not built yet. Add it at the Home Plans board.")
			or ("This home does not have its " .. room.name .. " yet.")
		if _G.Notify then
			_G.Notify(player, { type = "info", title = "Not yet", message = message, priority = 1 })
		end
	end
	strikes[player] = (strikes[player] or 0) + 1
	if strikes[player] % 10 == 0 and _G.LogAnalytics then
		_G.LogAnalytics("LockedRoomEntered", player, { room = room.name, owner = ownerUserId, count = strikes[player] })
	end
end

local function check(player)
	local ownerUserId = player:GetAttribute("ViewingHomeOf") or 0
	if ownerUserId == 0 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position
	-- Only the home building itself; nothing at the street's height counts
	if math.abs(pos.Y - FLOOR_Y) > 30 then
		return
	end
	local localPos = Vector3.new(pos.X - ORIGIN.X, pos.Y - FLOOR_Y, pos.Z - ORIGIN.Z)
	local room = HomeConfig.LockedRoomAt(localPos, homeLevelOf(ownerUserId))
	if room then
		sendBack(player, root, room, ownerUserId)
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastNotice[player] = nil
	strikes[player] = nil
end)

task.spawn(function()
	while true do
		for _, player in ipairs(Players:GetPlayers()) do
			local ok, err = pcall(check, player)
			if not ok then
				warn("[HomeRoomGuard] " .. tostring(err))
			end
		end
		task.wait(CHECK_EVERY)
	end
end)

print("[HomeRoomGuard] Ready")
