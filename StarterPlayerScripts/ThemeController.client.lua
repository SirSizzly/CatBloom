-- ThemeController.client.lua (StarterPlayerScripts)
-- One place that gives every menu the same cozy look.
--
-- The panels are built by many separate scripts. Instead of restyling each
-- one by hand, this script watches the player's screen and applies the shared
-- theme: a centered card of sensible size instead of a slab across the whole
-- screen, cream background, rounded corners, a soft border and friendly fonts.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local THEME = {
	panel = Color3.fromRGB(255, 249, 240),
	border = Color3.fromRGB(226, 208, 186),
	text = Color3.fromRGB(92, 74, 60),
	maxPanelSize = Vector2.new(640, 430),
	corner = UDim.new(0, 18),
	titleFont = Enum.Font.FredokaOne,
	bodyFont = Enum.Font.Nunito,
}

-- Screens that manage their own layout and should be left alone
local SKIP = {
	GardenHUD = true, TutorialGui = true, NotificationGui = true, MuseumFade = true,
	Chat = true, BubbleChat = true, Freecam = true, ButterflyCatchGui = true,
	TouchGui = true, PlayerList = true,
}

local BOLD_FONTS = {
	[Enum.Font.GothamBold] = true, [Enum.Font.GothamBlack] = true, [Enum.Font.SourceSansBold] = true,
	[Enum.Font.GothamMedium] = true,
}
local BODY_FONTS = {
	[Enum.Font.Gotham] = true, [Enum.Font.SourceSans] = true, [Enum.Font.Legacy] = true, [Enum.Font.Arial] = true,
}

local function styleText(item)
	if BOLD_FONTS[item.Font] then
		item.Font = THEME.titleFont
	elseif BODY_FONTS[item.Font] then
		item.Font = THEME.bodyFont
		-- Nunito reads a little small next to Gotham at the same size
		if not item.TextScaled and item.TextSize < 16 then
			item.TextSize = item.TextSize + 1
		end
	end
end

-- A panel is a top-level frame that was built to span most of the screen
local function isBigPanel(frame)
	return frame:IsA("Frame") and frame.Size.X.Scale >= 0.6 and frame.Size.Y.Scale + frame.Size.Y.Offset / 600 >= 0.35
end

local function stylePanel(frame)
	if frame:GetAttribute("Themed") then
		return
	end
	frame:SetAttribute("Themed", true)

	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, -24)
	frame.BackgroundColor3 = THEME.panel
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0

	local limit = frame:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
	limit.MaxSize = THEME.maxPanelSize
	limit.Parent = frame

	local corner = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = THEME.corner
	corner.Parent = frame

	local stroke = frame:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Color = THEME.border
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame

	-- Scripts that slide their panel in would drag it back off center
	frame:GetPropertyChangedSignal("Position"):Connect(function()
		local target = UDim2.new(0.5, 0, 0.5, -24)
		if frame.Position ~= target then
			frame.Position = target
		end
	end)
end

local function styleItem(item)
	if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
		styleText(item)
	end
end

local function watchScreen(screen)
	if not screen:IsA("ScreenGui") or SKIP[screen.Name] then
		return
	end
	local function checkChild(child)
		if isBigPanel(child) then
			stylePanel(child)
		end
	end
	for _, child in ipairs(screen:GetChildren()) do
		checkChild(child)
	end
	screen.ChildAdded:Connect(checkChild)
	for _, item in ipairs(screen:GetDescendants()) do
		styleItem(item)
	end
	screen.DescendantAdded:Connect(styleItem)
end

for _, screen in ipairs(playerGui:GetChildren()) do
	watchScreen(screen)
end
playerGui.ChildAdded:Connect(watchScreen)

-- The HUD and tutorial keep their layout but share the fonts
for _, name in ipairs({ "GardenHUD", "TutorialGui", "NotificationGui" }) do
	task.spawn(function()
		local screen = playerGui:WaitForChild(name, 20)
		if screen then
			for _, item in ipairs(screen:GetDescendants()) do
				styleItem(item)
			end
			screen.DescendantAdded:Connect(styleItem)
		end
	end)
end
