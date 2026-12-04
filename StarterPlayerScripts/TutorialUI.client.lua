-- TutorialUI.client.lua (StarterPlayerScripts)
-- Tutorial overlay with spotlight, Curator dialogue, and progress dots for CatBloom

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TutorialStepRemote = Remotes:WaitForChild("TutorialStep")
local TutorialActionRemote = Remotes:WaitForChild("TutorialAction")
local TutorialSkipRemote = Remotes:WaitForChild("TutorialSkip")
local GetTutorialState = Remotes:WaitForChild("GetTutorialState")

-- Colors
local COLORS = {
	overlayDark = Color3.fromRGB(30, 25, 20),
	dialogueBg = Color3.fromRGB(255, 250, 240),
	dialogueBorder = Color3.fromRGB(210, 195, 175),
	textPrimary = Color3.fromRGB(80, 70, 60),
	textSecondary = Color3.fromRGB(140, 130, 120),
	curatorName = Color3.fromRGB(120, 170, 110),
	nextButton = Color3.fromRGB(160, 210, 140),
	nextButtonHover = Color3.fromRGB(140, 190, 120),
	skipButton = Color3.fromRGB(200, 190, 180),
	dotActive = Color3.fromRGB(160, 210, 140),
	dotInactive = Color3.fromRGB(200, 195, 185),
	dotCompleted = Color3.fromRGB(120, 180, 100),
	portraitBg = Color3.fromRGB(230, 245, 220),
}

local OVERLAY_TRANSPARENCY = 1   -- The world stays fully visible during the tutorial
local TOTAL_STEPS = 14

-- State
local currentStepIndex = 0
local isActive = false
local canSkip = false

-- A step that asks for an action hides Next, so the only way past it is to do
-- the thing or to skip the tutorial outright. If the step sits unfinished long
-- enough that something is probably broken, the server unlocks Next and this
-- ticket is how the client knows when to show it again.
local unlockTicket = 0

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TutorialGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 100
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Dark overlay (semi-transparent)
local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = COLORS.overlayDark
overlay.BackgroundTransparency = 1
overlay.ZIndex = 1
overlay.Parent = screenGui

-- Progress dots container (top center)
local dotsContainer = Instance.new("Frame")
dotsContainer.Name = "ProgressDots"
dotsContainer.Size = UDim2.new(0, TOTAL_STEPS * 18, 0, 20)
dotsContainer.Position = UDim2.new(0.5, 0, 0, 20)
dotsContainer.AnchorPoint = Vector2.new(0.5, 0)
dotsContainer.BackgroundTransparency = 1
dotsContainer.ZIndex = 10
dotsContainer.Visible = false   -- No progress dots, just Next and Skip
dotsContainer.Parent = screenGui

local dotsLayout = Instance.new("UIListLayout")
dotsLayout.FillDirection = Enum.FillDirection.Horizontal
dotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
dotsLayout.Padding = UDim.new(0, 6)
dotsLayout.Parent = dotsContainer

-- Create progress dots
local dots = {}
for i = 1, TOTAL_STEPS do
	local dot = Instance.new("Frame")
	dot.Name = "Dot" .. i
	dot.Size = UDim2.new(0, 10, 0, 10)
	dot.BackgroundColor3 = COLORS.dotInactive
	dot.ZIndex = 10
	dot.Parent = dotsContainer

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = dot

	dots[i] = dot
end

-- Dialogue box (bottom of screen)
local dialogueFrame = Instance.new("Frame")
dialogueFrame.Name = "DialogueBox"
dialogueFrame.Size = UDim2.new(0.9, 0, 0, 122)
dialogueFrame.Position = UDim2.new(0.5, 0, 1, 10)
dialogueFrame.AnchorPoint = Vector2.new(0.5, 1)
dialogueFrame.BackgroundColor3 = COLORS.dialogueBg
dialogueFrame.ZIndex = 10
dialogueFrame.Parent = screenGui

local dialogueLimit = Instance.new("UISizeConstraint")
dialogueLimit.MaxSize = Vector2.new(460, 122)
dialogueLimit.Parent = dialogueFrame

local dialogueCorner = Instance.new("UICorner")
dialogueCorner.CornerRadius = UDim.new(0, 14)
dialogueCorner.Parent = dialogueFrame

local dialogueStroke = Instance.new("UIStroke")
dialogueStroke.Color = COLORS.dialogueBorder
dialogueStroke.Thickness = 2
dialogueStroke.Parent = dialogueFrame

-- Curator portrait area (left side of dialogue)
local portraitFrame = Instance.new("Frame")
portraitFrame.Name = "Portrait"
portraitFrame.Size = UDim2.new(0, 64, 0, 64)
portraitFrame.Position = UDim2.new(0, 12, 0.5, 0)
portraitFrame.AnchorPoint = Vector2.new(0, 0.5)
portraitFrame.BackgroundColor3 = COLORS.portraitBg
portraitFrame.ZIndex = 11
portraitFrame.Parent = dialogueFrame

local portraitCorner = Instance.new("UICorner")
portraitCorner.CornerRadius = UDim.new(0, 10)
portraitCorner.Parent = portraitFrame

-- Curator portrait placeholder (a simple icon label)
local portraitIcon = Instance.new("TextLabel")
portraitIcon.Name = "Icon"
portraitIcon.Size = UDim2.new(1, 0, 1, 0)
portraitIcon.BackgroundTransparency = 1
portraitIcon.Text = "C"
portraitIcon.TextColor3 = COLORS.curatorName
portraitIcon.TextSize = 32
portraitIcon.Font = Enum.Font.GothamBold
portraitIcon.ZIndex = 12
portraitIcon.Parent = portraitFrame

-- The Curator herself, shown in the portrait box
local portraitView = Instance.new("ViewportFrame")
portraitView.Name = "CuratorView"
portraitView.Size = UDim2.new(1, 0, 1, 0)
portraitView.BackgroundTransparency = 1
portraitView.Ambient = Color3.fromRGB(200, 200, 200)
portraitView.LightColor = Color3.fromRGB(255, 255, 255)
portraitView.ZIndex = 12
portraitView.Parent = portraitFrame

task.spawn(function()
	local portraits = ReplicatedStorage:WaitForChild("NPCPortraits", 15)
	local source = portraits and portraits:FindFirstChild("Curator")
	if not source then
		return
	end
	local figure = source:Clone()
	for _, item in ipairs(figure:GetDescendants()) do
		if item:IsA("BillboardGui") then
			item:Destroy()
		end
	end
	figure.Parent = portraitView
	local head = figure:FindFirstChild("Head")
	local focus = head and head.Position or figure:GetPivot().Position
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- The figure faces -Z, so the camera stands in front of her on that side
	camera.CFrame = CFrame.new(focus + Vector3.new(0, 0.4, -8.5), focus + Vector3.new(0, 0.1, 0))
	camera.Parent = portraitView
	portraitView.CurrentCamera = camera
	portraitIcon.Visible = false
end)

-- Curator name label
local nameLabel = Instance.new("TextLabel")
nameLabel.Name = "CuratorName"
nameLabel.Size = UDim2.new(0, 100, 0, 18)
nameLabel.Position = UDim2.new(0, 86, 0, 8)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = "Curator Bloom"
nameLabel.TextColor3 = COLORS.curatorName
nameLabel.TextSize = 14
nameLabel.Font = Enum.Font.GothamBold
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.ZIndex = 11
nameLabel.Parent = dialogueFrame

-- Dialogue text
local dialogueText = Instance.new("TextLabel")
dialogueText.Name = "DialogueText"
dialogueText.Size = UDim2.new(1, -100, 1, -78)
dialogueText.Position = UDim2.new(0, 86, 0, 26)
dialogueText.BackgroundTransparency = 1
dialogueText.Text = ""
dialogueText.TextColor3 = COLORS.textPrimary
dialogueText.TextSize = 13
dialogueText.Font = Enum.Font.Gotham
dialogueText.TextXAlignment = Enum.TextXAlignment.Left
dialogueText.TextYAlignment = Enum.TextYAlignment.Top
dialogueText.TextWrapped = true
dialogueText.TextScaled = true
local dialogueTextLimit = Instance.new("UITextSizeConstraint")
dialogueTextLimit.MaxTextSize = 14
dialogueTextLimit.MinTextSize = 9
dialogueTextLimit.Parent = dialogueText
dialogueText.ZIndex = 11
dialogueText.Parent = dialogueFrame

-- Next button (bottom right of dialogue)
local nextButton = Instance.new("TextButton")
nextButton.Name = "NextButton"
nextButton.Size = UDim2.new(0, 78, 0, 44)
nextButton.Position = UDim2.new(1, -15, 1, -15)
nextButton.AnchorPoint = Vector2.new(1, 1)
nextButton.BackgroundColor3 = COLORS.nextButton
nextButton.Text = "Next"
nextButton.TextColor3 = Color3.fromRGB(255, 255, 255)
nextButton.TextSize = 14
nextButton.Font = Enum.Font.GothamBold
nextButton.ZIndex = 12
nextButton.Visible = false
nextButton.Parent = dialogueFrame

local nextBtnCorner = Instance.new("UICorner")
nextBtnCorner.CornerRadius = UDim.new(0, 8)
nextBtnCorner.Parent = nextButton

-- Waiting indicator (shown when waiting for player action, hidden when Next is visible)
local waitingLabel = Instance.new("TextLabel")
waitingLabel.Name = "WaitingLabel"
-- Sits to the left of the Skip button, which lives at -84 and is 96 wide,
-- so it must end before -180 or the two draw on top of each other
waitingLabel.Size = UDim2.new(0, 200, 0, 20)
waitingLabel.Position = UDim2.new(1, -192, 1, -17)
waitingLabel.AnchorPoint = Vector2.new(1, 1)
waitingLabel.BackgroundTransparency = 1
waitingLabel.Text = "Do the thing above to carry on"
waitingLabel.TextColor3 = COLORS.textSecondary
waitingLabel.TextSize = 11
waitingLabel.Font = Enum.Font.GothamMedium
waitingLabel.TextXAlignment = Enum.TextXAlignment.Right
waitingLabel.TextTruncate = Enum.TextTruncate.AtEnd
waitingLabel.ZIndex = 12
waitingLabel.Visible = false
waitingLabel.Parent = dialogueFrame

-- Skip button (top right of screen, subtle)
local skipButton = Instance.new("TextButton")
skipButton.Name = "SkipButton"
skipButton.Size = UDim2.new(0, 104, 0, 44)
skipButton.Position = UDim2.new(1, -84, 1, -18)
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.BackgroundColor3 = COLORS.skipButton
skipButton.BackgroundTransparency = 0.3
skipButton.Text = "Skip tutorial"
skipButton.TextColor3 = COLORS.textSecondary
skipButton.TextSize = 12
skipButton.Font = Enum.Font.Gotham
skipButton.ZIndex = 12
skipButton.Visible = true
skipButton.Parent = dialogueFrame

local skipCorner = Instance.new("UICorner")
skipCorner.CornerRadius = UDim.new(0, 6)
skipCorner.Parent = skipButton

-- Typewriter text effect
local typewriterActive = false
local fullText = ""

-- The whole line is set at once and revealed letter by letter, so the text
-- size is settled from the start and does not jump while it types
local function typewriteText(label, text, speed)
	typewriterActive = true
	fullText = text
	label.Text = text
	label.MaxVisibleGraphemes = 0
	-- The Curator's blips, the same voice he has when you talk to him on the
	-- street. Letters only and one every third, so it carries word rhythm.
	local since = 0
	for i = 1, #text do
		if not typewriterActive or label.Text ~= text then
			break
		end
		label.MaxVisibleGraphemes = i
		local byte = text:byte(i) or 32
		local letter = (byte >= 65 and byte <= 90) or (byte >= 97 and byte <= 122)
		if letter then
			since = since + 1
			if since >= 3 then
				since = 0
				if _G.CatBloomSound and _G.CatBloomSound.Blip then
					_G.CatBloomSound.Blip(0.74 * (0.88 + ((byte * 7) % 25) / 100))
				end
			end
		end
		task.wait(speed or 0.025)
	end
	if label.Text == text then
		label.MaxVisibleGraphemes = -1
		typewriterActive = false
	end
end

-- Skip typewriter on tap
dialogueFrame.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if typewriterActive then
			typewriterActive = false
			dialogueText.Text = fullText
			dialogueText.MaxVisibleGraphemes = -1
		end
	end
end)

-- Update progress dots
local function updateDots(stepIndex)
	for i, dot in ipairs(dots) do
		if i < stepIndex then
			dot.BackgroundColor3 = COLORS.dotCompleted
			dot.Size = UDim2.new(0, 10, 0, 10)
		elseif i == stepIndex then
			dot.BackgroundColor3 = COLORS.dotActive
			dot.Size = UDim2.new(0, 12, 0, 12)
		else
			dot.BackgroundColor3 = COLORS.dotInactive
			dot.Size = UDim2.new(0, 10, 0, 10)
		end
	end
end

-- Show a tutorial step
local function showStep(stepData)
	if not stepData then
		return
	end

	isActive = true
	currentStepIndex = stepData.stepIndex or 1
	screenGui.Enabled = true

	-- Fade in overlay
	TweenService:Create(overlay, TweenInfo.new(0.4), {
		BackgroundTransparency = OVERLAY_TRANSPARENCY
	}):Play()

	-- Slide dialogue box up into view
	TweenService:Create(dialogueFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		Position = UDim2.new(0.5, 0, 1, -80)   -- Sits just above the menu dock
	}):Play()

	-- Update dots
	updateDots(currentStepIndex)

	-- A talk step gets Next. A step that asks for an action gets the waiting
	-- line instead, until the player does it or the server unlocks the step.
	unlockTicket = unlockTicket + 1
	local ticket = unlockTicket
	local left = stepData.unlockIn
	if stepData.needsAction and left and left > 0 then
		nextButton.Visible = false
		waitingLabel.Text = stepData.waitingText or "Do the thing above to carry on"
		waitingLabel.Visible = true
		task.delay(left, function()
			if ticket ~= unlockTicket or not isActive then return end
			nextButton.Visible = true
			waitingLabel.Visible = false
		end)
	else
		nextButton.Visible = true
		waitingLabel.Visible = false
	end

	-- Show skip button if allowed
	skipButton.Visible = true
	canSkip = true

	-- Typewrite the dialogue
	task.spawn(function()
		typewriteText(dialogueText, stepData.dialogueText or "", 0.025)
	end)
end

-- Hide the tutorial overlay
local function hideTutorial()
	isActive = false

	TweenService:Create(overlay, TweenInfo.new(0.3), {
		BackgroundTransparency = 1
	}):Play()

	TweenService:Create(dialogueFrame, TweenInfo.new(0.3), {
		Position = UDim2.new(0.5, 0, 1, 150)
	}):Play()

	task.delay(0.4, function()
		if not isActive then
			screenGui.Enabled = false
		end
	end)
end

-- Next button handler
nextButton.MouseButton1Click:Connect(function()
	if not isActive or not nextButton.Visible then
		return
	end
	-- The server decides whether this is allowed. It refuses on an action step
	-- and answers with still_waiting, which puts the waiting line back.
	TutorialActionRemote:FireServer("next_pressed")
end)

-- Skip button handler
skipButton.MouseButton1Click:Connect(function()
	if not isActive or not canSkip then
		return
	end
	TutorialSkipRemote:FireServer()
end)

-- Listen for server tutorial step updates
TutorialStepRemote.OnClientEvent:Connect(function(data)
	if not data then
		return
	end

	if data.action == "still_waiting" then
		-- The server refused a Next on a step that still wants an action.
		-- Put the button away again and say what is wanted.
		nextButton.Visible = false
		waitingLabel.Text = data.waitingText or "Do the thing above to carry on"
		waitingLabel.Visible = true
		local left = data.unlockIn or 0
		if left > 0 then
			unlockTicket = unlockTicket + 1
			local ticket = unlockTicket
			task.delay(left, function()
				if ticket ~= unlockTicket or not isActive then return end
				nextButton.Visible = true
				waitingLabel.Visible = false
			end)
		end
		return
	end

	if data.action == "complete" then
		-- Tutorial finished
		hideTutorial()

		-- Show a brief completion message
		task.delay(0.5, function()
			local completeGui = Instance.new("ScreenGui")
			completeGui.Name = "TutorialComplete"
			completeGui.ResetOnSpawn = false
			completeGui.DisplayOrder = 101
			completeGui.Parent = playerGui

			local completeFrame = Instance.new("Frame")
			completeFrame.Size = UDim2.new(0, 280, 0, 80)
			completeFrame.Position = UDim2.new(0.5, 0, 0.4, 0)
			completeFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			completeFrame.BackgroundColor3 = COLORS.dialogueBg
			completeFrame.Parent = completeGui

			local completeCorner = Instance.new("UICorner")
			completeCorner.CornerRadius = UDim.new(0, 12)
			completeCorner.Parent = completeFrame

			local completeStroke = Instance.new("UIStroke")
			completeStroke.Color = COLORS.curatorName
			completeStroke.Thickness = 2
			completeStroke.Parent = completeFrame

			local completeText = Instance.new("TextLabel")
			completeText.Size = UDim2.new(1, -20, 1, -10)
			completeText.Position = UDim2.new(0, 10, 0, 5)
			completeText.BackgroundTransparency = 1
			completeText.TextColor3 = COLORS.textPrimary
			completeText.TextSize = 16
			completeText.Font = Enum.Font.GothamBold
			completeText.TextWrapped = true
			completeText.Parent = completeFrame

			if data.skipped then
				completeText.Text = "Tutorial skipped. Your starter rewards have been added. Happy gardening!"
			else
				completeText.Text = "Tutorial complete! Your starter pack and a friendly Tabby cat are waiting. Happy gardening!"
			end

			-- Scale in
			completeFrame.Size = UDim2.new(0, 0, 0, 0)
			TweenService:Create(completeFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
				Size = UDim2.new(0, 280, 0, 80)
			}):Play()

			-- Auto dismiss
			task.delay(4, function()
				TweenService:Create(completeFrame, TweenInfo.new(0.3), {
					BackgroundTransparency = 1,
				}):Play()
				TweenService:Create(completeText, TweenInfo.new(0.3), {
					TextTransparency = 1,
				}):Play()
				task.wait(0.4)
				completeGui:Destroy()
			end)
		end)
		return
	end

	if data.action == "show_step" then
		showStep(data)
		return
	end
end)

-- On join, check tutorial state and start if needed
task.spawn(function()
	task.wait(2)
	for _ = 1, 20 do
		local state = GetTutorialState:InvokeServer()
		if state and state.loading then
			task.wait(2)
		else
			if state and not state.completed and not isActive then
				showStep(state)
			end
			break
		end
	end
end)
