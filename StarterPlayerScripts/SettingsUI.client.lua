-- SettingsUI.client.lua (StarterPlayerScripts)
-- Player settings panel for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Colors
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	text = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	sliderTrack = Color3.fromRGB(220, 215, 205),
	sliderFill = Color3.fromRGB(180, 220, 160),
	sliderThumb = Color3.fromRGB(120, 180, 100),
	toggleOn = Color3.fromRGB(140, 200, 120),
	toggleOff = Color3.fromRGB(200, 195, 185),
	divider = Color3.fromRGB(235, 230, 220),
}

-- Settings state (loaded from player data)
local settings = {
	musicVolume = 80,
	sfxVolume = 80,
	language = "en",
	notificationsEnabled = true,
	tradeRequests = "Everyone",    -- Everyone, Friends Only, Nobody
	gardenVisitors = "Everyone",   -- Everyone, Friends Only, Nobody
	showFps = false,
}

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SettingsGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Settings panel
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPanel"
settingsPanel.Size = UDim2.new(0, 480, 0, 320)
settingsPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
settingsPanel.BackgroundColor3 = COLORS.background
settingsPanel.Visible = false
settingsPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = settingsPanel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(210, 200, 190)
panelStroke.Thickness = 1
panelStroke.Parent = settingsPanel

-- Header
local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -50, 0, 44)
header.Position = UDim2.new(0, 14, 0, 6)
header.BackgroundTransparency = 1
header.Text = "Settings"
header.TextColor3 = COLORS.text
header.TextSize = 18
header.Font = Enum.Font.GothamBold
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = settingsPanel

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 8)
closeBtn.BackgroundColor3 = COLORS.panel
closeBtn.Text = "X"
closeBtn.TextColor3 = COLORS.textSecondary
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = settingsPanel

local closeBtnCorner = Instance.new("UICorner")
closeBtnCorner.CornerRadius = UDim.new(0, 15)
closeBtnCorner.Parent = closeBtn

-- Scroll frame
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -20, 1, -50)
scrollFrame.Position = UDim2.new(0, 10, 0, 44)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 3
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = settingsPanel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 4)
layout.Parent = scrollFrame

-- Helper: create a section header
local function createSectionHeader(text, order)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 44)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = COLORS.accentDark
	label.TextSize = 13
	label.Font = Enum.Font.GothamBold
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	label.Parent = scrollFrame
	return label
end

-- Helper: create a slider row
local function createSlider(labelText, initialValue, order, onChange)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = scrollFrame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.4, 0, 0, 20)
	label.Position = UDim2.new(0, 0, 0, 4)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = COLORS.text
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.Size = UDim2.new(0, 40, 0, 20)
	valueLabel.Position = UDim2.new(1, -48, 0, 4)   -- Clear of the scroll bar
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = tostring(initialValue)
	valueLabel.TextColor3 = COLORS.textSecondary
	valueLabel.TextSize = 12
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = row

	-- Track background
	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.new(0, 0, 0, 30)
	track.BackgroundColor3 = COLORS.sliderTrack
	track.Parent = row

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0, 4)
	trackCorner.Parent = track

	-- Fill
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(initialValue / 100, 0, 1, 0)
	fill.BackgroundColor3 = COLORS.sliderFill
	fill.Parent = track

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill

	-- Thumb (draggable)
	local thumb = Instance.new("TextButton")
	thumb.Name = "Thumb"
	thumb.Size = UDim2.new(0, 40, 0, 40)
	thumb.Position = UDim2.new(initialValue / 100, -16, 0.5, 0)
	thumb.AnchorPoint = Vector2.new(0, 0.5)
	thumb.BackgroundTransparency = 1
	thumb.Text = ""
	thumb.Parent = track

	local thumbDot = Instance.new("Frame")
	thumbDot.Name = "Dot"
	thumbDot.Size = UDim2.new(0, 26, 0, 26)
	thumbDot.Position = UDim2.new(0.5, 0, 0.5, 0)
	thumbDot.AnchorPoint = Vector2.new(0.5, 0.5)
	thumbDot.BackgroundColor3 = COLORS.sliderThumb
	thumbDot.BorderSizePixel = 0
	thumbDot.Parent = thumb

	local thumbCorner = Instance.new("UICorner")
	thumbCorner.CornerRadius = UDim.new(0, 13)
	thumbCorner.Parent = thumbDot

	-- Drag handling
	local dragging = false

	thumb.MouseButton1Down:Connect(function()
		dragging = true
	end)

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			local relX = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			local value = math.floor(relX * 100)
			fill.Size = UDim2.new(relX, 0, 1, 0)
			thumb.Position = UDim2.new(relX, -9, 0.5, 0)
			valueLabel.Text = tostring(value)
			if onChange then
				onChange(value)
			end
		end
	end)

	game:GetService("UserInputService").InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local relX = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			local value = math.floor(relX * 100)
			fill.Size = UDim2.new(relX, 0, 1, 0)
			thumb.Position = UDim2.new(relX, -9, 0.5, 0)
			valueLabel.Text = tostring(value)
			if onChange then
				onChange(value)
			end
		end
	end)

	game:GetService("UserInputService").InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return row
end

-- Helper: create a toggle row
local function createToggle(labelText, initialValue, order, onChange)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = scrollFrame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -60, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = COLORS.text
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local toggleBg = Instance.new("TextButton")
	toggleBg.Size = UDim2.new(0, 56, 0, 40)
	toggleBg.Position = UDim2.new(1, -62, 0.5, 0)
	toggleBg.AnchorPoint = Vector2.new(0, 0.5)
	toggleBg.BackgroundColor3 = initialValue and COLORS.toggleOn or COLORS.toggleOff
	toggleBg.Text = ""
	toggleBg.Parent = row

	local toggleCorner = Instance.new("UICorner")
	toggleCorner.CornerRadius = UDim.new(0, 12)
	toggleCorner.Parent = toggleBg

	local toggleDot = Instance.new("Frame")
	toggleDot.Size = UDim2.new(0, 20, 0, 20)
	toggleDot.Position = initialValue and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
	toggleDot.AnchorPoint = Vector2.new(0, 0.5)
	toggleDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	toggleDot.Parent = toggleBg

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(0, 10)
	dotCorner.Parent = toggleDot

	local isOn = initialValue

	toggleBg.MouseButton1Click:Connect(function()
		isOn = not isOn
		toggleBg.BackgroundColor3 = isOn and COLORS.toggleOn or COLORS.toggleOff
		toggleDot.Position = isOn and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		if onChange then
			onChange(isOn)
		end
	end)

	return row
end

-- Helper: create a dropdown selector
local function createDropdown(labelText, options, initialValue, order, onChange)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = scrollFrame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.5, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = COLORS.text
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local currentIndex = 1
	for i, opt in ipairs(options) do
		if opt == initialValue then
			currentIndex = i
			break
		end
	end

	local selector = Instance.new("TextButton")
	selector.Size = UDim2.new(0.45, 0, 0, 44)
	selector.Position = UDim2.new(0.55, 0, 0.5, 0)
	selector.AnchorPoint = Vector2.new(0, 0.5)
	selector.BackgroundColor3 = COLORS.panel
	selector.Text = "< " .. options[currentIndex] .. " >"
	selector.TextColor3 = COLORS.text
	selector.TextSize = 12
	selector.Font = Enum.Font.GothamBold
	selector.Parent = row

	local selectorCorner = Instance.new("UICorner")
	selectorCorner.CornerRadius = UDim.new(0, 6)
	selectorCorner.Parent = selector

	selector.MouseButton1Click:Connect(function()
		currentIndex = currentIndex % #options + 1
		selector.Text = "< " .. options[currentIndex] .. " >"
		if onChange then
			onChange(options[currentIndex])
		end
	end)

	return row
end

-- Helper: create a divider
local function createDivider(order)
	local div = Instance.new("Frame")
	div.Size = UDim2.new(1, 0, 0, 1)
	div.BackgroundColor3 = COLORS.divider
	div.BorderSizePixel = 0
	div.LayoutOrder = order
	div.Parent = scrollFrame
	return div
end

-- Helper: create a button row
local function createButton(labelText, order, onClick)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 44)
	btn.BackgroundColor3 = COLORS.panel
	btn.Text = labelText
	btn.TextColor3 = COLORS.text
	btn.TextSize = 13
	btn.Font = Enum.Font.Gotham
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.LayoutOrder = order
	btn.Parent = scrollFrame

	local btnPad = Instance.new("UIPadding")
	btnPad.PaddingLeft = UDim.new(0, 10)
	btnPad.Parent = btn

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = btn

	-- Arrow indicator
	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -28, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = ">"
	arrow.TextColor3 = COLORS.textSecondary
	arrow.TextSize = 14
	arrow.Font = Enum.Font.GothamBold
	arrow.Parent = btn

	btn.MouseButton1Click:Connect(function()
		if onClick then
			onClick()
		end
	end)

	return btn
end

-- Save settings to player data
local function saveSettings()
	local updateRemote = Remotes:FindFirstChild("UpdateSettings")
	if updateRemote then
		updateRemote:FireServer(settings)
	end
end

-- Build the settings UI
local function buildSettingsUI()
	local order = 0

	-- Audio section
	createSectionHeader("Audio", order)
	order = order + 1

	createSlider("Music Volume", settings.musicVolume, order, function(value)
		settings.musicVolume = value
		-- Apply to SoundService
		local musicGroup = SoundService:FindFirstChild("Music")
		if musicGroup then
			musicGroup.Volume = value / 100
		end
		saveSettings()
	end)
	order = order + 1

	createSlider("Sound Effects", settings.sfxVolume, order, function(value)
		settings.sfxVolume = value
		local sfxGroup = SoundService:FindFirstChild("SFX")
		if sfxGroup then
			sfxGroup.Volume = value / 100
		end
		saveSettings()
	end)
	order = order + 1

	createDivider(order)
	order = order + 1

	-- Language section
	createSectionHeader("Language", order)
	order = order + 1

	local languages = { "English", "Espanol", "Portugues", "Francais", "Japanese", "Korean", "Chinese" }
	createDropdown("Language", languages, "English", order, function(value)
		local codeMap = {
			English = "en", Espanol = "es", Portugues = "pt",
			Francais = "fr", Japanese = "ja", Korean = "ko", Chinese = "zh-cn",
		}
		settings.language = codeMap[value] or "en"
		if _G.Localize then
			local LocalizationManager = ReplicatedStorage:FindFirstChild("LocalizationManager")
			if LocalizationManager then
				require(LocalizationManager).SetLocale(settings.language)
			end
		end
		saveSettings()
	end)
	order = order + 1

	createDivider(order)
	order = order + 1

	-- Social section
	createSectionHeader("Social", order)
	order = order + 1

	createToggle("Notifications", settings.notificationsEnabled, order, function(value)
		settings.notificationsEnabled = value
		saveSettings()
	end)
	order = order + 1

	createDropdown("Trade Requests", { "Everyone", "Friends Only", "Nobody" }, settings.tradeRequests, order, function(value)
		settings.tradeRequests = value
		saveSettings()
	end)
	order = order + 1

	createDropdown("Garden Visitors", { "Everyone", "Friends Only", "Nobody" }, settings.gardenVisitors, order, function(value)
		settings.gardenVisitors = value
		saveSettings()
	end)
	order = order + 1

	createDivider(order)
	order = order + 1

	-- Display section
	createSectionHeader("Display", order)
	order = order + 1

	createToggle("Show FPS", settings.showFps, order, function(value)
		settings.showFps = value
		-- Toggle FPS display
		local statsGui = game:GetService("CoreGui"):FindFirstChild("StatsGui")
		if value then
			game:GetService("Stats"):FindFirstChild("FramesPerSecond")
		end
		saveSettings()
	end)
	order = order + 1

	createDivider(order)
	order = order + 1

	-- Extras section
	createSectionHeader("Extras", order)
	order = order + 1

	createButton("Promo Codes", order, function()
		-- Open codes UI
		if _G.ToggleCodesUI then
			_G.ToggleCodesUI()
		end
	end)
	order = order + 1

	createButton("Credits", order, function()
		-- Show credits popup
		local creditsPopup = Instance.new("Frame")
		creditsPopup.Size = UDim2.new(0, 260, 0, 180)
		creditsPopup.Position = UDim2.new(0.5, 0, 0.5, 0)
		creditsPopup.AnchorPoint = Vector2.new(0.5, 0.5)
		creditsPopup.BackgroundColor3 = COLORS.background
		creditsPopup.Parent = screenGui

		local creditsCorner = Instance.new("UICorner")
		creditsCorner.CornerRadius = UDim.new(0, 12)
		creditsCorner.Parent = creditsPopup

		local creditsStroke = Instance.new("UIStroke")
		creditsStroke.Color = COLORS.accent
		creditsStroke.Thickness = 1
		creditsStroke.Parent = creditsPopup

		local creditsTitle = Instance.new("TextLabel")
		creditsTitle.Size = UDim2.new(1, 0, 0, 30)
		creditsTitle.BackgroundTransparency = 1
		creditsTitle.Text = "CatBloom"
		creditsTitle.TextColor3 = COLORS.accentDark
		creditsTitle.TextSize = 18
		creditsTitle.Font = Enum.Font.GothamBold
		creditsTitle.Parent = creditsPopup

		local creditsText = Instance.new("TextLabel")
		creditsText.Size = UDim2.new(1, -20, 0, 100)
		creditsText.Position = UDim2.new(0, 10, 0, 34)
		creditsText.BackgroundTransparency = 1
		creditsText.Text = "A cozy garden collector game.\nGrow flowers, attract cats and butterflies,\ncurate your museum, and trade with friends!\n\nThank you for playing!"
		creditsText.TextColor3 = COLORS.text
		creditsText.TextSize = 12
		creditsText.Font = Enum.Font.Gotham
		creditsText.TextWrapped = true
		creditsText.Parent = creditsPopup

		local creditsClose = Instance.new("TextButton")
		creditsClose.Size = UDim2.new(1, -20, 0, 30)
		creditsClose.Position = UDim2.new(0, 10, 1, -38)
		creditsClose.BackgroundColor3 = COLORS.accent
		creditsClose.Text = "Close"
		creditsClose.TextColor3 = Color3.fromRGB(255, 255, 255)
		creditsClose.TextSize = 13
		creditsClose.Font = Enum.Font.GothamBold
		creditsClose.Parent = creditsPopup

		local ccCorner = Instance.new("UICorner")
		ccCorner.CornerRadius = UDim.new(0, 6)
		ccCorner.Parent = creditsClose

		creditsClose.MouseButton1Click:Connect(function()
			creditsPopup:Destroy()
		end)
	end)
	order = order + 1
end

-- Close
closeBtn.MouseButton1Click:Connect(function()
	settingsPanel.Visible = false
end)

-- Load settings from player data on init
task.spawn(function()
	task.wait(3)
	local getDataRemote = Remotes:FindFirstChild("GetPlayerData")
	if getDataRemote then
		local data = getDataRemote:InvokeServer()
		if data and data.settings then
			for key, value in pairs(data.settings) do
				if settings[key] ~= nil then
					settings[key] = value
				end
			end
		end
	end

	buildSettingsUI()
end)

-- Public toggle
_G.ToggleSettings = function()
	settingsPanel.Visible = not settingsPanel.Visible
end
