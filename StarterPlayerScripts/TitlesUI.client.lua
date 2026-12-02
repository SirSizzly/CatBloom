-- TitlesUI.client.lua (StarterPlayerScripts)
-- Picks the title shown over your head. One list: earned titles are bright
-- and tappable, the rest are dimmed with where they come from, so the list
-- doubles as a set of goals. Opened from More, Titles.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetTitles = Remotes:WaitForChild("GetTitles", 30)
local SetTitle = Remotes:WaitForChild("SetTitle", 30)
if not GetTitles or not SetTitle then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local ROW = Color3.fromRGB(246, 236, 220)
local ROW_ON = Color3.fromRGB(226, 240, 222)
local GREEN = Color3.fromRGB(168, 214, 170)
local GOLD = Color3.fromRGB(240, 204, 110)
local ROSE = Color3.fromRGB(240, 170, 170)

local gui = Instance.new("ScreenGui")
gui.Name = "TitlesGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.Name = "TitlesCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, -10)
card.Size = UDim2.fromOffset(360, 320)
card.BackgroundColor3 = CREAM
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 18)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.Color = GOLD
stroke.Thickness = 2.5
stroke.Parent = card

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -70, 0, 26)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextSize = 20
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Titles"
title.Parent = card

local hint = Instance.new("TextLabel")
hint.Position = UDim2.fromOffset(16, 36)
hint.Size = UDim2.new(1, -32, 0, 16)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.TextColor3 = SOFT_TEXT
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextTruncate = Enum.TextTruncate.AtEnd
hint.Text = "Shown over your head. Earn more from trophies and museum wings."
hint.Parent = card

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 7)
close.Size = UDim2.fromOffset(36, 32)
close.BackgroundColor3 = ROSE
close.Font = Enum.Font.FredokaOne
close.TextSize = 18
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = card
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = close

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 58)
list.Size = UDim2.new(1, -24, 1, -70)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local state = nil

local function makeRow(order, text, sub, on, earned, onTap)
	local row = Instance.new("TextButton")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -6, 0, 40)
	row.BackgroundColor3 = on and ROW_ON or ROW
	row.AutoButtonColor = earned
	row.Text = ""
	row.Parent = list
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 10)
	rc.Parent = row
	if on then
		local rs = Instance.new("UIStroke")
		rs.Color = GREEN
		rs.Thickness = 2
		rs.Parent = row
	end
	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(12, 4)
	name.Size = UDim2.new(1, -110, 0, 18)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 15
	name.TextColor3 = earned and TEXT or SOFT_TEXT
	name.TextTransparency = earned and 0 or 0.3
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = earned and ("✦ " .. text) or text
	name.Parent = row
	local from = Instance.new("TextLabel")
	from.Position = UDim2.fromOffset(12, 22)
	from.Size = UDim2.new(1, -110, 0, 14)
	from.BackgroundTransparency = 1
	from.Font = Enum.Font.Gotham
	from.TextSize = 11
	from.TextColor3 = SOFT_TEXT
	from.TextXAlignment = Enum.TextXAlignment.Left
	from.TextTruncate = Enum.TextTruncate.AtEnd
	from.Text = sub
	from.Parent = row
	local tag = Instance.new("TextLabel")
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.Position = UDim2.new(1, -10, 0.5, 0)
	tag.Size = UDim2.fromOffset(84, 22)
	tag.BackgroundColor3 = on and GREEN or (earned and GOLD or CREAM)
	tag.Font = Enum.Font.FredokaOne
	tag.TextSize = 12
	tag.TextColor3 = TEXT
	tag.Text = on and "Wearing" or (earned and "Wear" or "Locked")
	tag.Parent = row
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = tag
	if earned then
		row.MouseButton1Click:Connect(onTap)
	end
end

local function render()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if not state then
		return
	end
	local function choose(value)
		local result = SetTitle:InvokeServer(value)
		if type(result) == "table" and result.success then
			state = result.state or state
			render()
		end
	end
	makeRow(0, "No title", "Just your name.", state.equipped == nil, true, function()
		choose(nil)
	end)
	local order = 1
	-- Earned first, then the rest in the order they came
	for pass = 1, 2 do
		for _, entry in ipairs(state.titles) do
			if (pass == 1) == (entry.earned == true) then
				order += 1
				makeRow(order, entry.title, entry.from, state.equipped == entry.title, entry.earned == true, function()
					choose(entry.title)
				end)
			end
		end
	end
end

local function open()
	gui.Enabled = true
	card.Position = UDim2.new(0.5, 0, 0.5, 10)
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.5, -10),
	}):Play()
	local ok, result = pcall(function()
		return GetTitles:InvokeServer()
	end)
	if ok and type(result) == "table" then
		state = result
	end
	render()
end

close.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)

_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Titles = open
