-- CodesUI.client.lua (StarterPlayerScripts)
-- Code redemption interface for Wildbloom
-- Simple text input, redeem button, result display

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RedeemCodeRemote = Remotes:WaitForChild("RedeemCode")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	placeholder = Color3.fromRGB(180, 175, 165),
	inputBorder = Color3.fromRGB(210, 200, 190),
	redeemButton = Color3.fromRGB(180, 220, 160),
	redeemHover = Color3.fromRGB(160, 200, 140),
	successBg = Color3.fromRGB(220, 245, 210),
	successText = Color3.fromRGB(80, 160, 80),
	failBg = Color3.fromRGB(245, 220, 215),
	failText = Color3.fromRGB(180, 80, 80),
	stroke = Color3.fromRGB(210, 200, 190),
	giftIcon = Color3.fromRGB(230, 170, 200),
}

-- State
local panelOpen = false

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CodesGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Gift icon toggle button (small, sits in HUD area)
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "CodesToggle"
toggleButton.Size = UDim2.new(0, 40, 0, 40)
toggleButton.Position = UDim2.new(0, 70, 1, -120)
toggleButton.AnchorPoint = Vector2.new(0, 1)
toggleButton.BackgroundColor3 = COLORS.giftIcon
toggleButton.Text = "🎁"
toggleButton.TextSize = 20
toggleButton.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 20)
toggleCorner.Parent = toggleButton

-- Main panel (centered, compact)
local mainPanel = Instance.new("Frame")
mainPanel.Name = "CodesPanel"
mainPanel.Size = UDim2.new(0, 300, 0, 220)
mainPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
mainPanel.AnchorPoint = Vector2.new(0.5, 0.5)
mainPanel.BackgroundColor3 = COLORS.background
mainPanel.Visible = false
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = mainPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.stroke
panelStroke.Thickness = 1
panelStroke.Parent = mainPanel

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -50, 0, 36)
titleLabel.Position = UDim2.new(0, 15, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Redeem a Code"
titleLabel.TextColor3 = COLORS.text
titleLabel.TextSize = 16
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = mainPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 3)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textSecondary
closeBtn.TextSize = 16
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = mainPanel

closeBtn.MouseButton1Click:Connect(function()
	mainPanel.Visible = false
	panelOpen = false
end)

-- Input field background
local inputBg = Instance.new("Frame")
inputBg.Name = "InputBg"
inputBg.Size = UDim2.new(1, -30, 0, 40)
inputBg.Position = UDim2.new(0, 15, 0, 45)
inputBg.BackgroundColor3 = COLORS.panel
inputBg.Parent = mainPanel

local inputBgCorner = Instance.new("UICorner")
inputBgCorner.CornerRadius = UDim.new(0, 8)
inputBgCorner.Parent = inputBg

local inputBgStroke = Instance.new("UIStroke")
inputBgStroke.Color = COLORS.inputBorder
inputBgStroke.Thickness = 1
inputBgStroke.Parent = inputBg

-- Text input
local codeInput = Instance.new("TextBox")
codeInput.Name = "CodeInput"
codeInput.Size = UDim2.new(1, -16, 1, 0)
codeInput.Position = UDim2.new(0, 8, 0, 0)
codeInput.BackgroundTransparency = 1
codeInput.Text = ""
codeInput.PlaceholderText = "Enter code here..."
codeInput.PlaceholderColor3 = COLORS.placeholder
codeInput.TextColor3 = COLORS.text
codeInput.TextSize = 14
codeInput.Font = Enum.Font.Gotham
codeInput.TextXAlignment = Enum.TextXAlignment.Left
codeInput.ClearTextOnFocus = false
codeInput.Parent = inputBg

-- Redeem button
local redeemBtn = Instance.new("TextButton")
redeemBtn.Name = "RedeemBtn"
redeemBtn.Size = UDim2.new(1, -30, 0, 38)
redeemBtn.Position = UDim2.new(0, 15, 0, 95)
redeemBtn.BackgroundColor3 = COLORS.redeemButton
redeemBtn.Text = "Redeem"
redeemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
redeemBtn.TextSize = 15
redeemBtn.Font = Enum.Font.GothamBold
redeemBtn.Parent = mainPanel

local redeemCorner = Instance.new("UICorner")
redeemCorner.CornerRadius = UDim.new(0, 8)
redeemCorner.Parent = redeemBtn

-- Result display area
local resultFrame = Instance.new("Frame")
resultFrame.Name = "ResultFrame"
resultFrame.Size = UDim2.new(1, -30, 0, 70)
resultFrame.Position = UDim2.new(0, 15, 0, 142)
resultFrame.BackgroundColor3 = COLORS.panel
resultFrame.BackgroundTransparency = 1
resultFrame.Parent = mainPanel

local resultCorner = Instance.new("UICorner")
resultCorner.CornerRadius = UDim.new(0, 8)
resultCorner.Parent = resultFrame

local resultLabel = Instance.new("TextLabel")
resultLabel.Name = "ResultText"
resultLabel.Size = UDim2.new(1, -16, 1, 0)
resultLabel.Position = UDim2.new(0, 8, 0, 0)
resultLabel.BackgroundTransparency = 1
resultLabel.Text = ""
resultLabel.TextColor3 = COLORS.textSecondary
resultLabel.TextSize = 12
resultLabel.Font = Enum.Font.Gotham
resultLabel.TextWrapped = true
resultLabel.TextXAlignment = Enum.TextXAlignment.Center
resultLabel.TextYAlignment = Enum.TextYAlignment.Center
resultLabel.Parent = resultFrame

-- Show result with color
local function showResult(success, message, rewards)
	resultFrame.BackgroundTransparency = 0
	resultFrame.BackgroundColor3 = success and COLORS.successBg or COLORS.failBg
	resultLabel.TextColor3 = success and COLORS.successText or COLORS.failText

	local displayText = message or ""

	-- Show rewards if successful
	if success and rewards then
		local parts = { displayText }
		if rewards.petals and rewards.petals > 0 then
			table.insert(parts, "+" .. tostring(rewards.petals) .. " Petals")
		end
		if rewards.dewdrops and rewards.dewdrops > 0 then
			table.insert(parts, "+" .. tostring(rewards.dewdrops) .. " Dewdrops")
		end
		if rewards.seeds and #rewards.seeds > 0 then
			table.insert(parts, tostring(#rewards.seeds) .. " seed(s)")
		end
		if rewards.cosmetics and #rewards.cosmetics > 0 then
			table.insert(parts, tostring(#rewards.cosmetics) .. " cosmetic(s)")
		end
		if rewards.decorations and #rewards.decorations > 0 then
			table.insert(parts, tostring(#rewards.decorations) .. " decoration(s)")
		end
		displayText = table.concat(parts, "\n")
	end

	resultLabel.Text = displayText

	-- Auto-clear after 5 seconds
	task.delay(5, function()
		if resultLabel.Text == displayText then
			TweenService:Create(resultFrame, TweenInfo.new(0.3), {
				BackgroundTransparency = 1,
			}):Play()
			task.delay(0.3, function()
				resultLabel.Text = ""
			end)
		end
	end)
end

-- Handle redeem button click
local isRedeeming = false

local function attemptRedeem()
	if isRedeeming then
		return
	end

	local code = codeInput.Text
	if not code or code == "" then
		showResult(false, "Please enter a code.")
		return
	end

	isRedeeming = true
	redeemBtn.Text = "..."
	redeemBtn.Active = false

	local result = RedeemCodeRemote:InvokeServer(code)

	if result then
		showResult(result.success, result.message, result.rewards)
		if result.success then
			codeInput.Text = ""
		end
	else
		showResult(false, "Something went wrong. Please try again.")
	end

	redeemBtn.Text = "Redeem"
	redeemBtn.Active = true
	isRedeeming = false
end

redeemBtn.MouseButton1Click:Connect(attemptRedeem)

-- Also allow Enter key to submit
codeInput.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		attemptRedeem()
	end
end)

-- Toggle panel
-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Codes = function()
	dockEvent:Fire()
end
toggleButton.Visible = false
dockEvent.Event:Connect(function()
	panelOpen = not mainPanel.Visible
	mainPanel.Visible = panelOpen
	if panelOpen then
		-- Focus the input field
		task.defer(function()
			codeInput:CaptureFocus()
		end)
	end
end)

print("[Wildbloom] CodesUI initialized")
