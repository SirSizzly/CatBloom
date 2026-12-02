-- MuseumUI.client.lua (StarterPlayerScripts)
-- Museum interface with wing navigation, donation flow, and visitor mode for Wildbloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local DonateItemRemote = Remotes:WaitForChild("DonateToMuseum")
local GetMuseumStateRemote = Remotes:WaitForChild("GetMuseumState")
local MuseumUpdateRemote = Remotes:WaitForChild("MuseumUpdated")
local GetPlayerDataRemote = Remotes:WaitForChild("GetPlayerData")

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- Museum ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MuseumGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = false
screenGui.Parent = playerGui

-- State
local isVisitorMode = false
local visitingPlayerName = ""
local currentWing = "BotanicalHall"
local museumData = nil

-- Main panel
local mainPanel = Instance.new("Frame")
mainPanel.Name = "MuseumPanel"
mainPanel.Size = UDim2.new(1, -16, 1, -120)
mainPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
mainPanel.AnchorPoint = Vector2.new(0.5, 0.5)
mainPanel.BackgroundColor3 = COLORS.background
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = mainPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 200, 190)
panelStroke.Thickness = 1.5
panelStroke.Parent = mainPanel

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 44)
titleBar.BackgroundColor3 = COLORS.accent
titleBar.Parent = mainPanel

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleBar

-- Square off bottom corners of title bar
local titleFix = Instance.new("Frame")
titleFix.Size = UDim2.new(1, 0, 0, 12)
titleFix.Position = UDim2.new(0, 0, 1, -12)
titleFix.BackgroundColor3 = COLORS.accent
titleFix.BorderSizePixel = 0
titleFix.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.new(1, -90, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "My Museum"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 18
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Close / Leave button
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(0, 70, 0, 30)
closeBtn.Position = UDim2.new(1, -78, 0.5, 0)
closeBtn.AnchorPoint = Vector2.new(0, 0.5)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.BackgroundTransparency = 0.2
closeBtn.Text = "Close"
closeBtn.TextColor3 = COLORS.accentDark
closeBtn.TextSize = 12
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

local closeBtnCorner = Instance.new("UICorner")
closeBtnCorner.CornerRadius = UDim.new(0, 8)
closeBtnCorner.Parent = closeBtn

-- Overall completion display
local completionBar = Instance.new("Frame")
completionBar.Name = "CompletionBar"
completionBar.Size = UDim2.new(1, -24, 0, 20)
completionBar.Position = UDim2.new(0, 12, 0, 50)
completionBar.BackgroundColor3 = COLORS.progressBg
completionBar.Parent = mainPanel

local compBarCorner = Instance.new("UICorner")
compBarCorner.CornerRadius = UDim.new(0, 10)
compBarCorner.Parent = completionBar

local completionFill = Instance.new("Frame")
completionFill.Name = "Fill"
completionFill.Size = UDim2.new(0, 0, 1, 0)
completionFill.BackgroundColor3 = COLORS.streakGold
completionFill.Parent = completionBar

local compFillCorner = Instance.new("UICorner")
compFillCorner.CornerRadius = UDim.new(0, 10)
compFillCorner.Parent = completionFill

local completionText = Instance.new("TextLabel")
completionText.Name = "Text"
completionText.Size = UDim2.new(1, 0, 1, 0)
completionText.BackgroundTransparency = 1
completionText.Text = "Museum: 0% Complete"
completionText.TextColor3 = COLORS.textPrimary
completionText.TextSize = 10
completionText.Font = Enum.Font.GothamBold
completionText.ZIndex = 2
completionText.Parent = completionBar

-- Wing tab bar
local wingBar = Instance.new("Frame")
wingBar.Name = "WingBar"
wingBar.Size = UDim2.new(1, -24, 0, 36)
wingBar.Position = UDim2.new(0, 12, 0, 76)
wingBar.BackgroundTransparency = 1
wingBar.Parent = mainPanel

local wingLayout = Instance.new("UIListLayout")
wingLayout.FillDirection = Enum.FillDirection.Horizontal
wingLayout.Padding = UDim.new(0, 4)
wingLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
wingLayout.Parent = wingBar

local wings = {
	{ id = "BotanicalHall", name = "Botanical", color = COLORS.accent },
	{ id = "CatLounge", name = "Cat Lounge", color = Color3.fromRGB(240, 180, 140) },
	{ id = "ButterflyConservatory", name = "Butterfly", color = Color3.fromRGB(180, 170, 230) },
	{ id = "SeasonalGallery", name = "Seasonal", color = COLORS.streakGold },
}

for _, wing in ipairs(wings) do
	local wingTab = Instance.new("TextButton")
	wingTab.Name = wing.id
	wingTab.Size = UDim2.new(0, 80, 0, 32)
	wingTab.BackgroundColor3 = wing.id == currentWing and wing.color or COLORS.panel
	wingTab.Text = wing.name
	wingTab.TextColor3 = wing.id == currentWing and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
	wingTab.TextSize = 10
	wingTab.Font = Enum.Font.GothamBold
	wingTab.TextWrapped = true
	wingTab.Parent = wingBar

	local wCorner = Instance.new("UICorner")
	wCorner.CornerRadius = UDim.new(0, 8)
	wCorner.Parent = wingTab
end

-- Wing content area (display slots)
local wingContent = Instance.new("ScrollingFrame")
wingContent.Name = "WingContent"
wingContent.Size = UDim2.new(1, -24, 1, -130)
wingContent.Position = UDim2.new(0, 12, 0, 118)
wingContent.BackgroundTransparency = 1
wingContent.ScrollBarThickness = 3
wingContent.CanvasSize = UDim2.new(0, 0, 0, 0)
wingContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
wingContent.Parent = mainPanel

local slotGrid = Instance.new("UIGridLayout")
slotGrid.CellSize = UDim2.new(0, 80, 0, 100)
slotGrid.CellPadding = UDim2.new(0, 8, 0, 8)
slotGrid.SortOrder = Enum.SortOrder.LayoutOrder
slotGrid.Parent = wingContent

-- Curator dialogue overlay
local curatorOverlay = Instance.new("Frame")
curatorOverlay.Name = "CuratorOverlay"
curatorOverlay.Size = UDim2.new(1, -24, 0, 70)
curatorOverlay.Position = UDim2.new(0, 12, 1, -82)
curatorOverlay.BackgroundColor3 = COLORS.panel
curatorOverlay.Visible = false
curatorOverlay.ZIndex = 20
curatorOverlay.Parent = mainPanel

local curatorCorner = Instance.new("UICorner")
curatorCorner.CornerRadius = UDim.new(0, 10)
curatorCorner.Parent = curatorOverlay

local curatorStroke = Instance.new("UIStroke")
curatorStroke.Color = COLORS.accent
curatorStroke.Thickness = 2
curatorStroke.Parent = curatorOverlay

-- Curator portrait placeholder
local curatorPortrait = Instance.new("Frame")
curatorPortrait.Name = "Portrait"
curatorPortrait.Size = UDim2.new(0, 50, 0, 50)
curatorPortrait.Position = UDim2.new(0, 10, 0.5, 0)
curatorPortrait.AnchorPoint = Vector2.new(0, 0.5)
curatorPortrait.BackgroundColor3 = COLORS.accent
curatorPortrait.ZIndex = 21
curatorPortrait.Parent = curatorOverlay

local portraitCorner = Instance.new("UICorner")
portraitCorner.CornerRadius = UDim.new(0, 25)
portraitCorner.Parent = curatorPortrait

local portraitLabel = Instance.new("TextLabel")
portraitLabel.Size = UDim2.new(1, 0, 1, 0)
portraitLabel.BackgroundTransparency = 1
portraitLabel.Text = "C"
portraitLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
portraitLabel.TextSize = 22
portraitLabel.Font = Enum.Font.GothamBold
portraitLabel.ZIndex = 22
portraitLabel.Parent = curatorPortrait

local curatorText = Instance.new("TextLabel")
curatorText.Name = "Dialogue"
curatorText.Size = UDim2.new(1, -76, 1, -10)
curatorText.Position = UDim2.new(0, 68, 0, 5)
curatorText.BackgroundTransparency = 1
curatorText.Text = ""
curatorText.TextColor3 = COLORS.textPrimary
curatorText.TextSize = 12
curatorText.Font = Enum.Font.Gotham
curatorText.TextWrapped = true
curatorText.TextXAlignment = Enum.TextXAlignment.Left
curatorText.ZIndex = 21
curatorText.Parent = curatorOverlay

-- Donation confirmation dialog
local donateDialog = Instance.new("Frame")
donateDialog.Name = "DonateDialog"
donateDialog.Size = UDim2.new(0, 280, 0, 160)
donateDialog.Position = UDim2.new(0.5, 0, 0.5, 0)
donateDialog.AnchorPoint = Vector2.new(0.5, 0.5)
donateDialog.BackgroundColor3 = COLORS.panel
donateDialog.Visible = false
donateDialog.ZIndex = 30
donateDialog.Parent = mainPanel

local dialogCorner = Instance.new("UICorner")
dialogCorner.CornerRadius = UDim.new(0, 12)
dialogCorner.Parent = donateDialog

local dialogStroke = Instance.new("UIStroke")
dialogStroke.Color = COLORS.accentDark
dialogStroke.Thickness = 2
dialogStroke.Parent = donateDialog

local dialogTitle = Instance.new("TextLabel")
dialogTitle.Name = "DialogTitle"
dialogTitle.Size = UDim2.new(1, -20, 0, 24)
dialogTitle.Position = UDim2.new(0, 10, 0, 10)
dialogTitle.BackgroundTransparency = 1
dialogTitle.Text = "Donate to Museum"
dialogTitle.TextColor3 = COLORS.textPrimary
dialogTitle.TextSize = 16
dialogTitle.Font = Enum.Font.GothamBold
dialogTitle.ZIndex = 31
dialogTitle.Parent = donateDialog

local dialogDesc = Instance.new("TextLabel")
dialogDesc.Name = "DialogDesc"
dialogDesc.Size = UDim2.new(1, -20, 0, 50)
dialogDesc.Position = UDim2.new(0, 10, 0, 38)
dialogDesc.BackgroundTransparency = 1
dialogDesc.Text = "Donate this item? This is permanent."
dialogDesc.TextColor3 = COLORS.textSecondary
dialogDesc.TextSize = 12
dialogDesc.Font = Enum.Font.Gotham
dialogDesc.TextWrapped = true
dialogDesc.ZIndex = 31
dialogDesc.Parent = donateDialog

local confirmBtn = Instance.new("TextButton")
confirmBtn.Name = "Confirm"
confirmBtn.Size = UDim2.new(0, 100, 0, 36)
confirmBtn.Position = UDim2.new(0.5, -55, 1, -50)
confirmBtn.BackgroundColor3 = COLORS.accent
confirmBtn.Text = "Donate"
confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmBtn.TextSize = 14
confirmBtn.Font = Enum.Font.GothamBold
confirmBtn.ZIndex = 31
confirmBtn.Parent = donateDialog

local confirmCorner = Instance.new("UICorner")
confirmCorner.CornerRadius = UDim.new(0, 8)
confirmCorner.Parent = confirmBtn

local cancelBtn = Instance.new("TextButton")
cancelBtn.Name = "Cancel"
cancelBtn.Size = UDim2.new(0, 80, 0, 36)
cancelBtn.Position = UDim2.new(0.5, 55, 1, -50)
cancelBtn.BackgroundColor3 = Color3.fromRGB(200, 195, 190)
cancelBtn.Text = "Cancel"
cancelBtn.TextColor3 = COLORS.textPrimary
cancelBtn.TextSize = 14
cancelBtn.Font = Enum.Font.GothamBold
cancelBtn.ZIndex = 31
cancelBtn.Parent = donateDialog

local cancelCorner = Instance.new("UICorner")
cancelCorner.CornerRadius = UDim.new(0, 8)
cancelCorner.Parent = cancelBtn

-- State for donation flow
local pendingDonation = { slotId = nil, itemId = nil, itemType = nil }

-- Helper: show curator dialogue
local function showCuratorDialogue(message)
	curatorText.Text = message
	curatorOverlay.Visible = true
	curatorOverlay.Position = UDim2.new(0, 12, 1, 0)
	TweenService:Create(curatorOverlay, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
		Position = UDim2.new(0, 12, 1, -82)
	}):Play()

	task.delay(4, function()
		TweenService:Create(curatorOverlay, TweenInfo.new(0.2), {
			Position = UDim2.new(0, 12, 1, 0)
		}):Play()
		task.wait(0.3)
		curatorOverlay.Visible = false
	end)
end

-- Helper: create a display slot
local function createDisplaySlot(slotInfo, layoutOrder)
	local slot = Instance.new("Frame")
	slot.Name = "Slot_" .. (slotInfo.slotId or tostring(layoutOrder))
	slot.BackgroundColor3 = COLORS.panel
	slot.LayoutOrder = layoutOrder

	local slotCorner = Instance.new("UICorner")
	slotCorner.CornerRadius = UDim.new(0, 8)
	slotCorner.Parent = slot

	local slotStroke = Instance.new("UIStroke")
	slotStroke.Thickness = 1
	slotStroke.Parent = slot

	if slotInfo.donatedItem then
		-- Filled slot
		local item = slotInfo.donatedItem
		local rarityColor = RARITY_COLORS[item.rarity] or RARITY_COLORS.Common
		slotStroke.Color = rarityColor

		local itemIcon = Instance.new("Frame")
		itemIcon.Size = UDim2.new(0, 44, 0, 44)
		itemIcon.Position = UDim2.new(0.5, 0, 0, 8)
		itemIcon.AnchorPoint = Vector2.new(0.5, 0)
		itemIcon.BackgroundColor3 = item.color or rarityColor
		itemIcon.Parent = slot

		local iCorner = Instance.new("UICorner")
		iCorner.CornerRadius = UDim.new(0, 8)
		iCorner.Parent = itemIcon

		local itemName = Instance.new("TextLabel")
		itemName.Size = UDim2.new(1, -6, 0, 20)
		itemName.Position = UDim2.new(0, 3, 0, 56)
		itemName.BackgroundTransparency = 1
		itemName.Text = item.name or ""
		itemName.TextColor3 = COLORS.textPrimary
		itemName.TextSize = 9
		itemName.Font = Enum.Font.GothamBold
		itemName.TextWrapped = true
		itemName.Parent = slot

		local rarityTag = Instance.new("TextLabel")
		rarityTag.Size = UDim2.new(1, 0, 0, 12)
		rarityTag.Position = UDim2.new(0, 0, 0, 78)
		rarityTag.BackgroundTransparency = 1
		rarityTag.Text = item.rarity or ""
		rarityTag.TextColor3 = rarityColor
		rarityTag.TextSize = 8
		rarityTag.Font = Enum.Font.Gotham
		rarityTag.Parent = slot
	else
		-- Empty slot
		slotStroke.Color = Color3.fromRGB(210, 205, 200)
		slotStroke.Transparency = 0.5

		local emptyIcon = Instance.new("Frame")
		emptyIcon.Size = UDim2.new(0, 44, 0, 44)
		emptyIcon.Position = UDim2.new(0.5, 0, 0, 8)
		emptyIcon.AnchorPoint = Vector2.new(0.5, 0)
		-- Blacked out with a question mark until the species has been found
		emptyIcon.BackgroundColor3 = Color3.fromRGB(58, 54, 62)
		emptyIcon.Parent = slot

		local mystery = Instance.new("TextLabel")
		mystery.Size = UDim2.new(1, 0, 1, 0)
		mystery.BackgroundTransparency = 1
		mystery.Text = "?"
		mystery.TextColor3 = Color3.fromRGB(150, 144, 158)
		mystery.TextSize = 26
		mystery.Font = Enum.Font.GothamBold
		mystery.Parent = emptyIcon

		local eCorner = Instance.new("UICorner")
		eCorner.CornerRadius = UDim.new(0, 8)
		eCorner.Parent = emptyIcon

		local emptyLabel = Instance.new("TextLabel")
		emptyLabel.Size = UDim2.new(1, 0, 0, 16)
		emptyLabel.Position = UDim2.new(0, 0, 0, 56)
		emptyLabel.BackgroundTransparency = 1
		-- The name only shows once you hold one ready to donate
		emptyLabel.Text = slotInfo.canDonate and slotInfo.label or "???"
		emptyLabel.TextColor3 = Color3.fromRGB(180, 175, 170)
		emptyLabel.TextSize = 10
		emptyLabel.Font = Enum.Font.Gotham
		emptyLabel.Parent = slot

		-- Donate button: only in your own museum, and only when you hold the item
		if not isVisitorMode and slotInfo.canDonate then
			local donateBtn = Instance.new("TextButton")
			donateBtn.Name = "DonateBtn"
			donateBtn.Size = UDim2.new(0, 60, 0, 22)
			donateBtn.Position = UDim2.new(0.5, 0, 0, 74)
			donateBtn.AnchorPoint = Vector2.new(0.5, 0)
			donateBtn.BackgroundColor3 = COLORS.accent
			donateBtn.Text = "Donate"
			donateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			donateBtn.TextSize = 10
			donateBtn.Font = Enum.Font.GothamBold
			donateBtn.Parent = slot

			local dCorner = Instance.new("UICorner")
			dCorner.CornerRadius = UDim.new(0, 6)
			dCorner.Parent = donateBtn

			donateBtn.MouseButton1Click:Connect(function()
				pendingDonation.slotId = slotInfo.slotId
				pendingDonation.itemType = slotInfo.acceptsType
				dialogDesc.Text = "Donate your " .. (slotInfo.label or slotInfo.acceptsType or "item") .. " to the museum? This is permanent and cannot be undone."
				donateDialog.Visible = true
			end)
		end
	end

	return slot
end

-- Refresh the display for a given wing
local function refreshWingDisplay(wingId)
	-- Clear content
	for _, child in ipairs(wingContent:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	if not museumData then
		return
	end

	local wingSlots = museumData.wings and museumData.wings[wingId]
	if not wingSlots then
		return
	end

	for i, slotInfo in ipairs(wingSlots) do
		local slotCard = createDisplaySlot(slotInfo, i)
		slotCard.Parent = wingContent
	end

	-- Update wing completion
	local wingProgress = museumData.wingProgress and museumData.wingProgress[wingId] or 0
	completionText.Text = "Museum: " .. math.floor(wingProgress * 100) .. "% Complete"
	TweenService:Create(completionFill, TweenInfo.new(0.3), {
		Size = UDim2.new(wingProgress, 0, 1, 0)
	}):Play()
end

-- Wing tab switching
for _, wing in ipairs(wings) do
	local wingTab = wingBar:FindFirstChild(wing.id)
	if wingTab then
		wingTab.MouseButton1Click:Connect(function()
			currentWing = wing.id
			for _, w in ipairs(wings) do
				local tab = wingBar:FindFirstChild(w.id)
				if tab then
					tab.BackgroundColor3 = w.id == currentWing and w.color or COLORS.panel
					tab.TextColor3 = w.id == currentWing and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
				end
			end
			refreshWingDisplay(currentWing)
		end)
	end
end

-- Donation confirm/cancel
confirmBtn.MouseButton1Click:Connect(function()
	donateDialog.Visible = false
	if pendingDonation.slotId then
		local result = DonateItemRemote:InvokeServer({
			slotId = pendingDonation.slotId,
			wingId = currentWing,
		})
		if result and result.success then
			showCuratorDialogue(result.curatorMessage or "What a wonderful addition to our collection!")
			-- Refresh the wing
			museumData = GetMuseumStateRemote:InvokeServer()
			refreshWingDisplay(currentWing)
		end
	end
	pendingDonation = { slotId = nil, itemId = nil, itemType = nil }
end)

cancelBtn.MouseButton1Click:Connect(function()
	donateDialog.Visible = false
	pendingDonation = { slotId = nil, itemId = nil, itemType = nil }
end)

-- Close museum
closeBtn.MouseButton1Click:Connect(function()
	screenGui.Enabled = false
	isVisitorMode = false
end)

-- Public function: open museum UI
function OpenMuseum(visitingPlayer)
	-- With no argument the server picks the museum: the one you are standing in, or your own
	museumData = GetMuseumStateRemote:InvokeServer(visitingPlayer)
	if not museumData or not museumData.success then
		return
	end

	if museumData.isOwner then
		isVisitorMode = false
		titleLabel.Text = "My Museum"
	else
		isVisitorMode = true
		visitingPlayerName = museumData.ownerName or ""
		titleLabel.Text = visitingPlayerName .. "'s Museum"
	end
	closeBtn.Text = "Close"

	screenGui.Enabled = true
	currentWing = "BotanicalHall"
	refreshWingDisplay(currentWing)

	-- Reset wing tab visuals
	for _, w in ipairs(wings) do
		local tab = wingBar:FindFirstChild(w.id)
		if tab then
			tab.BackgroundColor3 = w.id == currentWing and w.color or COLORS.panel
			tab.TextColor3 = w.id == currentWing and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
		end
	end
end

_G.OpenMuseum = OpenMuseum

-- Listen for museum updates
-- The update event only says that something changed. Fetch the full state again.
MuseumUpdateRemote.OnClientEvent:Connect(function(_data)
	if screenGui.Enabled and not isVisitorMode then
		local fresh = GetMuseumStateRemote:InvokeServer()
		if fresh and fresh.success then
			museumData = fresh
			refreshWingDisplay(currentWing)
		end
	end
end)
