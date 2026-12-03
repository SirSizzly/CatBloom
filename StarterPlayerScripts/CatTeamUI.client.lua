-- CatTeamUI.client.lua (StarterPlayerScripts)
-- The "My cats" panel, opened from More. Players keep every cat they
-- befriend, but only the cats on their team live in the garden and give
-- their bonus. This panel is where the team is chosen: tap a cat to put it
-- on the team or send it to rest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NameCatRemote = Remotes:WaitForChild("NameCat", 30)
local GetCatTeam = Remotes:WaitForChild("GetCatTeam", 30)
local SetCatTeam = Remotes:WaitForChild("SetCatTeam", 30)
local GetCompanion = Remotes:WaitForChild("GetCompanion", 30)
local SetCompanion = Remotes:WaitForChild("SetCompanion", 30)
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
local GOLD = Color3.fromRGB(240, 204, 110)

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
local companion = nil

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
local displayName, openRename   -- Defined below, used by the rows

-- Sends a new team to the server. Keeps the panel usable while it waits.
local function setTeam(wanted)
	if busy then
		return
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

local function restCat(species)
	local wanted = {}
	for _, onTeam in ipairs(state.team) do
		if onTeam ~= species then
			table.insert(wanted, onTeam)
		end
	end
	setTeam(wanted)
end

local function useCat(species)
	if #state.team >= state.limit then
		summary.Text = "Your team is full. Tap Rest on a cat above to make room for this one."
		return
	end
	local wanted = table.clone(state.team)
	table.insert(wanted, species)
	setTeam(wanted)
end

local function details(species)
	if _G.CatBloomSpeciesCard then
		_G.CatBloomSpeciesCard.Show("cats", species)
	end
end

local function catBySpecies(species)
	for _, cat in ipairs(state.cats) do
		if cat.species == species then
			return cat
		end
	end
	return nil
end

-- The team across the top: one box per slot, so it is clear at a glance how
-- many cats are working and how many places are free.
local function buildTeamStrip()
	local strip = Instance.new("Frame")
	strip.Name = "TeamStrip"
	strip.Size = UDim2.new(1, 0, 0, 74)
	strip.BackgroundTransparency = 1
	local stripLayout = Instance.new("UIListLayout")
	stripLayout.FillDirection = Enum.FillDirection.Horizontal
	stripLayout.Padding = UDim.new(0, 6)
	stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stripLayout.Parent = strip

	for slot = 1, state.limit do
		local species = state.team[slot]
		local cat = species and catBySpecies(species)
		local box = Instance.new("TextButton")
		box.Name = "Slot" .. slot
		box.LayoutOrder = slot
		box.Size = UDim2.new(1 / state.limit, -6, 1, 0)
		box.BackgroundColor3 = cat and ROW_ON or ROW
		box.AutoButtonColor = cat ~= nil
		box.Text = ""
		box.Parent = strip
		corner(box, 10)
		if cat then
			local dot = MeshPreview.New("cats", cat.species, { color = RARITY_COLORS[cat.rarity] })
			dot.AnchorPoint = Vector2.new(0.5, 0)
			dot.Position = UDim2.new(0.5, 0, 0, 4)
			dot.Size = UDim2.new(0, 32, 0, 32)
			dot.Parent = box

			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.new(0, 2, 0, 35)
			name.Size = UDim2.new(1, -4, 0, 22)
			name.Font = Enum.Font.GothamBold
			name.TextSize = 11
			name.TextColor3 = TEXT
			name.TextWrapped = true
			name.Text = cat.name
			name.Parent = box

			local rest = Instance.new("TextLabel")
			rest.BackgroundTransparency = 1
			rest.Position = UDim2.new(0, 0, 1, -18)
			rest.Size = UDim2.new(1, 0, 0, 16)
			rest.Font = Enum.Font.GothamBold
			rest.TextSize = 11
			rest.TextColor3 = SOFT_TEXT
			rest.Text = "Tap to rest"
			rest.Parent = box

			box.Activated:Connect(function()
				restCat(cat.species)
			end)
		else
			local empty = Instance.new("TextLabel")
			empty.BackgroundTransparency = 1
			empty.Size = UDim2.new(1, 0, 1, 0)
			empty.Font = Enum.Font.GothamBold
			empty.TextSize = 12
			empty.TextColor3 = SOFT_TEXT
			empty.TextWrapped = true
			empty.Text = "Free\nslot"
			empty.Parent = box
		end
	end
	return strip
end

-- The companion is the cat that walks with you everywhere. It is separate
-- from the team: any cat you own can come along, and it changes nothing
-- about bonuses. It is there to be seen.
-- What to call a cat in this panel: the name its owner gave it, or the species.
function displayName(cat)
	local custom = cat.customName
	if type(custom) == "string" and custom ~= "" then
		return custom
	end
	return cat.name or "Cat"
end

-- Swaps the name label for a box, in place. Enter or tapping away commits it,
-- and an empty box clears the name back to the species.
function openRename(row, cat)
	if row:FindFirstChild("RenameBox") then
		return
	end
	local label = row:FindFirstChild("CatName")
	local detail = row:FindFirstChild("CatDetail")
	if not label then
		return
	end
	label.Visible = false

	local box = Instance.new("TextBox")
	box.Name = "RenameBox"
	box.Position = label.Position
	box.Size = label.Size
	box.BackgroundColor3 = CREAM
	box.BorderSizePixel = 0
	box.Font = Enum.Font.GothamBold
	box.TextSize = 15
	box.TextColor3 = TEXT
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.PlaceholderText = "Name this cat"
	box.Text = cat.customName or ""
	box.ClearTextOnFocus = false
	box.TextEditable = true
	box.Parent = row
	corner(box, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = box

	if detail then
		detail.Text = "Letters only. Roblox checks every name."
	end

	local done = false
	local function finish(submitted)
		if done then
			return
		end
		done = true
		local wanted = submitted and box.Text or nil
		box:Destroy()
		label.Visible = true
		if not submitted then
			render()
			return
		end
		if detail then
			detail.Text = "Checking that name..."
		end
		task.spawn(function()
			local ok, result = pcall(function()
				return NameCatRemote:InvokeServer(cat.species, wanted)
			end)
			if ok and type(result) == "table" and result.ok then
				if _G.CatBloomSound then
					_G.CatBloomSound.Play("plant")
				end
			elseif ok and type(result) == "table" and result.reason and detail then
				detail.Text = result.reason
				task.wait(3)
			end
			render()
		end)
	end

	box.FocusLost:Connect(function(enterPressed)
		finish(enterPressed)
	end)
	box:CaptureFocus()
end

local function toggleCompanion(species)
	if busy then
		return
	end
	busy = true
	local wanted = companion == species and nil or species
	local ok, result = pcall(function()
		return SetCompanion:InvokeServer(wanted)
	end)
	busy = false
	if ok and type(result) == "table" and result.success then
		companion = result.state and result.state.companion or nil
		render()
	elseif ok and type(result) == "table" and result.message then
		summary.Text = result.message
	end
end

local function buildRow(cat, index)
	local row = Instance.new("TextButton")
	row.Name = "Cat_" .. cat.species
	row.LayoutOrder = index
	row.Size = UDim2.new(1, 0, 0, 58)
	row.BackgroundColor3 = cat.onTeam and ROW_ON or ROW
	row.AutoButtonColor = true
	row.Text = ""
	row.Parent = list
	corner(row, 10)

	local swatch = MeshPreview.New("cats", cat.species, { color = RARITY_COLORS[cat.rarity] })
	swatch.Position = UDim2.new(0, 8, 0.5, -19)
	swatch.Size = UDim2.new(0, 38, 0, 38)
	swatch.Parent = row

	-- Declared before the detail line that reads it. It used to be declared
	-- after, so it resolved to a nil global and the detail never once said
	-- "Walking with you".
	local isCompanion = companion == cat.species

	local name = Instance.new("TextLabel")
	name.Name = "CatName"
	name.BackgroundTransparency = 1
	name.Position = UDim2.new(0, 50, 0, 8)
	name.Size = UDim2.new(1, -236, 0, 22)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 16
	name.TextColor3 = TEXT
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = displayName(cat) .. (cat.onTeam and "  (on team)" or "")
	name.Parent = row

	local detail = name:Clone()
	detail.Name = "CatDetail"
	detail.Position = UDim2.new(0, 50, 0, 30)
	detail.Font = Enum.Font.Gotham
	detail.TextSize = 12
	detail.TextColor3 = SOFT_TEXT
	-- A renamed cat keeps its species on the second line, so nobody loses track
	-- of what it actually is
	detail.Text = (cat.customName and (cat.name .. "  ") or "")
		.. (cat.rarity or "") .. "  " .. (cat.bonus or "")
		.. (isCompanion and "  Walking with you" or "")
	detail.Parent = row

	-- Rename. The box replaces the name in place rather than opening a panel,
	-- which is one tap on a phone instead of three.
	local rename = Instance.new("TextButton")
	rename.Name = "Rename"
	rename.AnchorPoint = Vector2.new(1, 0.5)
	rename.Position = UDim2.new(1, -148, 0.5, 0)
	rename.Size = UDim2.new(0, 56, 0, 40)
	rename.BackgroundColor3 = ROW_ON
	rename.Font = Enum.Font.GothamBold
	rename.TextSize = 14
	rename.TextColor3 = TEXT
	-- The pencil glyph is missing from Gotham, so this button drew blank and
	-- nobody could find cat naming. A word is readable on any device.
	rename.Text = "Name"
	rename.Parent = row
	corner(rename, 14)
	rename.Activated:Connect(function()
		openRename(row, cat)
	end)

	local walk = Instance.new("TextButton")
	walk.Name = "Walk"
	walk.AnchorPoint = Vector2.new(1, 0.5)
	walk.Position = UDim2.new(1, -102, 0.5, 0)
	walk.Size = UDim2.new(0, 36, 0, 36)
	walk.BackgroundColor3 = isCompanion and GOLD or ROW_ON
	walk.Font = Enum.Font.GothamBold
	walk.TextSize = 17
	walk.TextColor3 = isCompanion and TEXT or SOFT_TEXT
	walk.Text = "\u{1F43E}"
	walk.Parent = row
	corner(walk, 18)
	walk.Activated:Connect(function()
		toggleCompanion(cat.species)
	end)

	local action = Instance.new("TextButton")
	action.Name = "Action"
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Position = UDim2.new(1, -10, 0.5, 0)
	action.Size = UDim2.new(0, 84, 0, 34)
	action.BackgroundColor3 = cat.onTeam and GREY or GREEN
	action.Font = Enum.Font.GothamBold
	action.TextSize = 14
	action.TextColor3 = TEXT
	action.Text = cat.onTeam and "Rest" or "Use"
	action.Parent = row
	corner(action, 10)

	action.Activated:Connect(function()
		if cat.onTeam then
			restCat(cat.species)
		else
			useCat(cat.species)
		end
	end)
	row.Activated:Connect(function()
		details(cat.species)
	end)
	return row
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
	summary.Text = "Team " .. #state.team .. " of " .. state.limit
		.. ". Only team cats live in your garden and give their bonus. Tap the paw to have a cat walk with you."
		.. "\nTeam bonus: " .. describeTotals(state.bonuses)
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

	local strip = buildTeamStrip()
	strip.LayoutOrder = 1
	strip.Parent = list

	local heading = Instance.new("TextLabel")
	heading.LayoutOrder = 2
	heading.BackgroundTransparency = 1
	heading.Size = UDim2.new(1, 0, 0, 24)
	heading.Font = Enum.Font.GothamBold
	heading.TextSize = 13
	heading.TextColor3 = SOFT_TEXT
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = "All your cats (" .. #state.cats .. ")"
	heading.Parent = list

	-- Team first, then the cats that are resting
	local ordered = table.clone(state.cats)
	table.sort(ordered, function(a, b)
		if a.onTeam ~= b.onTeam then
			return a.onTeam
		end
		return a.name < b.name
	end)
	for index, cat in ipairs(ordered) do
		buildRow(cat, index + 2)
	end
end

local function open()
	panel.Visible = true
	local gotCompanion, companionState = pcall(function()
		return GetCompanion:InvokeServer()
	end)
	companion = gotCompanion and type(companionState) == "table" and companionState.companion or nil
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
