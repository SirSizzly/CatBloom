-- AchievementUI.client.lua (StarterPlayerScripts)
-- Achievement viewer and unlock popup for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetAchievementsRemote = Remotes:WaitForChild("GetAchievements")
local AchievementUnlockedRemote = Remotes:WaitForChild("AchievementUnlocked")
local AchievementProgressRemote = Remotes:WaitForChild("AchievementProgress")

------------------------------------------------------------------------
-- Colour palette (pastel cozy)
------------------------------------------------------------------------
local C = {
	bg        = Color3.fromRGB(252, 247, 240),
	panel     = Color3.fromRGB(255, 255, 255),
	border    = Color3.fromRGB(215, 208, 198),
	text      = Color3.fromRGB(75, 68, 58),
	textSoft  = Color3.fromRGB(145, 138, 128),
	accent    = Color3.fromRGB(165, 210, 145),
	accentDk  = Color3.fromRGB(115, 170, 95),
	locked    = Color3.fromRGB(220, 215, 208),
	lockedTxt = Color3.fromRGB(180, 174, 165),
	tab       = Color3.fromRGB(240, 235, 228),
	tabSel    = Color3.fromRGB(180, 220, 160),
	progBg    = Color3.fromRGB(230, 225, 218),
	progFill  = Color3.fromRGB(160, 210, 140),
	popupBg   = Color3.fromRGB(245, 240, 232),
	gold      = Color3.fromRGB(240, 200, 80),
	silver    = Color3.fromRGB(192, 192, 210),
	bronze    = Color3.fromRGB(205, 150, 100),
	lavender  = Color3.fromRGB(200, 180, 225),
}

local TIER_COLORS = {
	BRONZE = C.bronze,
	SILVER = C.silver,
	GOLD   = C.gold,
}

local CATEGORIES = { "Garden", "Collection", "Museum", "Social", "Mastery", "Dedication" }

------------------------------------------------------------------------
-- UI scaffolding
------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AchievementGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Toggle button (bottom left, next to quest button)
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "AchievementToggle"
toggleBtn.Size = UDim2.new(0, 50, 0, 50)
toggleBtn.Position = UDim2.new(0, 68, 1, -120)
toggleBtn.AnchorPoint = Vector2.new(0, 1)
toggleBtn.BackgroundColor3 = C.lavender
toggleBtn.Text = "A"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 22
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 25)
toggleCorner.Parent = toggleBtn

-- Main panel
local mainPanel = Instance.new("Frame")
mainPanel.Name = "AchievementPanel"
mainPanel.Size = UDim2.new(0, 600, 0, 320)
mainPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
mainPanel.AnchorPoint = Vector2.new(0.5, 0.5)
mainPanel.BackgroundColor3 = C.bg
mainPanel.Visible = false
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 14)
panelCorner.Parent = mainPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = C.border
panelStroke.Thickness = 1
panelStroke.Parent = mainPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -36, 0, 6)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = C.textSoft
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = mainPanel

-- Header
local header = Instance.new("TextLabel")
header.Name = "Header"
header.Size = UDim2.new(1, -50, 0, 36)
header.Position = UDim2.new(0, 14, 0, 6)
header.BackgroundTransparency = 1
header.Text = "Achievements"
header.TextColor3 = C.text
header.TextSize = 18
header.Font = Enum.Font.GothamBold
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = mainPanel

-- Score label
local scoreLabel = Instance.new("TextLabel")
scoreLabel.Name = "Score"
scoreLabel.Size = UDim2.new(1, -28, 0, 20)
scoreLabel.Position = UDim2.new(0, 14, 0, 38)
scoreLabel.BackgroundTransparency = 1
scoreLabel.Text = "0 / 0 unlocked"
scoreLabel.TextColor3 = C.accentDk
scoreLabel.TextSize = 13
scoreLabel.Font = Enum.Font.Gotham
scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
scoreLabel.Parent = mainPanel

-- Tab bar
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, -20, 0, 40)
tabBar.Position = UDim2.new(0, 10, 0, 64)
tabBar.BackgroundTransparency = 1
tabBar.Parent = mainPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 4)
tabLayout.Parent = tabBar

-- Scrolling content
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "Content"
scrollFrame.Size = UDim2.new(1, -20, 1, -120)
scrollFrame.Position = UDim2.new(0, 10, 0, 110)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.ScrollBarImageColor3 = C.textSoft
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = mainPanel

local contentLayout = Instance.new("UIGridLayout")
contentLayout.CellSize = UDim2.new(0, 286, 0, 80)
contentLayout.CellPadding = UDim2.new(0, 8, 0, 6)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = scrollFrame

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

local cachedData = {} -- raw from server
local selectedCategory = CATEGORIES[1]
local panelOpen = false

------------------------------------------------------------------------
-- Card builder
------------------------------------------------------------------------

local function createCard(info, order)
	local isLocked = not info.unlocked
	local isHidden = info.hidden and isLocked

	local card = Instance.new("Frame")
	card.Name = "Ach_" .. info.id
	card.Size = UDim2.new(1, 0, 0, 80)
	card.BackgroundColor3 = isLocked and C.locked or C.panel
	card.LayoutOrder = order

	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 8)
	cc.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = card

	-- Icon placeholder (circle with tier colour or generic)
	local icon = Instance.new("Frame")
	icon.Name = "Icon"
	icon.Size = UDim2.new(0, 40, 0, 40)
	icon.Position = UDim2.new(0, 0, 0, 8)
	local tierColor = info.tier and TIER_COLORS[info.tier] or C.accent
	icon.BackgroundColor3 = isLocked and C.lockedTxt or tierColor
	icon.Parent = card

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(1, 0)
	iconCorner.Parent = icon

	local iconText = Instance.new("TextLabel")
	iconText.Size = UDim2.new(1, 0, 1, 0)
	iconText.BackgroundTransparency = 1
	iconText.Text = isHidden and "?" or (info.unlocked and "!" or "")
	iconText.TextColor3 = Color3.fromRGB(255, 255, 255)
	iconText.TextSize = 20
	iconText.Font = Enum.Font.GothamBold
	iconText.Parent = icon

	-- Title
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -58, 0, 18)
	title.Position = UDim2.new(0, 50, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = info.title
	title.TextColor3 = isLocked and C.lockedTxt or C.text
	title.TextSize = 14
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = card

	-- Description
	local desc = Instance.new("TextLabel")
	desc.Name = "Desc"
	desc.Size = UDim2.new(1, -58, 0, 16)
	desc.Position = UDim2.new(0, 50, 0, 20)
	desc.BackgroundTransparency = 1
	desc.Text = info.description
	desc.TextColor3 = C.textSoft
	desc.TextSize = 11
	desc.Font = Enum.Font.Gotham
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextTruncate = Enum.TextTruncate.AtEnd
	desc.Parent = card

	-- Progress bar (for tiered or cumulative)
	if info.target and info.target > 1 and not isHidden then
		local pct = math.clamp((info.progress or 0) / info.target, 0, 1)

		local barBg = Instance.new("Frame")
		barBg.Name = "BarBg"
		barBg.Size = UDim2.new(1, -58, 0, 10)
		barBg.Position = UDim2.new(0, 50, 0, 42)
		barBg.BackgroundColor3 = C.progBg
		barBg.Parent = card

		local barCorner = Instance.new("UICorner")
		barCorner.CornerRadius = UDim.new(0, 5)
		barCorner.Parent = barBg

		local barFill = Instance.new("Frame")
		barFill.Name = "BarFill"
		barFill.Size = UDim2.new(pct, 0, 1, 0)
		barFill.BackgroundColor3 = info.unlocked and C.accentDk or C.progFill
		barFill.Parent = barBg

		local fillCorner = Instance.new("UICorner")
		fillCorner.CornerRadius = UDim.new(0, 5)
		fillCorner.Parent = barFill

		local barLabel = Instance.new("TextLabel")
		barLabel.Size = UDim2.new(1, -58, 0, 12)
		barLabel.Position = UDim2.new(0, 50, 0, 54)
		barLabel.BackgroundTransparency = 1
		barLabel.Text = (info.progress or 0) .. " / " .. info.target
		barLabel.TextColor3 = C.textSoft
		barLabel.TextSize = 10
		barLabel.Font = Enum.Font.Gotham
		barLabel.TextXAlignment = Enum.TextXAlignment.Left
		barLabel.Parent = card
	end

	-- Reward line
	if info.unlocked and info.reward then
		local parts = {}
		if info.reward.petals then table.insert(parts, info.reward.petals .. " Petals") end
		if info.reward.dewdrops then table.insert(parts, info.reward.dewdrops .. " Dewdrops") end
		if info.reward.title then table.insert(parts, 'Title: "' .. info.reward.title .. '"') end
		if info.reward.cosmetic then table.insert(parts, "Cosmetic") end

		if #parts > 0 then
			local rewardLbl = Instance.new("TextLabel")
			rewardLbl.Size = UDim2.new(1, -58, 0, 14)
			rewardLbl.Position = UDim2.new(0, 50, 1, -16)
			rewardLbl.BackgroundTransparency = 1
			rewardLbl.Text = "Reward: " .. table.concat(parts, ", ")
			rewardLbl.TextColor3 = C.accentDk
			rewardLbl.TextSize = 10
			rewardLbl.Font = Enum.Font.Gotham
			rewardLbl.TextXAlignment = Enum.TextXAlignment.Left
			rewardLbl.TextTruncate = Enum.TextTruncate.AtEnd
			rewardLbl.Parent = card
		end
	end

	return card
end

------------------------------------------------------------------------
-- Tab buttons
------------------------------------------------------------------------

local tabButtons = {}

local function buildTabs()
	for _, child in ipairs(tabBar:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	tabButtons = {}

	for i, cat in ipairs(CATEGORIES) do
		local btn = Instance.new("TextButton")
		btn.Name = "Tab_" .. cat
		btn.Size = UDim2.new(0, 50, 1, 0)
		btn.BackgroundColor3 = cat == selectedCategory and C.tabSel or C.tab
		btn.Text = cat:sub(1, 4)
		btn.TextColor3 = cat == selectedCategory and Color3.fromRGB(255, 255, 255) or C.text
		btn.TextSize = 11
		btn.Font = Enum.Font.GothamBold
		btn.LayoutOrder = i
		btn.AutomaticSize = Enum.AutomaticSize.X

		local btnPad = Instance.new("UIPadding")
		btnPad.PaddingLeft = UDim.new(0, 6)
		btnPad.PaddingRight = UDim.new(0, 6)
		btnPad.Parent = btn

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 6)
		btnCorner.Parent = btn

		btn.Parent = tabBar
		tabButtons[cat] = btn

		btn.MouseButton1Click:Connect(function()
			selectedCategory = cat
			refreshDisplay()
		end)
	end
end

------------------------------------------------------------------------
-- Refresh display
------------------------------------------------------------------------

function refreshDisplay()
	-- Clear cards
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	-- Update tab highlights
	for cat, btn in pairs(tabButtons) do
		btn.BackgroundColor3 = cat == selectedCategory and C.tabSel or C.tab
		btn.TextColor3 = cat == selectedCategory and Color3.fromRGB(255, 255, 255) or C.text
	end

	-- Count totals
	local totalUnlocked = 0
	local totalCount = 0

	local order = 0
	for _, info in ipairs(cachedData) do
		totalCount = totalCount + 1
		if info.unlocked then totalUnlocked = totalUnlocked + 1 end

		if info.category == selectedCategory then
			local card = createCard(info, order)
			card.Parent = scrollFrame
			order = order + 1
		end
	end

	scoreLabel.Text = totalUnlocked .. " / " .. totalCount .. " unlocked"
end

------------------------------------------------------------------------
-- Fetch and populate
------------------------------------------------------------------------

local function fetchData()
	local data = GetAchievementsRemote:InvokeServer()
	if data then
		cachedData = data
	end
end

------------------------------------------------------------------------
-- Toggle
------------------------------------------------------------------------

-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Achievements = function()
	dockEvent:Fire()
end
toggleBtn.Visible = false
dockEvent.Event:Connect(function()
	panelOpen = not mainPanel.Visible
	mainPanel.Visible = panelOpen
	if panelOpen then
		fetchData()
		refreshDisplay()
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	panelOpen = false
	mainPanel.Visible = false
end)

------------------------------------------------------------------------
-- Unlock popup
------------------------------------------------------------------------

local function showUnlockPopup(data)
	local popup = Instance.new("Frame")
	popup.Name = "AchPopup"
	popup.Size = UDim2.new(0, 280, 0, 70)
	popup.Position = UDim2.new(1, 10, 0.3, 0)
	popup.AnchorPoint = Vector2.new(0, 0)
	popup.BackgroundColor3 = C.popupBg
	popup.Parent = screenGui

	local popCorner = Instance.new("UICorner")
	popCorner.CornerRadius = UDim.new(0, 10)
	popCorner.Parent = popup

	local popStroke = Instance.new("UIStroke")
	popStroke.Color = C.accent
	popStroke.Thickness = 2
	popStroke.Parent = popup

	-- Tier icon
	local tierColor = data.tier and TIER_COLORS[data.tier] or C.accent
	local popIcon = Instance.new("Frame")
	popIcon.Size = UDim2.new(0, 44, 0, 44)
	popIcon.Position = UDim2.new(0, 12, 0.5, 0)
	popIcon.AnchorPoint = Vector2.new(0, 0.5)
	popIcon.BackgroundColor3 = tierColor
	popIcon.Parent = popup

	local popIconCorner = Instance.new("UICorner")
	popIconCorner.CornerRadius = UDim.new(1, 0)
	popIconCorner.Parent = popIcon

	local popIconText = Instance.new("TextLabel")
	popIconText.Size = UDim2.new(1, 0, 1, 0)
	popIconText.BackgroundTransparency = 1
	popIconText.Text = "!"
	popIconText.TextColor3 = Color3.fromRGB(255, 255, 255)
	popIconText.TextSize = 24
	popIconText.Font = Enum.Font.GothamBold
	popIconText.Parent = popIcon

	-- Title
	local popTitle = Instance.new("TextLabel")
	popTitle.Size = UDim2.new(1, -72, 0, 20)
	popTitle.Position = UDim2.new(0, 64, 0, 10)
	popTitle.BackgroundTransparency = 1
	popTitle.Text = "Achievement Unlocked!"
	popTitle.TextColor3 = C.accentDk
	popTitle.TextSize = 12
	popTitle.Font = Enum.Font.GothamBold
	popTitle.TextXAlignment = Enum.TextXAlignment.Left
	popTitle.Parent = popup

	local popName = Instance.new("TextLabel")
	popName.Size = UDim2.new(1, -72, 0, 20)
	popName.Position = UDim2.new(0, 64, 0, 28)
	popName.BackgroundTransparency = 1
	popName.Text = data.title or "Achievement"
	popName.TextColor3 = C.text
	popName.TextSize = 15
	popName.Font = Enum.Font.GothamBold
	popName.TextXAlignment = Enum.TextXAlignment.Left
	popName.Parent = popup

	-- Reward summary
	local rewardParts = {}
	if data.reward then
		if data.reward.petals then table.insert(rewardParts, "+" .. data.reward.petals .. " Petals") end
		if data.reward.dewdrops then table.insert(rewardParts, "+" .. data.reward.dewdrops .. " Dewdrops") end
	end

	local popReward = Instance.new("TextLabel")
	popReward.Size = UDim2.new(1, -72, 0, 14)
	popReward.Position = UDim2.new(0, 64, 0, 48)
	popReward.BackgroundTransparency = 1
	popReward.Text = #rewardParts > 0 and table.concat(rewardParts, "  ") or ""
	popReward.TextColor3 = C.gold
	popReward.TextSize = 11
	popReward.Font = Enum.Font.GothamBold
	popReward.TextXAlignment = Enum.TextXAlignment.Left
	popReward.Parent = popup

	-- Sparkle effect (simple rotating star label)
	local sparkle = Instance.new("TextLabel")
	sparkle.Size = UDim2.new(0, 20, 0, 20)
	sparkle.Position = UDim2.new(1, -24, 0, 6)
	sparkle.BackgroundTransparency = 1
	sparkle.Text = "*"
	sparkle.TextColor3 = C.gold
	sparkle.TextSize = 24
	sparkle.Font = Enum.Font.GothamBold
	sparkle.Parent = popup

	-- Animate the sparkle rotation
	task.spawn(function()
		local angle = 0
		local startTime = tick()
		while popup.Parent and (tick() - startTime) < 4 do
			angle = angle + 4
			sparkle.Rotation = angle
			task.wait()
		end
	end)

	-- Slide in from right
	TweenService:Create(popup, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -290, 0.3, 0)
	}):Play()

	-- Auto dismiss after 4 seconds
	task.delay(4, function()
		if not popup.Parent then return end
		local slideOut = TweenService:Create(popup, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(1, 10, 0.3, 0)
		})
		slideOut:Play()
		slideOut.Completed:Wait()
		if popup.Parent then popup:Destroy() end
	end)

	-- If panel is open, refresh data
	if panelOpen then
		fetchData()
		refreshDisplay()
	end
end

------------------------------------------------------------------------
-- Listen for server events
------------------------------------------------------------------------

AchievementUnlockedRemote.OnClientEvent:Connect(function(data)
	-- Update local cache
	for _, info in ipairs(cachedData) do
		if info.id == data.id then
			info.unlocked = true
			info.title = data.title
			info.description = data.description
			break
		end
	end

	showUnlockPopup(data)
end)

AchievementProgressRemote.OnClientEvent:Connect(function(data)
	for _, info in ipairs(cachedData) do
		if info.id == data.id then
			info.progress = data.progress
			break
		end
	end

	-- Live update the bar if visible
	if panelOpen then
		local card = scrollFrame:FindFirstChild("Ach_" .. data.id)
		if card then
			local barBg = card:FindFirstChild("BarBg")
			local barFill = barBg and barBg:FindFirstChild("BarFill")
			if barFill then
				local pct = math.clamp(data.progress / data.target, 0, 1)
				TweenService:Create(barFill, TweenInfo.new(0.3), {
					Size = UDim2.new(pct, 0, 1, 0)
				}):Play()
			end
		end
	end
end)

------------------------------------------------------------------------
-- Init
------------------------------------------------------------------------

buildTabs()

task.spawn(function()
	task.wait(3)
	fetchData()
	if panelOpen then
		refreshDisplay()
	end
end)
