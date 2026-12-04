-- VillagerLife.server.lua (ServerScriptService)
--
-- Gets the villagers off their marks and walking the street.
--
-- They are not Roblox avatars and have no skeleton, so there are no animation
-- tracks to play. That is not a loss here. These are soft rounded animal folk
-- with no visible legs, and a stiff humanoid walk cycle on a round owl reads
-- worse than motion built by hand. So the walk is procedural: a bob on each
-- stride, a lean into the turn, a settle when they stop, and a glance at you
-- when you come near while they are standing still.
--
-- VillagerOrders builds them out of anchored parts positioned absolutely from
-- a base CFrame, which cannot be moved as a unit. So each one is re-rigged
-- once here: everything welded to its collider, everything unanchored but the
-- collider, and from then on the whole villager moves by one part. That is the
-- same shape the cats already use, and it means a walking villager costs one
-- CFrame write a frame rather than twenty.
--
-- Routes stay inside the street itself. MainStreet is 14 studs deep centred on
-- z 0, and a sweep for collidable geometry in that band between x -40 and x 40
-- came back with nothing but the ground, so a villager on these paths cannot
-- walk into a lamp post or a planter the way the first set of stands did.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FOLDER_NAME = "Villagers"

-- Cozy pace. Faster than this and they read as commuters.
local WALK_SPEED = 4.6
local TURN_RATE = 3.2          -- radians a second
local ARRIVE_WITHIN = 0.9

-- The bob is what sells a legless body as walking. Two steps a stride.
local BOB_HEIGHT = 0.17
local BOB_RATE = 8.5
local LEAN_MAX = math.rad(7)
local LEAN_EASE = 4

local PAUSE_MIN, PAUSE_MAX = 2.5, 7
local GLANCE_RANGE = 15

-- Talking. A villager stops dead while you are speaking to them, turns to
-- face you and stays put until you walk off, because carrying on down the
-- street mid sentence is the single thing that would most break the illusion.
--
-- There is no close event to listen for, so the hold is released by distance.
-- That also covers a player who just walks away without shutting the panel,
-- which is most of them.
local TALK_RANGE = 13
local TALK_CAP = 90            -- never freeze forever on a stuck conversation
local TALK_TURN_RATE = 5.5

-- The talking motion. They are one welded piece with no skeleton, so this is
-- whole body: a slow breath, a nod on a rhythm, and a sway between nods. On a
-- round animal that reads as talking, which is how Animal Crossing does it.
local BREATH_HEIGHT = 0.055
local BREATH_RATE = 2.1
local NOD_PITCH = math.rad(9)
local NOD_EVERY_MIN, NOD_EVERY_MAX = 1.1, 2.6
local NOD_TIME = 0.42
local SWAY_ROLL = math.rad(3.5)
local SWAY_RATE = 1.3

-- Where each one goes, as (x, z) on the street. The first entry is their post,
-- so every loop comes home. Routes overlap on purpose: two villagers passing
-- each other mid street is most of what makes a village look inhabited.
-- Routes run the length of the street rather than circling one stall.
--
-- They used to loop inside about thirty studs of their own pitch, which
-- meant you met the same villager in the same place every time and the
-- street past them was always empty. Each one now walks a long out and
-- back between the gateway end and the museum end, on its own side of the
-- road, so somebody is always somewhere along it. The four are offset from
-- each other so they do not travel as a pack.
--
-- Z stays inside the pavements: the south walk is -11 to -8, the north
-- side is +8 to +11, and the road between them is left clear.
local ROUTES = {
	Marigold = {
		{ -120, -9.5 }, { -60, -9.5 }, { 0, -9.5 }, { 60, -9.5 }, { 120, -9.5 },
		{ 60, -9.5 }, { 0, -9.5 }, { -60, -9.5 },
	},
	Thistle = {
		{ 120, -9.5 }, { 60, -9.5 }, { 0, -9.5 }, { -60, -9.5 }, { -120, -9.5 },
		{ -60, -9.5 }, { 0, -9.5 }, { 60, -9.5 },
	},
	Rowan = {
		{ -120, 9.5 }, { -60, 9.5 }, { 0, 9.5 }, { 60, 9.5 }, { 120, 9.5 },
		{ 60, 9.5 }, { 0, 9.5 }, { -60, 9.5 },
	},
	Clementine = {
		{ 120, 9.5 }, { 60, 9.5 }, { 0, 9.5 }, { -60, 9.5 }, { -120, 9.5 },
		{ -60, 9.5 }, { 0, 9.5 }, { 60, 9.5 },
	},
}

------------------------------------------------------------------------
-- The cart each one pushes
------------------------------------------------------------------------

-- A trader carrying a basket reads as somebody out for a walk. A trader
-- pushing a loaded handcart reads as a trader, so each one now has a cart of
-- their trade generated for them: bread, dyed cloth, honey, curiosities.
--
-- It goes in front of them on local +Z, which is the side the snout and eyes
-- are built on and so the way they face and travel, and it is welded to the
-- collider like the rest of the body. That means it rides the stride bob for
-- free, turns with them, and never needs a line in the walk loop.
local CARTS = {
	Marigold = "Cart_marigold_baker",
	Thistle = "Cart_thistle_dyer",
	Rowan = "Cart_rowan_beekeeper",
	Clementine = "Cart_clementine_collector",
}

local function giveCart(model, root, villagerId)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local name = CARTS[villagerId]
	local template = assets and name and assets:FindFirstChild(name)
	if not template then
		return false
	end

	local cart = template:Clone()
	cart.Name = "Cart"
	for _, d in ipairs(cart:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	cart.Parent = model

	-- Sized against the villager rather than a fixed number, since the four
	-- of them are built at different heights
	local bodyHeight = root.Size.Y / 1.8
	local extents = cart:GetExtentsSize()
	if extents.Y > 0 then
		cart:ScaleTo(cart:GetScale() * ((bodyHeight * 0.78) / extents.Y))
	end

	-- Stood on the ground, directly in front, clear of the body.
	--
	-- No turn. The carts are generated from the same family as the villagers
	-- and face their own +Z the way the bodies do, so leaving them alone puts
	-- the handle at the near end, in reach of whoever is pushing. A half turn
	-- was being applied here, which swung the handle out to the far end and
	-- made every trader look like they were following their cart around.
	local _, size = cart:GetBoundingBox()
	local groundY = root.Position.Y - root.Size.Y / 2
	local ahead = root.Size.Z / 2 + size.Z / 2 + 0.1
	cart:PivotTo(root.CFrame
		* CFrame.new(0, groundY - root.Position.Y + size.Y / 2, ahead))

	for _, d in ipairs(cart:GetDescendants()) do
		if d:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = d
			weld.Parent = d
		end
	end
	return true
end

------------------------------------------------------------------------
-- Rigging a built villager so it can move as one piece
------------------------------------------------------------------------

local function rigForWalking(model)
	local root = model:FindFirstChild("Collider")
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = d
			weld.Parent = root
			d.Anchored = false
		end
	end
	root.Anchored = true
	model.PrimaryPart = root
	return root
end

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

local walkers = {}

local function yawTo(from, to)
	return math.atan2(to.X - from.X, to.Z - from.Z)
end

local function shortestTurn(from, to)
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

local function nearestPlayerTo(position)
	local best, bestDist
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - position).Magnitude
			if d < GLANCE_RANGE and (not bestDist or d < bestDist) then
				best, bestDist = hrp.Position, d
			end
		end
	end
	return best
end

local function setup()
	local world = Workspace:WaitForChild("CatBloomWorld", 60)
	if not world then
		warn("[VillagerLife] No CatBloomWorld, nobody is walking")
		return
	end
	-- VillagerOrders destroys any existing Villagers folder and builds a fresh
	-- one, so waiting on the folder alone can hand back the copy that is about
	-- to be thrown away, or an empty one that has not been filled yet. Wait
	-- until a folder is there with everybody in it instead.
	local folder
	for _ = 1, 60 do
		local candidate = world:FindFirstChild(FOLDER_NAME)
		if candidate then
			local complete = true
			for id in pairs(ROUTES) do
				if not candidate:FindFirstChild(id) then
					complete = false
					break
				end
			end
			if complete then
				folder = candidate
				break
			end
		end
		task.wait(1)
	end
	if not folder then
		warn("[VillagerLife] The villagers never turned up, so nobody is walking")
		return
	end

	for id, route in pairs(ROUTES) do
		local model = folder:FindFirstChild(id)
		if not model then
			warn(("[VillagerLife] %s is not in the world, so they stay put"):format(id))
		else
			local root = rigForWalking(model)
			if not root then
				warn(("[VillagerLife] %s has no Collider to drive, so they stay put"):format(id))
			else
				-- After rigging, so the cart is welded to a root that is
				-- already the one thing being driven
				if not model:FindFirstChild("Cart") then
					local ok, err = pcall(giveCart, model, root, id)
					if not ok then
						warn(("[VillagerLife] %s has no cart: %s"):format(id, tostring(err)))
					end
				end
				local start = root.Position
				local walker
				-- Our own connection to the same prompt VillagerOrders uses.
				-- Listening here rather than editing that file keeps the order
				-- logic and the walking logic from knowing about each other.
				local head = model:FindFirstChild("Head")
				local prompt = head and head:FindFirstChildWhichIsA("ProximityPrompt")
				if prompt then
					prompt.Triggered:Connect(function(who)
						if walker then
							walker.talkingTo = who
							walker.talkSince = os.clock()
							walker.nextNod = 0
						end
					end)
				end
				walker = {
					id = id,
					root = root,
					route = route,
					-- Height is held from where they were built. The street is
					-- flat the whole way, so there is nothing to climb.
					baseY = start.Y,
					index = 1,
					yaw = select(2, root.CFrame:ToOrientation()),
					lean = 0,
					phase = math.random() * math.pi * 2,
					waiting = math.random() * PAUSE_MAX,
					talkingTo = nil,
					talkSince = 0,
					nextNod = 0,
					nod = 0,
					breath = math.random() * math.pi * 2,
				}
				table.insert(walkers, walker)
			end
		end
	end
	print(("[VillagerLife] Ready, %d walking"):format(#walkers))
end

------------------------------------------------------------------------
-- The walk
------------------------------------------------------------------------

local function step(w, dt)
	local pos = w.root.Position
	local flat = Vector3.new(pos.X, 0, pos.Z)
	local target = w.route[w.index]
	local goal = Vector3.new(target[1], 0, target[2])
	local toGoal = goal - flat
	local distance = toGoal.Magnitude

	local moving = false

	-- Talking beats everything else. Held by distance rather than by a close
	-- event, so a player who wanders off mid sentence releases them too.
	if w.talkingTo then
		local char = w.talkingTo.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local stillHere = hrp and (hrp.Position - pos).Magnitude <= TALK_RANGE
		if not stillHere or os.clock() - w.talkSince > TALK_CAP then
			w.talkingTo = nil
			-- A beat before setting off again, so they do not turn on their
			-- heel the instant you step back
			w.waiting = math.max(w.waiting, 1.2)
		else
			local want = yawTo(flat, Vector3.new(hrp.Position.X, 0, hrp.Position.Z))
			w.yaw += shortestTurn(w.yaw, want) * math.min(dt * TALK_TURN_RATE, 1)

			-- Breath, and a nod every second or two with a sway in between
			w.breath += dt * BREATH_RATE
			w.nextNod -= dt
			if w.nextNod <= 0 then
				w.nextNod = NOD_EVERY_MIN + math.random() * (NOD_EVERY_MAX - NOD_EVERY_MIN)
				w.nod = NOD_TIME
			end
			local pitch = 0
			if w.nod > 0 then
				w.nod -= dt
				-- One smooth dip and back up, not a sawtooth
				pitch = math.sin((1 - w.nod / NOD_TIME) * math.pi) * NOD_PITCH
			end
			local sway = math.sin(w.breath * SWAY_RATE) * SWAY_ROLL
			w.lean += (sway - w.lean) * math.min(dt * LEAN_EASE, 1)
			local lift = math.sin(w.breath) * BREATH_HEIGHT
			w.bob = (w.bob or 0) + (lift - (w.bob or 0)) * math.min(dt * 8, 1)

			w.root.CFrame = CFrame.new(flat.X, w.baseY + w.bob, flat.Z)
				* CFrame.Angles(0, w.yaw, 0)
				* CFrame.Angles(pitch, 0, w.lean)
			return
		end
	end

	if w.waiting > 0 then
		w.waiting -= dt
		-- Standing still, so look at whoever walked up
		local look = nearestPlayerTo(pos)
		if look then
			local want = yawTo(flat, Vector3.new(look.X, 0, look.Z))
			w.yaw += shortestTurn(w.yaw, want) * math.min(dt * 2.2, 1)
		end
	elseif distance <= ARRIVE_WITHIN then
		-- Arrived. Rest, then on to the next stop.
		w.index = w.index % #w.route + 1
		w.waiting = PAUSE_MIN + math.random() * (PAUSE_MAX - PAUSE_MIN)
	else
		moving = true
		local want = yawTo(flat, goal)
		local turn = shortestTurn(w.yaw, want)
		local applied = math.clamp(turn, -TURN_RATE * dt, TURN_RATE * dt)
		w.yaw += applied
		-- Lean into the corner, the way anything with weight does
		local wantLean = math.clamp(applied / math.max(dt, 1e-3) / TURN_RATE, -1, 1) * LEAN_MAX
		w.lean += (wantLean - w.lean) * math.min(dt * LEAN_EASE, 1)

		local heading = Vector3.new(math.sin(w.yaw), 0, math.cos(w.yaw))
		flat += heading * math.min(WALK_SPEED * dt, distance)
	end

	if not moving then
		w.lean += (0 - w.lean) * math.min(dt * LEAN_EASE, 1)
	end

	-- Two steps a stride while walking. Stopped, it eases back to standing
	-- rather than snapping flat, so a villager settles instead of dropping.
	local bob = 0
	if moving then
		w.phase += dt * BOB_RATE
		bob = math.abs(math.sin(w.phase)) * BOB_HEIGHT
	end
	w.bob = (w.bob or 0) + (bob - (w.bob or 0)) * math.min(dt * 12, 1)

	w.root.CFrame = CFrame.new(flat.X, w.baseY + w.bob, flat.Z)
		* CFrame.Angles(0, w.yaw, 0)
		* CFrame.Angles(0, 0, w.lean)
end

setup()

if #walkers > 0 then
	RunService.Heartbeat:Connect(function(dt)
		-- A long frame must not teleport anyone across the street
		dt = math.min(dt, 0.1)
		for _, w in ipairs(walkers) do
			if w.root.Parent then
				step(w, dt)
			end
		end
	end)
end
