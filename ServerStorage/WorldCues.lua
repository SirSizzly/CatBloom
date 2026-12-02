-- WorldCues.lua (ServerStorage)
-- The small sound and the small puff that mark a change in the world.
--
-- Three things change overnight now: a patch of wildflowers comes up by the
-- gate, the cat passing through walks into the garden, and Juniper pulls his
-- cart onto the street. All three arrived in total silence, which is the
-- difference between noticing a morning and not noticing one.
--
-- A cue has two halves and they have to live in different places.
--
-- The particle is made here, on the server, in the world. That way everybody
-- standing there sees the same puff, it needs no client script of its own,
-- and it follows the watering well's splash, which is the pattern in this
-- game for a thing that happens at a spot.
--
-- The sound has to be played on the client, because that is where the
-- player's SFX volume lives. So the server sends the name of a slot in
-- SoundController's own SOUNDS table and the client plays that slot. The
-- client warns on an unknown slot rather than going quiet, because a cue that
-- fails silently is a cue nobody ever notices is missing.
--
-- Nothing here is player specific except who is told about the sound. A cue on
-- a body the whole server shares, which means the cart, goes to everybody. A
-- cue inside one player's garden goes to that player.
--
--   WorldCues.Play("merchantArrives", { parent = pitch, at = position })
--   WorldCues.Play("dailyCatArrives", { to = player, parent = model, at = p })
--
-- Options:
--   to       a Player, or nil for everybody in the server
--   at       where the puff goes. Without it there is no puff, only the sound.
--   parent   what the emitter hangs off while it burns. Workspace by default.
--   color    the colour for any layer marked `tint`, so a cue can take the
--            colour of the thing it happened to
--
-- The recipes are plain data, so a run can require this module with no server
-- running and read every one of them. WorldCues.Check does that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldCues = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

------------------------------------------------------------------------
-- The recipes
--
-- `sound` names a slot in SoundController's SOUNDS table. `positional` plays
-- it from the spot rather than flat in the player's ears, which is right when
-- the player is standing on the thing and wrong when the cue is telling them
-- about something on the other side of the village.
------------------------------------------------------------------------

WorldCues.Cues = {
	-- Juniper pulling up. The bell is flat and goes to the whole server,
	-- because the whole point of it is to be heard from inside a garden, which
	-- is where most players are when he arrives. Twice a day, three seconds,
	-- quiet. The shimmer over the cart is for whoever is on the street.
	merchantArrives = {
		sound = "bell",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(252, 226, 150),
				size = { 0.5, 0 }, lifetime = { 0.9, 1.7 }, speed = { 2, 5 },
				spread = 180, acceleration = Vector3.new(0, -1.5, 0), count = 26,
				lightEmission = 0.5,
			},
			{
				texture = SMOKE, color = Color3.fromRGB(216, 202, 178),
				size = { 1.1, 2.6 }, lifetime = { 0.7, 1.2 }, speed = { 1, 3 },
				spread = 180, acceleration = Vector3.new(0, 1.2, 0), count = 9,
				transparency = { 0.65, 1 },
			},
		},
	},

	-- The cat passing through, walking in. Flat as well, and only to its own
	-- player, because it arrives when they join and they may be anywhere in
	-- the village at the time. The puff is at its paws for whoever is home.
	dailyCatArrives = {
		sound = "cat",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 232, 240),
				size = { 0.45, 0 }, lifetime = { 0.8, 1.4 }, speed = { 1.5, 4 },
				spread = 150, acceleration = Vector3.new(0, -2.5, 0), count = 20,
				lightEmission = 0.4,
			},
		},
	},

	-- The patch being gathered. Positional, because the player is standing on
	-- it and so is anybody visiting. The petals take the species' own colour,
	-- so a Mossbell morning scatters green and a Blushpetal one scatters pink.
	wildflowersGathered = {
		sound = "rustle",
		positional = true,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 214, 230),
				size = { 0.6, 0.1 }, lifetime = { 0.7, 1.3 }, speed = { 5, 9 },
				spread = 110, acceleration = Vector3.new(0, -18, 0), count = 22,
				tint = true,
			},
			{
				texture = SPARKLE, color = Color3.fromRGB(150, 196, 140),
				size = { 0.4, 0 }, lifetime = { 0.5, 1 }, speed = { 3, 6 },
				spread = 140, acceleration = Vector3.new(0, -14, 0), count = 10,
			},
		},
	},

	-- Butterfly catching. A clean swing that still needs another, the catch
	-- itself, and a miss. All three take the species' own wing colour. The
	-- chime is played by the catcher alone, flat, and rises a step per swing
	-- (the caller passes `pitch`), so the last swing on a Mythic sounds like
	-- the end of something.
	butterflySwing = {
		sound = "chime",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 240, 200),
				size = { 0.45, 0 }, lifetime = { 0.5, 0.9 }, speed = { 3, 6 },
				spread = 180, acceleration = Vector3.new(0, -4, 0), count = 16,
				tint = true, lightEmission = 0.6,
			},
		},
	},
	butterflyCaught = {
		sound = "chime",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 240, 200),
				size = { 0.7, 0 }, lifetime = { 0.8, 1.5 }, speed = { 4, 9 },
				spread = 180, acceleration = Vector3.new(0, -5, 0), count = 36,
				tint = true, lightEmission = 0.7,
			},
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 255, 255),
				size = { 0.35, 0 }, lifetime = { 0.4, 0.8 }, speed = { 6, 12 },
				spread = 180, acceleration = Vector3.new(0, -2, 0), count = 18,
				lightEmission = 0.9,
			},
		},
	},
	-- The garden's own actions. Harvest bursts petals in the flower's colour
	-- with a bit of soil, watering throws a few drops. Both go to the player
	-- alone and are positional, since they stand on the square.
	-- A seed going in: a low puff of turned earth at the square. No sound
	-- here because the planter's own device already plays the dig.
	seedPlanted = {
		sound = false,
		positional = true,
		layers = {
			{
				texture = SMOKE, color = Color3.fromRGB(128, 96, 66),
				size = { 0.4, 1.0 }, lifetime = { 0.35, 0.6 }, speed = { 1.5, 3 },
				spread = 70, acceleration = Vector3.new(0, 1.5, 0), count = 7,
			},
			{
				texture = SPARKLE, color = Color3.fromRGB(190, 226, 160),
				size = { 0.25, 0 }, lifetime = { 0.5, 0.8 }, speed = { 2, 4 },
				spread = 40, acceleration = Vector3.new(0, -6, 0), count = 6,
			},
		},
	},
	-- An ordinary visitor walking in: a soft puff at its paws and nothing to
	-- hear, so a busy garden never turns into a cattery. The passing cat
	-- keeps its meow.
	catArrives = {
		sound = false,
		positional = true,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 240, 230),
				size = { 0.35, 0 }, lifetime = { 0.6, 1.0 }, speed = { 1, 3 },
				spread = 150, acceleration = Vector3.new(0, -2, 0), count = 10,
				lightEmission = 0.3,
			},
		},
	},
	-- A garden level reached: a ring of gold rising around the player, seen by
	-- anyone in the garden, with the reward note for the player.
	levelUp = {
		sound = "reward",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 222, 120),
				size = { 0.7, 0 }, lifetime = { 1.0, 1.6 }, speed = { 6, 10 },
				spread = 25, acceleration = Vector3.new(0, -2, 0), count = 30,
				lightEmission = 0.9,
			},
			{
				texture = SPARKLE, color = Color3.fromRGB(200, 184, 226),
				size = { 0.4, 0 }, lifetime = { 0.8, 1.2 }, speed = { 3, 6 },
				spread = 180, acceleration = Vector3.new(0, 2, 0), count = 18,
				lightEmission = 0.6,
			},
		},
	},
	flowerHarvested = {
		sound = "harvest",
		positional = true,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 214, 230),
				size = { 0.55, 0.05 }, lifetime = { 0.6, 1.1 }, speed = { 5, 10 },
				spread = 100, acceleration = Vector3.new(0, -16, 0), count = 20,
				tint = true,
			},
			{
				texture = SMOKE, color = Color3.fromRGB(120, 90, 62),
				size = { 0.5, 1.1 }, lifetime = { 0.4, 0.7 }, speed = { 1, 2.5 },
				spread = 180, acceleration = Vector3.new(0, 1, 0), count = 5,
			},
		},
	},
	plotWatered = {
		sound = "water",
		positional = true,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(170, 214, 255),
				size = { 0.3, 0.05 }, lifetime = { 0.4, 0.8 }, speed = { 3, 6 },
				spread = 60, acceleration = Vector3.new(0, -22, 0), count = 14,
				lightEmission = 0.4,
			},
		},
	},
	-- Something found in the dirt under a harvested flower: a small gold burst
	-- and the reward chime, for the finder alone.
	dirtFind = {
		sound = "reward",
		positional = true,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 226, 140),
				size = { 0.5, 0 }, lifetime = { 0.7, 1.2 }, speed = { 3, 6 },
				spread = 160, acceleration = Vector3.new(0, -3, 0), count = 18,
				lightEmission = 0.8,
			},
		},
	},
	-- A server boost lighting up: heard by everyone, flat, and a tall gold
	-- burst where the buyer stands so the people nearby see who did it.
	boostStarted = {
		sound = "reward",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 222, 120),
				size = { 0.8, 0 }, lifetime = { 1.2, 2 }, speed = { 8, 14 },
				spread = 35, acceleration = Vector3.new(0, -3, 0), count = 40,
				lightEmission = 0.9,
			},
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 255, 255),
				size = { 0.4, 0 }, lifetime = { 0.6, 1 }, speed = { 4, 9 },
				spread = 180, acceleration = Vector3.new(0, 0, 0), count = 24,
				lightEmission = 0.9,
			},
		},
	},
	butterflyMiss = {
		sound = "whiff",
		positional = false,
		layers = {
			{
				texture = SPARKLE, color = Color3.fromRGB(255, 240, 200),
				size = { 0.3, 0 }, lifetime = { 0.3, 0.6 }, speed = { 1, 3 },
				spread = 180, acceleration = Vector3.new(0, 1, 0), count = 6,
				tint = true,
			},
		},
	},
}

------------------------------------------------------------------------
-- The puff
------------------------------------------------------------------------

function WorldCues.Burst(cueName, position, parent, color)
	local cue = WorldCues.Cues[cueName]
	if not cue or not position then
		return nil
	end

	local anchor = Instance.new("Part")
	anchor.Name = "Cue_" .. cueName
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(position)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Locked = true
	anchor.Parent = parent or Workspace

	local longest = 0
	for _, layer in ipairs(cue.layers or {}) do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = layer.texture
		emitter.Color = ColorSequence.new((layer.tint and color) or layer.color)
		emitter.Size = NumberSequence.new(layer.size[1], layer.size[2])
		emitter.Lifetime = NumberRange.new(layer.lifetime[1], layer.lifetime[2])
		emitter.Speed = NumberRange.new(layer.speed[1], layer.speed[2])
		emitter.SpreadAngle = Vector2.new(layer.spread, layer.spread)
		emitter.Acceleration = layer.acceleration
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-90, 90)
		emitter.LightEmission = layer.lightEmission or 0
		if layer.transparency then
			emitter.Transparency = NumberSequence.new(layer.transparency[1], layer.transparency[2])
		end
		emitter.Rate = 0
		emitter.Parent = anchor
		emitter:Emit(layer.count)
		longest = math.max(longest, layer.lifetime[2])
	end

	-- It takes itself down. One emitter left behind per morning would pile up
	-- on a server that stays open for days.
	task.delay(longest + 0.5, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)

	return anchor
end

------------------------------------------------------------------------
-- The sound
--
-- GameInit makes the WorldCue remote along with every other one, so it is
-- there before any client loads. Looked up rather than created here, so a cue
-- fired before the world is up is dropped instead of making a second remote
-- that nothing is listening to.
------------------------------------------------------------------------

local function cueRemote()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local found = remotes and remotes:FindFirstChild("WorldCue")
	if found and found:IsA("RemoteEvent") then
		return found
	end
	return nil
end

function WorldCues.Sound(cueName, target, position, pitch)
	local cue = WorldCues.Cues[cueName]
	if not cue or not cue.sound then
		return false
	end
	local remote = cueRemote()
	if not remote then
		return false
	end
	local payload = { sound = cue.sound }
	if cue.positional and position then
		payload.position = position
	end
	if type(pitch) == "number" then
		payload.pitch = math.clamp(pitch, 0.5, 2.5)
	end
	if target then
		if target.Parent then
			remote:FireClient(target, payload)
		end
	else
		remote:FireAllClients(payload)
	end
	return true
end

------------------------------------------------------------------------
-- Both halves
--
-- Wrapped in pcall at every call site in the services, because a cue is
-- polish and nothing it decorates should ever fail on its account.
------------------------------------------------------------------------

function WorldCues.Play(cueName, options)
	options = options or {}
	if not WorldCues.Cues[cueName] then
		warn("[WorldCues] no such cue: " .. tostring(cueName))
		return false
	end
	WorldCues.Burst(cueName, options.at, options.parent, options.color)
	WorldCues.Sound(cueName, options.to, options.at, options.pitch)
	return true
end

------------------------------------------------------------------------
-- Readable without a server
--
-- Every recipe, in a shape a run can print and check by eye. Catches a layer
-- missing a field, which would otherwise only show up as an error in the
-- middle of the one morning the cue fires.
------------------------------------------------------------------------

function WorldCues.Check()
	local lines = {}
	local names = {}
	for name in pairs(WorldCues.Cues) do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local cue = WorldCues.Cues[name]
		local problems = {}
		-- `sound = false` is a cue that is meant to be silent; nil is a slip
		if cue.sound ~= false and (type(cue.sound) ~= "string" or cue.sound == "") then
			table.insert(problems, "no sound slot")
		end
		if type(cue.layers) ~= "table" or #cue.layers == 0 then
			table.insert(problems, "no layers")
		end
		local total = 0
		for index, layer in ipairs(cue.layers or {}) do
			for _, field in ipairs({ "texture", "color", "size", "lifetime", "speed", "spread", "acceleration", "count" }) do
				if layer[field] == nil then
					table.insert(problems, "layer " .. index .. " missing " .. field)
				end
			end
			total = total + (layer.count or 0)
		end
		table.insert(lines, string.format("%s: sound=%s positional=%s layers=%d particles=%d %s",
			name, tostring(cue.sound), tostring(cue.positional and true or false),
			#(cue.layers or {}), total,
			#problems == 0 and "ok" or ("PROBLEM: " .. table.concat(problems, ", "))))
	end
	return table.concat(lines, "\n")
end

return WorldCues
