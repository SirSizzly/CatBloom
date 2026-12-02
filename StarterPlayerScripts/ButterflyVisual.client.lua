-- ButterflyVisual.client.lua (StarterPlayerScripts)
-- Gives a spawned butterfly a body in the garden. It rests on the flower the
-- server chose, wings opening and closing slowly, and flits to the next spot
-- when the server says so (after a swing, clean or missed). Uses the
-- generated mesh named Butterfly_<Species> in ReplicatedStorage.Assets when
-- it exists. The catch itself is ButterflyCatchUI's job.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Spawned = Remotes:WaitForChild("ButterflySpawned")
local Caught = Remotes:WaitForChild("ButterflyCaught")
local Failed = Remotes:WaitForChild("ButterflyCatchFailed")
local SwingResult = Remotes:WaitForChild("ButterflySwingResult", 30)

local RARITY_COLORS = {
	Common = Color3.fromRGB(250, 200, 120), Uncommon = Color3.fromRGB(140, 210, 150),
	Rare = Color3.fromRGB(120, 170, 245), Epic = Color3.fromRGB(190, 130, 235),
	Legendary = Color3.fromRGB(250, 195, 90), Mythic = Color3.fromRGB(245, 120, 160),
}

local FLIT_TIME = 0.9   -- Seconds a flit between flowers takes

local current = nil   -- { id, model, connection, at, from, flitStart }

local function clear()
	if current then
		current.connection:Disconnect()
		current.model:Destroy()
		current = nil
	end
end

local function wing(model, color)
	local p = Instance.new("Part")
	p.Size = Vector3.new(1.3, 0.06, 1.5)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = model
	return p
end

-- Where the butterfly is right now: resting at `at`, or part way along a
-- flit from `from`, which arcs up and over rather than sliding flat
local function placeNow(state, t)
	if state.flitStart then
		local k = math.clamp((t - state.flitStart) / FLIT_TIME, 0, 1)
		local eased = k * k * (3 - 2 * k)
		local lift = math.sin(k * math.pi) * 2.2
		if k >= 1 then
			state.flitStart = nil
			state.from = nil
			return state.at, true
		end
		return state.from:Lerp(state.at, eased) + Vector3.new(0, lift, 0), true
	end
	return state.at, false
end

-- Lets the catch UI ask where the body is, so the ring sits on the butterfly
-- itself even while it is in the air
_G.CatBloomButterfly = {
	Position = function(id)
		if current and current.id == id then
			return current.now
		end
		return nil
	end,
}

Spawned.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" or typeof(data.position) ~= "Vector3" then
		return
	end
	clear()

	local model = Instance.new("Model")
	model.Name = "Butterfly_" .. tostring(data.species)
	local color = typeof(data.wingColor) == "Color3" and data.wingColor or RARITY_COLORS[data.rarity] or RARITY_COLORS.Common

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Butterfly_" .. tostring(data.species))
	local mesh, left, right, body = nil, nil, nil, nil
	if template then
		mesh = template:Clone()
		for _, item in ipairs(mesh:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanQuery = false
			end
		end
		mesh.Parent = model
	else
		body = Instance.new("Part")
		body.Size = Vector3.new(0.2, 0.2, 1.1)
		body.Color = Color3.fromRGB(70, 60, 60)
		body.Material = Enum.Material.SmoothPlastic
		body.Anchored = true
		body.CanCollide = false
		body.Parent = model
		left, right = wing(model, color), wing(model, color)
	end

	local glow = Instance.new("Part")
	glow.Size = Vector3.new(0.2, 0.2, 0.2)
	glow.Transparency = 1
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.Parent = model
	local light = Instance.new("PointLight")
	light.Color = RARITY_COLORS[data.rarity] or color
	light.Range = 10
	light.Brightness = 1
	light.Parent = glow
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Rate = 5
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Speed = NumberRange.new(0.3, 1)
	sparkle.Size = NumberSequence.new(0.22, 0)
	sparkle.Color = ColorSequence.new(light.Color)
	sparkle.LightEmission = 0.8
	sparkle.Parent = glow

	model.Parent = Workspace
	local state = { id = data.instanceId or data.butterflyId, model = model, at = data.position, now = data.position, from = nil, flitStart = nil }
	local start = os.clock()
	local heading = math.random() * math.pi * 2
	state.connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local position, flying = placeNow(state, os.clock())
		state.now = position
		-- Resting: a slow open and close of the wings and the smallest bob.
		-- Flying: fast beats and a tilt into the turn.
		local beat = flying and math.sin(t * 22) * 50 or (35 + math.sin(t * 3.2) * 28)
		local bob = flying and 0 or math.sin(t * 2.1) * 0.05
		local face = heading
		if flying and state.from then
			local d = state.at - state.from
			if d.Magnitude > 0.1 then
				face = math.atan2(-d.X, -d.Z)
			end
		end
		local frame = CFrame.new(position + Vector3.new(0, bob, 0)) * CFrame.Angles(0, face, 0)
		glow.CFrame = frame
		if mesh then
			mesh:PivotTo(frame * CFrame.Angles(math.rad(flying and 18 or 6 + math.sin(t * 3.2) * 4), 0, 0))
		else
			local flap = math.rad(beat)
			body.CFrame = frame
			left.CFrame = frame * CFrame.new(-0.1, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-0.65, 0, 0)
			right.CFrame = frame * CFrame.new(0.1, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(0.65, 0, 0)
		end
	end)
	current = state

	-- It flies off on its own after the despawn time
	local mine = current
	task.delay((data.despawnTime or 30) + 1, function()
		if current == mine then
			clear()
		end
	end)
end)

-- After a swing the server says where it went
if SwingResult then
	SwingResult.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" or not current or current.id ~= data.instanceId then
			return
		end
		if typeof(data.position) == "Vector3" and (data.position - current.at).Magnitude > 0.2 then
			current.from = current.now
			current.at = data.position
			current.flitStart = os.clock()
		end
	end)
end

Caught.OnClientEvent:Connect(clear)
Failed.OnClientEvent:Connect(clear)
