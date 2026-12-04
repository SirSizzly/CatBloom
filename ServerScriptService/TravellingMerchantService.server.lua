-- TravellingMerchantService.server.lua (ServerScriptService)
-- The travelling merchant, and the cart he parks on the street.
--
-- The street was dressed on December 1 with an arch, carts, bunting, a
-- fountain and eighteen trees, and nobody walks down it. A player spawns,
-- follows the trail of lights to their gate and never comes back out, because
-- there has never been anything out there to come out for. This is the thing
-- to come out for: for twelve hours of every day Juniper parks a cart on the
-- pavement opposite the shop with three things on it that the shop does not
-- sell, and tomorrow he has three different things.
--
-- The cart is built here, on the server, when he arrives and taken down when
-- he leaves, so the street looks different depending on whether he is in town.
-- A signpost stays on the pitch while he is away saying when he is next back,
-- so an empty pitch reads as "he is on the road" rather than as nothing.
--
-- Every purchase is decided on the server from the server's own clock and the
-- server's own copy of the save. The client sends a slot number and nothing
-- else.
--
-- All of the maths is in ServerStorage.MerchantConfig so it can be run against
-- a hand-built save without a server.
--
--   _G.GetMerchantState(player)   what the card draws
--   _G.PushMerchant(player)       resend it after something changed

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local MerchantConfig = require(ServerStorage:WaitForChild("MerchantConfig"))
-- A cue is polish, so a missing module must never take a system down with it.
-- A bare WaitForChild here would block this whole script for ever if only the
-- scripts were synced and ServerStorage was not.
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }
if not cuesModule then
	warn("[Merchant] ServerStorage.WorldCues is missing, so its cues are off")
end
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local PITCH_NAME = "MerchantPitch"
local CHECK_SECONDS = 60       -- How often the cart looks at the clock

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetMerchant = remote("GetMerchant", "RemoteFunction")
local BuyFromMerchant = remote("BuyFromMerchant", "RemoteFunction")
local MerchantUpdate = remote("MerchantUpdate", "RemoteEvent")
local OpenMerchant = remote("OpenMerchant", "RemoteEvent")

------------------------------------------------------------------------
-- Reading
------------------------------------------------------------------------

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	return MerchantConfig.State(data)
end

_G.GetMerchantState = stateFor

-- When Juniper packs up, as a unix time, or nil if he is not out. Read by
-- the welcome back card so a returning player is told he is in town.
_G.MerchantOpenUntil = function()
	local ok, state = pcall(stateFor, nil, os.time())
	if ok and type(state) == "table" and state.open and state.closesAt then
		return state.closesAt
	end
	return nil
end

GetMerchant.OnServerInvoke = function(player)
	return stateFor(player)
end

local function push(player)
	local state = stateFor(player)
	if state then
		MerchantUpdate:FireClient(player, state)
	end
end

_G.PushMerchant = push

local function pushAll()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(push, player)
	end
end

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

BuyFromMerchant.OnServerInvoke = function(player, slot)
	if _G.RateCheck and _G.RateCheck(player, "BuyFromMerchant") == false then
		return { success = false, message = "One moment." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end

	local offer, reason = MerchantConfig.Offer(data, slot)
	if not offer then
		return { success = false, message = reason or "He cannot sell you that.", state = MerchantConfig.State(data) }
	end

	-- Charge first. RemoveCurrency checks the balance again itself and refuses
	-- rather than going negative, so a save that changed between the check and
	-- here cannot be overdrawn.
	if not _G.PlayerData.RemoveCurrency(player, "petals", offer.price) then
		return { success = false, message = "Not enough Petals.", state = MerchantConfig.State(data) }
	end

	-- Write the slot off the cart before handing anything over, so a failure
	-- part way through can never sell the same slot twice
	MerchantConfig.MarkBought(data, offer.slot)

	if not _G.PlayerData.AddItem(player, offer.category, offer.itemId) then
		-- Nothing was handed over, so put the Petals back and leave the slot
		-- written off rather than risk paying twice
		_G.PlayerData.AddCurrency(player, "petals", offer.price)
		warn("[Merchant] could not add " .. tostring(offer.itemId) .. " for " .. player.Name)
		return { success = false, message = "That would not fit in your bag.", state = MerchantConfig.State(data) }
	end

	-- No quest or achievement hook on purpose. QuestDatabase has no buying
	-- quest type and AchievementDatabase has no buying stat, so there is
	-- nothing truthful to report yet. Worth adding a "visit the cart" daily
	-- once James has seen the feature, which is in the queue.
	-- Going out to a trader is the whole point of the street, and nothing
	-- counted it until December 3
	if _G.QuestProgress then
		pcall(_G.QuestProgress, player, "BuyFromCart", 1, {})
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		pcall(_G.AchievementCheck.Increment, player, "traderPurchases", 1)
	end

	if _G.LogAnalytics then
		pcall(_G.LogAnalytics, "MerchantPurchase", player, {
			slot = offer.slot,
			itemId = offer.itemId,
			kind = offer.kind,
			price = offer.price,
		})
	end
	if _G.Notify then
		pcall(_G.Notify, player, {
			type = "success",
			title = "From the cart",
			message = offer.name .. " is yours.",
			priority = 2,
		})
	end

	return {
		success = true,
		granted = { name = offer.name, kind = offer.kind, itemId = offer.itemId, price = offer.price },
		state = MerchantConfig.State(data),
	}
end

------------------------------------------------------------------------
-- The cart in the world
------------------------------------------------------------------------

local World = Workspace:WaitForChild(WorldConfig.WorldFolderName, 60)
if not World then
	warn("[Merchant] no world folder, nothing to park on")
	return
end

local CREAM = Color3.fromRGB(252, 240, 220)
local WOOD = Color3.fromRGB(162, 118, 80)
local WOOD_DARK = Color3.fromRGB(120, 86, 58)
local CLOTH = Color3.fromRGB(196, 170, 212)
local CLOTH_PALE = Color3.fromRGB(240, 228, 246)
local LEAF = Color3.fromRGB(132, 176, 118)
local BRASS = Color3.fromRGB(212, 174, 96)
local FUR = Color3.fromRGB(150, 128, 112)
local FUR_DARK = Color3.fromRGB(112, 94, 82)
local DARK = Color3.fromRGB(60, 48, 44)

local function part(parent, name, size, cframe, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Locked = true
	for key, value in pairs(extra or {}) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function egg(parent, name, size, cframe, color, material)
	local p = part(parent, name, size, cframe, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function wheel(parent, at, color)
	local p = part(parent, "Wheel", Vector3.new(0.4, 2.6, 2.6), at * CFrame.Angles(0, math.rad(90), 0),
		color, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	part(parent, "Hub", Vector3.new(0.5, 0.7, 0.7), at * CFrame.Angles(0, math.rad(90), 0),
		BRASS, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	for spoke = 0, 3 do
		part(parent, "Spoke", Vector3.new(0.14, 2.3, 0.14),
			at * CFrame.Angles(0, 0, math.rad(spoke * 45)), WOOD_DARK, Enum.Material.Wood)
	end
	return p
end

-- A wooden handcart with a striped awning, the sort a pedlar pushes between
-- villages. Built facing +Z, which is across the street towards the shop.
local function buildCart(parent, base)
	local cart = Instance.new("Model")
	cart.Name = "Cart"

	part(cart, "Bed", Vector3.new(7.4, 0.5, 4), base * CFrame.new(0, 2.2, 0), WOOD, Enum.Material.Wood)
	part(cart, "FrontRail", Vector3.new(7.4, 1.1, 0.3), base * CFrame.new(0, 2.9, 1.85), WOOD_DARK, Enum.Material.Wood)
	part(cart, "BackRail", Vector3.new(7.4, 1.6, 0.3), base * CFrame.new(0, 3.15, -1.85), WOOD_DARK, Enum.Material.Wood)
	for _, side in ipairs({ -1, 1 }) do
		part(cart, "SideRail", Vector3.new(0.3, 1.1, 4), base * CFrame.new(side * 3.55, 2.9, 0), WOOD_DARK, Enum.Material.Wood)
		wheel(cart, base * CFrame.new(side * 3.2, 1.3, -0.4), WOOD_DARK)
		-- Awning posts
		part(cart, "Post", Vector3.new(0.22, 3.4, 0.22), base * CFrame.new(side * 3.3, 5.1, -1.6), WOOD_DARK, Enum.Material.Wood)
		part(cart, "Post", Vector3.new(0.22, 3.4, 0.22), base * CFrame.new(side * 3.3, 5.1, 1.6), WOOD_DARK, Enum.Material.Wood)
	end
	-- Handles out of the back, so it reads as something he pushes
	for _, side in ipairs({ -1, 1 }) do
		part(cart, "Handle", Vector3.new(0.22, 0.22, 2.6), base * CFrame.new(side * 2.4, 2.6, -3.1), WOOD, Enum.Material.Wood)
	end
	part(cart, "Prop", Vector3.new(0.24, 2.2, 0.24), base * CFrame.new(0, 1.2, 2.1) * CFrame.Angles(math.rad(18), 0, 0), WOOD_DARK, Enum.Material.Wood)

	-- Striped awning over the top
	for stripe = -3, 3 do
		local color = (stripe % 2 == 0) and CLOTH or CLOTH_PALE
		part(cart, "Awning", Vector3.new(1.04, 0.18, 4.2), base * CFrame.new(stripe * 1.04, 6.85, 0), color, Enum.Material.SmoothPlastic)
	end
	part(cart, "AwningEdge", Vector3.new(7.6, 0.4, 0.2), base * CFrame.new(0, 6.68, 2.1), CLOTH, Enum.Material.SmoothPlastic)
	part(cart, "AwningEdge", Vector3.new(7.6, 0.4, 0.2), base * CFrame.new(0, 6.68, -2.1), CLOTH, Enum.Material.SmoothPlastic)

	-- Crates, sacks and a lantern on the bed, so it looks loaded
	part(cart, "Crate", Vector3.new(1.4, 1.2, 1.3), base * CFrame.new(-2.4, 3.05, -0.2), WOOD, Enum.Material.WoodPlanks)
	part(cart, "Crate", Vector3.new(1.2, 1, 1.2), base * CFrame.new(2.5, 2.95, -0.4), WOOD_DARK, Enum.Material.WoodPlanks)
	egg(cart, "Sack", Vector3.new(1.5, 1.3, 1.4), base * CFrame.new(-0.2, 3.1, -0.6), CREAM, Enum.Material.SmoothPlastic)
	egg(cart, "Sack", Vector3.new(1.2, 1.1, 1.1), base * CFrame.new(1.1, 3, 0.4), Color3.fromRGB(232, 216, 190), Enum.Material.SmoothPlastic)
	part(cart, "LanternPost", Vector3.new(0.14, 1.5, 0.14), base * CFrame.new(3.1, 3.2, 1.4), WOOD_DARK, Enum.Material.Wood)
	local lamp = part(cart, "Lantern", Vector3.new(0.7, 0.9, 0.7), base * CFrame.new(3.1, 4.1, 1.4), Color3.fromRGB(255, 240, 196), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Brightness = 1.2
	light.Range = 14
	light.Color = Color3.fromRGB(255, 226, 170)
	light.Parent = lamp

	-- One solid block so players cannot walk through the cart
	part(cart, "Collider", Vector3.new(7.4, 4.6, 4), base * CFrame.new(0, 2.3, 0), WOOD,
		Enum.Material.Wood, { Transparency = 1, CanCollide = true })

	cart.PrimaryPart = cart:FindFirstChild("Bed")
	cart.Parent = parent
	return cart
end

-- Juniper himself: a grey hedgehog in a travelling cloak and a wide straw hat,
-- standing behind the cart. Built facing +Z so he looks out across the street.
local function buildMerchant(parent, base)
	local m = Instance.new("Model")
	m.Name = "Juniper"
	local soft = { CanCollide = false }

	part(m, "Collider", Vector3.new(2.6, 5.2, 2.4), base * CFrame.new(0, 2.6, 0), FUR,
		Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = true })
	egg(m, "Body", Vector3.new(3, 3.4, 2.6), base * CFrame.new(0, 2, 0), FUR)
	-- Spines across the back, which is the side the street does not see, so
	-- they read as a silhouette rather than as clutter
	for _, spine in ipairs({ { -0.8, 2.6 }, { 0, 3 }, { 0.8, 2.6 }, { -0.5, 2 }, { 0.5, 2 }, { 0, 2.3 } }) do
		egg(m, "Spine", Vector3.new(0.7, 0.9, 0.7),
			base * CFrame.new(spine[1], spine[2], -1.2) * CFrame.Angles(math.rad(-30), 0, 0), FUR_DARK)
	end
	-- Travelling cloak, pinned at the throat
	part(m, "Cloak", Vector3.new(2.9, 2.6, 0.3), base * CFrame.new(0, 1.9, -1.25), LEAF, Enum.Material.SmoothPlastic)
	part(m, "CloakFront", Vector3.new(0.9, 2.2, 0.26), base * CFrame.new(-1.15, 1.9, 1.15), LEAF, Enum.Material.SmoothPlastic)
	part(m, "CloakFront", Vector3.new(0.9, 2.2, 0.26), base * CFrame.new(1.15, 1.9, 1.15), LEAF, Enum.Material.SmoothPlastic)
	egg(m, "Clasp", Vector3.new(0.4, 0.4, 0.3), base * CFrame.new(0, 3.2, 1.2), BRASS, Enum.Material.Metal)
	egg(m, "Belly", Vector3.new(1.7, 1.9, 0.8), base * CFrame.new(0, 2, 1.1), CREAM)

	for _, side in ipairs({ -1, 1 }) do
		egg(m, "Paw", Vector3.new(0.8, 1.5, 0.8), base * CFrame.new(side * 1.4, 2.3, 0.5) * CFrame.Angles(math.rad(-25), 0, 0), FUR)
		egg(m, "Foot", Vector3.new(1, 0.5, 1.3), base * CFrame.new(side * 0.7, 0.25, 0.5), FUR_DARK)
		egg(m, "Eye", Vector3.new(0.4, 0.4, 0.3), base * CFrame.new(side * 0.55, 4.6, 1.3), DARK)
		egg(m, "Shine", Vector3.new(0.16, 0.16, 0.14), base * CFrame.new(side * 0.55 - 0.1, 4.72, 1.42), Color3.new(1, 1, 1))
		egg(m, "Ear", Vector3.new(0.6, 0.6, 0.3), base * CFrame.new(side * 1.05, 5.1, 0.3), FUR_DARK)
		for k = -1, 1, 2 do
			part(m, "Whisker", Vector3.new(1, 0.05, 0.05),
				base * CFrame.new(side * 1.1, 4.25 + k * 0.1, 1.1) * CFrame.Angles(0, 0, math.rad(side * k * 8)), CREAM)
		end
	end
	egg(m, "Snout", Vector3.new(1, 0.8, 0.9), base * CFrame.new(0, 4.2, 1.35), CREAM)
	egg(m, "Nose", Vector3.new(0.3, 0.26, 0.26), base * CFrame.new(0, 4.3, 1.75), DARK)
	-- Wide straw hat, tipped forward.
	--
	-- A Roblox cylinder runs along its X axis, so a flat disc has to be built
	-- as (thickness, diameter, diameter) and stood up with a quarter turn
	-- about Z. Built as (diameter, thickness, diameter) it draws as a plate on
	-- its edge, which is invisible head on and is how the first hat vanished.
	local upright = CFrame.Angles(0, 0, math.rad(90))
	local straw = Color3.fromRGB(230, 200, 140)
	local function disc(discName, diameter, thickness, at, color)
		return part(m, discName, Vector3.new(thickness, diameter, diameter), at * upright,
			color, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	end
	local tilt = CFrame.Angles(math.rad(10), 0, 0)
	disc("HatBrim", 4.6, 0.22, base * CFrame.new(0, 5.55, 0.1) * tilt, straw)
	disc("HatCrown", 2.1, 1, base * CFrame.new(0, 6.05, -0.02) * tilt, straw)
	disc("HatBand", 2.22, 0.32, base * CFrame.new(0, 5.72, 0.06) * tilt, CLOTH)

	local head = egg(m, "Head", Vector3.new(2.5, 2.3, 2.4), base * CFrame.new(0, 4.5, 0), FUR)
	m.PrimaryPart = head

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(190, 30)
	tag.StudsOffset = Vector3.new(0, 3.4, 0)
	tag.MaxDistance = 34
	tag.Parent = head
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = MerchantConfig.Name
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag

	for _, item in ipairs(m:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Locked = true
		end
	end
	m.Parent = parent
	return m
end

local refreshSign

-- The signpost that stays on the pitch while he is away, so an empty pavement
-- says something instead of nothing
local function buildSign(parent, base)
	local sign = Instance.new("Model")
	sign.Name = "Sign"
	part(sign, "Post", Vector3.new(0.3, 4, 0.3), base * CFrame.new(0, 2, 0), WOOD_DARK, Enum.Material.Wood)
	-- Turned to face the street. Everything else on this pitch is built facing
	-- +Z, but a SurfaceGui's Front face is the part's own -Z, so a board left
	-- the same way round as the cart shows its blank back to the pavement.
	-- Six studs across and two and a bit tall, because it now carries three
	-- lines rather than two and the third is the longest of them
	local board = part(sign, "Board", Vector3.new(6, 2.2, 0.22),
		base * CFrame.new(0, 4.4, 0.05) * CFrame.Angles(0, math.pi, 0), WOOD, Enum.Material.WoodPlanks)
	part(sign, "Base", Vector3.new(1.6, 0.4, 1.6), base * CFrame.new(0, 0.2, 0), Color3.fromRGB(176, 170, 160), Enum.Material.Cobblestone)

	local label = Instance.new("SurfaceGui")
	label.Name = "Notice"
	label.Face = Enum.NormalId.Front
	label.CanvasSize = Vector2.new(400, 160)
	label.Parent = board
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.fromRGB(70, 56, 46)
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Text = "Back soon"
	text.Parent = label

	sign.PrimaryPart = board
	sign.Parent = parent
	return sign
end

------------------------------------------------------------------------
-- Arriving and leaving
------------------------------------------------------------------------

local pitch = nil
local standing = false

local function pitchFolder()
	if pitch and pitch.Parent then
		return pitch
	end
	local street = World:FindFirstChild("StreetLife") or World
	local existing = street:FindFirstChild(PITCH_NAME)
	if existing then
		existing:Destroy()
	end
	pitch = Instance.new("Folder")
	pitch.Name = PITCH_NAME
	pitch.Parent = street
	return pitch
end

local function clearPitch()
	local folder = pitchFolder()
	for _, child in ipairs(folder:GetChildren()) do
		child:Destroy()
	end
end

-- The cart stands behind the merchant from the street's point of view, so a
-- player walking up meets him first and the cart is what he is standing at
local function arrive()
	clearPitch()
	local folder = pitchFolder()
	local base = CFrame.new(MerchantConfig.Pitch) * CFrame.Angles(0, math.rad(MerchantConfig.Facing), 0)

	buildCart(folder, base * CFrame.new(0, 0, -2.2))
	local merchant = buildMerchant(folder, base * CFrame.new(0, 0, 1.6))

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BrowsePrompt"
	prompt.ActionText = "Browse the cart"
	prompt.ObjectText = MerchantConfig.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = merchant.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local state = stateFor(player)
		if state then
			OpenMerchant:FireClient(player, state)
		end
	end)

	standing = true
end

local function leave()
	clearPitch()
	local folder = pitchFolder()
	local base = CFrame.new(MerchantConfig.Pitch) * CFrame.Angles(0, math.rad(MerchantConfig.Facing), 0)
	buildSign(folder, base * CFrame.new(0, 0, 0.4))
	standing = false
	-- Fill in the hour straight away. Waiting for the first tick left the sign
	-- reading its placeholder for up to a minute, which is exactly the minute a
	-- player who just joined is walking past it.
	refreshSign()
end

-- The sign counts down in whole hours. It is read from across the street, so
-- an exact minute would be unreadable and is not worth the DataModel writes.
-- The hours are rounded rather than floored: five hours short of a minute is
-- "back in 5 hours", not "back in 4", which would send somebody out too early.
--
-- The third line is what he is bringing, by rarity. A shut cart that says only
-- when it opens tells a player when to come back and nothing about whether it
-- is worth coming back, and the stock is dealt a day ahead anyway, so saying it
-- costs nothing and gives somebody four hours to go and earn the Petals for a
-- Rare seed. Rarities and not names, so no undiscovered hybrid is handed over.
function refreshSign()
	local folder = pitchFolder()
	local sign = folder:FindFirstChild("Sign")
	local board = sign and sign:FindFirstChild("Board")
	local text = board and board:FindFirstChild("Notice") and board.Notice:FindFirstChild("Text")
	if not text then
		return
	end
	local visit = MerchantConfig.Visit()
	local away = math.max(0, visit.opensAt - os.time())
	local when
	if away < 3600 then
		when = "back within the hour"
	else
		local hours = math.floor(away / 3600 + 0.5)
		when = "back in " .. hours .. (hours == 1 and " hour" or " hours")
	end
	local ok, bringing = pcall(MerchantConfig.StockLine, visit.day)
	local lines = { MerchantConfig.Name, when }
	if ok and bringing then
		table.insert(lines, "bringing " .. bringing)
	end
	text.Text = table.concat(lines, "\n")
end

local function tick()
	local open = MerchantConfig.IsOpen()
	if open and not standing then
		arrive()
		pushAll()
		-- A handbell for the whole server, and a shimmer over the cart for
		-- anybody on the street to see. Only here, in the branch where he has
		-- just this minute pulled up, and not in arrive(), which also runs at
		-- boot on a server that starts in the middle of a round.
		pcall(WorldCues.Play, "merchantArrives", {
			parent = pitchFolder(),
			at = MerchantConfig.Pitch + Vector3.new(0, 3.2, 0),
		})
		for _, player in ipairs(Players:GetPlayers()) do
			if _G.Notify then
				pcall(_G.Notify, player, {
					type = "info",
					title = MerchantConfig.Name,
					message = "A cart has pulled up on the street.",
					priority = 1,
				})
			end
		end
	elseif not open and standing then
		leave()
		pushAll()
	elseif not open then
		refreshSign()
	end
end

if MerchantConfig.IsOpen() then
	arrive()
else
	leave()
end

task.spawn(function()
	while true do
		task.wait(CHECK_SECONDS)
		local ok, err = pcall(tick)
		if not ok then
			warn("[Merchant] " .. tostring(err))
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		local waited = 0
		while waited < 20 do
			if _G.PlayerData and _G.PlayerData.GetData(player) then
				break
			end
			task.wait(0.25)
			waited = waited + 0.25
		end
		if player.Parent then
			push(player)
		end
	end)
end)

print("[Merchant] Ready. " .. (standing and "In town." or "On the road."))
