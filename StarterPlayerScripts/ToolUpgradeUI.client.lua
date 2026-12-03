-- ToolUpgradeUI.client.lua (StarterPlayerScripts)
-- The three tools and what the next tier of each costs. Opened from More,
-- Tools, and from tapping the watering can pill, which is where somebody
-- notices they keep running out of water.
--
-- Three rows rather than a grid, because each row has to say what the tool is
-- worth now and what it would be worth next, and that does not fit a tile.
-- 600 by 300 so it draws at full size on a landscape phone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetToolUpgrades = Remotes:WaitForChild("GetToolUpgrades", 30)
local BuyToolUpgrade = Remotes:WaitForChild("BuyToolUpgrade", 30)
local ToolUpgradesUpdated = Remotes:WaitForChild("ToolUpgradesUpdated", 30)
if not (GetToolUpgrades and BuyToolUpgrade) then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local ROW = Color3.fromRGB(246, 236, 220)
local GREEN = Color3.fromRGB(168, 214, 170)
local GOLD = Color3.fromRGB(240, 204, 110)
local BLUE = Color3.fromRGB(150, 196, 226)

local ICONS = { can = "💧", net = "🦋", streak = "🌿" }

local gui = Instance.new("ScreenGui")
gui.Name = "ToolUpgradeGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui

local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.Text = ""
shade.ZIndex = 1
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "ToolCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.fromOffset(600, 300)
card.BackgroundColor3 = CREAM
card.ZIndex = 2
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 18)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.Color = GOLD
stroke.Thickness = 2.5
stroke.Parent = card
local scale = Instance.new("UIScale")
scale.Name = "ToolScale"
scale.Parent = card

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(18, 10)
title.Size = UDim2.new(1, -140, 0, 26)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextSize = 20
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Your tools"
title.ZIndex = 3
title.Parent = card

local purse = Instance.new("TextLabel")
purse.Name = "Purse"
purse.Position = UDim2.new(1, -130, 0, 14)
purse.Size = UDim2.fromOffset(70, 20)
purse.BackgroundTransparency = 1
purse.Font = Enum.Font.GothamBold
purse.TextSize = 13
purse.TextColor3 = BLUE
purse.TextXAlignment = Enum.TextXAlignment.Right
purse.Text = ""
purse.ZIndex = 3
purse.Parent = card

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Position = UDim2.new(1, -52, 0, 10)
closeButton.Size = UDim2.fromOffset(42, 26)
closeButton.BackgroundColor3 = ROW
closeButton.Text = "Close"
closeButton.TextColor3 = SOFT_TEXT
closeButton.TextSize = 12
closeButton.Font = Enum.Font.GothamMedium
closeButton.ZIndex = 3
closeButton.Parent = card
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeButton

local message = Instance.new("TextLabel")
message.Name = "Message"
message.Position = UDim2.fromOffset(18, 268)
message.Size = UDim2.new(1, -36, 0, 20)
message.BackgroundTransparency = 1
message.Font = Enum.Font.GothamMedium
message.TextSize = 12
message.TextColor3 = SOFT_TEXT
message.TextXAlignment = Enum.TextXAlignment.Left
message.Text = "Bought with Dewdrops, which you also earn by playing."
message.ZIndex = 3
message.Parent = card

local list = Instance.new("Frame")
list.Name = "Rows"
list.Position = UDim2.fromOffset(18, 46)
list.Size = UDim2.new(1, -36, 0, 214)
list.BackgroundTransparency = 1
list.ZIndex = 2
list.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local busy = false
local currentState

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------

local buy

local function clearRows()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

-- Four pips, one per tier, filled up to where the player is
local function pips(parent, tier, maxTier)
	local holder = Instance.new("Frame")
	holder.Name = "Pips"
	holder.Position = UDim2.fromOffset(0, 40)
	holder.Size = UDim2.fromOffset(maxTier * 18, 8)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 4
	holder.Parent = parent
	for index = 1, maxTier do
		local pip = Instance.new("Frame")
		pip.Size = UDim2.fromOffset(12, 8)
		pip.Position = UDim2.fromOffset((index - 1) * 18, 0)
		pip.BackgroundColor3 = index <= tier and GREEN or Color3.fromRGB(226, 216, 202)
		pip.BorderSizePixel = 0
		pip.ZIndex = 4
		pip.Parent = holder
		local pipCorner = Instance.new("UICorner")
		pipCorner.CornerRadius = UDim.new(1, 0)
		pipCorner.Parent = pip
	end
end

local function buildRow(track, order, canAfford)
	local row = Instance.new("Frame")
	row.Name = "Row_" .. track.id
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 66)
	row.BackgroundColor3 = ROW
	row.ZIndex = 3
	row.Parent = list
	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 12)
	rowCorner.Parent = row

	local icon = Instance.new("TextLabel")
	icon.Position = UDim2.fromOffset(12, 16)
	icon.Size = UDim2.fromOffset(34, 34)
	icon.BackgroundTransparency = 1
	icon.Text = ICONS[track.id] or "🔧"
	icon.TextSize = 24
	icon.ZIndex = 4
	icon.Parent = row

	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(54, 10)
	name.Size = UDim2.fromOffset(240, 20)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextSize = 14
	name.TextColor3 = TEXT
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = track.name
	name.ZIndex = 4
	name.Parent = row

	local blurb = Instance.new("TextLabel")
	blurb.Position = UDim2.fromOffset(54, 28)
	blurb.Size = UDim2.fromOffset(300, 16)
	blurb.BackgroundTransparency = 1
	blurb.Font = Enum.Font.Gotham
	blurb.TextSize = 11
	blurb.TextColor3 = SOFT_TEXT
	blurb.TextXAlignment = Enum.TextXAlignment.Left
	blurb.Text = track.blurb
	blurb.ZIndex = 4
	blurb.Parent = row

	local pipHolder = Instance.new("Frame")
	pipHolder.Position = UDim2.fromOffset(54, 0)
	pipHolder.Size = UDim2.fromOffset(track.maxTier * 18, 66)
	pipHolder.BackgroundTransparency = 1
	pipHolder.ZIndex = 4
	pipHolder.Parent = row
	pips(pipHolder, track.tier, track.maxTier)

	local now = Instance.new("TextLabel")
	now.Position = UDim2.fromOffset(322, 22)
	now.Size = UDim2.fromOffset(150, 22)
	now.BackgroundTransparency = 1
	now.Font = Enum.Font.GothamMedium
	now.TextSize = 13
	now.TextColor3 = TEXT
	now.TextXAlignment = Enum.TextXAlignment.Left
	local unit = (track.unit and track.unit ~= "") and (" " .. track.unit) or ""
	if track.next then
		now.Text = tostring(track.now) .. "  →  " .. tostring(track.next) .. unit
	else
		now.Text = tostring(track.now) .. unit
	end
	now.ZIndex = 4
	now.Parent = row

	local button = Instance.new("TextButton")
	button.Name = "BuyButton"
	button.Position = UDim2.new(1, -124, 0, 16)
	button.Size = UDim2.fromOffset(112, 34)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.ZIndex = 4
	button.Parent = row
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 10)
	buttonCorner.Parent = button

	if not track.cost then
		button.Text = "Best there is"
		button.BackgroundColor3 = Color3.fromRGB(232, 226, 214)
		button.TextColor3 = SOFT_TEXT
		button.AutoButtonColor = false
	elseif canAfford then
		button.Text = track.cost .. " Dewdrops"
		button.BackgroundColor3 = GOLD
		button.TextColor3 = TEXT
		button.Activated:Connect(function()
			buy(track.id)
		end)
	else
		button.Text = track.cost .. " Dewdrops"
		button.BackgroundColor3 = Color3.fromRGB(232, 226, 214)
		button.TextColor3 = SOFT_TEXT
		button.AutoButtonColor = false
	end

	return row
end

local function present(state)
	if type(state) ~= "table" or type(state.tracks) ~= "table" then
		return false
	end
	currentState = state
	clearRows()
	purse.Text = state.dewdrops .. " Dewdrops"
	for order, track in ipairs(state.tracks) do
		buildRow(track, order, track.cost ~= nil and state.dewdrops >= track.cost)
	end
	return true
end

buy = function(trackId)
	if busy then
		return
	end
	busy = true
	message.Text = "..."
	message.TextColor3 = SOFT_TEXT
	local ok, result = pcall(function()
		return BuyToolUpgrade:InvokeServer(trackId)
	end)
	busy = false

	if not ok or type(result) ~= "table" then
		message.Text = "That did not go through. Try again."
		return
	end
	if result.state then
		present(result.state)
	end
	if result.success then
		message.Text = (result.granted and result.granted.name or "It") .. " upgraded."
		message.TextColor3 = GREEN
	elseif result.message then
		message.Text = result.message
	end
end

------------------------------------------------------------------------
-- Getting on screen
------------------------------------------------------------------------

local function fitCard()
	local room = gui.AbsoluteSize
	if room.X < 10 or room.Y < 10 then
		return
	end
	scale.Scale = math.min(1, (room.X - 24) / 600, (room.Y - 24) / 300)
end

local function hide()
	gui.Enabled = false
end

closeButton.Activated:Connect(hide)
shade.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		hide()
	end
end)

local function open()
	message.Text = "Bought with Dewdrops, which you also earn by playing."
	message.TextColor3 = SOFT_TEXT
	local ok, state = pcall(function()
		return GetToolUpgrades:InvokeServer()
	end)
	if ok and present(state) then
		fitCard()
		gui.Enabled = true
	end
end

if ToolUpgradesUpdated then
	ToolUpgradesUpdated.OnClientEvent:Connect(function(state)
		if type(state) ~= "table" then
			return
		end
		if gui.Enabled then
			present(state)
		else
			currentState = state
		end
	end)
end

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCard)
fitCard()

_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Tools = open
