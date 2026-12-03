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
-- What it does NOT do is touch the character's animator or its arm joints. A
-- rig can be R6 or R15, a player can be wearing a package that moves the
-- joints around, and an animation track fighting the default idle looks worse
-- than no animation at all. The one joint it does move is RootJoint, which
-- exists on every rig and leans the whole upper body, and it is put back
-- afterwards even if the action is interrupted.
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
		-- Where the prop sits in the hand before anything moves
		hold = CFrame.new(0.1, -0.9, -0.5) * CFrame.Angles(math.rad(-20), 0, 0),
		-- Where it ends up at the top of the motion. A can pours by rolling
		-- forward over its spout, so this is mostly a pitch.
		reach = CFrame.new(0.3, -0.5, -1.4) * CFrame.Angles(math.rad(-78), 0, math.rad(-12)),
		lean = math.rad(9),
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
		hold = CFrame.new(0.1, -0.8, -0.5) * CFrame.Angles(math.rad(-30), 0, 0),
		-- Planting is a dip and a press rather than a lift, so the prop goes
		-- down and the lean is deeper
		reach = CFrame.new(0.15, -1.5, -1.1) * CFrame.Angles(math.rad(-62), 0, math.rad(8)),
		lean = math.rad(17),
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

-- The joint to bend so the character leans over the plot.
--
-- R6 has RootJoint in the HumanoidRootPart and bending it tips the whole upper
-- body, which is what you want. R15 has no RootJoint at all: its equivalent is
-- Root in the LowerTorso, but bending that tips the legs too and the character
-- falls over rather than leaning. Waist is the one that bends at the middle.
local function leanJoint(character)
	local upperTorso = character:FindFirstChild("UpperTorso")
	local waist = upperTorso and upperTorso:FindFirstChild("Waist")
	if waist and waist:IsA("Motor6D") then
		return waist
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local rootJoint = root and root:FindFirstChild("RootJoint")
	if rootJoint and rootJoint:IsA("Motor6D") then
		return rootJoint
	end
	return nil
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
			model:ScaleTo(model:GetScale() * (1.5 / biggest))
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
	attachment.Position = Vector3.new(0, -0.3, -0.3)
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
	local primary = prop.PrimaryPart or prop:FindFirstChildWhichIsA("BasePart", true)
	if not primary then
		warn("[ActionAnimations] " .. action.prop .. " has no part to weld to")
		prop:Destroy()
		return
	end
	prop.PrimaryPart = primary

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

	-- Bend at the waist so the character leans over the plot
	local rootJoint = leanJoint(character)
	local restingC0 = rootJoint and rootJoint.C0

	local function restore()
		if rootJoint and restingC0 and rootJoint.Parent then
			TweenService:Create(rootJoint, TweenInfo.new(action.fall, Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out), { C0 = restingC0 }):Play()
		end
		task.delay(action.fall + 0.05, function()
			if prop and prop.Parent then
				prop:Destroy()
			end
			if joint and joint.Parent then
				joint:Destroy()
			end
		end)
	end

	local up = TweenInfo.new(action.rise, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(joint, up, { C0 = action.reach }):Play()
	if rootJoint and restingC0 then
		TweenService:Create(rootJoint, up, { C0 = restingC0 * CFrame.Angles(action.lean, 0, 0) }):Play()
	end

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

	-- Whatever happens, the lean comes back and the prop goes. A player who
	-- resets or leaves mid pour must not be left bent over holding a can.
	task.delay(action.rise + action.hold_time + action.fall + 1, function()
		if prop and prop.Parent then
			prop:Destroy()
		end
		if rootJoint and restingC0 and rootJoint.Parent then
			rootJoint.C0 = restingC0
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
