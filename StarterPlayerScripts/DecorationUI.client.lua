-- DecorationUI.client.lua (StarterPlayerScripts)
-- Decoration placement interface for Wildbloom
-- Inventory panel, grid placement mode, rotation, mobile drag support

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlaceDecorationRemote = Remotes:WaitForChild("PlaceDecoration")
local MoveDecorationRemote = Remotes:WaitForChild("MoveDecoration")
local RotateDecorationRemote = Remotes:WaitForChild("RotateDecoration")
local RemoveDecorationRemote = Remotes:WaitForChild("RemoveDecoration")
local GetDecorationLayoutRemote = Remotes:WaitForChild("GetDecorationLayout")
local DecorationUpdatedRemote = Remotes:WaitForChild("DecorationUpdated")

-- Colors (pastel cozy theme)
local COLORS = {
	bg = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	tabActive = Color3.fromRGB(180, 220, 160),
	tabInactive = Color3.fromRGB(230, 225, 215),
	gridLine = Color3.fromRGB(200, 230, 180),
	ghostValid = Color3.fromRGB(160, 230, 140),
	ghostInvalid = Color3.fromRGB(230, 140, 140),
	buttonConfirm = Color3.fromRGB(140, 200, 120),
	buttonCancel = Color3.fromRGB(220, 140, 130),
	buttonRotate = Color3.fromRGB(170, 190, 230),
	rarityCommon = Color3.fromRGB(200, 200, 200),
	rarityUncommon = Color3.fromRGB(140, 200, 140),
	rarityRare = Color3.fromRGB(130, 170, 230),
	rarityEpic = Color3.fromRGB(180, 130, 220),
	rarityLegendary = Color3.fromRGB(240, 180, 80),
	rarityMythic = Color3.fromRGB(240, 140, 200),
}

local RARITY_COLORS = {
	Common = COLORS.rarityCommon,
	Uncommon = COLORS.rarityUncommon,
	Rare = COLORS.rarityRare,
	Epic = COLORS.rarityEpic,
	Legendary = COLORS.rarityLegendary,
	Mythic = COLORS.rarityMythic,
}

-- Categories for tab display
local CATEGORIES = {
	"All", "Fences", "Paths", "Seating", "Lighting",
	"WaterFeatures", "Statues", "Planters", "Arches", "Signs",
}

-- State
local isPlacementMode = false
local selectedDecoId = nil
local currentRotation = 0
local currentGhostX = 0
local currentGhostZ = 0
local activeCategory = "All"

-- Detect if on mobile
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ========================================
-- GUI CONSTRUCTION
-- ========================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DecorationGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main decoration panel (inventory view)
local decoPanel = Instance.new("Frame")
decoPanel.Name = "DecoPanel"
decoPanel.Size = UDim2.new(0, 340, 0, 420)
decoPanel.Position = UDim2.new(1, -10, 1, -70)
decoPanel.AnchorPoint = Vector2.new(1, 1)
decoPanel.BackgroundColor3 = COLORS.bg
decoPanel.Visible = false
decoPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = decoPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 200, 190)
panelStroke.Thickness = 1
panelStroke.Parent = decoPanel

-- Panel title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 36)
titleBar.BackgroundColor3 = COLORS.accent
titleBar.Parent = decoPanel

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleBar

-- Square off bottom corners of title bar
local titleFill = Instance.new("Frame")
titleFill.Size = UDim2.new(1, 0, 0, 12)
titleFill.Position = UDim2.new(0, 0, 1, -12)
titleFill.BackgroundColor3 = COLORS.accent
titleFill.BorderSizePixel = 0
titleFill.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -40, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Decorations"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 16
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -32, 0, 4)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.BackgroundTransparency = 0.5
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textPrimary
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

local closeBtnCorner = Instance.new("UICorner")
closeBtnCorner.CornerRadius = UDim.new(0, 14)
closeBtnCorner.Parent = closeBtn

-- Category tabs (horizontal scroll)
local tabScroll = Instance.new("ScrollingFrame")
tabScroll.Name = "TabScroll"
tabScroll.Size = UDim2.new(1, -16, 0, 32)
tabScroll.Position = UDim2.new(0, 8, 0, 42)
tabScroll.BackgroundTransparency = 1
tabScroll.ScrollBarThickness = 0
tabScroll.CanvasSize = UDim2.new(0, 0, 0, 32)
tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
tabScroll.ScrollingDirection = Enum.ScrollingDirection.X
tabScroll.Parent = decoPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 4)
tabLayout.Parent = tabScroll

local tabButtons = {}

for i, category in ipairs(CATEGORIES) do
	local displayName = category
	if category == "WaterFeatures" then
		displayName = "Water"
	end

	local tab = Instance.new("TextButton")
	tab.Name = "Tab_" .. category
	tab.Size = UDim2.new(0, 70, 0, 28)
	tab.BackgroundColor3 = (category == "All") and COLORS.tabActive or COLORS.tabInactive
	tab.Text = displayName
	tab.TextColor3 = COLORS.textPrimary
	tab.TextSize = 11
	tab.Font = Enum.Font.GothamBold
	tab.LayoutOrder = i
	tab.Parent = tabScroll

	local tabCornerInner = Instance.new("UICorner")
	tabCornerInner.CornerRadius = UDim.new(0, 6)
	tabCornerInner.Parent = tab

	tabButtons[category] = tab

	tab.MouseButton1Click:Connect(function()
		activeCategory = category
		for cat, btn in pairs(tabButtons) do
			btn.BackgroundColor3 = (cat == category) and COLORS.tabActive or COLORS.tabInactive
		end
		-- Refresh item grid (called below)
		refreshItemGrid()
	end)
end

-- Item grid (scrollable)
local itemGrid = Instance.new("ScrollingFrame")
itemGrid.Name = "ItemGrid"
itemGrid.Size = UDim2.new(1, -16, 1, -130)
itemGrid.Position = UDim2.new(0, 8, 0, 80)
itemGrid.BackgroundTransparency = 1
itemGrid.ScrollBarThickness = 4
itemGrid.ScrollBarImageColor3 = COLORS.textSecondary
itemGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
itemGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
itemGrid.Parent = decoPanel

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 95, 0, 110)
gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = itemGrid

-- Count and limit display
local countLabel = Instance.new("TextLabel")
countLabel.Name = "CountLabel"
countLabel.Size = UDim2.new(1, -16, 0, 20)
countLabel.Position = UDim2.new(0, 8, 1, -40)
countLabel.BackgroundTransparency = 1
countLabel.Text = "Placed: 0 / 15"
countLabel.TextColor3 = COLORS.textSecondary
countLabel.TextSize = 12
countLabel.Font = Enum.Font.Gotham
countLabel.TextXAlignment = Enum.TextXAlignment.Left
countLabel.Parent = decoPanel

-- Shop button
local shopBtn = Instance.new("TextButton")
shopBtn.Name = "ShopBtn"
shopBtn.Size = UDim2.new(0, 80, 0, 28)
shopBtn.Position = UDim2.new(1, -88, 1, -38)
shopBtn.BackgroundColor3 = COLORS.accent
shopBtn.Text = "Shop"
shopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
shopBtn.TextSize = 12
shopBtn.Font = Enum.Font.GothamBold
shopBtn.Parent = decoPanel

local shopBtnCorner = Instance.new("UICorner")
shopBtnCorner.CornerRadius = UDim.new(0, 6)
shopBtnCorner.Parent = shopBtn

-- ========================================
-- PLACEMENT MODE TOOLBAR (shown during placement)
-- ========================================

local placementToolbar = Instance.new("Frame")
placementToolbar.Name = "PlacementToolbar"
placementToolbar.Size = UDim2.new(0, 220, 0, 50)
placementToolbar.Position = UDim2.new(0.5, 0, 1, -20)
placementToolbar.AnchorPoint = Vector2.new(0.5, 1)
placementToolbar.BackgroundColor3 = COLORS.bg
placementToolbar.Visible = false
placementToolbar.Parent = screenGui

local toolbarCorner = Instance.new("UICorner")
toolbarCorner.CornerRadius = UDim.new(0, 10)
toolbarCorner.Parent = placementToolbar

local toolbarStroke = Instance.new("UIStroke")
toolbarStroke.Color = Color3.fromRGB(210, 200, 190)
toolbarStroke.Thickness = 1
toolbarStroke.Parent = placementToolbar

local toolbarLayout = Instance.new("UIListLayout")
toolbarLayout.FillDirection = Enum.FillDirection.Horizontal
toolbarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toolbarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
toolbarLayout.Padding = UDim.new(0, 8)
toolbarLayout.Parent = placementToolbar

-- Rotate button
local rotateBtn = Instance.new("TextButton")
rotateBtn.Name = "RotateBtn"
rotateBtn.Size = UDim2.new(0, 60, 0, 36)
rotateBtn.BackgroundColor3 = COLORS.buttonRotate
rotateBtn.Text = "Rotate"
rotateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
rotateBtn.TextSize = 13
rotateBtn.Font = Enum.Font.GothamBold
rotateBtn.Parent = placementToolbar

local rotateBtnCorner = Instance.new("UICorner")
rotateBtnCorner.CornerRadius = UDim.new(0, 8)
rotateBtnCorner.Parent = rotateBtn

-- Confirm button
local confirmBtn = Instance.new("TextButton")
confirmBtn.Name = "ConfirmBtn"
confirmBtn.Size = UDim2.new(0, 60, 0, 36)
confirmBtn.BackgroundColor3 = COLORS.buttonConfirm
confirmBtn.Text = "Place"
confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmBtn.TextSize = 13
confirmBtn.Font = Enum.Font.GothamBold
confirmBtn.Parent = placementToolbar

local confirmBtnCorner = Instance.new("UICorner")
confirmBtnCorner.CornerRadius = UDim.new(0, 8)
confirmBtnCorner.Parent = confirmBtn

-- Cancel button
local cancelBtn = Instance.new("TextButton")
cancelBtn.Name = "CancelBtn"
cancelBtn.Size = UDim2.new(0, 60, 0, 36)
cancelBtn.BackgroundColor3 = COLORS.buttonCancel
cancelBtn.Text = "Cancel"
cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
cancelBtn.TextSize = 13
cancelBtn.Font = Enum.Font.GothamBold
cancelBtn.Parent = placementToolbar

local cancelBtnCorner = Instance.new("UICorner")
cancelBtnCorner.CornerRadius = UDim.new(0, 8)
cancelBtnCorner.Parent = cancelBtn

-- ========================================
-- ITEM GRID POPULATION
-- ========================================

-- Placeholder decoration inventory for the client
-- In production, this comes from PlayerDataManager
local ownedDecorations = {}

local function createDecoCard(decoInfo, layoutOrder)
	local card = Instance.new("TextButton")
	card.Name = "Deco_" .. decoInfo.id
	card.BackgroundColor3 = COLORS.panel
	card.Text = ""
	card.LayoutOrder = layoutOrder
	card.AutoButtonColor = true

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	-- Rarity indicator bar at top
	local rarityBar = Instance.new("Frame")
	rarityBar.Size = UDim2.new(1, 0, 0, 3)
	rarityBar.Position = UDim2.new(0, 0, 0, 0)
	rarityBar.BackgroundColor3 = RARITY_COLORS[decoInfo.rarity] or COLORS.rarityCommon
	rarityBar.BorderSizePixel = 0
	rarityBar.Parent = card

	-- Icon placeholder
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 50, 0, 50)
	iconFrame.Position = UDim2.new(0.5, 0, 0, 10)
	iconFrame.AnchorPoint = Vector2.new(0.5, 0)
	iconFrame.BackgroundColor3 = COLORS.tabInactive
	iconFrame.Parent = card

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 8)
	iconCorner.Parent = iconFrame

	local iconText = Instance.new("TextLabel")
	iconText.Size = UDim2.new(1, 0, 1, 0)
	iconText.BackgroundTransparency = 1
	iconText.Text = string.sub(decoInfo.name, 1, 2)
	iconText.TextColor3 = COLORS.textSecondary
	iconText.TextSize = 18
	iconText.Font = Enum.Font.GothamBold
	iconText.Parent = iconFrame

	-- Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -8, 0, 24)
	nameLabel.Position = UDim2.new(0, 4, 0, 65)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = decoInfo.name
	nameLabel.TextColor3 = COLORS.textPrimary
	nameLabel.TextSize = 10
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextWrapped = true
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = card

	-- Size indicator
	local sizeLabel = Instance.new("TextLabel")
	sizeLabel.Size = UDim2.new(1, -8, 0, 12)
	sizeLabel.Position = UDim2.new(0, 4, 0, 90)
	sizeLabel.BackgroundTransparency = 1
	sizeLabel.Text = decoInfo.gridSize[1] .. "x" .. decoInfo.gridSize[2]
	sizeLabel.TextColor3 = COLORS.textSecondary
	sizeLabel.TextSize = 9
	sizeLabel.Font = Enum.Font.Gotham
	sizeLabel.Parent = card

	-- Click to enter placement mode
	card.MouseButton1Click:Connect(function()
		enterPlacementMode(decoInfo.id)
	end)

	return card
end

function refreshItemGrid()
	-- Clear existing cards
	for _, child in ipairs(itemGrid:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	-- In production, fetch owned decorations from PlayerDataManager
	-- For now, show all decorations from the database as available
	local ServerStorage = game:GetService("ServerStorage")
	-- Client cannot access ServerStorage directly; in production, fetch via RemoteFunction
	-- Placeholder: build a sample list
	local allDecos = {
		-- This would come from a remote call to the server
		-- For demonstration, we show placeholder items
	}

	-- Fetch layout to show count
	local layoutData = GetDecorationLayoutRemote:InvokeServer()
	if layoutData and layoutData.success then
		countLabel.Text = "Placed: " .. layoutData.count .. " / " .. layoutData.limit
	end

	-- Placeholder message if no items
	if #allDecos == 0 then
		local emptyLabel = Instance.new("TextLabel")
		emptyLabel.Name = "EmptyLabel"
		emptyLabel.Size = UDim2.new(1, 0, 0, 60)
		emptyLabel.BackgroundTransparency = 1
		emptyLabel.Text = "Open the Shop to buy decorations for your garden."
		emptyLabel.TextColor3 = COLORS.textSecondary
		emptyLabel.TextSize = 13
		emptyLabel.Font = Enum.Font.Gotham
		emptyLabel.TextWrapped = true
		emptyLabel.Parent = itemGrid
	end

	local order = 0
	for _, deco in ipairs(allDecos) do
		if activeCategory == "All" or deco.category == activeCategory then
			local card = createDecoCard(deco, order)
			card.Parent = itemGrid
			order = order + 1
		end
	end
end

-- ========================================
-- PLACEMENT MODE
-- ========================================

function enterPlacementMode(decoId)
	isPlacementMode = true
	selectedDecoId = decoId
	currentRotation = 0
	decoPanel.Visible = false
	placementToolbar.Visible = true
	-- In production: show grid overlay on garden, create ghost preview part
end

local function exitPlacementMode()
	isPlacementMode = false
	selectedDecoId = nil
	currentRotation = 0
	placementToolbar.Visible = false
	-- In production: hide grid overlay, destroy ghost preview
end

-- Rotate button
rotateBtn.MouseButton1Click:Connect(function()
	if isPlacementMode then
		currentRotation = (currentRotation + 90) % 360
		-- In production: update ghost preview rotation
	end
end)

-- Confirm placement
confirmBtn.MouseButton1Click:Connect(function()
	if not isPlacementMode or not selectedDecoId then
		return
	end

	confirmBtn.Active = false
	confirmBtn.Text = "..."

	local result = PlaceDecorationRemote:InvokeServer(
		selectedDecoId,
		currentGhostX,
		currentGhostZ,
		currentRotation
	)

	if result and result.success then
		exitPlacementMode()
		-- Show brief success feedback
	else
		confirmBtn.Text = "Place"
		confirmBtn.Active = true
		-- Show error message
		if result and result.message then
			warn("Placement failed: " .. result.message)
		end
	end
end)

-- Cancel placement
cancelBtn.MouseButton1Click:Connect(function()
	exitPlacementMode()
end)

-- ========================================
-- TOGGLE BUTTON
-- ========================================

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "DecoToggle"
toggleBtn.Size = UDim2.new(0, 50, 0, 50)
toggleBtn.Position = UDim2.new(1, -65, 1, -120)
toggleBtn.AnchorPoint = Vector2.new(1, 1)
toggleBtn.BackgroundColor3 = COLORS.accent
toggleBtn.Text = "D"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 22
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 25)
toggleCorner.Parent = toggleBtn

local panelOpen = false
-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Decorate = function()
	dockEvent:Fire()
end
toggleBtn.Visible = false
dockEvent.Event:Connect(function()
	if isPlacementMode then
		return -- Do not toggle panel while placing
	end
	panelOpen = not decoPanel.Visible
	decoPanel.Visible = panelOpen
	if panelOpen then
		refreshItemGrid()
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	panelOpen = false
	decoPanel.Visible = false
end)

shopBtn.MouseButton1Click:Connect(function()
	-- Integration point: open the ShopUI decoration tab
	-- For now, just log
	print("Open decoration shop")
end)

-- ========================================
-- LISTEN FOR UPDATES FROM SERVER
-- ========================================

DecorationUpdatedRemote.OnClientEvent:Connect(function(data)
	-- Refresh the grid count if the panel is open
	if panelOpen then
		local layoutData = GetDecorationLayoutRemote:InvokeServer()
		if layoutData and layoutData.success then
			countLabel.Text = "Placed: " .. layoutData.count .. " / " .. layoutData.limit
		end
	end

	-- In production: update visual decoration models in the 3D world
	-- based on data.action (place, move, rotate, remove) and data.placement
end)

-- ========================================
-- INPUT HANDLING FOR PLACEMENT MODE
-- ========================================

-- Mouse/touch input to position the ghost decoration
if isMobile then
	-- Touch-based: tap to position, tap confirm to place
	UserInputService.TouchTap:Connect(function(touchPositions, gameProcessed)
		if not isPlacementMode or gameProcessed then
			return
		end
		-- In production: raycast from touch position to garden ground plane
		-- Convert world position to grid coordinates
		-- Update currentGhostX and currentGhostZ
	end)
else
	-- Mouse-based: ghost follows mouse cursor
	RunService.RenderStepped:Connect(function()
		if not isPlacementMode then
			return
		end
		-- In production: raycast from mouse to garden ground plane
		-- Convert world position to grid coordinates
		-- Update ghost position and color (valid vs invalid)
	end)
end

-- Keyboard shortcut: R to rotate
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if isPlacementMode and input.KeyCode == Enum.KeyCode.R then
		currentRotation = (currentRotation + 90) % 360
	end
	if isPlacementMode and input.KeyCode == Enum.KeyCode.Escape then
		exitPlacementMode()
	end
end)
