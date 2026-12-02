-- AmbientLife.client.lua (StarterPlayerScripts)
-- Small touches that make the outdoors feel alive. All of it is drawn on the
-- player's own device and none of it affects play:
--   * flower petals drifting on the breeze by day
--   * fireflies at dusk and through the night
--   * hot air balloons wandering slowly across the sky
-- Petals and fireflies stop indoors (museum and home) and when the player
-- has turned on Reduced Motion.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local holder = Instance.new("Folder")
holder.Name = "AmbientLife_Local"
holder.Parent = Workspace

local function source(name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = holder
	return p
end

-- Petals fall from a wide sheet that stays above the camera
local petalSource = source("PetalSource", Vector3.new(90, 1, 90))
local petals = Instance.new("ParticleEmitter")
petals.Name = "Petals"
petals.Texture = "rbxasset://textures/particles/smoke_main.dds"
petals.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 210)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 232, 238)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(226, 206, 246)),
})
petals.Size = NumberSequence.new(0.42)
petals.Squash = NumberSequence.new(-0.45)
petals.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.1, 0.15),
	NumberSequenceKeypoint.new(0.85, 0.15),
	NumberSequenceKeypoint.new(1, 1),
})
petals.Lifetime = NumberRange.new(9, 13)
petals.Speed = NumberRange.new(1.5, 2.5)
petals.SpreadAngle = Vector2.new(25, 25)
petals.Acceleration = Vector3.new(1.4, -0.5, 0.7)
petals.Rotation = NumberRange.new(0, 360)
petals.RotSpeed = NumberRange.new(-70, 70)
petals.Rate = 0
petals.LightEmission = 0
petals.LightInfluence = 1
petals.EmissionDirection = Enum.NormalId.Bottom
petals.Parent = petalSource

-- Fireflies wink in a low wide box around the camera
local fireflySource = source("FireflySource", Vector3.new(110, 9, 110))
local fireflies = Instance.new("ParticleEmitter")
fireflies.Name = "Fireflies"
fireflies.Texture = "rbxasset://textures/particles/sparkles_main.dds"
fireflies.Color = ColorSequence.new(Color3.fromRGB(255, 244, 150))
fireflies.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.3, 0.55),
	NumberSequenceKeypoint.new(0.7, 0.55),
	NumberSequenceKeypoint.new(1, 0),
})
fireflies.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0),
	NumberSequenceKeypoint.new(0.7, 0.1),
	NumberSequenceKeypoint.new(1, 1),
})
fireflies.Lifetime = NumberRange.new(4, 7)
fireflies.Speed = NumberRange.new(0.3, 1)
fireflies.SpreadAngle = Vector2.new(180, 180)
fireflies.Acceleration = Vector3.new(0, 0.15, 0)
fireflies.Rate = 0
fireflies.LightEmission = 1
fireflies.LightInfluence = 0
fireflies.Parent = fireflySource

local function isIndoors()
	return (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 or (player:GetAttribute("ViewingHomeOf") or 0) ~= 0
end

local function wantsStillness()
	local settings = _G.CatBloomAccessibility
	return (type(settings) == "table" and settings.reducedMotion == true) or player:GetAttribute("ReducedMotion") == true
end

-- How dark it is: 0 through the day, 1 in the middle of the night
local function nightAmount()
	local hour = Lighting.ClockTime
	if hour >= 19.5 or hour <= 5 then
		return 1
	elseif hour >= 18 then
		return (hour - 18) / 1.5
	elseif hour <= 6.5 then
		return (6.5 - hour) / 1.5
	end
	return 0
end

task.spawn(function()
	while true do
		local camera = Workspace.CurrentCamera
		if camera then
			local at = camera.CFrame.Position
			petalSource.CFrame = CFrame.new(at.X, at.Y + 24, at.Z)
			fireflySource.CFrame = CFrame.new(at.X, math.max(at.Y - 2, 5), at.Z)
		end
		local quiet = isIndoors() or wantsStillness()
		local night = nightAmount()
		petals.Rate = quiet and 0 or (12 * (1 - night))
		fireflies.Rate = quiet and 0 or (34 * night)
		task.wait(0.5)
	end
end)

------------------------------------------------------------------------
-- Balloons
------------------------------------------------------------------------

local balloons = {}
local function watchBalloons(folder)
	local function add(model)
		if model:IsA("Model") then
			local home = model:GetAttribute("Home")
			table.insert(balloons, { model = model, home = typeof(home) == "CFrame" and home or model:GetPivot(), seed = #balloons * 2.1 })
		end
	end
	for _, model in ipairs(folder:GetChildren()) do
		add(model)
	end
	folder.ChildAdded:Connect(add)
end

task.spawn(function()
	local world = Workspace:WaitForChild("CatBloomWorld", 60)
	local life = world and world:WaitForChild("StreetLife", 60)
	local folder = life and life:WaitForChild("Balloons", 30)
	if folder then
		watchBalloons(folder)
	end
end)

RunService.Heartbeat:Connect(function()
	if #balloons == 0 or wantsStillness() then
		return
	end
	local now = os.clock()
	for _, balloon in ipairs(balloons) do
		if balloon.model.Parent then
			local s = balloon.seed
			balloon.model:PivotTo(balloon.home
				* CFrame.new(math.sin(now * 0.03 + s) * 42, math.sin(now * 0.17 + s) * 5, math.cos(now * 0.024 + s) * 42)
				* CFrame.Angles(0, now * 0.04 + s, 0))
		end
	end
end)
