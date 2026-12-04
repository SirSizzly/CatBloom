-- VillagerOrders.server.lua (ServerScriptService)
--
-- Four villagers who want flowers, and the board by the fountain that lists
-- what they are asking for.
--
-- This exists because of one line in the first outside playtest: "there is
-- nothing to do while waiting around". A new save has eight squares and
-- flowers that take minutes, so the loop is thirty seconds of tapping and then
-- a wait. Orders do not shorten the wait, they give it a point: you are now
-- growing a particular thing for a particular person by a particular time,
-- rather than growing whatever was cheapest and selling it to nobody.
--
-- The villagers stand along the street rather than together, because the
-- street is the other thing nobody uses. Players spawn, find their gate and
-- never come back out. Four reasons to walk it, spread out, is the cheapest
-- fix for that there is.
--
-- The maths is all in ServerStorage.OrderConfig so it can be tested without a
-- server. This file is the world, the remotes and the validation.
--
-- The rule that must not bend: delivery is in person, out of the player's own
-- bag, through a prompt they walk up to and pull. The cats pick and the fairy
-- sows and neither of them ever delivers, because the automation runs the task
-- and does not trade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local OrderConfig = require(ServerStorage:WaitForChild("OrderConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

------------------------------------------------------------------------
-- Where everybody stands
------------------------------------------------------------------------

-- Spread along both pavements so walking the street is the way you collect
-- them. The south pavement sits at z -10 and the north at z 10; Juniper's
-- pitch is at x -12 on the south side, so nobody is put near it.
--
-- These x values are not guesses. A sweep of both pavements measured how much
-- room each spot has before it meets a lamp post, a fence or a planter, and
-- these are the four clearest, spread as far apart as the clear ground allows.
-- The first set was guessed and put Marigold 2.2 studs behind a lamp post and
-- two others inside a fence, which a screenshot showed immediately.
local STANDS = {
	Marigold =   { at = Vector3.new(4, 0.25, -10.5),   facing = 0 },    -- 9.1 studs clear
	Thistle =    { at = Vector3.new(20, 0.25, -10.5),  facing = 0 },    -- 7.2 studs clear
	Rowan =      { at = Vector3.new(-22, 0.25, 10.5),  facing = 180 },  -- 5.2 studs clear
	Clementine = { at = Vector3.new(6, 0.25, 10.5),    facing = 180 },  -- 7.2 studs clear
}

-- The board goes in the park, between the street and the fountain, so it is
-- the first thing you meet walking in and you can read the whole day off it
-- without doing a circuit of the village.
local BOARD_AT = CFrame.new(Vector3.new(0, 0.2, -23)) * CFrame.Angles(0, 0, 0)

local FOLDER_NAME = "Villagers"

------------------------------------------------------------------------
-- Building a villager
------------------------------------------------------------------------

-- The world is animal folk in soft rounded shapes, which is what Juniper is
-- and what the tester singled out as the game's identity when he praised the
-- owl. So these are built the same way rather than as Roblox avatars: one
-- shared body, and the trade does the rest.

local CREAM = Color3.fromRGB(246, 236, 220)
local DARK = Color3.fromRGB(64, 56, 54)

-- Everything in this village is SmoothPlastic. The clothing was built with
-- Fabric, which at this scale draws as hessian and made a baker's apron look
-- like a sack next to the soft pastel of everything around it.
local CLOTH = Enum.Material.SmoothPlastic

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
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(extra or {}) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function egg(parent, name, size, cframe, color, material, extra)
	local p = part(parent, name, size, cframe, color, material, extra)
	p.Shape = Enum.PartType.Ball
	return p
end

-- A flat disc. A Roblox cylinder runs along its own X axis, so this is built
-- as (thickness, diameter, diameter) and stood upright with a quarter turn
-- about Z. Built the other way round it draws as a plate on its edge, which is
-- invisible head on and is how Juniper's hat vanished once already.
local function disc(parent, name, diameter, thickness, cframe, color, material)
	return part(parent, name, Vector3.new(thickness, diameter, diameter),
		cframe * CFrame.Angles(0, 0, math.rad(90)), color, material,
		{ Shape = Enum.PartType.Cylinder })
end

-- How each one looks. The rule from December 1 is that a design matches the
-- name, so a baker is round and floury and a dyer has stained arms.
local LOOKS = {
	Marigold = {
		fur = Color3.fromRGB(242, 206, 150),
		trim = Color3.fromRGB(250, 206, 120),
		build = { width = 3.2, height = 3.2 },     -- round, from the bread
		ears = "round",
		apron = Color3.fromRGB(248, 242, 230),      -- flour white
		headscarf = Color3.fromRGB(250, 206, 120),  -- egg yolk
	},
	Thistle = {
		fur = Color3.fromRGB(198, 196, 206),
		trim = Color3.fromRGB(150, 160, 230),
		build = { width = 2.4, height = 3.6 },     -- thin and tall
		ears = "long",
		apron = Color3.fromRGB(142, 112, 90),       -- leather
		stained = Color3.fromRGB(120, 134, 210),    -- blue to the elbow
	},
	Rowan = {
		fur = Color3.fromRGB(226, 196, 162),
		trim = Color3.fromRGB(246, 196, 108),
		build = { width = 3, height = 3.3 },
		ears = "round",
		apron = Color3.fromRGB(238, 232, 214),      -- pale canvas coat
		beeHat = true,
	},
	Clementine = {
		fur = Color3.fromRGB(216, 208, 214),        -- gone grey
		trim = Color3.fromRGB(196, 150, 220),
		build = { width = 2.7, height = 3.4 },
		ears = "long",
		apron = Color3.fromRGB(126, 106, 140),      -- a good coat gone shabby
		glasses = true,
	},
}

-- Each villager has a generated mesh of their own. The hand built bodies
-- below came first and were a stack of eggs: a cream one read as a snowman
-- rather than a beekeeper, which is the whole reason these exist.
local MESHES = {
	Marigold = "NPC_marigold_baker",
	Thistle = "NPC_thistle_dyer",
	Rowan = "NPC_rowan_beekeeper",
	Clementine = "NPC_clementine_collector",
}

local function buildVillager(parent, villager, base)
	local look = LOOKS[villager.id]
	local model = Instance.new("Model")
	model.Name = villager.id
	local w, h = look.build.width, look.build.height
	local builtFromMesh = false
	-- Declared out here because both the mesh path and the hand built path
	-- set it, and the name tag and order prompt below hang off it either way
	local head

	-- Something solid to walk into, so a villager is not a ghost
	part(model, "Collider", Vector3.new(w * 0.9, h * 1.8, w * 0.8),
		base * CFrame.new(0, h * 0.9, 0), look.fur, Enum.Material.SmoothPlastic,
		{ Transparency = 1, CanCollide = true, CanQuery = true })

	-- The mesh, when there is one. Everything below it is skipped, but the
	-- Collider above and the Head further down are still built: the Head
	-- carries the name tag and the order prompt, and the Collider is what
	-- VillagerLife drives when they walk. Both are invisible either way, so
	-- the mesh is the only thing anyone sees.
	local meshName = MESHES[villager.id]
	local meshTemplate = meshName and ReplicatedStorage:FindFirstChild("Assets")
		and ReplicatedStorage.Assets:FindFirstChild(meshName)
	if meshTemplate then
		local body = meshTemplate:Clone()
		body.Name = "Body"
		for _, d in ipairs(body:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		body.Parent = model
		-- Scaled to the height this villager was always drawn at, so the
		-- stands, the prompt reach and the carried props all still line up
		local extents = body:GetExtentsSize()
		if extents.Y > 0 then
			body:ScaleTo(body:GetScale() * ((h * 1.45) / extents.Y))
		end
		local _, scaled = body:GetBoundingBox()
		-- Turned to face the collider's +Z.
		--
		-- VillagerLife aims +Z at wherever a villager is heading or whoever
		-- they are talking to, and the old hand built bodies were drawn that
		-- way. These generated ones are not: their faces sit on -Z, so every
		-- villager was walking backwards down the street and dragging their
		-- cart behind them. Correcting it here rather than in the walk code
		-- means walking, talking and the cart all line up at once.
		body:PivotTo(base * CFrame.new(0, scaled.Y / 2, 0) * CFrame.Angles(0, math.pi, 0))

		-- An invisible head, in the same place the built one would have been
		local headY = h * 1.32
		head = part(model, "Head", Vector3.new(w * 0.82, w * 0.78, w * 0.8),
			base * CFrame.new(0, headY, 0), look.fur, Enum.Material.SmoothPlastic,
			{ Transparency = 1, CanCollide = false, CanQuery = false })
		model.PrimaryPart = head
		builtFromMesh = true
	end

	if not builtFromMesh then
	egg(model, "Body", Vector3.new(w, h, w * 0.85), base * CFrame.new(0, h * 0.62, 0), look.fur)
	egg(model, "Belly", Vector3.new(w * 0.58, h * 0.56, w * 0.3),
		base * CFrame.new(0, h * 0.6, w * 0.36), CREAM)

	-- The trade's own clothing, which is most of what tells them apart.
	--
	-- Built as squashed balls rather than slabs. A flat block apron came out
	-- as a white rectangle wider than the body it hung on, which on a round
	-- animal read as a sandwich board rather than a pinafore.
	egg(model, "Apron", Vector3.new(w * 0.62, h * 0.52, w * 0.52),
		base * CFrame.new(0, h * 0.5, w * 0.2), look.apron)
	egg(model, "ApronTie", Vector3.new(w * 0.94, h * 0.1, w * 0.84),
		base * CFrame.new(0, h * 0.72, 0), look.trim)

	for _, side in ipairs({ -1, 1 }) do
		local armColor = look.stained or look.fur
		egg(model, "Arm", Vector3.new(w * 0.26, h * 0.46, w * 0.26),
			base * CFrame.new(side * w * 0.52, h * 0.62, w * 0.14)
				* CFrame.Angles(math.rad(-14), 0, 0), armColor)
		egg(model, "Foot", Vector3.new(w * 0.3, 0.42, w * 0.42),
			base * CFrame.new(side * w * 0.22, 0.21, w * 0.1), DARK)
	end

	local headY = h * 1.32
	head = egg(model, "Head", Vector3.new(w * 0.82, w * 0.78, w * 0.8),
		base * CFrame.new(0, headY, 0), look.fur)
	egg(model, "Snout", Vector3.new(w * 0.34, w * 0.26, w * 0.3),
		base * CFrame.new(0, headY - w * 0.08, w * 0.42), CREAM)
	egg(model, "Nose", Vector3.new(0.26, 0.22, 0.22),
		base * CFrame.new(0, headY - w * 0.05, w * 0.56), DARK)

	for _, side in ipairs({ -1, 1 }) do
		egg(model, "Eye", Vector3.new(0.3, 0.32, 0.24),
			base * CFrame.new(side * w * 0.2, headY + w * 0.07, w * 0.37), DARK)
		egg(model, "Shine", Vector3.new(0.12, 0.12, 0.1),
			base * CFrame.new(side * w * 0.2 - 0.07, headY + w * 0.12, w * 0.43),
			Color3.new(1, 1, 1))
		if look.ears == "long" then
			egg(model, "Ear", Vector3.new(w * 0.18, w * 0.5, w * 0.16),
				base * CFrame.new(side * w * 0.26, headY + w * 0.52, -w * 0.05)
					* CFrame.Angles(0, 0, math.rad(side * 10)), look.fur)
		else
			egg(model, "Ear", Vector3.new(w * 0.3, w * 0.3, w * 0.16),
				base * CFrame.new(side * w * 0.33, headY + w * 0.34, 0), look.fur)
		end
		if look.glasses then
			disc(model, "Lens", w * 0.26, 0.06,
				base * CFrame.new(side * w * 0.2, headY + w * 0.07, w * 0.44),
				Color3.fromRGB(226, 240, 248), Enum.Material.Glass)
		end
	end

	-- Headgear, which is the fastest read at a distance
	-- Headgear sits ON the head, so it has to be smaller than the head. The
	-- first scarf was 2.88 across against a 2.62 head and swallowed her.
	if look.headscarf then
		egg(model, "Scarf", Vector3.new(w * 0.76, w * 0.42, w * 0.74),
			base * CFrame.new(0, headY + w * 0.26, -w * 0.03), look.headscarf)
		-- the knot, at the back
		egg(model, "ScarfKnot", Vector3.new(w * 0.2, w * 0.2, w * 0.24),
			base * CFrame.new(0, headY + w * 0.18, -w * 0.4), look.headscarf)
	end
	if look.beeHat then
		disc(model, "HatBrim", w * 1.25, 0.18,
			base * CFrame.new(0, headY + w * 0.42, 0), CREAM, Enum.Material.SmoothPlastic)
		disc(model, "HatCrown", w * 0.6, w * 0.3,
			base * CFrame.new(0, headY + w * 0.56, 0), CREAM, Enum.Material.SmoothPlastic)
		-- Netting pushed back off the face, so you can see who it is
		part(model, "Netting", Vector3.new(w * 1.2, w * 0.7, 0.08),
			base * CFrame.new(0, headY + w * 0.1, -w * 0.5), CREAM, Enum.Material.SmoothPlastic,
			{ Transparency = 0.55 })
	end

	model.PrimaryPart = head
	end   -- not builtFromMesh

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(210, 44)
	tag.StudsOffset = Vector3.new(0, w * 0.9, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 34
	tag.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = villager.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Parent = tag

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OrderPrompt"
	prompt.ObjectText = villager.name
	prompt.ActionText = "Talk"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = head

	model.Parent = parent
	return model, prompt
end

------------------------------------------------------------------------
-- The board
------------------------------------------------------------------------

local function buildBoard(parent, base)
	local model = Instance.new("Model")
	model.Name = "OrderBoard"

	-- Built from parts rather than a generated mesh.
	--
	-- The mesh it used was bare orange timber, which is exactly the "does not
	-- match the theme" James called out, and a second generation came back
	-- orange again. Parts are the honest answer here: the palette is the one
	-- the cottages and the street signs already use, so it cannot drift.
	local cream = Color3.fromRGB(250, 243, 228)
	local sage = Color3.fromRGB(150, 176, 148)
	local roof = Color3.fromRGB(196, 136, 150)
	local paper = Color3.fromRGB(255, 253, 247)
	local blossom = Color3.fromRGB(242, 184, 204)

	for _, side in ipairs({ -1, 1 }) do
		part(model, "Post", Vector3.new(0.34, 4.4, 0.34),
			base * CFrame.new(side * 1.75, 2.2, 0), cream, Enum.Material.WoodPlanks)
		part(model, "PostFoot", Vector3.new(0.52, 0.3, 0.52),
			base * CFrame.new(side * 1.75, 0.15, 0), sage, Enum.Material.SmoothPlastic)
	end

	-- The face, with a frame a little proud of it so it casts a line
	part(model, "Face", Vector3.new(3.5, 2.5, 0.16),
		base * CFrame.new(0, 3.2, 0), cream, Enum.Material.WoodPlanks)
	part(model, "FrameTop", Vector3.new(3.9, 0.26, 0.3), base * CFrame.new(0, 4.52, 0), sage, Enum.Material.Wood)
	part(model, "FrameBottom", Vector3.new(3.9, 0.26, 0.3), base * CFrame.new(0, 1.88, 0), sage, Enum.Material.Wood)
	for _, side in ipairs({ -1, 1 }) do
		part(model, "FrameSide", Vector3.new(0.26, 2.9, 0.3), base * CFrame.new(side * 1.82, 3.2, 0), sage, Enum.Material.Wood)
	end

	-- A little pitched roof, so rain has somewhere to go and the eye has a top
	local function slope(name, offsetX, turn)
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Size = Vector3.new(0.3, 0.7, 2.3)
		w.CFrame = base * CFrame.new(offsetX, 5.1, 0) * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, math.rad(90))
		w.Color = roof
		w.Material = Enum.Material.Slate
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CastShadow = false
		w.Parent = model
	end
	slope("RoofLeft", -1.1, 0)
	slope("RoofRight", 1.1, math.pi)
	part(model, "Ridge", Vector3.new(4.6, 0.22, 0.4), base * CFrame.new(0, 5.5, 0), sage, Enum.Material.Wood)

	-- Notes pinned to it, slightly askew, because a tidy board looks unused
	local notes = { { -1.0, 3.6, 4 }, { 0.15, 3.5, -6 }, { 1.05, 3.75, 3 }, { -0.5, 2.7, -3 }, { 0.85, 2.65, 5 } }
	for index, n in ipairs(notes) do
		part(model, "Note" .. index, Vector3.new(0.72, 0.9, 0.06),
			base * CFrame.new(n[1], n[2], -0.12) * CFrame.Angles(0, 0, math.rad(n[3])),
			paper, Enum.Material.SmoothPlastic)
	end

	-- A sprig along the top, tying it to everything else in the village
	for index = 1, 5 do
		local bx = -1.5 + (index - 1) * 0.75
		local bloom = Instance.new("Part")
		bloom.Name = "Blossom" .. index
		bloom.Shape = Enum.PartType.Ball
		bloom.Size = Vector3.new(0.46, 0.46, 0.46)
		bloom.CFrame = base * CFrame.new(bx, 4.74 + (index % 2) * 0.12, -0.1)
		bloom.Color = index % 2 == 0 and blossom or Color3.fromRGB(214, 198, 236)
		bloom.Material = Enum.Material.SmoothPlastic
		bloom.Anchored = true
		bloom.CanCollide = false
		bloom.CanQuery = false
		bloom.CastShadow = false
		bloom.Parent = model
	end

	-- Something to walk into and something to pull
	local anchor = part(model, "Anchor", Vector3.new(3.6, 4.6, 1),
		base * CFrame.new(0, 2.3, 0), cream, Enum.Material.Wood,
		{ Transparency = 1, CanCollide = true, CanQuery = true })
	model.PrimaryPart = anchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BoardPrompt"
	prompt.ObjectText = "Order board"
	prompt.ActionText = "Read"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Parent = anchor

	local sign = Instance.new("BillboardGui")
	sign.Name = "BoardTag"
	sign.Size = UDim2.fromOffset(230, 44)
	sign.StudsOffset = Vector3.new(0, 3.4, 0)
	sign.MaxDistance = 52
	sign.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "Orders"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Parent = sign

	model.Parent = parent
	return model, prompt
end

------------------------------------------------------------------------
-- Remotes
------------------------------------------------------------------------

local function remote(name, class)
	local existing = Remotes:FindFirstChild(name)
	if existing then
		return existing
	end
	local made = Instance.new(class)
	made.Name = name
	made.Parent = Remotes
	return made
end

local GetOrders = remote("GetOrders", "RemoteFunction")
local TakeOrder = remote("TakeOrder", "RemoteFunction")
local DeliverOrder = remote("DeliverOrder", "RemoteFunction")
local OrdersUpdated = remote("OrdersUpdated", "RemoteEvent")
local OpenOrders = remote("OpenOrders", "RemoteEvent")

------------------------------------------------------------------------
-- Reading the state out
------------------------------------------------------------------------

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	local now = os.time()
	local active, lapsed = OrderConfig.Active(data, now)

	-- Tell the player what quietly ran out while they were away, once, rather
	-- than letting an order vanish with no explanation
	if #lapsed > 0 and _G.Notify then
		for _, order in ipairs(lapsed) do
			_G.Notify(player, {
				type = "info",
				title = "An order ran out",
				message = order.villagerName .. " gave up waiting. Nothing lost.",
				priority = 1,
			})
		end
	end

	local held = {}
	for _, order in ipairs(active) do
		table.insert(held, {
			villagerId = order.villagerId,
			villagerName = order.villagerName,
			lines = order.lines,
			petals = order.petals,
			dueAt = order.dueAt,
			secondsLeft = math.max(0, order.dueAt - now),
			missing = OrderConfig.Missing(data, order),
			ready = OrderConfig.CanDeliver(data, order),
		})
	end

	local offers = {}
	for _, villager in ipairs(OrderConfig.Villagers) do
		local offer = OrderConfig.OfferFor(data, villager.id, now, player.UserId)
		table.insert(offers, {
			villagerId = villager.id,
			villagerName = villager.name,
			trade = villager.trade,
			blurb = villager.blurb,
			accent = villager.accent,
			friendship = OrderConfig.Read(data).friendship[villager.id] or 0,
			taken = OrderConfig.Holding(data, villager.id, now) ~= nil,
			offer = offer and {
				lines = offer.lines,
				petals = offer.petals,
				hours = offer.duration / 3600,
			} or nil,
		})
	end

	return {
		held = held,
		offers = offers,
		maxHeld = OrderConfig.MaxHeld,
		delivered = OrderConfig.Read(data).delivered or 0,
	}
end

local function push(player)
	local state = stateFor(player)
	if state then
		OrdersUpdated:FireClient(player, state)
	end
end
_G.PushOrders = push

------------------------------------------------------------------------
-- Taking and delivering
------------------------------------------------------------------------

GetOrders.OnServerInvoke = function(player)
	return stateFor(player)
end

TakeOrder.OnServerInvoke = function(player, villagerId)
	if type(villagerId) ~= "string" or not OrderConfig.VillagerById[villagerId] then
		return { ok = false, reason = "No such villager." }
	end
	if _G.RateCheck and not _G.RateCheck(player, "TakeOrder") then
		return { ok = false, reason = "One moment." }
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { ok = false, reason = "Your garden is still loading." }
	end

	local order, why = OrderConfig.Take(data, villagerId, os.time(), player.UserId)
	if not order then
		return { ok = false, reason = why }
	end
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("OrderTaken", player, { villager = villagerId })
	end
	push(player)
	return { ok = true, order = order }
end

DeliverOrder.OnServerInvoke = function(player, villagerId)
	if type(villagerId) ~= "string" or not OrderConfig.VillagerById[villagerId] then
		return { ok = false, reason = "No such villager." }
	end
	if _G.RateCheck and not _G.RateCheck(player, "DeliverOrder") then
		return { ok = false, reason = "One moment." }
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { ok = false, reason = "Your garden is still loading." }
	end

	-- Delivery is in person: the player has to be standing at the villager.
	-- This is the line that keeps the automation out of trading, so it is
	-- checked on the server against the server's own copy of the character,
	-- which is the thing that caught two prompt bugs in December.
	local stand = STANDS[villagerId]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (stand and root) then
		return { ok = false, reason = "Go and see them." }
	end
	if (root.Position - stand.at).Magnitude > 18 then
		return { ok = false, reason = "You have to hand them over in person." }
	end

	local result, why = OrderConfig.Deliver(data, villagerId, os.time())
	if not result then
		return { ok = false, reason = why }
	end

	_G.PlayerData.AddCurrency(player, "petals", result.petals)
	local bonus = 0
	if result.step then
		bonus = result.step.petals
		_G.PlayerData.AddCurrency(player, "petals", bonus)
		if _G.Notify then
			_G.Notify(player, {
				type = "reward",
				title = result.order.villagerName .. " counts you a friend",
				message = ("%d orders filled. %d Petals."):format(result.friendship, bonus),
				priority = 2,
			})
		end
	end

	-- How many flowers actually changed hands, for the quests and the
	-- achievement that count flowers rather than orders
	local handed = 0
	for _, line in ipairs(result.order.lines or {}) do
		handed = handed + (line.count or 0)
	end

	if _G.QuestProgress then
		_G.QuestProgress(player, "DeliverOrders", 1, { villager = villagerId })
		-- SellFlowers had nothing firing it at all, so Market Run was a daily
		-- quest nobody could finish. Handing flowers over for Petals is the
		-- only sale in the game, so this is what it counts.
		if handed > 0 then
			_G.QuestProgress(player, "SellFlowers", handed, {})
		end
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(player, "ordersDelivered", 1)
		if handed > 0 then
			_G.AchievementCheck.Increment(player, "flowersSold", handed)
		end
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("OrderDelivered", player, {
			villager = villagerId, petals = result.petals, friendship = result.friendship,
		})
	end
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end
	push(player)
	if _G.PushNextGoal then
		_G.PushNextGoal(player)
	end

	return {
		ok = true,
		petals = result.petals,
		bonus = bonus,
		friendship = result.friendship,
		villagerName = result.order.villagerName,
	}
end

------------------------------------------------------------------------
-- The world
------------------------------------------------------------------------

local function build()
	local world = Workspace:WaitForChild("CatBloomWorld", 30)
	if not world then
		warn("[VillagerOrders] No CatBloomWorld, so nobody was placed")
		return
	end
	local existing = world:FindFirstChild(FOLDER_NAME)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = world

	for _, villager in ipairs(OrderConfig.Villagers) do
		local stand = STANDS[villager.id]
		if stand then
			local base = CFrame.new(stand.at) * CFrame.Angles(0, math.rad(stand.facing), 0)
			local _, prompt = buildVillager(folder, villager, base)
			prompt.Triggered:Connect(function(who)
				OpenOrders:FireClient(who, villager.id)
				push(who)
			end)
		end
	end

	local _, boardPrompt = buildBoard(folder, BOARD_AT)
	boardPrompt.Triggered:Connect(function(who)
		OpenOrders:FireClient(who, nil)
		push(who)
	end)
end

build()

Players.PlayerAdded:Connect(function(player)
	task.delay(4, function()
		if player.Parent then
			push(player)
		end
	end)
end)

print("[VillagerOrders] Ready with " .. #OrderConfig.Villagers .. " villagers")
