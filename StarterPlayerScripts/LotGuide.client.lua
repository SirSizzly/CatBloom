-- LotGuide.client.lua (StarterPlayerScripts)
-- Helps a player find their own garden on the street.
--   * A small "Your garden" marker floats over their lot whenever they are away from it.
--   * On the first walk of a session a trail of small glowing lights leads from
--     the player to their front gate. It goes away for good once they arrive.
-- Everything here is local, so nobody sees another player's marker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local MARKER_HIDE_DISTANCE = 45   -- The marker hides when the player is this close
local ARRIVE_DISTANCE = 16        -- The trail is no longer needed inside this range
local TRAIL_DOTS = 10             -- Lights in the trail
local TRAIL_SPACING = 6           -- Studs between lights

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

local trail = Instance.new("Folder")
trail.Name = "LotGuideTrail"
trail.Parent = Workspace
local dots = {}
for index = 1, TRAIL_DOTS do
	local dot = Instance.new("Part")
	dot.Name = "TrailLight"
	dot.Shape = Enum.PartType.Ball
	dot.Size = Vector3.new(0.7, 0.7, 0.7)
	dot.Material = Enum.Material.Neon
	dot.Color = index % 2 == 0 and Color3.fromRGB(255, 190, 210) or Color3.fromRGB(255, 226, 150)
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanQuery = false
	dot.CanTouch = false
	dot.CastShadow = false
	dot.Transparency = 1
	dot.Parent = trail
	dots[index] = dot
end

local arrived = false

local function hideTrail()
	for _, dot in ipairs(dots) do
		dot.Transparency = 1
	end
end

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
		hideTrail()
		return
	end
	-- Inside a museum the garden is far away, so hide both
	local viewing = player:GetAttribute("ViewingMuseumOf")
	local inMuseum = type(viewing) == "number" and viewing ~= 0
	local flat = Vector3.new(gatePosition.X - root.Position.X, 0, gatePosition.Z - root.Position.Z)
	local distance = flat.Magnitude
	if distance <= ARRIVE_DISTANCE then
		arrived = true
	end
	marker.Enabled = not inMuseum and distance > MARKER_HIDE_DISTANCE
	if inMuseum or arrived or distance <= ARRIVE_DISTANCE then
		hideTrail()
		return
	end
	-- Lights sit along the line to the gate, starting a few steps ahead of the player
	local direction = flat.Unit
	local groundY = root.Position.Y - 1.3
	for index, dot in ipairs(dots) do
		local along = 4 + (index - 1) * TRAIL_SPACING
		if along < distance - 2 then
			dot.Position = Vector3.new(root.Position.X, groundY, root.Position.Z) + direction * along
			dot.Transparency = 0.15 + 0.06 * index
		else
			dot.Transparency = 1
		end
	end
end)
