-- FairyUI.client.lua (StarterPlayerScripts)
-- The fairy picker. Opens from the mushroom house on your own lot.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetFairy = Remotes:WaitForChild("GetFairy")
local SetFairy = Remotes:WaitForChild("SetFairy")

local gui = Instance.new("ScreenGui")
gui.Name = "FairyGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "FairyPanel"
panel.Size = UDim2.new(0, 420, 0, 300)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = Color3.fromRGB(255, 249, 240)
panel.Visible = false
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 40)
title.Position = UDim2.new(0, 16, 0, 8)
title.BackgroundTransparency = 1
title.Text = "Choose your garden fairy"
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
close.MouseButton1Click:Connect(function()
	panel.Visible = false
end)

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -32, 1, -70)
list.Position = UDim2.new(0, 16, 0, 56)
list.BackgroundTransparency = 1
list.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -6, 0.5, -6)
grid.CellPadding = UDim2.new(0, 12, 0, 12)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local function refresh()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local ok, info = pcall(function()
		return GetFairy:InvokeServer()
	end)
	if not ok or type(info) ~= "table" then
		return
	end
	for order, fairy in ipairs(info.types or {}) do
		local chosen = info.current == fairy.id
		local button = Instance.new("TextButton")
		button.LayoutOrder = order
		button.BackgroundColor3 = fairy.color
		button.Text = fairy.name .. "\n" .. fairy.gender .. (chosen and "  (yours)" or "")
		button.TextColor3 = Color3.fromRGB(80, 62, 52)
		button.TextSize = 18
		button.Font = Enum.Font.FredokaOne
		button.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = chosen and 4 or 0
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		button.MouseButton1Click:Connect(function()
			local done, result = pcall(function()
				return SetFairy:InvokeServer(fairy.id)
			end)
			if done and result and result.success then
				panel.Visible = false
			end
		end)
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name ~= "FairyPrompt" then
		return
	end
	local home = prompt:FindFirstAncestor("FairyHome")
	local lot = home and home.Parent
	if not lot or lot:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	refresh()
	panel.Visible = true
end)
