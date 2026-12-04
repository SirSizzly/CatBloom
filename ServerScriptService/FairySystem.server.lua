-- FairySystem.server.lua (ServerScriptService)
-- Every garden has a fairy that lives in the mushroom house. The owner picks
-- one of the default fairies (two girls, two boys) at the mushroom and can
-- swap at any time. The fairy drifts around the garden near its home.
-- Meshes are Fairy_<Type> in ReplicatedStorage.Assets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local FAIRY_TYPES = {
	{ id = "PetalFemale", name = "Petal", gender = "Girl", color = Color3.fromRGB(250, 190, 214) },
	{ id = "DewFemale", name = "Dew", gender = "Girl", color = Color3.fromRGB(160, 208, 240) },
	{ id = "MossMale", name = "Moss", gender = "Boy", color = Color3.fromRGB(150, 208, 150) },
	{ id = "SunMale", name = "Sunny", gender = "Boy", color = Color3.fromRGB(250, 214, 120) },
}
local TYPE_BY_ID = {}
for _, entry in ipairs(FAIRY_TYPES) do
	TYPE_BY_ID[entry.id] = entry
end

local function remote(name)
	local r = Remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteFunction")
		r.Name = name
		r.Parent = Remotes
	end
	return r
end
local GetFairy = remote("GetFairy")
local SetFairy = remote("SetFairy")

local fairyFolder = Workspace:FindFirstChild("GardenFairies") or Instance.new("Folder")
fairyFolder.Name = "GardenFairies"
fairyFolder.Parent = Workspace

local fairies = {}   -- userId -> model

local function homePosition(lot)
	local home = lot:FindFirstChild("FairyHome")
	local cap = home and home:FindFirstChild("Cap")
	return cap and cap.Position or lot:GetPivot().Position
end

-- How often the fairy goes and looks at something, and for how long
local ERRAND_FIRST = 25
local ERRAND_EVERY = 34
local ERRAND_RETRY = 9
local ERRAND_SECONDS = 5.5
local ERRAND_RANGE = 70

local function inOwnGarden(player, position)
	if not WorldConfig.InsideAnyLot(position) then
		return false
	end
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	return lot ~= nil and lot:GetAttribute("OwnerUserId") == player.UserId
end

-- The one thing in this garden most worth a look, and a line to go with it.
-- In order: a flower that can be picked, then a butterfly sitting still, then
-- a cat that has not run out of trust. A ready flower comes first because it
-- is the one with something waiting at the end of it.
local function worthNoticing(player, from)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return nil
	end

	local plots = lot:FindFirstChild("Plots")
	if plots then
		local best, bestDistance = nil, math.huge
		for _, plot in ipairs(plots:GetChildren()) do
			if plot:IsA("BasePart") and plot:GetAttribute("Stage") == "Harvestable" then
				local d = (plot.Position - from).Magnitude
				if d < bestDistance and d <= ERRAND_RANGE then
					best, bestDistance = plot, d
				end
			end
		end
		if best then
			local view = best:FindFirstChild("FlowerView")
			local at = best.Position + Vector3.new(0, 1.6, 0)
			if view and view:IsA("Model") then
				local box, size = view:GetBoundingBox()
				at = Vector3.new(best.Position.X, box.Position.Y + size.Y / 2 + 0.5, best.Position.Z)
			end
			return at, "Something is ready to pick."
		end
	end

	local restingAt, name = _G.ButterflyResting and _G.ButterflyResting(player)
	if restingAt and (restingAt - from).Magnitude <= ERRAND_RANGE then
		return restingAt + Vector3.new(0, 1.1, 0),
			name and ("A " .. name .. " has landed.") or "A butterfly has landed."
	end

	local cats = Workspace:FindFirstChild("GardenCats")
	if cats then
		for _, cat in ipairs(cats:GetChildren()) do
			local root = cat.PrimaryPart
			if root and root:GetAttribute("OwnerUserId") == player.UserId
				and root:GetAttribute("WantsPetting") then
				if (root.Position - from).Magnitude <= ERRAND_RANGE then
					return root.Position + Vector3.new(0, 1.4, 0), "That one would like a fuss."
				end
			end
		end
	end

	return nil
end

local function clearFairy(userId)
	if fairies[userId] then
		fairies[userId]:Destroy()
		fairies[userId] = nil
	end
end

local function showFairy(player, typeId)
	clearFairy(player.UserId)
	local info = TYPE_BY_ID[typeId]
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not info or not lot then
		return
	end
	local home = homePosition(lot)

	local model = Instance.new("Model")
	model.Name = "Fairy_" .. typeId
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CFrame = CFrame.new(home + Vector3.new(0, 3.5, 0))
	root.Parent = model
	model.PrimaryPart = root

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Fairy_" .. typeId)
	if template then
		local body = template:Clone()
		body.Name = "Body"
		body.Parent = model
		body:ScaleTo(0.7)
		body:PivotTo(root.CFrame)
		for _, item in ipairs(body:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = false
				item.CanCollide = false
				item.CanQuery = false
				item.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = item
				weld.Parent = item
			end
		end
	else
		root.Shape = Enum.PartType.Ball
		root.Transparency = 0
		root.Color = info.color
		root.Material = Enum.Material.Neon
	end

	local light = Instance.new("PointLight")
	light.Color = info.color
	light.Range = 8
	light.Brightness = 1
	light.Parent = root
	local dust = Instance.new("ParticleEmitter")
	dust.Rate = 8
	dust.Lifetime = NumberRange.new(0.8, 1.6)
	dust.Speed = NumberRange.new(0.2, 0.8)
	dust.Size = NumberSequence.new(0.22, 0)
	dust.Color = ColorSequence.new(info.color)
	dust.LightEmission = 0.9
	dust.Parent = root

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(150, 24)
	tag.StudsOffset = Vector3.new(0, 1.8, 0)
	tag.MaxDistance = 16
	tag.Parent = root
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = info.name .. " the fairy"
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag

	model.Parent = fairyFolder
	fairies[player.UserId] = model

	-- The fairy keeps its owner company: it hovers by their shoulder wherever they
	-- go, bobbing gently, and waits by the mushroom house while they are away.
	--
	-- And now and then it notices something. It leaves the shoulder, flies over
	-- to a flower that is ready, a butterfly that has landed or a cat that still
	-- has trust to give, hovers there with a puff of dust, and comes back. That
	-- is the whole of it: it points, it does not fetch, and it never touches
	-- anything. Only in the owner's own garden, because anywhere else it is
	-- company rather than a guide.
	task.spawn(function()
		local clock = math.random() * 10
		local errandAt = os.clock() + ERRAND_FIRST
		local errand = nil
		local errandUntil = 0

		while model.Parent do
			clock = clock + 0.25
			local character = player.Character
			local body = character and character:FindFirstChild("HumanoidRootPart")

			-- Time to go and look at something?
			if body and not errand and os.clock() >= errandAt and inOwnGarden(player, body.Position) then
				local spot, note = worthNoticing(player, body.Position)
				if spot then
					errand = spot
					errandUntil = os.clock() + ERRAND_SECONDS
					errandAt = os.clock() + ERRAND_EVERY
					if dust then
						dust:Emit(14)
					end
					if note and _G.Notify then
						_G.Notify(player, { type = "info", title = "Your fairy", message = note, priority = 1 })
					end
				else
					-- Nothing to point at: look again in a little while rather
					-- than every quarter second
					errandAt = os.clock() + ERRAND_RETRY
				end
			end
			if errand and os.clock() >= errandUntil then
				errand = nil
				if dust then
					dust:Emit(8)
				end
			end

			local target
			if errand then
				local bob = math.sin(clock * 2.6) * 0.3
				target = CFrame.new(errand + Vector3.new(0, 2.1 + bob, 0))
			elseif body then
				local bob = math.sin(clock * 2.2) * 0.35
				local sway = math.sin(clock * 0.9) * 0.6
				target = body.CFrame * CFrame.new(2.1 + sway * 0.3, 2.3 + bob, 1.4 + sway)
			else
				target = CFrame.new(home + Vector3.new(0, 3.5 + math.sin(clock) * 0.4, 0))
			end
			local distance = (target.Position - root.Position).Magnitude
			if distance > 70 then
				-- The owner went through a door. Arrive beside them straight away.
				root.CFrame = target
			elseif distance > 0.05 then
				-- Far behind means fly faster, so it never trails by more than a moment
				local duration = distance > 12 and 0.25 or 0.4
				TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = target }):Play()
			end
			task.wait(0.25)
		end
	end)
end

GetFairy.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	return { types = FAIRY_TYPES, current = data and data.fairy and data.fairy.type or nil }
end

SetFairy.OnServerInvoke = function(player, typeId)
	if type(typeId) ~= "string" or not TYPE_BY_ID[typeId] then
		return { success = false, message = "Unknown fairy." }
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end
	data.fairy = data.fairy or {}
	data.fairy.type = typeId
	showFairy(player, typeId)
	if _G.TutorialAction then
		_G.TutorialAction(player, "chose_fairy")
	end
	return { success = true, current = typeId }
end

-- A prompt on every mushroom house. The client opens the picker for the owner.
local function addPrompts()
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local lots = world and world:FindFirstChild("GardenLots")
	for _, lot in ipairs(lots and lots:GetChildren() or {}) do
		local home = lot:FindFirstChild("FairyHome")
		local stem = home and home:FindFirstChild("Stem")
		if stem and not stem:FindFirstChild("FairyPrompt") then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "FairyPrompt"
			prompt.ActionText = "Choose fairy"
			prompt.ObjectText = "Fairy house"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Parent = stem
		end
	end
end
addPrompts()

local function onPlayer(player)
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player) and _G.GetPlayerLot and _G.GetPlayerLot(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if player.Parent and data and data.fairy and data.fairy.type then
		showFairy(player, data.fairy.type)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	clearFairy(player.UserId)
end)

print("[FairySystem] Ready")
