-- HomeSystem.server.lua (ServerScriptService)
-- The player's home. Every unlocked achievement is a trophy the owner can
-- put on a display spot inside the cottage, and the home grows room by room.
--
-- Saved under data.home:
--   level     1 to HomeConfig.MaxLevel
--   trophies  { ["<slot number>"] = achievementId }
--
-- PortalSystem moves players in and out and sets their ViewingHomeOf
-- attribute. HomeController on each device draws the trophies of the home
-- that player is standing in. This script also grows the cottage on the
-- owner's lot to match their home level.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local HomeConfig = require(ReplicatedStorage:WaitForChild("HomeConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local AchievementDatabase = require(ServerStorage:WaitForChild("AchievementDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(className, name)
	local found = Remotes:FindFirstChild(name)
	if not found then
		found = Instance.new(className)
		found.Name = name
		found.Parent = Remotes
	end
	return found
end
local GetHomeState = remote("RemoteFunction", "GetHomeState")
local SetHomeTrophy = remote("RemoteFunction", "SetHomeTrophy")
local UpgradeHome = remote("RemoteFunction", "UpgradeHome")
local HomeUpdated = remote("RemoteEvent", "HomeUpdated")

local saveQueued = {}

------------------------------------------------------------------------
-- Data
------------------------------------------------------------------------

local function getHome(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	if type(data.home) ~= "table" then
		data.home = { level = 1, trophies = {} }
	end
	local home = data.home
	home.level = math.clamp(math.floor(tonumber(home.level) or 1), 1, HomeConfig.MaxLevel)
	if type(home.trophies) ~= "table" then
		home.trophies = {}
	end
	return home, data
end

local function isUnlocked(data, achievementId)
	local achievements = data.achievements
	return achievements and achievements.unlocked and achievements.unlocked[achievementId] == true
end

local function describe(achievement)
	return {
		id = achievement.id,
		title = achievement.title,
		description = achievement.description,
		category = achievement.category,
		-- Which little scene the trophy draws. The category is the fallback, so
		-- this only has to be set where an achievement wants its own.
		trophy = achievement.trophy,
		tier = achievement.tier,
		hidden = achievement.hidden == true,
	}
end

-- Tell the owner and every visitor in this home to redraw
local function announce(owner)
	for _, viewer in ipairs(Players:GetPlayers()) do
		if viewer == owner or viewer:GetAttribute("ViewingHomeOf") == owner.UserId then
			HomeUpdated:FireClient(viewer, owner.UserId)
		end
	end
end

local function saveSoon(player)
	saveQueued[player] = (saveQueued[player] or 0) + 1
	local ticket = saveQueued[player]
	task.delay(8, function()
		if saveQueued[player] == ticket and player.Parent then
			saveQueued[player] = nil
			_G.PlayerData.SaveData(player)
		end
	end)
end

------------------------------------------------------------------------
-- The cottage on the lot grows with the home
------------------------------------------------------------------------

local RAISE = 6   -- Height of the second storey

local function expansionPart(parent, name, size, cframe, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Locked = true
	for key, value in pairs(props or {}) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function setExterior(lot, level)
	local cottage = lot and lot:FindFirstChild("Cottage")
	local walls = cottage and cottage:FindFirstChild("Walls")
	if not walls then
		return
	end
	local old = cottage:FindFirstChild("HomeExpansion")
	if old then
		old:Destroy()
	end

	-- The roof and chimney lift when the second storey goes on
	local raise = level >= 2 and RAISE or 0
	for _, item in ipairs(cottage:GetChildren()) do
		if item:IsA("BasePart") and (string.sub(item.Name, 1, 4) == "Roof" or string.sub(item.Name, 1, 7) == "Chimney") then
			local base = item:GetAttribute("BaseCFrame")
			if typeof(base) ~= "CFrame" then
				base = item.CFrame
				item:SetAttribute("BaseCFrame", base)
			end
			item.CFrame = base + Vector3.new(0, raise, 0)
		end
	end
	if level <= 1 then
		return
	end

	local expansion = Instance.new("Folder")
	expansion.Name = "HomeExpansion"
	local hw, wallH, hd = walls.Size.X, walls.Size.Y, walls.Size.Z
	-- Cottage space: ground level under the middle of the house. The front is -Z.
	local hc = walls.CFrame * CFrame.new(0, -wallH / 2, 0)
	local frontZ = -hd / 2
	local beam = cottage:FindFirstChild("CornerBeam")
	local roof = cottage:FindFirstChild("RoofFront")
	local wood = beam and beam.Color or Color3.fromRGB(110, 80, 60)
	local tile = roof and roof.Color or Color3.fromRGB(200, 120, 110)
	local glow = Color3.fromRGB(255, 226, 170)
	local soft = { CanCollide = false }

	-- Level 2: a second storey
	expansionPart(expansion, "UpperWalls", Vector3.new(hw, RAISE, hd), hc * CFrame.new(0, wallH + RAISE / 2, 0), walls.Color, walls.Material)
	expansionPart(expansion, "FloorBand", Vector3.new(hw + 0.6, 0.6, hd + 0.6), hc * CFrame.new(0, wallH, 0), wood, Enum.Material.Wood, soft)
	for _, x in ipairs({ -hw / 2, hw / 2 }) do
		expansionPart(expansion, "UpperBeam", Vector3.new(0.8, RAISE, 0.8), hc * CFrame.new(x, wallH + RAISE / 2, frontZ), wood, Enum.Material.Wood, soft)
	end
	for _, x in ipairs({ -5.6, 0, 5.6 }) do
		expansionPart(expansion, "UpperWindowFrame", Vector3.new(3.2, 3.4, 0.3), hc * CFrame.new(x, wallH + 3, frontZ - 0.1), wood, Enum.Material.Wood, soft)
		expansionPart(expansion, "UpperWindow", Vector3.new(2.5, 2.7, 0.2), hc * CFrame.new(x, wallH + 3, frontZ - 0.25), glow, Enum.Material.Neon,
			{ CanCollide = false, Transparency = 0.15 })
		expansionPart(expansion, "UpperWindowBar", Vector3.new(0.2, 2.7, 0.1), hc * CFrame.new(x, wallH + 3, frontZ - 0.38), wood, Enum.Material.Wood, soft)
	end

	-- Level 3: a round turret on the front corner
	if level >= 3 then
		local tall = wallH + RAISE + 4
		local tc = hc * CFrame.new(-hw / 2 + 0.6, 0, frontZ + 0.6)
		expansionPart(expansion, "Turret", Vector3.new(tall, 5.2, 5.2), tc * CFrame.new(0, tall / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			walls.Color, walls.Material, { Shape = Enum.PartType.Cylinder })
		expansionPart(expansion, "TurretBand", Vector3.new(0.6, 5.7, 5.7), tc * CFrame.new(0, tall - 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
			wood, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		-- A pointed roof made of shrinking rings
		for ring = 0, 5 do
			local width = 6.4 - ring * 1.05
			expansionPart(expansion, "TurretRoof", Vector3.new(1.1, width, width), tc * CFrame.new(0, tall + 0.55 + ring * 1.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
				tile, Enum.Material.Slate, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		end
		expansionPart(expansion, "TurretFinial", Vector3.new(0.7, 0.7, 0.7), tc * CFrame.new(0, tall + 7.4, 0), Color3.fromRGB(240, 200, 80),
			Enum.Material.Metal, { Shape = Enum.PartType.Ball, CanCollide = false })
		for _, height in ipairs({ 6, wallH + 3.5 }) do
			expansionPart(expansion, "TurretWindow", Vector3.new(1.6, 2.4, 0.3), tc * CFrame.new(0, height, -2.55), glow, Enum.Material.Neon,
				{ CanCollide = false, Transparency = 0.15 })
		end
	end

	-- Level 4: a glass conservatory behind the house and a weathervane on top
	if level >= 4 then
		local depth, tall, wide = 3.4, 6.5, hw - 4
		local cc = hc * CFrame.new(0, 0, hd / 2 + depth / 2)
		expansionPart(expansion, "ConservatoryBase", Vector3.new(wide, 1.2, depth), cc * CFrame.new(0, 0.6, 0), Color3.fromRGB(190, 180, 170), Enum.Material.Cobblestone)
		expansionPart(expansion, "ConservatoryGlass", Vector3.new(wide - 0.4, tall - 1.2, depth - 0.3), cc * CFrame.new(0, 1.2 + (tall - 1.2) / 2, 0),
			Color3.fromRGB(200, 232, 228), Enum.Material.Glass, { Transparency = 0.55 })
		expansionPart(expansion, "ConservatoryRoof", Vector3.new(wide + 0.6, 0.4, depth + 0.5), cc * CFrame.new(0, tall + 0.2, 0), Color3.fromRGB(250, 246, 238),
			Enum.Material.SmoothPlastic, soft)
		for x = -wide / 2, wide / 2, wide / 4 do
			expansionPart(expansion, "ConservatoryPost", Vector3.new(0.35, tall - 1.2, 0.35), cc * CFrame.new(x, 1.2 + (tall - 1.2) / 2, depth / 2 - 0.1),
				Color3.fromRGB(250, 246, 238), Enum.Material.SmoothPlastic, soft)
		end
		local blooms = { Color3.fromRGB(255, 183, 197), Color3.fromRGB(200, 182, 232), Color3.fromRGB(255, 224, 130) }
		for index = 1, 5 do
			local x = -wide / 2 + index * wide / 6
			expansionPart(expansion, "ConservatoryLeaf", Vector3.new(1.5, 1.5, 1.5), cc * CFrame.new(x, 2.4, 0), Color3.fromRGB(120, 180, 120),
				Enum.Material.Grass, { Shape = Enum.PartType.Ball, CanCollide = false })
			expansionPart(expansion, "ConservatoryBloom", Vector3.new(0.9, 0.9, 0.9), cc * CFrame.new(x, 3.4, 0), blooms[index % 3 + 1],
				Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
		end
		local ridge = roof and (roof.CFrame.Position.Y + roof.Size.Y / 2) or (wallH + RAISE + 6)
		local top = hc * CFrame.new(-4, ridge - hc.Position.Y, 0)
		local gold = Color3.fromRGB(240, 200, 80)
		expansionPart(expansion, "VanePole", Vector3.new(0.2, 3, 0.2), top * CFrame.new(0, 1.3, 0), gold, Enum.Material.Metal, soft)
		expansionPart(expansion, "VaneArrow", Vector3.new(2.6, 0.2, 0.2), top * CFrame.new(0, 2.6, 0), gold, Enum.Material.Metal, soft)
		expansionPart(expansion, "VaneStar", Vector3.new(0.8, 0.8, 0.2), top * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(45)), gold, Enum.Material.Metal, soft)
	end

	expansion.Parent = cottage
end

local function refreshExterior(player)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	local home = getHome(player)
	if lot and home then
		setExterior(lot, home.level)
	end
end

------------------------------------------------------------------------
-- Remotes
------------------------------------------------------------------------

-- The home the asking player is standing in, or their own
GetHomeState.OnServerInvoke = function(player)
	local ownerId = player:GetAttribute("ViewingHomeOf") or 0
	local owner = ownerId ~= 0 and Players:GetPlayerByUserId(ownerId) or player
	local home, data = getHome(owner)
	if not home then
		return nil
	end
	local isOwner = owner == player
	local state = {
		ownerId = owner.UserId,
		ownerName = owner.DisplayName,
		isOwner = isOwner,
		level = home.level,
		slots = HomeConfig.GetSlotCount(home.level),
		trophies = {},
		totalAchievements = AchievementDatabase.GetTotalCount(),
		unlockedCount = 0,
	}
	for slotKey, achievementId in pairs(home.trophies) do
		local slotId = tonumber(slotKey)
		local achievement = AchievementDatabase.GetById(achievementId)
		if slotId and achievement and slotId <= state.slots and isUnlocked(data, achievementId) then
			state.trophies[tostring(slotId)] = describe(achievement)
		end
	end
	local unlocked = {}
	for _, achievement in ipairs(AchievementDatabase.Achievements) do
		if isUnlocked(data, achievement.id) then
			state.unlockedCount = state.unlockedCount + 1
			if isOwner then
				table.insert(unlocked, describe(achievement))
			end
		end
	end
	if isOwner then
		state.unlocked = unlocked
		state.petals = _G.PlayerData.GetCurrency(player, "petals")
	end
	return state
end

-- Put a trophy on a display spot, or pass nil to put the spot's trophy away
SetHomeTrophy.OnServerInvoke = function(player, slotId, achievementId)
	if _G.RateCheck and _G.RateCheck(player, "HomeTrophy") == false then
		return { success = false, message = "Slow down a little." }
	end
	local home, data = getHome(player)
	if not home then
		return { success = false, message = "Your home is still loading." }
	end
	if type(slotId) ~= "number" or slotId ~= math.floor(slotId) or slotId < 1 or slotId > HomeConfig.GetSlotCount(home.level) then
		return { success = false, message = "That spot is not part of your home yet." }
	end
	local slotKey = tostring(slotId)
	if achievementId == nil then
		home.trophies[slotKey] = nil
	else
		if type(achievementId) ~= "string" or not AchievementDatabase.GetById(achievementId) or not isUnlocked(data, achievementId) then
			return { success = false, message = "You have not earned that trophy yet." }
		end
		-- Each trophy exists once, so choosing it for a new spot moves it
		for otherKey, otherId in pairs(home.trophies) do
			if otherId == achievementId then
				home.trophies[otherKey] = nil
			end
		end
		home.trophies[slotKey] = achievementId
		if _G.TutorialAction then
			_G.TutorialAction(player, "placed_trophy")
		end
	end
	announce(player)
	saveSoon(player)
	return { success = true }
end

UpgradeHome.OnServerInvoke = function(player)
	local home = getHome(player)
	if not home then
		return { success = false, message = "Your home is still loading." }
	end
	local nextLevel = HomeConfig.Levels[home.level + 1]
	if not nextLevel then
		return { success = false, message = "Your home is as grand as it gets." }
	end
	if not _G.PlayerData.RemoveCurrency(player, "petals", nextLevel.cost) then
		return { success = false, message = "You need " .. nextLevel.cost .. " petals for the " .. nextLevel.name .. "." }
	end
	home.level = home.level + 1
	refreshExterior(player)
	announce(player)
	_G.PlayerData.SaveData(player)
	if _G.LogAnalytics then
		_G.LogAnalytics("HomeExpanded", player, { level = home.level, price = nextLevel.cost })
	end
	if _G.BroadcastActivity then
		_G.BroadcastActivity(player, "HomeExpanded", nextLevel.name)
	end
	return { success = true, level = home.level, message = "The " .. nextLevel.name .. " is ready. Come and see!" }
end

------------------------------------------------------------------------
-- Lots
------------------------------------------------------------------------

-- When a lot changes hands, dress its cottage for the new owner
local function watchLot(lot)
	local function update()
		local ownerId = lot:GetAttribute("OwnerUserId") or 0
		local owner = ownerId ~= 0 and Players:GetPlayerByUserId(ownerId)
		if not owner then
			setExterior(lot, 1)
			return
		end
		-- The lot is claimed before the save has loaded, so wait for it
		for _ = 1, 60 do
			if getHome(owner) or not owner.Parent then
				break
			end
			task.wait(0.5)
		end
		if owner.Parent and lot:GetAttribute("OwnerUserId") == ownerId then
			local home = getHome(owner)
			setExterior(lot, home and home.level or 1)
		end
	end
	lot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		task.spawn(update)
	end)
	task.spawn(update)
end

task.spawn(function()
	local world = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
	local lots = world and world:WaitForChild("GardenLots", 30)
	if not lots then
		warn("[HomeSystem] No lots folder found, cottages will not grow")
		return
	end
	for _, lot in ipairs(lots:GetChildren()) do
		watchLot(lot)
	end
	lots.ChildAdded:Connect(watchLot)
end)

Players.PlayerRemoving:Connect(function(player)
	saveQueued[player] = nil
end)

-- Admin tools and tests
_G.SetHomeLevel = function(player, level)
	local home = getHome(player)
	if not home then
		return false
	end
	home.level = math.clamp(math.floor(level), 1, HomeConfig.MaxLevel)
	refreshExterior(player)
	announce(player)
	return true
end

-- The level of a home by its owner's user id, for HomeRoomGuard. An owner
-- who has left the server keeps their last known level, so a guest still
-- inside is judged by the rooms that home really has, not by a default.
local lastKnownLevel = {}
_G.GetHomeLevel = function(ownerUserId)
	local owner = Players:GetPlayerByUserId(ownerUserId)
	local home = owner and getHome(owner)
	if home then
		lastKnownLevel[ownerUserId] = home.level
		return home.level
	end
	return lastKnownLevel[ownerUserId] or 1
end

print("[HomeSystem] Ready")
