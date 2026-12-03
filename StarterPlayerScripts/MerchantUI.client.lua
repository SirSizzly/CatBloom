-- MerchantUI.client.lua (StarterPlayerScripts)
-- The travelling merchant's cart, as a card.
--
-- Three things in a row, each one shown as the real turning model so a player
-- can want it before they can read its name, with what it costs and whether
-- they have already had it today. The card only ever opens from the prompt on
-- the cart itself, so there is no new row in the More menu, which is already
-- nine rows and scrolling on a phone.
--
-- Built at a fixed pixel size and scaled down to fit, rather than as a
-- fraction of the screen. ThemeController caps a fractional panel at the
-- viewport height less 190 so the dock stays visible behind it, which on a
-- phone leaves under 200 pixels and three boxes do not fit in that. This card
-- is a modal with its own shade, so MerchantCard is listed in
-- ThemeController's SKIP_PANEL and keeps its own size.
--
-- Sized from the ScreenGui's own AbsoluteSize rather than the camera, because
-- a ScreenGui is up to 58 pixels shorter than the viewport on a phone and
-- sizing the More menu from the camera once put its top row off the screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetMerchant = Remotes:WaitForChild("GetMerchant", 30)
local BuyFromMerchant = Remotes:WaitForChild("BuyFromMerchant", 30)
local MerchantUpdate = Remotes:WaitForChild("MerchantUpdate", 30)
local OpenMerchant = Remotes:WaitForChild("OpenMerchant", 30)
-- The same card serves the night market. The two traders can be out at once,
-- so every state carries a trader field and the buy goes back to whichever one
-- the open card belongs to. Without that, buying a seed off the rat would ask
-- Juniper for his slot 2.
local GetNightMarket = Remotes:WaitForChild("GetNightMarket", 30)
local BuyFromNightMarket = Remotes:WaitForChild("BuyFromNightMarket", 30)
local NightMarketUpdate = Remotes:WaitForChild("NightMarketUpdate", 30)
local OpenNightMarket = Remotes:WaitForChild("OpenNightMarket", 30)
if not (GetMerchant and BuyFromMerchant and MerchantUpdate and OpenMerchant) then
	warn("[Merchant] remotes are missing")
	return
end

local CREAM = Color3.fromRGB(255, 249, 240)
local BORDER = Color3.fromRGB(226, 208, 186)
local TEXT = Color3.fromRGB(92, 74, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local BOX = Color3.fromRGB(246, 236, 220)
local BOX_SOLD = Color3.fromRGB(228, 232, 224)
local GOLD = Color3.fromRGB(240, 204, 110)
local DEEP_GOLD = Color3.fromRGB(184, 140, 48)
local GREEN = Color3.fromRGB(120, 180, 104)
local MUTED_BUTTON = Color3.fromRGB(236, 226, 212)

local RARITY_COLOR = {
	Common = Color3.fromRGB(168, 176, 160),
	Uncommon = Color3.fromRGB(128, 180, 124),
	Rare = Color3.fromRGB(110, 162, 196),
	Epic = Color3.fromRGB(168, 134, 206),
	Legendary = Color3.fromRGB(236, 176, 84),
	Mythic = Color3.fromRGB(226, 126, 152),
}

local CARD_WIDTH = 540
local CARD_HEIGHT = 324
local BOX_WIDTH = 160
local BOX_HEIGHT = 200
local BOX_TOP = 66
local BOX_GAP = 15

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

local function reducedMotion()
	return player:GetAttribute("ReducedMotion") == true
end

------------------------------------------------------------------------
-- The card
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "MerchantGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 45
gui.Enabled = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

-- A label rather than a frame, so the shared theme leaves the shade alone
local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Text = ""
shade.Size = UDim2.new(1, 0, 1, 100)
shade.Position = UDim2.new(0, 0, 0, -50)
shade.BackgroundColor3 = Color3.fromRGB(44, 36, 40)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "MerchantCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.new(0, CARD_WIDTH, 0, CARD_HEIGHT)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
corner(card, 18)

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = BORDER
cardStroke.Thickness = 2
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Parent = card

local cardScale = Instance.new("UIScale")
cardScale.Name = "MerchantScale"
cardScale.Parent = card

local function fitCard()
	local view = gui.AbsoluteSize
	if view.X < 2 or view.Y < 2 then
		return
	end
	cardScale.Scale = math.min(1,
		(view.X - 24) / CARD_WIDTH,
		(view.Y - 24) / CARD_HEIGHT)
end

local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.BackgroundTransparency = 1
banner.Position = UDim2.new(0, 0, 0, 12)
banner.Size = UDim2.new(1, 0, 0, 28)
banner.Font = Enum.Font.FredokaOne
banner.TextSize = 24
banner.TextColor3 = TEXT
banner.Text = "The travelling merchant"
banner.Parent = card

local subLine = Instance.new("TextLabel")
subLine.Name = "SubLine"
subLine.BackgroundTransparency = 1
subLine.Position = UDim2.new(0, 14, 0, 40)
subLine.Size = UDim2.new(1, -120, 0, 18)
subLine.Font = Enum.Font.Gotham
subLine.TextSize = 12
subLine.TextColor3 = SOFT_TEXT
subLine.TextXAlignment = Enum.TextXAlignment.Left
subLine.Text = ""
subLine.Parent = card

local purse = Instance.new("TextLabel")
purse.Name = "Purse"
purse.BackgroundTransparency = 1
purse.Position = UDim2.new(1, -118, 0, 40)
purse.Size = UDim2.new(0, 104, 0, 18)
purse.Font = Enum.Font.GothamMedium
purse.TextSize = 12
purse.TextColor3 = DEEP_GOLD
purse.TextXAlignment = Enum.TextXAlignment.Right
purse.Text = ""
purse.Parent = card

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(0.5, 0)
closeButton.Position = UDim2.new(0.5, 0, 0, BOX_TOP + BOX_HEIGHT + 10)
closeButton.Size = UDim2.new(0, 150, 0, 44)   -- 44 is the touch target, measured on an iPhone 7
closeButton.BackgroundColor3 = MUTED_BUTTON
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamMedium
closeButton.TextSize = 14
closeButton.TextColor3 = TEXT
closeButton.Text = "Close"
closeButton.AutoButtonColor = true
closeButton.Parent = card
corner(closeButton, 10)

local message = Instance.new("TextLabel")
message.Name = "Message"
message.BackgroundTransparency = 1
message.Position = UDim2.new(0, 14, 0, BOX_TOP + BOX_HEIGHT + 12)
message.Size = UDim2.new(0, 180, 0, 40)
message.Font = Enum.Font.Gotham
message.TextSize = 11
message.TextColor3 = SOFT_TEXT
message.TextXAlignment = Enum.TextXAlignment.Left
message.TextWrapped = true
message.Text = ""
message.Parent = card

------------------------------------------------------------------------
-- The three boxes
------------------------------------------------------------------------

local boxes = {}
local currentState = nil
local busy = false

local function clearBoxes()
	for _, box in ipairs(boxes) do
		box:Destroy()
	end
	boxes = {}
end

local function buildBox(offer)
	local index = offer.slot
	local box = Instance.new("Frame")
	box.Name = "Offer" .. index
	box.Position = UDim2.new(0, BOX_GAP + (index - 1) * (BOX_WIDTH + BOX_GAP), 0, BOX_TOP)
	box.Size = UDim2.new(0, BOX_WIDTH, 0, BOX_HEIGHT)
	box.BackgroundColor3 = offer.sold and BOX_SOLD or BOX
	box.BorderSizePixel = 0
	box.Parent = card
	corner(box, 14)

	local edge = Instance.new("UIStroke")
	edge.Color = RARITY_COLOR[offer.rarity] or BORDER
	edge.Thickness = offer.sold and 1 or 2
	edge.Transparency = offer.sold and 0.5 or 0
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = box

	-- The real model, turning, so the thing itself is what sells it
	local category = offer.kind == "decoration" and "decorations" or "flowers"
	local preview = MeshPreview.New(category, offer.speciesId, {
		color = offer.color,
		spin = not reducedMotion(),
	})
	preview.Position = UDim2.new(0, 8, 0, 6)
	preview.Size = UDim2.new(1, -16, 0, 84)
	preview.Parent = box
	if offer.sold then
		for _, item in ipairs(preview:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Transparency = 0.55
			end
		end
	end

	local rarity = Instance.new("TextLabel")
	rarity.Name = "Rarity"
	rarity.BackgroundTransparency = 1
	rarity.Position = UDim2.new(0, 6, 0, 92)
	rarity.Size = UDim2.new(1, -12, 0, 14)
	rarity.Font = Enum.Font.GothamMedium
	rarity.TextSize = 10
	rarity.TextColor3 = RARITY_COLOR[offer.rarity] or SOFT_TEXT
	rarity.Text = string.upper(offer.rarity or "")
	rarity.Parent = box

	local name = Instance.new("TextLabel")
	name.Name = "ItemName"
	name.BackgroundTransparency = 1
	name.Position = UDim2.new(0, 6, 0, 106)
	name.Size = UDim2.new(1, -12, 0, 32)
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 15
	name.TextColor3 = TEXT
	name.TextWrapped = true
	name.Text = offer.name or ""
	name.Parent = box

	local note = Instance.new("TextLabel")
	note.Name = "Note"
	note.BackgroundTransparency = 1
	note.Position = UDim2.new(0, 6, 0, 138)
	note.Size = UDim2.new(1, -12, 0, 14)
	note.Font = Enum.Font.Gotham
	note.TextSize = 10
	note.TextColor3 = SOFT_TEXT
	note.Text = offer.note or ""
	note.Parent = box

	local button = Instance.new("TextButton")
	button.Name = "BuyButton"
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.new(0.5, 0, 0, 152)
	button.Size = UDim2.new(1, -16, 0, 44)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.AutoButtonColor = not offer.sold
	button.Parent = box
	corner(button, 10)

	local affordable = (currentState and currentState.petals or 0) >= offer.price
	if offer.sold then
		button.Text = "Yours"
		button.BackgroundColor3 = MUTED_BUTTON
		button.TextColor3 = SOFT_TEXT
	elseif not (currentState and currentState.open) then
		button.Text = "Gone"
		button.BackgroundColor3 = MUTED_BUTTON
		button.TextColor3 = SOFT_TEXT
	else
		button.Text = offer.price .. " Petals"
		button.BackgroundColor3 = affordable and GOLD or MUTED_BUTTON
		button.TextColor3 = affordable and TEXT or SOFT_TEXT
	end

	table.insert(boxes, box)
	return button
end

------------------------------------------------------------------------
-- Drawing it
------------------------------------------------------------------------

local buy

local function hoursLine(state)
	-- The rat works the night cycle rather than the clock, so counting hours
	-- at him would be nonsense. He sends his own line.
	if state.line then
		return state.line
	end
	if not state.open then
		local away = state.secondsUntil or 0
		if away < 3600 then
			return "On the road. Back within the hour."
		end
		local hours = math.floor(away / 3600 + 0.5)
		return "On the road. Back in " .. hours .. (hours == 1 and " hour." or " hours.")
	end
	local left = state.secondsLeft or 0
	if left < 3600 then
		return "Leaving within the hour. One of each, then he moves on."
	end
	local hours = math.floor(left / 3600)
	return "In town for " .. hours .. (hours == 1 and " more hour. " or " more hours. ") .. "One of each."
end

local function present(state)
	if type(state) ~= "table" or type(state.offers) ~= "table" then
		return false
	end
	currentState = state

	clearBoxes()
	banner.Text = state.name or "The travelling merchant"
	subLine.Text = hoursLine(state)
	purse.Text = state.petals .. " Petals"

	for _, offer in ipairs(state.offers) do
		local button = buildBox(offer)
		local slot = offer.slot
		local live = state.open and not offer.sold
		if live then
			button.Activated:Connect(function()
				buy(slot)
			end)
			button.MouseButton1Click:Connect(function()
				buy(slot)
			end)
		end
	end
	return true
end

local function show(state)
	if state and not present(state) then
		return
	end
	if not currentState then
		return
	end
	message.Text = ""
	fitCard()
	gui.Enabled = true
	if reducedMotion() then
		return
	end
	local full = cardScale.Scale
	cardScale.Scale = full * 0.9
	TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back,
		Enum.EasingDirection.Out), { Scale = full }):Play()
end

local function hide()
	gui.Enabled = false
	clearBoxes()
end

closeButton.Activated:Connect(hide)
closeButton.MouseButton1Click:Connect(hide)

buy = function(slot)
	if busy then
		return
	end
	busy = true
	message.Text = "..."
	message.TextColor3 = SOFT_TEXT
	local fromNight = currentState and currentState.trader == "night"
	local ok, result = pcall(function()
		if fromNight and BuyFromNightMarket then
			return BuyFromNightMarket:InvokeServer(slot)
		end
		return BuyFromMerchant:InvokeServer(slot)
	end)
	busy = false

	if not ok or type(result) ~= "table" then
		message.Text = "That did not go through. Try again."
		return
	end

	if result.state then
		present(result.state)
	end

	if result.success then
		local granted = result.granted or {}
		message.Text = (granted.name or "It") .. " is yours."
		message.TextColor3 = GREEN
	elseif result.message then
		message.Text = result.message
		message.TextColor3 = SOFT_TEXT
	end
end

------------------------------------------------------------------------
-- Getting on screen
------------------------------------------------------------------------

-- The prompt on the cart is the only way in. Walking down the street is the
-- point of the feature, so there is no menu row for it.
OpenMerchant.OnClientEvent:Connect(function(state)
	show(state)
end)

-- The server pushes when he arrives or leaves and after a purchase. An empty
-- answer means not loaded yet, not nothing, so what is on screen stays.
-- A push only redraws the card if it is the trader whose card is open. The
-- rat arriving should not rewrite Juniper's card out from under somebody who
-- is standing at it.
local function onUpdate(state)
	if type(state) ~= "table" then
		return
	end
	local openTrader = currentState and currentState.trader
	if gui.Enabled and openTrader == state.trader then
		present(state)
	elseif not gui.Enabled then
		currentState = state
	end
end

MerchantUpdate.OnClientEvent:Connect(onUpdate)
if NightMarketUpdate then
	NightMarketUpdate.OnClientEvent:Connect(onUpdate)
end
if OpenNightMarket then
	OpenNightMarket.OnClientEvent:Connect(function(state)
		show(state)
	end)
end

-- Asked for once on joining, so the first prompt opens instantly
task.spawn(function()
	local ok, state = pcall(function()
		return GetMerchant:InvokeServer()
	end)
	if ok and type(state) == "table" and not gui.Enabled then
		currentState = state
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCard)
fitCard()
