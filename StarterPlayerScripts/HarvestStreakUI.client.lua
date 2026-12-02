-- HarvestStreakUI.client.lua (StarterPlayerScripts)
-- A small pill under the Petal counter that shows a harvest streak: "x4"
-- and the bonus it is paying. It swells with every link and fades away
-- when the chain is left to break. The server decides the streak; this
-- only draws what it is told.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StreakRemote = Remotes:WaitForChild("HarvestStreak", 30)
if not StreakRemote then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local GOLD = Color3.fromRGB(246, 206, 110)
local ROSE = Color3.fromRGB(240, 170, 170)

local gui = Instance.new("ScreenGui")
gui.Name = "HarvestStreakGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- Sits in the free band under the Petal pill, left of the Today pill
local pill = Instance.new("TextLabel")
pill.Name = "StreakPill"
pill.AnchorPoint = Vector2.new(0, 0)
pill.Position = UDim2.fromOffset(10, 48)
pill.Size = UDim2.fromOffset(150, 28)
pill.BackgroundColor3 = CREAM
pill.BackgroundTransparency = 1
pill.TextTransparency = 1
pill.Font = Enum.Font.FredokaOne
pill.TextSize = 15
pill.TextColor3 = TEXT
pill.Text = ""
pill.Visible = false
pill.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = pill
local stroke = Instance.new("UIStroke")
stroke.Color = GOLD
stroke.Thickness = 2
stroke.Transparency = 1
stroke.Parent = pill
local scale = Instance.new("UIScale")
scale.Parent = pill

local token = 0

StreakRemote.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or type(data.count) ~= "number" then
		return
	end
	local count = data.count
	local bonus = math.floor(((data.multiplier or 1) - 1) * 100 + 0.5)
	token = token + 1
	local mine = token
	if count < 2 then
		-- One harvest is not a streak yet. Hide quietly if a chain just broke.
		if pill.Visible then
			TweenService:Create(pill, TweenInfo.new(0.25), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.delay(0.3, function()
				if token == mine then
					pill.Visible = false
				end
			end)
		end
		return
	end
	pill.Text = "x" .. count .. " streak   +" .. bonus .. "%"
	pill.Visible = true
	stroke.Color = count >= 11 and ROSE or GOLD
	TweenService:Create(pill, TweenInfo.new(0.12), { BackgroundTransparency = 0.05, TextTransparency = 0 }):Play()
	TweenService:Create(stroke, TweenInfo.new(0.12), { Transparency = 0 }):Play()
	-- A swell that grows a little with the chain
	scale.Scale = 1 + math.min(count, 11) * 0.03
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- Fade when the window closes with no more harvests
	task.delay((data.window or 6) + 0.2, function()
		if token == mine then
			TweenService:Create(pill, TweenInfo.new(0.5), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			task.delay(0.55, function()
				if token == mine then
					pill.Visible = false
				end
			end)
		end
	end)
end)
