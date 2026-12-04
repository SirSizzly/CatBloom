-- AccessibilityUI.client.lua (StarterPlayerScripts)
-- Accessibility settings panel for CatBloom
-- Colorblind modes, reduced motion, large text, high contrast

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetAccessibilityRemote = Remotes:WaitForChild("GetAccessibility")
local SetAccessibilityRemote = Remotes:WaitForChild("SetAccessibility")
local AccessibilitySyncRemote = Remotes:WaitForChild("AccessibilitySync")

-- Pastel color palette
local COLORS = {
	background = Color3.fromRGB(255, 248, 240),
	panel = Color3.fromRGB(255, 255, 255),
	accent = Color3.fromRGB(180, 220, 160),
	accentDark = Color3.fromRGB(120, 180, 100),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	toggleOn = Color3.fromRGB(140, 200, 120),
	toggleOff = Color3.fromRGB(200, 195, 185),
	dropdownBg = Color3.fromRGB(245, 240, 232),
	sectionBorder = Color3.fromRGB(220, 215, 205),
}

-- Local state
local currentSettings = {
	colorblindMode = "off",
	reducedMotion = false,
	largeText = false,
	highContrast = false,
}
local currentRarityColors = {}
local currentRarityShapes = {}

-- Rarity shape drawing data (simple polygon descriptions)
local SHAPE_POINTS = {
	Circle = "circle",
	Triangle = 3,
	Diamond = 4,
	Pentagon = 5,
	Star = 5, -- special handling
	Hexagon = 6,
}

local RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

------------------------------------------------------------
-- UI Construction
------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AccessibilityGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Main panel
local panel = Instance.new("Frame")
panel.Name = "AccessibilityPanel"
panel.Size = UDim2.new(0, 480, 0, 320)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = COLORS.background
panel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.sectionBorder
panelStroke.Thickness = 1
panelStroke.Parent = panel

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 44)
titleBar.BackgroundColor3 = COLORS.accent
titleBar.Parent = panel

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
titleLabel.Size = UDim2.new(1, -50, 1, 0)
titleLabel.Position = UDim2.new(0, 15, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Accessibility"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextSize = 18
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(0, 36, 0, 36)
closeBtn.Position = UDim2.new(1, -40, 0, 4)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

closeBtn.MouseButton1Click:Connect(function()
	screenGui.Enabled = false
end)

-- Scrolling content
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "Content"
scrollFrame.Size = UDim2.new(1, -20, 1, -54)
scrollFrame.Position = UDim2.new(0, 10, 0, 49)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.ScrollBarImageColor3 = COLORS.textSecondary
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = panel

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 10)
contentLayout.Parent = scrollFrame

------------------------------------------------------------
-- UI Helpers
------------------------------------------------------------

local function createSectionHeader(text, order)
	local header = Instance.new("TextLabel")
	header.Name = "Header_" .. text
	header.Size = UDim2.new(1, 0, 0, 28)
	header.BackgroundTransparency = 1
	header.Text = text
	header.TextColor3 = COLORS.textPrimary
	header.TextSize = 15
	header.Font = Enum.Font.GothamBold
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.LayoutOrder = order
	header.Parent = scrollFrame
	return header
end

local function createToggle(labelText, order, initialValue, onChange)
	local row = Instance.new("Frame")
	row.Name = "Toggle_" .. labelText
	row.Size = UDim2.new(1, 0, 0, 40)
	row.BackgroundColor3 = COLORS.panel
	row.LayoutOrder = order
	row.Parent = scrollFrame

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 8)
	rowCorner.Parent = row

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -70, 1, 0)
	label.Position = UDim2.new(0, 12, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = COLORS.textPrimary
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	-- Toggle track
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Size = UDim2.new(0, 56, 0, 32)
	track.Position = UDim2.new(1, -56, 0.5, 0)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.BackgroundColor3 = initialValue and COLORS.toggleOn or COLORS.toggleOff
	track.Parent = row

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0, 12)
	trackCorner.Parent = track

	-- Toggle knob
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.new(0, 20, 0, 20)
	knob.Position = initialValue and UDim2.new(1, -22, 0, 2) or UDim2.new(0, 2, 0, 2)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = track

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(0, 10)
	knobCorner.Parent = knob

	local isOn = initialValue

	-- Click handler on track
	local clickBtn = Instance.new("TextButton")
	clickBtn.Size = UDim2.new(1, 0, 1, 0)
	clickBtn.BackgroundTransparency = 1
	clickBtn.Text = ""
	clickBtn.Parent = track

	clickBtn.MouseButton1Click:Connect(function()
		isOn = not isOn
		TweenService:Create(track, TweenInfo.new(0.2), {
			BackgroundColor3 = isOn and COLORS.toggleOn or COLORS.toggleOff,
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Back), {
			Position = isOn and UDim2.new(1, -22, 0, 2) or UDim2.new(0, 2, 0, 2),
		}):Play()
		if onChange then
			onChange(isOn)
		end
	end)

	return row, function(newValue)
		isOn = newValue
		track.BackgroundColor3 = isOn and COLORS.toggleOn or COLORS.toggleOff
		knob.Position = isOn and UDim2.new(1, -22, 0, 2) or UDim2.new(0, 2, 0, 2)
	end
end

local function createDropdown(labelText, options, order, initialValue, onChange)
	local container = Instance.new("Frame")
	container.Name = "Dropdown_" .. labelText
	container.Size = UDim2.new(1, 0, 0, 70)
	container.BackgroundColor3 = COLORS.panel
	container.LayoutOrder = order
	container.ClipsDescendants = false
	container.Parent = scrollFrame

	local containerCorner = Instance.new("UICorner")
	containerCorner.CornerRadius = UDim.new(0, 8)
	containerCorner.Parent = container

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -20, 0, 24)
	label.Position = UDim2.new(0, 12, 0, 6)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = COLORS.textPrimary
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = container

	-- Current selection display
	local selectionBtn = Instance.new("TextButton")
	selectionBtn.Name = "Selection"
	selectionBtn.Size = UDim2.new(1, -24, 0, 44)
	selectionBtn.Position = UDim2.new(0, 12, 0, 32)
	selectionBtn.BackgroundColor3 = COLORS.dropdownBg
	selectionBtn.Text = "  " .. (initialValue or options[1])
	selectionBtn.TextColor3 = COLORS.textPrimary
	selectionBtn.TextSize = 12
	selectionBtn.Font = Enum.Font.Gotham
	selectionBtn.TextXAlignment = Enum.TextXAlignment.Left
	selectionBtn.Parent = container

	local selCorner = Instance.new("UICorner")
	selCorner.CornerRadius = UDim.new(0, 6)
	selCorner.Parent = selectionBtn

	-- Arrow indicator
	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 0, 30)
	arrow.Position = UDim2.new(1, -24, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "v"
	arrow.TextColor3 = COLORS.textSecondary
	arrow.TextSize = 12
	arrow.Font = Enum.Font.GothamBold
	arrow.Parent = selectionBtn

	-- Dropdown options (hidden by default)
	local optionsList = Instance.new("Frame")
	optionsList.Name = "Options"
	optionsList.Size = UDim2.new(1, -24, 0, #options * 30)
	optionsList.Position = UDim2.new(0, 12, 0, 64)
	optionsList.BackgroundColor3 = COLORS.panel
	optionsList.Visible = false
	optionsList.ZIndex = 10
	optionsList.Parent = container

	local optCorner = Instance.new("UICorner")
	optCorner.CornerRadius = UDim.new(0, 6)
	optCorner.Parent = optionsList

	local optStroke = Instance.new("UIStroke")
	optStroke.Color = COLORS.sectionBorder
	optStroke.Thickness = 1
	optStroke.Parent = optionsList

	local optLayout = Instance.new("UIListLayout")
	optLayout.SortOrder = Enum.SortOrder.LayoutOrder
	optLayout.Parent = optionsList

	for i, option in ipairs(options) do
		local optBtn = Instance.new("TextButton")
		optBtn.Name = "Opt_" .. option
		optBtn.Size = UDim2.new(1, 0, 0, 44)
		optBtn.BackgroundColor3 = COLORS.panel
		optBtn.BackgroundTransparency = 0
		optBtn.Text = "  " .. option
		optBtn.TextColor3 = COLORS.textPrimary
		optBtn.TextSize = 12
		optBtn.Font = Enum.Font.Gotham
		optBtn.TextXAlignment = Enum.TextXAlignment.Left
		optBtn.LayoutOrder = i
		optBtn.ZIndex = 11
		optBtn.Parent = optionsList

		optBtn.MouseButton1Click:Connect(function()
			selectionBtn.Text = "  " .. option
			optionsList.Visible = false
			if onChange then
				onChange(option)
			end
		end)
	end

	selectionBtn.MouseButton1Click:Connect(function()
		optionsList.Visible = not optionsList.Visible
	end)

	return container, function(newValue)
		selectionBtn.Text = "  " .. newValue
	end
end

------------------------------------------------------------
-- Rarity Preview
------------------------------------------------------------

local function createRarityPreview(order)
	local previewFrame = Instance.new("Frame")
	previewFrame.Name = "RarityPreview"
	previewFrame.Size = UDim2.new(1, 0, 0, 80)
	previewFrame.BackgroundColor3 = COLORS.panel
	previewFrame.LayoutOrder = order
	previewFrame.Parent = scrollFrame

	local prevCorner = Instance.new("UICorner")
	prevCorner.CornerRadius = UDim.new(0, 8)
	prevCorner.Parent = previewFrame

	local prevLabel = Instance.new("TextLabel")
	prevLabel.Size = UDim2.new(1, -20, 0, 20)
	prevLabel.Position = UDim2.new(0, 10, 0, 4)
	prevLabel.BackgroundTransparency = 1
	prevLabel.Text = "Rarity Preview"
	prevLabel.TextColor3 = COLORS.textSecondary
	prevLabel.TextSize = 11
	prevLabel.Font = Enum.Font.Gotham
	prevLabel.TextXAlignment = Enum.TextXAlignment.Left
	prevLabel.Parent = previewFrame

	-- Create a swatch for each rarity
	local swatchWidth = math.floor(280 / #RARITY_ORDER)
	for i, rarity in ipairs(RARITY_ORDER) do
		local swatch = Instance.new("Frame")
		swatch.Name = "Swatch_" .. rarity
		swatch.Size = UDim2.new(0, swatchWidth - 4, 0, 36)
		swatch.Position = UDim2.new(0, 10 + (i - 1) * swatchWidth, 0, 28)
		swatch.BackgroundColor3 = Color3.fromRGB(200, 200, 200) -- Updated dynamically
		swatch.Parent = previewFrame

		local swatchCorner = Instance.new("UICorner")
		swatchCorner.CornerRadius = UDim.new(0, 6)
		swatchCorner.Parent = swatch

		-- Shape label
		local shapeLabel = Instance.new("TextLabel")
		shapeLabel.Name = "Shape"
		shapeLabel.Size = UDim2.new(1, 0, 0, 16)
		shapeLabel.Position = UDim2.new(0, 0, 0, 2)
		shapeLabel.BackgroundTransparency = 1
		shapeLabel.Text = currentRarityShapes[rarity] or "?"
		shapeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		shapeLabel.TextSize = 9
		shapeLabel.Font = Enum.Font.GothamBold
		shapeLabel.Parent = swatch

		-- Rarity name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "RarityName"
		nameLabel.Size = UDim2.new(1, 0, 0, 14)
		nameLabel.Position = UDim2.new(0, 0, 0, 20)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = rarity:sub(1, 3) -- Abbreviated
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.TextSize = 8
		nameLabel.Font = Enum.Font.Gotham
		nameLabel.Parent = swatch
	end

	return previewFrame
end

local function updateRarityPreview()
	local previewFrame = scrollFrame:FindFirstChild("RarityPreview")
	if not previewFrame then return end

	for _, rarity in ipairs(RARITY_ORDER) do
		local swatch = previewFrame:FindFirstChild("Swatch_" .. rarity)
		if swatch then
			local colorData = currentRarityColors[rarity]
			if colorData then
				swatch.BackgroundColor3 = Color3.new(colorData.R, colorData.G, colorData.B)
			end
			local shapeLabel = swatch:FindFirstChild("Shape")
			if shapeLabel then
				shapeLabel.Text = currentRarityShapes[rarity] or "?"
			end
		end
	end
end

------------------------------------------------------------
-- Build the settings panel
------------------------------------------------------------

local layoutOrder = 0

createSectionHeader("Color Vision", layoutOrder)
layoutOrder = layoutOrder + 1

local colorblindModeNames = {
	off = "Off (Default)",
	deuteranopia = "Deuteranopia (Red/Green)",
	protanopia = "Protanopia (Red/Green)",
	tritanopia = "Tritanopia (Blue/Yellow)",
}
local colorblindOptions = { "Off (Default)", "Deuteranopia (Red/Green)", "Protanopia (Red/Green)", "Tritanopia (Blue/Yellow)" }
local colorblindValues = { "off", "deuteranopia", "protanopia", "tritanopia" }

local _, setColorblindDropdown = createDropdown(
	"Colorblind Mode",
	colorblindOptions,
	layoutOrder,
	colorblindModeNames[currentSettings.colorblindMode] or "Off (Default)",
	function(optionLabel)
		for i, label in ipairs(colorblindOptions) do
			if label == optionLabel then
				currentSettings.colorblindMode = colorblindValues[i]
				SetAccessibilityRemote:FireServer("colorblindMode", colorblindValues[i])
				break
			end
		end
	end
)
layoutOrder = layoutOrder + 1

-- Rarity preview (shows current colors and shapes)
createRarityPreview(layoutOrder)
layoutOrder = layoutOrder + 1

createSectionHeader("Motion and Display", layoutOrder)
layoutOrder = layoutOrder + 1

local _, setReducedMotion = createToggle("Reduced Motion", layoutOrder, currentSettings.reducedMotion, function(isOn)
	currentSettings.reducedMotion = isOn
	-- Other scripts on this device (AmbientLife) read this to calm their effects
	player:SetAttribute("ReducedMotion", isOn == true)
	SetAccessibilityRemote:FireServer("reducedMotion", isOn)
end)
layoutOrder = layoutOrder + 1

local _, setLargeText = createToggle("Large Text (1.25x)", layoutOrder, currentSettings.largeText, function(isOn)
	currentSettings.largeText = isOn
	SetAccessibilityRemote:FireServer("largeText", isOn)
end)
layoutOrder = layoutOrder + 1

local _, setHighContrast = createToggle("High Contrast", layoutOrder, currentSettings.highContrast, function(isOn)
	currentSettings.highContrast = isOn
	SetAccessibilityRemote:FireServer("highContrast", isOn)
end)
layoutOrder = layoutOrder + 1

-- Description text
local descLabel = Instance.new("TextLabel")
descLabel.Name = "Description"
descLabel.Size = UDim2.new(1, 0, 0, 60)
descLabel.BackgroundTransparency = 1
descLabel.Text = "Colorblind mode adjusts rarity colors to be distinguishable. All rarities also use unique shapes so color is never the only indicator. Reduced motion disables particles and screen effects."
descLabel.TextColor3 = COLORS.textSecondary
descLabel.TextSize = 11
descLabel.Font = Enum.Font.Gotham
descLabel.TextWrapped = true
descLabel.TextXAlignment = Enum.TextXAlignment.Left
descLabel.LayoutOrder = layoutOrder
descLabel.Parent = scrollFrame

------------------------------------------------------------
-- Sync from server
------------------------------------------------------------

AccessibilitySyncRemote.OnClientEvent:Connect(function(data)
	if data.settings then
		currentSettings = data.settings
		-- Update UI toggles
		setReducedMotion(currentSettings.reducedMotion)
		player:SetAttribute("ReducedMotion", currentSettings.reducedMotion == true)
		setLargeText(currentSettings.largeText)
		setHighContrast(currentSettings.highContrast)

		local modeName = colorblindModeNames[currentSettings.colorblindMode] or "Off (Default)"
		setColorblindDropdown(modeName)
	end
	if data.rarityColors then
		currentRarityColors = data.rarityColors
	end
	if data.rarityShapes then
		currentRarityShapes = data.rarityShapes
	end
	updateRarityPreview()
end)

-- Public function for other UI scripts to open this panel
_G.OpenAccessibilityUI = function()
	screenGui.Enabled = true
end

-- Initial load
task.spawn(function()
	task.wait(3)
	local data = GetAccessibilityRemote:InvokeServer()
	if data then
		if data.settings then
			currentSettings = data.settings
		end
		if data.rarityColors then
			currentRarityColors = data.rarityColors
		end
		if data.rarityShapes then
			currentRarityShapes = data.rarityShapes
		end
		updateRarityPreview()
	end
end)
