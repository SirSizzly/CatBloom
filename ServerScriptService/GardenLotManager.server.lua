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
	return WorldConfig.GetMaxPlots(data.garden, hasPass)
end

local function hasExpandedPass(data)
	return data and data.gamePasses and data.gamePasses.ExpandedGarden or false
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
	local bought = WorldConfig.PlotsBought(data and data.garden)
	local cap = WorldConfig.GetPlotCap(hasExpandedPass(data))
	local price = maxPlots < cap and WorldConfig.PlotPrice(bought + 1) or nil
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
			label.Text = "Clear a square\n" .. price .. " Petals"
		elseif maxPlots < lotCfg.ExpandedPlots then
			label.Text = "More room with the\nExpanded Garden pass"
		else
			label.Text = "Your garden is\nfully grown"
		end
	end
	if prompt and price then
		prompt.ObjectText = "Wild land"
		prompt.ActionText = "Clear square " .. (maxPlots + 1) .. " for " .. price .. " Petals"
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
		terrain:FillBlock(base * CFrame.new(0, -4, (backZ + 2) / 2), Vector3.new(width, 4, backZ + 2), Enum.Material.LeafyGrass)
		local wildDepth = depth - (backZ + 2)
		if wildDepth > 4 then
			terrain:FillBlock(base * CFrame.new(0, -4, backZ + 2 + wildDepth / 2), Vector3.new(width, 4, wildDepth), Enum.Material.Grass)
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

------------------------------------------------------------------------
-- Yard dressing: the soft details that make a backyard feel lived in.
-- Rebuilt whenever the garden changes size, so it always fits the land owned.
------------------------------------------------------------------------

local YARD = {
	leafA = Color3.fromRGB(122, 190, 128),
	leafB = Color3.fromRGB(150, 208, 150),
	leafC = Color3.fromRGB(104, 172, 118),
	stone = Color3.fromRGB(196, 190, 178),
	wood = Color3.fromRGB(150, 110, 78),
	water = Color3.fromRGB(140, 200, 228),
	lily = Color3.fromRGB(120, 186, 124),
	cream = Color3.fromRGB(255, 246, 228),
	lamp = Color3.fromRGB(255, 232, 170),
	petals = {
		Color3.fromRGB(255, 190, 210), Color3.fromRGB(255, 226, 150), Color3.fromRGB(200, 180, 240),
		Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 215, 245),
	},
}

local function yardPart(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = parent
	return part
end

local function yardDisc(parent, name, diameter, height, cframe, color, material)
	-- A cylinder lying flat: its axis runs along X, so tip it upright
	return yardPart(parent, name, Vector3.new(height, diameter, diameter),
		cframe * CFrame.Angles(0, 0, math.rad(90)), color, material, Enum.PartType.Cylinder)
end

local function dressYard(lot, base, backZ)
	local old = lot:FindFirstChild("YardDressing")
	if old then
		old:Destroy()
	end
	local yard = Instance.new("Folder")
	yard.Name = "YardDressing"
	local rng = Random.new((lot:GetAttribute("LotIndex") or 1) * 131)
	local width = WorldConfig.Lot.Width
	local leaves = { YARD.leafA, YARD.leafB, YARD.leafC }

	-- Round bushes along the hedge line so it reads as a hedge, not a wall
	local function bushRow(fromLocal, toLocal)
		local length = (toLocal - fromLocal).Magnitude
		local count = math.max(2, math.floor(length / 3.2))
		for index = 0, count do
			local spot = fromLocal:Lerp(toLocal, index / count)
			local size = rng:NextNumber(2.6, 3.6)
			yardPart(yard, "HedgeBush", Vector3.new(size, size * 0.85, size),
				base * CFrame.new(spot.X + rng:NextNumber(-0.2, 0.2), 2.3 + rng:NextNumber(-0.2, 0.3), spot.Z),
				leaves[rng:NextInteger(1, #leaves)], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			if rng:NextNumber() < 0.3 then
				yardPart(yard, "HedgeBloom", Vector3.new(0.55, 0.55, 0.55),
					base * CFrame.new(spot.X + rng:NextNumber(-0.8, 0.8), 3.5, spot.Z + rng:NextNumber(-0.6, 0.6)),
					YARD.petals[rng:NextInteger(1, #YARD.petals)], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			end
		end
	end
	local edge = width / 2 - 0.8
	bushRow(Vector3.new(-edge, 0, backZ + 0.8), Vector3.new(edge, 0, backZ + 0.8))
	bushRow(Vector3.new(-edge, 0, 3), Vector3.new(-edge, 0, backZ - 1.5))
	bushRow(Vector3.new(edge, 0, 3), Vector3.new(edge, 0, backZ - 1.5))

	-- Stepping stones down the middle aisle between the beds
	local firstRow = WorldConfig.Lot.FirstRowOffset
	local z = firstRow - 5
	while z < backZ - 2.5 do
		yardDisc(yard, "SteppingStone", rng:NextNumber(1.2, 1.5), 0.16,
			base * CFrame.new(rng:NextNumber(-0.12, 0.12), 0.14, z), YARD.stone, Enum.Material.Slate)
		z = z + 2.3
	end

	-- A wildflower border down the right side, and the left side past the fairy house
	local function border(x, fromZ, toZ)
		local spotZ = fromZ
		while spotZ < toZ do
			local px = x + rng:NextNumber(-1, 1)
			local size = rng:NextNumber(1.5, 2.2)
			yardPart(yard, "BorderTuft", Vector3.new(size, size * 0.7, size),
				base * CFrame.new(px, size * 0.25, spotZ), leaves[rng:NextInteger(1, #leaves)],
				Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			for _ = 1, rng:NextInteger(2, 3) do
				yardPart(yard, "BorderBloom", Vector3.new(0.5, 0.5, 0.5),
					base * CFrame.new(px + rng:NextNumber(-0.7, 0.7), size * 0.55 + rng:NextNumber(0, 0.25), spotZ + rng:NextNumber(-0.7, 0.7)),
					YARD.petals[rng:NextInteger(1, #YARD.petals)], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			end
			spotZ = spotZ + rng:NextNumber(2.6, 3.6)
		end
	end
	border(18.2, firstRow + 13, backZ - 2)
	border(-18.2, firstRow + 2, backZ - 6)

	-- A little pond with lily pads beside the first beds
	local pondCenter = base * CFrame.new(17, 0, firstRow + 1.5)
	yardDisc(yard, "PondRim", 5, 0.22, pondCenter * CFrame.new(0, 0.13, 0), YARD.stone, Enum.Material.Slate)
	yardDisc(yard, "PondWater", 4.1, 0.24, pondCenter * CFrame.new(0, 0.15, 0), YARD.water, Enum.Material.Glass)
	for _, pad in ipairs({ { -0.9, 0.5, 1.2 }, { 0.8, -0.8, 0.9 }, { 0.5, 1.1, 0.7 } }) do
		yardDisc(yard, "LilyPad", pad[3], 0.08, pondCenter * CFrame.new(pad[1], 0.3, pad[2]), YARD.lily)
	end
	yardPart(yard, "LilyBloom", Vector3.new(0.45, 0.45, 0.45), pondCenter * CFrame.new(-0.9, 0.5, 0.5),
		YARD.petals[1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)

	-- A bench to sit and watch the garden, and a lantern for the evenings
	local bench = base * CFrame.new(18.4, 0, firstRow + 8.5) * CFrame.Angles(0, math.rad(90), 0)
	yardPart(yard, "BenchSeat", Vector3.new(4.2, 0.3, 1.5), bench * CFrame.new(0, 1.25, 0), YARD.wood, Enum.Material.WoodPlanks)
	yardPart(yard, "BenchBack", Vector3.new(4.2, 1.3, 0.25), bench * CFrame.new(0, 2.05, 0.7), YARD.wood, Enum.Material.WoodPlanks)
	for _, side in ipairs({ -1.8, 1.8 }) do
		yardPart(yard, "BenchLeg", Vector3.new(0.3, 1.2, 1.3), bench * CFrame.new(side, 0.6, 0), YARD.cream)
	end
	local lantern = base * CFrame.new(13.6, 0, firstRow - 4.4)
	yardPart(yard, "LanternPost", Vector3.new(0.3, 3.4, 0.3), lantern * CFrame.new(0, 1.7, 0), YARD.wood, Enum.Material.Wood)
	local glow = yardPart(yard, "LanternGlow", Vector3.new(0.9, 0.9, 0.9), lantern * CFrame.new(0, 3.7, 0),
		YARD.lamp, Enum.Material.Neon, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = YARD.lamp
	light.Range = 14
	light.Brightness = 0.9
	light.Parent = glow

	yard.Parent = lot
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
			-- A row is dug over the moment its first square is bought
			local unlocked = (row - 1) * columns < maxPlots
			setGroupVisible(decor:FindFirstChild("BedRow_" .. row), unlocked)
			setGroupVisible(decor:FindFirstChild("WildRow_" .. row), not unlocked)
		end
	end
	shapeLot(lot, maxPlots)
	dressYard(lot, WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex")), WorldConfig.GetGardenBackZ(maxPlots))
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
	local bought = WorldConfig.PlotsBought(data.garden)
	local owned = getMaxPlots(player)
	local cap = WorldConfig.GetPlotCap(hasExpandedPass(data))
	if owned >= cap then
		if owned < WorldConfig.Lot.ExpandedPlots then
			tell(player, "No more room", "The Expanded Garden pass makes room for " .. (WorldConfig.Lot.ExpandedPlots - owned) .. " more squares.")
		end
		return
	end
	local price = WorldConfig.PlotPrice(bought + 1)
	if not price then
		return
	end
	local petals = _G.PlayerData.GetCurrency(player, "petals") or 0
	if petals < price then
		tell(player, "Not enough Petals", "Clearing this square costs " .. price .. " Petals. You have " .. petals .. ".")
		return
	end
	_G.PlayerData.RemoveCurrency(player, "petals", price)
	-- Written as squares from here on; landRows stays as it was so an older
	-- build reading it is never worse off
	data.garden.plotsBought = bought + 1
	refreshPlots(lot, getMaxPlots(player), player)
	if _G.RefreshGarden then
		_G.RefreshGarden(player)
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("LandCleared", player, { square = owned + 1, price = price })
	end
	local nextPrice = WorldConfig.PlotPrice(bought + 2)
	tell(player, "Square " .. (owned + 1) .. " cleared",
		nextPrice and (owned + 1 < cap) and ("Ready for planting. The next one is " .. nextPrice .. " Petals.") or "Ready for planting.")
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
		-- The sign stands a few studs behind the last row, so a plot prompt is
		-- always nearer and would win the one visible prompt. Always show it,
		-- and let a phone tap the sign itself.
		landPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		landPrompt.Triggered:Connect(function(player)
			onLandPrompt(lot, player)
		end)
		if not landSign:FindFirstChildOfClass("ClickDetector") then
			local click = Instance.new("ClickDetector")
			click.Name = "LandClick"
			click.MaxActivationDistance = 24
			click.Parent = landSign
			click.MouseClick:Connect(function(player)
				if landPrompt.Enabled then
					onLandPrompt(lot, player)
				end
			end)
		end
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
