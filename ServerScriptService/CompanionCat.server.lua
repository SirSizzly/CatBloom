-- CompanionCat.server.lua (ServerScriptService)
-- One cat from the player's collection walks with them everywhere, the way
-- the fairy flies with them. It is a flex: the rarest cat you have found,
-- trotting at your heel down the street where everyone can see it.
--
-- The companion is separate from the cat team. A team cat gives its bonus
-- and lives in the garden. The companion is for show, costs nothing, and
-- can be any cat the player has befriended, team or resting.
--
-- Saved as data.companionCat, the species id or nil.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
-- The bed at home is polish, so a missing poses module turns it off rather
-- than stopping the companion from following at all.
local posesModule = ServerStorage:WaitForChild("CatPoses", 10)
local CatPoses = posesModule and require(posesModule)
if not CatPoses then
	warn("[CompanionCat] ServerStorage.CatPoses is missing, so the bed at home is off")
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
	local found = Remotes:FindFirstChild(name) or Instance.new("RemoteFunction")
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetCompanion = remote("GetCompanion")
local SetCompanion = remote("SetCompanion")

local folder = Workspace:FindFirstChild("Companions") or Instance.new("Folder")
folder.Name = "Companions"
folder.Parent = Workspace

local companions = {}   -- userId -> model
local saveTickets = {}

local CAT_HEIGHT = 2.6        -- The companion is scaled to this tall
local BESIDE = 2.6            -- Studs to the player's left
local BEHIND = 2.2            -- Studs behind them
local WALK_SPEED = 9          -- Studs a second on the way to the bed

-- The cushion of the bed in the living room at home. One shared piece of
-- furniture built by HOME_INTERIOR.lua; looked up once it exists.
local bedCushion = nil
local function findBedCushion()
	if bedCushion and bedCushion.Parent then
		return bedCushion
	end
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local interior = world and world:FindFirstChild("HomeInterior")
	local furniture = interior and interior:FindFirstChild("Furniture")
	local bed = furniture and furniture:FindFirstChild("CompanionBed")
	bedCushion = bed and (bed.PrimaryPart or bed:FindFirstChild("BedCushion")) or nil
	return bedCushion
end

-- Whether this player is standing in their own home, where the bed is theirs
local function isAtHome(player)
	return (player:GetAttribute("ViewingHomeOf") or 0) == player.UserId
end

local function clear(userId)
	local model = companions[userId]
	if model then
		model:Destroy()
		companions[userId] = nil
	end
end

local function owns(player, species)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	for _, invCat in ipairs(data and data.inventory and data.inventory.cats or {}) do
		if (invCat.species or invCat.id) == species then
			return true
		end
	end
	return false
end

-- Builds the cat and sets it walking with its owner
local function show(player, species)
	clear(player.UserId)
	local catData = CatDatabase.GetById(species)
	if not catData then
		return
	end

	local model = Instance.new("Model")
	model.Name = "Companion_" .. species
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Parent = model
	model.PrimaryPart = root

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Cat_" .. species)
	if template then
		local body = template:Clone()
		body.Name = "Body"
		body.Parent = model
		-- A companion is a little smaller than a garden cat, so it reads as a pet
		local size = body:GetExtentsSize()
		body:ScaleTo(body:GetScale() * CAT_HEIGHT / math.max(size.X, size.Y, size.Z, 0.01))
		body:PivotTo(root.CFrame)
		for _, item in ipairs(body:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = false
				item.CanCollide = false
				item.CanQuery = false
				item.CanTouch = false
				item.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = item
				weld.Parent = item
			elseif item:IsA("Script") or item:IsA("LocalScript") then
				item:Destroy()
			end
		end
	else
		root.Shape = Enum.PartType.Ball
		root.Transparency = 0
		root.Size = Vector3.new(2, 2, 2)
		root.Color = Color3.fromRGB(230, 200, 180)
	end

	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Size = UDim2.fromOffset(170, 24)
	tag.StudsOffset = Vector3.new(0, 2, 0)
	tag.MaxDistance = 26
	tag.Parent = root
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = catData.name
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag

	model.Parent = folder
	companions[player.UserId] = model

	-- How far the root rides above the cat's own feet, read off the body it
	-- was just given rather than assumed, because every species is a
	-- different shape. Used to stand it on the cushion at home.
	local rootAbove = CAT_HEIGHT / 2
	do
		local box, size = model:GetBoundingBox()
		rootAbove = root.Position.Y - (box.Position.Y - size.Y / 2)
		-- Whatever the cat wears goes on now, placed from the same box
		if _G.DressCompanion then
			_G.DressCompanion(player, model, root, {
				size = size,
				top = (box.Position.Y + size.Y / 2) - root.Position.Y,
			})
		end
	end

	-- It trots at the player's left heel, bouncing as it goes, and catches up
	-- in one step if they walk through a door. At home it heads for the bed
	-- and sleeps there until its owner leaves.
	task.spawn(function()
		local clock = math.random() * 10
		local napCF = nil
		local lastTween = nil
		while model.Parent do
			clock = clock + 0.2
			local character = player.Character
			local body = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local cushion = CatPoses and body and isAtHome(player) and findBedCushion() or nil
			if cushion then
				if napCF then
					-- Asleep. A slow breath, nothing more.
					root.CFrame = napCF + Vector3.new(0, math.sin(clock * 1.2) * 0.03, 0)
				else
					-- The cushion is a cylinder on its side, so its thickness is Size.X
					local top = cushion.Position.Y + cushion.Size.X / 2
					local there = Vector3.new(cushion.Position.X, top + rootAbove, cushion.Position.Z)
					-- Lying with its back to the sofa and its nose toward the fire
					local facingFire = there + Vector3.new(-0.7, 0, -1)
					-- Through a door the owner moves a long way in one step. The cat
					-- appears at their heel first, the way it does outside, and walks
					-- to the bed from there rather than streaking in across the map.
					if (body.Position - root.Position).Magnitude > 60 then
						local toFeet = -((humanoid and humanoid.HipHeight or 2) + body.Size.Y / 2)
						root.CFrame = body.CFrame * CFrame.new(-BESIDE, toFeet + CAT_HEIGHT / 2, BEHIND)
					end
					local flat = Vector3.new(there.X, root.Position.Y, there.Z)
					local distance = (flat - root.Position).Magnitude
					if distance > 1 then
						if lastTween then
							lastTween:Cancel()
							lastTween = nil
						end
						root.CFrame = CFrame.lookAt(root.Position, flat)
						local walk = TweenService:Create(root, TweenInfo.new(math.min(distance / WALK_SPEED, 3), Enum.EasingStyle.Linear),
							{ CFrame = CFrame.lookAt(flat, Vector3.new(facingFire.X, flat.Y, facingFire.Z)) })
						walk:Play()
						walk.Completed:Wait()
					end
					if model.Parent and isAtHome(player) then
						-- Hop up onto the cushion, then settle onto its side
						local stand = CFrame.lookAt(there, Vector3.new(facingFire.X, there.Y, facingFire.Z))
						TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = stand }):Play()
						task.wait(0.4)
						root.CFrame = stand
						napCF = CatPoses.Settle(model, root, stand, "sleep")
						TweenService:Create(root, TweenInfo.new(0.5), { CFrame = napCF }):Play()
						task.wait(0.5)
					end
				end
			elseif body then
				napCF = nil
				-- The root of a character floats above its feet by the hip height
				-- plus half the root. Sit the cat on the ground from there, so it
				-- works whatever avatar the player is wearing.
				local toFeet = -((humanoid and humanoid.HipHeight or 2) + body.Size.Y / 2)
				local ride = toFeet + CAT_HEIGHT / 2
				local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
				-- A trotting bounce while the owner walks, a slow breath while they stand
				local bounce = moving and math.abs(math.sin(clock * 6)) * 0.35 or math.sin(clock * 1.4) * 0.06
				local lean = moving and math.sin(clock * 6) * 0.12 or 0
				local target = body.CFrame
					* CFrame.new(-BESIDE, ride + bounce, BEHIND)
					* CFrame.Angles(0, math.rad(12), lean)
				local distance = (target.Position - root.Position).Magnitude
				if distance > 60 then
					root.CFrame = target
				elseif distance > 0.05 then
					local duration = distance > 10 and 0.18 or 0.3
					lastTween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = target })
					lastTween:Play()
				end
			end
			task.wait(0.2)
		end
	end)
end

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	local current = data.companionCat
	if current and not owns(player, current) then
		current = nil
		data.companionCat = nil
	end
	return { companion = current }
end

GetCompanion.OnServerInvoke = function(player)
	return stateFor(player)
end

-- Pass nil to send the companion home
SetCompanion.OnServerInvoke = function(player, species)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your cats are still loading." }
	end
	if species == nil then
		data.companionCat = nil
		clear(player.UserId)
	else
		if type(species) ~= "string" or not owns(player, species) then
			return { success = false, message = "That cat is not yours yet." }
		end
		data.companionCat = species
		show(player, species)
		local catData = CatDatabase.GetById(species)
		if _G.Notify and catData then
			_G.Notify(player, {
				type = "success", title = catData.name .. " is coming with you",
				message = "Your companion follows you everywhere. Swap it any time in My cats, or at its bed at home.", priority = "Normal",
			})
		end
		if _G.LogAnalytics then
			_G.LogAnalytics("CompanionChosen", player, { species = species })
		end
	end
	-- Choosing is a burst of taps, so save once shortly after the last one
	saveTickets[player] = (saveTickets[player] or 0) + 1
	local ticket = saveTickets[player]
	task.delay(8, function()
		if saveTickets[player] == ticket and player.Parent then
			saveTickets[player] = nil
			_G.PlayerData.SaveData(player)
		end
	end)
	return { success = true, state = stateFor(player) }
end

-- The companion comes back out when its owner rejoins or respawns
local function restore(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local species = data and data.companionCat
	if species and owns(player, species) then
		show(player, species)
	end
end

local function watch(player)
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	task.wait(2)
	restore(player)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		if player.Parent and not companions[player.UserId] then
			restore(player)
		end
	end)
end

Players.PlayerAdded:Connect(watch)
-- Anyone already in before this script started (Studio play, a slow
-- server start) still gets their companion back
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watch, player)
end

Players.PlayerRemoving:Connect(function(player)
	clear(player.UserId)
	saveTickets[player] = nil
end)

-- Admin and tests
_G.SetCompanionCat = function(player, species)
	return SetCompanion.OnServerInvoke(player, species)
end

print("[CompanionCat] Ready")
