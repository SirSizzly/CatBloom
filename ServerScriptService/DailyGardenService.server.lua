-- DailyGardenService.server.lua (ServerScriptService)
-- A garden that changes overnight.
--
-- Up to now every morning looked exactly like the last one. Nothing had
-- happened, nothing was waiting, and the welcome back card had nothing to say
-- on a night when no flower finished growing. This gives the day a shape.
--
-- Overnight a patch of wild flowers comes up on the lawn just inside the
-- gate, five blooms of one species, in that species' own mesh and colours.
-- That species is the flower of the day: gathering the patch pays a seed of
-- it, and harvesting it anywhere in the garden pays half again today. The
-- species is worked out from the day number, so every server agrees and two
-- players can talk about it.
--
-- The patch is built per lot, on the server, and gathering it is checked
-- against the server's own clock and the server's own copy of the save. The
-- client sends nothing but the request.
--
-- All of the maths is in ServerStorage.DailyGardenConfig so it can be run
-- against a hand-built save without a server.
--
-- The cat passing through today is dealt from the same day number, in the
-- same config module, but it is spawned by CatSpawner where visiting cats
-- already live. This script only reports it, and puts the one shared body of
-- it out on the street so the street has something to walk to on the twelve
-- hours of the day Juniper is not in town.
--
--   _G.GetDailyHarvestBonus(flowerId)   extra fraction a harvest pays today
--   _G.GetDailyGardenState(player)      what the card and the pill draw
--   _G.PushDailyGarden(player)          resend the pill after the cat changes

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local DailyGardenConfig = require(ServerStorage:WaitForChild("DailyGardenConfig"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
-- A cue is polish, so a missing module must never take a system down with it.
-- A bare WaitForChild here would block this whole script for ever if only the
-- scripts were synced and ServerStorage was not.
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }
if not cuesModule then
	warn("[DailyGarden] ServerStorage.WorldCues is missing, so its cues are off")
end
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local PATCH_NAME = "WildflowerPatch"
local BLOOM_HEIGHT = 2.1        -- Studs tall, a touch shorter than a grown plot flower

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetDailyGarden = remote("GetDailyGarden", "RemoteFunction")
local GatherWildflowers = remote("GatherWildflowers", "RemoteFunction")
local DailyGardenUpdate = remote("DailyGardenUpdate", "RemoteEvent")

------------------------------------------------------------------------
-- Reading
------------------------------------------------------------------------

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	return DailyGardenConfig.State(data)
end

_G.GetDailyGardenState = stateFor

-- Called by FlowerGrowthEngine on every harvest, so it has to be cheap and it
-- has to never error. Nothing about it depends on the player.
_G.GetDailyHarvestBonus = function(flowerId)
	local ok, bonus = pcall(DailyGardenConfig.HarvestBonusFor, flowerId)
	if ok and type(bonus) == "number" then
		return bonus
	end
	return 0
end

GetDailyGarden.OnServerInvoke = function(player)
	return stateFor(player)
end

local function push(player)
	local state = stateFor(player)
	if state then
		DailyGardenUpdate:FireClient(player, state)
	end
end

-- CatSpawner calls this when the cat passing through today arrives or decides
-- to stay, so the pill does not go on advertising a cat the player has won
_G.PushDailyGarden = push

------------------------------------------------------------------------
-- The patch in the world
------------------------------------------------------------------------

local function groundY(lot)
	local primary = lot.PrimaryPart
	if primary then
		return primary.Position.Y + primary.Size.Y / 2
	end
	local ground = lot:FindFirstChild("Ground") or lot:FindFirstChild("Lawn")
	if ground and ground:IsA("BasePart") then
		return ground.Position.Y + ground.Size.Y / 2
	end
	return 0.2
end

local function piece(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Locked = true
	part.Parent = parent
	return part
end

-- The generated mesh for the species, standing on the grass. Falls back to a
-- simple bloom of parts so the patch is never missing, which matters because
-- the patch is the thing the player is meant to notice.
local function bloom(parent, species, base)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = species.meshName
		and ((assets and assets:FindFirstChild(species.meshName))
			or ServerStorage:FindFirstChild(species.meshName))

	if template and template:IsA("Model") then
		local clone = template:Clone()
		clone.Name = "WildBloom"
		for _, item in ipairs(clone:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanQuery = false
				item.CanTouch = false
				item.Locked = true
			elseif item:IsA("Script") or item:IsA("LocalScript") then
				item:Destroy()
			end
		end
		local size = clone:GetExtentsSize()
		if size.Y > 0.01 then
			clone:ScaleTo(clone:GetScale() * BLOOM_HEIGHT / size.Y)
		end
		clone:PivotTo(base)
		local boxCFrame, boxSize = clone:GetBoundingBox()
		clone:PivotTo(clone:GetPivot()
			+ (base.Position + Vector3.new(0, boxSize.Y / 2, 0) - boxCFrame.Position))
		clone.Parent = parent
		return
	end

	local stem = Color3.fromRGB(110, 170, 110)
	local petal = species.color or Color3.fromRGB(255, 200, 220)
	local center = species.secondaryColor or Color3.fromRGB(255, 240, 200)
	piece(parent, "Stem", Vector3.new(0.14, BLOOM_HEIGHT, 0.14),
		base * CFrame.new(0, BLOOM_HEIGHT / 2, 0), stem, Enum.Material.Grass)
	local top = base * CFrame.new(0, BLOOM_HEIGHT, 0)
	for index = 0, 4 do
		local angle = math.rad(index * 72)
		piece(parent, "Petal", Vector3.new(0.7, 0.7, 0.7),
			top * CFrame.new(math.cos(angle) * 0.45, 0, math.sin(angle) * 0.45),
			petal, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	piece(parent, "Center", Vector3.new(0.55, 0.55, 0.55), top * CFrame.new(0, 0.12, 0),
		center, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end

-- Declared here and filled in below, where the rewards live. The prompt and
-- the remote both go through it, so both are rate limited and both are
-- checked against the server's own clock.
local doGather

local function gatherPatch(lot, player)
	if lot:GetAttribute("OwnerUserId") ~= player.UserId then
		if _G.Notify then
			_G.Notify(player, {
				type = "Info", title = "Not your gate",
				message = "These came up in somebody else's garden.", priority = "Normal",
			})
		end
		return
	end
	local result = doGather(player)
	if result and result.success and _G.Notify then
		_G.Notify(player, {
			type = "Success", title = result.granted.name .. " gathered",
			message = result.message, priority = "Normal",
		})
	elseif result and result.message and _G.Notify then
		_G.Notify(player, {
			type = "Info", title = "Nothing to gather", message = result.message, priority = "Normal",
		})
	end
end

-- Builds today's patch on a lot, or clears it when today's is already
-- gathered. Called on claim, on gathering, and once a day at the rollover.
local function refreshPatch(lot)
	local existing = lot:FindFirstChild(PATCH_NAME)
	if existing then
		existing:Destroy()
	end

	local owner = _G.GetLotOwner and _G.GetLotOwner(lot)
	if not owner then
		return
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(owner)
	if not data or not DailyGardenConfig.IsWaiting(data) then
		return
	end
	local species = DailyGardenConfig.Species()
	if not species then
		return
	end

	local lotIndex = lot:GetAttribute("LotIndex")
	if not lotIndex then
		return
	end
	local base = WorldConfig.GetLotCFrame(lotIndex)
	local center = DailyGardenConfig.PatchCenter
	local y = groundY(lot)

	local patch = Instance.new("Model")
	patch.Name = PATCH_NAME

	-- Blooms in a small ring with the biggest in the middle, so it reads as a
	-- patch that came up by itself rather than a planted row
	local count = math.max(1, DailyGardenConfig.PatchBlooms)
	local radius = DailyGardenConfig.PatchRadius
	for index = 1, count do
		local offset = Vector3.new(0, 0, 0)
		if index > 1 then
			local angle = (index - 2) / math.max(1, count - 1) * math.pi * 2
			offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius * 0.7)
		end
		local spot = base * CFrame.new(center.X + offset.X, 0, center.Z + offset.Z)
		bloom(patch, species, CFrame.new(spot.X, y, spot.Z))
	end

	-- A disc of longer grass under them, so the patch has an edge. A cylinder
	-- lies along its X axis, so it is turned on its side to sit flat.
	--
	-- Kept close to the blooms and in a muted green. The first attempt was a
	-- wider, brighter disc, and against the lot's own lawn it read as a plate
	-- rather than as grass that had been left to grow. Interior and ground
	-- colours draw about twice as light in game as their numbers suggest.
	local ringCenter = base * CFrame.new(center.X, 0, center.Z)
	piece(patch, "WildGrass", Vector3.new(0.16, radius * 2.2, radius * 2.0),
		CFrame.new(ringCenter.X, y + 0.08, ringCenter.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(104, 152, 98), Enum.Material.Grass, Enum.PartType.Cylinder)

	local spot = Instance.new("Part")
	spot.Name = "GatherSpot"
	spot.Size = Vector3.new(1, 1, 1)
	spot.CFrame = CFrame.new(ringCenter.X, y + 1.6, ringCenter.Z)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Locked = true
	spot.Parent = patch

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GatherPrompt"
	prompt.ObjectText = "Wild " .. species.name
	prompt.ActionText = "Gather"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		gatherPatch(lot, player)
	end)

	patch.PrimaryPart = spot
	patch.Parent = lot
end

local function refreshFor(player)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if lot then
		refreshPatch(lot)
	end
end

------------------------------------------------------------------------
-- Gathering
------------------------------------------------------------------------

function doGather(player)
	if _G.RateCheck and _G.RateCheck(player, "GatherWildflowers") == false then
		return { success = false, message = "One moment." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end

	local granted, reason = DailyGardenConfig.Gather(data)
	if not granted then
		local message = "Today's wildflowers are already gathered. More will come up tomorrow."
		if reason ~= "gathered" then
			message = "There is nothing by the gate just now."
		end
		return { success = false, message = message, state = DailyGardenConfig.State(data) }
	end

	-- The save moved on before anything is handed over, so a failure part way
	-- through cannot pay the same day twice
	if granted.petals and granted.petals > 0 then
		_G.PlayerData.AddCurrency(player, "petals", granted.petals)
	end
	for _ = 1, math.max(0, granted.seeds or 0) do
		_G.PlayerData.AddItem(player, "seeds", granted.seedId)
	end

	local parts = {}
	if (granted.seeds or 0) > 0 then
		table.insert(parts, (granted.seeds > 1 and (granted.seeds .. " seeds") or "a seed")
			.. " of " .. granted.name)
	end
	if (granted.petals or 0) > 0 then
		table.insert(parts, granted.petals .. " Petals")
	end
	local message = #parts > 0 and ("You picked up " .. table.concat(parts, " and ") .. ".")
		or "Gathered."

	if _G.QuestProgress then
		_G.QuestProgress(player, "CollectPetals", granted.petals or 0, {})
	end
	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "totalPetalsEarned", granted.petals or 0)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("WildflowersGathered", player, {
			species = granted.id,
			rarity = granted.rarity,
			petals = granted.petals,
		})
	end

	-- Petals scattering and a rustle of leaves, in the species' own colour,
	-- read off the patch while it is still standing. Taken before refreshFor,
	-- which is what pulls the patch out of the lot.
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	local patch = lot and lot:FindFirstChild(PATCH_NAME)
	local spot = patch and patch.PrimaryPart
	if lot and spot then
		local species = DailyGardenConfig.Species()
		pcall(WorldCues.Play, "wildflowersGathered", {
			parent = lot,
			at = spot.Position,
			color = species and species.color,
		})
	end

	refreshFor(player)
	local state = DailyGardenConfig.State(data)
	task.defer(push, player)

	return { success = true, granted = granted, message = message, state = state }
end

GatherWildflowers.OnServerInvoke = doGather

------------------------------------------------------------------------
-- Joining, and the turn of the day
------------------------------------------------------------------------

local function onPlayerAdded(player)
	local waited = 0
	while waited < 25 do
		if _G.PlayerData and _G.PlayerData.GetData(player) and _G.GetPlayerLot
			and _G.GetPlayerLot(player)
		then
			break
		end
		task.wait(0.25)
		waited = waited + 0.25
	end
	if not player.Parent then
		return
	end
	refreshFor(player)
	push(player)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

------------------------------------------------------------------------
-- The same cat, out on the street
--
-- One body for the whole server, standing on the pavement along from the
-- pitch. GardenCatRenderer builds it and answers its prompt; the only thing
-- that belongs here is which species it is and when that changes, which is
-- the one question this script already knows the answer to.
--
-- It is put out whether or not anybody owns the species, because the street
-- belongs to everyone in the server and a body that came and went with one
-- player's collection would blink in and out for everybody else. A player who
-- has nothing left to win off it still gets to pet it.
------------------------------------------------------------------------

local function placeStreetCat()
	if not _G.PlaceStreetCat then
		return
	end
	local species = DailyGardenConfig.CatSpecies()
	local catData = species and CatDatabase.GetById(species.id)
	if not catData then
		if _G.ClearStreetCat then
			_G.ClearStreetCat()
		end
		return
	end
	_G.PlaceStreetCat(catData, DailyGardenConfig.StreetCatSpot, DailyGardenConfig.StreetCatReach)
end

-- Midnight comes round while people are still playing, and a new species with
-- it. Checked once a minute rather than slept until, so a server that has
-- been up for days still lands on the right day.
task.spawn(function()
	local day = DailyGardenConfig.DayNumber()
	while true do
		task.wait(60)
		local now = DailyGardenConfig.DayNumber()
		if now ~= day then
			day = now
			pcall(placeStreetCat)
			for _, player in ipairs(Players:GetPlayers()) do
				refreshFor(player)
				push(player)
			end
		end
	end
end)

-- The renderer and the assets both load on their own schedule, so give them a
-- moment rather than racing them on an empty server
task.spawn(function()
	local waited = 0
	while waited < 20 and not _G.PlaceStreetCat do
		task.wait(0.5)
		waited = waited + 0.5
	end
	local ok, err = pcall(placeStreetCat)
	if not ok then
		warn("[DailyGarden] street cat: " .. tostring(err))
	end
end)

task.spawn(function()
	local world = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
	local lots = world and world:WaitForChild("GardenLots", 30)
	if not lots then
		return
	end
	-- A lot changes hands when a player joins or leaves, and the patch belongs
	-- to whoever holds it now
	for _, lot in ipairs(lots:GetChildren()) do
		if lot:IsA("Model") and lot:GetAttribute("LotIndex") then
			lot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
				refreshPatch(lot)
			end)
		end
	end
end)

print("[DailyGarden] Ready")
