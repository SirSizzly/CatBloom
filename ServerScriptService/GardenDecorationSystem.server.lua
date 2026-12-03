-- GardenDecorationSystem.server.lua (ServerScriptService)
-- Grid-based decoration placement for CatBloom. Integrated with PlayerDataManager.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlaceDecorationRemote = Remotes:WaitForChild("PlaceDecoration")
local MoveDecorationRemote = Remotes:WaitForChild("MoveDecoration")
local RotateDecorationRemote = Remotes:WaitForChild("RotateDecoration")
local RemoveDecorationRemote = Remotes:WaitForChild("RemoveDecoration")
local GetDecorationLayoutRemote = Remotes:WaitForChild("GetDecorationLayout")
local DecorationUpdatedRemote = Remotes:WaitForChild("DecorationUpdated")

local DecorLayout = require(ReplicatedStorage:WaitForChild("DecorLayout"))

local DEFAULT_LIMIT = 15
local EXPANDED_LIMIT = 30

local placementCounter = 0

local function generatePlacementId()
	placementCounter = placementCounter + 1
	return "deco_" .. os.time() .. "_" .. placementCounter
end

local function getDecoLimit(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.gamePasses and data.gamePasses.ExpandedGarden then
		return EXPANDED_LIMIT
	end
	return DEFAULT_LIMIT
end

-- Every change is saved and redrawn on the lot
local saveQueued = setmetatable({}, { __mode = "k" })
local function changed(player)
	if _G.OnDecorationsChanged then
		_G.OnDecorationsChanged(player)
	end
	-- Decorating is a burst of small changes, so save once shortly after the last one
	saveQueued[player] = (saveQueued[player] or 0) + 1
	local ticket = saveQueued[player]
	task.delay(8, function()
		if saveQueued[player] == ticket and player.Parent then
			saveQueued[player] = nil
			_G.PlayerData.SaveData(player)
		end
	end)
end

-- A placement from before free placement carries gridX and gridZ and no x.
-- It is read as the centre of its old tiles, and written back that way the
-- first time it is looked at, so the old fields are never relied on twice.
local function ensurePosition(p)
	if type(p.x) ~= "number" or type(p.z) ~= "number" then
		local decoData = DecorationDatabase.GetById(p.decoId)
		local x, z = DecorLayout.FromGrid(WorldConfig.Decor, p.gridX or 0, p.gridZ or 0, decoData and decoData.gridSize, p.rotation or 0)
		p.x, p.z = x, z
	end
	p.rotation = p.rotation or 0
	return p
end

-- The placed list with footprints, for the fit check
local function placedRects(placed)
	local out = {}
	for _, p in ipairs(placed) do
		ensurePosition(p)
		local decoData = DecorationDatabase.GetById(p.decoId)
		if decoData then
			local w, d = DecorLayout.Footprint(decoData)
			table.insert(out, { id = p.id, x = p.x, z = p.z, rotation = p.rotation, w = w, d = d })
		end
	end
	return out
end

-- What the lot allows: its obstacles and its cleared bounds
local function lotLimits(player)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return nil
	end
	local lotCFrame = WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))
	local maxPlots = _G.GetMaxPlots and _G.GetMaxPlots(player) or WorldConfig.Lot.BasePlots
	local backZ = WorldConfig.GetGardenBackZ(maxPlots)
	return DecorLayout.Obstacles(lot, lotCFrame, WorldConfig.Lot.PlotSize), DecorLayout.Bounds(WorldConfig.Lot, backZ)
end

local function checkFit(player, data, decoData, x, z, rotation, ignoreId)
	local obstacles, bounds = lotLimits(player)
	if not obstacles then
		return false, "Your garden is not ready yet."
	end
	local w, d = DecorLayout.Footprint(decoData)
	return DecorLayout.Fits({ x = x, z = z, rotation = rotation, w = w, d = d }, placedRects(data.decorations.placed), obstacles, bounds, ignoreId)
end

local function cleanNumber(n)
	return type(n) == "number" and n == n and math.abs(n) < 1e6
end

-- PLACE
PlaceDecorationRemote.OnServerInvoke = function(player, decoId, x, z, rotation)
	if type(decoId) ~= "string" or not cleanNumber(x) or not cleanNumber(z) then
		return { success = false, message = "Invalid input." }
	end
	rotation = rotation or 0
	if not DecorLayout.ValidRotation(rotation) then return { success = false, message = "Invalid rotation." } end
	x, z = math.floor(x * 10 + 0.5) / 10, math.floor(z * 10 + 0.5) / 10

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then return { success = false, message = "Data not loaded." } end
	if not data.decorations then data.decorations = { placed = {}, limit = DEFAULT_LIMIT } end

	local decoData = DecorationDatabase.GetById(decoId)
	if not decoData then return { success = false, message = "Unknown decoration." } end

	local limit = getDecoLimit(player)
	if #data.decorations.placed >= limit then return { success = false, message = "Decoration limit reached." } end

	if not _G.PlayerData.HasItem(player, "decorations", decoId) then
		return { success = false, message = "You do not own this decoration." }
	end

	local ok, reason = checkFit(player, data, decoData, x, z, rotation, nil)
	if not ok then return { success = false, message = reason } end

	_G.PlayerData.RemoveItem(player, "decorations", decoId)
	local placementId = generatePlacementId()
	table.insert(data.decorations.placed, { id = placementId, decoId = decoId, x = x, z = z, rotation = rotation })

	DecorationUpdatedRemote:FireClient(player, { action = "place", placement = data.decorations.placed[#data.decorations.placed] })
	changed(player)
	return { success = true, placementId = placementId }
end

-- MOVE
MoveDecorationRemote.OnServerInvoke = function(player, placementId, newX, newZ)
	if type(placementId) ~= "string" or not cleanNumber(newX) or not cleanNumber(newZ) then
		return { success = false, message = "Invalid input." }
	end
	newX, newZ = math.floor(newX * 10 + 0.5) / 10, math.floor(newZ * 10 + 0.5) / 10
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.decorations then return { success = false, message = "No data." } end

	local placement = nil
	for _, p in ipairs(data.decorations.placed) do if p.id == placementId then placement = p; break end end
	if not placement then return { success = false, message = "Not found." } end
	ensurePosition(placement)

	local decoData = DecorationDatabase.GetById(placement.decoId)
	if not decoData then return { success = false, message = "Unknown type." } end

	local ok, reason = checkFit(player, data, decoData, newX, newZ, placement.rotation, placementId)
	if not ok then return { success = false, message = reason } end

	placement.x, placement.z = newX, newZ
	DecorationUpdatedRemote:FireClient(player, { action = "move", placement = placement })
	changed(player)
	return { success = true }
end

-- ROTATE, a step at a time
RotateDecorationRemote.OnServerInvoke = function(player, placementId, degrees)
	if type(placementId) ~= "string" then return { success = false, message = "Invalid input." } end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.decorations then return { success = false, message = "No data." } end

	local placement = nil
	for _, p in ipairs(data.decorations.placed) do if p.id == placementId then placement = p; break end end
	if not placement then return { success = false, message = "Not found." } end
	ensurePosition(placement)

	local decoData = DecorationDatabase.GetById(placement.decoId)
	if not decoData then return { success = false, message = "Unknown type." } end

	local step = (cleanNumber(degrees) and DecorLayout.ValidRotation(degrees % 360)) and degrees or 45
	local newRotation = (placement.rotation + step) % 360
	local ok, reason = checkFit(player, data, decoData, placement.x, placement.z, newRotation, placementId)
	if not ok then return { success = false, message = reason } end

	placement.rotation = newRotation
	DecorationUpdatedRemote:FireClient(player, { action = "rotate", placement = placement })
	changed(player)
	return { success = true, newRotation = newRotation }
end

-- REMOVE (pick up back to inventory)
RemoveDecorationRemote.OnServerInvoke = function(player, placementId)
	if type(placementId) ~= "string" then return { success = false, message = "Invalid input." } end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.decorations then return { success = false, message = "No data." } end

	for i, p in ipairs(data.decorations.placed) do
		if p.id == placementId then
			local decoId = p.decoId
			table.remove(data.decorations.placed, i)
			_G.PlayerData.AddItem(player, "decorations", decoId)
			DecorationUpdatedRemote:FireClient(player, { action = "remove", placementId = placementId, decoId = decoId })
			changed(player)
			return { success = true, decoId = decoId }
		end
	end
	return { success = false, message = "Not found." }
end

-- GET layout
GetDecorationLayoutRemote.OnServerInvoke = function(player, targetUserId)
	targetUserId = targetUserId or player.UserId
	local targetPlayer = nil
	for _, p in ipairs(Players:GetPlayers()) do if p.UserId == targetUserId then targetPlayer = p; break end end
	if not targetPlayer then return { success = false, message = "Player not found." } end

	local data = _G.PlayerData and _G.PlayerData.GetData(targetPlayer)
	if not data or not data.decorations then return { success = true, layout = {}, count = 0, limit = DEFAULT_LIMIT, isOwner = targetUserId == player.UserId } end

	local layout = {}
	for _, p in ipairs(data.decorations.placed) do
		ensurePosition(p)
		local decoData = DecorationDatabase.GetById(p.decoId)
		local w, d = DecorLayout.Footprint(decoData or {})
		table.insert(layout, {
			id = p.id, decoId = p.decoId, name = decoData and decoData.name or "Unknown",
			category = decoData and decoData.category or "Unknown", rarity = decoData and decoData.rarity or "Common",
			x = p.x, z = p.z, rotation = p.rotation, w = w, d = d,
			gridSize = decoData and decoData.gridSize or { width = 1, depth = 1 },
		})
	end

	-- What the owner still holds in their bag, counted by type
	local owned, ownedIndex = {}, {}
	if targetUserId == player.UserId then
		for _, item in ipairs(data.inventory and data.inventory.decorations or {}) do
			local decoId = type(item) == "table" and item.id or item
			local decoData = DecorationDatabase.GetById(decoId)
			if decoData then
				local entry = ownedIndex[decoId]
				if not entry then
					entry = {
						decoId = decoId, name = decoData.name, category = decoData.category,
						rarity = decoData.rarity, gridSize = decoData.gridSize, count = 0,
					}
					ownedIndex[decoId] = entry
					table.insert(owned, entry)
				end
				entry.count = entry.count + 1
			end
		end
		table.sort(owned, function(a, b) return a.name < b.name end)
	end

	local obstacles, bounds
	if targetUserId == player.UserId then
		obstacles, bounds = lotLimits(player)
	end
	return {
		success = true, layout = layout, count = #layout, limit = getDecoLimit(targetPlayer),
		isOwner = targetUserId == player.UserId, owned = owned,
		obstacles = obstacles, bounds = bounds,
	}
end

print("[GardenDecorationSystem] Decoration system initialized")
