-- ActionAnimations.server.lua (ServerScriptService)
--
-- Watering and planting make a sound and throw a puff already, and the player
-- still stands bolt upright with empty hands while it happens. This is the
-- missing half: a watering can that appears in your hand and tips over the
-- plot, and a seed packet you shake out and press in.
--
-- Why this runs on the server rather than in GardenJuice with the rest of the
-- juice: a prop built on one player's device is seen by that player alone.
-- Someone visiting your garden should see you watering, not see you standing
-- still while water appears out of nothing. So the prop is welded in the world
-- here and everybody in the server sees the same thing.
--
-- What it does NOT do is touch the character's own joints. That was tried and
-- it cannot be done this way: Motor6D.C0 is read only on a joint the engine
-- owns, so a tween on the waist to lean the player over the plot threw on one
-- rig and silently did nothing on another. Measured over six seconds of a real
-- plant, the waist never moved by a single degree.
--
-- Bending the character for real means an Animation asset played through the
-- Humanoid's Animator, which is a bigger job than this and is worth doing
-- properly rather than faking. The prop carries the action on its own: a can
-- that rolls forward over its spout and pours reads as watering with the
-- player standing still, the same way a mug reads as drinking.
--
--   _G.PlayActionAnimation(player, "water", position)
--   _G.PlayActionAnimation(player, "plant", position)
--
-- Both are fire and forget, both return immediately, and neither can hold up
-- the action that called it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = ReplicatedStorage:WaitForChild("Assets", 20)

------------------------------------------------------------------------
-- What each action looks like
------------------------------------------------------------------------

local ACTIONS = {
	water = {
		prop = "Tool_watering_can",
		-- How big the prop is, measured across its longest side. A can is
		-- about the size of a forearm; the generated mesh comes in at whatever
		-- size it likes, so everything is scaled to this.
		scale = 1.3,
		-- Where the prop sits in the hand before anything moves. These are
		-- small on purpose: the hand is the grip, so anything more than about
		-- half a stud away stops reading as held and starts reading as
		-- floating alongside the player. The first pass had it 1.5 studs out
		-- and a screenshot showed it hanging by the shoulder.
		hold = CFrame.new(0.05, -0.4, -0.15) * CFrame.Angles(math.rad(-20), 0, 0),
		-- Where it ends up at the top of the motion. A can pours by rolling
		-- forward over its spout, so this is mostly a pitch.
		reach = CFrame.new(0.1, -0.3, -0.5) * CFrame.Angles(math.rad(-78), 0, math.rad(-12)),
		hold_time = 1.1,
		rise = 0.45,
		fall = 0.4,
		-- A thin stream out of the spout while it is tipped
		stream = {
			color = Color3.fromRGB(168, 214, 240),
			size = { 0.28, 0.08 },
			rate = 60,
			speed = { 7, 10 },
			spread = 7,
			lifetime = { 0.35, 0.5 },
		},
		fallbackColor = Color3.fromRGB(176, 214, 180),
		fallbackSize = Vector3.new(0.9, 0.8, 1.3),
	},
	plant = {
		prop = "Tool_seed_packet",
		-- A packet fits in a palm, so it is half the can
		scale = 0.65,
		hold = CFrame.new(0.05, -0.35, -0.15) * CFrame.Angles(math.rad(-30), 0, 0),
		-- Planting is a dip and a press rather than a lift, so the prop goes
		-- down rather than out
		reach = CFrame.new(0.08, -0.7, -0.35) * CFrame.Angles(math.rad(-62), 0, math.rad(8)),
		hold_time = 0.85,
		rise = 0.35,
		fall = 0.3,
		stream = {
			color = Color3.fromRGB(190, 168, 120),
			size = { 0.16, 0.04 },
			rate = 26,
			speed = { 3, 5 },
			spread = 22,
			lifetime = { 0.3, 0.5 },
		},
		fallbackColor = Color3.fromRGB(240, 228, 198),
		fallbackSize = Vector3.new(0.55, 0.7, 0.12),
	},
}

-- One action per player at a time. A second tap while the first is running is
-- ignored rather than queued, because two cans in one hand is worse than none.
local busy = {}

------------------------------------------------------------------------
-- Finding the hand, whatever rig the player is on
------------------------------------------------------------------------

local function rightHand(character)
	return character:FindFirstChild("RightHand")      -- R15
		or character:FindFirstChild("Right Arm")        -- R6
		or character:FindFirstChild("RightLowerArm")
end

------------------------------------------------------------------------
-- The prop
------------------------------------------------------------------------

-- Builds the thing that goes in the hand. Uses the real mesh when it has been
-- filed, and a plain shape in its colours when it has not, so a missing mesh
-- costs the look and not the feature.
local function buildProp(action)
	local template = Assets and Assets:FindFirstChild(action.prop)
	if template then
		local model = template:Clone()
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.Massless = true
				d.CastShadow = false
			elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ProximityPrompt") then
				d:Destroy()
			end
		end
		-- Scale it to something a hand can hold, whatever it was generated at
		local extents = model:GetExtentsSize()
		local biggest = math.max(extents.X, extents.Y, extents.Z)
		if biggest > 0 then
			model:ScaleTo(model:GetScale() * ((action.scale or 1.3) / biggest))
		end
		return model
	end

	local model = Instance.new("Model")
	local block = Instance.new("Part")
	block.Size = action.fallbackSize
	block.Color = action.fallbackColor
	block.Material = Enum.Material.SmoothPlastic
	block.CanCollide = false
	block.CanQuery = false
	block.CanTouch = false
	block.Massless = true
	block.CastShadow = false
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block.Parent = model
	model.PrimaryPart = block
	return model
end

-- Where the stream comes out: the lowest, furthest forward point of the prop,
-- which on a watering can is the spout and on a packet is the open top.
local function spoutOf(model)
	local best, bestScore
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local score = d.Position.Y
			if bestScore == nil or score < bestScore then
				best, bestScore = d, score
			end
		end
	end
	return best or model.PrimaryPart
end

local function makeStream(parent, stream)
	local attachment = Instance.new("Attachment")
	attachment.Name = "Pour"
	attachment.Position = Vector3.new(0, -0.15, -0.2)
	attachment.Parent = parent

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(stream.color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, stream.size[1]),
		NumberSequenceKeypoint.new(1, stream.size[2]),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(stream.lifetime[1], stream.lifetime[2])
	emitter.Speed = NumberRange.new(stream.speed[1], stream.speed[2])
	emitter.SpreadAngle = Vector2.new(stream.spread, stream.spread)
	emitter.Rate = 0
	emitter.Acceleration = Vector3.new(0, -26, 0)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.LightEmission = 0.3
	emitter.Enabled = false
	emitter.Parent = attachment
	return emitter
end

------------------------------------------------------------------------
-- The motion
------------------------------------------------------------------------

local function run(player, kind)
	local action = ACTIONS[kind]
	local character = player.Character
	if not (action and character) then
		return
	end
	local hand = rightHand(character)
	if not hand then
		return
	end

	local prop = buildProp(action)
	prop.Name = "ActionProp"
	-- A generated mesh comes in as Model > body > parts, so this has to be
	-- recursive. Looking only at direct children found nothing, the prop was
	-- thrown away, and the whole thing failed silently.
	--
	-- The biggest part is the one to hold it by, not the first one found: the
	-- first is whatever order the generator happened to write, which on a
	-- watering can was the handle.
	local primary, biggest = nil, -1
	local pieces = {}
	for _, d in ipairs(prop:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(pieces, d)
			local volume = d.Size.X * d.Size.Y * d.Size.Z
			if volume > biggest then
				primary, biggest = d, volume
			end
		end
	end
	if not primary then
		warn("[ActionAnimations] " .. action.prop .. " has no part to weld to")
		prop:Destroy()
		return
	end
	prop.PrimaryPart = primary

	-- Hold the prop together. Only the primary gets joined to the hand, so
	-- without this the rest of the can stays where it was built and the player
	-- walks off carrying one piece of it. That is exactly what happened: the
	-- can hung in the air across the garden while the hand moved.
	for _, piece in ipairs(pieces) do
		if piece ~= primary then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = piece
			weld.Parent = primary
		end
		piece.Anchored = false
	end

	-- A Motor6D rather than a weld, so the prop can be animated against the
	-- hand instead of being stuck to it
	prop.Parent = character
	prop:PivotTo(hand.CFrame * action.hold)
	local joint = Instance.new("Motor6D")
	joint.Name = "ActionPropJoint"
	joint.Part0 = hand
	joint.Part1 = primary
	joint.C0 = action.hold
	joint.Parent = hand

	local emitter = makeStream(spoutOf(prop), action.stream)

	local function restore()
		task.delay(action.fall + 0.05, function()
			if prop and prop.Parent then
				prop:Destroy()
			end
			if joint and joint.Parent then
				joint:Destroy()
			end
		end)
	end

	-- The prop's own joint is one this script made, so its C0 can be tweened.
	-- A character's cannot, which is the whole reason the lean is gone.
	local up = TweenInfo.new(action.rise, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(joint, up, { C0 = action.reach }):Play()

	task.delay(action.rise, function()
		if emitter and emitter.Parent then
			emitter.Rate = action.stream.rate
			emitter.Enabled = true
		end
	end)

	task.delay(action.rise + action.hold_time, function()
		if emitter and emitter.Parent then
			emitter.Enabled = false
			emitter.Rate = 0
		end
		if joint and joint.Parent then
			TweenService:Create(joint, TweenInfo.new(action.fall, Enum.EasingStyle.Quad,
				Enum.EasingDirection.In), { C0 = action.hold }):Play()
		end
		restore()
	end)

	-- Whatever happens the prop goes. A player who resets or leaves mid pour
	-- must not be left holding a can for the rest of the round.
	task.delay(action.rise + action.hold_time + action.fall + 1, function()
		if prop and prop.Parent then
			prop:Destroy()
		end
	end)
end

------------------------------------------------------------------------
-- The way in
------------------------------------------------------------------------

function _G.PlayActionAnimation(player, kind, _position)
	if not (player and ACTIONS[kind]) then
		return
	end
	if busy[player] then
		return
	end

	-- Reduced Motion turns this off, the same as the ambient petals and
	-- fireflies. The sound and the puff still happen, so the action still
	-- lands; what goes is the movement.
	if _G.GetAccessibility then
		local ok, settings = pcall(_G.GetAccessibility, player)
		if ok and type(settings) == "table" and settings.reducedMotion then
			return
		end
	end

	local action = ACTIONS[kind]
	busy[player] = true
	task.delay(action.rise + action.hold_time + action.fall, function()
		busy[player] = nil
	end)

	task.spawn(function()
		local ok, err = pcall(run, player, kind)
		if not ok then
			warn("[ActionAnimations] " .. kind .. " failed: " .. tostring(err))
		end
	end)
end

-- A character that goes away mid action takes its prop with it, but the busy
-- flag has to be cleared by hand or that player never animates again
Players.PlayerRemoving:Connect(function(player)
	busy[player] = nil
end)
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		busy[player] = nil
	end)
end)

print("[ActionAnimations] Ready")
