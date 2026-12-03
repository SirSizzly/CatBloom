-- AdminUI.client.lua (StarterPlayerScripts)
-- A testing panel that only shows for accounts on the server's admin list.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local AdminCommand = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminCommand", 30)
if not AdminCommand then
	return
end
local okCheck, check = pcall(function()
	return AdminCommand:InvokeServer("IsAdmin")
end)
if not okCheck or type(check) ~= "table" or not check.admin then
	return
end

local BUTTONS = {
	{ "Everything", "Give me everything" }, { "Petals", "1M Petals + Dewdrops" },
	{ "Seeds", "All seeds x3" }, { "Flowers", "All flowers" },
	{ "Cats", "All cats (bag)" }, { "Butterflies", "All butterflies" },
	{ "Decor", "All decorations" }, { "Land", "Unlock all land" }, { "PlantAll", "Plant every plot, grown" },
	{ "Grow", "Finish growing" }, { "ClearGarden", "Empty every plot" },
	{ "ClearCats", "Forget my cats" }, { "FreshStart", "Wipe save (new player)" }, { "SpawnCats", "Cats visit garden" },
	{ "SpawnButterfly", "Spawn a butterfly" }, { "SkipTutorial", "Skip tutorial" },
	{ "ReplayTutorial", "Replay tutorial" }, { "EndReplay", "End replay, restore" },
	{ "ResetTools", "Reset tools, refund" },
	{ "Day", "Midday" }, { "Dusk", "Dusk" }, { "Night", "Night" }, { "WeatherSunny", "Sunny" },
	{ "WeatherRain", "Rain" }, { "WeatherStorm", "Storm" }, { "WeatherSnow", "Snow" }, { "WeatherFog", "Fog" },
}

local gui = Instance.new("ScreenGui")
gui.Name = "AdminGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local open = Instance.new("TextButton")
open.Name = "AdminOpen"
open.Size = UDim2.new(0, 90, 0, 32)
open.Position = UDim2.new(1, -10, 0, 96)
open.AnchorPoint = Vector2.new(1, 0)
open.BackgroundColor3 = Color3.fromRGB(200, 180, 235)
open.Text = "Admin"
open.TextColor3 = Color3.fromRGB(70, 56, 90)
open.TextSize = 14
open.Font = Enum.Font.FredokaOne
open.Parent = gui
local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 16)
openCorner.Parent = open

local panel = Instance.new("Frame")
panel.Name = "AdminPanel"
panel.Size = UDim2.new(0, 460, 0, 460)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = Color3.fromRGB(255, 249, 240)
panel.Visible = false
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 36)
title.Position = UDim2.new(0, 16, 0, 8)
title.BackgroundTransparency = 1
title.Text = "Admin tools"
title.TextColor3 = Color3.fromRGB(92, 74, 60)
title.TextSize = 20
title.Font = Enum.Font.FredokaOne
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 30, 0, 30)
close.Position = UDim2.new(1, -10, 0, 10)
close.AnchorPoint = Vector2.new(1, 0)
close.BackgroundColor3 = Color3.fromRGB(225, 120, 120)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 14
close.Font = Enum.Font.FredokaOne
close.Parent = panel
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = close

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -32, 0, 34)
status.Position = UDim2.new(0, 16, 1, -42)
status.BackgroundTransparency = 1
status.Text = "Pick a tool."
status.TextColor3 = Color3.fromRGB(120, 150, 110)
status.TextSize = 13
status.TextWrapped = true
status.Font = Enum.Font.GothamMedium
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -32, 1, -100)
list.Position = UDim2.new(0, 16, 0, 50)
list.BackgroundTransparency = 1
list.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.25, -6, 0, 50)
grid.CellPadding = UDim2.new(0, 8, 0, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

for order, entry in ipairs(BUTTONS) do
	local button = Instance.new("TextButton")
	button.LayoutOrder = order
	button.BackgroundColor3 = order == 1 and Color3.fromRGB(180, 220, 160) or Color3.fromRGB(240, 232, 220)
	button.Text = entry[2]
	button.TextColor3 = Color3.fromRGB(80, 62, 52)
	button.TextSize = 12
	button.TextWrapped = true
	button.Font = Enum.Font.GothamMedium
	button.Parent = list
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	button.MouseButton1Click:Connect(function()
		status.Text = "Working..."
		local ok, result = pcall(function()
			return AdminCommand:InvokeServer(entry[1])
		end)
		status.Text = ok and type(result) == "table" and tostring(result.message) or "No answer from the server."
	end)
end

open.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
end)
close.MouseButton1Click:Connect(function()
	panel.Visible = false
end)
