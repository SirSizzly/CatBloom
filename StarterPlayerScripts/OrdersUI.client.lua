-- OrdersUI.client.lua (StarterPlayerScripts)
--
-- The card you get when you talk to a villager or read the board by the
-- fountain. Two columns: who is asking on the left, what they want and what it
-- pays on the right.
--
-- Built to the card rules the hard way round, from the welcome back card that
-- had to be rebuilt once already:
--
--   An iPhone 7 in landscape is 666 by 374. Anything taller than about 340
--   forces the whole card to scale down, and that takes every 44 pixel touch
--   target down with it: a 520 tall card scaled to 0.67 and left a 27 pixel
--   button nobody could hit. So this is 620 by 336 and goes wide instead.
--
--   ThemeController grabs any top level Frame that looks like a menu (half the
--   width by a third of the height, or 240 by 180 pixels) and caps it at the
--   viewport height less 190. A full screen card with its own shade does not
--   want that, so this is built at a fixed pixel size with its own UIScale and
--   its name is in that script's SKIP_PANEL list.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetOrders = Remotes:WaitForChild("GetOrders", 30)
local TakeOrder = Remotes:WaitForChild("TakeOrder", 30)
local DeliverOrder = Remotes:WaitForChild("DeliverOrder", 30)
local OrdersUpdated = Remotes:WaitForChild("OrdersUpdated", 30)
local OpenOrders = Remotes:WaitForChild("OpenOrders", 30)

local CARD_WIDTH, CARD_HEIGHT = 620, 336
local LEFT_COLUMN = 196

local CREAM = Color3.fromRGB(252, 248, 240)
local INK = Color3.fromRGB(92, 78, 70)
local SOFT = Color3.fromRGB(150, 134, 124)
local GREEN = Color3.fromRGB(138, 186, 130)
local PETAL = Color3.fromRGB(236, 150, 170)

local state = nil
local focus = nil      -- the villager whose prompt was pulled, or nil for the board

------------------------------------------------------------------------
-- The shell
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "OrdersGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 40
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

-- A full screen shade has to be a TextLabel rather than a Frame, or
-- ThemeController treats it as a panel and resizes it
local shade = Instance.new("TextLabel")
shade.Name = "OrdersShade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(40, 34, 40)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Text = ""
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "OrderCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)

local scale = Instance.new("UIScale")
scale.Name = "OrdersScale"
scale.Parent = card

-- Measured against the ScreenGui rather than the camera: a ScreenGui without
-- IgnoreGuiInset is about 58 pixels shorter than the viewport on a phone
local function fit()
	local room = gui.AbsoluteSize
	if room.X < 10 or room.Y < 10 then
		return
	end
	scale.Scale = math.min(1, room.X / (CARD_WIDTH + 36), room.Y / (CARD_HEIGHT + 36))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

local function open()
	gui.Enabled = true
	fit()
	card.Size = UDim2.fromOffset(CARD_WIDTH * 0.92, CARD_HEIGHT * 0.92)
	TweenService:Create(card, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT) }):Play()
end

local function close()
	gui.Enabled = false
end

------------------------------------------------------------------------
-- Pieces
------------------------------------------------------------------------

local function label(parent, text, size, position, font, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Font = font or Enum.Font.Gotham
	l.Text = text
	l.TextSize = textSize or 15
	l.TextColor3 = color or INK
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local function button(parent, text, size, position, color)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Font = Enum.Font.FredokaOne
	b.Text = text
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	return b
end

local function clockText(seconds)
	if seconds <= 0 then
		return "out of time"
	end
	local hours = math.floor(seconds / 3600)
	if hours >= 24 then
		return ("%d days left"):format(math.floor(hours / 24))
	end
	if hours >= 1 then
		return ("%dh %dm left"):format(hours, math.floor((seconds % 3600) / 60))
	end
	return ("%d min left"):format(math.max(1, math.floor(seconds / 60)))
end

local function linesText(lines)
	local parts = {}
	for _, line in ipairs(lines) do
		table.insert(parts, ("%d x %s"):format(line.count, line.name))
	end
	return table.concat(parts, "  and  ")
end

------------------------------------------------------------------------
-- The two columns
------------------------------------------------------------------------

local leftPane = Instance.new("Frame")
leftPane.Name = "Who"
leftPane.BackgroundTransparency = 1
leftPane.Size = UDim2.fromOffset(LEFT_COLUMN, CARD_HEIGHT - 60)
leftPane.Position = UDim2.fromOffset(18, 48)
leftPane.Parent = card

local rightPane = Instance.new("ScrollingFrame")
rightPane.Name = "What"
rightPane.BackgroundTransparency = 1
rightPane.BorderSizePixel = 0
rightPane.Size = UDim2.fromOffset(CARD_WIDTH - LEFT_COLUMN - 50, CARD_HEIGHT - 108)
rightPane.Position = UDim2.fromOffset(LEFT_COLUMN + 34, 48)
rightPane.ScrollBarThickness = 4
rightPane.AutomaticCanvasSize = Enum.AutomaticSize.Y
rightPane.CanvasSize = UDim2.new()
rightPane.Parent = card

local rightLayout = Instance.new("UIListLayout")
rightLayout.Padding = UDim.new(0, 8)
rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightLayout.Parent = rightPane

local title = label(card, "Orders", UDim2.fromOffset(CARD_WIDTH - 120, 30),
	UDim2.fromOffset(18, 14), Enum.Font.FredokaOne, 22, INK)

local closeButton = button(card, "Close", UDim2.fromOffset(84, 44),
	UDim2.fromOffset(CARD_WIDTH - 102, 10), SOFT)
closeButton.Activated:Connect(close)

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------

local function clearPane(pane)
	for _, child in ipairs(pane:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
end

local function drawRow(order, index, isHeld)
	local row = Instance.new("Frame")
	row.LayoutOrder = index
	row.BackgroundColor3 = Color3.fromRGB(246, 240, 230)
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -8, 0, isHeld and 86 or 78)
	row.Parent = rightPane
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)

	local who = order.villagerName or order.villagerId
	label(row, who, UDim2.new(1, -110, 0, 20), UDim2.fromOffset(12, 8),
		Enum.Font.FredokaOne, 16, INK)
	label(row, ("%d Petals"):format(order.petals), UDim2.fromOffset(100, 20),
		UDim2.new(1, -112, 0, 8), Enum.Font.FredokaOne, 15, PETAL,
		Enum.TextXAlignment.Right)
	label(row, linesText(order.lines), UDim2.new(1, -24, 0, 20),
		UDim2.fromOffset(12, 30), Enum.Font.Gotham, 14, INK)

	if isHeld then
		local left = clockText(order.secondsLeft)
		local note = left
		if not order.ready then
			local parts = {}
			for _, item in ipairs(order.missing) do
				table.insert(parts, ("%d more %s"):format(item.need, item.name))
			end
			note = left .. "   still need " .. table.concat(parts, ", ")
		end
		label(row, note, UDim2.new(1, -140, 0, 18), UDim2.fromOffset(12, 52),
			Enum.Font.Gotham, 13, SOFT)

		local act = button(row, order.ready and "Hand over" or "Not yet",
			UDim2.fromOffset(112, 44), UDim2.new(1, -124, 0, 36),
			order.ready and GREEN or Color3.fromRGB(216, 208, 198))
		act.Active = order.ready
		act.Activated:Connect(function()
			if not order.ready then
				return
			end
			act.Text = "..."
			local result = DeliverOrder:InvokeServer(order.villagerId)
			if type(result) == "table" and result.ok then
				act.Text = "Thank you"
			else
				act.Text = "Not yet"
				if _G.CatBloomToast then
					_G.CatBloomToast(type(result) == "table" and result.reason or "Not yet")
				end
			end
		end)
	else
		local act = button(row, order.taken and "Taken" or "Take it",
			UDim2.fromOffset(112, 40), UDim2.new(1, -124, 0, 30),
			order.taken and Color3.fromRGB(216, 208, 198) or GREEN)
		act.Active = not order.taken
		act.Activated:Connect(function()
			if order.taken then
				return
			end
			act.Text = "..."
			local result = TakeOrder:InvokeServer(order.villagerId)
			if not (type(result) == "table" and result.ok) and _G.CatBloomToast then
				_G.CatBloomToast(type(result) == "table" and result.reason or "Not now")
			end
		end)
	end
end

local function draw()
	if not state then
		return
	end
	clearPane(rightPane)
	for _, child in ipairs(leftPane:GetChildren()) do
		child:Destroy()
	end

	-- Left: who you are talking to, or the village if this came from the board
	local villager = nil
	if focus then
		for _, entry in ipairs(state.offers) do
			if entry.villagerId == focus then
				villager = entry
			end
		end
	end

	if villager then
		title.Text = villager.villagerName
		label(leftPane, villager.villagerName, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 0),
			Enum.Font.FredokaOne, 19, INK)
		label(leftPane, "the " .. villager.trade, UDim2.new(1, 0, 0, 18),
			UDim2.fromOffset(0, 26), Enum.Font.Gotham, 14, SOFT)
		label(leftPane, villager.blurb, UDim2.new(1, 0, 0, 72), UDim2.fromOffset(0, 52),
			Enum.Font.Gotham, 14, INK)
		label(leftPane, ("Orders filled for them: %d"):format(villager.friendship),
			UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 134), Enum.Font.Gotham, 13, SOFT)
	else
		title.Text = "The order board"
		label(leftPane, "The village", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 0),
			Enum.Font.FredokaOne, 19, INK)
		label(leftPane,
			"Everyone's asking for something today. Take up to " .. state.maxHeld
			.. ", grow them, and hand them over in person.",
			UDim2.new(1, 0, 0, 86), UDim2.fromOffset(0, 28), Enum.Font.Gotham, 14, INK)
		label(leftPane, ("Orders filled: %d"):format(state.delivered or 0),
			UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 134), Enum.Font.Gotham, 13, SOFT)
	end

	label(leftPane, ("Carrying %d of %d"):format(#state.held, state.maxHeld),
		UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 172), Enum.Font.FredokaOne, 14, SOFT)

	-- Right: what you are carrying first, because that is what you came to do
	local index = 0
	for _, order in ipairs(state.held) do
		if (not focus) or order.villagerId == focus then
			index = index + 1
			drawRow(order, index, true)
		end
	end

	for _, entry in ipairs(state.offers) do
		local show = (not focus) or entry.villagerId == focus
		local alreadyHeld = false
		for _, order in ipairs(state.held) do
			if order.villagerId == entry.villagerId then
				alreadyHeld = true
			end
		end
		if show and not alreadyHeld then
			index = index + 1
			if entry.offer then
				drawRow({
					villagerId = entry.villagerId,
					villagerName = entry.villagerName,
					lines = entry.offer.lines,
					petals = entry.offer.petals,
					taken = entry.taken,
				}, index, false)
			else
				-- Clementine has nothing for a brand new save on purpose, and
				-- saying so is better than leaving her off the board entirely
				local row = Instance.new("Frame")
				row.LayoutOrder = index
				row.BackgroundColor3 = Color3.fromRGB(246, 240, 230)
				row.BorderSizePixel = 0
				row.Size = UDim2.new(1, -8, 0, 54)
				row.Parent = rightPane
				Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
				label(row, entry.villagerName, UDim2.new(1, -24, 0, 20),
					UDim2.fromOffset(12, 8), Enum.Font.FredokaOne, 16, SOFT)
				label(row, "Nothing you can grow yet.", UDim2.new(1, -24, 0, 18),
					UDim2.fromOffset(12, 28), Enum.Font.Gotham, 13, SOFT)
			end
		end
	end

	if index == 0 then
		label(rightPane, "Nothing today.", UDim2.new(1, -8, 0, 40), UDim2.fromOffset(0, 0),
			Enum.Font.Gotham, 15, SOFT)
	end
end

------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------

OrdersUpdated.OnClientEvent:Connect(function(newState)
	-- A push on joining and the client's own first request race each other,
	-- and on a phone the push usually wins. An empty answer means not loaded
	-- yet, so what is on screen stays rather than blanking.
	if type(newState) ~= "table" then
		return
	end
	state = newState
	if gui.Enabled then
		draw()
	end
end)

OpenOrders.OnClientEvent:Connect(function(villagerId)
	focus = villagerId
	if not state then
		local ok, fetched = pcall(function()
			return GetOrders:InvokeServer()
		end)
		if ok and type(fetched) == "table" then
			state = fetched
		end
	end
	draw()
	open()
end)

task.spawn(function()
	task.wait(5)
	local ok, fetched = pcall(function()
		return GetOrders:InvokeServer()
	end)
	if ok and type(fetched) == "table" then
		state = fetched
	end
end)

-- The clock on a held order has to tick, or "40 min left" sits there being
-- wrong for as long as the card is open
task.spawn(function()
	while true do
		task.wait(20)
		if gui.Enabled and state then
			local ok, fetched = pcall(function()
				return GetOrders:InvokeServer()
			end)
			if ok and type(fetched) == "table" then
				state = fetched
				draw()
			end
		end
	end
end)

print("[OrdersUI] Ready")
