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
	CentersX = { -100, -48, 48, 100 },
	Width = 44,
	Depth = 96,
	FrontSetback = 12,       -- Street center line to the front edge of a lot

	GridColumns = 4,         -- Plots per row. Slot numbers run left to right, front to back.
	BasePlots = 8,           -- Two rows to start
	-- Petals for each extra row of land the player clears. The garden grows one row at a time.
	LandRowPrices = { 500, 2000, 6000, 15000, 35000, 75000, 150000, 300000 },
	PassPlots = 8,           -- The Expanded Garden pass gives two rows straight away
	ExpandedPlots = 40,      -- The most plots a lot can ever hold (10 rows)
	PlotSize = 5.5,
	PlotSpacing = 7,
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
function WorldConfig.GetMaxPlots(landRows, hasExpandedPass)
	local lot = WorldConfig.Lot
	local total = lot.BasePlots + math.max(landRows or 0, 0) * lot.GridColumns
	if hasExpandedPass then
		total = total + lot.PassPlots
	end
	return math.min(total, lot.ExpandedPlots)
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
