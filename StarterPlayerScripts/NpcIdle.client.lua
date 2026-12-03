-- NpcIdle.client.lua (StarterPlayerScripts)
--
-- The Curator is the first face anybody meets and he stood perfectly still,
-- which made him read as furniture rather than a character. This gives him a
-- blink, a slow look around, a gentle bob and the occasional wing shrug.
--
-- It runs on each player's own device rather than on the server. The owls are
-- scenery, nobody needs to agree on exactly where a feather is this frame, and
-- moving thirty anchored parts on the server would replicate every one of them
-- to every player for no reason at all.
--
-- Nothing here is cached against the world. Every frame is worked out from the
-- Body part's current position, so if a server script picks the owl up and puts
-- him somewhere else, the animation simply follows him.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local OWL_NAMES = { Curator = true, CuratorAtDesk = true, CuratorAtMuseum = true }

-- Parts that turn with the head. Everything else is body and stays put.
local HEAD_PARTS = {
	Head = true, EyeWhite = true, Iris = true, Pupil = true, Shine = true,
	FaceDisc = true, GlassesRim = true, GlassesArm = true, GlassesBridge = true,
	Beak = true, Tuft = true,
}
-- What a blink hides. The white stays: behind it is the gold face disc, and
-- hiding the white just swaps a white eye for a gold one rather than closing
-- anything. Taking the iris away and laying a dark line across the white is
-- what reads as a shut eye.
local BLINK_HIDES = { Iris = true, Pupil = true, Shine = true }

local YAW_DEGREES = 20
local YAW_PERIOD = 9
local PITCH_DEGREES = 5
local PITCH_PERIOD = 13
local BOB_STUDS = 0.07
local BOB_PERIOD = 4
local SHRUG_DEGREES = 12
local SHRUG_TIME = 0.4
local BLINK_TIME = 0.12

local owls = {}

------------------------------------------------------------------------
-- Setting one up
------------------------------------------------------------------------

local function build(model)
	local body = model:FindFirstChild("Body")
	local head = model:FindFirstChild("Head")
	if not (body and head) then return nil end

	local owl = {
		model = model,
		body = body,
		head = head,
		-- Head rest pose, in the body's own frame
		headBase = body.CFrame:ToObjectSpace(head.CFrame),
		headParts = {},   -- part -> offset from the head
		wings = {},       -- { part, shoulder CFrame in body space, offset from shoulder }
		eyes = {},     -- hidden while blinking
		whites = {},   -- stay put, the lid is drawn across them
		lids = {},
		-- Everyone blinks and shrugs on their own clock, so three owls in one
		-- room do not do it in unison
		phase = math.random() * 10,
		nextBlink = math.random() * 4,
		nextShrug = 4 + math.random() * 8,
		blinkUntil = -1,
		shrugUntil = -1,
	}

	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			if HEAD_PARTS[part.Name] then
				owl.headParts[part] = head.CFrame:ToObjectSpace(part.CFrame)
				if BLINK_HIDES[part.Name] then
					-- Remember what it looked like open. Some of these are
					-- already part transparent, so a blink cannot just put
					-- them back to zero afterwards.
					table.insert(owl.eyes, { part = part, open = part.Transparency })
				elseif part.Name == "EyeWhite" then
					table.insert(owl.whites, part)
				end
			elseif part.Name == "Wing" then
				local inBody = body.CFrame:ToObjectSpace(part.CFrame)
				-- The shoulder is the top inner corner of the wing, so a shrug
				-- swings the tip rather than sliding the whole wing sideways
				local side = inBody.X >= 0 and 1 or -1
				local shoulder = CFrame.new(
					inBody.X - side * (part.Size.X * 0.5),
					inBody.Y + part.Size.Y * 0.46,
					inBody.Z)
				table.insert(owl.wings, {
					part = part,
					side = side,
					shoulder = shoulder,
					fromShoulder = shoulder:Inverse() * inBody,
				})
			end
		end
	end

	-- A closed eye is a short dark bar where the eye was. Hiding the eye and
	-- showing this reads as a blink and costs two parts.
	for _, white in ipairs(owl.whites) do
		local lid = Instance.new("Part")
		lid.Name = "Lid_Local"
		lid.Size = Vector3.new(1.12, 0.13, 0.08)
		lid.Color = Color3.fromRGB(78, 62, 54)
		lid.Material = Enum.Material.SmoothPlastic
		lid.Anchored = true
		lid.CanCollide = false
		lid.CanQuery = false
		lid.CastShadow = false
		lid.Transparency = 1
		lid.Parent = model
		-- Sits just in front of the eye, in head space
		local eyeInHead = head.CFrame:ToObjectSpace(white.CFrame)
		owl.lids[lid] = CFrame.new(eyeInHead.X, eyeInHead.Y, -1.62)
	end

	return owl
end

local function collect()
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local npcs = world and world:FindFirstChild("NPCs")
	if not npcs then return end
	for _, model in ipairs(npcs:GetChildren()) do
		if model:IsA("Model") and OWL_NAMES[model.Name] and not owls[model] then
			local owl = build(model)
			if owl then owls[model] = owl end
		end
	end
end

------------------------------------------------------------------------
-- Running them
------------------------------------------------------------------------

-- Transparency rather than LocalTransparencyModifier, which the engine keeps
-- resetting. Setting it on the client is a local change the server never
-- argues with, since nothing on the server touches these parts.
local function setEyesClosed(owl, closed)
	for _, eye in ipairs(owl.eyes) do
		eye.part.Transparency = closed and 1 or eye.open
	end
	for lid in pairs(owl.lids) do
		lid.Transparency = closed and 0 or 1
	end
end

-- 0 at the ends of the shrug, 1 in the middle, so it goes out and comes back
local function shrugAmount(now, until_)
	if now > until_ then return 0 end
	local left = (until_ - now) / SHRUG_TIME
	return math.sin(math.clamp(left, 0, 1) * math.pi)
end

local function step(owl, now)
	local bodyCF = owl.body.CFrame
	local t = now + owl.phase

	local yaw = math.rad(YAW_DEGREES) * math.sin(t * math.pi * 2 / YAW_PERIOD)
	local pitch = math.rad(PITCH_DEGREES) * math.sin(t * math.pi * 2 / PITCH_PERIOD)
	local bob = BOB_STUDS * math.sin(t * math.pi * 2 / BOB_PERIOD)

	local headCF = bodyCF * owl.headBase * CFrame.new(0, bob, 0) * CFrame.Angles(pitch, yaw, 0)
	for part, offset in pairs(owl.headParts) do
		part.CFrame = headCF * offset
	end
	for lid, offset in pairs(owl.lids) do
		lid.CFrame = headCF * offset
	end

	-- Blink
	if now >= owl.nextBlink and owl.blinkUntil < 0 then
		owl.blinkUntil = now + BLINK_TIME
		setEyesClosed(owl, true)
	elseif owl.blinkUntil >= 0 and now >= owl.blinkUntil then
		owl.blinkUntil = -1
		setEyesClosed(owl, false)
		-- Now and then a second one straight after, which is what real
		-- blinking looks like
		owl.nextBlink = now + (math.random() < 0.25 and 0.18 or (2.5 + math.random() * 4))
	end

	-- Wing shrug
	if now >= owl.nextShrug and owl.shrugUntil < 0 then
		owl.shrugUntil = now + SHRUG_TIME
	elseif owl.shrugUntil >= 0 and now >= owl.shrugUntil then
		owl.shrugUntil = -1
		owl.nextShrug = now + 6 + math.random() * 7
	end
	local lift = shrugAmount(now, owl.shrugUntil) * math.rad(SHRUG_DEGREES)
	for _, wing in ipairs(owl.wings) do
		wing.part.CFrame = bodyCF * wing.shoulder
			* CFrame.Angles(0, 0, lift * wing.side)
			* wing.fromShoulder
	end
end

collect()

local sinceScan = 0
RunService.Heartbeat:Connect(function(delta)
	local now = os.clock()
	sinceScan = sinceScan + delta
	if sinceScan > 5 then
		sinceScan = 0
		collect()
	end
	for model, owl in pairs(owls) do
		if model.Parent and owl.body.Parent then
			step(owl, now)
		else
			owls[model] = nil
		end
	end
end)
