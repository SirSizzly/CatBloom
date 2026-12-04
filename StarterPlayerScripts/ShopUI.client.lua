-- ShopUI.client.lua (StarterPlayerScripts)
-- Shop interface for seeds, cosmetics, decorations, game passes, and Dewdrops

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BuySeedRemote = Remotes:WaitForChild("BuySeed")
local BuyExchangeRemote = Remotes:WaitForChild("BuyExchange")
local BuyCosmeticRemote = Remotes:WaitForChild("BuyCosmetic")
local BuyDecorationRemote = Remotes:WaitForChild("BuyDecoration")
local GetShopInventoryRemote = Remotes:WaitForChild("GetShopInventory")

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ShopGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Main panel
local shopPanel = Instance.new("Frame")
shopPanel.Name = "ShopPanel"
shopPanel.Size = UDim2.new(1, -16, 0.75, 0)
shopPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
shopPanel.AnchorPoint = Vector2.new(0.5, 0.5)
shopPanel.BackgroundColor3 = COLORS.background
shopPanel.ZIndex = 10
shopPanel.Parent = screenGui

local sCorner = Instance.new("UICorner")
sCorner.CornerRadius = UDim.new(0, 12)
sCorner.Parent = shopPanel

local sStroke = Instance.new("UIStroke")
sStroke.Color = Color3.fromRGB(210, 200, 190)
sStroke.Thickness = 1.5
sStroke.Parent = shopPanel

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -50, 0, 36)
titleLabel.Position = UDim2.new(0, 12, 0, 6)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Shop"
titleLabel.TextColor3 = COLORS.textPrimary
titleLabel.TextSize = 20
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 11
titleLabel.Parent = shopPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 36, 0, 36)
closeBtn.Position = UDim2.new(1, -44, 0, 6)
closeBtn.BackgroundColor3 = COLORS.danger
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 16
closeBtn.Font = Enum.Font.GothamBold
closeBtn.ZIndex = 11
closeBtn.Parent = shopPanel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 18)
closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
	screenGui.Enabled = false
end)

-- Tab bar
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
-- 44 tall so a thumb can hit a tab. 62 by 40 against the 44 pixel target
-- is a compromise: eight tabs at 44 wide each would not fit a phone row,
-- and a tab is wider than it is tall so the miss is vertical.
tabBar.Size = UDim2.new(1, -24, 0, 44)
tabBar.Position = UDim2.new(0, 12, 0, 46)
tabBar.BackgroundTransparency = 1
tabBar.ZIndex = 11
tabBar.Parent = shopPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 4)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabBar

local shopTabs = { "Seeds", "Cosmetics", "Decor", "Passes", "Dewdrops", "Exchange", "Boosts", "CatSlots" }
local activeShopTab = "Seeds"

for tabOrder, tabName in ipairs(shopTabs) do
	local tab = Instance.new("TextButton")
	tab.Name = tabName .. "Tab"
	tab.Size = UDim2.new(0, 62, 0, 40)
	tab.BackgroundColor3 = tabName == activeShopTab and COLORS.accent or COLORS.panel
	tab.Text = tabName
	tab.TextColor3 = tabName == activeShopTab and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
	tab.TextSize = 10
	tab.Font = Enum.Font.GothamBold
	tab.ZIndex = 12
	tab.LayoutOrder = tabOrder
	tab.Parent = tabBar

	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = tab
end

-- Content scroll frame
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -24, 1, -108)
contentFrame.Position = UDim2.new(0, 12, 0, 96)
contentFrame.BackgroundTransparency = 1
contentFrame.ScrollBarThickness = 3
contentFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentFrame.ZIndex = 11
contentFrame.Parent = shopPanel

local contentLayout = Instance.new("UIGridLayout")
contentLayout.CellSize = UDim2.new(0, 90, 0, 120)
contentLayout.CellPadding = UDim2.new(0, 6, 0, 6)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = contentFrame

-- Helper: create a shop item card
local function createShopCard(itemData, layoutOrder, onBuy, previewCategory, bulk)
	local card = Instance.new("Frame")
	card.Name = "Shop_" .. (itemData.id or tostring(layoutOrder))
	card.BackgroundColor3 = COLORS.panel
	card.LayoutOrder = layoutOrder
	card.ZIndex = 12

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 8)
	cCorner.Parent = card

	local rarityColor = RARITY_COLORS[itemData.rarity] or RARITY_COLORS.Common
	local cStroke = Instance.new("UIStroke")
	cStroke.Color = rarityColor
	cStroke.Thickness = 1.5
	cStroke.Parent = card

	-- The thing itself, turning slowly, so nobody buys a mystery. A seed shows
	-- the flower it grows into.
	local previewId = itemData.id or ""
	if previewCategory == "flowers" then
		previewId = string.gsub(previewId, "Seed$", "")
	end
	local icon = MeshPreview.New(previewCategory, previewId, { color = itemData.color or rarityColor })
	icon.Size = UDim2.new(0, 48, 0, 48)
	icon.Position = UDim2.new(0.5, 0, 0, 3)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.ZIndex = 13
	icon.Parent = card

	-- Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -6, 0, 20)
	nameLabel.Position = UDim2.new(0, 3, 0, 50)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = itemData.name or "???"
	nameLabel.TextColor3 = COLORS.textPrimary
	nameLabel.TextSize = 9
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextWrapped = true
	nameLabel.ZIndex = 13
	nameLabel.Parent = card

	-- Price
	local priceText = ""
	if itemData.costPetals and itemData.costPetals > 0 then
		priceText = tostring(itemData.costPetals) .. " P"
	end
	if itemData.costDewdrops and itemData.costDewdrops > 0 then
		if priceText ~= "" then
			priceText = priceText .. " + "
		end
		priceText = priceText .. tostring(itemData.costDewdrops) .. " D"
	end
	if itemData.costRobux then
		priceText = "R$ " .. tostring(itemData.costRobux)
	end

	local priceLabel = Instance.new("TextLabel")
	priceLabel.Size = UDim2.new(1, 0, 0, 14)
	priceLabel.Position = UDim2.new(0, 0, 0, 72)
	priceLabel.BackgroundTransparency = 1
	priceLabel.Text = priceText
	priceLabel.TextColor3 = COLORS.accentDark
	priceLabel.TextSize = 10
	priceLabel.Font = Enum.Font.GothamBold
	priceLabel.ZIndex = 13
	priceLabel.Parent = card

	-- Buy button. 34 rather than the 44 pixel target, at James's call on
	-- December 3: a full size pair costs two rows of the grid, and 34 is
	-- most of the gain for a third of the cost.
	local buyBtn = Instance.new("TextButton")
	buyBtn.Name = "BuyBtn"
	buyBtn.Size = UDim2.new(1, -12, 0, 34)
	buyBtn.Position = UDim2.new(0, 6, 1, -40)
	buyBtn.BackgroundColor3 = itemData.owned and Color3.fromRGB(200, 195, 190) or COLORS.accent
	buyBtn.Text = itemData.owned and "Owned" or "Buy"
	buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyBtn.TextSize = 11
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.Active = not itemData.owned
	buyBtn.ZIndex = 13
	buyBtn.Parent = card

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = buyBtn

	local function wire(button, count, idle)
		button.MouseButton1Click:Connect(function()
			button.Active = false
			button.Text = "..."
			if onBuy then
				local success = onBuy(itemData, count)
				if success then
					button.Text = "Bought!"
					button.BackgroundColor3 = COLORS.completed
					-- Seeds can be bought again and again, so the button comes back
					if bulk then
						task.delay(0.9, function()
							button.Text = idle
							button.BackgroundColor3 = COLORS.accent
							button.Active = true
						end)
					end
				else
					button.Text = idle
					button.Active = true
				end
			end
		end)
	end

	if not itemData.owned then
		wire(buyBtn, 1, "Buy")
	end

	-- Seeds get a second row: five at once, for stocking a garden
	if bulk and itemData.costPetals then
		buyBtn.Position = UDim2.new(0, 6, 1, -78)
		local fiveBtn = Instance.new("TextButton")
		fiveBtn.Name = "BuyFiveBtn"
		fiveBtn.Size = UDim2.new(1, -12, 0, 34)
		fiveBtn.Position = UDim2.new(0, 6, 1, -40)
		fiveBtn.BackgroundColor3 = COLORS.accent
		fiveBtn.Text = "5 for " .. (itemData.costPetals * 5)
		fiveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		fiveBtn.TextSize = 10
		fiveBtn.Font = Enum.Font.GothamBold
		fiveBtn.ZIndex = 13
		fiveBtn.Parent = card
		local fCorner = Instance.new("UICorner")
		fCorner.CornerRadius = UDim.new(0, 6)
		fCorner.Parent = fiveBtn
		wire(fiveBtn, 5, "5 for " .. (itemData.costPetals * 5))
	end

	return card
end

------------------------------------------------------------------------
-- Dressing the pass, boost and Dewdrop cards
------------------------------------------------------------------------

-- These were a name, a line of small grey text and a button, with the whole
-- middle of the card left blank. Nothing to look at is nothing to want, so
-- each one now gets a coloured band with a glyph in it, which is also what
-- tells them apart at a glance when four sit in a row.
--
-- Matched on keywords rather than exact names, so renaming a pass in the
-- catalog does not quietly drop it back to a blank card.
local CARD_ART = {
	{ match = "expanded garden", glyph = "\u{1F331}", band = Color3.fromRGB(176, 214, 166) },
	{ match = "bountiful",       glyph = "\u{1F9FA}", band = Color3.fromRGB(240, 206, 140) },
	{ match = "museum",          glyph = "\u{1F3DB}", band = Color3.fromRGB(198, 186, 232) },
	{ match = "double luck",     glyph = "\u{1F340}", band = Color3.fromRGB(168, 212, 174) },
	{ match = "vip",             glyph = "\u{2B50}",  band = Color3.fromRGB(246, 212, 126), badge = "Best deal" },
	{ match = "auto harvest",    glyph = "\u{1F33E}", band = Color3.fromRGB(214, 220, 158) },
	{ match = "cat slot",        glyph = "\u{1F431}", band = Color3.fromRGB(240, 196, 196) },
	{ match = "golden hour",     glyph = "\u{1F31E}", band = Color3.fromRGB(248, 214, 142) },
	{ match = "sunshower",       glyph = "\u{1F327}", band = Color3.fromRGB(180, 208, 236) },
	{ match = "cat parade",      glyph = "\u{1F408}", band = Color3.fromRGB(238, 196, 206) },
	{ match = "butterfly",       glyph = "\u{1F98B}", band = Color3.fromRGB(198, 196, 236) },
	{ match = "rainbow",         glyph = "\u{1F308}", band = Color3.fromRGB(206, 214, 240) },
	-- Every Dewdrop pack is the same drop. There is no emoji that reads as a
	-- rain barrel: the two that looked closest turned out to be a roadworks
	-- sign and an oil drum, both of which rendered on the card before this.
	-- The band deepens with the size instead, and the badge does the selling.
	{ match = "5,000",           glyph = "\u{1F4A7}", band = Color3.fromRGB(126, 176, 220), badge = "Best value" },
	{ match = "1,000",           glyph = "\u{1F4A7}", band = Color3.fromRGB(152, 196, 230) },
	{ match = "dewdrop",         glyph = "\u{1F4A7}", band = Color3.fromRGB(186, 216, 238) },
	{ match = "seed pouch",      glyph = "\u{1F330}", band = Color3.fromRGB(214, 206, 170) },
	{ match = "rare seed",       glyph = "\u{2728}",  band = Color3.fromRGB(206, 198, 238) },
	{ match = "petal sack",      glyph = "\u{1F338}", band = Color3.fromRGB(244, 196, 212) },
	{ match = "petal pouch",     glyph = "\u{1F33A}", band = Color3.fromRGB(246, 204, 204) },
}
local CARD_ART_FALLBACK = { glyph = "\u{1F381}", band = Color3.fromRGB(222, 216, 206) }

local function artFor(name)
	local lower = string.lower(tostring(name or ""))
	for _, entry in ipairs(CARD_ART) do
		if string.find(lower, entry.match, 1, true) then
			return entry
		end
	end
	return CARD_ART_FALLBACK
end

-- Helper: create a game pass card
local function createPassCard(passInfo, layoutOrder, onBuy)
	local card = Instance.new("Frame")
	card.Name = "Pass_" .. (passInfo.name or tostring(layoutOrder))
	card.BackgroundColor3 = COLORS.panel
	card.LayoutOrder = layoutOrder
	card.ZIndex = 12

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 8)
	cCorner.Parent = card

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = COLORS.streakGold
	cStroke.Thickness = 1.5
	cStroke.Parent = card

	local art = artFor(passInfo.name)

	-- The band across the top. UICorner rounds all four, so a square patch
	-- across its bottom edge gives rounded top corners and a flat join.
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.Size = UDim2.new(1, 0, 0, 68)
	band.BackgroundColor3 = art.band
	band.BorderSizePixel = 0
	band.ZIndex = 12
	band.Parent = card
	local bandCorner = Instance.new("UICorner")
	bandCorner.CornerRadius = UDim.new(0, 8)
	bandCorner.Parent = band
	local bandFoot = Instance.new("Frame")
	bandFoot.Size = UDim2.new(1, 0, 0, 10)
	bandFoot.Position = UDim2.new(0, 0, 1, -10)
	bandFoot.BackgroundColor3 = art.band
	bandFoot.BorderSizePixel = 0
	bandFoot.ZIndex = 12
	bandFoot.Parent = band

	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.BackgroundTransparency = 1
	glyph.Text = art.glyph
	glyph.TextSize = 36
	glyph.Font = Enum.Font.GothamBold
	glyph.ZIndex = 13
	glyph.Parent = band

	-- Owned and best value both ride the same corner pill
	local badgeText = passInfo.owned and "Owned" or art.badge
	if badgeText then
		local badge = Instance.new("TextLabel")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -6, 0, 6)
		badge.Size = UDim2.fromOffset(62, 20)
		badge.BackgroundColor3 = passInfo.owned and COLORS.completed or Color3.fromRGB(96, 80, 68)
		badge.Text = badgeText
		badge.TextColor3 = passInfo.owned and COLORS.accentDark or Color3.fromRGB(255, 250, 240)
		badge.TextSize = 10
		badge.Font = Enum.Font.GothamBold
		badge.ZIndex = 14
		badge.Parent = card
		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(1, 0)
		badgeCorner.Parent = badge
	end

	-- Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -12, 0, 22)
	nameLabel.Position = UDim2.new(0, 6, 0, 74)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = passInfo.name or ""
	nameLabel.TextColor3 = COLORS.textPrimary
	nameLabel.TextSize = 13
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextWrapped = true
	nameLabel.ZIndex = 13
	nameLabel.Parent = card

	-- Description
	local descLabel = Instance.new("TextLabel")
	descLabel.Size = UDim2.new(1, -12, 0, 56)
	descLabel.Position = UDim2.new(0, 6, 0, 98)
	descLabel.BackgroundTransparency = 1
	descLabel.Text = passInfo.description or ""
	descLabel.TextColor3 = COLORS.textSecondary
	descLabel.TextSize = 11
	descLabel.Font = Enum.Font.Gotham
	descLabel.TextWrapped = true
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.ZIndex = 13
	descLabel.Parent = card

	-- Price / Owned. 44 tall, which is the size a thumb actually hits.
	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.new(1, -12, 0, 44)
	buyBtn.Position = UDim2.new(0, 6, 1, -50)
	buyBtn.BackgroundColor3 = passInfo.owned and COLORS.completed or COLORS.streakGold
	buyBtn.Text = passInfo.owned and "Owned"
		or (passInfo.costDewdrops and ("💧 " .. tostring(passInfo.costDewdrops)) or ("R$ " .. tostring(passInfo.robux or 0)))
	buyBtn.TextColor3 = passInfo.owned and COLORS.accentDark or Color3.fromRGB(255, 255, 255)
	buyBtn.TextSize = 14
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.ZIndex = 13
	buyBtn.Parent = card

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = buyBtn

	if onBuy and not passInfo.owned then
		-- Paid in Dewdrops, through our own remote
		buyBtn.MouseButton1Click:Connect(function()
			buyBtn.Active = false
			buyBtn.Text = "..."
			local ok = onBuy(passInfo)
			buyBtn.Text = ok and "Done!" or ("💧 " .. tostring(passInfo.costDewdrops))
			if ok then
				buyBtn.BackgroundColor3 = COLORS.completed
			end
			task.delay(1, function()
				buyBtn.Text = "💧 " .. tostring(passInfo.costDewdrops)
				buyBtn.BackgroundColor3 = COLORS.streakGold
				buyBtn.Active = true
			end)
		end)
	elseif not passInfo.owned and passInfo.gamePassId then
		buyBtn.MouseButton1Click:Connect(function()
			MarketplaceService:PromptGamePassPurchase(player, passInfo.gamePassId)
		end)
	elseif passInfo.productId then
		-- Dewdrop packs are developer products, which use a different prompt
		buyBtn.MouseButton1Click:Connect(function()
			MarketplaceService:PromptProductPurchase(player, passInfo.productId)
		end)
	end

	return card
end

-- Populate shop content
local function refreshShop(tabName)
	for _, child in ipairs(contentFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then
			child:Destroy()
		end
	end

	-- Adjust grid cell size per tab
	if tabName == "Passes" or tabName == "Dewdrops" or tabName == "Boosts" or tabName == "CatSlots" or tabName == "Exchange" then
		contentLayout.CellSize = UDim2.new(0, 164, 0, 212)
	elseif tabName == "Seeds" then
		contentLayout.CellSize = UDim2.new(0, 90, 0, 166)
	else
		contentLayout.CellSize = UDim2.new(0, 90, 0, 130)
	end

	local shopData = GetShopInventoryRemote:InvokeServer(tabName)
	if not shopData then
		return
	end

	for i, itemData in ipairs(shopData) do
		if tabName == "Seeds" then
			local card = createShopCard(itemData, i, function(item, count)
				local result = BuySeedRemote:InvokeServer(item.id, count or 1)
				return result and result.success
			end, "flowers", true)
			card.Parent = contentFrame
		elseif tabName == "Cosmetics" then
			local card = createShopCard(itemData, i, function(item)
				local result = BuyCosmeticRemote:InvokeServer(item.id)
				return result and result.success
			end)
			card.Parent = contentFrame
		elseif tabName == "Decor" then
			if i == 1 then
				-- A way straight from buying to placing, so nobody has to find
				-- the Decorate row under More on their own
				local go = Instance.new("TextButton")
				go.Name = "DecorateBtn"
				go.LayoutOrder = 0
				go.BackgroundColor3 = COLORS.accent
				go.Text = "🪑\nDecorate\nyour yard"
				go.TextColor3 = Color3.fromRGB(255, 255, 255)
				go.TextSize = 13
				go.Font = Enum.Font.FredokaOne
				go.ZIndex = 12
				go.Parent = contentFrame
				local goCorner = Instance.new("UICorner")
				goCorner.CornerRadius = UDim.new(0, 12)
				goCorner.Parent = go
				go.MouseButton1Click:Connect(function()
					screenGui.Enabled = false
					if _G.CatBloomDock and _G.CatBloomDock.Decorate then
						_G.CatBloomDock.Decorate()
					end
				end)
			end
			local card = createShopCard(itemData, i, function(item)
				local result = BuyDecorationRemote:InvokeServer(item.id)
				return result and result.success
			end, "decorations")
			card.Parent = contentFrame
		elseif tabName == "Passes" then
			local card = createPassCard(itemData, i)
			card.Parent = contentFrame
		elseif tabName == "Dewdrops" or tabName == "Boosts" or tabName == "CatSlots" then
			local card = createPassCard(itemData, i)
			card.Parent = contentFrame
		elseif tabName == "Exchange" then
			local card = createPassCard(itemData, i, function(item)
				local result = BuyExchangeRemote:InvokeServer(item.key)
				return result and result.success
			end)
			card.Parent = contentFrame
		end
	end
end

-- Tab switching
for _, tabName in ipairs(shopTabs) do
	local tab = tabBar:FindFirstChild(tabName .. "Tab")
	if tab then
		tab.MouseButton1Click:Connect(function()
			activeShopTab = tabName
			for _, otherName in ipairs(shopTabs) do
				local otherTab = tabBar:FindFirstChild(otherName .. "Tab")
				if otherTab then
					otherTab.BackgroundColor3 = otherName == activeShopTab and COLORS.accent or COLORS.panel
					otherTab.TextColor3 = otherName == activeShopTab and Color3.fromRGB(255, 255, 255) or COLORS.textSecondary
				end
			end
			refreshShop(activeShopTab)
		end)
	end
end

-- Public open function
function OpenShop()
	screenGui.Enabled = true
	refreshShop(activeShopTab)
end

_G.OpenShop = OpenShop
