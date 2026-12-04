-- WelcomeBackUI.client.lua (StarterPlayerScripts)
-- The first thing a returning player sees. It answers one question: what
-- happened in my garden while I was gone. The rarest flower that opened
-- turns in the middle of the card, with the rest listed under it.
--
-- Shown once per visit, and only when something actually happened. Coming
-- back after five minutes gets no card at all.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShowWelcomeBack = Remotes:WaitForChild("ShowWelcomeBack", 30)
local GetWelcomeBack = Remotes:WaitForChild("GetWelcomeBack", 30)
if not ShowWelcomeBack or not GetWelcomeBack then
	warn("[WelcomeBack] remotes are missing")
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local GOLD = Color3.fromRGB(240, 204, 110)
local ROW = Color3.fromRGB(246, 236, 220)
local PETAL = Color3.fromRGB(196, 140, 60)

local RARITY_COLOR = {
	Common = Color3.fromRGB(150, 160, 150),
	Uncommon = Color3.fromRGB(130, 180, 140),
	Rare = Color3.fromRGB(120, 160, 210),
	Epic = Color3.fromRGB(170, 140, 210),
	Legendary = Color3.fromRGB(230, 180, 90),
	Mythic = Color3.fromRGB(230, 130, 170),
}

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

------------------------------------------------------------------------
-- Wording
------------------------------------------------------------------------

local function awayText(seconds)
	local minutes = math.floor(seconds / 60)
	if minutes < 60 then
		return "You were away " .. minutes .. (minutes == 1 and " minute" or " minutes")
	end
	local hours = math.floor(seconds / 3600)
	if hours < 24 then
		return "You were away " .. hours .. (hours == 1 and " hour" or " hours")
	end
	local days = math.floor(hours / 24)
	local spare = hours % 24
	if spare == 0 then
		return "You were away " .. days .. (days == 1 and " day" or " days")
	end
	return "You were away " .. days .. (days == 1 and " day " or " days ")
		.. spare .. (spare == 1 and " hour" or " hours")
end

-- The cats pick the garden now, so the line under the flower says who brought
-- it in rather than that it opened on its own.
local function bloomLine(report)
	local total = report.bloomTotal or 0
	if total == 0 then
		if (report.standingTotal or 0) > 0 then
			return report.standingTotal .. " ready to pick"
		end
		return "A quiet night in the garden"
	end
	local who = report.catsWorking == 1 and "your cat" or "your cats"
	if total == 1 then
		return "One flower in the bag, picked by " .. who
	end
	return total .. " flowers in the bag, picked by " .. who
end

------------------------------------------------------------------------
-- Card
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "WelcomeBackGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 46
gui.Enabled = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

-- A label rather than a frame, so the shared theme leaves it alone
local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Text = ""
shade.Size = UDim2.new(1, 0, 1, 100)
shade.Position = UDim2.new(0, 0, 0, -50)
shade.BackgroundColor3 = Color3.fromRGB(44, 36, 40)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Parent = gui

-- Fixed pixels rather than a scale, and short rather than tall.
--
-- ThemeController treats any large top level Frame as a menu panel and caps it
-- at the viewport height less 190, which on a phone left under 200 pixels of
-- card. The card is in SKIP_PANEL now, which is the belt to that brace.
--
-- The height is the part that matters. An iPhone 7 in landscape is 374 tall,
-- so anything over about 350 forces the whole card to scale down, and a 44
-- pixel touch target scales down with it. At 600 by 340 the card draws at
-- full size on a landscape phone and the Close button stays 44 pixels, which
-- is the same trick the merchant card uses.
--
-- Being short means being wide, so the flower stands in a column of its own on
-- the left and the night's news scrolls on the right.
local CARD_WIDTH = 600
local CARD_HEIGHT = 340
local LEFT_COLUMN = 196

local card = Instance.new("Frame")
card.Name = "WelcomeCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.new(0, CARD_WIDTH, 0, CARD_HEIGHT)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
corner(card, 20)

-- Shrinks the whole card evenly on a screen too small for it. Measured against
-- the ScreenGui rather than the camera, because the camera does not know about
-- the top inset.
local cardScale = Instance.new("UIScale")
cardScale.Name = "WelcomeScale"
cardScale.Parent = card

local function fitCard()
	local view = gui.AbsoluteSize
	if view.X < 1 or view.Y < 1 then
		local camera = workspace.CurrentCamera
		view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	end
	cardScale.Scale = math.min(1,
		(view.X - 24) / CARD_WIDTH,
		(view.Y - 24) / CARD_HEIGHT)
end
fitCard()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCard)

local banner = Instance.new("TextLabel")
banner.BackgroundTransparency = 1
banner.Position = UDim2.new(0, 0, 0, 12)
banner.Size = UDim2.new(1, 0, 0, 28)
banner.Font = Enum.Font.FredokaOne
banner.TextSize = 24
banner.TextColor3 = TEXT
banner.Text = "Welcome back"
banner.Parent = card

local awayLabel = Instance.new("TextLabel")
awayLabel.BackgroundTransparency = 1
awayLabel.Position = UDim2.new(0, 0, 0, 40)
awayLabel.Size = UDim2.new(1, 0, 0, 16)
awayLabel.Font = Enum.Font.Gotham
awayLabel.TextSize = 12
awayLabel.TextColor3 = SOFT_TEXT
awayLabel.Text = ""
awayLabel.Parent = card

-- Left column: the flower worth seeing, turning
local hero = Instance.new("Frame")
hero.Name = "Hero"
hero.Position = UDim2.new(0, 42, 0, 64)
hero.Size = UDim2.new(0, 112, 0, 112)
hero.BackgroundTransparency = 1
hero.Parent = card

local heroName = Instance.new("TextLabel")
heroName.BackgroundTransparency = 1
heroName.Position = UDim2.new(0, 10, 0, 180)
heroName.Size = UDim2.new(0, LEFT_COLUMN - 20, 0, 24)
heroName.Font = Enum.Font.FredokaOne
heroName.TextSize = 19
heroName.TextColor3 = TEXT
heroName.TextWrapped = true
heroName.Text = ""
heroName.Parent = card

local bloomLabel = Instance.new("TextLabel")
bloomLabel.BackgroundTransparency = 1
bloomLabel.Position = UDim2.new(0, 10, 0, 204)
bloomLabel.Size = UDim2.new(0, LEFT_COLUMN - 20, 0, 34)
bloomLabel.Font = Enum.Font.GothamBold
bloomLabel.TextSize = 12
bloomLabel.TextColor3 = SOFT_TEXT
bloomLabel.TextWrapped = true
bloomLabel.TextYAlignment = Enum.TextYAlignment.Top
bloomLabel.Text = ""
bloomLabel.Parent = card

-- Right column: the night's news
local list = Instance.new("ScrollingFrame")
list.Name = "Lines"
list.Position = UDim2.new(0, LEFT_COLUMN + 8, 0, 62)
list.Size = UDim2.new(0, CARD_WIDTH - LEFT_COLUMN - 28, 0, CARD_HEIGHT - 62 - 58)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = card

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(0.5, 1)
closeButton.Position = UDim2.new(0.5, 0, 1, -12)
closeButton.Size = UDim2.new(0, 190, 0, 44)   -- 44 is the touch target, measured on an iPhone 7
closeButton.BackgroundColor3 = GOLD
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = TEXT
closeButton.Text = "Go and look"
closeButton.Parent = card
corner(closeButton, 12)

local heroPreview = nil

local function clearLines()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addLine(order, icon, text, tint)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = ROW
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = list
	corner(row, 10)

	local mark = Instance.new("TextLabel")
	mark.BackgroundTransparency = 1
	mark.Position = UDim2.new(0, 8, 0, 0)
	mark.Size = UDim2.new(0, 26, 1, 0)
	mark.Font = Enum.Font.GothamBold
	mark.TextSize = 15
	mark.TextColor3 = tint or PETAL
	mark.Text = icon
	mark.Parent = row

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 36, 0, 0)
	label.Size = UDim2.new(1, -44, 1, 0)
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.TextColor3 = TEXT
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Text = text
	label.Parent = row
end

local function hide()
	gui.Enabled = false
	if heroPreview then
		heroPreview:Destroy()
		heroPreview = nil
	end
end
closeButton.Activated:Connect(hide)
closeButton.MouseButton1Click:Connect(hide)

------------------------------------------------------------------------
-- Fill it in
------------------------------------------------------------------------

local function present(report)
	awayLabel.Text = awayText(report.secondsAway or 0)
	bloomLabel.Text = bloomLine(report)

	if heroPreview then
		heroPreview:Destroy()
		heroPreview = nil
	end

	local top = report.blooms and report.blooms[1]
	if top then
		heroPreview = MeshPreview.New("flowers", top.id, { spin = true })
		heroPreview.Size = UDim2.new(1, 0, 1, 0)
		heroPreview.Parent = hero
		heroName.Text = top.name
		heroName.TextColor3 = RARITY_COLOR[top.rarity] or TEXT
		hero.Visible = true
	else
		heroName.Text = "A quiet night"
		heroName.TextColor3 = SOFT_TEXT
		hero.Visible = false
	end

	clearLines()
	local order = 0
	local function slot()
		order = order + 1
		return order
	end

	-- Order matters. The streak is the line that decides whether they come
	-- back tomorrow, so it goes first and the detail follows it.
	local streak = report.streak
	if streak then
		if streak.state == "claimable" then
			addLine(slot(), "\u{2605}", streak.count
				.. " day streak, waiting on today", GOLD)
		elseif streak.state == "safe" then
			addLine(slot(), "\u{2605}", streak.count .. " days in a row", GOLD)
		else
			addLine(slot(), "\u{2605}", "Streak ran out. Start another today",
				Color3.fromRGB(190, 130, 130))
		end
	end

	-- Straight after the streak, because this is the one thing on the card
	-- they can act on right now
	if report.gift then
		addLine(slot(), "\u{1F381}", "Day " .. report.gift.day
			.. " gift is waiting: " .. (report.gift.text or "a gift"), GOLD)
	end

	-- What changed overnight. Only worth a line when they were away over the
	-- turn of the day, otherwise the garden did not change while they were
	-- gone and saying so would be filler.
	local today = report.today
	if today and report.dayChanged then
		if today.waiting then
			addLine(slot(), "\u{1F33C}", "Wild " .. today.name
				.. " came up by your gate", RARITY_COLOR[today.rarity] or PETAL)
		else
			addLine(slot(), "\u{1F33C}", "It is a " .. today.name .. " day",
				RARITY_COLOR[today.rarity] or PETAL)
		end
	end

	-- What the fairy put back. The cats pick and nothing is sold, so this and
	-- the flowers in the bag are the whole of a night's production.
	if (report.sown or 0) > 0 then
		local what = report.sownSpecies and report.sownSpecies[1]
		local many = report.sownSpecies and #report.sownSpecies > 1
		addLine(slot(), "\u{1F331}", report.sown == 1
			and ("Your fairy sowed one " .. ((what and what.name) or "seed") .. " again")
			or ("Your fairy sowed " .. report.sown .. " again"
				.. ((not many and what) and (", all " .. what.name) or "")),
			Color3.fromRGB(150, 200, 150))
	end

	-- Ran out of seed. This is the line that sends somebody to the shop.
	if report.shortOf and #report.shortOf > 0 then
		local short = report.shortOf[1]
		local total = 0
		for _, entry in ipairs(report.shortOf) do
			total = total + entry.count
		end
		addLine(slot(), "\u{25CB}", total == 1
			and ("No " .. short.name .. " seed left, so one square is bare")
			or (total .. " squares left bare, out of seed"),
			Color3.fromRGB(190, 160, 120))
	elseif (report.seedsLeft or 0) > 0 and (report.seedsLeft or 0) <= 5 then
		addLine(slot(), "\u{25CB}", report.seedsLeft == 1
			and "One seed left in the bag"
			or (report.seedsLeft .. " seeds left in the bag"),
			Color3.fromRGB(190, 160, 120))
	end

	-- Who called round. A name on the card is the warmest line it can carry.
	if (report.newGuests or 0) > 0 then
		addLine(slot(), "\u{1F43E}", report.newGuests == 1
			and ((report.newGuestName or "Somebody") .. " signed your guest book")
			or (report.newGuests .. " people signed your guest book"),
			Color3.fromRGB(200, 170, 120))
	end

	-- What is going on right now, as opposed to what happened overnight.
	--
	-- These go last among the news lines on purpose: the overnight report is
	-- what the card is for, and this is the part that says where to walk
	-- next. A card that only ever looked backwards told a player they had
	-- nothing to do.
	local now = report.happening
	if type(now) == "table" then
		if now.boosts and #now.boosts > 0 then
			addLine(slot(), "\u{2728}", #now.boosts == 1
				and (now.boosts[1] .. " is running right now")
				or (#now.boosts .. " boosts are running right now"),
				Color3.fromRGB(240, 196, 92))
		end
		if now.merchantMinutes then
			addLine(slot(), "\u{1F6D2}", now.merchantMinutes >= 60
				and ("Juniper is in town for another " .. math.floor(now.merchantMinutes / 60) .. "h")
				or ("Juniper is in town for another " .. now.merchantMinutes .. " min"),
				Color3.fromRGB(176, 150, 120))
		end
		if now.nightMarket then
			addLine(slot(), "\u{1F319}", "Scrounge has his crate out tonight",
				Color3.fromRGB(168, 158, 210))
		end
		if now.ordersWaiting then
			addLine(slot(), "\u{1F4CB}", now.ordersWaiting == 1
				and "Somebody on the street is waiting on an order"
				or (now.ordersWaiting .. " orders are waiting on the street"),
				Color3.fromRGB(150, 180, 150))
		end
		if now.newTitle then
			addLine(slot(), "\u{1F3C5}", "You earned the title " .. tostring(now.newTitle),
				Color3.fromRGB(240, 200, 120))
		end
	end

	-- What they ran out of time for. This is the line that sells a better team.
	if (report.standingTotal or 0) > 0 then
		local what = report.standing and report.standing[1]
		addLine(slot(), "\u{231B}", report.standingTotal == 1
			and ("One " .. (what and what.name or "flower") .. " still waiting to be picked")
			or (report.standingTotal .. " more still waiting to be picked"),
			Color3.fromRGB(170, 150, 190))
	end

	-- Every species they brought in, past the one in the middle
	for index = 2, math.min(#(report.blooms or {}), 5) do
		local bloom = report.blooms[index]
		addLine(slot(), "\u{2740}", bloom.count > 1
			and (bloom.count .. " " .. bloom.name)
			or bloom.name, RARITY_COLOR[bloom.rarity] or PETAL)
	end

	if (report.bonusBlooms or 0) > 0 then
		addLine(slot(), "\u{2740}", report.bonusBlooms == 1
			and "They turned up a second bloom"
			or ("They turned up " .. report.bonusBlooms .. " second blooms"))
	end
	if (report.savedSeeds or 0) > 0 then
		addLine(slot(), "\u{25CF}", report.savedSeeds == 1
			and "They dug up one spare seed"
			or ("They dug up " .. report.savedSeeds .. " spare seeds"))
	end


	listLayout:ApplyLayout()
	list.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y)

	gui.Enabled = true
	fitCard()
	local settled = cardScale.Scale
	cardScale.Scale = settled * 0.9
	TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back,
		Enum.EasingDirection.Out), { Scale = settled }):Play()
end

-- The server pushes the card once the garden has drawn itself in
ShowWelcomeBack.OnClientEvent:Connect(function(report)
	if type(report) == "table" then
		present(report)
	end
end)

-- On a slow phone this script can start after that push, so ask once too
task.spawn(function()
	task.wait(4)
	if gui.Enabled then
		return
	end
	local ok, report = pcall(function()
		return GetWelcomeBack:InvokeServer()
	end)
	if ok and type(report) == "table" then
		present(report)
	end
end)
