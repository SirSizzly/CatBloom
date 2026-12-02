-- ButterflyVisual.client.lua (StarterPlayerScripts)
-- Gives a spawned butterfly a body in the garden. The catch minigame already
-- shows an on-screen marker; this adds the butterfly itself, fluttering in
-- place until it is caught or flies off. Uses the generated mesh named
-- Butterfly_<Species> in ReplicatedStorage.Assets when it exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Spawned = Remotes:WaitForChild("ButterflySpawned")
local Caught = Remotes:WaitForChild("ButterflyCaught")
local Failed = Remotes:WaitForChild("ButterflyCatchFailed")

local RARITY_COLORS = {
	Common = Color3.fromRGB(250, 200, 120), Uncommon = Color3.fromRGB(140, 210, 150),
	Rare = Color3.fromRGB(120, 170, 245), Epic = Color3.fromRGB(190, 130, 235),
	Legendary = Color3.fromRGB(250, 195, 90), Mythic = Color3.fromRGB(245, 120, 160),
}

local current = nil   -- { model, connection }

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
	sparkle.Rate = 6
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Speed = NumberRange.new(0.3, 1)
	sparkle.Size = NumberSequence.new(0.25, 0)
	sparkle.Color = ColorSequence.new(light.Color)
	sparkle.LightEmission = 0.8
	sparkle.Parent = glow

	model.Parent = Workspace
	local origin = data.position
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		-- A lazy figure of eight with a gentle bob
		local offset = Vector3.new(math.sin(t * 0.9) * 2.2, math.sin(t * 2.3) * 0.5, math.sin(t * 1.8) * 1.2)
		local position = origin + offset
		local heading = CFrame.new(position) * CFrame.Angles(0, t * 0.6, 0)
		glow.CFrame = heading
		if mesh then
			mesh:PivotTo(heading * CFrame.Angles(math.rad(math.sin(t * 9) * 8), 0, 0))
		else
			local flap = math.rad(35 + math.sin(t * 14) * 40)
			body.CFrame = heading
			left.CFrame = heading * CFrame.new(-0.1, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-0.65, 0, 0)
			right.CFrame = heading * CFrame.new(0.1, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(0.65, 0, 0)
		end
	end)
	current = { model = model, connection = connection }

	-- It flies off on its own after the despawn time
	local mine = current
	task.delay((data.despawnTime or 30) + 1, function()
		if current == mine then
			clear()
		end
	end)
end)

Caught.OnClientEvent:Connect(clear)
Failed.OnClientEvent:Connect(clear)
