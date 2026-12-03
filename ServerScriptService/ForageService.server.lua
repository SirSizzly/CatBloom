-- ForageService.server.lua (ServerScriptService)
--
-- The countryside half of the daily loop. ForageConfig decides what is out
-- there; this sends it to its owner and judges a gather.
--
-- The shape of this is set by one rule: the countryside is shared ground. A
-- forage spot belongs to one player, so it cannot be a part standing in the
-- world, or everybody would see everybody else's and gathering one would be a
-- race. The same rule is why the street cat's prompt says "Say hello" and
-- carries no id.
--
-- So the server sends each player their own list and the client draws it.
-- Nothing about the drawing is trusted: when a gather comes in the server
-- works the list out again from the day and the player, checks the index is
-- really one of theirs, checks they are standing near it, and checks they have
-- not already had it today. The client could lie about every one of those and
-- be refused on all four.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ForageConfig = require(ServerStorage:WaitForChild("ForageConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name, class)
	local existing = Remotes:FindFirstChild(name)
	if existing then
		return existing
	end
	local made = Instance.new(class)
	made.Name = name
	made.Parent = Remotes
	return made
end

local GetForageSpots = remote("GetForageSpots", "RemoteFunction")
local GatherForage = remote("GatherForage", "RemoteFunction")
local ForageUpdated = remote("ForageUpdated", "RemoteEvent")

------------------------------------------------------------------------
-- The anchors
------------------------------------------------------------------------

-- Collected once. The scenery does not move, and walking 90 models on every
-- request for every player would be the most expensive thing in the game for
-- no reason.
local anchors = nil

local function collectAnchors()
	if anchors then
		return anchors
	end
	anchors = {}
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local scenery = world and world:FindFirstChild("Scenery")
	if not scenery then
		warn("[Forage] No Scenery folder, so there is nowhere to forage")
		return anchors
	end
	for _, item in ipairs(scenery:GetChildren()) do
		local position
		if item:IsA("Model") then
			local ok, box = pcall(function()
				return item:GetBoundingBox()
			end)
			position = ok and box.Position or nil
		elseif item:IsA("BasePart") then
			position = item.Position
		end
		if position then
			table.insert(anchors, { name = item.Name, position = position })
		end
	end
	return anchors
end

------------------------------------------------------------------------
-- Conditions
------------------------------------------------------------------------

local function conditions()
	local weather = "Sunny"
	local timeOfDay = "Day"
	if _G.GetWeather then
		local ok, value = pcall(_G.GetWeather)
		if ok and type(value) == "string" then
			weather = value
		elseif ok and type(value) == "table" and value.current then
			weather = value.current
		end
	end
	if _G.GetTimeOfDay then
		local ok, value = pcall(_G.GetTimeOfDay)
		if ok and type(value) == "string" then
			timeOfDay = value
		end
	end
	return weather, timeOfDay
end

------------------------------------------------------------------------
-- What a player can see
------------------------------------------------------------------------

local function spotsFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	local weather, timeOfDay = conditions()
	local now = os.time()
	local spots = ForageConfig.SpotsFor(data, collectAnchors(), now, player.UserId, weather, timeOfDay)

	local list = {}
	for _, spot in ipairs(spots) do
		table.insert(list, {
			index = spot.index,
			kindId = spot.kindId,
			name = spot.name,
			position = spot.position,
			color = spot.color,
			taken = ForageConfig.AlreadyTaken(data, spot.index, now),
		})
	end
	return { spots = list, weather = weather, timeOfDay = timeOfDay }
end

local function push(player)
	local state = spotsFor(player)
	if state then
		ForageUpdated:FireClient(player, state)
	end
end
_G.PushForage = push

GetForageSpots.OnServerInvoke = function(player)
	return spotsFor(player)
end

------------------------------------------------------------------------
-- Gathering
------------------------------------------------------------------------

GatherForage.OnServerInvoke = function(player, index)
	if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > 64 then
		return { ok = false, reason = "Nothing there." }
	end
	if _G.RateCheck and _G.RateCheck(player, "GatherForage") == false then
		return { ok = false, reason = "One moment." }
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { ok = false, reason = "Still loading." }
	end

	local now = os.time()
	local weather, timeOfDay = conditions()

	-- Work the list out again rather than trusting anything sent up. If the
	-- weather has turned since the client drew its spots, the rain pool is
	-- simply no longer in the list and the gather is refused, which is the
	-- behaviour we want and costs nothing to get right.
	local spots = ForageConfig.SpotsFor(data, collectAnchors(), now, player.UserId, weather, timeOfDay)
	local spot
	for _, candidate in ipairs(spots) do
		if candidate.index == index then
			spot = candidate
		end
	end
	if not spot then
		return { ok = false, reason = "There is nothing there now." }
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return { ok = false, reason = "Go and stand by it." }
	end
	if (root.Position - spot.position).Magnitude > ForageConfig.Reach then
		return { ok = false, reason = "You are not close enough." }
	end

	local took, why = ForageConfig.Take(data, index, now)
	if not took then
		return { ok = false, reason = why }
	end

	local reward = ForageConfig.Reward(data, spot.kindId, now, player.UserId, index, math.random)
	if not reward then
		return { ok = false, reason = "Nothing there." }
	end

	_G.PlayerData.AddCurrency(player, "petals", reward.petals)
	for _, flowerId in ipairs(reward.seeds) do
		local seedId = flowerId
		local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
		if FlowerDatabase.GetSeedId then
			seedId = FlowerDatabase.GetSeedId(flowerId)
		end
		_G.PlayerData.AddItem(player, "seeds", seedId)
	end

	if _G.QuestProgress then
		_G.QuestProgress(player, "Forage", 1, { kind = spot.kindId })
	end
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		_G.AchievementCheck.Increment(player, "forageFound", 1)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("Foraged", player, {
			kind = spot.kindId, petals = reward.petals, lucky = reward.lucky,
		})
	end
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end
	push(player)

	return {
		ok = true,
		petals = reward.petals,
		seeds = reward.seeds,
		lucky = reward.lucky,
		name = reward.name,
		found = reward.found,
	}
end

------------------------------------------------------------------------
-- Keeping it current
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	task.delay(5, function()
		if player.Parent then
			push(player)
		end
	end)
end)

-- The weather and the hour change what is out there, so everybody gets a fresh
-- list when they turn over. Checked rather than hooked, because the weather
-- system fires its own events and this only cares that something changed.
task.spawn(function()
	local lastWeather, lastTime = conditions()
	while true do
		task.wait(20)
		local weather, timeOfDay = conditions()
		if weather ~= lastWeather or timeOfDay ~= lastTime then
			lastWeather, lastTime = weather, timeOfDay
			for _, player in ipairs(Players:GetPlayers()) do
				push(player)
			end
		end
	end
end)

print("[Forage] Ready with " .. #collectAnchors() .. " places to look")
