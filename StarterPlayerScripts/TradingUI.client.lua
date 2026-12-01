-- TradingUI.client.lua (StarterPlayerScripts)
-- Trading interface for Wildbloom: request, accept, item selection, confirmation

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
-- Remote names match TradingSystem.server.lua. Most are used in both directions.
local TradeRequestRemote = Remotes:WaitForChild("TradeRequest")
local TradeResponseRemote = Remotes:WaitForChild("TradeResponse")
local TradeAddItemRemote = Remotes:WaitForChild("TradeAddItem")
local TradeRemoveItemRemote = Remotes:WaitForChild("TradeRemoveItem")
local TradeConfirmRemote = Remotes:WaitForChild("TradeConfirm")
local TradeCancelledRemote = Remotes:WaitForChild("TradeCancelled")
local TradeCompletedRemote = Remotes:WaitForChild("TradeCompleted")
local GetPlayerDataRemote = Remotes:WaitForChild("GetPlayerData")

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TradingGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- State
local inTrade = false
local myItems = {}
local theirItems = {}
local myConfirmed = false
local theirConfirmed = false
local tradePartnerId = nil

-- ===== TRADE REQUEST POPUP =====
local requestPopup = Instance.new("Frame")
requestPopup.Name = "TradeRequestPopup"
requestPopup.Size = UDim2.new(0, 280, 0, 120)
requestPopup.Position = UDim2.new(0.5, 0, 0, -130)
requestPopup.AnchorPoint = Vector2.new(0.5, 0)
requestPopup.BackgroundColor3 = COLORS.panel
requestPopup.Visible = false
requestPopup.ZIndex = 50
requestPopup.Parent = screenGui

local reqCorner = Instance.new("UICorner")
reqCorner.CornerRadius = UDim.new(0, 12)
reqCorner.Parent = requestPopup

local reqStroke = Instance.new("UIStroke")
reqStroke.Color = COLORS.accent
reqStroke.Thickness = 2
reqStroke.Parent = requestPopup

local reqTitle = Instance.new("TextLabel")
reqTitle.Name = "Title"
reqTitle.Size = UDim2.new(1, -20, 0, 24)
reqTitle.Position = UDim2.new(0, 10, 0, 10)
reqTitle.BackgroundTransparency = 1
reqTitle.Text = "Trade Request"
reqTitle.TextColor3 = COLORS.accentDark
reqTitle.TextSize = 16
reqTitle.Font = Enum.Font.GothamBold
reqTitle.ZIndex = 51
reqTitle.Parent = requestPopup

local reqMessage = Instance.new("TextLabel")
reqMessage.Name = "Message"
reqMessage.Size = UDim2.new(1, -20, 0, 20)
reqMessage.Position = UDim2.new(0, 10, 0, 36)
reqMessage.BackgroundTransparency = 1
reqMessage.Text = "Someone wants to trade!"
reqMessage.TextColor3 = COLORS.textPrimary
reqMessage.TextSize = 13
reqMessage.Font = Enum.Font.Gotham
reqMessage.ZIndex = 51
reqMessage.Parent = requestPopup

local acceptBtn = Instance.new("TextButton")
acceptBtn.Name = "Accept"
acceptBtn.Size = UDim2.new(0, 100, 0, 34)
acceptBtn.Position = UDim2.new(0.5, -55, 1, -46)
acceptBtn.BackgroundColor3 = COLORS.accent
acceptBtn.Text = "Accept"
acceptBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
acceptBtn.TextSize = 14
acceptBtn.Font = Enum.Font.GothamBold
acceptBtn.ZIndex = 51
acceptBtn.Parent = requestPopup

local acceptCorner = Instance.new("UICorner")
acceptCorner.CornerRadius = UDim.new(0, 8)
acceptCorner.Parent = acceptBtn

local declineBtn = Instance.new("TextButton")
declineBtn.Name = "Decline"
declineBtn.Size = UDim2.new(0, 80, 0, 34)
declineBtn.Position = UDim2.new(0.5, 55, 1, -46)
declineBtn.BackgroundColor3 = Color3.fromRGB(200, 195, 190)
declineBtn.Text = "Decline"
declineBtn.TextColor3 = COLORS.textPrimary
declineBtn.TextSize = 14
declineBtn.Font = Enum.Font.GothamBold
declineBtn.ZIndex = 51
declineBtn.Parent = requestPopup

local declineCorner = Instance.new("UICorner")
declineCorner.CornerRadius = UDim.new(0, 8)
declineCorner.Parent = declineBtn

-- ===== ACTIVE TRADE PANEL =====
local tradePanel = Instance.new("Frame")
tradePanel.Name = "TradePanel"
tradePanel.Size = UDim2.new(1, -20, 0.65, 0)
tradePanel.Position = UDim2.new(0.5, 0, 0.5, 0)
tradePanel.AnchorPoint = Vector2.new(0.5, 0.5)
tradePanel.BackgroundColor3 = COLORS.background
tradePanel.Visible = false
tradePanel.ZIndex = 40
tradePanel.Parent = screenGui

local tradePanelCorner = Instance.new("UICorner")
tradePanelCorner.CornerRadius = UDim.new(0, 12)
tradePanelCorner.Parent = tradePanel

local tradePanelStroke = Instance.new("UIStroke")
tradePanelStroke.Color = Color3.fromRGB(210, 200, 190)
tradePanelStroke.Thickness = 1.5
tradePanelStroke.Parent = tradePanel

-- Trade title
local tradeTitle = Instance.new("TextLabel")
tradeTitle.Size = UDim2.new(1, -80, 0, 32)
tradeTitle.Position = UDim2.new(0, 10, 0, 6)
tradeTitle.BackgroundTransparency = 1
tradeTitle.Text = "Trading with..."
tradeTitle.TextColor3 = COLORS.textPrimary
tradeTitle.TextSize = 16
tradeTitle.Font = Enum.Font.GothamBold
tradeTitle.TextXAlignment = Enum.TextXAlignment.Left
tradeTitle.ZIndex = 41
tradeTitle.Parent = tradePanel

-- Cancel trade button
local tradeCancelBtn = Instance.new("TextButton")
tradeCancelBtn.Name = "CancelTrade"
tradeCancelBtn.Size = UDim2.new(0, 70, 0, 28)
tradeCancelBtn.Position = UDim2.new(1, -78, 0, 8)
tradeCancelBtn.BackgroundColor3 = COLORS.danger
tradeCancelBtn.Text = "Cancel"
tradeCancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tradeCancelBtn.TextSize = 12
tradeCancelBtn.Font = Enum.Font.GothamBold
tradeCancelBtn.ZIndex = 41
tradeCancelBtn.Parent = tradePanel

local tradeCancelCorner = Instance.new("UICorner")
tradeCancelCorner.CornerRadius = UDim.new(0, 8)
tradeCancelCorner.Parent = tradeCancelBtn

-- Split container for My Items vs Their Items
local splitContainer = Instance.new("Frame")
splitContainer.Name = "Split"
splitContainer.Size = UDim2.new(1, -20, 1, -100)
splitContainer.Position = UDim2.new(0, 10, 0, 42)
splitContainer.BackgroundTransparency = 1
splitContainer.ZIndex = 41
splitContainer.Parent = tradePanel

-- My side
local mySide = Instance.new("Frame")
mySide.Name = "MySide"
mySide.Size = UDim2.new(0.48, 0, 1, 0)
mySide.Position = UDim2.new(0, 0, 0, 0)
mySide.BackgroundColor3 = COLORS.panel
mySide.ZIndex = 42
mySide.Parent = splitContainer

local mySideCorner = Instance.new("UICorner")
mySideCorner.CornerRadius = UDim.new(0, 8)
mySideCorner.Parent = mySide

local myLabel = Instance.new("TextLabel")
myLabel.Size = UDim2.new(1, 0, 0, 24)
myLabel.BackgroundTransparency = 1
myLabel.Text = "Your Items"
myLabel.TextColor3 = COLORS.accentDark
myLabel.TextSize = 12
myLabel.Font = Enum.Font.GothamBold
myLabel.ZIndex = 43
myLabel.Parent = mySide

local myItemsGrid = Instance.new("ScrollingFrame")
myItemsGrid.Name = "ItemGrid"
myItemsGrid.Size = UDim2.new(1, -8, 1, -60)
myItemsGrid.Position = UDim2.new(0, 4, 0, 26)
myItemsGrid.BackgroundTransparency = 1
myItemsGrid.ScrollBarThickness = 2
myItemsGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
myItemsGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
myItemsGrid.ZIndex = 43
myItemsGrid.Parent = mySide

local myGridLayout = Instance.new("UIGridLayout")
myGridLayout.CellSize = UDim2.new(0, 50, 0, 60)
myGridLayout.CellPadding = UDim2.new(0, 4, 0, 4)
myGridLayout.Parent = myItemsGrid

local addMyItemBtn = Instance.new("TextButton")
addMyItemBtn.Name = "AddItem"
addMyItemBtn.Size = UDim2.new(1, -8, 0, 28)
addMyItemBtn.Position = UDim2.new(0, 4, 1, -32)
addMyItemBtn.BackgroundColor3 = COLORS.accent
addMyItemBtn.Text = "Add Item"
addMyItemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
addMyItemBtn.TextSize = 11
addMyItemBtn.Font = Enum.Font.GothamBold
addMyItemBtn.ZIndex = 43
addMyItemBtn.Parent = mySide

local addCorner = Instance.new("UICorner")
addCorner.CornerRadius = UDim.new(0, 6)
addCorner.Parent = addMyItemBtn

-- Their side
local theirSide = Instance.new("Frame")
theirSide.Name = "TheirSide"
theirSide.Size = UDim2.new(0.48, 0, 1, 0)
theirSide.Position = UDim2.new(0.52, 0, 0, 0)
theirSide.BackgroundColor3 = COLORS.panel
theirSide.ZIndex = 42
theirSide.Parent = splitContainer

local theirSideCorner = Instance.new("UICorner")
theirSideCorner.CornerRadius = UDim.new(0, 8)
theirSideCorner.Parent = theirSide

local theirLabel = Instance.new("TextLabel")
theirLabel.Size = UDim2.new(1, 0, 0, 24)
theirLabel.BackgroundTransparency = 1
theirLabel.Text = "Their Items"
theirLabel.TextColor3 = COLORS.weeklyAccent
theirLabel.TextSize = 12
theirLabel.Font = Enum.Font.GothamBold
theirLabel.ZIndex = 43
theirLabel.Parent = theirSide

local theirItemsGrid = Instance.new("ScrollingFrame")
theirItemsGrid.Name = "ItemGrid"
theirItemsGrid.Size = UDim2.new(1, -8, 1, -30)
theirItemsGrid.Position = UDim2.new(0, 4, 0, 26)
theirItemsGrid.BackgroundTransparency = 1
theirItemsGrid.ScrollBarThickness = 2
theirItemsGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
theirItemsGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
theirItemsGrid.ZIndex = 43
theirItemsGrid.Parent = theirSide

local theirGridLayout = Instance.new("UIGridLayout")
theirGridLayout.CellSize = UDim2.new(0, 50, 0, 60)
theirGridLayout.CellPadding = UDim2.new(0, 4, 0, 4)
theirGridLayout.Parent = theirItemsGrid

-- Status and confirm bar
local statusBar = Instance.new("Frame")
statusBar.Name = "StatusBar"
statusBar.Size = UDim2.new(1, -20, 0, 44)
statusBar.Position = UDim2.new(0, 10, 1, -50)
statusBar.BackgroundTransparency = 1
statusBar.ZIndex = 41
statusBar.Parent = tradePanel

local statusText = Instance.new("TextLabel")
statusText.Name = "Status"
statusText.Size = UDim2.new(0.6, 0, 1, 0)
statusText.BackgroundTransparency = 1
statusText.Text = "Select items to trade"
statusText.TextColor3 = COLORS.textSecondary
statusText.TextSize = 12
statusText.Font = Enum.Font.Gotham
statusText.TextXAlignment = Enum.TextXAlignment.Left
statusText.ZIndex = 42
statusText.Parent = statusBar

local confirmTradeBtn = Instance.new("TextButton")
confirmTradeBtn.Name = "Confirm"
confirmTradeBtn.Size = UDim2.new(0, 100, 0, 36)
confirmTradeBtn.Position = UDim2.new(1, 0, 0.5, 0)
confirmTradeBtn.AnchorPoint = Vector2.new(1, 0.5)
confirmTradeBtn.BackgroundColor3 = COLORS.accent
confirmTradeBtn.Text = "Confirm"
confirmTradeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmTradeBtn.TextSize = 14
confirmTradeBtn.Font = Enum.Font.GothamBold
confirmTradeBtn.ZIndex = 42
confirmTradeBtn.Parent = statusBar

local confirmTradeCorner = Instance.new("UICorner")
confirmTradeCorner.CornerRadius = UDim.new(0, 8)
confirmTradeCorner.Parent = confirmTradeBtn

-- Helper: create a mini item card for trade display
local function createTradeItemCard(itemData)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = COLORS.background
	card.ZIndex = 44

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 6)
	cCorner.Parent = card

	local rarityColor = RARITY_COLORS[itemData.rarity] or RARITY_COLORS.Common
	local cStroke = Instance.new("UIStroke")
	cStroke.Color = rarityColor
	cStroke.Thickness = 1.5
	cStroke.Parent = card

	local icon = Instance.new("Frame")
	icon.Size = UDim2.new(0, 30, 0, 30)
	icon.Position = UDim2.new(0.5, 0, 0, 4)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.BackgroundColor3 = itemData.color or rarityColor
	icon.ZIndex = 45
	icon.Parent = card

	local iCorner = Instance.new("UICorner")
	iCorner.CornerRadius = UDim.new(0, 6)
	iCorner.Parent = icon

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -2, 0, 18)
	nameLabel.Position = UDim2.new(0, 1, 0, 36)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = itemData.name or "?"
	nameLabel.TextColor3 = COLORS.textPrimary
	nameLabel.TextSize = 7
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextWrapped = true
	nameLabel.ZIndex = 45
	nameLabel.Parent = card

	return card
end

-- Close trade
local function closeTrade()
	tradePanel.Visible = false
	inTrade = false
	myItems = {}
	theirItems = {}
	myConfirmed = false
	theirConfirmed = false
	tradePartnerId = nil
end

-- ===== EVENT HANDLERS =====

local TRADE_CATEGORIES = { "flowers", "seeds", "butterflies" }
local MAX_ITEMS = 6

local function clearGrid(grid)
	for _, child in ipairs(grid:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Any change to either offer clears both confirmations on the server
local function resetConfirmations()
	myConfirmed = false
	theirConfirmed = false
	confirmTradeBtn.BackgroundColor3 = COLORS.accent
	confirmTradeBtn.Text = "Confirm"
	statusText.Text = "Add items, then confirm."
end

local function redrawMyItems()
	clearGrid(myItemsGrid)
	for index, item in ipairs(myItems) do
		local card = createTradeItemCard(item)
		card.Parent = myItemsGrid
		-- Tap one of your own items to take it back out of the offer
		local remove = Instance.new("TextButton")
		remove.Size = UDim2.new(1, 0, 1, 0)
		remove.BackgroundTransparency = 1
		remove.Text = ""
		remove.ZIndex = 46
		remove.Parent = card
		remove.MouseButton1Click:Connect(function()
			table.remove(myItems, index)
			TradeRemoveItemRemote:FireServer(index)
			resetConfirmations()
			redrawMyItems()
		end)
	end
end

local function redrawTheirItems()
	clearGrid(theirItemsGrid)
	for _, item in ipairs(theirItems) do
		local card = createTradeItemCard(item)
		card.Parent = theirItemsGrid
	end
end

local function openTradePanel(partnerName)
	inTrade = true
	myItems, theirItems = {}, {}
	redrawMyItems()
	redrawTheirItems()
	resetConfirmations()
	tradeTitle.Text = "Trading with " .. (partnerName or "...")
	tradePanel.Visible = true
end

-- Item picker: a simple list of what you can offer
local pickerFrame = Instance.new("ScrollingFrame")
pickerFrame.Name = "ItemPicker"
pickerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
pickerFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
pickerFrame.Size = UDim2.new(0.8, 0, 0.5, 0)
pickerFrame.BackgroundColor3 = COLORS.panel
pickerFrame.ScrollBarThickness = 4
pickerFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
pickerFrame.CanvasSize = UDim2.new()
pickerFrame.Visible = false
pickerFrame.ZIndex = 60
pickerFrame.Parent = screenGui
local pickerCorner = Instance.new("UICorner")
pickerCorner.CornerRadius = UDim.new(0, 10)
pickerCorner.Parent = pickerFrame
local pickerLayout = Instance.new("UIListLayout")
pickerLayout.Padding = UDim.new(0, 4)
pickerLayout.Parent = pickerFrame

local function addPickerRow(text, onClick)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -8, 0, 40)
	row.BackgroundColor3 = COLORS.background
	row.Text = text
	row.TextColor3 = COLORS.textPrimary
	row.TextSize = 14
	row.Font = Enum.Font.GothamBold
	row.ZIndex = 61
	row.Parent = pickerFrame
	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = row
	row.MouseButton1Click:Connect(onClick)
end

local function openItemPicker()
	clearGrid(pickerFrame)
	addPickerRow("Close", function()
		pickerFrame.Visible = false
	end)

	local data = GetPlayerDataRemote:InvokeServer()
	local inventory = data and data.inventory or {}
	local seen = {}
	for _, offered in ipairs(myItems) do
		seen[offered.category .. ":" .. offered.itemId] = true
	end

	for _, category in ipairs(TRADE_CATEGORIES) do
		for _, entry in ipairs(inventory[category] or {}) do
			local itemId = type(entry) == "table" and (entry.id or entry.species) or entry
			local key = category .. ":" .. tostring(itemId)
			if type(itemId) == "string" and not seen[key] then
				seen[key] = true  -- One of each kind per trade, same as the server rule
				local isTable = type(entry) == "table"
				local name = isTable and entry.name or (string.gsub(string.gsub(itemId, "Seed$", " Seed"), "(%l)(%u)", "%1 %2"))
				local rarity = isTable and entry.rarity or "Common"
				addPickerRow(name .. "  (" .. rarity .. ")", function()
					pickerFrame.Visible = false
					if #myItems >= MAX_ITEMS then
						return
					end
					table.insert(myItems, { category = category, itemId = itemId, name = name, rarity = rarity })
					TradeAddItemRemote:FireServer({ category = category, itemId = itemId })
					resetConfirmations()
					redrawMyItems()
				end)
			end
		end
	end
	pickerFrame.Visible = true
end

addMyItemBtn.MouseButton1Click:Connect(function()
	if inTrade then
		openItemPicker()
	end
end)

-- Incoming trade request
TradeRequestRemote.OnClientEvent:Connect(function(data)
	if inTrade then
		return
	end
	tradePartnerId = data.fromUserId
	reqMessage.Text = (data.fromName or "A player") .. " wants to trade!"
	requestPopup.Visible = true
	TweenService:Create(requestPopup, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0, 10)
	}):Play()
end)

acceptBtn.MouseButton1Click:Connect(function()
	requestPopup.Visible = false
	requestPopup.Position = UDim2.new(0.5, 0, 0, -130)
	if tradePartnerId then
		TradeResponseRemote:FireServer(tradePartnerId, true)
	end
	-- The panel opens when the server confirms the session (TradeResponse below)
end)

declineBtn.MouseButton1Click:Connect(function()
	requestPopup.Visible = false
	requestPopup.Position = UDim2.new(0.5, 0, 0, -130)
	if tradePartnerId then
		TradeResponseRemote:FireServer(tradePartnerId, false)
	end
	tradePartnerId = nil
end)

-- Server says the trade session has started (sent to both players)
TradeResponseRemote.OnClientEvent:Connect(function(data)
	if data and data.accepted then
		openTradePanel(data.partnerName)
	end
end)

tradeCancelBtn.MouseButton1Click:Connect(function()
	TradeCancelledRemote:FireServer()
	pickerFrame.Visible = false
	closeTrade()
end)

confirmTradeBtn.MouseButton1Click:Connect(function()
	if not myConfirmed then
		myConfirmed = true
		confirmTradeBtn.BackgroundColor3 = COLORS.streakGold
		confirmTradeBtn.Text = "Waiting..."
		TradeConfirmRemote:FireServer()

		if theirConfirmed then
			statusText.Text = "Both confirmed!"
		else
			statusText.Text = "Waiting for other player..."
		end
	end
end)

-- Partner confirmed
TradeConfirmRemote.OnClientEvent:Connect(function(_data)
	theirConfirmed = true
	if myConfirmed then
		statusText.Text = "Both confirmed!"
	else
		statusText.Text = "They confirmed. Your turn!"
	end
end)

-- Partner added an item
TradeAddItemRemote.OnClientEvent:Connect(function(data)
	if not inTrade or not data or not data.item then
		return
	end
	local item = data.item
	table.insert(theirItems, { category = item.category, itemId = item.itemId, name = item.displayName, rarity = item.rarity })
	resetConfirmations()
	redrawTheirItems()
end)

-- Partner removed an item
TradeRemoveItemRemote.OnClientEvent:Connect(function(data)
	if not inTrade or not data or not data.removedIndex then
		return
	end
	table.remove(theirItems, data.removedIndex)
	resetConfirmations()
	redrawTheirItems()
end)

-- Trade cancelled, or a request was refused
TradeCancelledRemote.OnClientEvent:Connect(function(data)
	pickerFrame.Visible = false
	if inTrade then
		statusText.Text = data and data.reason or "Trade cancelled."
		task.wait(1.5)
		closeTrade()
	end
end)

-- Trade complete
TradeCompletedRemote.OnClientEvent:Connect(function(_data)
	pickerFrame.Visible = false
	statusText.Text = "Trade complete!"
	confirmTradeBtn.BackgroundColor3 = COLORS.completed
	confirmTradeBtn.Text = "Done"
	task.wait(2)
	closeTrade()
end)
