-- SprintController.client.lua (StarterPlayerScripts)
--
-- How fast you move, decided entirely by where you are standing.
--
-- You run everywhere by default: the street, the plaza, the countryside. You
-- drop to a walk inside a garden lot, inside a home and inside the museum,
-- where the rooms are small, the furniture is close together and running just
-- means bouncing off the walls.
--
-- There is no key to hold and no button to tap. It used to be opt in, a held
-- Shift on desktop and a round toggle by the thumb on touch, and that was
-- wrong in two ways. The street is long and the countryside is longer, so
-- running is what you want almost all of the time and making it the thing you
-- have to ask for taxed the whole map. And the button sat on top of the shop's
-- Buy row and the cat list's Use row, so a thumb reaching for either hit Run.
--
-- Slowing down in a garden is the point rather than a restriction. It is the
-- one place you are meant to be looking at things.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local player = Players.LocalPlayer

local WALK_SPEED = 16
local RUN_SPEED = 24
local ZONE_CHECK_EVERY = 0.25

local running = true
local humanoid = nil

------------------------------------------------------------------------
-- Where you are
------------------------------------------------------------------------

-- Home and museum interiors are whole separate rooms reached by portal, and
-- the server already records which one you are in, so there is nothing to
-- measure. A garden is out in the open, so that one is a position test.
local function shouldRunHere()
	if (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 then return false end
	if (player:GetAttribute("ViewingHomeOf") or 0) ~= 0 then return false end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return true end
	return not WorldConfig.InsideAnyLot(root.Position)
end

------------------------------------------------------------------------
-- Applying it
------------------------------------------------------------------------

local function apply()
	if not humanoid or humanoid.Health <= 0 then return end
	local target = running and RUN_SPEED or WALK_SPEED
	if humanoid.WalkSpeed ~= target then
		humanoid.WalkSpeed = target
	end
end

------------------------------------------------------------------------
-- Keeping up with the character
------------------------------------------------------------------------

local function hook(character)
	humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	-- A fresh character starts at Roblox's default 16. Work out where it
	-- actually is and set the speed to match, rather than waiting up to a
	-- quarter second for the zone check to notice.
	running = shouldRunHere()
	apply()
end

if player.Character then
	task.spawn(hook, player.Character)
end
player.CharacterAdded:Connect(hook)

local sinceCheck = 0
RunService.Heartbeat:Connect(function(delta)
	sinceCheck += delta
	if sinceCheck < ZONE_CHECK_EVERY then
		return
	end
	sinceCheck = 0

	local nowRunning = shouldRunHere()
	if nowRunning ~= running then
		running = nowRunning
	end
	-- Applied every check rather than only on a change, because anything else
	-- that sets WalkSpeed, a tool or an emote, would otherwise stick.
	apply()
end)

print("[Sprint] Ready, running by default")
