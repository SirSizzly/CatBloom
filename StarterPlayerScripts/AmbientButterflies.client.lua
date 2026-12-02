-- AmbientButterflies.client.lua (StarterPlayerScripts)
-- Butterflies drifting around outdoors, purely for looks. They cannot be
-- caught and they are not part of anyone's collection: the ones worth
-- catching are spawned by ButterflySpawner on the server and look different
-- because they carry a name tag and a catch prompt.
--
-- Everything here is drawn on this player's own device, so it costs the
-- server nothing. They keep near the player, come out by day, thin out at
-- night, and stop indoors or when Reduced Motion is on.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local COUNT = 8              -- How many flutter about at once
local NEAR = 70              -- Studs: they stay roughly this close to the player
local HEIGHT = 4             -- Studs above the ground they prefer
local SIZE = 1.1             -- Wingspan in studs

local folder = Instance.new("Folder")
folder.Name = "AmbientButterflies_Local"
folder.Parent = Workspace

local rng = Random.new()
local flock = {}
local paused = false

local function assetNames()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local names = {}
	for _, item in ipairs(assets and assets:GetChildren() or {}) do
		if item:IsA("Model") and string.sub(item.Name, 1, 10) == "Butterfly_" then
			table.insert(names, item.Name)
		end
	end
	return names
end

-- A butterfly, built from one of the collection meshes or a pair of wings
local function build()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local names = assetNames()
	local model = nil
	if #names > 0 and assets then
		local template = assets:FindFirstChild(names[rng:NextInteger(1, #names)])
		if template then
			model = template:Clone()
		end
	end
	if not model then
		-- No meshes yet, so a simple pair of pastel wings
		model = Instance.new("Model")
		local hue = rng:NextNumber()
		local color = Color3.fromHSV(hue, 0.35, 1)
		for _, side in ipairs({ -1, 1 }) do
			local wing = Instance.new("Part")
			wing.Size = Vector3.new(0.5, 0.08, 0.7)
			wing.Color = color
			wing.Material = Enum.Material.SmoothPlastic
			wing.CFrame = CFrame.new(side * 0.26, 0, 0)
			wing.Parent = model
			if not model.PrimaryPart then
				model.PrimaryPart = wing
			end
		end
	end
	model.Name = "Flutter"
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			item.Massless = true
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	local size = model:GetExtentsSize()
	model:ScaleTo(model:GetScale() * SIZE / math.max(size.X, size.Y, size.Z, 0.01))
	model.Parent = folder
	return model
end

-- The height of the ground under a spot, so they fly over hills not through them
local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder, player.Character }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return hit and hit.Position.Y or 0
end

local function placeNearPlayer(entry, at)
	local angle = rng:NextNumber(0, math.pi * 2)
	local distance = rng:NextNumber(14, NEAR)
	local x = at.X + math.cos(angle) * distance
	local z = at.Z + math.sin(angle) * distance
	entry.home = Vector3.new(x, groundAt(x, z) + HEIGHT + rng:NextNumber(-1, 2.5), z)
	entry.phase = rng:NextNumber(0, 100)
	entry.speed = rng:NextNumber(0.22, 0.45)
	entry.radius = rng:NextNumber(3.5, 9)
	entry.bob = rng:NextNumber(0.6, 1.6)
end

for index = 1, COUNT do
	local model = build()
	local entry = { model = model }
	placeNearPlayer(entry, Vector3.new(0, 0, 0))
	flock[index] = entry
end

local function hidden(value)
	for _, entry in ipairs(flock) do
		for _, item in ipairs(entry.model:GetDescendants()) do
			if item:IsA("BasePart") then
				item.LocalTransparencyModifier = value and 1 or 0
			end
		end
	end
end

local function indoors()
	return (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 or (player:GetAttribute("ViewingHomeOf") or 0) ~= 0
end

local function stillness()
	return player:GetAttribute("ReducedMotion") == true
end

-- How many should be out: all of them by day, a couple at dusk, none at night
local function wanted()
	if indoors() or stillness() then
		return 0
	end
	local hour = Lighting.ClockTime
	if hour >= 7 and hour <= 18 then
		return COUNT
	end
	if hour >= 5.5 and hour < 7 then
		return math.floor(COUNT / 2)
	end
	if hour > 18 and hour <= 20 then
		return math.floor(COUNT / 3)
	end
	return 0
end

local active = 0
task.spawn(function()
	while true do
		local before = active
		active = wanted()
		if (before == 0) ~= (active == 0) then
			hidden(active == 0)
		end
		-- Anyone left too far behind is moved back around the player
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and active > 0 then
			for _, entry in ipairs(flock) do
				if (entry.home - root.Position).Magnitude > NEAR * 1.6 then
					placeNearPlayer(entry, root.Position)
				end
			end
		end
		task.wait(1)
	end
end)

RunService.Heartbeat:Connect(function()
	if active == 0 then
		return
	end
	local now = os.clock()
	for index, entry in ipairs(flock) do
		local model = entry.model
		if model.Parent then
			if index <= active then
				local t = now * entry.speed + entry.phase
				-- A slow wandering loop, with a flutter on top of it
				local offset = Vector3.new(
					math.sin(t) * entry.radius + math.sin(t * 2.7) * 0.7,
					math.sin(t * 3.1) * entry.bob + math.sin(t * 7.3) * 0.18,
					math.cos(t * 0.8) * entry.radius + math.cos(t * 3.3) * 0.7
				)
				local position = entry.home + offset
				local ahead = entry.home + Vector3.new(
					math.sin(t + 0.12) * entry.radius,
					math.sin((t + 0.12) * 3.1) * entry.bob,
					math.cos((t + 0.12) * 0.8) * entry.radius
				)
				local facing = (ahead - position)
				if facing.Magnitude < 0.01 then
					facing = Vector3.new(0, 0, 1)
				end
				model:PivotTo(CFrame.lookAt(position, position + facing.Unit) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.5))
				for _, item in ipairs(model:GetDescendants()) do
					if item:IsA("BasePart") then
						item.LocalTransparencyModifier = 0
					end
				end
			else
				for _, item in ipairs(model:GetDescendants()) do
					if item:IsA("BasePart") then
						item.LocalTransparencyModifier = 1
					end
				end
			end
		end
	end
end)

-- Start around the player once they arrive
task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 20)
	if root then
		for _, entry in ipairs(flock) do
			placeNearPlayer(entry, root.Position)
		end
	end
end)
