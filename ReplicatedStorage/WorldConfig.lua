-- WorldConfig.lua (ModuleScript in ReplicatedStorage)
-- Every number the world layout depends on lives here. The world builder
-- (build-scripts/BUILD_WORLD_STREET.lua), GardenLotManager, PortalSystem,
-- DoorController and FlowerGrowthEngine all read from this module, so the
-- layout is changed in one place.
--
-- Layout: one main street running along the X axis through the origin.
-- Spawn plaza at the west end, grand museum at the east end, garden lots
-- down both sides, shop and park in the gap at the middle.

local WorldConfig = {}

-- Everything the builder creates goes inside this folder in Workspace
WorldConfig.WorldFolderName = "CatBloomWorld"

WorldConfig.Ground = {
	Size = Vector3.new(540, 2, 340),
}

WorldConfig.Street = {
	Width = 14,
	StartX = -167,           -- Meets the east edge of the spawn plaza
	EndX = 158,
}

-- Garden lots. Lots 1 to 4 are on the north side (positive Z) from west to
-- east. Lots 5 to 8 are on the south side. Keep Count equal to the
-- experience's maximum players per server so everyone gets a lot.
WorldConfig.Lot = {
	Count = 8,
	-- Grown on December 3. Lots were 44 by 96, which left almost nowhere to
	-- put a decoration that was not on a plot, and a cottage that filled the
	-- front. Wider needed the centres pushed apart too, since the old gap
	-- between neighbours was only 8 studs: these span to x 154 either way,
	-- inside MainStreet which runs -167 to 158, and leave a 10 stud gap
	-- between adjacent lots.
	--
	-- Decorations are saved in lot space, not world space, so everything a
	-- player has already placed moves with its lot and keeps its spot.
	CentersX = { -126, -60, 60, 126 },
	Width = 56,
	Depth = 120,
	FrontSetback = 12,       -- Street center line to the front edge of a lot

	GridColumns = 4,         -- Plots per row. Slot numbers run left to right, front to back.
	BasePlots = 8,           -- Two rows to start
	-- Land is bought one square at a time, in slot order. These are what the
	-- old rows of four cost; a square costs a quarter of its row, ramped so
	-- the fourth square of a row is dearer than the first, and a row still
	-- totals exactly what it did. Saves that bought rows are read as having
	-- bought four squares per row.
	LandRowPrices = { 500, 2000, 6000, 15000, 35000, 75000, 150000, 300000,
		-- Rows nine and ten only open with the pass, and continue the curve
		450000, 600000 },
	PlotRamp = { 0.85, 0.95, 1.05, 1.15 },
	PlotCap = 32,            -- The most squares without the pass (8 rows)
	ExpandedPlots = 40,      -- The most with the Expanded Garden pass (10 rows). The pass
	                         -- sells room to keep going, not free squares.
	PlotSize = 5.5,
	-- Plots stayed the same size and the spacing opened up instead, so the
	-- extra width goes to the gaps a player can decorate rather than to
	-- bigger squares. GridColumns stays at 4 on purpose: changing it would
	-- renumber every slot and scramble what people already have planted.
	PlotSpacing = 9,
	FirstRowOffset = 26,     -- Lot front edge to the center of the first plot row (the cottage sits in front)
}

WorldConfig.Spawn = {
	Position = Vector3.new(-185, 0, 0),
	PlazaSize = 36,
}

WorldConfig.Shop = {
	Position = Vector3.new(0, 0, 36),   -- North side of the middle gap, door faces the street
}

WorldConfig.Park = {
	Position = Vector3.new(0, 0, -36),  -- South side of the middle gap
}

WorldConfig.Museum = {
	FrontX = 172,            -- X of the front steps. The building extends east from here.
	Width = 90,              -- Along Z
	Depth = 55,              -- Along X
	Height = 30,
}

-- The museum interior is a separate room far from the street. Players reach
-- it through portal doors, never by walking.
WorldConfig.MuseumInterior = {
	Origin = Vector3.new(0, -260, 1200),   -- Far away and below the horizon, so it never shows from the street
	Size = Vector3.new(130, 26, 100),
}

-- CollectionService tags. Tag a part in Studio and the matching script picks it up.
WorldConfig.Tags = {
	AutoDoor = "AutoDoor",   -- Slides open when a player walks up. Handled on the client.
	Portal = "Portal",       -- Teleports on touch. Handled on the server.
}

WorldConfig.Doors = {
	OpenDistance = 12,       -- Studs
	TweenTime = 0.5,
}

WorldConfig.Portals = {
	Cooldown = 2,            -- Seconds before the same player can use any portal again
}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

-- True when a world position sits inside any garden lot's fenced area. The
-- lots mirror across the street, so one test on the absolute Z covers both
-- sides. Used by the sprint controller, which drops you back to a walk on a
-- garden.
function WorldConfig.InsideAnyLot(position)
	local lot = WorldConfig.Lot
	local depth = math.abs(position.Z)
	if depth < lot.FrontSetback or depth > lot.FrontSetback + lot.Depth then
		return false
	end
	local half = lot.Width / 2
	for _, centerX in ipairs(lot.CentersX) do
		if math.abs(position.X - centerX) <= half then
			return true
		end
	end
	return false
end

-- CFrame of a lot's front center at ground level. In lot space, +Z points
-- away from the street and +X runs along it.
function WorldConfig.GetLotCFrame(lotIndex)
	local lot = WorldConfig.Lot
	local perSide = #lot.CentersX
	if lotIndex <= perSide then
		return CFrame.new(lot.CentersX[lotIndex], 0, lot.FrontSetback)
	end
	return CFrame.new(lot.CentersX[lotIndex - perSide], 0, -lot.FrontSetback) * CFrame.Angles(0, math.pi, 0)
end

-- How many plots a player may use: the starting rows, plus rows bought with
-- Petals, plus the rows that come with the Expanded Garden pass
-- How many squares a garden has bought. Takes the garden table (reads
-- `plotsBought`, and the older `landRows` as four squares a row, whichever
-- is more) or, for old callers, a bare landRows number.
function WorldConfig.PlotsBought(garden)
	local lot = WorldConfig.Lot
	if type(garden) == "number" then
		return math.max(garden, 0) * lot.GridColumns
	end
	if type(garden) ~= "table" then
		return 0
	end
	local fromRows = math.max(garden.landRows or 0, 0) * lot.GridColumns
	return math.max(garden.plotsBought or 0, fromRows)
end

-- The ceiling on squares, with and without the pass
function WorldConfig.GetPlotCap(hasExpandedPass)
	local lot = WorldConfig.Lot
	return hasExpandedPass and lot.ExpandedPlots or lot.PlotCap
end

function WorldConfig.GetMaxPlots(garden, hasExpandedPass)
	local lot = WorldConfig.Lot
	local total = lot.BasePlots + WorldConfig.PlotsBought(garden)
	return math.min(total, WorldConfig.GetPlotCap(hasExpandedPass))
end

-- Petals for the n-th bought square (n from 1). Nil past the last row.
function WorldConfig.PlotPrice(n)
	local lot = WorldConfig.Lot
	if type(n) ~= "number" or n < 1 then
		return nil
	end
	local row = math.ceil(n / lot.GridColumns)
	local rowPrice = lot.LandRowPrices[row]
	if not rowPrice then
		return nil
	end
	local ramp = lot.PlotRamp[((n - 1) % lot.GridColumns) + 1]
	-- Rounded to a tidy 5, which keeps a row within a few Petals of its old total
	return math.floor(rowPrice / lot.GridColumns * ramp / 5 + 0.5) * 5
end

-- Distance from the lot's front edge to the back of the last row a player owns.
-- The hedge is drawn here, so the garden is only as big as the land owned.
function WorldConfig.GetGardenBackZ(maxPlots)
	local lot = WorldConfig.Lot
	local rows = math.max(1, math.ceil(maxPlots / lot.GridColumns))
	return lot.FirstRowOffset + (rows - 1) * lot.PlotSpacing + lot.PlotSize / 2 + 2
end

-- Decorations go in the front yard beside the cottage, where the whole street
-- can admire them. The yard is a grid of square tiles in lot space.
WorldConfig.Decor = {
	GridSize = 10,      -- Tiles per side
	Tile = 1.8,         -- Studs per tile
	OriginX = 2.4,      -- Lot-space X of the grid's first column edge
	OriginZ = 1.2,      -- Lot-space Z of the grid's first row edge
	-- Tiles taken by things that are always there (the yard tree)
	Blocked = { ["7,4"] = true },
}

-- Centre of a footprint of w by d tiles whose first tile is (gridX, gridZ), in lot space
function WorldConfig.GetDecorLocalPosition(gridX, gridZ, w, d)
	local decor = WorldConfig.Decor
	return Vector3.new(
		decor.OriginX + (gridX + (w or 1) / 2) * decor.Tile,
		0,
		decor.OriginZ + (gridZ + (d or 1) / 2) * decor.Tile)
end

-- Position of a plot inside its lot, in lot space
function WorldConfig.GetPlotLocalPosition(slotIndex)
	local lot = WorldConfig.Lot
	local column = (slotIndex - 1) % lot.GridColumns
	local row = math.floor((slotIndex - 1) / lot.GridColumns)
	local x = (column - (lot.GridColumns - 1) / 2) * lot.PlotSpacing
	local z = lot.FirstRowOffset + row * lot.PlotSpacing
	return Vector3.new(x, 0, z)
end

function WorldConfig.GetPlotCFrame(lotIndex, slotIndex)
	return WorldConfig.GetLotCFrame(lotIndex) * CFrame.new(WorldConfig.GetPlotLocalPosition(slotIndex))
end

return WorldConfig
