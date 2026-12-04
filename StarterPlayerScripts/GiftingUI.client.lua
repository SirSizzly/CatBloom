-- GiftingUI.client.lua (StarterPlayerScripts)
-- Gift sending and receiving interface for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SendGiftRemote = Remotes:WaitForChild("SendGift")
local ReceiveGiftsRemote = Remotes:WaitForChild("ReceiveGifts")
local GiftNotificationRemote = Remotes:WaitForChild("GiftNotification")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	giftPink = Color3.fromRGB(240, 180, 200),
	giftGold = Color3.fromRGB(240, 200, 80),
	error = Color3.fromRGB(220, 120, 120),
	success = Color3.fromRGB(140, 200, 120),
}

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GiftingGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Gift sending panel (hidden by default, opened from item detail popup)
local sendPanel = Instance.new("Frame")
sendPanel.Name = "SendGiftPanel"
sendPanel.Size = UDim2.new(0, 520, 0, 300)
sendPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
sendPanel.AnchorPoint = Vector2.new(0.5, 0.5)
sendPanel.BackgroundColor3 = COLORS.background
sendPanel.Visible = false
sendPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = sendPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.giftPink
panelStroke.Thickness = 2
panelStroke.Parent = sendPanel

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -20, 0, 36)
titleLabel.Position = UDim2.new(0, 10, 0, 8)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Send a Gift"
titleLabel.TextColor3 = COLORS.text
titleLabel.TextSize = 18
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = sendPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 8)
closeBtn.BackgroundColor3 = COLORS.panel
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textSecondary
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = sendPanel

local closeBtnCorner = Instance.new("UICorner")
closeBtnCorner.CornerRadius = UDim.new(0, 15)
closeBtnCorner.Parent = closeBtn

-- Item being gifted display
local itemDisplay = Instance.new("Frame")
itemDisplay.Name = "ItemDisplay"
itemDisplay.Size = UDim2.new(0, 240, 0, 50)
itemDisplay.Position = UDim2.new(0, 10, 0, 50)
itemDisplay.BackgroundColor3 = COLORS.panel
itemDisplay.Parent = sendPanel

local itemDisplayCorner = Instance.new("UICorner")
itemDisplayCorner.CornerRadius = UDim.new(0, 8)
itemDisplayCorner.Parent = itemDisplay

local itemNameLabel = Instance.new("TextLabel")
itemNameLabel.Name = "ItemName"
itemNameLabel.Size = UDim2.new(1, -16, 1, 0)
itemNameLabel.Position = UDim2.new(0, 8, 0, 0)
itemNameLabel.BackgroundTransparency = 1
itemNameLabel.Text = "No item selected"
itemNameLabel.TextColor3 = COLORS.text
itemNameLabel.TextSize = 14
itemNameLabel.Font = Enum.Font.GothamBold
itemNameLabel.TextXAlignment = Enum.TextXAlignment.Left
itemNameLabel.Parent = itemDisplay

-- Friend picker section
local friendLabel = Instance.new("TextLabel")
friendLabel.Size = UDim2.new(0, 244, 0, 24)
friendLabel.Position = UDim2.new(0, 266, 0, 50)
friendLabel.BackgroundTransparency = 1
friendLabel.Text = "Send to:"
friendLabel.TextColor3 = COLORS.text
friendLabel.TextSize = 14
friendLabel.Font = Enum.Font.GothamBold
friendLabel.TextXAlignment = Enum.TextXAlignment.Left
friendLabel.Parent = sendPanel

-- Search box
local searchBox = Instance.new("TextBox")
searchBox.Name = "SearchBox"
searchBox.Size = UDim2.new(0, 244, 0, 36)
searchBox.Position = UDim2.new(0, 266, 0, 78)
searchBox.BackgroundColor3 = COLORS.panel
searchBox.PlaceholderText = "Search friends..."
searchBox.PlaceholderColor3 = COLORS.textSecondary
searchBox.Text = ""
searchBox.TextColor3 = COLORS.text
searchBox.TextSize = 13
searchBox.Font = Enum.Font.Gotham
searchBox.ClearTextOnFocus = false
searchBox.Parent = sendPanel

local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 8)
searchCorner.Parent = searchBox

-- Friend list scroll frame
local friendScroll = Instance.new("ScrollingFrame")
friendScroll.Name = "FriendList"
friendScroll.Size = UDim2.new(0, 244, 0, 144)
friendScroll.Position = UDim2.new(0, 266, 0, 120)
friendScroll.BackgroundColor3 = COLORS.panel
friendScroll.ScrollBarThickness = 3
friendScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
friendScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
friendScroll.Parent = sendPanel

local friendCorner = Instance.new("UICorner")
friendCorner.CornerRadius = UDim.new(0, 8)
friendCorner.Parent = friendScroll

local friendLayout = Instance.new("UIListLayout")
friendLayout.SortOrder = Enum.SortOrder.LayoutOrder
friendLayout.Padding = UDim.new(0, 2)
friendLayout.Parent = friendScroll

-- Gift wrapping option
local wrapFrame = Instance.new("Frame")
wrapFrame.Size = UDim2.new(0, 240, 0, 44)
wrapFrame.Position = UDim2.new(0, 10, 0, 112)
wrapFrame.BackgroundTransparency = 1
wrapFrame.Parent = sendPanel

local wrapCheckbox = Instance.new("TextButton")
wrapCheckbox.Name = "WrapCheckbox"
wrapCheckbox.Size = UDim2.new(0, 38, 0, 38)
wrapCheckbox.Position = UDim2.new(0, 0, 0.5, 0)
wrapCheckbox.AnchorPoint = Vector2.new(0, 0.5)
wrapCheckbox.BackgroundColor3 = COLORS.panel
wrapCheckbox.Text = ""
wrapCheckbox.Parent = wrapFrame

local wrapCheckCorner = Instance.new("UICorner")
wrapCheckCorner.CornerRadius = UDim.new(0, 4)
wrapCheckCorner.Parent = wrapCheckbox

local wrapStroke = Instance.new("UIStroke")
wrapStroke.Color = COLORS.textSecondary
wrapStroke.Thickness = 1
wrapStroke.Parent = wrapCheckbox

local wrapLabel = Instance.new("TextLabel")
wrapLabel.Size = UDim2.new(1, -34, 1, 0)
wrapLabel.Position = UDim2.new(0, 34, 0, 0)
wrapLabel.BackgroundTransparency = 1
wrapLabel.Text = "Fancy wrapping (10 Dewdrops)"
wrapLabel.TextColor3 = COLORS.textSecondary
wrapLabel.TextSize = 12
wrapLabel.Font = Enum.Font.Gotham
wrapLabel.TextXAlignment = Enum.TextXAlignment.Left
wrapLabel.Parent = wrapFrame

-- Send button
local sendBtn = Instance.new("TextButton")
sendBtn.Name = "SendButton"
sendBtn.Size = UDim2.new(0, 240, 0, 48)
sendBtn.Position = UDim2.new(0, 10, 0, 168)
sendBtn.BackgroundColor3 = COLORS.giftPink
sendBtn.Text = "Send Gift"
sendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
sendBtn.TextSize = 16
sendBtn.Font = Enum.Font.GothamBold
sendBtn.Parent = sendPanel

local sendBtnCorner = Instance.new("UICorner")
sendBtnCorner.CornerRadius = UDim.new(0, 8)
sendBtnCorner.Parent = sendBtn

-- Status message
local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.Size = UDim2.new(0, 240, 0, 40)
statusLabel.Position = UDim2.new(0, 10, 0, 224)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = ""
statusLabel.TextColor3 = COLORS.textSecondary
statusLabel.TextSize = 11
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextXAlignment = Enum.TextXAlignment.Center
statusLabel.TextWrapped = true
statusLabel.Parent = sendPanel

-- State
local selectedFriendId = nil
local selectedFriendName = nil
local currentItemCategory = nil
local currentItemId = nil
local currentItemName = nil
local fancyWrap = false

-- Toggle wrap checkbox
wrapCheckbox.MouseButton1Click:Connect(function()
	fancyWrap = not fancyWrap
	wrapCheckbox.Text = fancyWrap and "X" or ""
	wrapCheckbox.BackgroundColor3 = fancyWrap and COLORS.giftGold or COLORS.panel
end)

-- Populate friend list
local function populateFriends(filter)
	for _, child in ipairs(friendScroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local success, pages = pcall(function()
		return Players:GetFriendsAsync(player.UserId)
	end)

	if not success then
		return
	end

	local order = 0
	local filterLower = filter and string.lower(filter) or ""

	pcall(function()
		while true do
			for _, friend in ipairs(pages:GetCurrentPage()) do
				local name = friend.Username or friend.DisplayName or "Unknown"
				if filterLower == "" or string.find(string.lower(name), filterLower, 1, true) then
					local btn = Instance.new("TextButton")
					btn.Size = UDim2.new(1, 0, 0, 32)
					btn.BackgroundColor3 = COLORS.panel
					btn.BackgroundTransparency = friend.Id == selectedFriendId and 0 or 0.5
					btn.Text = "  " .. name .. (friend.IsOnline and " (Online)" or "")
					btn.TextColor3 = COLORS.text
					btn.TextSize = 12
					btn.Font = Enum.Font.Gotham
					btn.TextXAlignment = Enum.TextXAlignment.Left
					btn.LayoutOrder = order
					btn.Parent = friendScroll

					if friend.Id == selectedFriendId then
						btn.BackgroundColor3 = COLORS.accent
					end

					btn.MouseButton1Click:Connect(function()
						selectedFriendId = friend.Id
						selectedFriendName = name
						populateFriends(searchBox.Text)
					end)

					order = order + 1
				end
			end

			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)

	if order == 0 then
		local noResults = Instance.new("TextLabel")
		noResults.Size = UDim2.new(1, 0, 0, 32)
		noResults.BackgroundTransparency = 1
		noResults.Text = "No friends found."
		noResults.TextColor3 = COLORS.textSecondary
		noResults.TextSize = 12
		noResults.Font = Enum.Font.Gotham
		noResults.Parent = friendScroll
	end
end

-- Search filtering
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	populateFriends(searchBox.Text)
end)

-- Send gift
sendBtn.MouseButton1Click:Connect(function()
	if not selectedFriendId then
		statusLabel.Text = "Please select a friend."
		statusLabel.TextColor3 = COLORS.error
		return
	end

	if not currentItemId or not currentItemCategory then
		statusLabel.Text = "No item selected."
		statusLabel.TextColor3 = COLORS.error
		return
	end

	sendBtn.Active = false
	sendBtn.Text = "Sending..."
	statusLabel.Text = ""

	local result = SendGiftRemote:InvokeServer(
		selectedFriendId,
		currentItemCategory,
		currentItemId,
		fancyWrap
	)

	if result and result.success then
		statusLabel.Text = result.message
		statusLabel.TextColor3 = COLORS.success
		sendBtn.Text = "Sent!"

		task.delay(1.5, function()
			sendPanel.Visible = false
			sendBtn.Text = "Send Gift"
			sendBtn.Active = true
		end)
	else
		statusLabel.Text = result and result.message or "Something went wrong."
		statusLabel.TextColor3 = COLORS.error
		sendBtn.Text = "Send Gift"
		sendBtn.Active = true
	end
end)

-- Close panel
closeBtn.MouseButton1Click:Connect(function()
	sendPanel.Visible = false
end)

-- Public function to open the gift panel for a specific item
-- Called from other UI scripts: _G.OpenGiftPanel(category, itemId, itemName)
_G.OpenGiftPanel = function(category, itemId, itemName)
	currentItemCategory = category
	currentItemId = itemId
	currentItemName = itemName or tostring(itemId)
	itemNameLabel.Text = "Sending: " .. currentItemName
	selectedFriendId = nil
	selectedFriendName = nil
	fancyWrap = false
	wrapCheckbox.Text = ""
	wrapCheckbox.BackgroundColor3 = COLORS.panel
	statusLabel.Text = ""
	sendBtn.Text = "Send Gift"
	sendBtn.Active = true
	searchBox.Text = ""
	sendPanel.Visible = true
	populateFriends("")
end

-- Incoming gift notification popup
local function showGiftPopup(giftData)
	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0, 300, 0, 80)
	popup.Position = UDim2.new(0.5, 0, 0, -90)
	popup.AnchorPoint = Vector2.new(0.5, 0)
	popup.BackgroundColor3 = COLORS.giftPink
	popup.Parent = screenGui

	local popupCorner = Instance.new("UICorner")
	popupCorner.CornerRadius = UDim.new(0, 10)
	popupCorner.Parent = popup

	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.new(0, 40, 0, 40)
	icon.Position = UDim2.new(0, 12, 0.5, 0)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.BackgroundTransparency = 1
	icon.Text = giftData.fancyWrap and "🎁" or "🎀"
	icon.TextSize = 28
	icon.Parent = popup

	local msgLabel = Instance.new("TextLabel")
	msgLabel.Size = UDim2.new(1, -65, 0, 20)
	msgLabel.Position = UDim2.new(0, 58, 0, 14)
	msgLabel.BackgroundTransparency = 1
	msgLabel.Text = "Gift from " .. (giftData.fromName or "a friend") .. "!"
	msgLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	msgLabel.TextSize = 14
	msgLabel.Font = Enum.Font.GothamBold
	msgLabel.TextXAlignment = Enum.TextXAlignment.Left
	msgLabel.Parent = popup

	local detailLabel = Instance.new("TextLabel")
	detailLabel.Size = UDim2.new(1, -65, 0, 16)
	detailLabel.Position = UDim2.new(0, 58, 0, 38)
	detailLabel.BackgroundTransparency = 1
	detailLabel.Text = "You received a " .. (giftData.category or "item") .. "!"
	detailLabel.TextColor3 = Color3.fromRGB(255, 240, 245)
	detailLabel.TextSize = 12
	detailLabel.Font = Enum.Font.Gotham
	detailLabel.TextXAlignment = Enum.TextXAlignment.Left
	detailLabel.Parent = popup

	-- Slide in
	TweenService:Create(popup, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0, 10)
	}):Play()

	-- Auto dismiss
	task.delay(5, function()
		TweenService:Create(popup, TweenInfo.new(0.3), {
			Position = UDim2.new(0.5, 0, 0, -90)
		}):Play()
		task.wait(0.4)
		popup:Destroy()
	end)
end

-- Pending gifts popup (shown on login)
local function showPendingGiftsPopup(gifts)
	if #gifts == 0 then
		return
	end

	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0, 300, 0, 60 + math.min(#gifts, 5) * 28)
	popup.Position = UDim2.new(0.5, 0, 0.5, 0)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundColor3 = COLORS.background
	popup.Parent = screenGui

	local popupCorner = Instance.new("UICorner")
	popupCorner.CornerRadius = UDim.new(0, 12)
	popupCorner.Parent = popup

	local popupStroke = Instance.new("UIStroke")
	popupStroke.Color = COLORS.giftPink
	popupStroke.Thickness = 2
	popupStroke.Parent = popup

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 30)
	header.BackgroundTransparency = 1
	header.Text = "You have " .. #gifts .. " gifts!"
	header.TextColor3 = COLORS.giftPink
	header.TextSize = 16
	header.Font = Enum.Font.GothamBold
	header.Parent = popup

	for i, gift in ipairs(gifts) do
		if i > 5 then break end
		local line = Instance.new("TextLabel")
		line.Size = UDim2.new(1, -20, 0, 24)
		line.Position = UDim2.new(0, 10, 0, 28 + (i - 1) * 28)
		line.BackgroundTransparency = 1
		line.Text = "From " .. (gift.fromName or "a friend") .. ": " .. (gift.category or "item")
		line.TextColor3 = COLORS.text
		line.TextSize = 12
		line.Font = Enum.Font.Gotham
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Parent = popup
	end

	local claimBtn = Instance.new("TextButton")
	claimBtn.Size = UDim2.new(1, -20, 0, 32)
	claimBtn.Position = UDim2.new(0, 10, 1, -40)
	claimBtn.BackgroundColor3 = COLORS.accent
	claimBtn.Text = "Got it!"
	claimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	claimBtn.TextSize = 14
	claimBtn.Font = Enum.Font.GothamBold
	claimBtn.Parent = popup

	local claimCorner = Instance.new("UICorner")
	claimCorner.CornerRadius = UDim.new(0, 8)
	claimCorner.Parent = claimBtn

	claimBtn.MouseButton1Click:Connect(function()
		popup:Destroy()
	end)
end

-- Listen for gift notifications
GiftNotificationRemote.OnClientEvent:Connect(function(data)
	if data.type == "received" then
		showGiftPopup(data)
	elseif data.type == "pending" then
		showPendingGiftsPopup(data.gifts or {})
	end
end)
