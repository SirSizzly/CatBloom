-- NotificationUI.client.lua (StarterPlayerScripts)
-- Displays notification cards that slide in from the top-right corner
-- Max 3 visible at once, queued, with priority-colored borders and auto-dismiss

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NotifyRemote = Remotes:WaitForChild("NotifyPlayer")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	timerBarBg = Color3.fromRGB(230, 225, 215),
	borderLow = Color3.fromRGB(160, 210, 140),
	borderNormal = Color3.fromRGB(130, 180, 220),
	borderHigh = Color3.fromRGB(240, 180, 80),
	borderCritical = Color3.fromRGB(220, 110, 110),
	dismissButton = Color3.fromRGB(180, 170, 160),
}

local BORDER_COLORS = {
	Low = COLORS.borderLow,
	Normal = COLORS.borderNormal,
	High = COLORS.borderHigh,
	Critical = COLORS.borderCritical,
}

-- Layout
local CARD_WIDTH = 280
local CARD_HEIGHT = 72
local CARD_GAP = 8
local MAX_VISIBLE = 3
local SLIDE_DURATION = 0.35
local RIGHT_MARGIN = 12
local TOP_MARGIN = 60

-- State
local visibleCards = {} -- ordered list of active card frames
local notificationQueue = {} -- waiting to be shown

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NotificationGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 100
screenGui.Parent = playerGui

-- Container for notification cards
local container = Instance.new("Frame")
container.Name = "NotifContainer"
container.Size = UDim2.new(0, CARD_WIDTH + RIGHT_MARGIN, 1, 0)
container.Position = UDim2.new(1, 0, 0, 0)
container.AnchorPoint = Vector2.new(1, 0)
container.BackgroundTransparency = 1
container.Parent = screenGui

-- Sound for high/critical notifications
local notifSound = Instance.new("Sound")
notifSound.Name = "NotifSound"
notifSound.SoundId = "rbxassetid://6042053626" -- Gentle chime
notifSound.Volume = 0.5
notifSound.Parent = SoundService

-- Calculate Y position for a card at a given index (0-based)
local function getCardY(index)
	return TOP_MARGIN + index * (CARD_HEIGHT + CARD_GAP)
end

-- Remove a card and shift others up
local function removeCard(card)
	-- Find and remove from visible list
	local removedIndex = nil
	for i, c in ipairs(visibleCards) do
		if c == card then
			removedIndex = i
			table.remove(visibleCards, i)
			break
		end
	end

	-- Slide out
	local slideOut = TweenService:Create(card, TweenInfo.new(SLIDE_DURATION * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(1, CARD_WIDTH + 20, card.Position.Y.Scale, card.Position.Y.Offset),
	})
	slideOut:Play()
	slideOut.Completed:Connect(function()
		card:Destroy()
	end)

	-- Shift remaining cards up
	if removedIndex then
		for i = 1, #visibleCards do
			local c = visibleCards[i]
			local targetY = getCardY(i - 1)
			TweenService:Create(c, TweenInfo.new(SLIDE_DURATION, Enum.EasingStyle.Quad), {
				Position = UDim2.new(1, -RIGHT_MARGIN, 0, targetY),
			}):Play()
		end
	end

	-- Show next queued notification if there is room
	task.defer(function()
		if #visibleCards < MAX_VISIBLE and #notificationQueue > 0 then
			local next = table.remove(notificationQueue, 1)
			showNotification(next)
		end
	end)
end

-- Create and show a notification card
function showNotification(notifData)
	if #visibleCards >= MAX_VISIBLE then
		table.insert(notificationQueue, notifData)
		return
	end

	local priority = notifData.priority or "Normal"
	local duration = notifData.duration or 5
	local borderColor = BORDER_COLORS[priority] or BORDER_COLORS.Normal

	-- Card frame
	local card = Instance.new("Frame")
	card.Name = "Notif_" .. (notifData.id or tostring(os.time()))
	card.Size = UDim2.new(0, CARD_WIDTH, 0, CARD_HEIGHT)

	local slotIndex = #visibleCards
	local targetY = getCardY(slotIndex)

	-- Start off-screen to the right
	card.Position = UDim2.new(1, CARD_WIDTH + 20, 0, targetY)
	card.AnchorPoint = Vector2.new(1, 0)
	card.BackgroundColor3 = COLORS.background
	card.ClipsDescendants = true
	card.Parent = container

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = card

	-- Drop shadow via stroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(210, 205, 195)
	stroke.Thickness = 1
	stroke.Parent = card

	-- Colored left border strip
	local borderStrip = Instance.new("Frame")
	borderStrip.Name = "BorderStrip"
	borderStrip.Size = UDim2.new(0, 4, 1, 0)
	borderStrip.Position = UDim2.new(0, 0, 0, 0)
	borderStrip.BackgroundColor3 = borderColor
	borderStrip.BorderSizePixel = 0
	borderStrip.Parent = card

	-- Title
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.new(1, -60, 0, 20)
	titleLabel.Position = UDim2.new(0, 14, 0, 10)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = notifData.title or "Notification"
	titleLabel.TextColor3 = COLORS.text
	titleLabel.TextSize = 13
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.Parent = card

	-- Message
	local messageLabel = Instance.new("TextLabel")
	messageLabel.Name = "Message"
	messageLabel.Size = UDim2.new(1, -24, 0, 28)
	messageLabel.Position = UDim2.new(0, 14, 0, 30)
	messageLabel.BackgroundTransparency = 1
	messageLabel.Text = notifData.message or ""
	messageLabel.TextColor3 = COLORS.textSecondary
	messageLabel.TextSize = 11
	messageLabel.Font = Enum.Font.Gotham
	messageLabel.TextXAlignment = Enum.TextXAlignment.Left
	messageLabel.TextWrapped = true
	messageLabel.TextTruncate = Enum.TextTruncate.AtEnd
	messageLabel.Parent = card

	-- Dismiss button for Critical notifications
	if priority == "Critical" then
		local dismissBtn = Instance.new("TextButton")
		dismissBtn.Name = "Dismiss"
		dismissBtn.Size = UDim2.new(0, 24, 0, 24)
		dismissBtn.Position = UDim2.new(1, -32, 0, 8)
		dismissBtn.BackgroundTransparency = 1
		dismissBtn.Text = "X"
		dismissBtn.TextColor3 = COLORS.dismissButton
		dismissBtn.TextSize = 14
		dismissBtn.Font = Enum.Font.GothamBold
		dismissBtn.Parent = card

		dismissBtn.MouseButton1Click:Connect(function()
			removeCard(card)
		end)
	end

	-- Timer bar at bottom (for non-Critical)
	local timerBar = nil
	if duration > 0 then
		local timerBg = Instance.new("Frame")
		timerBg.Name = "TimerBg"
		timerBg.Size = UDim2.new(1, 0, 0, 3)
		timerBg.Position = UDim2.new(0, 0, 1, -3)
		timerBg.BackgroundColor3 = COLORS.timerBarBg
		timerBg.BorderSizePixel = 0
		timerBg.Parent = card

		timerBar = Instance.new("Frame")
		timerBar.Name = "TimerFill"
		timerBar.Size = UDim2.new(1, 0, 1, 0)
		timerBar.BackgroundColor3 = borderColor
		timerBar.BorderSizePixel = 0
		timerBar.Parent = timerBg
	end

	-- Tap to open relevant UI
	local tapButton = Instance.new("TextButton")
	tapButton.Name = "TapArea"
	tapButton.Size = UDim2.new(1, 0, 1, 0)
	tapButton.BackgroundTransparency = 1
	tapButton.Text = ""
	tapButton.Parent = card

	tapButton.MouseButton1Click:Connect(function()
		local action = notifData.data and notifData.data.action
		if action then
			-- Fire a local event that other UI scripts can listen to
			local actionEvent = ReplicatedStorage:FindFirstChild("UIAction")
			if not actionEvent then
				actionEvent = Instance.new("BindableEvent")
				actionEvent.Name = "UIAction"
				actionEvent.Parent = ReplicatedStorage
			end
			actionEvent:Fire(action)
		end
		removeCard(card)
	end)

	-- Add to visible list
	table.insert(visibleCards, card)

	-- Play sound for high priority
	if notifData.playSound then
		notifSound:Play()
	end

	-- Slide in
	TweenService:Create(card, TweenInfo.new(SLIDE_DURATION, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -RIGHT_MARGIN, 0, targetY),
	}):Play()

	-- Auto-dismiss timer
	if duration > 0 and timerBar then
		-- Animate timer bar shrinking
		TweenService:Create(timerBar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
			Size = UDim2.new(0, 0, 1, 0),
		}):Play()

		task.delay(duration, function()
			if card and card.Parent then
				removeCard(card)
			end
		end)
	end
end

-- Listen for server notifications
NotifyRemote.OnClientEvent:Connect(function(payload)
	showNotification(payload)
end)

print("[Wildbloom] NotificationUI initialized")
