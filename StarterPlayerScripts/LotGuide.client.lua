-- LotGuide.client.lua (StarterPlayerScripts)
-- Helps a player find their own garden on the street.
--   * A small "Your garden" marker floats over their lot whenever they are away from it.
--   * On the first walk of a session a soft ribbon of light leads from the
--     player to their front gate. It fades for good once they arrive.
-- Everything here is local, so nobody sees another player's marker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local MARKER_HIDE_DISTANCE = 45   -- The marker hides when the player is this close
local ARRIVE_DISTANCE = 16        -- The ribbon is no longer needed inside this range

local worldFolder = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
local lotsFolder = worldFolder and worldFolder:WaitForChild("GardenLots", 30)
if not lotsFolder then
	return
end

local function findMyLot()
	for _, lot in ipairs(lotsFolder:GetChildren()) do
		if lot:GetAttribute("OwnerUserId") == player.UserId then
			return lot
		end
	end
	return nil
end

local lot = nil
for _ = 1, 60 do
	lot = findMyLot()
	if lot then
		break
	end
	task.wait(0.5)
end
if not lot then
	return
end

-- The front gate: the cobbled walk just inside the picket fence
local gatePosition = lot:GetPivot().Position
local paths = lot:FindFirstChild("Path")
local frontWalk = paths and paths:FindFirstChild("FrontWalk")
if frontWalk then
	gatePosition = frontWalk.Position
end

local anchor = Instance.new("Part")
anchor.Name = "LotGuideAnchor"
anchor.Size = Vector3.new(1, 1, 1)
anchor.Transparency = 1
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CFrame = CFrame.new(gatePosition.X, 0.6, gatePosition.Z)
anchor.Parent = Workspace

local groundAttachment = Instance.new("Attachment")
groundAttachment.Parent = anchor

local marker = Instance.new("BillboardGui")
marker.Name = "YourGardenMarker"
marker.Size = UDim2.fromOffset(136, 34)
marker.StudsOffsetWorldSpace = Vector3.new(0, 15, 0)
marker.AlwaysOnTop = true
marker.MaxDistance = 600
marker.Enabled = false
marker.Parent = anchor

local pill = Instance.new("TextLabel")
pill.Size = UDim2.fromScale(1, 1)
pill.BackgroundColor3 = Color3.fromRGB(255, 249, 240)
pill.BackgroundTransparency = 0.08
pill.Text = "\u{1F3E1} Your garden"
pill.TextColor3 = Color3.fromRGB(92, 74, 60)
pill.TextSize = 15
pill.Font = Enum.Font.FredokaOne
pill.Parent = marker
local pillCorner = Instance.new("UICorner")
pillCorner.CornerRadius = UDim.new(1, 0)
pillCorner.Parent = pill
local pillStroke = Instance.new("UIStroke")
pillStroke.Color = Color3.fromRGB(190, 220, 170)
pillStroke.Thickness = 2
pillStroke.Parent = pill

local beam = Instance.new("Beam")
beam.Name = "LotGuideRibbon"
beam.Attachment1 = groundAttachment
beam.Width0 = 0.9
beam.Width1 = 0.9
beam.FaceCamera = true
beam.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 190, 210))
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.08, 0.45),
	NumberSequenceKeypoint.new(0.9, 0.45),
	NumberSequenceKeypoint.new(1, 1),
})
beam.LightEmission = 0.5
beam.Segments = 1
beam.Enabled = false
beam.Parent = anchor

local arrived = false
local feetAttachment = nil

local function bindCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	feetAttachment = Instance.new("Attachment")
	feetAttachment.Name = "LotGuideFeet"
	feetAttachment.Position = Vector3.new(0, -2.4, 0)
	feetAttachment.Parent = root
	beam.Attachment0 = feetAttachment
end

if player.Character then
	task.spawn(bindCharacter, player.Character)
end
player.CharacterAdded:Connect(bindCharacter)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed = elapsed + dt
	if elapsed < 0.25 then
		return
	end
	elapsed = 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		marker.Enabled = false
		beam.Enabled = false
		return
	end
	-- Inside a museum the garden is far away, so hide both
	local viewing = player:GetAttribute("ViewingMuseumOf")
	local inMuseum = type(viewing) == "number" and viewing ~= 0
	local flat = Vector3.new(root.Position.X - gatePosition.X, 0, root.Position.Z - gatePosition.Z)
	local distance = flat.Magnitude
	if distance <= ARRIVE_DISTANCE then
		arrived = true
	end
	marker.Enabled = not inMuseum and distance > MARKER_HIDE_DISTANCE
	beam.Enabled = not inMuseum and not arrived and feetAttachment ~= nil and distance > ARRIVE_DISTANCE
end)
