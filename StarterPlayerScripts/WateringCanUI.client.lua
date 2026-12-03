-- WateringCanUI.client.lua (StarterPlayerScripts)
-- A small pill under the currency pills that shows how much water is left
-- in the watering can. The level lives in the player's WaterCan and
-- WaterCanMax attributes, set by WateringWell on the server.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local WATER = Color3.fromRGB(120, 190, 235)
local EMPTY = Color3.fromRGB(226, 218, 206)
local WARN = Color3.fromRGB(240, 170, 170)

local gui = Instance.new("ScreenGui")
gui.Name = "WateringCanGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = playerGui

local pill = Instance.new("Frame")
pill.Name = "CanPill"
pill.Position = UDim2.new(0, 10, 0, 108)
pill.Size = UDim2.new(0, 150, 0, 30)
pill.BackgroundColor3 = CREAM
pill.BorderSizePixel = 0
pill.Parent = gui
local pillCorner = Instance.new("UICorner")
pillCorner.CornerRadius = UDim.new(0, 15)
pillCorner.Parent = pill

local label = Instance.new("TextLabel")
label.Name = "Label"
label.BackgroundTransparency = 1
label.Position = UDim2.new(0, 12, 0, 0)
label.Size = UDim2.new(0, 34, 1, 0)
label.Font = Enum.Font.GothamBold
label.TextSize = 12
label.TextColor3 = TEXT
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = "Can"
label.Parent = pill

local drops = Instance.new("Frame")
drops.Name = "Drops"
drops.BackgroundTransparency = 1
drops.Position = UDim2.new(0, 46, 0.5, -6)
drops.Size = UDim2.new(1, -56, 0, 12)
drops.Parent = pill
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = drops

local dots = {}
local function update()
	local max = player:GetAttribute("WaterCanMax") or 6
	local left = player:GetAttribute("WaterCan") or max
	for index = 1, math.max(max, #dots) do
		local dot = dots[index]
		if index <= max and not dot then
			dot = Instance.new("Frame")
			dot.Name = "Drop" .. index
			dot.LayoutOrder = index
			dot.Size = UDim2.new(0, 12, 0, 12)
			dot.BorderSizePixel = 0
			dot.Parent = drops
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = dot
			dots[index] = dot
		end
		if dot then
			dot.Visible = index <= max
			dot.BackgroundColor3 = index <= left and WATER or EMPTY
		end
	end
	-- The pill grows with the can. A fully upgraded can holds fifteen, and at
	-- the fixed width the last drops drew outside the cream.
	pill.Size = UDim2.new(0, 56 + max * 16, 0, 30)

	-- An empty can blushes so the player notices
	TweenService:Create(pill, TweenInfo.new(0.3), { BackgroundColor3 = left <= 0 and WARN or CREAM }):Play()
	label.Text = left <= 0 and "Dry" or "Can"
end

player:GetAttributeChangedSignal("WaterCan"):Connect(update)
player:GetAttributeChangedSignal("WaterCanMax"):Connect(update)

-- Tapping the pill opens the tools card. Running out of water is exactly the
-- moment somebody wonders whether the can can be made bigger, and the answer
-- being under the thing that just ran out beats it being four taps away in a
-- menu.
local tap = Instance.new("TextButton")
tap.Name = "OpenTools"
tap.Size = UDim2.fromScale(1, 1)
tap.BackgroundTransparency = 1
tap.Text = ""
tap.ZIndex = 10
tap.Parent = pill
tap.Activated:Connect(function()
	local dock = _G.CatBloomDock
	if dock and dock.Tools then
		dock.Tools()
	end
end)
update()
