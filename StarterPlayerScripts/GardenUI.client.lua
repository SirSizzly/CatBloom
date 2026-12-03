-- GardenUI.client.lua (StarterPlayerScripts)
-- Main HUD, inventory, and collection book viewer for CatBloom
-- Mobile-first design with large touch targets

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local CollectionBook = require(ReplicatedStorage:WaitForChild("CollectionBook"))
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetPlayerDataRemote = Remotes:WaitForChild("GetPlayerData")
local CurrencyUpdateRemote = Remotes:WaitForChild("CurrencyUpdate")
local InventoryUpdateRemote = Remotes:WaitForChild("InventoryUpdate")
local WeatherSyncRemote = Remotes:WaitForChild("WeatherUpdate")
local GetWeatherRemote = Remotes:WaitForChild("GetWeather")

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GardenHUD"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- ===== TOP BAR (Currency, Level, Weather) =====
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 50)
topBar.Position = UDim2.new(0, 0, 0, 0)
topBar.BackgroundColor3 = COLORS.panel
topBar.BackgroundTransparency = 1   -- No bar, just the small pills floating over the world
topBar.BorderSizePixel = 0
topBar.Parent = screenGui

local topBarStroke = Instance.new("UIStroke")
topBarStroke.Color = Color3.fromRGB(230, 225, 215)
topBarStroke.Thickness = 0
topBarStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
topBarStroke.Parent = topBar

-- Petals display
local petalsFrame = Instance.new("Frame")
petalsFrame.Name = "Petals"
petalsFrame.Size = UDim2.new(0, 130, 0, 32)
petalsFrame.Position = UDim2.new(0, 10, 0.5, 0)
petalsFrame.AnchorPoint = Vector2.new(0, 0.5)
petalsFrame.BackgroundColor3 = COLORS.background
petalsFrame.Parent = topBar

local petalsCorner = Instance.new("UICorner")
petalsCorner.CornerRadius = UDim.new(0, 16)
petalsCorner.Parent = petalsFrame

local petalsIcon = Instance.new("TextLabel")
petalsIcon.Name = "Icon"
petalsIcon.Size = UDim2.new(0, 24, 0, 24)
petalsIcon.Position = UDim2.new(0, 6, 0.5, 0)
petalsIcon.AnchorPoint = Vector2.new(0, 0.5)
petalsIcon.BackgroundTransparency = 1
petalsIcon.Text = "🌸"
petalsIcon.TextColor3 = COLORS.accentDark
petalsIcon.TextSize = 16
petalsIcon.Font = Enum.Font.GothamBold
petalsIcon.Parent = petalsFrame

local petalsLabel = Instance.new("TextLabel")
petalsLabel.Name = "Amount"
petalsLabel.Size = UDim2.new(1, -36, 1, 0)
petalsLabel.Position = UDim2.new(0, 34, 0, 0)
petalsLabel.BackgroundTransparency = 1
petalsLabel.Text = "0"
petalsLabel.TextColor3 = COLORS.textPrimary
petalsLabel.TextSize = 14
petalsLabel.Font = Enum.Font.GothamBold
petalsLabel.TextXAlignment = Enum.TextXAlignment.Left
petalsLabel.Parent = petalsFrame

-- Dewdrops display
local dewdropsFrame = Instance.new("Frame")
dewdropsFrame.Name = "Dewdrops"
dewdropsFrame.Size = UDim2.new(0, 110, 0, 32)
dewdropsFrame.Position = UDim2.new(0, 150, 0.5, 0)
dewdropsFrame.AnchorPoint = Vector2.new(0, 0.5)
dewdropsFrame.BackgroundColor3 = Color3.fromRGB(240, 245, 255)
dewdropsFrame.Parent = topBar

local dewCorner = Instance.new("UICorner")
dewCorner.CornerRadius = UDim.new(0, 16)
dewCorner.Parent = dewdropsFrame

local dewIcon = Instance.new("TextLabel")
dewIcon.Name = "Icon"
dewIcon.Size = UDim2.new(0, 24, 0, 24)
dewIcon.Position = UDim2.new(0, 6, 0.5, 0)
dewIcon.AnchorPoint = Vector2.new(0, 0.5)
dewIcon.BackgroundTransparency = 1
dewIcon.Text = "💧"
dewIcon.TextColor3 = Color3.fromRGB(100, 150, 220)
dewIcon.TextSize = 16
dewIcon.Font = Enum.Font.GothamBold
dewIcon.Parent = dewdropsFrame

local dewdropsLabel = Instance.new("TextLabel")
dewdropsLabel.Name = "Amount"
dewdropsLabel.Size = UDim2.new(1, -36, 1, 0)
dewdropsLabel.Position = UDim2.new(0, 34, 0, 0)
dewdropsLabel.BackgroundTransparency = 1
dewdropsLabel.Text = "0"
dewdropsLabel.TextColor3 = COLORS.textPrimary
dewdropsLabel.TextSize = 14
dewdropsLabel.Font = Enum.Font.GothamBold
dewdropsLabel.TextXAlignment = Enum.TextXAlignment.Left
dewdropsLabel.Parent = dewdropsFrame

-- Garden level and rebirth tier
local levelFrame = Instance.new("Frame")
levelFrame.Name = "LevelInfo"
levelFrame.Size = UDim2.new(0, 100, 0, 32)
levelFrame.Position = UDim2.new(0, 270, 0.5, 0)
levelFrame.AnchorPoint = Vector2.new(0, 0.5)
levelFrame.BackgroundColor3 = COLORS.background
levelFrame.Parent = topBar

local levelCorner = Instance.new("UICorner")
levelCorner.CornerRadius = UDim.new(0, 16)
levelCorner.Parent = levelFrame

local levelLabel = Instance.new("TextLabel")
levelLabel.Name = "Level"
levelLabel.Size = UDim2.new(1, -10, 1, 0)
levelLabel.Position = UDim2.new(0, 5, 0, 0)
levelLabel.BackgroundTransparency = 1
levelLabel.Text = "Lv. 1"
levelLabel.TextColor3 = COLORS.textPrimary
levelLabel.TextSize = 13
levelLabel.Font = Enum.Font.GothamBold
levelLabel.Parent = levelFrame

-- Weather indicator (top right)
local weatherFrame = Instance.new("Frame")
weatherFrame.Name = "Weather"
weatherFrame.Size = UDim2.new(0, 90, 0, 32)
weatherFrame.Position = UDim2.new(1, -100, 0.5, 0)
weatherFrame.AnchorPoint = Vector2.new(0, 0.5)
weatherFrame.BackgroundColor3 = COLORS.background
weatherFrame.Parent = topBar

local weatherCorner = Instance.new("UICorner")
weatherCorner.CornerRadius = UDim.new(0, 16)
weatherCorner.Parent = weatherFrame

local weatherLabel = Instance.new("TextLabel")
weatherLabel.Name = "WeatherText"
weatherLabel.Size = UDim2.new(1, -10, 1, 0)
weatherLabel.Position = UDim2.new(0, 5, 0, 0)
weatherLabel.BackgroundTransparency = 1
weatherLabel.Text = "Sunny"
weatherLabel.TextColor3 = COLORS.textPrimary
weatherLabel.TextSize = 12
weatherLabel.Font = Enum.Font.Gotham
weatherLabel.Parent = weatherFrame

-- Today's garden, in a pill under the weather. Two things change overnight
-- and this is the only place that says either, because a notice on every
-- harvest would nag: one flower species comes up wild by the gate and sells
-- for half again, and one cat is passing through until tomorrow. Hidden until
-- the server says what today is, so it never sits there empty.
--
-- 210 by 46 sits in the free band at the top right, x 446 to 656 and y 46 to
-- 92 on an iPhone 7 in landscape, clear of the Petals group which ends at 365
-- and the Admin button which starts at y 96. Measured, not guessed.
--
-- Parented to the top bar rather than to the ScreenGui, which keeps it out of
-- ThemeController's panel handling.
local todayFrame = Instance.new("Frame")
todayFrame.Name = "TodayPill"
todayFrame.Size = UDim2.new(0, 210, 0, 46)
todayFrame.Position = UDim2.new(1, -220, 0, 46)
todayFrame.BackgroundColor3 = COLORS.background
todayFrame.BorderSizePixel = 0
todayFrame.Visible = false
todayFrame.Parent = topBar

local todayCorner = Instance.new("UICorner")
todayCorner.CornerRadius = UDim.new(0, 13)
todayCorner.Parent = todayFrame

local todayLabel = Instance.new("TextLabel")
todayLabel.Name = "TodayText"
todayLabel.Size = UDim2.new(1, -14, 0, 21)
todayLabel.Position = UDim2.new(0, 7, 0, 3)
todayLabel.BackgroundTransparency = 1
todayLabel.Text = ""
todayLabel.TextColor3 = COLORS.textPrimary
todayLabel.TextSize = 12
todayLabel.Font = Enum.Font.GothamMedium
todayLabel.TextXAlignment = Enum.TextXAlignment.Left
todayLabel.TextTruncate = Enum.TextTruncate.AtEnd
todayLabel.Parent = todayFrame

-- The cat line. A row shorter and a shade lighter than the flower line, so
-- the pill reads as one thing with a headline rather than as two pills.
local todayCatLabel = Instance.new("TextLabel")
todayCatLabel.Name = "TodayCatText"
todayCatLabel.Size = UDim2.new(1, -14, 0, 19)
todayCatLabel.Position = UDim2.new(0, 7, 0, 24)
todayCatLabel.BackgroundTransparency = 1
todayCatLabel.Text = ""
todayCatLabel.TextColor3 = COLORS.textSecondary or COLORS.textPrimary
todayCatLabel.TextSize = 11
todayCatLabel.Font = Enum.Font.Gotham
todayCatLabel.TextXAlignment = Enum.TextXAlignment.Left
todayCatLabel.TextTruncate = Enum.TextTruncate.AtEnd
todayCatLabel.Visible = false
todayCatLabel.Parent = todayFrame

local function showToday(state)
	if type(state) ~= "table" or not state.name then
		-- Nothing to show can only mean the save had not finished loading when
		-- this was asked. The pill keeps whatever is already on it rather than
		-- blanking, because the server's push on joining and this script's own
		-- first request race each other, and on a phone the push wins. Hiding
		-- on the loser of that race left the pill filled in but invisible.
		return
	end
	-- A flower when the patch is still standing, a tick when it has been
	-- gathered. Either way the species is the point.
	local mark = state.waiting and "\u{1F33C}" or "\u{2713}"
	todayLabel.Text = mark .. "  " .. state.name .. " day"
	-- Left in the usual ink rather than the flower's own colour. Half the
	-- species are pale, and pale on cream cannot be read.

	-- A paw while the cat is still a stranger, a tick once it has moved in.
	-- The pill shrinks back to one row when there is no cat to name, so a save
	-- that already has every Common and Uncommon never shows an empty row.
	local cat = type(state.cat) == "table" and state.cat or nil
	if cat and cat.name then
		local catMark = cat.owned and "\u{2713}" or "\u{1F43E}"
		local tail = cat.owned and " moved in" or " today only"
		todayCatLabel.Text = catMark .. "  " .. cat.name .. tail
		todayCatLabel.Visible = true
		todayFrame.Size = UDim2.new(0, 210, 0, 46)
	else
		todayCatLabel.Visible = false
		todayFrame.Size = UDim2.new(0, 210, 0, 26)
	end
	todayFrame.Visible = true
end

task.spawn(function()
	local update = Remotes:WaitForChild("DailyGardenUpdate", 30)
	if update then
		update.OnClientEvent:Connect(showToday)
	end
	local get = Remotes:WaitForChild("GetDailyGarden", 30)
	if not get then
		return
	end
	-- Asked for rather than waited on, so the pill fills in even if the push
	-- on joining went missing. A few tries, because the save takes a moment.
	for _ = 1, 10 do
		if todayFrame.Visible then
			return
		end
		local ok, state = pcall(function()
			return get:InvokeServer()
		end)
		if ok and type(state) == "table" and state.name then
			showToday(state)
			return
		end
		task.wait(2)
	end
end)

-- ===== BOTTOM NAV BAR =====
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomBar"
-- A compact dock in the bottom center, not a bar across the whole screen
bottomBar.Size = UDim2.new(0, 372, 0, 62)
bottomBar.Position = UDim2.new(0.5, 0, 1, -8)
bottomBar.AnchorPoint = Vector2.new(0.5, 1)
bottomBar.BackgroundTransparency = 0.08
bottomBar.BackgroundColor3 = COLORS.panel
bottomBar.BorderSizePixel = 0
bottomBar.Parent = screenGui

local bottomCorner = Instance.new("UICorner")
bottomCorner.CornerRadius = UDim.new(0, 18)
bottomCorner.Parent = bottomBar

local bottomScale = Instance.new("UISizeConstraint")
bottomScale.MaxSize = Vector2.new(372, 62)
bottomScale.Parent = bottomBar

local bottomStroke = Instance.new("UIStroke")
bottomStroke.Color = Color3.fromRGB(230, 225, 215)
bottomStroke.Thickness = 1
bottomStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bottomStroke.Parent = bottomBar

local bottomLayout = Instance.new("UIListLayout")
bottomLayout.FillDirection = Enum.FillDirection.Horizontal
bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
bottomLayout.Padding = UDim.new(0, 4)
bottomLayout.Parent = bottomBar

-- Nav button definitions
local navButtons = {
	{ name = "Inventory", label = "Bag", icon = "🎒" },
	{ name = "Collection", label = "Book", icon = "📖" },
	{ name = "Museum", label = "Museum", icon = "🏛" },
	{ name = "Quests", label = "Quests", icon = "📜" },
	{ name = "Shop", label = "Shop", icon = "🛒" },
	{ name = "Settings", label = "More", icon = "•••" },
}

local activePanel = nil

local function createNavButton(info)
	local btn = Instance.new("TextButton")
	btn.Name = info.name .. "Btn"
	btn.Size = UDim2.new(0, 56, 0, 50)
	btn.BackgroundColor3 = COLORS.background
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.LayoutOrder = info.order or 0
	btn.Parent = bottomBar

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Name = "Icon"
	iconLabel.Size = UDim2.new(1, 0, 0, 24)
	iconLabel.Position = UDim2.new(0, 0, 0, 2)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = info.icon
	iconLabel.TextColor3 = COLORS.accentDark
	iconLabel.TextSize = 18
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.Parent = btn

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Label"
	nameLabel.Size = UDim2.new(1, 0, 0, 14)
	nameLabel.Position = UDim2.new(0, 0, 1, -16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = info.label
	nameLabel.TextColor3 = COLORS.textSecondary
	nameLabel.TextSize = 10
	nameLabel.Font = Enum.Font.GothamMedium
	nameLabel.Parent = btn

	return btn
end

bottomLayout.SortOrder = Enum.SortOrder.LayoutOrder
for order, navInfo in ipairs(navButtons) do
	navInfo.order = order
	createNavButton(navInfo)
end

-- ===== INVENTORY PANEL =====
local inventoryPanel = Instance.new("Frame")
inventoryPanel.Name = "InventoryPanel"
inventoryPanel.Size = UDim2.new(1, -20, 0.6, 0)
inventoryPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
inventoryPanel.AnchorPoint = Vector2.new(0.5, 0.5)
inventoryPanel.BackgroundColor3 = COLORS.background
inventoryPanel.Visible = false
inventoryPanel.ZIndex = 10
inventoryPanel.Parent = screenGui

local invCorner = Instance.new("UICorner")
invCorner.CornerRadius = UDim.new(0, 12)
invCorner.Parent = inventoryPanel

local invStroke = Instance.new("UIStroke")
invStroke.Color = Color3.fromRGB(210, 200, 190)
invStroke.Thickness = 1.5
invStroke.Parent = inventoryPanel

-- Inventory title bar
local invTitle = Instance.new("TextLabel")
invTitle.Name = "Title"
invTitle.Size = UDim2.new(1, -50, 0, 36)
invTitle.Position = UDim2.new(0, 10, 0, 4)
invTitle.BackgroundTransparency = 1
invTitle.Text = "Inventory"
invTitle.TextColor3 = COLORS.textPrimary
invTitle.TextSize = 18
invTitle.Font = Enum.Font.GothamBold
invTitle.TextXAlignment = Enum.TextXAlignment.Left
invTitle.ZIndex = 11
invTitle.Parent = inventoryPanel

-- Close button
local invClose = Instance.new("TextButton")
invClose.Name = "Close"
invClose.Size = UDim2.new(0, 36, 0, 36)
invClose.Position = UDim2.new(1, -42, 0, 4)
invClose.BackgroundColor3 = COLORS.danger
invClose.Text = "X"
invClose.TextColor3 = Color3.fromRGB(255, 255, 255)
invClose.TextSize = 16
invClose.Font = Enum.Font.GothamBold
invClose.ZIndex = 11
invClose.Parent = inventoryPanel

local invCloseCorner = Instance.new("UICorner")
invCloseCorner.CornerRadius = UDim.new(0, 18)
invCloseCorner.Parent = invClose

-- Tab bar for inventory categories
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
-- 44 tall for a thumb, the same as the shop's row
tabBar.Size = UDim2.new(1, -20, 0, 44)
tabBar.Position = UDim2.new(0, 10, 0, 42)
tabBar.BackgroundTransparency = 1
tabBar.ZIndex = 11
tabBar.Parent = inventoryPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 4)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabBar

local invTabs = { "Seeds", "Flowers", "Cats", "Butterflies", "Decor", "Cosmetics" }
local activeTab = "Seeds"

for tabOrder, tabName in ipairs(invTabs) do
	local tab = Instance.new("TextButton")
	tab.Name = tabName .. "Tab"
	tab.Size = UDim2.new(0, 66, 0, 40)
	tab.LayoutOrder = tabOrder
	tab.BackgroundColor3 = tabName == activeTab and COLORS.accent or COLORS.panel
	tab.Text = tabName
	tab.TextColor3 = tabName == activeTab and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
	tab.TextSize = 10
	tab.Font = Enum.Font.GothamBold
	tab.ZIndex = 12
	tab.Parent = tabBar

	local tabCorner = Instance.new("UICorner")
	tabCorner.CornerRadius = UDim.new(0, 6)
	tabCorner.Parent = tab
end

-- Item grid (scrolling)
local itemGrid = Instance.new("ScrollingFrame")
itemGrid.Name = "ItemGrid"
itemGrid.Size = UDim2.new(1, -20, 1, -102)
itemGrid.Position = UDim2.new(0, 10, 0, 92)
itemGrid.BackgroundTransparency = 1
itemGrid.ScrollBarThickness = 3
itemGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
itemGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
itemGrid.ZIndex = 11
itemGrid.Parent = inventoryPanel

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 72, 0, 90)
gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = itemGrid

-- Helper: create an item card in the grid
local function createItemCard(itemData, quantity, layoutOrder)
	local card = Instance.new("Frame")
	card.Name = "Item_" .. (itemData.id or "unknown")
	card.BackgroundColor3 = COLORS.panel
	card.LayoutOrder = layoutOrder
	card.ZIndex = 12

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	-- Rarity border
	local rarityColor = RARITY_COLORS[itemData.rarity] or RARITY_COLORS.Common
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = rarityColor
	cardStroke.Thickness = 2
	cardStroke.Parent = card

	-- Item icon placeholder (colored square representing the item)
	local iconFrame = Instance.new("Frame")
	iconFrame.Name = "Icon"
	iconFrame.Size = UDim2.new(0, 40, 0, 40)
	iconFrame.Position = UDim2.new(0.5, 0, 0, 8)
	iconFrame.AnchorPoint = Vector2.new(0.5, 0)
	iconFrame.BackgroundColor3 = itemData.color or rarityColor
	iconFrame.ZIndex = 13
	iconFrame.Parent = card

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 8)
	iconCorner.Parent = iconFrame

	-- Item name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.Size = UDim2.new(1, -4, 0, 20)
	nameLabel.Position = UDim2.new(0, 2, 0, 52)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = itemData.name or "???"
	nameLabel.TextColor3 = COLORS.textPrimary
	nameLabel.TextSize = 9
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextWrapped = true
	nameLabel.ZIndex = 13
	nameLabel.Parent = card

	-- Quantity badge
	if quantity and quantity > 1 then
		local qtyBadge = Instance.new("TextLabel")
		qtyBadge.Name = "Qty"
		qtyBadge.Size = UDim2.new(0, 22, 0, 16)
		qtyBadge.Position = UDim2.new(1, -4, 0, 2)
		qtyBadge.AnchorPoint = Vector2.new(1, 0)
		qtyBadge.BackgroundColor3 = COLORS.accentDark
		qtyBadge.Text = "x" .. quantity
		qtyBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
		qtyBadge.TextSize = 9
		qtyBadge.Font = Enum.Font.GothamBold
		qtyBadge.ZIndex = 14
		qtyBadge.Parent = card

		local qtyCorner = Instance.new("UICorner")
		qtyCorner.CornerRadius = UDim.new(0, 8)
		qtyCorner.Parent = qtyBadge
	end

	return card
end

-- Populate inventory grid
local function refreshInventory(category)
	-- Clear grid
	for _, child in ipairs(itemGrid:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	-- Request player data from server
	local data = GetPlayerDataRemote:InvokeServer()
	if not data or not data.inventory then
		return
	end

	local categoryKey = string.lower(category)
	if categoryKey == "decor" then
		categoryKey = "decorations"
	end

	local items = data.inventory[categoryKey] or {}
	local order = 0

	-- Stack identical items into one card. Seeds are stored as plain ID strings,
	-- everything else as tables.
	local stacks, stackOrder = {}, {}
	for _, itemEntry in ipairs(items) do
		if type(itemEntry) == "string" then
			local spaced = string.gsub(string.gsub(itemEntry, "Seed$", " Seed"), "(%l)(%u)", "%1 %2")
			itemEntry = { id = itemEntry, name = spaced, rarity = "Common" }
		end
		local key = tostring(itemEntry.id or itemEntry.species or itemEntry.name)
		if not stacks[key] then
			stacks[key] = { entry = itemEntry, count = 0 }
			table.insert(stackOrder, key)
		end
		stacks[key].count = stacks[key].count + (itemEntry.quantity or 1)
	end

	for _, key in ipairs(stackOrder) do
		local card = createItemCard(stacks[key].entry, stacks[key].count, order)
		card.Parent = itemGrid
		order = order + 1
	end
end

-- Tab switching
for _, tabName in ipairs(invTabs) do
	local tab = tabBar:FindFirstChild(tabName .. "Tab")
	if tab then
		tab.MouseButton1Click:Connect(function()
			activeTab = tabName
			-- Update tab visuals
			for _, otherTabName in ipairs(invTabs) do
				local otherTab = tabBar:FindFirstChild(otherTabName .. "Tab")
				if otherTab then
					otherTab.BackgroundColor3 = otherTabName == activeTab and COLORS.accent or COLORS.panel
					otherTab.TextColor3 = otherTabName == activeTab and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
				end
			end
			refreshInventory(activeTab)
		end)
	end
end

-- ===== COLLECTION BOOK PANEL =====
local collectionPanel = Instance.new("Frame")
collectionPanel.Name = "CollectionPanel"
collectionPanel.Size = UDim2.new(1, -20, 0.7, 0)
collectionPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
collectionPanel.AnchorPoint = Vector2.new(0.5, 0.5)
collectionPanel.BackgroundColor3 = COLORS.background
collectionPanel.Visible = false
collectionPanel.ZIndex = 10
collectionPanel.Parent = screenGui

local collCorner = Instance.new("UICorner")
collCorner.CornerRadius = UDim.new(0, 12)
collCorner.Parent = collectionPanel

local collStroke = Instance.new("UIStroke")
collStroke.Color = Color3.fromRGB(210, 200, 190)
collStroke.Thickness = 1.5
collStroke.Parent = collectionPanel

-- Collection title with overall progress
local collTitle = Instance.new("TextLabel")
collTitle.Name = "Title"
collTitle.Size = UDim2.new(1, -50, 0, 36)
collTitle.Position = UDim2.new(0, 10, 0, 4)
collTitle.BackgroundTransparency = 1
collTitle.Text = "Collection Book"
collTitle.TextColor3 = COLORS.textPrimary
collTitle.TextSize = 18
collTitle.Font = Enum.Font.GothamBold
collTitle.TextXAlignment = Enum.TextXAlignment.Left
collTitle.ZIndex = 11
collTitle.Parent = collectionPanel

local collClose = Instance.new("TextButton")
collClose.Name = "Close"
collClose.Size = UDim2.new(0, 36, 0, 36)
collClose.Position = UDim2.new(1, -42, 0, 4)
collClose.BackgroundColor3 = COLORS.danger
collClose.Text = "X"
collClose.TextColor3 = Color3.fromRGB(255, 255, 255)
collClose.TextSize = 16
collClose.Font = Enum.Font.GothamBold
collClose.ZIndex = 11
collClose.Parent = collectionPanel

local collCloseCorner = Instance.new("UICorner")
collCloseCorner.CornerRadius = UDim.new(0, 18)
collCloseCorner.Parent = collClose

-- Overall progress bar
local overallProgressBg = Instance.new("Frame")
overallProgressBg.Name = "OverallProgress"
overallProgressBg.Size = UDim2.new(1, -20, 0, 16)
overallProgressBg.Position = UDim2.new(0, 10, 0, 42)
overallProgressBg.BackgroundColor3 = COLORS.progressBg
overallProgressBg.ZIndex = 11
overallProgressBg.Parent = collectionPanel

local overallProgCorner = Instance.new("UICorner")
overallProgCorner.CornerRadius = UDim.new(0, 8)
overallProgCorner.Parent = overallProgressBg

local overallProgressFill = Instance.new("Frame")
overallProgressFill.Name = "Fill"
overallProgressFill.Size = UDim2.new(0, 0, 1, 0)
overallProgressFill.BackgroundColor3 = COLORS.accent
overallProgressFill.ZIndex = 12
overallProgressFill.Parent = overallProgressBg

local overallFillCorner = Instance.new("UICorner")
overallFillCorner.CornerRadius = UDim.new(0, 8)
overallFillCorner.Parent = overallProgressFill

local overallProgressText = Instance.new("TextLabel")
overallProgressText.Name = "ProgressText"
overallProgressText.Size = UDim2.new(1, 0, 1, 0)
overallProgressText.BackgroundTransparency = 1
overallProgressText.Text = "0 / 0 discovered"
overallProgressText.TextColor3 = COLORS.textPrimary
overallProgressText.TextSize = 10
overallProgressText.Font = Enum.Font.GothamBold
overallProgressText.ZIndex = 13
overallProgressText.Parent = overallProgressBg

-- Collection page tabs
local collTabBar = Instance.new("ScrollingFrame")
collTabBar.Name = "PageTabs"
collTabBar.Size = UDim2.new(1, -20, 0, 44)
collTabBar.Position = UDim2.new(0, 10, 0, 64)
collTabBar.BackgroundTransparency = 1
collTabBar.ScrollBarThickness = 0
collTabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
collTabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
collTabBar.ScrollingDirection = Enum.ScrollingDirection.X
collTabBar.ZIndex = 11
collTabBar.Parent = collectionPanel

local collTabLayout = Instance.new("UIListLayout")
collTabLayout.FillDirection = Enum.FillDirection.Horizontal
collTabLayout.Padding = UDim.new(0, 4)
collTabLayout.Parent = collTabBar

-- Three pages. The server sends what is on each, so nothing is hard-coded here.
local COLLECTION_PAGES = {
	{ id = "flowers", name = "Flowers" },
	{ id = "cats", name = "Cats" },
	{ id = "butterflies", name = "Butterflies" },
	{ id = "journal", name = "Journal" },
}
local JournalPages = require(ReplicatedStorage:WaitForChild("JournalPages"))
local activeCollectionPage = "flowers"
local collectionTabs = {}
collTabLayout.SortOrder = Enum.SortOrder.LayoutOrder

for i, page in ipairs(COLLECTION_PAGES) do
	local pageTab = Instance.new("TextButton")
	pageTab.Name = page.id
	pageTab.LayoutOrder = i
	pageTab.Size = UDim2.new(0, 96, 0, 40)
	pageTab.BackgroundColor3 = i == 1 and COLORS.accent or COLORS.panel
	pageTab.Text = page.name
	pageTab.TextColor3 = i == 1 and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
	pageTab.TextSize = 11
	pageTab.Font = Enum.Font.GothamBold
	pageTab.ZIndex = 12
	pageTab.Parent = collTabBar
	collectionTabs[page.id] = pageTab

	local pageTabCorner = Instance.new("UICorner")
	pageTabCorner.CornerRadius = UDim.new(0, 6)
	pageTabCorner.Parent = pageTab
end

-- Collection items grid
local collGrid = Instance.new("ScrollingFrame")
collGrid.Name = "CollectionGrid"
collGrid.Size = UDim2.new(1, -20, 1, -124)
collGrid.Position = UDim2.new(0, 10, 0, 114)
collGrid.BackgroundTransparency = 1
collGrid.ScrollBarThickness = 3
collGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
collGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
collGrid.ZIndex = 11
collGrid.Parent = collectionPanel

local collGridLayout = Instance.new("UIGridLayout")
collGridLayout.CellSize = UDim2.new(0, 72, 0, 90)
collGridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
collGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
collGridLayout.Parent = collGrid

-- The journal: pages dug up in the garden, read here. A list rather than a
-- grid, parchment cards with the text, and the pages not yet found shown
-- as a line each so the player can see how much of the story is left.
local journalList = Instance.new("ScrollingFrame")
journalList.Name = "JournalList"
journalList.Size = UDim2.new(1, -20, 1, -110)
journalList.Position = UDim2.new(0, 10, 0, 100)
journalList.BackgroundTransparency = 1
journalList.ScrollBarThickness = 3
journalList.CanvasSize = UDim2.new(0, 0, 0, 0)
journalList.AutomaticCanvasSize = Enum.AutomaticSize.Y
journalList.Visible = false
journalList.ZIndex = 11
journalList.Parent = collectionPanel
local journalLayout = Instance.new("UIListLayout")
journalLayout.Padding = UDim.new(0, 6)
journalLayout.SortOrder = Enum.SortOrder.LayoutOrder
journalLayout.Parent = journalList

local PARCHMENT = Color3.fromRGB(250, 240, 220)
local INK = Color3.fromRGB(96, 76, 60)
local FADED = Color3.fromRGB(176, 160, 146)

local function journalCard(index, page, found)
	local card = Instance.new("Frame")
	card.Name = "Page" .. index
	card.LayoutOrder = index
	card.Size = UDim2.new(1, -6, 0, found and 20 or 30)
	card.AutomaticSize = found and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
	card.BackgroundColor3 = found and PARCHMENT or COLORS.panel
	card.BackgroundTransparency = found and 0 or 0.4
	card.ZIndex = 12
	card.Parent = journalList
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = card
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 14)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 12
	title.TextColor3 = found and INK or FADED
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = found and page.title or ("Page " .. index .. ", still in the ground somewhere")
	title.ZIndex = 13
	title.Parent = card
	if found then
		local body = Instance.new("TextLabel")
		body.Position = UDim2.fromOffset(0, 18)
		body.Size = UDim2.new(1, 0, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.Y
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.Gotham
		body.TextSize = 12
		body.TextColor3 = INK
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.LineHeight = 1.15
		body.Text = page.text
		body.ZIndex = 13
		body.Parent = card
	end
	return card
end

local function refreshJournal(found)
	for _, child in ipairs(journalList:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local total = JournalPages.Count()
	if (found or 0) == 0 then
		local empty = journalCard(1, nil, false)
		empty.Name = "Empty"
		local label = empty:FindFirstChildOfClass("TextLabel")
		label.Text = "Nothing found yet. Pages turn up in the dirt when you harvest."
	end
	for index = 1, total do
		if index <= (found or 0) or (found or 0) > 0 then
			journalCard(index, JournalPages.Get(index), index <= (found or 0))
		end
	end
end

-- Helper: create a collection item card (discovered or silhouette)
local function createCollectionCard(itemData, isDiscovered, layoutOrder)
	local card = Instance.new("Frame")
	card.Name = "Coll_" .. (itemData.id or "unknown")
	card.BackgroundColor3 = isDiscovered and COLORS.panel or Color3.fromRGB(220, 215, 210)
	card.LayoutOrder = layoutOrder
	card.ZIndex = 12

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	if isDiscovered then
		local rarityColor = RARITY_COLORS[itemData.rarity] or RARITY_COLORS.Common
		local cardStroke = Instance.new("UIStroke")
		cardStroke.Color = rarityColor
		cardStroke.Thickness = 2
		cardStroke.Parent = card

		-- The real model, so the book reads as a shelf of things rather than squares
		local iconFrame = MeshPreview.New(activeCollectionPage, itemData.id, { color = itemData.color or rarityColor })
		iconFrame.Size = UDim2.new(0, 46, 0, 46)
		iconFrame.Position = UDim2.new(0.5, 0, 0, 5)
		iconFrame.AnchorPoint = Vector2.new(0.5, 0)
		iconFrame.ZIndex = 13
		iconFrame.Parent = card

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -4, 0, 20)
		nameLabel.Position = UDim2.new(0, 2, 0, 52)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = itemData.name
		nameLabel.TextColor3 = COLORS.textPrimary
		nameLabel.TextSize = 9
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextWrapped = true
		nameLabel.ZIndex = 13
		nameLabel.Parent = card

		local rarityLabel = Instance.new("TextLabel")
		rarityLabel.Size = UDim2.new(1, 0, 0, 12)
		rarityLabel.Position = UDim2.new(0, 0, 0, 72)
		rarityLabel.BackgroundTransparency = 1
		rarityLabel.Text = itemData.rarity
		rarityLabel.TextColor3 = rarityColor
		rarityLabel.TextSize = 8
		rarityLabel.Font = Enum.Font.Gotham
		rarityLabel.ZIndex = 13
		rarityLabel.Parent = card
	else
		-- Undiscovered silhouette
		-- Its true shape, blacked out, so the shape itself is a clue
		local silhouette = MeshPreview.Silhouette(activeCollectionPage, itemData.id)
		silhouette.Size = UDim2.new(0, 46, 0, 46)
		silhouette.Position = UDim2.new(0.5, 0, 0, 5)
		silhouette.AnchorPoint = Vector2.new(0.5, 0)
		silhouette.ZIndex = 13
		silhouette.Parent = card

		local unknownLabel = Instance.new("TextLabel")
		unknownLabel.Size = UDim2.new(1, 0, 0, 20)
		unknownLabel.Position = UDim2.new(0, 0, 0, 52)
		unknownLabel.BackgroundTransparency = 1
		unknownLabel.Text = "???"
		unknownLabel.TextColor3 = Color3.fromRGB(160, 155, 150)
		unknownLabel.TextSize = 11
		unknownLabel.Font = Enum.Font.GothamBold
		unknownLabel.ZIndex = 13
		unknownLabel.Parent = card
	end

	-- Tapping any card opens the shared species card, which describes the
	-- species, what draws it and what it is worth
	local page = activeCollectionPage
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Size = UDim2.new(1, 0, 1, 0)
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.ZIndex = 15
	tap.Parent = card
	tap.MouseButton1Click:Connect(function()
		if _G.CatBloomSpeciesCard and itemData.id then
			_G.CatBloomSpeciesCard.Show(page, itemData.id)
		end
	end)

	return card
end

-- ===== PANEL MANAGEMENT =====
local panels = {
	Inventory = inventoryPanel,
	Collection = collectionPanel,
}

local function closeAllPanels()
	for _, panel in pairs(panels) do
		panel.Visible = false
	end
	activePanel = nil
end

local function togglePanel(panelName)
	if activePanel == panelName and panels[panelName] and panels[panelName].Visible then
		closeAllPanels()
	else
		closeAllPanels()
		local panel = panels[panelName]
		if panel then
			panel.Visible = true
			activePanel = panelName
			if panelName == "Inventory" then
				refreshInventory(activeTab)
			end
		end
	end
end

-- Fill the collection book from the server's record of what has been discovered
local function refreshCollection()
	for id, tab in pairs(collectionTabs) do
		local active = id == activeCollectionPage
		tab.BackgroundColor3 = active and COLORS.accent or COLORS.panel
		tab.TextColor3 = active and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
	end
	local remote = Remotes:FindFirstChild("GetCollectionBook")
	if not remote then
		return
	end
	local ok, book = pcall(function()
		return remote:InvokeServer()
	end)
	if not ok or type(book) ~= "table" or type(book.pages) ~= "table" then
		return
	end
	overallProgressText.Text = (book.discovered or 0) .. " / " .. (book.total or 0) .. " discovered"
	overallProgressFill.Size = UDim2.new((book.total or 0) > 0 and book.discovered / book.total or 0, 0, 1, 0)
	local journal = activeCollectionPage == "journal"
	journalList.Visible = journal
	collGrid.Visible = not journal
	if journal then
		overallProgressText.Text = (book.journalFound or 0) .. " / " .. JournalPages.Count() .. " pages found"
		overallProgressFill.Size = UDim2.new(math.clamp((book.journalFound or 0) / JournalPages.Count(), 0, 1), 0, 1, 0)
		refreshJournal(book.journalFound or 0)
		return
	end
	for _, child in ipairs(collGrid:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for order, entry in ipairs(book.pages[activeCollectionPage] or {}) do
		createCollectionCard(entry, entry.discovered == true, order).Parent = collGrid
	end
end

for id, tab in pairs(collectionTabs) do
	tab.MouseButton1Click:Connect(function()
		activeCollectionPage = id
		refreshCollection()
	end)
end

-- Connect bottom nav buttons
local invBtn = bottomBar:FindFirstChild("InventoryBtn")
if invBtn then
	invBtn.MouseButton1Click:Connect(function()
		togglePanel("Inventory")
	end)
end

local collBtn = bottomBar:FindFirstChild("CollectionBtn")
if collBtn then
	collBtn.MouseButton1Click:Connect(function()
		togglePanel("Collection")
		if activePanel == "Collection" then
			task.spawn(refreshCollection)
		end
		local tutorialRemote = Remotes:FindFirstChild("TutorialAction")
		if tutorialRemote then
			tutorialRemote:FireServer("opened_collection_book")
		end
	end)
end

-- The rest of the dock opens panels owned by other scripts
local function openPanel(dockName, globalName)
	closeAllPanels()
	local dock = _G.CatBloomDock
	if dock and dock[dockName] then
		dock[dockName]()
	elseif globalName and _G[globalName] then
		_G[globalName]()
	end
end

local function wireDock(buttonName, callback)
	local button = bottomBar:FindFirstChild(buttonName)
	if button then
		button.MouseButton1Click:Connect(callback)
	end
end

-- "More" menu: everything that used to be a loose button on the screen
local moreItems = {
	{ text = "📅  Daily gift", dock = "DailyGift" },
	{ text = "🏆  Leaderboard", dock = "Leaderboard" },
	{ text = "⭐  Achievements", dock = "Achievements" },
	{ text = "🏷  Titles", dock = "Titles" },
	{ text = "🏛  Visit museums", dock = "VisitMuseums" },
	{ text = "🐱  My cats", dock = "Cats" },
	{ text = "🪑  Decorate", dock = "Decorate" },
	{ text = "🔧  Tools", dock = "Tools" },
	{ text = "🎁  Codes", dock = "Codes" },
	{ text = "👥  Friends", global = "ToggleFriendActivity" },
	{ text = "⚙  Settings", global = "ToggleSettings" },
}

-- A scrolling list rather than a plain frame. At nine rows the menu is 372
-- pixels tall, which runs off the top of a phone held in landscape, so it is
-- capped to the room above the dock and scrolls if the rows do not fit.
local moreMenu = Instance.new("ScrollingFrame")
moreMenu.Name = "MoreMenu"
moreMenu.AnchorPoint = Vector2.new(0.5, 1)
moreMenu.Position = UDim2.new(0.5, 96, 1, -78)
moreMenu.Size = UDim2.new(0, 190, 0, #moreItems * 40 + 12)
moreMenu.BackgroundColor3 = COLORS.panel
moreMenu.BackgroundTransparency = 0.04
moreMenu.BorderSizePixel = 0
moreMenu.CanvasSize = UDim2.new(0, 0, 0, 0)
moreMenu.AutomaticCanvasSize = Enum.AutomaticSize.Y
moreMenu.ScrollingDirection = Enum.ScrollingDirection.Y
moreMenu.ScrollBarThickness = 3
moreMenu.ScrollBarImageColor3 = COLORS.textSecondary
moreMenu.Visible = false
moreMenu.ZIndex = 20
moreMenu.Parent = screenGui

local function fitMoreMenu()
	-- Measured against the ScreenGui rather than the camera. This one keeps
	-- the top bar inset, so its space is about 36 shorter than the viewport,
	-- and sizing from the viewport put the first row off the top of a phone.
	local space = screenGui.AbsoluteSize.Y
	if space <= 0 then
		return
	end
	-- The menu's bottom sits 78 above the bottom edge. Leave 16 above it.
	local room = math.max(120, space - 78 - 16)
	moreMenu.Size = UDim2.new(0, 190, 0, math.min(#moreItems * 46 + 12, room))
end
fitMoreMenu()
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitMoreMenu)

local moreCorner = Instance.new("UICorner")
moreCorner.CornerRadius = UDim.new(0, 14)
moreCorner.Parent = moreMenu

local morePadding = Instance.new("UIPadding")
morePadding.PaddingTop = UDim.new(0, 6)
morePadding.PaddingLeft = UDim.new(0, 6)
morePadding.PaddingRight = UDim.new(0, 6)
morePadding.Parent = moreMenu

local moreLayout = Instance.new("UIListLayout")
moreLayout.Padding = UDim.new(0, 2)
moreLayout.SortOrder = Enum.SortOrder.LayoutOrder
moreLayout.Parent = moreMenu

for order, item in ipairs(moreItems) do
	local row = Instance.new("TextButton")
	row.Name = "Row" .. order
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.background
	row.BackgroundTransparency = 0.3
	row.Text = item.text
	row.TextColor3 = COLORS.textPrimary
	row.TextSize = 14
	row.Font = Enum.Font.GothamMedium
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.ZIndex = 21
	row.Parent = moreMenu
	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 10)
	rowCorner.Parent = row
	local rowPadding = Instance.new("UIPadding")
	rowPadding.PaddingLeft = UDim.new(0, 10)
	rowPadding.Parent = row
	row.MouseButton1Click:Connect(function()
		moreMenu.Visible = false
		openPanel(item.dock, item.global)
	end)
end

wireDock("MuseumBtn", function()
	moreMenu.Visible = false
	openPanel("Museum", "OpenMuseum")
end)
wireDock("QuestsBtn", function()
	moreMenu.Visible = false
	openPanel("Quests")
end)
wireDock("ShopBtn", function()
	moreMenu.Visible = false
	openPanel("Shop", "OpenShop")
end)
wireDock("SettingsBtn", function()
	moreMenu.Visible = not moreMenu.Visible
end)

-- Close buttons
invClose.MouseButton1Click:Connect(function()
	closeAllPanels()
end)

collClose.MouseButton1Click:Connect(function()
	closeAllPanels()
end)

-- ===== CURRENCY UPDATES =====

-- A number that pops. Petals earned count up over half a second while the
-- label swells and settles, and a "+N" floats off the pill, so a harvest is
-- felt at the top of the screen as well as in the garden. A number going down
-- (a purchase) changes quietly, because spending is not the moment to cheer.
local shownPetals = nil
local countToken = 0
local function popLabel(label, size)
	TweenService:Create(label, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextSize = size * 1.45 }):Play()
	task.delay(0.1, function()
		TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = size }):Play()
	end)
end
local function floatGain(frame, amount, color)
	local float = Instance.new("TextLabel")
	float.Name = "Gain"
	float.AnchorPoint = Vector2.new(0.5, 1)
	float.Position = UDim2.new(0.5, 0, 0, -2)
	float.Size = UDim2.fromOffset(90, 22)
	float.BackgroundTransparency = 1
	float.Font = Enum.Font.FredokaOne
	float.TextSize = 16
	float.TextColor3 = color
	float.TextStrokeTransparency = 0.6
	float.Text = "+" .. tostring(amount)
	float.ZIndex = 20
	float.Parent = frame
	TweenService:Create(float, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, -34), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		float:Destroy()
	end)
end
local function showPetals(amount)
	amount = math.floor(tonumber(amount) or 0)
	local from = shownPetals
	shownPetals = amount
	if from == nil or amount <= from then
		petalsLabel.Text = tostring(amount)
		return
	end
	local gain = amount - from
	countToken = countToken + 1
	local token = countToken
	floatGain(petalsFrame, gain, COLORS.accentDark)
	popLabel(petalsLabel, 14)
	task.spawn(function()
		local t0 = os.clock()
		local duration = math.clamp(0.25 + gain / 400, 0.3, 0.8)
		while os.clock() - t0 < duration do
			if countToken ~= token then
				return
			end
			local k = (os.clock() - t0) / duration
			k = 1 - (1 - k) * (1 - k)
			petalsLabel.Text = tostring(math.floor(from + gain * k + 0.5))
			task.wait()
		end
		if countToken == token then
			petalsLabel.Text = tostring(amount)
		end
	end)
end

CurrencyUpdateRemote.OnClientEvent:Connect(function(data)
	if data.petals then
		showPetals(data.petals)
	end
	if data.dewdrops then
		local before = tonumber(dewdropsLabel.Text) or 0
		dewdropsLabel.Text = tostring(data.dewdrops)
		if (tonumber(data.dewdrops) or 0) > before and before > 0 then
			floatGain(dewdropsFrame, (tonumber(data.dewdrops) or 0) - before, COLORS.textPrimary)
			popLabel(dewdropsLabel, 14)
		end
	end
	if data.level then
		local rebirthTier = SharedTypes.GetRebirthTier(data.rebirthCount or 0)
		local tierText = rebirthTier ~= "None" and (" [" .. rebirthTier .. "]") or ""
		levelLabel.Text = "Lv. " .. data.level .. tierText
	end
end)

-- ===== WEATHER UPDATES =====
WeatherSyncRemote.OnClientEvent:Connect(function(data)
	if data.weather then
		weatherLabel.Text = data.weather
	end
end)

-- ===== NOTIFICATION SYSTEM =====
local NotifyRemote = Remotes:WaitForChild("NotifyPlayer")
NotifyRemote.OnClientEvent:Connect(function(data)
	local notif = Instance.new("Frame")
	notif.Size = UDim2.new(0, 280, 0, 50)
	notif.Position = UDim2.new(0.5, 0, 0, -60)
	notif.AnchorPoint = Vector2.new(0.5, 0)
	notif.BackgroundColor3 = data.color or COLORS.accent
	notif.ZIndex = 100
	notif.Parent = screenGui

	local nCorner = Instance.new("UICorner")
	nCorner.CornerRadius = UDim.new(0, 10)
	nCorner.Parent = notif

	local nText = Instance.new("TextLabel")
	nText.Size = UDim2.new(1, -20, 1, 0)
	nText.Position = UDim2.new(0, 10, 0, 0)
	nText.BackgroundTransparency = 1
	nText.Text = data.message or ""
	nText.TextColor3 = Color3.fromRGB(255, 255, 255)
	nText.TextSize = 13
	nText.Font = Enum.Font.GothamBold
	nText.TextWrapped = true
	nText.ZIndex = 101
	nText.Parent = notif

	TweenService:Create(notif, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 0, 10)
	}):Play()

	task.delay(3, function()
		TweenService:Create(notif, TweenInfo.new(0.3), {
			Position = UDim2.new(0.5, 0, 0, -60)
		}):Play()
		task.wait(0.4)
		if notif and notif.Parent then
			notif:Destroy()
		end
	end)
end)

-- Initial data fetch
task.spawn(function()
	task.wait(2)
	local data = GetPlayerDataRemote:InvokeServer()
	if data then
		if data.currency then
			petalsLabel.Text = tostring(data.currency.petals or 0)
			shownPetals = math.floor(tonumber(data.currency.petals) or 0)
			dewdropsLabel.Text = tostring(data.currency.dewdrops or 0)
		end
		if data.garden then
			local rebirthCount = data.rebirth and data.rebirth.count or 0
			local rebirthTier = SharedTypes.GetRebirthTier(rebirthCount)
			local tierText = rebirthTier ~= "None" and (" [" .. rebirthTier .. "]") or ""
			levelLabel.Text = "Lv. " .. (data.garden.level or 1) .. tierText
		end
	end

	local weatherData = GetWeatherRemote:InvokeServer()
	if weatherData then
		weatherLabel.Text = weatherData.weather or "Sunny"
	end
end)
