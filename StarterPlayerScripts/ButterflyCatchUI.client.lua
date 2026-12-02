-- ButterflyCatchUI.client.lua (StarterPlayerScripts)
-- Catching a butterfly with a net.
--
-- A butterfly rests on a flower in the garden. Walk up to it and a "Ready
-- the net" prompt appears. Pull it and a ring closes in on the butterfly;
-- tap when the ring is inside the glowing band. Rarer species need more
-- clean swings and give a tighter band. A miss sends it a few studs off and
-- you get one more go; miss again and it leaves.
--
-- The server runs the clock. This script draws the ring from the numbers the
-- server sent and reports only when the player tapped, as seconds from the
-- start of the round. What that tap was worth is decided on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpawnedRemote = Remotes:WaitForChild("ButterflySpawned")
local CaughtRemote = Remotes:WaitForChild("ButterflyCaught")
local FailedRemote = Remotes:WaitForChild("ButterflyCatchFailed")
local ReadyRemote = Remotes:WaitForChild("ButterflyReady", 30)
local SwingRemote = Remotes:WaitForChild("ButterflySwing", 30)
local SwingResultRemote = Remotes:WaitForChild("ButterflySwingResult", 30)
if not (ReadyRemote and SwingRemote and SwingResultRemote) then
	warn("[ButterflyCatch] the catch remotes are missing, so catching is off")
	return
end

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors
local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT = Color3.fromRGB(150, 130, 118)
local GOLD = Color3.fromRGB(246, 206, 110)
local ROSE = Color3.fromRGB(240, 150, 150)
local LAVENDER = Color3.fromRGB(196, 176, 236)

local FLIT_TIME = 0.9      -- Matches ButterflyVisual
local RING_SHARE = 0.34    -- The ring starts at this share of the screen height

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ButterflyCatchGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0)
	c.Parent = object
	return c
end

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

-- active = { id, species, name, rarity, wingColor, position, approach,
--            swingsNeeded, swingsDone, round, anchor, prompt }
-- round  = { startedAt (client clock), period, hitAt, band, tapped }
local active = nil

local function butterflyPosition()
	if not active then
		return nil
	end
	local live = _G.CatBloomButterfly and _G.CatBloomButterfly.Position(active.id)
	return live or active.position
end

local function distanceToButterfly()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local at = butterflyPosition()
	if not root or not at then
		return math.huge
	end
	return (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude
end

------------------------------------------------------------------------
-- The far away indicator: "A butterfly!" with a pointer
------------------------------------------------------------------------

local indicator = Instance.new("Frame")
indicator.Name = "ButterflyIndicator"
indicator.Size = UDim2.new(0, 150, 0, 36)
indicator.AnchorPoint = Vector2.new(0.5, 0.5)
indicator.BackgroundColor3 = CREAM
indicator.Visible = false
indicator.ZIndex = 50
indicator.Parent = screenGui
corner(indicator)
local indicatorStroke = Instance.new("UIStroke")
indicatorStroke.Color = LAVENDER
indicatorStroke.Thickness = 2
indicatorStroke.Parent = indicator

local indicatorIcon = Instance.new("TextLabel")
indicatorIcon.Size = UDim2.new(0, 34, 1, 0)
indicatorIcon.Position = UDim2.new(0, 6, 0, 0)
indicatorIcon.BackgroundTransparency = 1
indicatorIcon.Text = "\u{1F98B}"
indicatorIcon.TextSize = 22
indicatorIcon.Font = Enum.Font.GothamBold
indicatorIcon.ZIndex = 51
indicatorIcon.Rotation = -10
indicatorIcon.Parent = indicator
TweenService:Create(indicatorIcon, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 10 }):Play()

local indicatorText = Instance.new("TextLabel")
indicatorText.Size = UDim2.new(1, -48, 1, 0)
indicatorText.Position = UDim2.new(0, 42, 0, 0)
indicatorText.BackgroundTransparency = 1
indicatorText.Text = "A butterfly!"
indicatorText.TextColor3 = TEXT
indicatorText.TextSize = 14
indicatorText.Font = Enum.Font.FredokaOne
indicatorText.TextXAlignment = Enum.TextXAlignment.Left
indicatorText.ZIndex = 51
indicatorText.Parent = indicator

------------------------------------------------------------------------
-- The ring
------------------------------------------------------------------------

-- The band: a fixed ring the shrinking one has to be inside when you tap
local band = Instance.new("Frame")
band.Name = "CatchBand"
band.AnchorPoint = Vector2.new(0.5, 0.5)
band.BackgroundTransparency = 1
band.Visible = false
band.ZIndex = 60
band.Parent = screenGui
corner(band)
local bandStroke = Instance.new("UIStroke")
bandStroke.Color = GOLD
bandStroke.Thickness = 10
bandStroke.Transparency = 0.35
bandStroke.Parent = band

-- The shrinking ring
local ring = Instance.new("Frame")
ring.Name = "CatchRing"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.Visible = false
ring.ZIndex = 61
ring.Parent = screenGui
corner(ring)
local ringStroke = Instance.new("UIStroke")
ringStroke.Color = CREAM
ringStroke.Thickness = 4
ringStroke.Parent = ring

-- A dot on the butterfly itself, so the ring plainly has a centre
local dot = Instance.new("Frame")
dot.Name = "CatchDot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Size = UDim2.fromOffset(10, 10)
dot.BackgroundColor3 = CREAM
dot.Visible = false
dot.ZIndex = 62
dot.Parent = screenGui
corner(dot)

-- Which swing this is, above the ring
local swingLabel = Instance.new("TextLabel")
swingLabel.Name = "SwingLabel"
swingLabel.AnchorPoint = Vector2.new(0.5, 1)
swingLabel.Size = UDim2.fromOffset(220, 26)
swingLabel.BackgroundTransparency = 1
swingLabel.Font = Enum.Font.FredokaOne
swingLabel.TextSize = 18
swingLabel.TextColor3 = CREAM
swingLabel.TextStrokeColor3 = TEXT
swingLabel.TextStrokeTransparency = 0.4
swingLabel.Text = ""
swingLabel.Visible = false
swingLabel.ZIndex = 62
swingLabel.Parent = screenGui

-- A big button for thumbs, as well as tapping anywhere
local swingButton = Instance.new("TextButton")
swingButton.Name = "SwingButton"
swingButton.AnchorPoint = Vector2.new(0.5, 1)
swingButton.Position = UDim2.new(0.5, 0, 1, -84)
swingButton.Size = UDim2.fromOffset(170, 52)
swingButton.BackgroundColor3 = GOLD
swingButton.Font = Enum.Font.FredokaOne
swingButton.TextSize = 22
swingButton.TextColor3 = TEXT
swingButton.Text = "Swing!"
swingButton.Visible = false
swingButton.ZIndex = 63
swingButton.Parent = screenGui
corner(swingButton, 16)

------------------------------------------------------------------------
-- The result: the catch in a jar, or a shrug
------------------------------------------------------------------------

local card = Instance.new("Frame")
card.Name = "CatchCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.42, 0)
card.Size = UDim2.fromOffset(300, 190)
card.BackgroundColor3 = CREAM
card.Visible = false
card.ZIndex = 70
card.Parent = screenGui
corner(card, 18)
local cardStroke = Instance.new("UIStroke")
cardStroke.Color = GOLD
cardStroke.Thickness = 3
cardStroke.Parent = card

-- The jar: a tall rounded glass with a lid, the butterfly turning inside
local jar = Instance.new("Frame")
jar.Name = "Jar"
jar.Position = UDim2.fromOffset(16, 28)
jar.Size = UDim2.fromOffset(112, 140)
jar.BackgroundColor3 = Color3.fromRGB(226, 240, 244)
jar.BackgroundTransparency = 0.25
jar.ZIndex = 71
jar.Parent = card
corner(jar, 26)
local jarStroke = Instance.new("UIStroke")
jarStroke.Color = Color3.fromRGB(180, 206, 214)
jarStroke.Thickness = 2
jarStroke.Parent = jar
local lid = Instance.new("Frame")
lid.Name = "Lid"
lid.AnchorPoint = Vector2.new(0.5, 0)
lid.Position = UDim2.new(0.5, 0, 0, -8)
lid.Size = UDim2.fromOffset(84, 16)
lid.BackgroundColor3 = Color3.fromRGB(196, 150, 100)
lid.ZIndex = 72
lid.Parent = jar
corner(lid, 6)
local shine = Instance.new("Frame")
shine.Position = UDim2.fromOffset(12, 22)
shine.Size = UDim2.fromOffset(8, 70)
shine.BackgroundColor3 = Color3.new(1, 1, 1)
shine.BackgroundTransparency = 0.45
shine.ZIndex = 73
shine.Parent = jar
corner(shine, 4)
local jarView = nil

local cardTitle = Instance.new("TextLabel")
cardTitle.Position = UDim2.fromOffset(140, 22)
cardTitle.Size = UDim2.fromOffset(148, 30)
cardTitle.BackgroundTransparency = 1
cardTitle.Font = Enum.Font.FredokaOne
cardTitle.TextSize = 24
cardTitle.TextColor3 = TEXT
cardTitle.TextXAlignment = Enum.TextXAlignment.Left
cardTitle.Text = "Caught!"
cardTitle.ZIndex = 71
cardTitle.Parent = card

local cardName = cardTitle:Clone()
cardName.Position = UDim2.fromOffset(140, 56)
cardName.Size = UDim2.fromOffset(150, 46)
cardName.TextSize = 18
cardName.TextWrapped = true
cardName.TextYAlignment = Enum.TextYAlignment.Top
cardName.Text = ""
cardName.Parent = card

local cardRarity = cardTitle:Clone()
cardRarity.Position = UDim2.fromOffset(140, 104)
cardRarity.Size = UDim2.fromOffset(150, 22)
cardRarity.Font = Enum.Font.Gotham
cardRarity.TextSize = 14
cardRarity.TextColor3 = SOFT
cardRarity.Text = ""
cardRarity.Parent = card

local ribbon = Instance.new("TextLabel")
ribbon.Name = "New"
ribbon.AnchorPoint = Vector2.new(1, 0)
ribbon.Position = UDim2.new(1, -12, 0, -12)
ribbon.Size = UDim2.fromOffset(64, 28)
ribbon.BackgroundColor3 = ROSE
ribbon.Font = Enum.Font.FredokaOne
ribbon.TextSize = 15
ribbon.TextColor3 = Color3.new(1, 1, 1)
ribbon.Text = "New!"
ribbon.Rotation = 8
ribbon.Visible = false
ribbon.ZIndex = 74
ribbon.Parent = card
corner(ribbon, 10)

local cardLine = cardTitle:Clone()
cardLine.Position = UDim2.fromOffset(140, 134)
cardLine.Size = UDim2.fromOffset(150, 40)
cardLine.Font = Enum.Font.Gotham
cardLine.TextSize = 12
cardLine.TextColor3 = SOFT
cardLine.TextWrapped = true
cardLine.TextYAlignment = Enum.TextYAlignment.Top
cardLine.Text = ""
cardLine.Parent = card

-- The card is sized in pixels and scaled down only on a small screen
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local function fitCard()
	local view = screenGui.AbsoluteSize
	cardScale.Scale = math.clamp(math.min(view.X / 360, view.Y / 240), 0.6, 1)
end
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCard)
fitCard()

local cardToken = 0
local function showCard(success, data)
	cardToken = cardToken + 1
	local token = cardToken
	if jarView then
		jarView:Destroy()
		jarView = nil
	end
	if success and data then
		local rarityColor = RARITY_COLORS[data.rarity] or RARITY_COLORS.Common
		cardTitle.Text = "Caught!"
		cardName.Text = data.name or "A butterfly"
		cardName.TextColor3 = rarityColor
		cardRarity.Text = (data.rarity or "") .. ((data.swingsNeeded or 1) > 1 and ("  " .. data.swingsNeeded .. " swings") or "")
		cardStroke.Color = rarityColor
		ribbon.Visible = data.isNewDiscovery == true
		cardLine.Text = data.isNewDiscovery and "A new species for your Collection Book and your museum." or "Into the Butterfly Conservatory it goes."
		jar.Visible = true
		jarView = MeshPreview.New("butterflies", data.species, { color = data.wingColor or rarityColor, spin = true })
		jarView.Position = UDim2.fromOffset(8, 18)
		jarView.Size = UDim2.fromOffset(96, 110)
		jarView.ZIndex = 72
		jarView.Parent = jar
	else
		cardTitle.Text = "It got away"
		cardName.Text = ""
		cardRarity.Text = ""
		cardStroke.Color = SOFT
		ribbon.Visible = false
		cardLine.Text = (data and data.reason) or "Another will come by."
		jar.Visible = false
	end
	card.Visible = true
	card.Size = UDim2.fromOffset(30, 20)
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(300, 190) }):Play()
	task.delay(success and 4 or 2.5, function()
		if cardToken == token then
			TweenService:Create(card, TweenInfo.new(0.2), { Size = UDim2.fromOffset(30, 20) }):Play()
			task.wait(0.22)
			if cardToken == token then
				card.Visible = false
			end
		end
	end)
end
card.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		cardToken = cardToken + 1
		card.Visible = false
	end
end)

------------------------------------------------------------------------
-- The net in hand: the swing is drawn here, on the player's own device
------------------------------------------------------------------------

local function swingNet()
	local character = player.Character
	local net = character and character:FindFirstChild("ButterflyNet")
	local grip = net and net:FindFirstChild("Handle") and net.Handle:FindFirstChild("Grip")
	if not grip then
		return
	end
	local rest = grip.C0
	local swung = rest * CFrame.Angles(math.rad(-70), 0, 0)
	TweenService:Create(grip, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = swung }):Play()
	task.delay(0.12, function()
		if grip.Parent then
			TweenService:Create(grip, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { C0 = rest }):Play()
		end
	end)
end

------------------------------------------------------------------------
-- Rounds
------------------------------------------------------------------------

local function hideRing()
	ring.Visible = false
	band.Visible = false
	dot.Visible = false
	swingLabel.Visible = false
	swingButton.Visible = false
end

local function setPrompt(enabled)
	if active and active.prompt then
		active.prompt.Enabled = enabled
	end
end

local function finish()
	hideRing()
	indicator.Visible = false
	if active then
		if active.anchor then
			active.anchor:Destroy()
		end
		active = nil
	end
end

local function swingText()
	if not active then
		return ""
	end
	if active.swingsNeeded <= 1 then
		return "Tap when the ring meets the band"
	end
	return "Swing " .. (active.swingsDone + 1) .. " of " .. active.swingsNeeded
end

local readying = false
local function readyNet()
	if not active or active.round or readying then
		return
	end
	readying = true
	local id = active.id
	local ok, result = pcall(function()
		return ReadyRemote:InvokeServer(id)
	end)
	readying = false
	if not active or active.id ~= id then
		return
	end
	if not ok or type(result) ~= "table" or not result.ok then
		-- Out of range, or the server said no. The prompt stays.
		if type(result) == "table" and result.reason then
			swingLabel.Text = result.reason
			swingLabel.Visible = true
			task.delay(1.2, function()
				if active and not active.round then
					swingLabel.Visible = false
				end
			end)
		end
		return
	end
	active.round = {
		startedAt = os.clock() - (tonumber(result.elapsed) or 0),
		period = result.period,
		hitAt = result.hitAt,
		band = result.band,
		tapped = false,
		tapRadius = nil,
	}
	active.swingsDone = result.swingsDone or active.swingsDone
	active.swingsNeeded = result.swingsNeeded or active.swingsNeeded
	setPrompt(false)
	indicator.Visible = false
	ring.Visible = true
	band.Visible = true
	dot.Visible = true
	swingLabel.Visible = true
	swingLabel.Text = swingText()
	swingButton.Visible = true
	ringStroke.Color = CREAM
	bandStroke.Color = GOLD
	if _G.CatBloomSound then
		_G.CatBloomSound.Play("click")
	end
end

local function swing()
	if not active or not active.round or active.round.tapped then
		return
	end
	local round = active.round
	round.tapped = true
	local tapAt = os.clock() - round.startedAt
	swingNet()
	if _G.CatBloomSound then
		_G.CatBloomSound.Play("swing")
	end
	SwingRemote:FireServer(active.id, tapAt)
end

swingButton.Activated:Connect(swing)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if active and active.round and not active.round.tapped then
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or (input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Space) then
			swing()
		end
	end
end)

-- After a flit, ready the next swing on its own if the player is still close
-- enough, so a Mythic's three swings keep their rhythm. Otherwise the prompt
-- comes back and they walk over.
local function afterFlit()
	if not active then
		return
	end
	local id = active.id
	task.delay(FLIT_TIME + 0.25, function()
		if not active or active.id ~= id or active.round then
			return
		end
		if distanceToButterfly() <= active.approach then
			readyNet()
		else
			setPrompt(true)
		end
	end)
end

------------------------------------------------------------------------
-- Drawing every frame
------------------------------------------------------------------------

RunService.RenderStepped:Connect(function()
	if not active then
		return
	end
	local at = butterflyPosition()
	if not at then
		return
	end
	local screenPos, onScreen = camera:WorldToScreenPoint(at)
	local view = screenGui.AbsoluteSize
	local centre = Vector2.new(screenPos.X, screenPos.Y)
	if not onScreen or screenPos.Z < 0 then
		centre = Vector2.new(view.X / 2, view.Y * 0.45)
	end
	if active.anchor then
		active.anchor.Position = at
	end

	if active.round then
		local round = active.round
		local R0 = view.Y * RING_SHARE
		local Rt = R0 * (1 - round.hitAt / round.period)
		local radius
		if round.tapped and round.tapRadius then
			radius = round.tapRadius
		else
			local t = os.clock() - round.startedAt
			radius = math.max(R0 * (1 - t / round.period), 2)
			if round.tapped then
				round.tapRadius = radius
			end
		end
		-- The band is as thick as the clean window is long, in ring travel
		local thickness = math.max(2 * (round.band / round.period) * R0, 8)
		band.Position = UDim2.fromOffset(centre.X, centre.Y)
		band.Size = UDim2.fromOffset(Rt * 2, Rt * 2)
		bandStroke.Thickness = thickness
		ring.Position = UDim2.fromOffset(centre.X, centre.Y)
		ring.Size = UDim2.fromOffset(radius * 2, radius * 2)
		dot.Position = UDim2.fromOffset(centre.X, centre.Y)
		swingLabel.Position = UDim2.fromOffset(centre.X, centre.Y - R0 - 8)
	elseif indicator.Visible then
		local clampedX = math.clamp(centre.X, 85, view.X - 85)
		local clampedY = math.clamp(centre.Y - 40, 30, view.Y - 110)
		indicator.Position = UDim2.fromOffset(clampedX, clampedY)
	end
end)

------------------------------------------------------------------------
-- Server events
------------------------------------------------------------------------

SpawnedRemote.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or typeof(data.position) ~= "Vector3" then
		return
	end
	if active then
		return -- One at a time
	end
	local id = data.instanceId or data.butterflyId
	-- An invisible block around the butterfly on this device only. It carries
	-- the prompt, and it can be tapped or clicked directly, because a plot or
	-- a cat standing nearby can otherwise win the one prompt Roblox shows.
	local anchor = Instance.new("Part")
	anchor.Name = "ButterflyNetAnchor"
	anchor.Size = Vector3.new(2.6, 2.6, 2.6)
	anchor.Position = data.position
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = true
	anchor.CanTouch = false
	anchor.Parent = Workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NetPrompt"
	prompt.ActionText = "Ready the net"
	prompt.ObjectText = data.name or "Butterfly"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = data.approach or 7
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.Parent = anchor
	local function onReady()
		if active and active.id == id and not active.round then
			readyNet()
		end
	end
	prompt.Triggered:Connect(onReady)
	local click = Instance.new("ClickDetector")
	click.Name = "NetClick"
	click.MaxActivationDistance = (data.approach or 7) + 1
	click.Parent = anchor
	click.MouseClick:Connect(onReady)

	active = {
		id = id,
		species = data.species,
		name = data.name,
		rarity = data.rarity,
		wingColor = data.wingColor,
		position = data.position,
		approach = data.approach or 7,
		swingsNeeded = data.swingsNeeded or 1,
		swingsDone = 0,
		round = nil,
		anchor = anchor,
		prompt = prompt,
	}
	indicator.Visible = true
	indicatorText.Text = (data.rarity == "Legendary" or data.rarity == "Mythic") and "A rare butterfly!" or "A butterfly!"

	-- The pointer goes away once the player is near, the prompt takes over
	task.spawn(function()
		while active and active.id == id do
			indicator.Visible = not active.round and distanceToButterfly() > 20
			task.wait(0.2)
		end
	end)

	-- Gone on its own after the despawn time
	task.delay((data.despawnTime or 30) + 1.5, function()
		if active and active.id == id then
			finish()
		end
	end)
end)

SwingResultRemote.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or not active or active.id ~= data.instanceId then
		return
	end
	local round = active.round
	active.swingsDone = data.swingsDone or active.swingsDone
	active.swingsNeeded = data.swingsNeeded or active.swingsNeeded
	if typeof(data.position) == "Vector3" then
		active.position = data.position
	end
	if data.clean then
		-- A clean swing that needs another: the ring holds gold for a beat,
		-- the slow moment before it snaps away
		ringStroke.Color = GOLD
		bandStroke.Color = Color3.new(1, 1, 1)
		swingLabel.Text = "Clean!  " .. active.swingsDone .. " of " .. active.swingsNeeded
		if round then
			round.tapped = true
		end
		task.delay(0.35, function()
			if active and round and active.round == round then
				active.round = nil
				hideRing()
				afterFlit()
			end
		end)
	else
		ringStroke.Color = ROSE
		bandStroke.Color = ROSE
		swingLabel.Text = (data.missesLeft or 0) > 0 and "Missed. It flitted off, one more try" or "Missed"
		if round then
			round.tapped = true
		end
		task.delay(0.45, function()
			if active and round and active.round == round then
				active.round = nil
				hideRing()
				afterFlit()
			end
		end)
	end
end)

CaughtRemote.OnClientEvent:Connect(function(data)
	finish()
	showCard(true, data)
end)

FailedRemote.OnClientEvent:Connect(function(data)
	local wasActive = active ~= nil
	finish()
	if wasActive then
		showCard(false, data)
	end
end)
