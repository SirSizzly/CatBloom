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
	TutorialGui = true, NotificationGui = true, MuseumFade = true,
	Chat = true, BubbleChat = true, Freecam = true, ButterflyCatchGui = true,
	TouchGui = true, PlayerList = true, SeedPickerGui = true,
}
-- Panels that stay where their script puts them (the decorating tray sits to
-- one side so the garden stays visible while placing things)
-- GiftCard is a modal with its own shade, so it does not need the dock left
-- visible behind it. Themed as a panel it would be capped at the viewport
-- height less 190, which on a phone is under 200 pixels, and its row of seven
-- boxes does not fit in that. It keeps its own size and stroke.
-- SKIP_PANEL was doing two jobs at once and they are not the same job. It
-- said "do not restyle or resize this", which these cards genuinely need,
-- and it also quietly said "this is not a panel", which took them out of the
-- one menu at a time rule. That is why the daily gift card could sit open on
-- top of the shop.
--
-- These are modal cards. They keep their own size and stroke, and they still
-- close whatever else is open. HUD chrome like the bars and the decorating
-- tray is not in here, because those are meant to stay up, and the butterfly
-- catch overlay is not either, because it runs its own flow.
local EXCLUSIVE_ANYWAY = {
	GiftCard = true, MerchantCard = true, WelcomeCard = true,
	OrderCard = true, ToolCard = true, GuestBookCard = true,
	TitlesCard = true, WearCard = true,
}

local SKIP_PANEL = {
	DecoPanel = true, TopBar = true, BottomBar = true, MoreMenu = true,
	GiftCard = true, MerchantCard = true, WelcomeCard = true,
	CatchRing = true, CatchBand = true, CatchCard = true, CatchShade = true,
	WearCard = true, TitlesCard = true, GoalPill = true, GuestBookCard = true,
	OrderCard = true,
	ToolCard = true,
}

local BOLD_FONTS = {
	[Enum.Font.GothamBold] = true, [Enum.Font.GothamBlack] = true, [Enum.Font.SourceSansBold] = true,
	[Enum.Font.GothamMedium] = true,
}
local BODY_FONTS = {
	[Enum.Font.Gotham] = true, [Enum.Font.SourceSans] = true, [Enum.Font.Legacy] = true, [Enum.Font.Arial] = true,
}

local CENTER = UDim2.new(0.5, 0, 0.5, -24)
local panels = {}   -- panel -> { screen = ScreenGui, shownBy = "Visible" or "Enabled" }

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

-- A panel is a top-level frame big enough to be a menu, however its size was written
local function isPanelShape(frame)
	if not frame:IsA("Frame") then
		return false
	end
	local size = frame.Size
	local scaled = size.X.Scale >= 0.5 and size.Y.Scale >= 0.3
	local fixed = size.X.Offset >= 240 and size.Y.Offset >= 180
	return scaled or fixed
end

local function isPanel(frame)
	return isPanelShape(frame) and not SKIP_PANEL[frame.Name]
end

-- Room for a panel between the currency pills and the menu dock
-- The only chrome a centered panel has to clear is the menu dock along the
-- bottom, which is 62 tall sitting 8 off the edge. Doubling that keeps a
-- centered panel clear of it at both ends. The top bar is currency pills and
-- a modal is welcome to cover those: one menu shows at a time, so closing it
-- brings them straight back. Reserving 190 on a 374 tall phone left 200 of
-- usable height and scaled every panel to 0.4.
local DOCK_ROOM = 70

local function availableSize()
	local camera = workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	return Vector2.new(math.max(view.X - 40, 240), math.max(view.Y - DOCK_ROOM * 2, 200))
end

-- A panel can be clamped instead of shrunk only if something inside it gives
-- up the height. A scroll frame sized 1,-108 on Y does that. A scroll frame
-- with a fixed height does not: it sits there while its absolutely placed
-- siblings get clipped off the bottom, which is what Gifting did. So the test
-- is a stretching scroll frame, not merely a scroll frame.
local function scrolls(frame)
	for _, d in ipairs(frame:GetDescendants()) do
		if d:IsA("ScrollingFrame") and d.Size.Y.Scale > 0 then
			return true
		end
	end
	return false
end

local function fitPanel(frame)
	local room = availableSize()
	local size = frame.Size
	if size.X.Scale > 0 or size.Y.Scale > 0 then
		local limit = frame:FindFirstChild("ThemeLimit")
		if limit then
			limit.MaxSize = Vector2.new(math.min(THEME.maxPanelSize.X, room.X), math.min(THEME.maxPanelSize.Y, room.Y))
		end
	else
		-- Built at a fixed pixel size. Shrinking the whole frame with a UIScale
		-- is what drags a 44 pixel button down to 18, so it is the last resort:
		-- if the panel scrolls, clamp it to the room available and let the
		-- scroll frame give up the difference at full size instead.
		local limit = frame:FindFirstChild("ThemeLimit")
		local scale = frame:FindFirstChild("ThemeScale")
		if limit and scrolls(frame) then
			limit.MaxSize = Vector2.new(math.min(size.X.Offset, room.X), math.min(size.Y.Offset, room.Y))
			if scale then
				scale.Scale = 1
			end
			return
		end
		if limit then
			limit.MaxSize = Vector2.new(math.huge, math.huge)
		end
		if scale then
			scale.Scale = math.min(1, room.X / size.X.Offset, room.Y / size.Y.Offset)
		end
	end
end

local function isShowing(frame)
	local info = panels[frame]
	return info ~= nil and frame.Visible and info.screen.Enabled
end

-- One menu at a time: opening one closes whichever was open
local function closeOthers(opened)
	for frame, info in pairs(panels) do
		if frame ~= opened and isShowing(frame) then
			if info.shownBy == "Enabled" then
				info.screen.Enabled = false
			else
				frame.Visible = false
			end
		end
	end
end

-- Anything that floats over the world and is not a panel, such as the Run
-- button, needs to know when a menu is up so it can get out of the way. One
-- attribute on the PlayerGui means a watcher needs no load order and no poll.
local function markPanelState()
	local open = false
	for frame in pairs(panels) do
		if isShowing(frame) then
			open = true
			break
		end
	end
	if playerGui:GetAttribute("PanelOpen") ~= open then
		playerGui:SetAttribute("PanelOpen", open)
	end
end

-- Registering a frame for the one at a time rule, with none of the restyling.
-- Everything below the marked line is what a themed panel gets on top.
local function trackPanel(frame, screen)
	if panels[frame] then
		return false
	end
	panels[frame] = { screen = screen, shownBy = "Visible" }

	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if isShowing(frame) then
			panels[frame].shownBy = "Visible"
			closeOthers(frame)
			-- By now the panel is built, so whether it scrolls is knowable
			fitPanel(frame)
		end
		markPanelState()
	end)
	screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		if isShowing(frame) then
			panels[frame].shownBy = "Enabled"
			closeOthers(frame)
		end
		markPanelState()
	end)
	return true
end

local function stylePanel(frame, screen)
	if not trackPanel(frame, screen) then
		return
	end

	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = CENTER
	frame.BackgroundColor3 = THEME.panel
	frame.BackgroundTransparency = 0
	frame.BorderSizePixel = 0

	local limit = frame:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
	limit.Name = "ThemeLimit"
	limit.Parent = frame
	if frame.Size.X.Scale == 0 and frame.Size.Y.Scale == 0 then
		-- Which of the two gets used is decided in fitPanel, once the panel has
		-- its content: at this point the scroll frame has not been built yet.
		local scale = Instance.new("UIScale")
		scale.Name = "ThemeScale"
		scale.Parent = frame
	end
	fitPanel(frame)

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
		if frame.Position ~= CENTER then
			frame.Position = CENTER
		end
	end)

end

------------------------------------------------------------------------
-- Touch targets
--
-- Close buttons were written one per panel across twenty files, at every
-- size between 22 and 40 pixels. On a phone a 28 pixel X in a corner is a
-- coin flip, and it is the one button every panel has. Rather than chase
-- them file by file and have the next new panel bring its own, any button
-- that is clearly a close control is grown here, in one place, and so is
-- anything new that appears later.
--
-- Grown about its own anchor point, so a button pinned to a corner stays
-- pinned. An offset sized button measures the same on a phone as on a
-- desktop, which is why this can be decided without knowing the device.
------------------------------------------------------------------------

local MIN_TOUCH = 40

local function looksLikeClose(button)
	local name = button.Name:lower()
	if name:find("close") then
		return true
	end
	if button:IsA("TextButton") then
		local text = (button.Text or ""):gsub("%s", "")
		-- The X in the corner, however it was spelled
		if text == "X" or text == "x" or text == "\u{2715}" or text == "\u{00D7}" then
			return true
		end
	end
	return false
end

local function growTouchTarget(button)
	local size = button.Size
	-- Only offset sized buttons. A scale sized one is already relative to
	-- something and growing it would fight whatever laid it out.
	if size.X.Scale ~= 0 or size.Y.Scale ~= 0 then
		return
	end
	local w = math.max(size.X.Offset, MIN_TOUCH)
	local h = math.max(size.Y.Offset, MIN_TOUCH)
	if w == size.X.Offset and h == size.Y.Offset then
		return
	end
	button.Size = UDim2.fromOffset(w, h)

	-- A button pinned to the right or bottom edge is placed by a negative
	-- offset sized for the old button, so growing it pushes it out through
	-- the edge. Achievements' X was hanging 4 pixels outside the panel.
	-- Nudged back only as far as the new size needs, and only when the
	-- button is not already anchored by its own far edge.
	local pos = button.Position
	local anchor = button.AnchorPoint
	local x, y = pos.X, pos.Y
	if x.Scale >= 1 and x.Offset < 0 and anchor.X < 1 then
		x = UDim.new(x.Scale, math.min(x.Offset, -w))
	end
	if y.Scale >= 1 and y.Offset < 0 and anchor.Y < 1 then
		y = UDim.new(y.Scale, math.min(y.Offset, -h))
	end
	if x ~= pos.X or y ~= pos.Y then
		button.Position = UDim2.new(x, y)
	end
end

local function styleItem(item)
	if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
		styleText(item)
	end
	if (item:IsA("TextButton") or item:IsA("ImageButton")) and looksLikeClose(item) then
		growTouchTarget(item)
	end
end

local function watchScreen(screen)
	if not screen:IsA("ScreenGui") or SKIP[screen.Name] then
		return
	end
	local function checkChild(child)
		if isPanel(child) then
			stylePanel(child, screen)
		elseif child:IsA("Frame") and EXCLUSIVE_ANYWAY[child.Name] then
			trackPanel(child, screen)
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

-- Refit every panel when the window or the phone's orientation changes
-- Panels the theme leaves alone, kept here so they are still fitted
local fitOnly = {}

local function refitAll()
	for frame in pairs(panels) do
		if frame.Parent then
			fitPanel(frame)
		end
	end
	for frame in pairs(fitOnly) do
		if frame.Parent then
			fitPanel(frame)
		end
	end
end

-- SKIP_PANEL keeps a few screens looking like themselves. That is about
-- styling. Whether a panel fits on the screen is not a styling question, and
-- the decoration panel was 320 tall with nothing fitting it at all, on a
-- phone that has 234 to give. So the instruments go on and nothing else does.
local function fitWithoutStyling(frame)
	if fitOnly[frame] or not isPanelShape(frame) then
		return
	end
	fitOnly[frame] = true
	-- Adopted, not added: the decoration panel brings its own size constraint
	-- and two on one frame conflict, with the one already there winning. So a
	-- second ThemeLimit was simply ignored and the panel stayed 320 tall.
	local limit = frame:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
	limit.Name = "ThemeLimit"
	limit.Parent = frame
	if frame.Size.X.Scale == 0 and frame.Size.Y.Scale == 0 then
		local scale = Instance.new("UIScale")
		scale.Name = "ThemeScale"
		scale.Parent = frame
	end
	fitPanel(frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			fitPanel(frame)
		end
	end)
end
local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(refitAll)
end

------------------------------------------------------------------------
-- The touch pass runs on every screen, including the ones the theme skips.
--
-- SKIP exists so a few screens keep their own look: the catch minigame, the
-- seed picker, the tutorial. That is about styling, and it is right. But a
-- close button being too small to hit is not a styling question, and three
-- of them were sitting inside skipped screens at 30 by 30. So this walks
-- everything, separately, and only ever changes size.
------------------------------------------------------------------------

local function touchPass(screen)
	if not screen:IsA("ScreenGui") then
		return
	end
	for _, child in ipairs(screen:GetChildren()) do
		if SKIP_PANEL[child.Name] then
			fitWithoutStyling(child)
		end
	end
	screen.ChildAdded:Connect(function(child)
		if SKIP_PANEL[child.Name] then
			task.defer(function()
				if child.Parent then
					fitWithoutStyling(child)
				end
			end)
		end
	end)
	for _, item in ipairs(screen:GetDescendants()) do
		if (item:IsA("TextButton") or item:IsA("ImageButton")) and looksLikeClose(item) then
			growTouchTarget(item)
		end
	end
	screen.DescendantAdded:Connect(function(item)
		if not (item:IsA("TextButton") or item:IsA("ImageButton")) then
			return
		end
		-- Deferred because several files parent the button first and set its
		-- Text on the next line. Checked at the moment it arrives, the X is
		-- still an empty string and the button is not recognised. The
		-- decoration panel's close button sat at 30 by 30 for that reason.
		task.defer(function()
			if item.Parent and looksLikeClose(item) then
				growTouchTarget(item)
			end
		end)
	end)
end

for _, screen in ipairs(playerGui:GetChildren()) do
	task.spawn(touchPass, screen)
end
playerGui.ChildAdded:Connect(function(screen)
	task.spawn(touchPass, screen)
end)

-- The tutorial and notifications keep their layout but share the fonts.
-- The tutorial box sits behind menus so it never covers what the player opened.
for _, name in ipairs({ "TutorialGui", "NotificationGui" }) do
	task.spawn(function()
		local screen = playerGui:WaitForChild(name, 20)
		if screen then
			if name == "TutorialGui" then
				screen.DisplayOrder = -1
			end
			for _, item in ipairs(screen:GetDescendants()) do
				styleItem(item)
			end
			screen.DescendantAdded:Connect(styleItem)
		end
	end)
end
