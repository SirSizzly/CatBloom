-- GiftCalendarUI.client.lua (StarterPlayerScripts)
-- The seven day gift calendar. A row of boxes, today's one open, the rest of
-- the week in plain sight behind it. Seeing Saturday's prize on Thursday is
-- the whole reason this exists.
--
-- Opens itself on joining when today's gift has not been collected, and sits
-- under More, then Daily gift, the rest of the time.
--
-- The card is built at a fixed size and scaled down to fit, rather than built
-- as a fraction of the screen. ThemeController caps a fractional panel at the
-- viewport height less 190 pixels so the dock stays visible behind it, which
-- on a phone leaves under 200 pixels, and a row of seven boxes does not fit in
-- that. This card is a modal with its own shade, so it is listed in
-- ThemeController's SKIP_PANEL and keeps its own size and stroke instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetGiftCalendar = Remotes:WaitForChild("GetGiftCalendar", 30)
local ClaimGiftCalendar = Remotes:WaitForChild("ClaimGiftCalendar", 30)
local ShowGiftCalendar = Remotes:WaitForChild("ShowGiftCalendar", 30)
if not (GetGiftCalendar and ClaimGiftCalendar and ShowGiftCalendar) then
	warn("[GiftCalendar] remotes are missing")
	return
end

local CREAM = Color3.fromRGB(255, 249, 240)
local BORDER = Color3.fromRGB(226, 208, 186)
local TEXT = Color3.fromRGB(92, 74, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local GOLD = Color3.fromRGB(240, 204, 110)
local DEEP_GOLD = Color3.fromRGB(184, 140, 48)
local BOX = Color3.fromRGB(246, 236, 220)
local BOX_BIG = Color3.fromRGB(252, 240, 212)
local BOX_TAKEN = Color3.fromRGB(228, 232, 224)
local BOX_LOCKED = Color3.fromRGB(240, 234, 226)
local DEWDROP = Color3.fromRGB(110, 162, 196)
local GREEN = Color3.fromRGB(120, 180, 104)
local MUTED_BUTTON = Color3.fromRGB(236, 226, 212)

local CARD_WIDTH = 560
local CARD_HEIGHT = 304
local CYCLE_LENGTH = 7

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

local function reducedMotion()
	return player:GetAttribute("ReducedMotion") == true
end

------------------------------------------------------------------------
-- The card
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "GiftCalendarGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 45
gui.Enabled = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

-- A label rather than a frame, so the shared theme leaves it alone
local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Text = ""
shade.Size = UDim2.new(1, 0, 1, 100)
shade.Position = UDim2.new(0, 0, 0, -50)
shade.BackgroundColor3 = Color3.fromRGB(44, 36, 40)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "GiftCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.new(0, CARD_WIDTH, 0, CARD_HEIGHT)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
corner(card, 18)

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = BORDER
cardStroke.Thickness = 2
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Parent = card

-- Shrinks the whole card evenly on a small screen rather than letting the row
-- of seven spill off the sides
local cardScale = Instance.new("UIScale")
cardScale.Name = "GiftScale"
cardScale.Parent = card

local function fitCard()
	local camera = workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	cardScale.Scale = math.min(1,
		(view.X - 24) / CARD_WIDTH,
		(view.Y - 24) / CARD_HEIGHT)
end
fitCard()

local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.BackgroundTransparency = 1
banner.Position = UDim2.new(0, 0, 0, 12)
banner.Size = UDim2.new(1, 0, 0, 30)
banner.Font = Enum.Font.FredokaOne
banner.TextSize = 26
banner.TextColor3 = TEXT
banner.Text = "Daily gift"
banner.Parent = card

local streakLabel = Instance.new("TextLabel")
streakLabel.Name = "StreakLine"
streakLabel.BackgroundTransparency = 1
streakLabel.Position = UDim2.new(0, 12, 0, 42)
streakLabel.Size = UDim2.new(1, -24, 0, 16)
streakLabel.Font = Enum.Font.Gotham
streakLabel.TextSize = 12
streakLabel.TextColor3 = SOFT_TEXT
streakLabel.Text = ""
streakLabel.Parent = card

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -8, 0, 8)
closeButton.Size = UDim2.new(0, 32, 0, 32)
closeButton.BackgroundColor3 = MUTED_BUTTON
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 14
closeButton.TextColor3 = SOFT_TEXT
closeButton.Text = "X"
closeButton.Parent = card
corner(closeButton, 16)

-- The row of seven. Every width in here is a fraction of the row, so it stays
-- centred and never overflows whatever the card is scaled to.
local row = Instance.new("Frame")
row.Name = "Week"
row.Position = UDim2.new(0, 12, 0, 64)
row.Size = UDim2.new(1, -24, 0, 118)
row.BackgroundTransparency = 1
row.Parent = card

local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowLayout.Padding = UDim.new(0.008, 0)
rowLayout.Parent = row

local todayLabel = Instance.new("TextLabel")
todayLabel.Name = "TodayLine"
todayLabel.BackgroundTransparency = 1
todayLabel.Position = UDim2.new(0, 12, 0, 186)
todayLabel.Size = UDim2.new(1, -24, 0, 34)
todayLabel.Font = Enum.Font.GothamBold
todayLabel.TextSize = 14
todayLabel.TextColor3 = TEXT
todayLabel.TextWrapped = true
todayLabel.Text = ""
todayLabel.Parent = card

local collectButton = Instance.new("TextButton")
collectButton.Name = "Collect"
collectButton.AnchorPoint = Vector2.new(0.5, 0)
collectButton.Position = UDim2.new(0.5, 0, 0, 224)
collectButton.Size = UDim2.new(0, 190, 0, 44)
collectButton.BackgroundColor3 = GOLD
collectButton.Font = Enum.Font.GothamBold
collectButton.TextSize = 16
collectButton.TextColor3 = TEXT
collectButton.Text = "Collect"
collectButton.Parent = card
corner(collectButton, 12)

-- The quest streak the game already paid for and never showed anybody
local milestoneLabel = Instance.new("TextLabel")
milestoneLabel.Name = "MilestoneLine"
milestoneLabel.BackgroundTransparency = 1
milestoneLabel.Position = UDim2.new(0, 12, 0, 272)
milestoneLabel.Size = UDim2.new(1, -24, 0, 24)
milestoneLabel.Font = Enum.Font.Gotham
milestoneLabel.TextSize = 11
milestoneLabel.TextColor3 = SOFT_TEXT
milestoneLabel.TextWrapped = true
milestoneLabel.Text = ""
milestoneLabel.Parent = card

------------------------------------------------------------------------
-- Boxes
------------------------------------------------------------------------

local previews = {}
local pulseTween = nil

local function clearRow()
	for _, view in ipairs(previews) do
		if view.Parent then
			view:Destroy()
		end
	end
	previews = {}
	if pulseTween then
		pulseTween:Cancel()
		pulseTween = nil
	end
	for _, child in ipairs(row:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function buildBox(day)
	local reward = day.reward
	local open = day.state == "open"
	local taken = day.state == "taken"
	local big = reward and reward.big

	local box = Instance.new("Frame")
	box.Name = "Day" .. day.index
	box.LayoutOrder = day.index
	box.Size = UDim2.new(0.1312, 0, 1, 0)
	box.BorderSizePixel = 0
	if taken then
		box.BackgroundColor3 = BOX_TAKEN
	elseif big then
		box.BackgroundColor3 = BOX_BIG
	elseif day.state == "locked" then
		box.BackgroundColor3 = BOX_LOCKED
	else
		box.BackgroundColor3 = BOX
	end
	box.Parent = row
	corner(box, 10)

	-- Today's box is the one the eye should land on. Tomorrow's gets a softer
	-- version of the same mark, because a gift you can see coming is the whole
	-- reason for a calendar. The week prize keeps its own gold edge.
	local next_ = day.state == "next"
	if open or next_ or (big and not taken) then
		local stroke = Instance.new("UIStroke")
		stroke.Color = open and DEEP_GOLD or GOLD
		stroke.Thickness = open and 2.5 or 1.5
		if next_ and not open then
			stroke.Transparency = 0.35
		end
		stroke.Parent = box
		if open and not reducedMotion() then
			stroke.Transparency = 0.55
			pulseTween = TweenService:Create(stroke, TweenInfo.new(1.1,
				Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = 0 })
			pulseTween:Play()
		end
	end

	local dayLabel = Instance.new("TextLabel")
	dayLabel.BackgroundTransparency = 1
	dayLabel.Position = UDim2.new(0, 2, 0, 5)
	dayLabel.Size = UDim2.new(1, -4, 0, 14)
	dayLabel.Font = open and Enum.Font.GothamBold or Enum.Font.Gotham
	dayLabel.TextSize = 11
	dayLabel.TextColor3 = open and DEEP_GOLD or SOFT_TEXT
	if open then
		dayLabel.Text = "Today"
	elseif day.state == "next" then
		dayLabel.Text = "Tomorrow"
	else
		dayLabel.Text = "Day " .. day.index
	end
	dayLabel.Parent = box

	-- The real model where the gift is a seed, so nobody is looking at a
	-- coloured square and guessing what they are going to get
	local middle = Instance.new("Frame")
	middle.Name = "Art"
	middle.BackgroundTransparency = 1
	middle.Position = UDim2.new(0, 3, 0, 20)
	middle.Size = UDim2.new(1, -6, 0, 48)
	middle.Parent = box

	if reward and reward.species then
		local view = MeshPreview.New("flowers", reward.species, { spin = open })
		view.Size = UDim2.new(1, 0, 1, 0)
		view.Parent = middle
		table.insert(previews, view)
	else
		local icon = Instance.new("TextLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.new(1, 0, 1, 0)
		icon.Font = Enum.Font.GothamBold
		icon.TextSize = 24
		if reward and reward.dewdrops then
			icon.TextColor3 = DEWDROP
			icon.Text = "\u{25C6}"
		else
			icon.TextColor3 = DEEP_GOLD
			icon.Text = "\u{273F}"
		end
		icon.Parent = middle
	end

	local amount = Instance.new("TextLabel")
	amount.BackgroundTransparency = 1
	amount.Position = UDim2.new(0, 2, 0, 70)
	amount.Size = UDim2.new(1, -4, 0, 36)
	amount.Font = big and Enum.Font.GothamBold or Enum.Font.Gotham
	amount.TextSize = 10
	amount.TextWrapped = true
	amount.TextYAlignment = Enum.TextYAlignment.Top
	amount.TextColor3 = taken and SOFT_TEXT or TEXT
	amount.Text = day.text or ""
	amount.Parent = box

	if taken then
		local tick = Instance.new("TextLabel")
		tick.BackgroundTransparency = 1
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, -3, 0, 18)
		tick.Size = UDim2.new(0, 18, 0, 18)
		tick.Font = Enum.Font.GothamBold
		tick.TextSize = 16
		tick.TextColor3 = GREEN
		tick.Text = "\u{2713}"
		tick.Parent = box
	end
end

------------------------------------------------------------------------
-- Wording
------------------------------------------------------------------------

local function streakLine(state)
	if state.claimedToday then
		if (state.streak or 0) > 1 then
			return "Collected. " .. state.streak .. " days in a row"
		end
		return "Collected. Come back tomorrow for the next one"
	end
	if (state.streak or 0) > 1 then
		return state.streak .. " days in a row, and today is waiting"
	end
	return "Something small every day you visit"
end

local function milestoneLine(quest)
	if not quest or not quest.nextDay then
		return ""
	end
	local worth = ""
	if quest.petals then
		worth = ", worth " .. quest.petals .. " Petals"
		if quest.dewdrops then
			worth = worth .. " and " .. quest.dewdrops .. " Dewdrops"
		end
	end
	if quest.remaining <= 1 then
		return "Finish today's quests to reach " .. quest.nextTitle .. worth
	end
	return "Quest streak " .. quest.count .. " days. " .. quest.nextTitle .. " is "
		.. quest.remaining .. " days away" .. worth
end

------------------------------------------------------------------------
-- Drawing it
------------------------------------------------------------------------

local currentState = nil
local busy = false

local function present(state)
	if type(state) ~= "table" or type(state.days) ~= "table" then
		return false
	end
	currentState = state

	clearRow()
	for _, day in ipairs(state.days) do
		buildBox(day)
	end

	banner.Text = "Daily gift"
	streakLabel.Text = streakLine(state)
	milestoneLabel.Text = milestoneLine(state.questStreak)

	if state.claimedToday then
		todayLabel.Text = "Tomorrow: " .. (state.rewardText or "")
		todayLabel.TextColor3 = SOFT_TEXT
		collectButton.Text = "Close"
		collectButton.BackgroundColor3 = MUTED_BUTTON
	else
		todayLabel.Text = "Today's gift: " .. (state.rewardText or "")
		todayLabel.TextColor3 = TEXT
		collectButton.Text = "Collect"
		collectButton.BackgroundColor3 = GOLD
	end
	return true
end

local function show(state)
	if state and not present(state) then
		return
	end
	if not currentState then
		return
	end
	fitCard()
	gui.Enabled = true
	local full = cardScale.Scale
	cardScale.Scale = full * 0.9
	TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back,
		Enum.EasingDirection.Out), { Scale = full }):Play()
end

local function hide()
	gui.Enabled = false
	clearRow()
end

closeButton.Activated:Connect(hide)
closeButton.MouseButton1Click:Connect(hide)

local function collect()
	if busy then
		return
	end
	if currentState and currentState.claimedToday then
		hide()
		return
	end

	busy = true
	collectButton.Text = "..."
	local ok, result = pcall(function()
		return ClaimGiftCalendar:InvokeServer()
	end)
	busy = false

	if not ok or type(result) ~= "table" then
		collectButton.Text = "Try again"
		return
	end

	if result.state then
		present(result.state)
	end

	if result.success then
		-- Say what landed. A currency counter ticking up in the corner of a
		-- phone is easy to miss.
		local granted = result.granted or {}
		todayLabel.Text = "You got " .. (granted.text or "a gift")
		todayLabel.TextColor3 = DEEP_GOLD
		if granted.day == CYCLE_LENGTH then
			banner.Text = "A full week"
		end
	elseif result.message then
		todayLabel.Text = result.message
		todayLabel.TextColor3 = SOFT_TEXT
	end
end

collectButton.Activated:Connect(collect)
collectButton.MouseButton1Click:Connect(collect)

------------------------------------------------------------------------
-- Getting on screen
------------------------------------------------------------------------

-- The server pushes once the garden has drawn in, and holds off long enough
-- that the welcome back card is not buried under this one
ShowGiftCalendar.OnClientEvent:Connect(function(state)
	if gui.Enabled then
		return
	end
	-- If the welcome back card is still up, let them read it first
	local welcome = playerGui:FindFirstChild("WelcomeBackGui")
	local waited = 0
	while welcome and welcome.Enabled and waited < 40 do
		task.wait(0.5)
		waited = waited + 0.5
	end
	if not gui.Enabled then
		show(state)
	end
end)

-- Under More, then Daily gift. Asks the server fresh every time, so the row is
-- right even after a day has rolled over mid session.
local function openFromMenu()
	local ok, state = pcall(function()
		return GetGiftCalendar:InvokeServer()
	end)
	if ok and type(state) == "table" then
		show(state)
	end
end

_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.DailyGift = openFromMenu
_G.OpenDailyGift = openFromMenu

-- Follow the window and the phone's orientation
local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitCard)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	local newCamera = workspace.CurrentCamera
	if newCamera then
		newCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitCard)
		fitCard()
	end
end)
