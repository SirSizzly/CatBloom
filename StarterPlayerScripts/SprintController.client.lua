-- SprintController.client.lua (StarterPlayerScripts)
--
-- The street is long and the countryside is longer. Walking the whole way at
-- 16 studs a second is the one part of CatBloom that felt like a chore.
--
-- Sprint is on out on the street, the plaza and the countryside. It is off
-- inside a garden lot, inside a home and inside the museum, where the rooms
-- are small, the furniture is close together and running just means bouncing
-- off the walls.
--
-- Desktop holds Shift. Touch gets a round button by the thumb, which toggles
-- rather than holds, because holding a button and steering with the same hand
-- does not work. The button greys out the moment you step somewhere sprint is
-- not allowed, so it is never a mystery why you slowed down.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local WALK_SPEED = 16
local SPRINT_SPEED = 24
local ZONE_CHECK_EVERY = 0.25

local COLORS = {
	idle = Color3.fromRGB(252, 248, 238),
	active = Color3.fromRGB(196, 224, 182),
	blocked = Color3.fromRGB(226, 222, 212),
	text = Color3.fromRGB(96, 110, 86),
	textOff = Color3.fromRGB(168, 164, 156),
	stroke = Color3.fromRGB(206, 214, 192),
}

local wanted = false      -- the player is asking to sprint
local allowed = true      -- the ground they are standing on permits it
local humanoid = nil

------------------------------------------------------------------------
-- Where you are
------------------------------------------------------------------------

-- Home and museum interiors are whole separate rooms reached by portal, and
-- the server already records which one you are in, so there is nothing to
-- measure. A garden is out in the open, so that one is a position test.
local function sprintAllowedHere()
	if (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 then return false end
	if (player:GetAttribute("ViewingHomeOf") or 0) ~= 0 then return false end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return true end
	return not WorldConfig.InsideAnyLot(root.Position)
end

------------------------------------------------------------------------
-- The button
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "SprintGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.IgnoreGuiInset = true
gui.Enabled = UserInputService.TouchEnabled
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "SprintButton"
button.Size = UDim2.new(0, 62, 0, 62)
-- Up and left of the jump button, which Roblox puts in the bottom right
button.Position = UDim2.new(1, -150, 1, -96)
button.AnchorPoint = Vector2.new(1, 1)
button.BackgroundColor3 = COLORS.idle
button.BackgroundTransparency = 0.12
button.Text = "Run"
button.TextColor3 = COLORS.text
button.TextSize = 15
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = false
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = COLORS.stroke
stroke.Thickness = 2
stroke.Transparency = 0.2
stroke.Parent = button

local function paint()
	local color, textColor
	if not allowed then
		color, textColor = COLORS.blocked, COLORS.textOff
	elseif wanted then
		color, textColor = COLORS.active, COLORS.text
	else
		color, textColor = COLORS.idle, COLORS.text
	end
	TweenService:Create(button, TweenInfo.new(0.18), { BackgroundColor3 = color }):Play()
	button.TextColor3 = textColor
end

------------------------------------------------------------------------
-- Applying it
------------------------------------------------------------------------

local function apply()
	if not humanoid or humanoid.Health <= 0 then return end
	local target = (wanted and allowed) and SPRINT_SPEED or WALK_SPEED
	if humanoid.WalkSpeed ~= target then
		humanoid.WalkSpeed = target
	end
end

local function setWanted(value)
	if wanted == value then return end
	wanted = value
	paint()
	apply()
end

button.MouseButton1Click:Connect(function()
	if not allowed then return end
	setWanted(not wanted)
end)

-- Shift is a hold on a keyboard, which is what people expect there
ContextActionService:BindAction("CatBloomSprint", function(_, state)
	if state == Enum.UserInputState.Begin then
		setWanted(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		setWanted(false)
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3)

------------------------------------------------------------------------
-- Keeping up with the character
------------------------------------------------------------------------

local function hook(character)
	humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	-- A fresh character starts at the default speed. Put it back where the
	-- player left it rather than making them press the button again.
	apply()
end

if player.Character then
	task.spawn(hook, player.Character)
end
player.CharacterAdded:Connect(hook)

local sinceCheck = 0
RunService.Heartbeat:Connect(function(delta)
	sinceCheck = sinceCheck + delta
	if sinceCheck < ZONE_CHECK_EVERY then return end
	sinceCheck = 0

	local nowAllowed = sprintAllowedHere()
	if nowAllowed ~= allowed then
		allowed = nowAllowed
		-- Stepping into a garden puts the sprint away rather than parking it,
		-- so walking back out does not surprise you by taking off
		if not allowed then
			wanted = false
		end
		paint()
	end
	apply()
end)

paint()
