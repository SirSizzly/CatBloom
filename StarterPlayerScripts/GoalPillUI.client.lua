-- GoalPillUI.client.lua (StarterPlayerScripts)
-- A small pill in the bottom left: "Next: 3 more for Botanical Hall 25%".
-- Tap it to see the next suggestion; tap the little x to tuck it away for
-- the session. It asks the server for fresh goals every half minute and
-- whenever it is tapped, so it keeps up without the server pushing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetGoals = Remotes:WaitForChild("GetNextGoals", 30)
if not GetGoals then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local LAVENDER = Color3.fromRGB(200, 184, 226)
local GREEN = Color3.fromRGB(168, 214, 170)

local gui = Instance.new("ScreenGui")
gui.Name = "GoalPillGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = playerGui

local pill = Instance.new("TextButton")
pill.Name = "GoalPill"
pill.AnchorPoint = Vector2.new(0, 1)
pill.Position = UDim2.new(0, 10, 1, -14)
pill.Size = UDim2.fromOffset(250, 44)
pill.BackgroundColor3 = CREAM
pill.AutoButtonColor = false
pill.Text = ""
pill.Visible = false
pill.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = pill
local stroke = Instance.new("UIStroke")
stroke.Color = LAVENDER
stroke.Thickness = 2
stroke.Parent = pill

local icon = Instance.new("TextLabel")
icon.Position = UDim2.fromOffset(8, 0)
icon.Size = UDim2.fromOffset(26, 44)
icon.BackgroundTransparency = 1
icon.Font = Enum.Font.GothamBold
icon.TextSize = 18
icon.Text = "🎯"
icon.Parent = pill

local label = Instance.new("TextLabel")
label.Position = UDim2.fromOffset(36, 5)
label.Size = UDim2.new(1, -66, 0, 18)
label.BackgroundTransparency = 1
label.Font = Enum.Font.FredokaOne
label.TextSize = 13
label.TextColor3 = TEXT
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Text = ""
label.Parent = pill

local detail = Instance.new("TextLabel")
detail.Position = UDim2.fromOffset(36, 23)
detail.Size = UDim2.new(1, -66, 0, 14)
detail.BackgroundTransparency = 1
detail.Font = Enum.Font.Gotham
detail.TextSize = 10
detail.TextColor3 = SOFT_TEXT
detail.TextXAlignment = Enum.TextXAlignment.Left
detail.TextTruncate = Enum.TextTruncate.AtEnd
detail.Text = ""
detail.Parent = pill

-- A thin progress line along the bottom edge
local track = Instance.new("Frame")
track.Position = UDim2.new(0, 10, 1, -5)
track.Size = UDim2.new(1, -20, 0, 3)
track.BackgroundColor3 = Color3.fromRGB(236, 226, 212)
track.BorderSizePixel = 0
track.Parent = pill
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = track
local fill = Instance.new("Frame")
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = GREEN
fill.BorderSizePixel = 0
fill.Parent = track
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local hide = Instance.new("TextButton")
hide.AnchorPoint = Vector2.new(1, 0)
hide.Position = UDim2.new(1, -4, 0, 4)
hide.Size = UDim2.fromOffset(22, 22)
hide.BackgroundTransparency = 1
hide.Font = Enum.Font.GothamBold
hide.TextSize = 12
hide.TextColor3 = SOFT_TEXT
hide.Text = "x"
hide.Parent = pill

local goals = {}
local index = 1
local tucked = false

-- Reaching a goal and having the pill swap straight to the next one reads as
-- a task list rather than a reward. So a goal that disappears from the list
-- while it was nearly finished gets a moment of its own, and then the pill
-- goes quiet for a while before it asks anything else of the player.
--
-- Whether a goal was reached is judged here rather than on the server,
-- because the server only ever computes what is still outstanding and has no
-- memory of what it said last time. The progress gate is what keeps it
-- honest: a goal that vanishes at 12 percent did not get finished, it
-- stopped applying.
local DONE_AT = 0.85
local FLOURISH_SECONDS = 3.5
local QUIET_SECONDS = 45

local lastSeen = nil
local quietUntil = 0
local celebrating = false

local function show()
	if celebrating then
		return
	end
	local goal = goals[index]
	if not goal or tucked or os.clock() < quietUntil then
		pill.Visible = false
		return
	end
	pill.Visible = true
	icon.Text = goal.icon or "🎯"
	label.Text = goal.text
	detail.Text = (goal.detail or "") .. (#goals > 1 and ("  (" .. index .. "/" .. #goals .. ")") or "")
	TweenService:Create(fill, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(math.clamp(goal.progress or 0, 0, 1), 0, 1, 0),
	}):Play()
	lastSeen = { text = goal.text, progress = goal.progress or 0 }
end

-- The moment a goal is reached: the pill fills, ticks, swells a little and
-- then takes itself away. Nothing is claimed and nothing is tapped.
local function celebrate(goal)
	celebrating = true
	tucked = false
	pill.Visible = true
	-- An emoji, not the dingbat tick: a glyph Gotham lacks renders as nothing
	-- at all, which is how the cat rename button went missing for a day.
	icon.Text = "✅"
	label.Text = goal.text
	detail.Text = "Done"
	stroke.Color = GREEN
	TweenService:Create(fill, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
	}):Play()

	local pop = Instance.new("UIScale")
	pop.Parent = pill
	TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.07 }):Play()
	task.delay(0.22, function()
		if pop.Parent then
			TweenService:Create(pop, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)

	task.delay(FLOURISH_SECONDS, function()
		if pop.Parent then
			pop:Destroy()
		end
		stroke.Color = LAVENDER
		celebrating = false
		lastSeen = nil
		quietUntil = os.clock() + QUIET_SECONDS
		pill.Visible = false
	end)
end

local function refresh()
	local ok, result = pcall(function()
		return GetGoals:InvokeServer()
	end)
	if ok and type(result) == "table" then
		local current = goals[index] and goals[index].text

		-- Did the goal the player was looking at just get finished?
		local stillThere = false
		for _, goal in ipairs(result) do
			if lastSeen and goal.text == lastSeen.text then
				stillThere = true
				break
			end
		end
		local finished = lastSeen and not stillThere and lastSeen.progress >= DONE_AT

		goals = result
		index = 1
		-- Stay on the goal the player was reading if it is still there
		for i, goal in ipairs(goals) do
			if goal.text == current then
				index = i
				break
			end
		end

		if finished then
			celebrate({ text = lastSeen.text })
			return
		end
	end
	show()
end

pill.MouseButton1Click:Connect(function()
	if celebrating then
		return
	end
	-- Tapping is the player asking, so it ends the quiet spell early
	quietUntil = 0
	if #goals > 0 then
		index = index % #goals + 1
	end
	show()
	task.delay(0.2, refresh)
end)

hide.MouseButton1Click:Connect(function()
	tucked = true
	pill.Visible = false
end)

task.spawn(function()
	task.wait(6)
	refresh()
	while true do
		task.wait(30)
		if not tucked then
			refresh()
		end
	end
end)
