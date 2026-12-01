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
	if data and data.gamePasses and data.gamePasses.ExpandedGarden then
		return WorldConfig.Lot.ExpandedPlots
	end
	return WorldConfig.Lot.BasePlots
end

-- Show which plots the owner can use. Locked plots stay visible but faded.
local function refreshPlots(lot, maxPlots)
	local plots = lot:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local slotIndex = plot:GetAttribute("SlotIndex")
		if slotIndex then
			local locked = slotIndex > maxPlots
			plot:SetAttribute("Locked", locked)
			plot.Transparency = locked and LOCKED_PLOT_TRANSPARENCY or 0
		end
	end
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
			refreshPlots(lot, getMaxPlots(player))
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
		refreshPlots(lot, getMaxPlots(player))
	end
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
			refreshPlots(lot, getMaxPlots(player))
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
