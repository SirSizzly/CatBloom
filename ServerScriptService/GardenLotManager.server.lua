-- GardenLotManager.server.lua (ServerScriptService)
-- Gives every player their own garden lot on the main street.
-- A lot is claimed when the player joins and released when they leave.
--
-- Other server scripts use:
--   _G.GetPlayerLot(player)            the lot Model, or nil
--   _G.GetLotOwner(lotModel)           the owning Player, or nil
--   _G.GetPlotPart(player, slotIndex)  the Part for one of the player's plots, or nil
--
-- The lots themselves are built by build-scripts/BUILD_WORLD_STREET.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local OPEN_LOT_TEXT = "Open Garden Lot"
local LOCKED_PLOT_TRANSPARENCY = 0.7

local worldFolder = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
local lotsFolder = worldFolder and worldFolder:WaitForChild("GardenLots", 30)

if not lotsFolder then
	warn("[GardenLotManager] No GardenLots folder found. Run BUILD_WORLD_STREET.lua in Studio first.")
	return
end

local lotByUserId = {}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function getLots()
	local lots = {}
	for _, lot in ipairs(lotsFolder:GetChildren()) do
		if lot:IsA("Model") and lot:GetAttribute("LotIndex") then
			table.insert(lots, lot)
		end
	end
	table.sort(lots, function(a, b)
		return a:GetAttribute("LotIndex") < b:GetAttribute("LotIndex")
	end)
	return lots
end

local function setSignText(lot, text)
	local sign = lot:FindFirstChild("Sign")
	local label = sign and sign:FindFirstChild("Label", true)
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

local function getMaxPlots(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return WorldConfig.Lot.BasePlots
	end
	local hasPass = data.gamePasses and data.gamePasses.ExpandedGarden
	return WorldConfig.GetMaxPlots(data.garden and data.garden.landRows, hasPass)
end

local function setGroupVisible(group, visible)
	if not group then
		return
	end
	for _, item in ipairs(group:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Transparency = visible and 0 or 1
		end
	end
end

-- The "clear this land" sign stands beside the next row the owner can buy
local function refreshLandSign(lot, maxPlots, player)
	local sign = lot:FindFirstChild("LandSign")
	if not sign then
		return
	end
	local lotCfg = WorldConfig.Lot
	local prompt = sign:FindFirstChildOfClass("ProximityPrompt")
	local label = sign:FindFirstChild("Label", true)
	local data = player and _G.PlayerData and _G.PlayerData.GetData(player)
	local landRows = data and data.garden and data.garden.landRows or 0
	local price = lotCfg.LandRowPrices[landRows + 1]
	local show = player ~= nil and maxPlots < lotCfg.ExpandedPlots

	for _, piece in ipairs({ sign, lot:FindFirstChild("LandSignPost") }) do
		piece.Transparency = show and 0 or 1
	end
	if label then
		label.Visible = show
	end
	if prompt then
		prompt.Enabled = show and price ~= nil
	end
	if not show then
		return
	end

	-- Just inside the back hedge, where the wild land begins
	local signZ = WorldConfig.GetGardenBackZ(maxPlots) - 2.2
	local base = WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))
	sign.CFrame = base * CFrame.new(-16.5, 3.4, signZ)
	local post = lot:FindFirstChild("LandSignPost")
	if post then
		post.CFrame = base * CFrame.new(-16.5, 1.5, signZ + 0.4) * CFrame.Angles(0, 0, math.rad(90))
	end
	if label then
		if price then
			label.Text = "Clear this land\n" .. price .. " Petals"
		else
			label.Text = "Your garden is\nfully grown"
		end
	end
	if prompt and price then
		prompt.ObjectText = "Wild land"
		prompt.ActionText = "Clear for " .. price .. " Petals"
	end
end

-- The hedges wrap only the land the owner has, and move out as they buy more
local function shapeLot(lot, maxPlots)
	local fence = lot:FindFirstChild("Fence")
	if not fence then
		return
	end
	local base = WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))
	local width = WorldConfig.Lot.Width
	local backZ = WorldConfig.GetGardenBackZ(maxPlots)
	-- Mown lawn inside the hedge, wild meadow grass beyond it
	local depth = WorldConfig.Lot.Depth
	local terrain = workspace.Terrain
	pcall(function()
		terrain:FillBlock(base * CFrame.new(0, -2, (backZ + 2) / 2), Vector3.new(width, 4, backZ + 2), Enum.Material.LeafyGrass)
		local wildDepth = depth - (backZ + 2)
		if wildDepth > 4 then
			terrain:FillBlock(base * CFrame.new(0, -2, backZ + 2 + wildDepth / 2), Vector3.new(width, 4, wildDepth), Enum.Material.Grass)
		end
	end)
	local sideIndex = 0
	for _, piece in ipairs(fence:GetChildren()) do
		if piece.Name == "HedgeBack" then
			piece.CFrame = base * CFrame.new(0, piece.Size.Y / 2, backZ + 0.8)
		elseif piece.Name == "HedgeSide" then
			sideIndex = sideIndex + 1
			local side = sideIndex == 1 and -1 or 1
			piece.Size = Vector3.new(piece.Size.X, piece.Size.Y, backZ + 1.6)
			piece.CFrame = base * CFrame.new(side * (width / 2 - 0.8), piece.Size.Y / 2, (backZ + 1.6) / 2)
		end
	end
end

-- Usable rows show tidy soil beds. Rows the owner has not unlocked yet stay as
-- wild meadow until they clear the land.
local function refreshPlots(lot, maxPlots, player)
	local plots = lot:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local slotIndex = plot:GetAttribute("SlotIndex")
		if slotIndex then
			local locked = slotIndex > maxPlots
			plot:SetAttribute("Locked", locked)
			plot.Transparency = locked and 1 or 0
			plot.CanCollide = not locked
		end
	end
	local decor = lot:FindFirstChild("PlotDecor")
	if decor then
		local columns = WorldConfig.Lot.GridColumns
		for row = 1, WorldConfig.Lot.ExpandedPlots / columns do
			local unlocked = row * columns <= maxPlots
			setGroupVisible(decor:FindFirstChild("BedRow_" .. row), unlocked)
			setGroupVisible(decor:FindFirstChild("WildRow_" .. row), not unlocked)
		end
	end
	shapeLot(lot, maxPlots)
	refreshLandSign(lot, maxPlots, player)
end

local function releaseLot(userId)
	local lot = lotByUserId[userId]
	if not lot then
		return
	end
	lotByUserId[userId] = nil
	lot:SetAttribute("OwnerUserId", 0)
	setSignText(lot, OPEN_LOT_TEXT)
	refreshPlots(lot, WorldConfig.Lot.BasePlots)
end

local function claimLot(player)
	if lotByUserId[player.UserId] then
		return lotByUserId[player.UserId]
	end
	for _, lot in ipairs(getLots()) do
		local owner = lot:GetAttribute("OwnerUserId")
		if not owner or owner == 0 then
			lot:SetAttribute("OwnerUserId", player.UserId)
			lotByUserId[player.UserId] = lot
			setSignText(lot, player.DisplayName .. "'s Garden")
			refreshPlots(lot, getMaxPlots(player), player)
			return lot
		end
	end
	warn("[GardenLotManager] No free lot for " .. player.Name
		.. ". Set the experience's max players to " .. WorldConfig.Lot.Count .. " or build more lots.")
	return nil
end

------------------------------------------------------------------------
-- Global API
------------------------------------------------------------------------

_G.GetPlayerLot = function(player)
	return lotByUserId[player.UserId]
end

_G.GetLotOwner = function(lot)
	local userId = lot and lot:GetAttribute("OwnerUserId")
	if not userId or userId == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(userId)
end

_G.GetPlotPart = function(player, slotIndex)
	local lot = lotByUserId[player.UserId]
	local plots = lot and lot:FindFirstChild("Plots")
	return plots and plots:FindFirstChild("Plot_" .. tostring(slotIndex)) or nil
end

-- Call after a player's plot allowance changes (for example a game pass purchase)
_G.RefreshPlayerLot = function(player)
	local lot = lotByUserId[player.UserId]
	if lot then
		refreshPlots(lot, getMaxPlots(player), player)
	end
end

_G.GetMaxPlots = getMaxPlots

------------------------------------------------------------------------
-- Buying land: the owner clears the next wild row with Petals
------------------------------------------------------------------------

local function tell(player, title, message)
	if _G.Notify then
		_G.Notify(player, { type = "info", title = title, message = message, priority = 1 })
	end
end

local function onLandPrompt(lot, player)
	if lot:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end
	data.garden = data.garden or {}
	local landRows = data.garden.landRows or 0
	local price = WorldConfig.Lot.LandRowPrices[landRows + 1]
	if not price or getMaxPlots(player) >= WorldConfig.Lot.ExpandedPlots then
		return
	end
	local petals = _G.PlayerData.GetCurrency(player, "petals") or 0
	if petals < price then
		tell(player, "Not enough Petals", "Clearing this land costs " .. price .. " Petals. You have " .. petals .. ".")
		return
	end
	_G.PlayerData.RemoveCurrency(player, "petals", price)
	data.garden.landRows = landRows + 1
	refreshPlots(lot, getMaxPlots(player), player)
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("LandCleared", player, { row = landRows + 1, price = price })
	end
	tell(player, "Land cleared", "Four new plots are ready for planting.")
	_G.PlayerData.SaveData(player)
end

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

local function onPlayerAdded(player)
	local lot = claimLot(player)
	if not lot then
		return
	end

	-- Player data loads a moment after joining. Refresh once it is ready so
	-- pass owners see their extra plots unlocked.
	task.spawn(function()
		for _ = 1, 20 do
			if _G.PlayerData and _G.PlayerData.GetData(player) then
				break
			end
			task.wait(0.5)
		end
		if player.Parent and lotByUserId[player.UserId] == lot then
			refreshPlots(lot, getMaxPlots(player), player)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	releaseLot(player.UserId)
end)

-- Reset any stale ownership left in the saved place, then seat players already here
for _, lot in ipairs(getLots()) do
	lot:SetAttribute("OwnerUserId", 0)
	setSignText(lot, OPEN_LOT_TEXT)

	local landSign = lot:FindFirstChild("LandSign")
	local landPrompt = landSign and landSign:FindFirstChildOfClass("ProximityPrompt")
	if landPrompt then
		landPrompt.Triggered:Connect(function(player)
			onLandPrompt(lot, player)
		end)
	end
	refreshPlots(lot, WorldConfig.Lot.BasePlots, nil)

	-- Stepping onto your own lot completes the tutorial's "walk to your garden" step
	local pad = lot:FindFirstChild("Pad")
	if pad then
		pad.Touched:Connect(function(hit)
			local visitor = Players:GetPlayerFromCharacter(hit.Parent)
			if visitor and lot:GetAttribute("OwnerUserId") == visitor.UserId and _G.TutorialAction then
				_G.TutorialAction(visitor, "reached_garden")
			end
		end)
	end
end
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

print("[GardenLotManager] Ready with " .. #getLots() .. " lots")
