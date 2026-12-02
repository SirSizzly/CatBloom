-- CatTeamUI.client.lua (StarterPlayerScripts)
-- The "My cats" panel, opened from More. Players keep every cat they
-- befriend, but only the cats on their team live in the garden and give
-- their bonus. This panel is where the team is chosen: tap a cat to put it
-- on the team or send it to rest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetCatTeam = Remotes:WaitForChild("GetCatTeam", 30)
local SetCatTeam = Remotes:WaitForChild("SetCatTeam", 30)
if not (GetCatTeam and SetCatTeam) then
	warn("[CatTeamUI] Cat team remotes are missing")
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local ROW = Color3.fromRGB(246, 236, 220)
local ROW_ON = Color3.fromRGB(226, 240, 222)
local GREEN = Color3.fromRGB(168, 214, 170)
local GREY = Color3.fromRGB(226, 218, 206)
local ROSE = Color3.fromRGB(240, 170, 170)

local RARITY_COLORS = {
	Common = Color3.fromRGB(168, 198, 168),
	Uncommon = Color3.fromRGB(150, 196, 230),
	Rare = Color3.fromRGB(190, 170, 235),
	Epic = Color3.fromRGB(240, 170, 200),
	Legendary = Color3.fromRGB(240, 204, 110),
	Mythic = Color3.fromRGB(240, 140, 130),
}
local BONUS_NAMES = {
	{ "growthSpeed", "growth" }, { "luck", "luck" }, { "sellBonus", "Petals" }, { "harvestBonus", "second bloom" },
	{ "seedBonus", "seed back" }, { "friendshipSpeed", "petting" }, { "gardenExp", "experience" },
}

local gui = Instance.new("ScreenGui")
gui.Name = "CatTeamGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = playerGui

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

-- ThemeController centres and sizes any large frame like this one
local panel = Instance.new("Frame")
panel.Name = "CatTeamPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.Size = UDim2.new(0.92, 0, 0.8, 0)
panel.BackgroundColor3 = CREAM
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
corner(panel, 18)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 18, 0, 10)
title.Size = UDim2.new(1, -80, 0, 32)
title.Font = Enum.Font.FredokaOne
title.TextSize = 22
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "My cats"
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 10)
closeButton.Size = UDim2.new(0, 40, 0, 34)
closeButton.BackgroundColor3 = ROSE
closeButton.Text = "X"
closeButton.TextSize = 16
closeButton.TextColor3 = TEXT
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = panel
corner(closeButton, 10)
closeButton.Activated:Connect(function()
	panel.Visible = false
end)

local summary = Instance.new("TextLabel")
summary.Name = "Summary"
summary.BackgroundTransparency = 1
summary.Position = UDim2.new(0, 18, 0, 44)
summary.Size = UDim2.new(1, -36, 0, 54)
summary.Font = Enum.Font.Gotham
summary.TextSize = 13
summary.TextColor3 = SOFT_TEXT
summary.TextWrapped = true
summary.TextXAlignment = Enum.TextXAlignment.Left
summary.TextYAlignment = Enum.TextYAlignment.Top
summary.Text = ""
summary.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.new(0, 16, 0, 102)
list.Size = UDim2.new(1, -32, 1, -116)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingRight = UDim.new(0, 10)
listPad.Parent = list

local state = nil
local busy = false

local function describeTotals(bonuses)
	local parts = {}
	for _, pair in ipairs(BONUS_NAMES) do
		local value = bonuses and bonuses[pair[1]] or 0
		if value > 0 then
			table.insert(parts, "+" .. math.floor(value * 100 + 0.5) .. "% " .. pair[2])
		end
	end
	return #parts > 0 and table.concat(parts, ", ") or "no bonuses yet"
end

local render   -- Defined below

local function toggle(species)
	if busy or not state then
		return
	end
	local wanted = {}
	local removing = false
	for _, onTeam in ipairs(state.team) do
		if onTeam == species then
			removing = true
		else
			table.insert(wanted, onTeam)
		end
	end
	if not removing then
		if #state.team >= state.limit then
			summary.Text = "Your team is full (" .. state.limit .. " cats). Tap a cat on the team to rest it, then pick this one."
			return
		end
		table.insert(wanted, species)
	end
	busy = true
	local ok, result = pcall(function()
		return SetCatTeam:InvokeServer(wanted)
	end)
	busy = false
	if ok and type(result) == "table" and result.state then
		state = result.state
		render()
		if not result.success and result.message then
			summary.Text = result.message
		end
	end
end

render = function()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not state then
		return
	end
	summary.Text = "Team " .. #state.team .. " of " .. state.limit .. ". Only cats on your team live in your garden and give their bonus. Tap a cat to swap it in or out.\nTeam bonus: "
		.. describeTotals(state.bonuses)
	if #state.cats == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 60)
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 15
		empty.TextColor3 = SOFT_TEXT
		empty.TextWrapped = true
		empty.Text = "No cats yet. Grow flowers and cats will come to visit. Pet a visitor until it decides to stay."
		empty.Parent = list
		return
	end
	-- Team first, then the cats that are resting
	local ordered = table.clone(state.cats)
	table.sort(ordered, function(a, b)
		if a.onTeam ~= b.onTeam then
			return a.onTeam
		end
		return a.name < b.name
	end)
	for index, cat in ipairs(ordered) do
		local row = Instance.new("TextButton")
		row.Name = "Cat_" .. cat.species
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundColor3 = cat.onTeam and ROW_ON or ROW
		row.AutoButtonColor = true
		row.Text = ""
		row.Parent = list
		corner(row, 10)

		local swatch = Instance.new("Frame")
		swatch.Position = UDim2.new(0, 10, 0.5, -15)
		swatch.Size = UDim2.new(0, 30, 0, 30)
		swatch.BackgroundColor3 = RARITY_COLORS[cat.rarity] or RARITY_COLORS.Common
		swatch.BorderSizePixel = 0
		swatch.Parent = row
		corner(swatch, 15)

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.new(0, 50, 0, 7)
		name.Size = UDim2.new(1, -160, 0, 22)
		name.Font = Enum.Font.GothamBold
		name.TextSize = 16
		name.TextColor3 = TEXT
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.Text = cat.name
		name.Parent = row

		local detail = name:Clone()
		detail.Position = UDim2.new(0, 50, 0, 29)
		detail.Font = Enum.Font.Gotham
		detail.TextSize = 12
		detail.TextColor3 = SOFT_TEXT
		detail.Text = (cat.rarity or "") .. "  " .. (cat.bonus or "")
		detail.Parent = row

		local tag = Instance.new("TextLabel")
		tag.Name = "Tag"
		tag.AnchorPoint = Vector2.new(1, 0.5)
		tag.Position = UDim2.new(1, -10, 0.5, 0)
		tag.Size = UDim2.new(0, 90, 0, 30)
		tag.BackgroundColor3 = cat.onTeam and GREEN or GREY
		tag.Font = Enum.Font.GothamBold
		tag.TextSize = 13
		tag.TextColor3 = TEXT
		tag.Text = cat.onTeam and "On team" or "Resting"
		tag.Parent = row
		corner(tag, 10)

		row.Activated:Connect(function()
			toggle(cat.species)
		end)
	end
end

local function open()
	panel.Visible = true
	local ok, result = pcall(function()
		return GetCatTeam:InvokeServer()
	end)
	if ok and type(result) == "table" then
		state = result
		render()
	else
		summary.Text = "Your cats are still loading. Try again in a moment."
	end
end

-- Opened from the More menu in GardenUI
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Cats = function()
	dockEvent:Fire()
end
dockEvent.Event:Connect(open)
