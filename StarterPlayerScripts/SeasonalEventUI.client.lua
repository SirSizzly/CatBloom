-- SeasonalEventUI.client.lua (StarterPlayerScripts)
-- Seasonal event interface for CatBloom
-- Event banner, exclusive shop, event quests, gallery highlights

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local EventSyncRemote = Remotes:WaitForChild("EventSync")
local GetEventInfoRemote = Remotes:WaitForChild("GetEventInfo")
local GetEventQuestsRemote = Remotes:WaitForChild("GetEventQuests")
local ClaimEventQuestRewardRemote = Remotes:WaitForChild("ClaimEventQuestReward")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	progressBg = Color3.fromRGB(230, 225, 215),
	claimButton = Color3.fromRGB(140, 200, 120),
	completed = Color3.fromRGB(200, 230, 180),
	limitedBadge = Color3.fromRGB(255, 100, 100),
}

-- Season-specific accent colors
local SEASON_COLORS = {
	Spring = { accent = Color3.fromRGB(255, 183, 197), dark = Color3.fromRGB(220, 140, 160) },
	Summer = { accent = Color3.fromRGB(255, 220, 100), dark = Color3.fromRGB(220, 180, 60) },
	Autumn = { accent = Color3.fromRGB(210, 140, 60), dark = Color3.fromRGB(170, 100, 30) },
	Winter = { accent = Color3.fromRGB(180, 210, 240), dark = Color3.fromRGB(130, 170, 210) },
}

-- State
local eventActive = false
local eventInfo = nil
local seasonColors = SEASON_COLORS.Spring

------------------------------------------------------------
-- ScreenGui
------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SeasonalEventGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

------------------------------------------------------------
-- Event Banner (top of screen, always visible during event)
------------------------------------------------------------

local banner = Instance.new("Frame")
banner.Name = "EventBanner"
banner.Size = UDim2.new(0, 280, 0, 36)
banner.Position = UDim2.new(0.5, 0, 0, -40) -- Hidden above screen
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.BackgroundColor3 = Color3.fromRGB(255, 183, 197) -- Updated per season
banner.Visible = false
banner.Parent = screenGui

local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 10)
bannerCorner.Parent = banner

local bannerStroke = Instance.new("UIStroke")
bannerStroke.Color = Color3.fromRGB(255, 255, 255)
bannerStroke.Thickness = 2
bannerStroke.Transparency = 0.5
bannerStroke.Parent = banner

local bannerText = Instance.new("TextLabel")
bannerText.Name = "EventName"
bannerText.Size = UDim2.new(1, -80, 1, 0)
bannerText.Position = UDim2.new(0, 10, 0, 0)
bannerText.BackgroundTransparency = 1
bannerText.Text = "Event Name"
bannerText.TextColor3 = Color3.fromRGB(255, 255, 255)
bannerText.TextSize = 14
bannerText.Font = Enum.Font.GothamBold
bannerText.TextXAlignment = Enum.TextXAlignment.Left
bannerText.Parent = banner

local bannerCountdown = Instance.new("TextLabel")
bannerCountdown.Name = "Countdown"
bannerCountdown.Size = UDim2.new(0, 70, 1, 0)
bannerCountdown.Position = UDim2.new(1, -75, 0, 0)
bannerCountdown.BackgroundTransparency = 1
bannerCountdown.Text = "5d left"
bannerCountdown.TextColor3 = Color3.fromRGB(255, 255, 255)
bannerCountdown.TextSize = 12
bannerCountdown.Font = Enum.Font.Gotham
bannerCountdown.TextXAlignment = Enum.TextXAlignment.Right
bannerCountdown.Parent = banner

-- Tap banner to open event panel
local bannerBtn = Instance.new("TextButton")
bannerBtn.Size = UDim2.new(1, 0, 1, 0)
bannerBtn.BackgroundTransparency = 1
bannerBtn.Text = ""
bannerBtn.Parent = banner

------------------------------------------------------------
-- Event Quest Panel
------------------------------------------------------------

local eventPanel = Instance.new("Frame")
eventPanel.Name = "EventPanel"
eventPanel.Size = UDim2.new(0, 600, 0, 320)
eventPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
eventPanel.AnchorPoint = Vector2.new(0.5, 0.5)
eventPanel.BackgroundColor3 = COLORS.background
eventPanel.Visible = false
eventPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = eventPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 200, 190)
panelStroke.Thickness = 1
panelStroke.Parent = eventPanel

-- Panel title bar
local panelTitle = Instance.new("Frame")
panelTitle.Size = UDim2.new(1, 0, 0, 44)
panelTitle.BackgroundColor3 = Color3.fromRGB(255, 183, 197) -- Updated per season
panelTitle.Parent = eventPanel

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = panelTitle

local titleFill = Instance.new("Frame")
titleFill.Size = UDim2.new(1, 0, 0, 12)
titleFill.Position = UDim2.new(0, 0, 1, -12)
titleFill.BackgroundColor3 = Color3.fromRGB(255, 183, 197) -- Updated
titleFill.BorderSizePixel = 0
titleFill.Parent = panelTitle

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -50, 1, 0)
titleLabel.Position = UDim2.new(0, 15, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Seasonal Event"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 16
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = panelTitle

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 36, 0, 36)
closeBtn.Position = UDim2.new(1, -40, 0, 4)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = panelTitle

closeBtn.MouseButton1Click:Connect(function()
	eventPanel.Visible = false
end)

-- Bonuses display
local bonusFrame = Instance.new("Frame")
bonusFrame.Name = "Bonuses"
bonusFrame.Size = UDim2.new(1, -20, 0, 30)
bonusFrame.Position = UDim2.new(0, 10, 0, 50)
bonusFrame.BackgroundColor3 = COLORS.panel
bonusFrame.Parent = eventPanel

local bonusCorner = Instance.new("UICorner")
bonusCorner.CornerRadius = UDim.new(0, 6)
bonusCorner.Parent = bonusFrame

local bonusLabel = Instance.new("TextLabel")
bonusLabel.Name = "BonusText"
bonusLabel.Size = UDim2.new(1, -10, 1, 0)
bonusLabel.Position = UDim2.new(0, 5, 0, 0)
bonusLabel.BackgroundTransparency = 1
bonusLabel.Text = "Active Bonuses: ..."
bonusLabel.TextColor3 = COLORS.textPrimary
bonusLabel.TextSize = 11
bonusLabel.Font = Enum.Font.Gotham
bonusLabel.TextXAlignment = Enum.TextXAlignment.Left
bonusLabel.Parent = bonusFrame

-- Quest scroll area
local questScroll = Instance.new("ScrollingFrame")
questScroll.Name = "QuestScroll"
questScroll.Size = UDim2.new(1, -20, 1, -100)
questScroll.Position = UDim2.new(0, 10, 0, 88)
questScroll.BackgroundTransparency = 1
questScroll.ScrollBarThickness = 4
questScroll.ScrollBarImageColor3 = COLORS.textSecondary
questScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
questScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
questScroll.Parent = eventPanel

local questLayout = Instance.new("UIGridLayout")
questLayout.CellSize = UDim2.new(0, 286, 0, 85)
questLayout.CellPadding = UDim2.new(0, 8, 0, 6)
questLayout.SortOrder = Enum.SortOrder.LayoutOrder
questLayout.Padding = UDim.new(0, 8)
questLayout.Parent = questScroll

------------------------------------------------------------
-- Quest card creation
------------------------------------------------------------

local function createEventQuestCard(quest, order)
	local card = Instance.new("Frame")
	card.Name = "EventQuest_" .. quest.id
	card.Size = UDim2.new(1, 0, 0, 85)
	card.BackgroundColor3 = quest.completed and COLORS.completed or COLORS.panel
	card.LayoutOrder = order
	card.Parent = questScroll

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 8)
	padding.Parent = card

	-- Limited badge
	local limitedBadge = Instance.new("Frame")
	limitedBadge.Size = UDim2.new(0, 55, 0, 16)
	limitedBadge.Position = UDim2.new(1, -55, 0, 0)
	limitedBadge.BackgroundColor3 = COLORS.limitedBadge
	limitedBadge.Parent = card

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 4)
	badgeCorner.Parent = limitedBadge

	local badgeText = Instance.new("TextLabel")
	badgeText.Size = UDim2.new(1, 0, 1, 0)
	badgeText.BackgroundTransparency = 1
	badgeText.Text = "Limited!"
	badgeText.TextColor3 = Color3.fromRGB(255, 255, 255)
	badgeText.TextSize = 9
	badgeText.Font = Enum.Font.GothamBold
	badgeText.Parent = limitedBadge

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -65, 0, 18)
	title.BackgroundTransparency = 1
	title.Text = quest.title
	title.TextColor3 = seasonColors.dark
	title.TextSize = 13
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = card

	-- Description
	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, 0, 0, 14)
	desc.Position = UDim2.new(0, 0, 0, 20)
	desc.BackgroundTransparency = 1
	desc.Text = quest.description
	desc.TextColor3 = COLORS.textSecondary
	desc.TextSize = 11
	desc.Font = Enum.Font.Gotham
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.Parent = card

	-- Progress bar
	local progressBg = Instance.new("Frame")
	progressBg.Size = UDim2.new(1, -65, 0, 10)
	progressBg.Position = UDim2.new(0, 0, 0, 40)
	progressBg.BackgroundColor3 = COLORS.progressBg
	progressBg.Parent = card

	local progCorner = Instance.new("UICorner")
	progCorner.CornerRadius = UDim.new(0, 5)
	progCorner.Parent = progressBg

	local fillPct = math.clamp(quest.progress / quest.targetCount, 0, 1)
	local progressFill = Instance.new("Frame")
	progressFill.Name = "Fill"
	progressFill.Size = UDim2.new(fillPct, 0, 1, 0)
	progressFill.BackgroundColor3 = seasonColors.accent
	progressFill.Parent = progressBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 5)
	fillCorner.Parent = progressFill

	-- Progress text
	local progText = Instance.new("TextLabel")
	progText.Size = UDim2.new(0, 55, 0, 10)
	progText.Position = UDim2.new(1, -55, 0, 40)
	progText.BackgroundTransparency = 1
	progText.Text = quest.progress .. "/" .. quest.targetCount
	progText.TextColor3 = COLORS.textSecondary
	progText.TextSize = 10
	progText.Font = Enum.Font.GothamBold
	progText.TextXAlignment = Enum.TextXAlignment.Right
	progText.Parent = card

	-- Reward text
	local rewardParts = {}
	if quest.reward and quest.reward.petals then
		table.insert(rewardParts, quest.reward.petals .. " Petals")
	end
	if quest.reward and quest.reward.dewdrops then
		table.insert(rewardParts, quest.reward.dewdrops .. " Dewdrops")
	end
	if quest.reward and quest.reward.cosmetic then
		table.insert(rewardParts, "Cosmetic: " .. quest.reward.cosmetic)
	end

	local rewardLabel = Instance.new("TextLabel")
	rewardLabel.Size = UDim2.new(1, -65, 0, 12)
	rewardLabel.Position = UDim2.new(0, 0, 0, 56)
	rewardLabel.BackgroundTransparency = 1
	rewardLabel.Text = "Reward: " .. table.concat(rewardParts, ", ")
	rewardLabel.TextColor3 = seasonColors.dark
	rewardLabel.TextSize = 10
	rewardLabel.Font = Enum.Font.Gotham
	rewardLabel.TextXAlignment = Enum.TextXAlignment.Left
	rewardLabel.Parent = card

	-- Claim button
	if quest.completed and not quest.claimed then
		local claimBtn = Instance.new("TextButton")
		claimBtn.Size = UDim2.new(0, 55, 0, 24)
		claimBtn.Position = UDim2.new(1, -55, 0, 54)
		claimBtn.BackgroundColor3 = COLORS.claimButton
		claimBtn.Text = "Claim"
		claimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		claimBtn.TextSize = 11
		claimBtn.Font = Enum.Font.GothamBold
		claimBtn.Parent = card

		local claimCorner = Instance.new("UICorner")
		claimCorner.CornerRadius = UDim.new(0, 6)
		claimCorner.Parent = claimBtn

		claimBtn.MouseButton1Click:Connect(function()
			claimBtn.Active = false
			claimBtn.Text = "..."
			local result = ClaimEventQuestRewardRemote:InvokeServer(quest.id)
			if result and result.success then
				claimBtn.Text = "Done"
				claimBtn.BackgroundColor3 = COLORS.textSecondary
				card.BackgroundColor3 = COLORS.completed
			else
				claimBtn.Text = "Claim"
				claimBtn.Active = true
			end
		end)
	elseif quest.claimed then
		local doneLabel = Instance.new("TextLabel")
		doneLabel.Size = UDim2.new(0, 55, 0, 24)
		doneLabel.Position = UDim2.new(1, -55, 0, 54)
		doneLabel.BackgroundTransparency = 1
		doneLabel.Text = "Done"
		doneLabel.TextColor3 = seasonColors.dark
		doneLabel.TextSize = 11
		doneLabel.Font = Enum.Font.GothamBold
		doneLabel.Parent = card
	end

	return card
end

------------------------------------------------------------
-- Refresh event quest panel
------------------------------------------------------------

local function refreshEventQuests()
	for _, child in ipairs(questScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local questData = GetEventQuestsRemote:InvokeServer()
	if not questData or not questData.active then
		return
	end

	for i, quest in ipairs(questData.quests) do
		createEventQuestCard(quest, i)
	end
end

------------------------------------------------------------
-- Show/hide banner
------------------------------------------------------------

local function showBanner(eventName, daysRemaining, theme)
	seasonColors = SEASON_COLORS[theme] or SEASON_COLORS.Spring

	banner.BackgroundColor3 = seasonColors.accent
	bannerText.Text = eventName
	bannerCountdown.Text = daysRemaining .. "d left"
	banner.Visible = true

	-- Slide in from top
	TweenService:Create(banner, TweenInfo.new(0.5, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0, 8),
	}):Play()

	-- Update panel colors too
	panelTitle.BackgroundColor3 = seasonColors.accent
	titleFill.BackgroundColor3 = seasonColors.accent

	-- Update bonus text
	if eventInfo and eventInfo.bonuses then
		local bonusParts = {}
		if eventInfo.bonuses.growthSpeed and eventInfo.bonuses.growthSpeed > 1 then
			table.insert(bonusParts, "+" .. math.floor((eventInfo.bonuses.growthSpeed - 1) * 100) .. "% Growth")
		end
		if eventInfo.bonuses.luck and eventInfo.bonuses.luck > 1 then
			table.insert(bonusParts, "+" .. math.floor((eventInfo.bonuses.luck - 1) * 100) .. "% Luck")
		end
		if eventInfo.bonuses.sellPrice and eventInfo.bonuses.sellPrice > 1 then
			table.insert(bonusParts, "+" .. math.floor((eventInfo.bonuses.sellPrice - 1) * 100) .. "% Sell Price")
		end
		bonusLabel.Text = "Active Bonuses: " .. table.concat(bonusParts, ", ")
	end
end

local function hideBanner()
	TweenService:Create(banner, TweenInfo.new(0.3), {
		Position = UDim2.new(0.5, 0, 0, -40),
	}):Play()
	task.wait(0.3)
	banner.Visible = false
	eventPanel.Visible = false
end

------------------------------------------------------------
-- Event started popup
------------------------------------------------------------

local function showEventStartedPopup(eventName, theme)
	local colors = SEASON_COLORS[theme] or SEASON_COLORS.Spring

	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0, 300, 0, 160)
	popup.Position = UDim2.new(0.5, 0, 0.5, 0)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundColor3 = COLORS.background
	popup.Parent = screenGui

	local popCorner = Instance.new("UICorner")
	popCorner.CornerRadius = UDim.new(0, 12)
	popCorner.Parent = popup

	local popStroke = Instance.new("UIStroke")
	popStroke.Color = colors.accent
	popStroke.Thickness = 3
	popStroke.Parent = popup

	-- Title
	local popTitle = Instance.new("TextLabel")
	popTitle.Size = UDim2.new(1, 0, 0, 36)
	popTitle.Position = UDim2.new(0, 0, 0, 10)
	popTitle.BackgroundTransparency = 1
	popTitle.Text = eventName
	popTitle.TextColor3 = colors.dark
	popTitle.TextSize = 20
	popTitle.Font = Enum.Font.GothamBold
	popTitle.Parent = popup

	local popSubtitle = Instance.new("TextLabel")
	popSubtitle.Size = UDim2.new(1, -20, 0, 20)
	popSubtitle.Position = UDim2.new(0, 10, 0, 46)
	popSubtitle.BackgroundTransparency = 1
	popSubtitle.Text = "has begun!"
	popSubtitle.TextColor3 = COLORS.textPrimary
	popSubtitle.TextSize = 14
	popSubtitle.Font = Enum.Font.Gotham
	popSubtitle.Parent = popup

	local popDesc = Instance.new("TextLabel")
	popDesc.Size = UDim2.new(1, -20, 0, 40)
	popDesc.Position = UDim2.new(0, 10, 0, 70)
	popDesc.BackgroundTransparency = 1
	popDesc.Text = "Exclusive items and quests are now available. Check the event banner at the top of your screen!"
	popDesc.TextColor3 = COLORS.textSecondary
	popDesc.TextSize = 11
	popDesc.Font = Enum.Font.Gotham
	popDesc.TextWrapped = true
	popDesc.Parent = popup

	-- Dismiss button
	local dismissBtn = Instance.new("TextButton")
	dismissBtn.Size = UDim2.new(0, 100, 0, 32)
	dismissBtn.Position = UDim2.new(0.5, 0, 1, -42)
	dismissBtn.AnchorPoint = Vector2.new(0.5, 0)
	dismissBtn.BackgroundColor3 = colors.accent
	dismissBtn.Text = "Let's go!"
	dismissBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	dismissBtn.TextSize = 13
	dismissBtn.Font = Enum.Font.GothamBold
	dismissBtn.Parent = popup

	local dismissCorner = Instance.new("UICorner")
	dismissCorner.CornerRadius = UDim.new(0, 8)
	dismissCorner.Parent = dismissBtn

	-- Scale in animation
	popup.Size = UDim2.new(0, 0, 0, 0)
	TweenService:Create(popup, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		Size = UDim2.new(0, 300, 0, 160),
	}):Play()

	dismissBtn.MouseButton1Click:Connect(function()
		TweenService:Create(popup, TweenInfo.new(0.2), {
			Size = UDim2.new(0, 0, 0, 0),
		}):Play()
		task.wait(0.2)
		popup:Destroy()
	end)

	-- Auto dismiss after 10 seconds
	task.delay(10, function()
		if popup and popup.Parent then
			TweenService:Create(popup, TweenInfo.new(0.2), {
				Size = UDim2.new(0, 0, 0, 0),
			}):Play()
			task.wait(0.2)
			if popup and popup.Parent then
				popup:Destroy()
			end
		end
	end)
end

------------------------------------------------------------
-- Toggle panel via banner tap
------------------------------------------------------------

bannerBtn.MouseButton1Click:Connect(function()
	eventPanel.Visible = not eventPanel.Visible
	if eventPanel.Visible then
		refreshEventQuests()
	end
end)

------------------------------------------------------------
-- Server event sync
------------------------------------------------------------

EventSyncRemote.OnClientEvent:Connect(function(data)
	if data.type == "eventStarted" then
		eventActive = true
		eventInfo = data
		seasonColors = SEASON_COLORS[data.theme] or SEASON_COLORS.Spring
		showBanner(data.eventName, data.daysRemaining, data.theme)
		showEventStartedPopup(data.eventName, data.theme)

	elseif data.type == "eventActive" then
		eventActive = true
		eventInfo = data
		seasonColors = SEASON_COLORS[data.theme] or SEASON_COLORS.Spring
		showBanner(data.eventName, data.daysRemaining, data.theme)

	elseif data.type == "eventEnded" then
		eventActive = false
		eventInfo = nil
		hideBanner()

	elseif data.type == "questProgress" then
		-- Update quest card in panel if open
		if eventPanel.Visible then
			local card = questScroll:FindFirstChild("EventQuest_" .. (data.questId or ""))
			if card then
				local progressBg = card:FindFirstChild("ProgressBg") or card:FindFirstChildWhichIsA("Frame", true)
				-- Find the fill bar
				for _, child in ipairs(card:GetDescendants()) do
					if child.Name == "Fill" and child:IsA("Frame") then
						local fillPct = math.clamp(data.progress / data.targetCount, 0, 1)
						TweenService:Create(child, TweenInfo.new(0.3), {
							Size = UDim2.new(fillPct, 0, 1, 0)
						}):Play()
					end
				end
			end
		end
	end
end)

------------------------------------------------------------
-- Initial load
------------------------------------------------------------

task.spawn(function()
	task.wait(4)
	local info = GetEventInfoRemote:InvokeServer()
	if info and info.active then
		eventActive = true
		eventInfo = info
		seasonColors = SEASON_COLORS[info.theme] or SEASON_COLORS.Spring
		showBanner(info.name, info.daysRemaining, info.theme)
	end
end)

-- Public API for other scripts
_G.OpenEventPanel = function()
	if eventActive then
		eventPanel.Visible = true
		refreshEventQuests()
	end
end

_G.IsEventUIActive = function()
	return eventActive
end
