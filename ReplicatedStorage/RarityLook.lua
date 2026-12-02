-- RarityLook.lua (ReplicatedStorage)
-- One place that says what a tier looks like.
--
-- Until now rarity was a colour and almost nothing else. A grown flower got a
-- slightly brighter PointLight (GLOW_RARITIES in GardenRenderer) and that was
-- the whole treatment, so a Legendary read as "a yellow one" rather than as
-- something rarer than everything around it. RarityConfig has carried
-- `particleColor` and `glowEnabled` fields since launch that nothing ever read.
--
-- This gives each tier a look that escalates, and gives flowers, cats,
-- butterflies and gold trophies the same vocabulary so they read as one game.
--
-- The cozy rule holds: nothing here is loud. Common and Uncommon get nothing at
-- all, because a garden of ordinary flowers should look like a garden and not a
-- fireworks display. The signals are a soft light, slow motes, a ring on the
-- ground and a gentle bob, added one at a time as the tier climbs.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RarityLook = {}

-- What each tier gets. Anything left out is simply not applied.
--   light    PointLight brightness and range
--   motes    a few slow drifting specks
--   ring     a soft disc of light on the ground under it
--   bob      how far it rises and falls, in studs
--   sheen    Reflectance on the piece itself
RarityLook.Tiers = {
	Common = {},
	Uncommon = {},
	Rare = {
		light = { brightness = 0.6, range = 7 },
		sheen = 0.05,
	},
	Epic = {
		light = { brightness = 1, range = 9 },
		motes = { rate = 1.2, size = 0.14, speed = 0.5 },
		sheen = 0.12,
	},
	Legendary = {
		light = { brightness = 1.6, range = 12 },
		motes = { rate = 2.5, size = 0.18, speed = 0.6 },
		ring = { diameter = 3.4, transparency = 0.72 },
		bob = 0.12,
		sheen = 0.2,
	},
	Mythic = {
		light = { brightness = 2.2, range = 15 },
		motes = { rate = 4, size = 0.22, speed = 0.7 },
		ring = { diameter = 4.2, transparency = 0.62 },
		bob = 0.18,
		sheen = 0.3,
	},
}

-- The tiers that get a treatment at all, for anything that wants to ask
RarityLook.Marked = { Rare = true, Epic = true, Legendary = true, Mythic = true }

local FOLDER = "RarityLook"

local function look(rarity)
	return RarityLook.Tiers[rarity or "Common"] or RarityLook.Tiers.Common
end

-- Everything this module adds goes in one folder so it can be taken away again
local function holderFor(model)
	local existing = model:FindFirstChild(FOLDER)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = model
	return folder
end

------------------------------------------------------------------------
-- The pieces
------------------------------------------------------------------------

local function addLight(holder, anchor, spec, color)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = spec.brightness
	light.Range = spec.range
	light.Shadows = false
	light.Parent = anchor
	return light
end

local function addMotes(holder, anchor, spec, color)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Motes"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Size = NumberSequence.new(spec.size)
	emitter.Rate = spec.rate
	emitter.Lifetime = NumberRange.new(2.2, 3.4)
	emitter.Speed = NumberRange.new(spec.speed * 0.5, spec.speed)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, 0.4, 0)
	emitter.LightEmission = 0.6
	emitter.LightInfluence = 0
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-20, 20)
	emitter.Parent = anchor
	return emitter
end

-- A soft disc of light on the ground, which is the cheapest thing that reads as
-- "this one is special" from across a room
local function addRing(holder, anchor, spec, color, footY)
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Size = Vector3.new(spec.diameter, 0.05, spec.diameter)
	ring.CFrame = CFrame.new(anchor.Position.X, footY + 0.03, anchor.Position.Z)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Transparency = 1
	ring.Parent = holder

	local decal = Instance.new("Decal")
	decal.Name = "Glow"
	decal.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = color
	decal.Transparency = spec.transparency
	decal.Parent = ring
	return ring
end

------------------------------------------------------------------------
-- Applying it
------------------------------------------------------------------------

-- Dresses a model for its rarity. `anchor` is the part the light and motes hang
-- off, usually the bloom or the body. `footY` is where the ground is, for the
-- ring; pass nil to skip the ring even on a tier that would have one.
--
-- Returns the folder it made, or nil when the tier gets no treatment at all.
function RarityLook.Apply(model, rarity, anchor, color, footY)
	local spec = look(rarity)
	if not next(spec) then
		return nil
	end
	anchor = anchor or (model:IsA("Model") and model.PrimaryPart) or model:FindFirstChildWhichIsA("BasePart")
	if not anchor then
		return nil
	end
	color = color or Color3.new(1, 1, 1)

	local holder = holderFor(model)
	if spec.light then
		addLight(holder, anchor, spec.light, color)
	end
	if spec.motes then
		addMotes(holder, anchor, spec.motes, color)
	end
	if spec.ring and footY then
		addRing(holder, anchor, spec.ring, color, footY)
	end
	if spec.sheen then
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") and part.Transparency < 1 and part.Parent ~= holder then
				part.Reflectance = math.max(part.Reflectance, spec.sheen)
			end
		end
	end
	return holder
end

-- The gentle rise and fall. Separate from Apply because it needs something that
-- can actually be moved, and a lot of callers have theirs welded down.
--
-- Returns a function that stops it.
function RarityLook.Bob(model, rarity, pivotPart)
	local spec = look(rarity)
	if not spec.bob or not pivotPart then
		return function() end
	end
	local base = pivotPart.CFrame
	local phase = math.random() * math.pi * 2
	local connection = RunService.Heartbeat:Connect(function()
		if not pivotPart.Parent then
			return
		end
		local t = os.clock() + phase
		pivotPart.CFrame = base * CFrame.new(0, math.sin(t * 1.1) * spec.bob, 0)
	end)
	return function()
		if connection then
			connection:Disconnect()
		end
		if pivotPart.Parent then
			pivotPart.CFrame = base
		end
	end
end

-- Takes the treatment back off, for a model that is being reused
function RarityLook.Clear(model)
	local folder = model:FindFirstChild(FOLDER)
	if folder then
		folder:Destroy()
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Reflectance = 0
		end
		if part:IsA("ParticleEmitter") and part.Name == "Motes" then
			part:Destroy()
		end
		if part:IsA("PointLight") then
			part:Destroy()
		end
	end
end

return RarityLook
