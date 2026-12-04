-- FriendActivityUI.client.lua (StarterPlayerScripts)
-- Friend activity feed display for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetFriendActivityRemote = Remotes:WaitForChild("GetFriendActivity")
local FriendActivityUpdateRemote = Remotes:WaitForChild("FriendActivityUpdate")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	socialPurple = Color3.fromRGB(200, 170, 230),
	cardHover = Color3.fromRGB(248, 242, 235),
}

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FriendActivityGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Activity panel (opened from Social tab)
local activityPanel = Instance.new("Frame")
activityPanel.Name = "ActivityPanel"
activityPanel.Size = UDim2.new(0, 600, 0, 320)
activityPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
activityPanel.AnchorPoint = Vector2.new(0.5, 0.5)
activityPanel.BackgroundColor3 = COLORS.background
activityPanel.Visible = false
activityPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = activityPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.socialPurple
panelStroke.Thickness = 1
panelStroke.Parent = activityPanel

-- Header
local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -50, 0, 36)
header.Position = UDim2.new(0, 12, 0, 6)
header.BackgroundTransparency = 1
header.Text = "Friend Activity"
header.TextColor3 = COLORS.text
header.TextSize = 18
header.Font = Enum.Font.GothamBold
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = activityPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 8)
closeBtn.BackgroundColor3 = COLORS.panel
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textSecondary
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = activityPanel

local closeBtnCorner = Instance.new("UICorner")
closeBtnCorner.CornerRadius = UDim.new(0, 15)
closeBtnCorner.Parent = closeBtn

-- Scroll frame for activity entries
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "ActivityList"
scrollFrame.Size = UDim2.new(1, -20, 1, -50)
scrollFrame.Position = UDim2.new(0, 10, 0, 44)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 3
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = activityPanel

local listLayout = Instance.new("UIGridLayout")
listLayout.CellSize = UDim2.new(0, 286, 0, 60)
listLayout.CellPadding = UDim2.new(0, 8, 0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 6)
listLayout.Parent = scrollFrame

-- Empty state label
local emptyLabel = Instance.new("TextLabel")
emptyLabel.Name = "EmptyLabel"
emptyLabel.Size = UDim2.new(1, 0, 0, 100)
emptyLabel.BackgroundTransparency = 1
emptyLabel.Text = "No recent activity from friends.\nKeep gardening together!"
emptyLabel.TextColor3 = COLORS.textSecondary
emptyLabel.TextSize = 13
emptyLabel.Font = Enum.Font.Gotham
emptyLabel.Parent = scrollFrame

-- Format relative time
local function formatRelativeTime(timestamp)
	local now = os.time()
	local diff = now - timestamp

	if diff < 60 then
		return "Just now"
	elseif diff < 3600 then
		local mins = math.floor(diff / 60)
		return mins .. (mins == 1 and " minute ago" or " minutes ago")
	elseif diff < 86400 then
		local hours = math.floor(diff / 3600)
		return hours .. (hours == 1 and " hour ago" or " hours ago")
	else
		local days = math.floor(diff / 86400)
		return days .. (days == 1 and " day ago" or " days ago")
	end
end

-- Create an activity card
local function createActivityCard(entry, layoutOrder)
	local card = Instance.new("Frame")
	card.Name = "Activity_" .. tostring(layoutOrder)
	card.Size = UDim2.new(1, 0, 0, 60)
	card.BackgroundColor3 = COLORS.panel
	card.LayoutOrder = layoutOrder

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	-- Avatar thumbnail placeholder (colored circle with initial)
	local avatarFrame = Instance.new("Frame")
	avatarFrame.Size = UDim2.new(0, 40, 0, 40)
	avatarFrame.Position = UDim2.new(0, 8, 0.5, 0)
	avatarFrame.AnchorPoint = Vector2.new(0, 0.5)
	avatarFrame.BackgroundColor3 = COLORS.socialPurple

	local avatarCorner = Instance.new("UICorner")
	avatarCorner.CornerRadius = UDim.new(0, 20)
	avatarCorner.Parent = avatarFrame

	local avatarLabel = Instance.new("TextLabel")
	avatarLabel.Size = UDim2.new(1, 0, 1, 0)
	avatarLabel.BackgroundTransparency = 1
	avatarLabel.Text = string.upper(string.sub(entry.fromName or "?", 1, 1))
	avatarLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	avatarLabel.TextSize = 18
	avatarLabel.Font = Enum.Font.GothamBold
	avatarLabel.Parent = avatarFrame

	-- Try to load actual thumbnail
	task.spawn(function()
		local thumbSuccess, thumbContent = pcall(function()
			return Players:GetUserThumbnailAsync(
				entry.fromUserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)

		if thumbSuccess and thumbContent then
			local avatarImage = Instance.new("ImageLabel")
			avatarImage.Size = UDim2.new(1, 0, 1, 0)
			avatarImage.BackgroundTransparency = 1
			avatarImage.Image = thumbContent
			avatarImage.Parent = avatarFrame

			local imgCorner = Instance.new("UICorner")
			imgCorner.CornerRadius = UDim.new(0, 20)
			imgCorner.Parent = avatarImage

			avatarLabel.Visible = false
		end
	end)

	avatarFrame.Parent = card

	-- Friend name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -100, 0, 18)
	nameLabel.Position = UDim2.new(0, 56, 0, 8)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = entry.fromName or "Friend"
	nameLabel.TextColor3 = COLORS.text
	nameLabel.TextSize = 13
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = card

	-- Activity description
	local descLabel = Instance.new("TextLabel")
	descLabel.Size = UDim2.new(1, -100, 0, 16)
	descLabel.Position = UDim2.new(0, 56, 0, 26)
	descLabel.BackgroundTransparency = 1
	descLabel.Text = entry.description or "did something notable!"
	descLabel.TextColor3 = COLORS.textSecondary
	descLabel.TextSize = 11
	descLabel.Font = Enum.Font.Gotham
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.TextTruncate = Enum.TextTruncate.AtEnd
	descLabel.Parent = card

	-- Timestamp
	local timeLabel = Instance.new("TextLabel")
	timeLabel.Size = UDim2.new(0, 80, 0, 14)
	timeLabel.Position = UDim2.new(1, -86, 0, 8)
	timeLabel.BackgroundTransparency = 1
	timeLabel.Text = formatRelativeTime(entry.timestamp or 0)
	timeLabel.TextColor3 = COLORS.textSecondary
	timeLabel.TextSize = 10
	timeLabel.Font = Enum.Font.Gotham
	timeLabel.TextXAlignment = Enum.TextXAlignment.Right
	timeLabel.Parent = card

	-- Tap to visit button (subtle)
	local visitBtn = Instance.new("TextButton")
	visitBtn.Size = UDim2.new(0, 50, 0, 18)
	visitBtn.Position = UDim2.new(1, -58, 1, -24)
	visitBtn.BackgroundColor3 = COLORS.accent
	visitBtn.BackgroundTransparency = 0.3
	visitBtn.Text = "Visit"
	visitBtn.TextColor3 = COLORS.text
	visitBtn.TextSize = 10
	visitBtn.Font = Enum.Font.GothamBold
	visitBtn.Parent = card

	local visitCorner = Instance.new("UICorner")
	visitCorner.CornerRadius = UDim.new(0, 6)
	visitCorner.Parent = visitBtn

	visitBtn.MouseButton1Click:Connect(function()
		-- Trigger museum visit for this friend
		local visitRemote = Remotes:FindFirstChild("RequestMuseumVisit")
		if visitRemote then
			visitRemote:FireServer(entry.fromUserId)
		end
	end)

	return card
end

-- Populate the activity feed
local function refreshFeed()
	-- Clear existing entries
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local activities = GetFriendActivityRemote:InvokeServer()

	if not activities or #activities == 0 then
		emptyLabel.Visible = true
		return
	end

	emptyLabel.Visible = false

	for i, entry in ipairs(activities) do
		local card = createActivityCard(entry, i)
		card.Parent = scrollFrame
	end
end

-- Toggle panel
closeBtn.MouseButton1Click:Connect(function()
	activityPanel.Visible = false
end)

-- Public toggle function
_G.ToggleFriendActivity = function()
	activityPanel.Visible = not activityPanel.Visible
	if activityPanel.Visible then
		refreshFeed()
	end
end

-- Listen for real-time activity updates
FriendActivityUpdateRemote.OnClientEvent:Connect(function(entry)
	-- Add to top of feed if panel is open
	if activityPanel.Visible then
		emptyLabel.Visible = false

		-- Shift existing cards down
		for _, child in ipairs(scrollFrame:GetChildren()) do
			if child:IsA("Frame") then
				child.LayoutOrder = child.LayoutOrder + 1
			end
		end

		local card = createActivityCard(entry, 0)
		card.Parent = scrollFrame

		-- Slide in animation
		card.BackgroundTransparency = 1
		TweenService:Create(card, TweenInfo.new(0.3), {
			BackgroundTransparency = 0
		}):Play()
	end
end)
