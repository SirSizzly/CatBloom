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

local DEFAULT_LIMIT = 15
local EXPANDED_LIMIT = 30
local GARDEN_SIZE = WorldConfig.Decor.GridSize
local ROTATIONS = { 0, 90, 180, 270 }

local placementCounter = 0

local function generatePlacementId()
	placementCounter = placementCounter + 1
	return "deco_" .. os.time() .. "_" .. placementCounter
end

local function isValidRotation(rotation)
	for _, v in ipairs(ROTATIONS) do if rotation == v then return true end end
	return false
end

local function getDecoLimit(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if data and data.gamePasses and data.gamePasses.ExpandedGarden then
		return EXPANDED_LIMIT
	end
	return DEFAULT_LIMIT
end

-- Footprint in tiles. The database stores { width, depth }; older data used { 1, 2 }.
local function getFootprint(decoData, rotation)
	local size = decoData.gridSize or {}
	local w = size.width or size[1] or 1
	local d = size.depth or size[2] or 1
	if rotation == 90 or rotation == 270 then w, d = d, w end
	return w, d
end

local saveQueued = setmetatable({}, { __mode = "k" })

-- Every change is saved and redrawn on the lot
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

local function getOccupiedTiles(decoData, gridX, gridZ, rotation)
	local w, d = getFootprint(decoData, rotation)
	local tiles = {}
	for dx = 0, w - 1 do
		for dz = 0, d - 1 do
			table.insert(tiles, (gridX + dx) .. "," .. (gridZ + dz))
		end
	end
	return tiles
end

local function isWithinBounds(gridX, gridZ, w, d)
	return gridX >= 0 and gridZ >= 0 and (gridX + w) <= GARDEN_SIZE and (gridZ + d) <= GARDEN_SIZE
end

local function buildOccupiedMap(placed)
	local map = {}
	for _, p in ipairs(placed) do
		local decoData = DecorationDatabase.GetById(p.decoId)
		if decoData then
			for _, tile in ipairs(getOccupiedTiles(decoData, p.gridX, p.gridZ, p.rotation)) do
				map[tile] = p.id
			end
		end
	end
	return map
end

local function tilesAreFree(occupiedMap, tiles, ignoreId)
	for _, tile in ipairs(tiles) do
		if WorldConfig.Decor.Blocked[tile] then return false end
		local occupant = occupiedMap[tile]
		if occupant and occupant ~= ignoreId then return false end
	end
	return true
end

-- PLACE
PlaceDecorationRemote.OnServerInvoke = function(player, decoId, gridX, gridZ, rotation)
	if type(decoId) ~= "string" or type(gridX) ~= "number" or type(gridZ) ~= "number" then
		return { success = false, message = "Invalid input." }
	end
	gridX = math.floor(gridX); gridZ = math.floor(gridZ); rotation = rotation or 0
	if not isValidRotation(rotation) then return { success = false, message = "Invalid rotation." } end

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

	local w, d = getFootprint(decoData, rotation)
	if not isWithinBounds(gridX, gridZ, w, d) then return { success = false, message = "Out of bounds." } end

	local occupiedMap = buildOccupiedMap(data.decorations.placed)
	local tiles = getOccupiedTiles(decoData, gridX, gridZ, rotation)
	if not tilesAreFree(occupiedMap, tiles, nil) then return { success = false, message = "Space occupied." } end

	_G.PlayerData.RemoveItem(player, "decorations", decoId)
	local placementId = generatePlacementId()
	table.insert(data.decorations.placed, { id = placementId, decoId = decoId, gridX = gridX, gridZ = gridZ, rotation = rotation })

	DecorationUpdatedRemote:FireClient(player, { action = "place", placement = data.decorations.placed[#data.decorations.placed] })
	changed(player)
	return { success = true, placementId = placementId }
end

-- MOVE
MoveDecorationRemote.OnServerInvoke = function(player, placementId, newGridX, newGridZ)
	if type(placementId) ~= "string" or type(newGridX) ~= "number" or type(newGridZ) ~= "number" then
		return { success = false, message = "Invalid input." }
	end
	newGridX = math.floor(newGridX); newGridZ = math.floor(newGridZ)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.decorations then return { success = false, message = "No data." } end

	local placement = nil
	for _, p in ipairs(data.decorations.placed) do if p.id == placementId then placement = p; break end end
	if not placement then return { success = false, message = "Not found." } end

	local decoData = DecorationDatabase.GetById(placement.decoId)
	if not decoData then return { success = false, message = "Unknown type." } end

	local w, d = getFootprint(decoData, placement.rotation)
	if not isWithinBounds(newGridX, newGridZ, w, d) then return { success = false, message = "Out of bounds." } end

	local occupiedMap = buildOccupiedMap(data.decorations.placed)
	local tiles = getOccupiedTiles(decoData, newGridX, newGridZ, placement.rotation)
	if not tilesAreFree(occupiedMap, tiles, placementId) then return { success = false, message = "Space occupied." } end

	placement.gridX = newGridX; placement.gridZ = newGridZ
	DecorationUpdatedRemote:FireClient(player, { action = "move", placement = placement })
	changed(player)
	return { success = true }
end

-- ROTATE
RotateDecorationRemote.OnServerInvoke = function(player, placementId)
	if type(placementId) ~= "string" then return { success = false, message = "Invalid input." } end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.decorations then return { success = false, message = "No data." } end

	local placement = nil
	for _, p in ipairs(data.decorations.placed) do if p.id == placementId then placement = p; break end end
	if not placement then return { success = false, message = "Not found." } end

	local decoData = DecorationDatabase.GetById(placement.decoId)
	if not decoData then return { success = false, message = "Unknown type." } end

	local newRotation = (placement.rotation + 90) % 360
	local w, d = getFootprint(decoData, newRotation)
	if not isWithinBounds(placement.gridX, placement.gridZ, w, d) then return { success = false, message = "Cannot rotate here." } end

	local occupiedMap = buildOccupiedMap(data.decorations.placed)
	local tiles = getOccupiedTiles(decoData, placement.gridX, placement.gridZ, newRotation)
	if not tilesAreFree(occupiedMap, tiles, placementId) then return { success = false, message = "Cannot rotate, space occupied." } end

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
		local decoData = DecorationDatabase.GetById(p.decoId)
		table.insert(layout, {
			id = p.id, decoId = p.decoId, name = decoData and decoData.name or "Unknown",
			category = decoData and decoData.category or "Unknown", rarity = decoData and decoData.rarity or "Common",
			gridX = p.gridX, gridZ = p.gridZ, rotation = p.rotation,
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

	return {
		success = true, layout = layout, count = #layout, limit = getDecoLimit(targetPlayer),
		isOwner = targetUserId == player.UserId, owned = owned,
	}
end

print("[GardenDecorationSystem] Decoration system initialized")
