-- ForageController.client.lua (StarterPlayerScripts)
--
-- Draws this player's forage spots out in the countryside.
--
-- They are drawn here rather than on the server because they belong to one
-- player. The countryside is shared ground, so a spot standing in the world
-- would be seen by everybody and gathering one would be a race. Drawn locally,
-- your berries are yours and the person walking past sees their own.
--
-- Nothing here is trusted by the server. The gather goes up as an index and
-- the server works the whole list out again from the day and the player before
-- it pays anything, so a client that invents a spot, moves one, or asks twice
-- is refused.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetForageSpots = Remotes:WaitForChild("GetForageSpots", 30)
local GatherForage = Remotes:WaitForChild("GatherForage", 30)
local ForageUpdated = Remotes:WaitForChild("ForageUpdated", 30)

local FOLDER_NAME = "ForageSpots_Local"
local drawn = {}

local folder = Workspace:FindFirstChild(FOLDER_NAME)
if folder then
	folder:Destroy()
end
folder = Instance.new("Folder")
folder.Name = FOLDER_NAME
folder.Parent = Workspace

------------------------------------------------------------------------
-- Drawing one
------------------------------------------------------------------------

local function piece(parent, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Each kind looks like what it is, built from a handful of parts rather than a
-- mesh, so a missing asset can never make a spot invisible and unfindable.
local function build(spot)
	local model = Instance.new("Model")
	model.Name = "Forage_" .. spot.index

	-- Sit it on the ground under the anchor rather than at the anchor's middle,
	-- which on a tree is halfway up the trunk
	local from = spot.position + Vector3.new(0, 12, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, player.Character }
	local hit = Workspace:Raycast(from, Vector3.new(0, -60, 0), params)
	local ground = hit and hit.Position or (spot.position - Vector3.new(0, 4, 0))

	-- A little off to one side, so it sits beside the bush rather than in it
	local offset = Vector3.new(
		math.sin(spot.index * 2.4) * 3.2, 0, math.cos(spot.index * 2.4) * 3.2)
	local base = CFrame.new(ground + offset + Vector3.new(0, 0.1, 0))

	local color = spot.color or Color3.fromRGB(226, 180, 140)
	if spot.kindId == "mushrooms" or spot.kindId == "moonmoss" then
		for index = 1, 5 do
			local angle = index / 5 * math.pi * 2
			local at = base * CFrame.new(math.sin(angle) * 0.9, 0, math.cos(angle) * 0.9)
			piece(model, Vector3.new(0.18, 0.5, 0.18), at * CFrame.new(0, 0.25, 0),
				Color3.fromRGB(246, 238, 220))
			local cap = piece(model, Vector3.new(0.7, 0.34, 0.7), at * CFrame.new(0, 0.56, 0), color)
			cap.Shape = Enum.PartType.Ball
		end
	elseif spot.kindId == "berries" then
		-- A leafy mound of overlapping lumps. A single box read as a crate in
		-- the grass, which is not what a berry bush looks like.
		local leaf = {
			Color3.fromRGB(122, 164, 116),
			Color3.fromRGB(102, 146, 98),
			Color3.fromRGB(142, 182, 130),
		}
		local lumps = {
			{ 1.4, Vector3.new(0, 0.58, 0) },
			{ 1.05, Vector3.new(0.56, 0.4, 0.3) },
			{ 0.95, Vector3.new(-0.5, 0.36, -0.34) },
			{ 0.85, Vector3.new(0.12, 0.44, -0.62) },
			{ 0.8, Vector3.new(-0.38, 0.34, 0.52) },
		}
		for index, lump in ipairs(lumps) do
			-- A Ball takes its radius from the smallest axis, so keep them even
			local ball = piece(model, Vector3.new(lump[1], lump[1], lump[1]),
				base * CFrame.new(lump[2]), leaf[(index - 1) % 3 + 1])
			ball.Shape = Enum.PartType.Ball
		end
		for index = 1, 7 do
			local angle = index / 7 * math.pi * 2
			local berry = piece(model, Vector3.new(0.26, 0.26, 0.26),
				base * CFrame.new(math.sin(angle) * 0.68, 0.52 + (index % 3) * 0.18,
					math.cos(angle) * 0.68), color)
			berry.Shape = Enum.PartType.Ball
		end
	elseif spot.kindId == "rainpool" then
		local pool = piece(model, Vector3.new(0.18, 2.2, 2.2),
			base * CFrame.new(0, 0.16, 0) * CFrame.Angles(0, 0, math.rad(90)), color)
		pool.Shape = Enum.PartType.Cylinder
		pool.Transparency = 0.35
		pool.Material = Enum.Material.Glass
	else -- seedhead
		for index = 1, 6 do
			local angle = index / 6 * math.pi * 2
			local at = base * CFrame.new(math.sin(angle) * 0.7, 0, math.cos(angle) * 0.7)
			piece(model, Vector3.new(0.1, 1.3, 0.1), at * CFrame.new(0, 0.65, 0),
				Color3.fromRGB(196, 186, 146))
			local head = piece(model, Vector3.new(0.4, 0.5, 0.4), at * CFrame.new(0, 1.3, 0), color)
			head.Shape = Enum.PartType.Ball
		end
	end

	-- Something to walk up to and pull
	local anchor = piece(model, Vector3.new(3, 3, 3), base * CFrame.new(0, 1.2, 0), color)
	anchor.Name = "Anchor"
	anchor.Transparency = 1
	anchor.CanQuery = true
	model.PrimaryPart = anchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ForagePrompt"
	prompt.ObjectText = spot.name
	prompt.ActionText = "Gather"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.4
	prompt:SetAttribute("ForageIndex", spot.index)
	prompt.Parent = anchor

	-- A soft glow so it can be spotted from a distance, which is the whole
	-- point of putting them out in a field
	local light = Instance.new("PointLight")
	light.Brightness = 0.9
	light.Range = 14
	light.Color = color
	light.Shadows = false
	light.Parent = anchor

	model.Parent = folder
	return model
end

------------------------------------------------------------------------
-- Keeping the drawing in step with the server
------------------------------------------------------------------------

local function redraw(state)
	-- A push on joining and the client's own first request race each other,
	-- and on a phone the push usually wins. An empty answer means not loaded
	-- yet, so what is on screen stays.
	if type(state) ~= "table" or type(state.spots) ~= "table" then
		return
	end
	for _, model in ipairs(folder:GetChildren()) do
		model:Destroy()
	end
	drawn = {}
	for _, spot in ipairs(state.spots) do
		if not spot.taken then
			drawn[spot.index] = build(spot)
		end
	end
end

ForageUpdated.OnClientEvent:Connect(redraw)

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "ForagePrompt" then
		return
	end
	local index = prompt:GetAttribute("ForageIndex")
	if not index then
		return
	end
	prompt.Enabled = false
	local ok, result = pcall(function()
		return GatherForage:InvokeServer(index)
	end)
	if ok and type(result) == "table" and result.ok then
		-- Take it away on the spot rather than waiting for the server's push,
		-- so the pull lands on the tap
		local model = drawn[index]
		if model then
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") then
					TweenService:Create(part, TweenInfo.new(0.35), {
						Transparency = 1, Size = part.Size * 0.4,
					}):Play()
				end
			end
			task.delay(0.4, function()
				if model.Parent then
					model:Destroy()
				end
			end)
			drawn[index] = nil
		end
		if _G.CatBloomToast then
			local note = result.found or "Found something."
			if result.lucky then
				note = note .. " And something rare."
			end
			_G.CatBloomToast(note)
		end
	else
		prompt.Enabled = true
		if _G.CatBloomToast then
			_G.CatBloomToast(type(result) == "table" and result.reason or "Not now.")
		end
	end
end)

task.spawn(function()
	task.wait(6)
	local ok, state = pcall(function()
		return GetForageSpots:InvokeServer()
	end)
	if ok then
		redraw(state)
	end
end)

print("[ForageController] Ready")
