-- CompanionWearUI.client.lua (StarterPlayerScripts)
-- The dress-up card, opened at the cat bed at home. Two rows of tiles, Head
-- and Neck. Tap an owned item to put it on or take it off; tap something
-- new once to see the price and again to buy it with Dewdrops. The cat is
-- standing right there on its bed, so the card stays small and the change
-- shows on the cat itself. "Change cat" hands off to the cat picker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetWear = Remotes:WaitForChild("GetCompanionWear", 30)
local BuyWear = Remotes:WaitForChild("BuyCompanionWear", 30)
local EquipWear = Remotes:WaitForChild("EquipCompanionWear", 30)
if not GetWear or not BuyWear or not EquipWear then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local ROW = Color3.fromRGB(246, 236, 220)
local ROW_ON = Color3.fromRGB(226, 240, 222)
local GREEN = Color3.fromRGB(168, 214, 170)
local LAVENDER = Color3.fromRGB(200, 184, 226)
local GOLD = Color3.fromRGB(240, 204, 110)
local ROSE = Color3.fromRGB(240, 170, 170)
local BLUE = Color3.fromRGB(150, 196, 232)

local ICONS = {
	RedCollar = "🔔", SkyBandana = "🧣", LeafGarland = "🌿", PearlCollar = "📿",
	PinkBow = "🎀", SunHat = "👒", Beanie = "🧶", FlowerCrown = "🌸", TinyCrown = "👑",
	BotanistApron = "🧑‍🌾", BotanicalLens = "🧐", PawBandana = "🐾", CatEarHeadband = "🐱",
	ButterflyHairpin = "🦋", ButterflyWings = "🦋",
}

local gui = Instance.new("ScreenGui")
gui.Name = "CompanionWearGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.Name = "WearCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, -10)
card.Size = UDim2.fromOffset(440, 340)
card.BackgroundColor3 = CREAM
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 18)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.Color = LAVENDER
stroke.Thickness = 2.5
stroke.Parent = card

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -280, 0, 26)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextSize = 20
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = "Dress up"
title.Parent = card

local balance = Instance.new("TextLabel")
balance.Name = "Balance"
balance.AnchorPoint = Vector2.new(1, 0)
balance.Position = UDim2.new(1, -52, 0, 11)
balance.Size = UDim2.fromOffset(96, 24)
balance.BackgroundColor3 = ROW
balance.Font = Enum.Font.FredokaOne
balance.TextSize = 14
balance.TextColor3 = TEXT
balance.Text = "💧 0"
balance.Parent = card
local balCorner = Instance.new("UICorner")
balCorner.CornerRadius = UDim.new(1, 0)
balCorner.Parent = balance

local close = Instance.new("TextButton")
close.Name = "Close"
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


local function makeRow(label, y)
	local heading = Instance.new("TextLabel")
	heading.Position = UDim2.fromOffset(16, y)
	heading.Size = UDim2.fromOffset(120, 16)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.FredokaOne
	heading.TextSize = 13
	heading.TextColor3 = SOFT_TEXT
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = label
	heading.Parent = card
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = label .. "Row"
	scroll.Position = UDim2.fromOffset(12, y + 18)
	scroll.Size = UDim2.new(1, -24, 0, 74)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = scroll
	return scroll
end

-- Three rows of tiles. Head and Neck are the shop; Back holds only museum
-- rewards, so it stays out of the way until something is earned.
local headRow = makeRow("Head", 52)
local neckRow = makeRow("Neck", 146)
local backRow = makeRow("Back", 240)
local ROWS = { head = headRow, neck = neckRow, back = backRow }

local changeCat = Instance.new("TextButton")
changeCat.Name = "ChangeCat"
changeCat.AnchorPoint = Vector2.new(1, 0)
changeCat.Position = UDim2.new(1, -156, 0, 10)
changeCat.Size = UDim2.fromOffset(100, 26)
changeCat.BackgroundColor3 = GREEN
changeCat.Font = Enum.Font.FredokaOne
changeCat.TextSize = 13
changeCat.TextColor3 = TEXT
changeCat.Text = "Change cat"
changeCat.Parent = card
local ccCorner = Instance.new("UICorner")
ccCorner.CornerRadius = UDim.new(1, 0)
ccCorner.Parent = changeCat

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Position = UDim2.fromOffset(16, 36)
status.Size = UDim2.new(1, -32, 0, 16)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = SOFT_TEXT
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Text = "Tap to wear. Tap something new twice to buy it."
status.Parent = card

local state = nil
local armed = nil   -- item id tapped once, waiting for the buying tap
local armedToken = 0

local HINT = "Tap to wear. Tap something new twice to buy it."
local function say(text, color)
	status.Text = (text == nil or text == "") and HINT or text
	status.TextColor3 = color or SOFT_TEXT
end

local function makeTile(item, parent)
	local tile = Instance.new("TextButton")
	tile.Name = item.id
	tile.Size = UDim2.fromOffset(78, 72)
	tile.BackgroundColor3 = item.equipped and ROW_ON or ROW
	tile.AutoButtonColor = false
	tile.Text = ""
	tile.LayoutOrder = item.tier * 10 + (item.owned and 0 or 5)
	tile.Parent = parent
	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 12)
	tCorner.Parent = tile
	local tStroke = Instance.new("UIStroke")
	tStroke.Color = item.equipped and GREEN or (armed == item.id and GOLD or ROW)
	tStroke.Thickness = 2
	tStroke.Parent = tile

	local icon = Instance.new("TextLabel")
	icon.Position = UDim2.fromOffset(0, 2)
	icon.Size = UDim2.new(1, 0, 0, 28)
	icon.BackgroundTransparency = 1
	icon.Font = Enum.Font.GothamBold
	icon.TextSize = 22
	icon.Text = ICONS[item.id] or "✦"
	icon.TextTransparency = item.owned and 0 or 0.25
	icon.Parent = tile

	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(4, 31)
	name.Size = UDim2.new(1, -8, 0, 15)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 11
	name.TextColor3 = TEXT
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = item.name
	name.Parent = tile

	local foot = Instance.new("TextLabel")
	foot.Name = "Foot"
	foot.Position = UDim2.fromOffset(4, 48)
	foot.Size = UDim2.new(1, -8, 0, 18)
	foot.BackgroundTransparency = 1
	foot.Font = Enum.Font.GothamMedium
	foot.TextSize = 11
	foot.Parent = tile
	if item.equipped then
		foot.Text = "Wearing"
		foot.TextColor3 = Color3.fromRGB(80, 140, 90)
	elseif item.owned then
		foot.Text = "Owned"
		foot.TextColor3 = SOFT_TEXT
	elseif armed == item.id then
		foot.Text = "Tap to buy"
		foot.TextColor3 = Color3.fromRGB(190, 140, 40)
	elseif item.rewardFrom then
		foot.Text = "🏛 " .. item.rewardFrom
		foot.TextSize = 9
		foot.TextColor3 = SOFT_TEXT
	else
		foot.Text = "💧 " .. item.dewdrops
		foot.TextColor3 = (state and state.dewdrops or 0) >= item.dewdrops and TEXT or ROSE
	end
	return tile
end

local function render()
	for _, row in ipairs({ headRow, neckRow, backRow }) do
		for _, child in ipairs(row:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
	end
	if not state then
		return
	end
	title.Text = state.companionName and ("Dress up " .. state.companionName) or "Dress up"
	balance.Text = "💧 " .. tostring(state.dewdrops or 0)
	for _, item in ipairs(state.items) do
		local tile = makeTile(item, ROWS[item.slot] or neckRow)
		tile.MouseButton1Click:Connect(function()
			if item.equipped then
				local result = EquipWear:InvokeServer(item.slot, nil)
				if type(result) == "table" and result.success then
					state = result.state or state
					say(item.name .. " is off.")
				else
					say(type(result) == "table" and result.message or "Could not do that.", ROSE)
				end
				armed = nil
				render()
			elseif item.owned then
				local result = EquipWear:InvokeServer(item.slot, item.id)
				if type(result) == "table" and result.success then
					state = result.state or state
					say(item.name .. " is on.")
				else
					say(type(result) == "table" and result.message or "Could not do that.", ROSE)
				end
				armed = nil
				render()
			elseif armed == item.id then
				armed = nil
				local result = BuyWear:InvokeServer(item.id)
				if type(result) == "table" and result.success then
					state = result.state or state
					say(result.message or (item.name .. " is yours."), Color3.fromRGB(80, 140, 90))
					local pop = Instance.new("UIScale")
					pop.Scale = 1
					pop.Parent = card
					TweenService:Create(pop, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Scale = 1.03 }):Play()
					task.delay(0.3, function() pop:Destroy() end)
				else
					say(type(result) == "table" and result.message or "Could not buy that.", ROSE)
				end
				render()
			elseif item.rewardFrom then
				say(item.name .. " is earned at " .. item.rewardFrom .. ". " .. item.line)
			else
				if (state.dewdrops or 0) < item.dewdrops then
					say("You need " .. item.dewdrops .. " Dewdrops for the " .. item.name .. ".", ROSE)
					return
				end
				armed = item.id
				armedToken += 1
				local myToken = armedToken
				say(item.line .. "  Tap again to buy for " .. item.dewdrops .. " Dewdrops.")
				render()
				task.delay(5, function()
					if armedToken == myToken and armed == item.id then
						armed = nil
						if gui.Enabled then
							render()
						end
					end
				end)
			end
		end)
	end
end

local function refresh()
	local ok, result = pcall(function()
		return GetWear:InvokeServer()
	end)
	if ok and type(result) == "table" then
		state = result
	end
	render()
end

local function open()
	armed = nil
	say("")
	gui.Enabled = true
	card.Position = UDim2.new(0.5, 0, 0.5, 10)
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.5, -10),
	}):Play()
	refresh()
end

local function shut()
	gui.Enabled = false
end

close.MouseButton1Click:Connect(shut)
changeCat.MouseButton1Click:Connect(function()
	shut()
	if _G.CatBloomDock and _G.CatBloomDock.Cats then
		_G.CatBloomDock.Cats()
	end
end)

_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.DressUp = open
_G.CatBloomDock.DressUpClose = shut
