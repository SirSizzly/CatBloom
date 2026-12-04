-- LeaderboardUI.client.lua (StarterPlayerScripts)
-- Leaderboard viewer with category tabs, scrolling list, and player rank display

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetLeaderboardRemote = Remotes:WaitForChild("GetLeaderboard")
local GetPlayerRankRemote = Remotes:WaitForChild("GetPlayerRank")

-- Colors (pastel cozy theme)
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	accent = Color3.fromRGB(180, 220, 160),
	tabActive = Color3.fromRGB(180, 220, 160),
	tabInactive = Color3.fromRGB(230, 225, 215),
	gold = Color3.fromRGB(240, 200, 80),
	silver = Color3.fromRGB(192, 192, 210),
	bronze = Color3.fromRGB(205, 150, 100),
	playerHighlight = Color3.fromRGB(220, 240, 210),
	refreshButton = Color3.fromRGB(160, 200, 230),
	stroke = Color3.fromRGB(210, 200, 190),
}

-- Leaderboard categories (matches server)
local CATEGORIES = {
	{ key = "MuseumCompletion", label = "Museum" },
	{ key = "TotalFlowersHarvested", label = "Harvests" },
	{ key = "RebirthTier", label = "Rebirth" },
	{ key = "RarestItemScore", label = "Rarest" },
	{ key = "TotalDonations", label = "Donations" },
	{ key = "LongestStreak", label = "Streaks" },
}

-- State
local currentCategory = CATEGORIES[1].key
local lastRefreshTime = 0
local panelOpen = false

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LeaderboardGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Toggle button
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "LeaderboardToggle"
toggleButton.Size = UDim2.new(0, 50, 0, 50)
toggleButton.Position = UDim2.new(0, 10, 1, -180)
toggleButton.AnchorPoint = Vector2.new(0, 1)
toggleButton.BackgroundColor3 = COLORS.gold
toggleButton.Text = "LB"
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.TextSize = 18
toggleButton.Font = Enum.Font.GothamBold
toggleButton.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 25)
toggleCorner.Parent = toggleButton

-- Main panel
local mainPanel = Instance.new("Frame")
mainPanel.Name = "LeaderboardPanel"
mainPanel.Size = UDim2.new(0, 600, 0, 320)
mainPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
mainPanel.AnchorPoint = Vector2.new(0.5, 0.5)
mainPanel.BackgroundColor3 = COLORS.background
mainPanel.Visible = false
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = mainPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.stroke
panelStroke.Thickness = 1
panelStroke.Parent = mainPanel

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundTransparency = 1
titleBar.Parent = mainPanel

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -50, 1, 0)
titleText.Position = UDim2.new(0, 15, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "Leaderboards"
titleText.TextColor3 = COLORS.text
titleText.TextSize = 18
titleText.Font = Enum.Font.GothamBold
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = titleBar

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 5)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textSecondary
closeBtn.TextSize = 16
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

closeBtn.MouseButton1Click:Connect(function()
	mainPanel.Visible = false
	panelOpen = false
end)

-- Tab bar
local tabBar = Instance.new("ScrollingFrame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, -20, 0, 32)
tabBar.Position = UDim2.new(0, 10, 0, 42)
tabBar.BackgroundTransparency = 1
tabBar.ScrollBarThickness = 0
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.CanvasSize = UDim2.new(0, 0, 0, 32)
tabBar.Parent = mainPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 4)
tabLayout.Parent = tabBar

local tabButtons = {}

-- Scrolling list for entries
local listFrame = Instance.new("ScrollingFrame")
listFrame.Name = "EntryList"
listFrame.Size = UDim2.new(1, -20, 1, -150)
listFrame.Position = UDim2.new(0, 10, 0, 80)
listFrame.BackgroundTransparency = 1
listFrame.ScrollBarThickness = 4
listFrame.ScrollBarImageColor3 = COLORS.textSecondary
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.Parent = mainPanel

local listLayout = Instance.new("UIGridLayout")
listLayout.CellSize = UDim2.new(0, 286, 0, 32)
listLayout.CellPadding = UDim2.new(0, 8, 0, 2)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listFrame

-- Player rank bar at bottom
local playerRankBar = Instance.new("Frame")
playerRankBar.Name = "PlayerRank"
playerRankBar.Size = UDim2.new(1, -20, 0, 40)
playerRankBar.Position = UDim2.new(0, 10, 1, -55)
playerRankBar.BackgroundColor3 = COLORS.playerHighlight
playerRankBar.Parent = mainPanel

local rankBarCorner = Instance.new("UICorner")
rankBarCorner.CornerRadius = UDim.new(0, 8)
rankBarCorner.Parent = playerRankBar

local playerRankLabel = Instance.new("TextLabel")
playerRankLabel.Size = UDim2.new(1, -20, 1, 0)
playerRankLabel.Position = UDim2.new(0, 10, 0, 0)
playerRankLabel.BackgroundTransparency = 1
playerRankLabel.Text = "Your Rank: ..."
playerRankLabel.TextColor3 = COLORS.text
playerRankLabel.TextSize = 13
playerRankLabel.Font = Enum.Font.GothamBold
playerRankLabel.TextXAlignment = Enum.TextXAlignment.Left
playerRankLabel.Parent = playerRankBar

-- Refresh button
local refreshBtn = Instance.new("TextButton")
refreshBtn.Name = "Refresh"
refreshBtn.Size = UDim2.new(0, 70, 0, 40)
refreshBtn.Position = UDim2.new(1, -80, 1, -55 + 7)
refreshBtn.BackgroundColor3 = COLORS.refreshButton
refreshBtn.Text = "Refresh"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.TextSize = 11
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.Parent = mainPanel

local refreshCorner = Instance.new("UICorner")
refreshCorner.CornerRadius = UDim.new(0, 6)
refreshCorner.Parent = refreshBtn

-- Create a leaderboard entry row
local function createEntryRow(rank, playerName, value, suffix, isCurrentPlayer, layoutOrder)
	local row = Instance.new("Frame")
	row.Name = "Entry_" .. tostring(rank)
	row.Size = UDim2.new(1, 0, 0, 32)
	row.LayoutOrder = layoutOrder
	row.BackgroundColor3 = isCurrentPlayer and COLORS.playerHighlight or COLORS.panel
	row.BackgroundTransparency = isCurrentPlayer and 0 or 0.3

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 6)
	rowCorner.Parent = row

	-- Rank number
	local rankColor = COLORS.text
	if rank == 1 then rankColor = COLORS.gold
	elseif rank == 2 then rankColor = COLORS.silver
	elseif rank == 3 then rankColor = COLORS.bronze
	end

	local rankLabel = Instance.new("TextLabel")
	rankLabel.Size = UDim2.new(0, 35, 1, 0)
	rankLabel.Position = UDim2.new(0, 8, 0, 0)
	rankLabel.BackgroundTransparency = 1
	rankLabel.Text = "#" .. tostring(rank)
	rankLabel.TextColor3 = rankColor
	rankLabel.TextSize = 13
	rankLabel.Font = Enum.Font.GothamBold
	rankLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankLabel.Parent = row

	-- Player name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -120, 1, 0)
	nameLabel.Position = UDim2.new(0, 48, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = playerName
	nameLabel.TextColor3 = COLORS.text
	nameLabel.TextSize = 12
	nameLabel.Font = isCurrentPlayer and Enum.Font.GothamBold or Enum.Font.Gotham
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = row

	-- Value
	local valueLabel = Instance.new("TextLabel")
	valueLabel.Size = UDim2.new(0, 65, 1, 0)
	valueLabel.Position = UDim2.new(1, -70, 0, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = tostring(value) .. (suffix or "")
	valueLabel.TextColor3 = COLORS.textSecondary
	valueLabel.TextSize = 12
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = row

	return row
end

-- Fetch and display leaderboard data
local function loadLeaderboard(category)
	-- Clear existing entries
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	playerRankLabel.Text = "Loading..."

	-- Fetch from server
	local result = GetLeaderboardRemote:InvokeServer(category)
	if not result or not result.entries then
		playerRankLabel.Text = "Failed to load"
		return
	end

	local suffix = result.config and result.config.displaySuffix or ""
	local entries = result.entries

	-- Create entry rows
	for i, entry in ipairs(entries) do
		local isMe = entry.userId == player.UserId
		local row = createEntryRow(entry.rank, entry.playerName, entry.value, suffix, isMe, i)
		row.Parent = listFrame
	end

	-- Get player's own rank
	local rankData = GetPlayerRankRemote:InvokeServer(category)
	if rankData and rankData.rank then
		playerRankLabel.Text = "Your Rank: #" .. tostring(rankData.rank) .. " (" .. tostring(rankData.value) .. suffix .. ")"
	elseif rankData and rankData.value and rankData.value > 0 then
		playerRankLabel.Text = "Your Score: " .. tostring(rankData.value) .. suffix .. " (not ranked in top 100)"
	else
		playerRankLabel.Text = "Not ranked yet. Keep playing!"
	end

	lastRefreshTime = os.time()
end

-- Create tab buttons
for i, cat in ipairs(CATEGORIES) do
	local tab = Instance.new("TextButton")
	tab.Name = "Tab_" .. cat.key
	tab.Size = UDim2.new(0, 70, 0, 40)
	tab.LayoutOrder = i
	tab.BackgroundColor3 = (cat.key == currentCategory) and COLORS.tabActive or COLORS.tabInactive
	tab.Text = cat.label
	tab.TextColor3 = (cat.key == currentCategory) and Color3.fromRGB(255, 255, 255) or COLORS.text
	tab.TextSize = 11
	tab.Font = Enum.Font.GothamBold
	tab.Parent = tabBar

	local tabCorner = Instance.new("UICorner")
	tabCorner.CornerRadius = UDim.new(0, 6)
	tabCorner.Parent = tab

	tabButtons[cat.key] = tab

	tab.MouseButton1Click:Connect(function()
		-- Update tab visuals
		for key, btn in pairs(tabButtons) do
			if key == cat.key then
				btn.BackgroundColor3 = COLORS.tabActive
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				btn.BackgroundColor3 = COLORS.tabInactive
				btn.TextColor3 = COLORS.text
			end
		end

		currentCategory = cat.key
		loadLeaderboard(cat.key)
	end)
end

-- Refresh button
refreshBtn.MouseButton1Click:Connect(function()
	local now = os.time()
	if (now - lastRefreshTime) < 60 then
		refreshBtn.Text = "Wait " .. tostring(60 - (now - lastRefreshTime)) .. "s"
		task.delay(2, function()
			refreshBtn.Text = "Refresh"
		end)
		return
	end

	refreshBtn.Text = "..."
	loadLeaderboard(currentCategory)
	refreshBtn.Text = "Refresh"
end)

-- Toggle panel
-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Leaderboard = function()
	dockEvent:Fire()
end
toggleButton.Visible = false
dockEvent.Event:Connect(function()
	panelOpen = not mainPanel.Visible
	mainPanel.Visible = panelOpen
	if panelOpen then
		loadLeaderboard(currentCategory)
	end
end)

print("[CatBloom] LeaderboardUI initialized")
