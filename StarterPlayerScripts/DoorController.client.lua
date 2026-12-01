-- DoorController.client.lua (StarterPlayerScripts)
-- Opens every part tagged "AutoDoor" when the local player walks up to it and
-- closes it again when they leave. Runs on each player's own device, so a door
-- opens instantly for the person using it and costs the server nothing.
--
-- Optional attributes on the door part:
--   OpenOffset    Vector3, how far the door slides in its own space. Default: its own width to the side.
--   OpenDistance  number, studs. Default comes from WorldConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local DOOR_TAG = WorldConfig.Tags.AutoDoor
local CHECK_INTERVAL = 0.15

local player = Players.LocalPlayer
local doors = {}  -- part -> { closed = CFrame, open = CFrame, isOpen = bool }

local function registerDoor(part)
	if not part:IsA("BasePart") or doors[part] then
		return
	end
	local offset = part:GetAttribute("OpenOffset")
	if typeof(offset) ~= "Vector3" then
		offset = Vector3.new(part.Size.X, 0, 0)
	end
	doors[part] = {
		closed = part.CFrame,
		open = part.CFrame * CFrame.new(offset),
		isOpen = false,
	}
end

local function unregisterDoor(part)
	doors[part] = nil
end

local function setDoorOpen(part, state, shouldOpen)
	if state.isOpen == shouldOpen then
		return
	end
	state.isOpen = shouldOpen
	local tweenInfo = TweenInfo.new(WorldConfig.Doors.TweenTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(part, tweenInfo, { CFrame = shouldOpen and state.open or state.closed }):Play()
end

for _, part in ipairs(CollectionService:GetTagged(DOOR_TAG)) do
	registerDoor(part)
end
CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(registerDoor)
CollectionService:GetInstanceRemovedSignal(DOOR_TAG):Connect(unregisterDoor)

while true do
	task.wait(CHECK_INTERVAL)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		for part, state in pairs(doors) do
			if part.Parent then
				local openDistance = part:GetAttribute("OpenDistance") or WorldConfig.Doors.OpenDistance
				local distance = (root.Position - state.closed.Position).Magnitude
				setDoorOpen(part, state, distance <= openDistance)
			end
		end
	end
end
