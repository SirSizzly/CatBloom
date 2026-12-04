-- ButterflySpawner.server.lua (ServerScriptService)
-- Butterflies are attracted by specific flower combinations, weather, and seasons.
-- One lands on a grown flower in the player's garden and waits. The player
-- walks up, readies the net, and swings when the ring on screen closes on it.
-- Rarer species need more clean swings and give a tighter band. A miss sends
-- it a few studs off; a second miss and it leaves.
--
-- The server runs the clock. Every round is started here, the band and the
-- period are decided here, and the client only ever says when it tapped.
-- The maths is in ServerStorage/ButterflyCatchConfig.lua. Purely collectible
-- (museum/trading). Integrates with: Quests, Achievements, Collection, Tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))
local ExpConfig = require(ServerStorage:WaitForChild("ExpConfig"))
local RarityConfig = require(ServerStorage:WaitForChild("RarityConfig"))
local CatchConfig = require(ServerStorage:WaitForChild("ButterflyCatchConfig"))
local SitRewardConfig = require(ServerStorage:WaitForChild("SitRewardConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
-- Cues are polish. A missing module turns them off rather than stopping catches.
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }
if not cuesModule then
	warn("[ButterflySpawner] ServerStorage.WorldCues is missing, so its cues are off")
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ButterflySpawnedRemote = Remotes:WaitForChild("ButterflySpawned")
local AttemptCatchRemote = Remotes:WaitForChild("AttemptCatch")
local ButterflyCaughtRemote = Remotes:WaitForChild("ButterflyCaught")
local ButterflyCatchFailedRemote = Remotes:WaitForChild("ButterflyCatchFailed")
local GetButterfliesRemote = Remotes:WaitForChild("GetButterflies")
local ReadyRemote = Remotes:WaitForChild("ButterflyReady")
local SwingRemote = Remotes:WaitForChild("ButterflySwing")
local SwingResultRemote = Remotes:WaitForChild("ButterflySwingResult")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local BUTTERFLY_CHECK_INTERVAL = 90   -- Check for spawn every 90 seconds
local SPAWN_BASE_CHANCE = 0.35        -- 35% base chance per check
local MAX_ACTIVE_BUTTERFLIES = 3      -- Max butterflies visible at once per player
local DESPAWN_TIME = 30               -- Butterfly leaves after 30 seconds if not caught

------------------------------------------------------------------------
-- Per-player butterfly state
------------------------------------------------------------------------

-- activeButterflies[userId] = { { instanceId, species, spawnedAt, catchWindow, caught } }
local activeButterflies = {}

------------------------------------------------------------------------
-- Determine which butterflies can spawn based on garden and conditions
------------------------------------------------------------------------

local function getSpawnableButterflies(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.garden or not data.garden.plots then
		return {}
	end

	-- Collect active flower IDs
	local activeFlowers = {}
	for _, plot in pairs(data.garden.plots) do
		if plot.flowerId then
			activeFlowers[plot.flowerId] = true
		end
	end

	-- Current conditions
	local currentWeather = _G.GetWeather and _G.GetWeather() or "Sunny"
	local currentSeason = _G.GetSeason and _G.GetSeason() or "Spring"
	local currentTimeOfDay = _G.GetTimeOfDay and _G.GetTimeOfDay() or "Day"

	local spawnable = {}
	local allButterflies = ButterflyDatabase.GetAll()

	for _, bfData in ipairs(allButterflies) do
		-- Check if attracted by any active flower
		local flowerMatch = false
		for _, attractFlower in ipairs(bfData.attractedByFlowers or {}) do
			if activeFlowers[attractFlower] then
				flowerMatch = true
				break
			end
		end

		if flowerMatch then
			-- Check weather condition
			local weatherOk = true
			if bfData.weatherCondition and bfData.weatherCondition ~= currentWeather then
				weatherOk = false
			end

			-- Check season condition
			local seasonOk = true
			if bfData.seasonCondition and bfData.seasonCondition ~= currentSeason then
				seasonOk = false
			end

			-- Check time of day condition (night moths and similar)
			local timeOk = true
			if bfData.timeCondition and bfData.timeCondition ~= currentTimeOfDay then
				timeOk = false
			end

			if weatherOk and seasonOk and timeOk then
				table.insert(spawnable, bfData)
			end
		end
	end

	return spawnable
end

------------------------------------------------------------------------
-- Where a butterfly rests
------------------------------------------------------------------------

-- The top of the flower on a plot, read off the view the renderer drew, so
-- a tall bloom and a short one both get the butterfly on the petals
local function flowerTop(plotPart)
	local view = plotPart:FindFirstChild("FlowerView")
	if view and view:IsA("Model") then
		local box, size = view:GetBoundingBox()
		return Vector3.new(plotPart.Position.X, box.Position.Y + size.Y / 2 + 0.35, plotPart.Position.Z)
	end
	return plotPart.Position + Vector3.new(0, plotPart.Size.Y / 2 + 1.2, 0)
end

-- A spot for a butterfly to land on this player's lot: a grown flower first,
-- the grass by the hedge otherwise. `avoid` is the spot it is leaving, so a
-- flit always goes somewhere else.
local function restingSpot(player, avoid)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return nil
	end
	local plots = lot:FindFirstChild("Plots")
	local options = {}
	for _, plotPart in ipairs(plots and plots:GetChildren() or {}) do
		local stage = plotPart:GetAttribute("Stage")
		if plotPart:IsA("BasePart") and (stage == "Blooming" or stage == "Harvestable") then
			local top = flowerTop(plotPart)
			if not avoid or (top - avoid).Magnitude >= 2 then
				table.insert(options, top)
			end
		end
	end
	if avoid and #options > 0 then
		-- Prefer a flower within flitting distance, so it stays near the player
		local near = {}
		for _, spot in ipairs(options) do
			local d = (spot - avoid).Magnitude
			if d >= CatchConfig.FLIT_MIN - 1 and d <= CatchConfig.FLIT_MAX + 3 then
				table.insert(near, spot)
			end
		end
		if #near > 0 then
			options = near
		end
	end
	if #options > 0 then
		return options[math.random(#options)]
	end
	-- Nothing in bloom: the grass inside the garden
	local lotIndex = lot:GetAttribute("LotIndex")
	if not lotIndex then
		return nil
	end
	local base = WorldConfig.GetLotCFrame(lotIndex)
	local maxPlots = _G.GetMaxPlots and _G.GetMaxPlots(player) or WorldConfig.Lot.BasePlots
	local backZ = WorldConfig.GetGardenBackZ(maxPlots) - 1.5
	if avoid then
		local angle = math.random() * math.pi * 2
		local reach = CatchConfig.FLIT_MIN + math.random() * (CatchConfig.FLIT_MAX - CatchConfig.FLIT_MIN)
		local flat = avoid + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
		-- Keep it inside the garden
		local localPos = base:PointToObjectSpace(flat)
		local half = WorldConfig.Lot.Width / 2 - 4
		localPos = Vector3.new(math.clamp(localPos.X, -half, half), 1.6, math.clamp(localPos.Z, 21.5, math.max(backZ, 23)))
		return base:PointToWorldSpace(localPos)
	end
	local x = (math.random() * 2 - 1) * (WorldConfig.Lot.Width / 2 - 4)
	local z = 21.5 + math.random() * math.max(backZ - 21.5, 2)
	return (base * CFrame.new(x, 1.6, z)).Position
end

------------------------------------------------------------------------
-- The net in the player's hand
------------------------------------------------------------------------

local function removeNet(player)
	local character = player.Character
	local net = character and character:FindFirstChild("ButterflyNet")
	if net then
		net:Destroy()
	end
end

local function giveNet(player)
	local character = player.Character
	if not character or character:FindFirstChild("ButterflyNet") then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand then
		return
	end
	local net = Instance.new("Model")
	net.Name = "ButterflyNet"
	local function piece(name, size, color, material, transparency)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material
		p.Transparency = transparency or 0
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Parent = net
		return p
	end
	local handle = piece("Handle", Vector3.new(0.22, 2.6, 0.22), Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
	handle.Shape = Enum.PartType.Cylinder
	handle.Size = Vector3.new(2.6, 0.22, 0.22)
	local hoop = piece("Hoop", Vector3.new(0.08, 1.9, 1.9), Color3.fromRGB(222, 196, 150), Enum.Material.Wood)
	hoop.Shape = Enum.PartType.Cylinder
	local mesh = piece("Mesh", Vector3.new(0.06, 1.7, 1.7), Color3.fromRGB(240, 244, 236), Enum.Material.SmoothPlastic, 0.45)
	mesh.Shape = Enum.PartType.Cylinder
	local bag = piece("Bag", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(240, 244, 236), Enum.Material.SmoothPlastic, 0.55)
	bag.Shape = Enum.PartType.Ball
	net.PrimaryPart = handle
	-- The handle runs out of the hand along the fingers, hoop at the far end
	hoop.CFrame = handle.CFrame * CFrame.new(1.3 + 0.95, 0, 0) * CFrame.Angles(0, 0, 0)
	mesh.CFrame = hoop.CFrame
	bag.CFrame = hoop.CFrame * CFrame.new(0.45, 0, 0)
	for _, part in ipairs({ hoop, mesh, bag }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = part
	end
	local grip = Instance.new("Weld")
	grip.Name = "Grip"
	grip.Part0 = hand
	grip.Part1 = handle
	-- Held out and down a little, hoop forward, the way a net is carried
	grip.C0 = CFrame.new(0, -0.9, 0) * CFrame.Angles(math.rad(-20), 0, math.rad(-90)) * CFrame.new(1.1, 0, 0)
	grip.Parent = handle
	net.Parent = character
end

------------------------------------------------------------------------
-- Rounds, swings and misses
------------------------------------------------------------------------

local function findInstance(userId, instanceId)
	local list = activeButterflies[userId]
	if not list then
		return nil
	end
	for i, bf in ipairs(list) do
		if bf.instanceId == instanceId then
			return bf, i, list
		end
	end
	return nil
end

local function dropInstance(userId, instanceId)
	local _, index, list = findInstance(userId, instanceId)
	if index then
		table.remove(list, index)
	end
end

-- The team's luck, read the same way the live bonuses are, so the band a
-- player gets is the luck they can see in My cats
local function teamLuck(player)
	local bonuses = _G.GetCatBonuses and _G.GetCatBonuses(player)
	return bonuses and tonumber(bonuses.luck) or 0
end

-- A miss or a timed out round: it flits, or it leaves
local function missSwing(player, bfInstance, reason)
	bfInstance.round = nil
	bfInstance.misses = bfInstance.misses + 1
	if bfInstance.misses >= CatchConfig.MAX_MISSES then
		bfInstance.expired = true
		dropInstance(player.UserId, bfInstance.instanceId)
		removeNet(player)
		ButterflyCatchFailedRemote:FireClient(player, {
			instanceId = bfInstance.instanceId,
			reason = reason or "It flew away.",
		})
		return
	end
	local from = bfInstance.position
	bfInstance.position = restingSpot(player, from) or from
	pcall(WorldCues.Play, "butterflyMiss", { to = player, parent = Workspace, at = from, color = bfInstance.wingColor })
	SwingResultRemote:FireClient(player, {
		instanceId = bfInstance.instanceId,
		clean = false,
		misses = bfInstance.misses,
		missesLeft = CatchConfig.MAX_MISSES - bfInstance.misses,
		swingsDone = bfInstance.swingsDone,
		swingsNeeded = bfInstance.swingsNeeded,
		position = bfInstance.position,
	})
end

------------------------------------------------------------------------
-- Spawn a butterfly for a player
------------------------------------------------------------------------

local function spawnButterfly(player, bfData)
	local userId = player.UserId
	if not activeButterflies[userId] then
		activeButterflies[userId] = {}
	end

	if #activeButterflies[userId] >= MAX_ACTIVE_BUTTERFLIES then
		return nil
	end

	local instance = {
		instanceId = "bf_" .. tostring(os.time()) .. "_" .. tostring(math.random(10000, 99999)),
		species = bfData.id,
		name = bfData.name,
		rarity = bfData.rarity,
		catchWindow = bfData.catchDifficulty or 3,
		spawnedAt = os.time(),
		caught = false,
		expired = false,
	}

	table.insert(activeButterflies[userId], instance)

	-- The butterfly lands on a grown flower in the player's own garden, or on
	-- the grass just inside the hedge when nothing is in bloom
	local position = restingSpot(player, nil)
	if not position and player.Character then
		position = player.Character:GetPivot().Position + Vector3.new(0, 2, 0)
	end
	instance.swingsNeeded = CatchConfig.Swings(bfData.rarity)
	instance.swingsDone = 0
	instance.misses = 0
	instance.round = nil
	instance.catchDifficulty = bfData.catchDifficulty or 3
	instance.wingColor = bfData.wingColor
	instance.position = position

	-- Notify client
	ButterflySpawnedRemote:FireClient(player, {
		instanceId = instance.instanceId,
		position = position,
		name = bfData.name,
		species = bfData.id,
		rarity = bfData.rarity,
		wingColor = bfData.wingColor,
		wingPattern = bfData.wingPattern,
		catchWindow = instance.catchWindow,
		despawnTime = DESPAWN_TIME,
		swingsNeeded = instance.swingsNeeded,
		approach = CatchConfig.APPROACH,
	})

	-- Auto-despawn after timeout
	task.delay(DESPAWN_TIME, function()
		if not instance.caught and not instance.expired then
			instance.expired = true
			instance.round = nil
			removeNet(player)
			-- Remove from active list
			local list = activeButterflies[userId]
			if list then
				for i, bf in ipairs(list) do
					if bf.instanceId == instance.instanceId then
						table.remove(list, i)
						break
					end
				end
			end
		end
	end)

	return instance
end

------------------------------------------------------------------------
-- The catch itself: rewards, discovery, quests, achievements
------------------------------------------------------------------------

local function completeCatch(player, bfInstance)
	bfInstance.caught = true
	bfInstance.round = nil
	dropInstance(player.UserId, bfInstance.instanceId)
	removeNet(player)
	pcall(WorldCues.Play, "butterflyCaught", { to = player, parent = Workspace, at = bfInstance.position, color = bfInstance.wingColor })

	-- Get butterfly data
	local bfData = ButterflyDatabase.GetById(bfInstance.species)

	-- Add to inventory
	if _G.PlayerData then
		_G.PlayerData.AddItem(player, "butterflies", {
			id = bfInstance.species,
			name = bfInstance.name,
			rarity = bfInstance.rarity,
			caughtAt = os.time(),
		})
	end

	-- Check for new discovery
	local isNewDiscovery = _G.PlayerData and _G.PlayerData.AddDiscovery(player, "Butterflies", bfInstance.species)
	-- Garden exp for the catch, by rarity, with a lump for a first of its kind
	if _G.AddGardenExp then
		_G.AddGardenExp(player, ExpConfig.ForCatch(bfInstance.rarity) + (isNewDiscovery and ExpConfig.Discovery or 0), "catch")
	end

	-- Notify systems
	if _G.QuestProgress then
		_G.QuestProgress(player, "CatchButterflies", 1, { rarity = bfInstance.rarity })
	end

	if _G.AchievementCheck then
		_G.AchievementCheck.Increment(player, "butterfliesCaught", 1)
		if isNewDiscovery then
			_G.AchievementCheck.Snapshot(player, "uniqueButterfliesDiscovered",
				_G.PlayerData.GetDiscoveryCount(player, "Butterflies"))
		end
		-- Rarity-specific
		local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
		if (rarityOrder[bfInstance.rarity] or 0) >= 3 then
			_G.AchievementCheck.Increment(player, "rareButterfliesCaught", 1)
		end
		if bfInstance.rarity == "Mythic" then
			_G.AchievementCheck.Event(player, "mythicButterflyCaught")
		end
	end

	if _G.TutorialAction then
		_G.TutorialAction(player, "caught_butterfly")
	end

	-- Notify client
	ButterflyCaughtRemote:FireClient(player, {
		instanceId = bfInstance.instanceId,
		name = bfInstance.name,
		species = bfInstance.species,
		rarity = bfInstance.rarity,
		wingColor = bfInstance.wingColor,
		isNewDiscovery = isNewDiscovery,
		swingsNeeded = bfInstance.swingsNeeded,
	})
end

------------------------------------------------------------------------
-- Ready the net: one swing round starts
------------------------------------------------------------------------

ReadyRemote.OnServerInvoke = function(player, instanceId)
	if type(instanceId) ~= "string" then
		return { ok = false, reason = "No butterfly." }
	end
	if _G.RateCheck and not _G.RateCheck(player, "ButterflyReady") then
		return { ok = false, reason = "Steady." }
	end
	local bfInstance = findInstance(player.UserId, instanceId)
	if not bfInstance or bfInstance.caught or bfInstance.expired then
		return { ok = false, reason = "The butterfly has already left." }
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not bfInstance.position then
		return { ok = false, reason = "Not yet." }
	end
	local flat = Vector3.new(root.Position.X - bfInstance.position.X, 0, root.Position.Z - bfInstance.position.Z)
	if flat.Magnitude > CatchConfig.APPROACH + 2.5 then
		return { ok = false, reason = "Get a little closer." }
	end
	-- A round already open keeps its clock; the client may have asked twice
	local now = os.clock()
	if bfInstance.round and now - bfInstance.round.startedAt < bfInstance.round.period + CatchConfig.TOLERANCE then
		local r = bfInstance.round
		return { ok = true, instanceId = instanceId, period = r.period, hitAt = r.hitAt, band = r.band,
			elapsed = now - r.startedAt, swingsDone = bfInstance.swingsDone, swingsNeeded = bfInstance.swingsNeeded,
			position = bfInstance.position }
	end
	local round = {
		startedAt = now,
		period = CatchConfig.PERIOD,
		hitAt = CatchConfig.HitAt(CatchConfig.PERIOD),
		-- The Butterfly Net upgrade widens the band on top of cat luck. The
			-- server works it out, the same as everything else about the round.
			band = CatchConfig.Band(bfInstance.catchDifficulty, teamLuck(player),
				_G.GetToolValue and _G.GetToolValue(player, "net") or 1),
	}
	bfInstance.round = round
	giveNet(player)
	-- No tap by the end of the period is a miss, decided here, not on the client
	task.delay(round.period + CatchConfig.TOLERANCE + 0.1, function()
		if bfInstance.round == round and not bfInstance.caught and not bfInstance.expired then
			missSwing(player, bfInstance, "Too slow! The butterfly flew away.")
		end
	end)
	return { ok = true, instanceId = instanceId, period = round.period, hitAt = round.hitAt, band = round.band,
		elapsed = 0, swingsDone = bfInstance.swingsDone, swingsNeeded = bfInstance.swingsNeeded,
		position = bfInstance.position }
end

------------------------------------------------------------------------
-- The swing: the client says when it tapped, the server says what happened
------------------------------------------------------------------------

SwingRemote.OnServerEvent:Connect(function(player, instanceId, tapAt)
	if type(instanceId) ~= "string" then
		return
	end
	if _G.RateCheck and not _G.RateCheck(player, "ButterflySwing") then
		return
	end
	local bfInstance = findInstance(player.UserId, instanceId)
	if not bfInstance or bfInstance.caught or bfInstance.expired then
		ButterflyCatchFailedRemote:FireClient(player, { instanceId = instanceId, reason = "The butterfly already flew away." })
		return
	end
	local round = bfInstance.round
	if not round then
		return
	end
	local verdict = CatchConfig.Judge(os.clock() - round.startedAt, tapAt, round.period, round.band, CatchConfig.TOLERANCE)
	if verdict == "future" or verdict == "stale" then
		-- A timestamp the clock cannot have produced. Counted as a miss and
		-- logged, so a client sending them on purpose gets nowhere.
		if _G.LogAnalytics then
			pcall(_G.LogAnalytics, "ButterflySwingRefused", player, { species = bfInstance.species, verdict = verdict })
		end
		missSwing(player, bfInstance)
		return
	end
	if verdict ~= "clean" then
		missSwing(player, bfInstance)
		return
	end
	bfInstance.round = nil
	bfInstance.swingsDone = bfInstance.swingsDone + 1
	if bfInstance.swingsDone >= bfInstance.swingsNeeded then
		completeCatch(player, bfInstance)
		return
	end
	-- Clean, but it needs more: it flits to the next flower
	local from = bfInstance.position
	bfInstance.position = restingSpot(player, from) or from
	pcall(WorldCues.Play, "butterflySwing", { to = player, parent = Workspace, at = from, color = bfInstance.wingColor,
		pitch = 1 + 0.18 * bfInstance.swingsDone })
	SwingResultRemote:FireClient(player, {
		instanceId = bfInstance.instanceId,
		clean = true,
		swingsDone = bfInstance.swingsDone,
		swingsNeeded = bfInstance.swingsNeeded,
		misses = bfInstance.misses,
		missesLeft = CatchConfig.MAX_MISSES - bfInstance.misses,
		position = bfInstance.position,
	})
end)

-- The old one tap catch. Kept only so an out of date client gets an answer
-- rather than silence; it never catches anything.
AttemptCatchRemote.OnServerEvent:Connect(function(player, instanceId)
	if type(instanceId) == "string" then
		ButterflyCatchFailedRemote:FireClient(player, { instanceId = instanceId, reason = "Ready the net first." })
	end
end)

------------------------------------------------------------------------
-- Butterfly spawn check loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(BUTTERFLY_CHECK_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do
			local userId = player.UserId
			local active = activeButterflies[userId] or {}

			if #active < MAX_ACTIVE_BUTTERFLIES then
				local spawnable = getSpawnableButterflies(player)
				if #spawnable > 0 then
					local rebirthMult = _G.PlayerData and _G.PlayerData.GetRebirthMultipliers(player) or {}
					local luckMult = rebirthMult.luck or 1
					local chance = SPAWN_BASE_CHANCE * luckMult * (_G.ServerBoost and _G.ServerBoost("butterflies") or 1)

					if math.random() <= chance then
						-- Weighted random by rarity. Somebody sitting by the
						-- water tilts the roll toward the rare tail: the
						-- weights are flattened rather than multiplied, so the
						-- lift is bounded whatever the weights happen to be.
						local byWater = _G.SitByWater and _G.SitByWater(player) or false
						local function weightOf(bf)
							local rarityData = RarityConfig.GetByName and RarityConfig.GetByName(bf.rarity)
							return SitRewardConfig.TiltWeight(rarityData and rarityData.weight or 10, byWater)
						end

						local totalWeight = 0
						for _, bf in ipairs(spawnable) do
							totalWeight = totalWeight + weightOf(bf)
						end

						local roll = math.random() * totalWeight
						local cumulative = 0
						for _, bf in ipairs(spawnable) do
							cumulative = cumulative + weightOf(bf)
							if roll <= cumulative then
								spawnButterfly(player, bf)
								break
							end
						end
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Client requesting butterfly collection
------------------------------------------------------------------------

GetButterfliesRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.inventory then
		return {}
	end
	return data.inventory.butterflies or {}
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	activeButterflies[player.UserId] = {}
end)

Players.PlayerRemoving:Connect(function(player)
	activeButterflies[player.UserId] = nil
end)

print("[ButterflySpawner] Butterfly system initialized")

-- Where one of this player's butterflies is sitting, if any is.
--
-- A butterfly has no model on the server: it is a position in a table and the
-- client draws it. So anything on the server that wants to point at one, the
-- fairy for instance, has to ask here.
_G.ButterflyResting = function(player)
	local list = player and activeButterflies[player.UserId]
	if not list then
		return nil
	end
	for _, instance in ipairs(list) do
		if instance.position and not instance.caught and not instance.expired then
			return instance.position, instance.name, instance.rarity
		end
	end
	return nil
end

-- Hook for AdminSystem (server only)
_G.AdminSpawnButterfly = function(player, butterflyId)
	local bfData = ButterflyDatabase.GetById(butterflyId)
	if bfData then
		return spawnButterfly(player, bfData)
	end
	return nil
end
