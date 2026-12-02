-- ButterflyCatchUI.client.lua (StarterPlayerScripts)
-- Butterfly catching minigame for Wildbloom
-- Shows indicator, timed catch window, and rarity reveal

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ButterflySpawnedRemote = Remotes:WaitForChild("ButterflySpawned")
local AttemptCatchRemote = Remotes:WaitForChild("AttemptCatch")
local ButterflyCaughtRemote = Remotes:WaitForChild("ButterflyCaught")
local ButterflyCatchFailedRemote = Remotes:WaitForChild("ButterflyCatchFailed")

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ButterflyCatchGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- State
local activeButterflyId = nil
local catchWindowActive = false
local catchTimeRemaining = 0
local catchDuration = 0
local butterflyWorldPosition = nil

-- ===== DIRECTION INDICATOR =====
-- Arrow pointing toward butterfly in world when player is not close enough
local indicator = Instance.new("Frame")
indicator.Name = "ButterflyIndicator"
indicator.Size = UDim2.new(0, 150, 0, 36)
indicator.AnchorPoint = Vector2.new(0.5, 0.5)
indicator.BackgroundColor3 = Color3.fromRGB(255, 249, 240)
indicator.Visible = false
indicator.ZIndex = 50
indicator.Parent = screenGui

local indicatorCorner = Instance.new("UICorner")
indicatorCorner.CornerRadius = UDim.new(1, 0)
indicatorCorner.Parent = indicator

local indicatorStroke = Instance.new("UIStroke")
indicatorStroke.Color = Color3.fromRGB(208, 188, 240)
indicatorStroke.Thickness = 2
indicatorStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
indicatorStroke.Parent = indicator

-- A little butterfly that rocks from side to side
local indicatorIcon = Instance.new("TextLabel")
indicatorIcon.Size = UDim2.new(0, 34, 1, 0)
indicatorIcon.Position = UDim2.new(0, 6, 0, 0)
indicatorIcon.BackgroundTransparency = 1
indicatorIcon.Text = "🦋"
indicatorIcon.TextSize = 22
indicatorIcon.Font = Enum.Font.GothamBold
indicatorIcon.ZIndex = 51
indicatorIcon.Rotation = -10
indicatorIcon.Parent = indicator
TweenService:Create(indicatorIcon, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 10 }):Play()

local indicatorPulse = Instance.new("TextLabel")
indicatorPulse.Name = "PulseText"
indicatorPulse.Size = UDim2.new(1, -48, 1, 0)
indicatorPulse.Position = UDim2.new(0, 42, 0, 0)
indicatorPulse.BackgroundTransparency = 1
indicatorPulse.Text = "A butterfly!"
indicatorPulse.TextColor3 = Color3.fromRGB(92, 74, 60)
indicatorPulse.TextSize = 14
indicatorPulse.Font = Enum.Font.FredokaOne
indicatorPulse.TextXAlignment = Enum.TextXAlignment.Left
indicatorPulse.ZIndex = 51
indicatorPulse.Parent = indicator

-- ===== CATCH PROMPT =====
local catchPrompt = Instance.new("Frame")
catchPrompt.Name = "CatchPrompt"
catchPrompt.Size = UDim2.new(0, 200, 0, 140)
catchPrompt.Position = UDim2.new(0.5, 0, 0.3, 0)
catchPrompt.AnchorPoint = Vector2.new(0.5, 0.5)
catchPrompt.BackgroundColor3 = COLORS.panel
catchPrompt.BackgroundTransparency = 0.05
catchPrompt.Visible = false
catchPrompt.ZIndex = 60
catchPrompt.Parent = screenGui

local promptCorner = Instance.new("UICorner")
promptCorner.CornerRadius = UDim.new(0, 12)
promptCorner.Parent = catchPrompt

local promptStroke = Instance.new("UIStroke")
promptStroke.Color = COLORS.weeklyAccent
promptStroke.Thickness = 2
promptStroke.Parent = catchPrompt

local catchTitle = Instance.new("TextLabel")
catchTitle.Size = UDim2.new(1, 0, 0, 24)
catchTitle.Position = UDim2.new(0, 0, 0, 10)
catchTitle.BackgroundTransparency = 1
catchTitle.Text = "Butterfly spotted!"
catchTitle.TextColor3 = COLORS.weeklyAccent
catchTitle.TextSize = 15
catchTitle.Font = Enum.Font.GothamBold
catchTitle.ZIndex = 61
catchTitle.Parent = catchPrompt

-- Timer ring (shrinking circle representing remaining time)
local timerBg = Instance.new("Frame")
timerBg.Name = "TimerBg"
timerBg.Size = UDim2.new(0, 60, 0, 60)
timerBg.Position = UDim2.new(0.5, 0, 0.5, -4)
timerBg.AnchorPoint = Vector2.new(0.5, 0.5)
timerBg.BackgroundColor3 = COLORS.progressBg
timerBg.ZIndex = 61
timerBg.Parent = catchPrompt

local timerBgCorner = Instance.new("UICorner")
timerBgCorner.CornerRadius = UDim.new(1, 0)
timerBgCorner.Parent = timerBg

local timerFill = Instance.new("Frame")
timerFill.Name = "TimerFill"
timerFill.Size = UDim2.new(1, 0, 1, 0)
timerFill.BackgroundColor3 = COLORS.weeklyAccent
timerFill.ZIndex = 62
timerFill.Parent = timerBg

local timerFillCorner = Instance.new("UICorner")
timerFillCorner.CornerRadius = UDim.new(1, 0)
timerFillCorner.Parent = timerFill

local timerText = Instance.new("TextLabel")
timerText.Size = UDim2.new(1, 0, 1, 0)
timerText.BackgroundTransparency = 1
timerText.Text = "TAP!"
timerText.TextColor3 = Color3.fromRGB(255, 255, 255)
timerText.TextSize = 14
timerText.Font = Enum.Font.GothamBold
timerText.ZIndex = 63
timerText.Parent = timerFill

-- Catch instruction
local catchInstr = Instance.new("TextLabel")
catchInstr.Size = UDim2.new(1, 0, 0, 18)
catchInstr.Position = UDim2.new(0, 0, 1, -24)
catchInstr.BackgroundTransparency = 1
catchInstr.Text = "Tap anywhere to swing net!"
catchInstr.TextColor3 = COLORS.textSecondary
catchInstr.TextSize = 10
catchInstr.Font = Enum.Font.Gotham
catchInstr.ZIndex = 61
catchInstr.Parent = catchPrompt

-- ===== RESULT OVERLAY =====
local resultOverlay = Instance.new("Frame")
resultOverlay.Name = "ResultOverlay"
resultOverlay.Size = UDim2.new(0, 240, 0, 120)
resultOverlay.Position = UDim2.new(0.5, 0, 0.4, 0)
resultOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
resultOverlay.BackgroundColor3 = COLORS.panel
resultOverlay.Visible = false
resultOverlay.ZIndex = 70
resultOverlay.Parent = screenGui

local resultCorner = Instance.new("UICorner")
resultCorner.CornerRadius = UDim.new(0, 12)
resultCorner.Parent = resultOverlay

local resultTitle = Instance.new("TextLabel")
resultTitle.Name = "Title"
resultTitle.Size = UDim2.new(1, 0, 0, 30)
resultTitle.Position = UDim2.new(0, 0, 0, 10)
resultTitle.BackgroundTransparency = 1
resultTitle.Text = "Caught!"
resultTitle.TextSize = 20
resultTitle.Font = Enum.Font.GothamBold
resultTitle.ZIndex = 71
resultTitle.Parent = resultOverlay

local resultName = Instance.new("TextLabel")
resultName.Name = "ButterflyName"
resultName.Size = UDim2.new(1, 0, 0, 24)
resultName.Position = UDim2.new(0, 0, 0, 44)
resultName.BackgroundTransparency = 1
resultName.Text = ""
resultName.TextSize = 16
resultName.Font = Enum.Font.GothamBold
resultName.ZIndex = 71
resultName.Parent = resultOverlay

local resultRarity = Instance.new("TextLabel")
resultRarity.Name = "Rarity"
resultRarity.Size = UDim2.new(1, 0, 0, 20)
resultRarity.Position = UDim2.new(0, 0, 0, 70)
resultRarity.BackgroundTransparency = 1
resultRarity.Text = ""
resultRarity.TextSize = 13
resultRarity.Font = Enum.Font.Gotham
resultRarity.ZIndex = 71
resultRarity.Parent = resultOverlay

-- ===== CATCH MECHANICS =====

local function showResult(success, butterflyData)
	catchPrompt.Visible = false
	resultOverlay.Visible = true

	if success and butterflyData then
		local rarityColor = RARITY_COLORS[butterflyData.rarity] or RARITY_COLORS.Common
		resultTitle.Text = "Caught!"
		resultTitle.TextColor3 = COLORS.accentDark
		resultName.Text = butterflyData.name or "Unknown Butterfly"
		resultName.TextColor3 = rarityColor
		resultRarity.Text = butterflyData.rarity or ""
		resultRarity.TextColor3 = rarityColor

		local resultStroke = resultOverlay:FindFirstChildOfClass("UIStroke")
		if not resultStroke then
			resultStroke = Instance.new("UIStroke")
			resultStroke.Parent = resultOverlay
		end
		resultStroke.Color = rarityColor
		resultStroke.Thickness = 2

		-- Flash effect
		resultOverlay.BackgroundColor3 = rarityColor
		TweenService:Create(resultOverlay, TweenInfo.new(0.5), {
			BackgroundColor3 = COLORS.panel
		}):Play()
	else
		resultTitle.Text = "It got away..."
		resultTitle.TextColor3 = COLORS.textSecondary
		resultName.Text = ""
		resultRarity.Text = ""

		local resultStroke = resultOverlay:FindFirstChildOfClass("UIStroke")
		if resultStroke then
			resultStroke.Color = COLORS.textSecondary
		end
	end

	-- Scale in
	resultOverlay.Size = UDim2.new(0, 10, 0, 10)
	TweenService:Create(resultOverlay, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
		Size = UDim2.new(0, 240, 0, 120)
	}):Play()

	-- Auto dismiss
	task.delay(3, function()
		TweenService:Create(resultOverlay, TweenInfo.new(0.2), {
			Size = UDim2.new(0, 10, 0, 10)
		}):Play()
		task.wait(0.3)
		resultOverlay.Visible = false
		resultOverlay.Size = UDim2.new(0, 240, 0, 120)
	end)
end

local function startCatchWindow(butterflyId, duration)
	catchWindowActive = true
	catchDuration = duration
	catchTimeRemaining = duration
	activeButterflyId = butterflyId

	indicator.Visible = false
	catchPrompt.Visible = true

	-- Animate timer shrinking
	timerFill.Size = UDim2.new(1, 0, 1, 0)
	TweenService:Create(timerFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.new(0, 0, 0, 0)
	}):Play()

	-- Color shift from calm to urgent
	TweenService:Create(timerFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		BackgroundColor3 = COLORS.danger
	}):Play()

	-- Timeout: missed the catch
	task.delay(duration, function()
		if catchWindowActive and activeButterflyId == butterflyId then
			catchWindowActive = false
			activeButterflyId = nil
			showResult(false, nil)
		end
	end)
end

local function attemptCatch()
	if not catchWindowActive or not activeButterflyId then
		return
	end

	catchWindowActive = false
	local butterflyId = activeButterflyId
	activeButterflyId = nil

	-- Screen flash for net swing
	local flash = Instance.new("Frame")
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	flash.BackgroundTransparency = 0.6
	flash.ZIndex = 100
	flash.Parent = screenGui

	TweenService:Create(flash, TweenInfo.new(0.2), {
		BackgroundTransparency = 1
	}):Play()
	task.delay(0.3, function()
		if flash.Parent then
			flash:Destroy()
		end
	end)

	-- Send catch attempt to server
	AttemptCatchRemote:FireServer(butterflyId)
end

-- Input handling for catch
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if catchWindowActive then
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			attemptCatch()
		end
	end
end)

-- ===== SERVER EVENTS =====

-- Butterfly spawned near player
ButterflySpawnedRemote.OnClientEvent:Connect(function(data)
	if activeButterflyId then
		return -- Already tracking one
	end

	-- The server names these instanceId and catchWindow
	data.butterflyId = data.butterflyId or data.instanceId
	data.catchDuration = data.catchDuration or data.catchWindow

	activeButterflyId = data.butterflyId
	butterflyWorldPosition = data.position -- Vector3

	-- Stop tracking once the server has despawned it, so the next one can appear
	local trackedId = data.butterflyId
	task.delay(data.despawnTime or 30, function()
		if activeButterflyId == trackedId then
			activeButterflyId = nil
			indicator.Visible = false
			catchPrompt.Visible = false
		end
	end)

	-- If player is close enough, start catch window immediately
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") and butterflyWorldPosition then
		local distance = (character.HumanoidRootPart.Position - butterflyWorldPosition).Magnitude
		if distance <= 20 then
			startCatchWindow(data.butterflyId, data.catchDuration or 3)
			return
		end
	end

	-- Otherwise show directional indicator
	indicator.Visible = true

	-- Poll distance until close enough or butterfly despawns
	task.spawn(function()
		local checkId = data.butterflyId
		while activeButterflyId == checkId do
			task.wait(0.2)
			local char = player.Character
			if char and char:FindFirstChild("HumanoidRootPart") and butterflyWorldPosition then
				local dist = (char.HumanoidRootPart.Position - butterflyWorldPosition).Magnitude

				-- Update indicator position on screen
				local screenPos, onScreen = camera:WorldToScreenPoint(butterflyWorldPosition)
				if onScreen then
					indicator.Position = UDim2.new(0, math.clamp(screenPos.X, 85, camera.ViewportSize.X - 85), 0, math.clamp(screenPos.Y, 30, camera.ViewportSize.Y - 80))
				else
					-- Off screen: clamp to edge
					local viewCenter = camera.ViewportSize / 2
					local dir = Vector2.new(screenPos.X - viewCenter.X, screenPos.Y - viewCenter.Y)
					if dir.Magnitude > 0 then
						dir = dir.Unit * math.min(dir.Magnitude, math.min(viewCenter.X, viewCenter.Y) - 30)
					end
					indicator.Position = UDim2.new(0, viewCenter.X + dir.X, 0, viewCenter.Y + dir.Y)
				end

				if dist <= 20 then
					indicator.Visible = false
					startCatchWindow(checkId, data.catchDuration or 3)
					return
				end
			end
		end
		indicator.Visible = false
	end)
end)

-- Catch result from server
ButterflyCaughtRemote.OnClientEvent:Connect(function(data)
	catchPrompt.Visible = false
	indicator.Visible = false
	activeButterflyId = nil
	showResult(true, data)
end)

ButterflyCatchFailedRemote.OnClientEvent:Connect(function(_data)
	catchPrompt.Visible = false
	indicator.Visible = false
	activeButterflyId = nil
	showResult(false, nil)
end)
