-- DailyQuestUI.client.lua (StarterPlayerScripts)
-- Displays daily quests, weekly challenge, and streak info for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetQuestsRemote = Remotes:WaitForChild("GetQuests")
local ClaimQuestRewardRemote = Remotes:WaitForChild("ClaimQuestReward")
local QuestProgressRemote = Remotes:WaitForChild("QuestProgress")
local QuestCompletedRemote = Remotes:WaitForChild("QuestCompleted")

-- Color palette (pastel cozy theme)
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	progressBg = Color3.fromRGB(230, 225, 215),
	progressFill = Color3.fromRGB(160, 210, 140),
	weeklyAccent = Color3.fromRGB(200, 170, 230),
	weeklyFill = Color3.fromRGB(180, 150, 210),
	streakGold = Color3.fromRGB(240, 200, 80),
	claimButton = Color3.fromRGB(140, 200, 120),
	claimButtonHover = Color3.fromRGB(120, 180, 100),
	completed = Color3.fromRGB(200, 230, 180),
}

-- Create the main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DailyQuestGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Toggle button (bottom left, mobile friendly)
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "QuestToggle"
toggleButton.Size = UDim2.new(0, 50, 0, 50)
toggleButton.Position = UDim2.new(0, 10, 1, -120)
toggleButton.AnchorPoint = Vector2.new(0, 1)
toggleButton.BackgroundColor3 = COLORS.accent
toggleButton.Text = "Q"
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.TextSize = 22
toggleButton.Font = Enum.Font.GothamBold
toggleButton.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 25)
toggleCorner.Parent = toggleButton

-- Main quest panel
local questPanel = Instance.new("Frame")
questPanel.Name = "QuestPanel"
questPanel.Size = UDim2.new(0, 320, 0, 450)
questPanel.Position = UDim2.new(0, 10, 1, -180)
questPanel.AnchorPoint = Vector2.new(0, 1)
questPanel.BackgroundColor3 = COLORS.background
questPanel.Visible = false
questPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = questPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 200, 190)
panelStroke.Thickness = 1
panelStroke.Parent = questPanel

-- Scrolling content frame
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "Content"
scrollFrame.Size = UDim2.new(1, -20, 1, -50)
scrollFrame.Position = UDim2.new(0, 10, 0, 45)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.ScrollBarImageColor3 = COLORS.textSecondary
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = questPanel

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 8)
contentLayout.Parent = scrollFrame

-- Panel title
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.new(1, 0, 0, 40)
titleLabel.Position = UDim2.new(0, 0, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Daily Quests"
titleLabel.TextColor3 = COLORS.textPrimary
titleLabel.TextSize = 20
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Parent = questPanel

-- Close button
local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -8, 0, 6)
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.BackgroundColor3 = Color3.fromRGB(225, 120, 120)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.TextSize = 14
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = questPanel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = closeButton

closeButton.MouseButton1Click:Connect(function()
	questPanel.Visible = false
end)

-- Helper: create a quest card
local function createQuestCard(questInfo, isWeekly, layoutOrder)
	local card = Instance.new("Frame")
	card.Name = "Quest_" .. questInfo.id
	card.Size = UDim2.new(1, 0, 0, 90)
	card.BackgroundColor3 = questInfo.completed and COLORS.completed or COLORS.panel
	card.LayoutOrder = layoutOrder

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local cardPadding = Instance.new("UIPadding")
	cardPadding.PaddingLeft = UDim.new(0, 10)
	cardPadding.PaddingRight = UDim.new(0, 10)
	cardPadding.PaddingTop = UDim.new(0, 8)
	cardPadding.PaddingBottom = UDim.new(0, 8)
	cardPadding.Parent = card

	-- Quest title
	local titleText = Instance.new("TextLabel")
	titleText.Name = "Title"
	titleText.Size = UDim2.new(1, -70, 0, 20)
	titleText.Position = UDim2.new(0, 0, 0, 0)
	titleText.BackgroundTransparency = 1
	titleText.Text = (isWeekly and "[Weekly] " or "") .. questInfo.title
	titleText.TextColor3 = isWeekly and COLORS.weeklyAccent or COLORS.textPrimary
	titleText.TextSize = 14
	titleText.Font = Enum.Font.GothamBold
	titleText.TextXAlignment = Enum.TextXAlignment.Left
	titleText.Parent = card

	-- Description
	local descText = Instance.new("TextLabel")
	descText.Name = "Description"
	descText.Size = UDim2.new(1, 0, 0, 16)
	descText.Position = UDim2.new(0, 0, 0, 22)
	descText.BackgroundTransparency = 1
	descText.Text = questInfo.description
	descText.TextColor3 = COLORS.textSecondary
	descText.TextSize = 12
	descText.Font = Enum.Font.Gotham
	descText.TextXAlignment = Enum.TextXAlignment.Left
	descText.Parent = card

	-- Progress bar background
	local progressBg = Instance.new("Frame")
	progressBg.Name = "ProgressBg"
	progressBg.Size = UDim2.new(1, -70, 0, 12)
	progressBg.Position = UDim2.new(0, 0, 0, 44)
	progressBg.BackgroundColor3 = COLORS.progressBg
	progressBg.Parent = card

	local progressBgCorner = Instance.new("UICorner")
	progressBgCorner.CornerRadius = UDim.new(0, 6)
	progressBgCorner.Parent = progressBg

	-- Progress bar fill
	local fillPercent = math.clamp(questInfo.progress / questInfo.targetCount, 0, 1)
	local progressFill = Instance.new("Frame")
	progressFill.Name = "ProgressFill"
	progressFill.Size = UDim2.new(fillPercent, 0, 1, 0)
	progressFill.BackgroundColor3 = isWeekly and COLORS.weeklyFill or COLORS.progressFill
	progressFill.Parent = progressBg

	local progressFillCorner = Instance.new("UICorner")
	progressFillCorner.CornerRadius = UDim.new(0, 6)
	progressFillCorner.Parent = progressFill

	-- Progress text
	local progressLabel = Instance.new("TextLabel")
	progressLabel.Name = "ProgressLabel"
	progressLabel.Size = UDim2.new(0, 60, 0, 12)
	progressLabel.Position = UDim2.new(1, -60, 0, 44)
	progressLabel.BackgroundTransparency = 1
	progressLabel.Text = questInfo.progress .. "/" .. questInfo.targetCount
	progressLabel.TextColor3 = COLORS.textSecondary
	progressLabel.TextSize = 11
	progressLabel.Font = Enum.Font.GothamBold
	progressLabel.TextXAlignment = Enum.TextXAlignment.Right
	progressLabel.Parent = card

	-- Reward text
	local rewardParts = {}
	if questInfo.reward.petals then
		table.insert(rewardParts, questInfo.reward.petals .. " Petals")
	end
	if questInfo.reward.dewdrops then
		table.insert(rewardParts, questInfo.reward.dewdrops .. " Dewdrops")
	end

	local rewardLabel = Instance.new("TextLabel")
	rewardLabel.Name = "Reward"
	rewardLabel.Size = UDim2.new(1, -70, 0, 14)
	rewardLabel.Position = UDim2.new(0, 0, 0, 62)
	rewardLabel.BackgroundTransparency = 1
	rewardLabel.Text = "Reward: " .. table.concat(rewardParts, ", ")
	rewardLabel.TextColor3 = COLORS.accentDark
	rewardLabel.TextSize = 11
	rewardLabel.Font = Enum.Font.Gotham
	rewardLabel.TextXAlignment = Enum.TextXAlignment.Left
	rewardLabel.Parent = card

	-- Claim button (visible only when completed and unclaimed)
	if questInfo.completed and not questInfo.claimed then
		local claimBtn = Instance.new("TextButton")
		claimBtn.Name = "ClaimBtn"
		claimBtn.Size = UDim2.new(0, 72, 0, 40)
		-- 72 wide now, so the left edge moves out to keep it inside the card
		claimBtn.Position = UDim2.new(1, -78, 0, 0)
		claimBtn.BackgroundColor3 = COLORS.claimButton
		claimBtn.Text = "Claim"
		claimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		claimBtn.TextSize = 12
		claimBtn.Font = Enum.Font.GothamBold
		claimBtn.Parent = card

		local claimCorner = Instance.new("UICorner")
		claimCorner.CornerRadius = UDim.new(0, 6)
		claimCorner.Parent = claimBtn

		claimBtn.MouseButton1Click:Connect(function()
			claimBtn.Active = false
			claimBtn.Text = "..."
			local result = ClaimQuestRewardRemote:InvokeServer(questInfo.id, isWeekly)
			if result and result.success then
				claimBtn.Text = "Done"
				claimBtn.BackgroundColor3 = COLORS.textSecondary
				card.BackgroundColor3 = COLORS.completed
			else
				claimBtn.Text = "Claim"
				claimBtn.Active = true
			end
		end)
	elseif questInfo.claimed then
		local doneLabel = Instance.new("TextLabel")
		doneLabel.Name = "DoneLabel"
		doneLabel.Size = UDim2.new(0, 72, 0, 40)
		doneLabel.Position = UDim2.new(1, -78, 0, 0)
		doneLabel.BackgroundTransparency = 1
		doneLabel.Text = "Done"
		doneLabel.TextColor3 = COLORS.accentDark
		doneLabel.TextSize = 12
		doneLabel.Font = Enum.Font.GothamBold
		doneLabel.Parent = card
	end

	return card
end

-- Helper: create streak display
local function createStreakCard(streakInfo, layoutOrder)
	local card = Instance.new("Frame")
	card.Name = "StreakCard"
	card.Size = UDim2.new(1, 0, 0, 50)
	card.BackgroundColor3 = COLORS.panel
	card.LayoutOrder = layoutOrder

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local streakLabel = Instance.new("TextLabel")
	streakLabel.Size = UDim2.new(1, -20, 0, 22)
	streakLabel.Position = UDim2.new(0, 10, 0, 6)
	streakLabel.BackgroundTransparency = 1
	streakLabel.Text = "Streak: " .. streakInfo.count .. " days"
	streakLabel.TextColor3 = COLORS.streakGold
	streakLabel.TextSize = 16
	streakLabel.Font = Enum.Font.GothamBold
	streakLabel.TextXAlignment = Enum.TextXAlignment.Left
	streakLabel.Parent = card

	if streakInfo.nextMilestone then
		local milestoneLabel = Instance.new("TextLabel")
		milestoneLabel.Size = UDim2.new(1, -20, 0, 16)
		milestoneLabel.Position = UDim2.new(0, 10, 0, 28)
		milestoneLabel.BackgroundTransparency = 1
		milestoneLabel.Text = "Next: " .. streakInfo.nextMilestone.title .. " (" .. streakInfo.nextMilestone.remaining .. " days away)"
		milestoneLabel.TextColor3 = COLORS.textSecondary
		milestoneLabel.TextSize = 11
		milestoneLabel.Font = Enum.Font.Gotham
		milestoneLabel.TextXAlignment = Enum.TextXAlignment.Left
		milestoneLabel.Parent = card
	end

	return card
end

-- Populate the quest panel
local function refreshQuestDisplay()
	-- Clear existing cards
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local questData = GetQuestsRemote:InvokeServer()
	if not questData then
		return
	end

	local order = 0

	-- Streak card
	if questData.streak then
		local streakCard = createStreakCard(questData.streak, order)
		streakCard.Parent = scrollFrame
		order = order + 1
	end

	-- Section header: Daily
	local dailyHeader = Instance.new("TextLabel")
	dailyHeader.Name = "DailyHeader"
	dailyHeader.Size = UDim2.new(1, 0, 0, 24)
	dailyHeader.BackgroundTransparency = 1
	dailyHeader.Text = "Today's Quests"
	dailyHeader.TextColor3 = COLORS.textPrimary
	dailyHeader.TextSize = 14
	dailyHeader.Font = Enum.Font.GothamBold
	dailyHeader.TextXAlignment = Enum.TextXAlignment.Left
	dailyHeader.LayoutOrder = order
	dailyHeader.Parent = scrollFrame
	order = order + 1

	-- Daily quest cards
	if questData.daily and questData.daily.quests then
		for _, quest in ipairs(questData.daily.quests) do
			local card = createQuestCard(quest, false, order)
			card.Parent = scrollFrame
			order = order + 1
		end
	end

	-- Weekly challenge
	if questData.weekly then
		local weeklyHeader = Instance.new("TextLabel")
		weeklyHeader.Name = "WeeklyHeader"
		weeklyHeader.Size = UDim2.new(1, 0, 0, 24)
		weeklyHeader.BackgroundTransparency = 1
		weeklyHeader.Text = "Weekly Challenge"
		weeklyHeader.TextColor3 = COLORS.weeklyAccent
		weeklyHeader.TextSize = 14
		weeklyHeader.Font = Enum.Font.GothamBold
		weeklyHeader.TextXAlignment = Enum.TextXAlignment.Left
		weeklyHeader.LayoutOrder = order
		weeklyHeader.Parent = scrollFrame
		order = order + 1

		local weeklyCard = createQuestCard(questData.weekly, true, order)
		weeklyCard.Parent = scrollFrame
	end
end

-- Toggle panel visibility
local panelOpen = false
-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Quests = function()
	dockEvent:Fire()
end
toggleButton.Visible = false
dockEvent.Event:Connect(function()
	panelOpen = not questPanel.Visible
	questPanel.Visible = panelOpen
	if panelOpen then
		refreshQuestDisplay()
		local tutorialRemote = Remotes:FindFirstChild("TutorialAction")
		if tutorialRemote then
			tutorialRemote:FireServer("opened_daily_quests")
		end
	end
end)

-- Listen for progress updates to refresh UI
QuestProgressRemote.OnClientEvent:Connect(function(data)
	if data.refreshed then
		if panelOpen then
			refreshQuestDisplay()
		end
		return
	end

	-- Update specific quest progress bar if panel is open
	if panelOpen then
		local cardName = "Quest_" .. (data.questId or "")
		local card = scrollFrame:FindFirstChild(cardName)
		if card then
			local progressBg = card:FindFirstChild("ProgressBg")
			local progressFill = progressBg and progressBg:FindFirstChild("ProgressFill")
			local progressLabel = card:FindFirstChild("ProgressLabel")
			if progressFill and progressLabel then
				local fillPercent = math.clamp(data.progress / data.targetCount, 0, 1)
				TweenService:Create(progressFill, TweenInfo.new(0.3), {
					Size = UDim2.new(fillPercent, 0, 1, 0)
				}):Play()
				progressLabel.Text = data.progress .. "/" .. data.targetCount
			end
		end
	end

	-- Show notification badge on toggle button if panel is closed
	if not panelOpen then
		toggleButton.Text = "Q!"
	end
end)

-- Quest completion notification popup
QuestCompletedRemote.OnClientEvent:Connect(function(data)
	-- Simple slide-in notification at top of screen
	local notification = Instance.new("Frame")
	notification.Size = UDim2.new(0, 280, 0, 50)
	notification.Position = UDim2.new(0.5, 0, 0, -60)
	notification.AnchorPoint = Vector2.new(0.5, 0)
	notification.BackgroundColor3 = data.isWeekly and COLORS.weeklyAccent or COLORS.accent
	notification.Parent = screenGui

	local notifCorner = Instance.new("UICorner")
	notifCorner.CornerRadius = UDim.new(0, 10)
	notifCorner.Parent = notification

	local notifText = Instance.new("TextLabel")
	notifText.Size = UDim2.new(1, -20, 1, 0)
	notifText.Position = UDim2.new(0, 10, 0, 0)
	notifText.BackgroundTransparency = 1
	notifText.Text = "Quest Complete: " .. (data.title or "")
	notifText.TextColor3 = Color3.fromRGB(255, 255, 255)
	notifText.TextSize = 14
	notifText.Font = Enum.Font.GothamBold
	notifText.Parent = notification

	-- Slide in
	TweenService:Create(notification, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0, 10)
	}):Play()

	-- Auto dismiss after 3 seconds
	task.delay(3, function()
		TweenService:Create(notification, TweenInfo.new(0.3), {
			Position = UDim2.new(0.5, 0, 0, -60)
		}):Play()
		task.wait(0.4)
		notification:Destroy()
	end)

	-- Refresh panel if open
	if panelOpen then
		refreshQuestDisplay()
	end
end)

-- Initial load
task.spawn(function()
	task.wait(3)
	refreshQuestDisplay()
end)
