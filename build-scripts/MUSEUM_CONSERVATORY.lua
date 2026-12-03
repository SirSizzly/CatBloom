-- MUSEUM_CONSERVATORY.lua
-- Rebuilds the inside of the museum as a proper gallery building.
--
-- Plan (seen from above, entrance at the south):
--   * An eight sided rotunda in the middle, ringed with columns, with the
--     Curator's desk on a round carpet under a brass chandelier.
--   * Four halls leading out of the rotunda in a cross: south to the exit,
--     north, east and west.
--   * Four galleries in the corners, one per wing, each a room of its own
--     entered through round arches from the two halls beside it.
--   * In each gallery the cases stand around the walls, facing in, with the
--     rarest pieces in a ring around a centrepiece on a carpet.
--
-- Finish: dark wood plank floor, deep red carpet, deep grey walls with
-- mahogany panelling, a glass roof on beams, tall windows, brass lamps.
-- Flowers, cats and seasonal pieces stand under glass. Butterflies hang in
-- framed specimen cases lined with dark felt.
--
-- Run it after BUILD_WORLD_STREET.lua. Pedestals keep their names, so the
-- display script still finds them. Everything this script adds lives in
-- MuseumInterior.ConservatoryDetail, so it is safe to run again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("WorldConfig"):Clone())
local World = Workspace:FindFirstChild(Config.WorldFolderName)
local interior = World and World:FindFirstChild("MuseumInterior")
if not interior then
	return "MuseumInterior not found. Run BUILD_WORLD_STREET.lua first."
end

local I = Config.MuseumInterior
local iCF = CFrame.new(I.Origin)
local iw, ih, id = I.Size.X, I.Size.Y, I.Size.Z
local FLOOR_Y = 1
local floorCF = iCF * CFrame.new(0, FLOOR_Y, 0)   -- Room centre at floor level

-- Layout numbers, in studs from the room centre
local HALL = 8            -- Half the width of each hall
local ROTUNDA = 16        -- Where the gallery walls begin, measured along a hall
local WALL_T = 1.5        -- Thickness of the gallery walls
local ARCH_W = 12         -- Width of each arch
local ARCH_SPRING = 10    -- Height at which each arch starts to curve
local CARPET = 5.5        -- Half the width of the hall carpets
local OUT_X, OUT_Z = iw / 2 - 1, id / 2 - 1   -- Inner faces of the outer walls

local C = {
	mahogany = Color3.fromRGB(50, 31, 24),
	mahoganyDark = Color3.fromRGB(38, 24, 19),
	wall = Color3.fromRGB(72, 74, 82),
	stoneLight = Color3.fromRGB(150, 146, 140),
	brass = Color3.fromRGB(182, 146, 86),
	stone = Color3.fromRGB(42, 42, 48),
	glass = Color3.fromRGB(206, 232, 236),
	window = Color3.fromRGB(196, 228, 212),
	felt = Color3.fromRGB(30, 48, 42),
	floorWood = Color3.fromRGB(90, 67, 50),
	standWood = Color3.fromRGB(46, 29, 22),
	standPanel = Color3.fromRGB(58, 37, 27),
	maroon = Color3.fromRGB(112, 16, 30),   -- The room is lit bright, so this draws as a deep red
	lamp = Color3.fromRGB(255, 206, 150),
	leafA = Color3.fromRGB(34, 74, 50),
	leafB = Color3.fromRGB(44, 90, 58),
	leafC = Color3.fromRGB(28, 62, 44),
	urn = Color3.fromRGB(48, 44, 42),
}

local old = interior:FindFirstChild("ConservatoryDetail")
if old then
	old:Destroy()
end
local detail = Instance.new("Folder")
detail.Name = "ConservatoryDetail"

local made = 0
local function part(parent, name, size, cframe, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props or {}) do
		p[key] = value
	end
	p.Parent = parent
	made = made + 1
	return p
end

local SOLID = { CanCollide = true }

local function restyle(name, color, material, props)
	for _, item in ipairs(interior:GetDescendants()) do
		if item:IsA("BasePart") and item.Name == name then
			item.Color = color
			item.Material = material
			for key, value in pairs(props or {}) do
				item[key] = value
			end
		end
	end
end

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = detail
	return f
end

-- A disc lying flat (a cylinder's axis runs along X, so tip it upright)
local function disc(parent, name, diameter, height, cframe, color, material, props)
	local merged = { Shape = Enum.PartType.Cylinder }
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return part(parent, name, Vector3.new(height, diameter, diameter), cframe * CFrame.Angles(0, 0, math.rad(90)), color, material, merged)
end

------------------------------------------------------------------------
-- Room shell
------------------------------------------------------------------------
restyle("Floor", C.floorWood, Enum.Material.WoodPlanks)
restyle("WingFloor", C.floorWood, Enum.Material.WoodPlanks, { Transparency = 1 })
for _, wallName in ipairs({ "WallNorth", "WallSouth", "WallWest", "WallEast" }) do
	restyle(wallName, C.wall, Enum.Material.Plaster)
end
restyle("Ceiling", Color3.fromRGB(150, 176, 186), Enum.Material.Glass, { Transparency = 0.45, CastShadow = true })
restyle("CuratorDesk", C.mahogany, Enum.Material.Wood)
restyle("ExitFrameL", C.mahogany, Enum.Material.Wood)
restyle("ExitFrameR", C.mahogany, Enum.Material.Wood)
restyle("ExitLintel", C.mahogany, Enum.Material.Wood)
restyle("WingSign", C.mahoganyDark, Enum.Material.Wood)

-- The two old aisle carpets become the carpets of the four halls
for _, aisle in ipairs(interior:GetChildren()) do
	if aisle:IsA("BasePart") and aisle.Name == "CenterAisle" then
		aisle.Size = Vector3.new(CARPET * 2, 0.1, id - 6)
		aisle.CFrame = floorCF * CFrame.new(0, 0.05, 0)
		aisle.Color = C.maroon
		aisle.Material = Enum.Material.SmoothPlastic
	elseif aisle:IsA("BasePart") and aisle.Name == "CrossAisle" then
		aisle.Size = Vector3.new(iw - 6, 0.1, CARPET * 2)
		aisle.CFrame = floorCF * CFrame.new(0, 0.05, 0)
		aisle.Color = C.maroon
		aisle.Material = Enum.Material.SmoothPlastic
		-- The two carpets cross under the rotunda carpet, so hide the overlap there
		aisle.Size = Vector3.new(iw - 6, 0.09, CARPET * 2)
	end
end

local shell = folder("Shell")

-- Mahogany panelling, crown and pilasters on the four outer walls
local outerWalls = {
	{ cf = floorCF * CFrame.new(0, 0, -OUT_Z), length = iw, name = "North" },
	{ cf = floorCF * CFrame.new(0, 0, OUT_Z) * CFrame.Angles(0, math.pi, 0), length = iw, name = "South" },
	{ cf = floorCF * CFrame.new(-OUT_X, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), length = id, name = "West" },
	{ cf = floorCF * CFrame.new(OUT_X, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), length = id, name = "East" },
}
-- In wall space: X runs along the wall, +Z points into the room
for _, wall in ipairs(outerWalls) do
	part(shell, "Wainscot", Vector3.new(wall.length - 2, 6, 0.5), wall.cf * CFrame.new(0, 3, 0.25), C.mahogany, Enum.Material.Wood)
	part(shell, "Skirting", Vector3.new(wall.length - 2, 0.9, 0.8), wall.cf * CFrame.new(0, 0.45, 0.4), C.mahoganyDark, Enum.Material.Wood)
	part(shell, "ChairRail", Vector3.new(wall.length - 2, 0.35, 0.8), wall.cf * CFrame.new(0, 6.15, 0.4), C.brass, Enum.Material.Metal)
	part(shell, "Crown", Vector3.new(wall.length - 2, 1.4, 1.2), wall.cf * CFrame.new(0, ih - 0.7, 0.6), C.mahoganyDark, Enum.Material.Wood)
	local bays = math.floor(wall.length / 13)
	local bayWidth = wall.length / bays
	for index = 0, bays do
		local x = -wall.length / 2 + index * bayWidth
		local clearOfDoor = wall.name ~= "South" or math.abs(x) > 8
		if math.abs(x) < wall.length / 2 - 1 and clearOfDoor then
			part(shell, "Pilaster", Vector3.new(1.6, ih, 0.9), wall.cf * CFrame.new(x, ih / 2, 0.45), C.mahogany, Enum.Material.Wood)
			part(shell, "PilasterCap", Vector3.new(2.2, 0.8, 1.2), wall.cf * CFrame.new(x, ih - 1.9, 0.6), C.brass, Enum.Material.Metal)
		end
	end
	-- Tall windows on the side walls, high above the cases
	if wall.name == "West" or wall.name == "East" then
		for index = 0, bays - 1 do
			local x = -wall.length / 2 + (index + 0.5) * bayWidth
			if math.abs(x) > HALL + 3 then
				part(shell, "WindowFrame", Vector3.new(7.6, 10.6, 0.5), wall.cf * CFrame.new(x, 17, 0.2), C.mahoganyDark, Enum.Material.Wood)
				local pane = part(shell, "WindowPane", Vector3.new(6.8, 9.8, 0.55), wall.cf * CFrame.new(x, 17, 0.24), C.window, Enum.Material.Glass,
					{ Transparency = 0.2 })
				part(shell, "WindowBar", Vector3.new(0.3, 9.8, 0.7), wall.cf * CFrame.new(x, 17, 0.26), C.mahoganyDark, Enum.Material.Wood)
				part(shell, "WindowBar", Vector3.new(6.8, 0.3, 0.7), wall.cf * CFrame.new(x, 18.6, 0.26), C.mahoganyDark, Enum.Material.Wood)
				local light = Instance.new("SurfaceLight")
				light.Face = Enum.NormalId.Back
				light.Color = C.window
				light.Brightness = 0.35
				light.Range = 22
				light.Angle = 120
				light.Parent = pane
			end
		end
	end
end

-- Mahogany beams under the glass roof
for x = -iw / 2 + 13, iw / 2 - 13, 13 do
	part(shell, "RoofBeam", Vector3.new(1.2, 1.4, id - 2), floorCF * CFrame.new(x, ih - 0.7, 0), C.mahoganyDark, Enum.Material.Wood)
end
for z = -id / 2 + 12.5, id / 2 - 12.5, 12.5 do
	part(shell, "RoofBeam", Vector3.new(iw - 2, 1, 1), floorCF * CFrame.new(0, ih - 0.5, z), C.mahoganyDark, Enum.Material.Wood)
end

-- A warm glowing globe on a brass rod
local function pendant(position, drop, range)
	local globe = part(shell, "PendantGlobe", Vector3.new(2.2, 2.2, 2.2), CFrame.new(position), C.lamp, Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	local light = Instance.new("PointLight")
	light.Color = C.lamp
	light.Brightness = 0.9
	light.Range = range or 40
	light.Parent = globe
	part(shell, "PendantRod", Vector3.new(0.2, drop, 0.2), CFrame.new(position + Vector3.new(0, drop / 2 + 1, 0)), C.brass, Enum.Material.Metal)
	part(shell, "PendantCap", Vector3.new(1.5, 0.4, 1.5), CFrame.new(position + Vector3.new(0, 1.2, 0)), C.brass, Enum.Material.Metal)
end

-- The old ceiling panels are retired. Lamps now hang where the plan needs them.
for _, panel in ipairs(interior:GetChildren()) do
	if panel:IsA("BasePart") and panel.Name == "LightPanel" then
		panel.Transparency = 1
		panel.CanCollide = false
		local light = panel:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = false
		end
	end
end

------------------------------------------------------------------------
-- Gallery walls with round arches
------------------------------------------------------------------------
local walls = folder("GalleryWalls")

-- A wall from (x0, z0) to (x1, z1) on the floor plan. If archAt is given
-- (distance along the wall to the middle of the opening) the wall gets a
-- round arch there. Both faces are panelled.
local function galleryWall(x0, z0, x1, z1, archAt)
	local dx, dz = x1 - x0, z1 - z0
	local length = math.sqrt(dx * dx + dz * dz)
	-- Wall space: X runs along the wall from the first point
	local base = floorCF * CFrame.new(x0, 0, z0) * CFrame.Angles(0, math.atan2(-dz, dx), 0)
	local function block(name, from, to, bottom, top, color, material, thickness, solid)
		if to - from < 0.05 or top - bottom < 0.05 then
			return
		end
		part(walls, name, Vector3.new(to - from, top - bottom, thickness or WALL_T),
			base * CFrame.new((from + to) / 2, (bottom + top) / 2, 0), color, material, solid and SOLID or nil)
	end
	local function dressed(from, to)
		block("Wall", from, to, 0, ih, C.wall, Enum.Material.Plaster, WALL_T, true)
		block("Wainscot", from, to, 0, 6, C.mahogany, Enum.Material.Wood, WALL_T + 0.5)
		block("Skirting", from, to, 0, 0.9, C.mahoganyDark, Enum.Material.Wood, WALL_T + 0.9)
		block("ChairRail", from, to, 6, 6.3, C.brass, Enum.Material.Metal, WALL_T + 0.9)
		block("Crown", from, to, ih - 1.4, ih, C.mahoganyDark, Enum.Material.Wood, WALL_T + 1.4)
	end
	if not archAt then
		dressed(0, length)
		return
	end
	local left, right = archAt - ARCH_W / 2, archAt + ARCH_W / 2
	dressed(0, left)
	dressed(right, length)
	-- Above the arch: solid wall from the top of the curve to the ceiling
	local radius = ARCH_W / 2
	local crown = ARCH_SPRING + radius
	block("Wall", left, right, crown, ih, C.wall, Enum.Material.Plaster, WALL_T, true)
	block("Crown", left, right, ih - 1.4, ih, C.mahoganyDark, Enum.Material.Wood, WALL_T + 1.4)
	-- The curve itself, built in thin courses so it reads as a true round arch
	local courses = 24
	for course = 1, courses do
		local y0 = ARCH_SPRING + (course - 1) * radius / courses
		local y1 = ARCH_SPRING + course * radius / courses
		local rise = (y0 + y1) / 2 - ARCH_SPRING
		local halfOpen = math.sqrt(math.max(radius * radius - rise * rise, 0))
		block("Wall", left, archAt - halfOpen, y0, y1, C.wall, Enum.Material.Plaster, WALL_T, true)
		block("Wall", archAt + halfOpen, right, y0, y1, C.wall, Enum.Material.Plaster, WALL_T, true)
	end
	-- Mahogany jambs, a brass impost at the spring line and a ring of stone
	for _, edge in ipairs({ left, right }) do
		block("ArchJamb", edge - 0.5, edge + 0.5, 0, ARCH_SPRING, C.mahogany, Enum.Material.Wood, WALL_T + 0.8)
		block("ArchImpost", edge - 0.8, edge + 0.8, ARCH_SPRING - 0.4, ARCH_SPRING, C.brass, Enum.Material.Metal, WALL_T + 1.1)
	end
	-- A smooth stone lining hides the stepped courses on the underside
	local linings = 18
	for index = 0, linings - 1 do
		local angle = math.pi * (index + 0.5) / linings
		part(walls, "ArchLining", Vector3.new(1.2, 0.5, WALL_T + 0.3),
			base * CFrame.new(archAt - math.cos(angle) * (radius - 0.22), ARCH_SPRING + math.sin(angle) * (radius - 0.22), 0)
				* CFrame.Angles(0, 0, -(angle - math.pi / 2)),
			C.stoneLight, Enum.Material.Slate)
	end
	local stones = 13
	for index = 0, stones - 1 do
		local angle = math.pi * (index + 0.5) / stones
		local keystone = index == (stones - 1) / 2
		part(walls, "ArchStone", Vector3.new(1.55, 1.1, WALL_T + 0.7),
			base * CFrame.new(archAt - math.cos(angle) * (radius + 0.5), ARCH_SPRING + math.sin(angle) * (radius + 0.5), 0)
				* CFrame.Angles(0, 0, -(angle - math.pi / 2)),
			keystone and C.brass or C.stoneLight, keystone and Enum.Material.Metal or Enum.Material.Slate)
	end
end

local wingLayout = {
	{ id = "BotanicalHall", sx = -1, sz = -1, centrepiece = "Decor_small_fountain" },
	{ id = "CatLounge", sx = 1, sz = -1, centrepiece = "Decor_cat_statue" },
	{ id = "ButterflyConservatory", sx = -1, sz = 1, centrepiece = "Decor_butterfly_sculpture" },
	{ id = "SeasonalGallery", sx = 1, sz = 1, centrepiece = "Decor_cherry_blossom_tree" },
}

-- Gallery centre and half sizes
local GX = (HALL + OUT_X) / 2
local GZ = (HALL + OUT_Z) / 2
local GHALF_X = (OUT_X - HALL) / 2
local GHALF_Z = (OUT_Z - HALL) / 2

for _, wing in ipairs(wingLayout) do
	local sx, sz = wing.sx, wing.sz
	-- Wall beside the north or south hall, with its arch in the middle of the gallery
	galleryWall(sx * HALL, sz * ROTUNDA, sx * HALL, sz * OUT_Z, GZ - ROTUNDA)
	-- Wall beside the east or west hall
	galleryWall(sx * ROTUNDA, sz * HALL, sx * OUT_X, sz * HALL, GX - ROTUNDA)
	-- The cut corner that shapes the rotunda
	galleryWall(sx * HALL, sz * ROTUNDA, sx * ROTUNDA, sz * HALL, nil)
end

------------------------------------------------------------------------
-- Rotunda
------------------------------------------------------------------------
local rotunda = folder("Rotunda")
-- A round carpet with a brass ring, on a border of darker wood
disc(rotunda, "RotundaBorder", 30, 0.16, floorCF * CFrame.new(0, 0.08, 0), C.mahoganyDark, Enum.Material.Wood)
disc(rotunda, "RotundaBrass", 27.4, 0.2, floorCF * CFrame.new(0, 0.1, 0), C.brass, Enum.Material.Metal)
disc(rotunda, "RotundaCarpet", 26.6, 0.24, floorCF * CFrame.new(0, 0.12, 0), C.maroon, Enum.Material.SmoothPlastic)
-- Eight columns just inside the corners of the octagon
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		for _, spot in ipairs({ { HALL, ROTUNDA }, { ROTUNDA, HALL } }) do
			local base = floorCF * CFrame.new(sx * spot[1] * 0.86, 0, sz * spot[2] * 0.86)
			part(rotunda, "ColumnBase", Vector3.new(2.6, 1, 2.6), base * CFrame.new(0, 0.5, 0), C.mahoganyDark, Enum.Material.Wood, SOLID)
			disc(rotunda, "Column", 1.7, ih - 2.4, base * CFrame.new(0, 1 + (ih - 2.4) / 2, 0), C.stoneLight, Enum.Material.Marble, SOLID)
			part(rotunda, "ColumnCap", Vector3.new(2.6, 0.7, 2.6), base * CFrame.new(0, ih - 1.05, 0), C.brass, Enum.Material.Metal)
			part(rotunda, "ColumnCapTop", Vector3.new(3, 0.7, 3), base * CFrame.new(0, ih - 0.35, 0), C.mahoganyDark, Enum.Material.Wood)
		end
	end
end
-- A brass ring chandelier over the desk
local ringY = ih - 9
for index = 1, 12 do
	local angle = index / 12 * math.pi * 2
	local spot = floorCF * CFrame.new(math.cos(angle) * 6.5, ringY, math.sin(angle) * 6.5)
	part(rotunda, "ChandelierArm", Vector3.new(3.5, 0.25, 0.25), spot * CFrame.Angles(0, -angle + math.pi / 2, 0), C.brass, Enum.Material.Metal)
	local bulb = part(rotunda, "ChandelierBulb", Vector3.new(0.9, 0.9, 0.9), spot * CFrame.new(0, 0.6, 0), C.lamp, Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	if index % 3 == 0 then
		local light = Instance.new("PointLight")
		light.Color = C.lamp
		light.Brightness = 0.8
		light.Range = 34
		light.Parent = bulb
	end
end
for _, corner in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
	part(rotunda, "ChandelierChain", Vector3.new(0.15, 9, 0.15), floorCF * CFrame.new(corner[1] * 4.6, ringY + 4.5, corner[2] * 4.6), C.brass, Enum.Material.Metal)
end
-- Lamps down the four halls
for _, offset in ipairs({ 28, 44 }) do
	pendant((floorCF * CFrame.new(0, ih - 7, offset)).Position, 6, 34)
	pendant((floorCF * CFrame.new(0, ih - 7, -offset)).Position, 6, 34)
	pendant((floorCF * CFrame.new(offset + 6, ih - 7, 0)).Position, 6, 34)
	pendant((floorCF * CFrame.new(-offset - 6, ih - 7, 0)).Position, 6, 34)
end
-- Brass edge on the curator's desk
for _, desk in ipairs(interior:GetChildren()) do
	if desk:IsA("BasePart") and desk.Name == "CuratorDesk" then
		part(rotunda, "DeskTop", Vector3.new(desk.Size.X + 0.4, 0.25, desk.Size.Z + 0.4), desk.CFrame * CFrame.new(0, desk.Size.Y / 2 + 0.12, 0),
			C.mahoganyDark, Enum.Material.Wood)
		part(rotunda, "DeskTrim", Vector3.new(desk.Size.X + 0.5, 0.12, desk.Size.Z + 0.5), desk.CFrame * CFrame.new(0, desk.Size.Y / 2 - 0.1, 0),
			C.brass, Enum.Material.Metal)
	end
end

------------------------------------------------------------------------
-- Galleries: carpets, centrepieces, benches, lamps and the cases
------------------------------------------------------------------------
local galleries = folder("Galleries")
local cases = folder("Cases")
local rng = Random.new(77)

local function topiary(position, scale, tiers)
	local base = CFrame.new(position)
	disc(galleries, "Urn", 1.7 * scale, 1.9 * scale, base * CFrame.new(0, 0.95 * scale, 0), C.urn, Enum.Material.Slate, SOLID)
	disc(galleries, "UrnRim", 2 * scale, 0.25 * scale, base * CFrame.new(0, 1.9 * scale, 0), C.brass, Enum.Material.Metal)
	local height = 2.1 * scale
	local leaves = { C.leafA, C.leafB, C.leafC }
	for tier = 1, tiers do
		local size = (2.3 - (tier - 1) * 0.55) * scale
		disc(galleries, "Stem", 0.22 * scale, 1.2 * scale, base * CFrame.new(0, height + 0.3 * scale, 0), C.mahoganyDark, Enum.Material.Wood)
		height = height + 0.5 * scale + size / 2
		part(galleries, "Topiary", Vector3.new(size, size, size), base * CFrame.new(0, height, 0), leaves[(tier + rng:NextInteger(0, 2)) % 3 + 1],
			Enum.Material.Grass, { Shape = Enum.PartType.Ball })
		height = height + size / 2
	end
end

-- A dark wood bench with a red cushion
local function bench(cframe)
	part(galleries, "BenchSeat", Vector3.new(6, 0.5, 2), cframe * CFrame.new(0, 1.5, 0), C.standWood, Enum.Material.Wood, SOLID)
	part(galleries, "BenchCushion", Vector3.new(5.6, 0.3, 1.7), cframe * CFrame.new(0, 1.9, 0), C.maroon, Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -2.5, 2.5 }) do
		part(galleries, "BenchLeg", Vector3.new(0.5, 1.3, 1.8), cframe * CFrame.new(side, 0.65, 0), C.mahoganyDark, Enum.Material.Wood)
	end
end

-- Dresses one pedestal where it now stands: plinth, top, and its case.
-- A pedestal's front is its +Z side. That is where the plaque goes.
local pedestalCount = 0
local function dressPedestal(pedestal, wingId)
	pedestalCount = pedestalCount + 1
	pedestal.Material = Enum.Material.Wood
	pedestal.Color = C.standWood
	pedestal.CanCollide = true
	local body = pedestal.CFrame
	local half = pedestal.Size.X / 2
	local tall = pedestal.Size.Y
	for _, face in ipairs({ CFrame.Angles(0, 0, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0) }) do
		part(cases, "StandPanel", Vector3.new(2.2, 1.9, 0.12), body * face * CFrame.new(0, 0, -(half + 0.04)), C.standPanel, Enum.Material.Wood)
	end
	part(cases, "StandCornice", Vector3.new(3.5, 0.3, 3.5), body * CFrame.new(0, tall / 2 - 0.15, 0), C.standWood, Enum.Material.Wood)
	part(cases, "PlinthFoot", Vector3.new(3.4, 0.5, 3.4), body * CFrame.new(0, -(tall / 2 - 0.25), 0), C.standWood, Enum.Material.Wood)
	local top = body * CFrame.new(0, tall / 2, 0)
	part(cases, "PlinthTop", Vector3.new(3.3, 0.3, 3.3), top * CFrame.new(0, 0.15, 0), C.stone, Enum.Material.Marble)
	if wingId == "ButterflyConservatory" then
		-- A framed specimen case: dark felt lining, dark wood frame, glass front
		pedestal:SetAttribute("CaseStyle", "specimen")
		local centre = top * CFrame.new(0, 0.3 + 1.5, 0)
		part(cases, "CaseBoard", Vector3.new(2.7, 2.7, 0.14), centre * CFrame.new(0, 0, -0.45), C.felt, Enum.Material.SmoothPlastic)
		part(cases, "CaseBack", Vector3.new(3, 3, 0.16), centre * CFrame.new(0, 0, -0.58), C.standWood, Enum.Material.Wood)
		for _, side in ipairs({ -1, 1 }) do
			part(cases, "CaseFrame", Vector3.new(0.18, 3, 1.1), centre * CFrame.new(side * 1.41, 0, 0), C.standWood, Enum.Material.Wood)
			part(cases, "CaseFrame", Vector3.new(3, 0.18, 1.1), centre * CFrame.new(0, side * 1.41, 0), C.standWood, Enum.Material.Wood)
		end
		part(cases, "CaseGlass", Vector3.new(2.7, 2.7, 0.08), centre * CFrame.new(0, 0, 0.5), C.glass, Enum.Material.Glass, { Transparency = 0.82 })
	else
		-- A glass case with brass corners and a brass lid
		pedestal:SetAttribute("CaseStyle", "glass")
		local height = 3.7
		local centre = top * CFrame.new(0, 0.3 + height / 2, 0)
		part(cases, "CaseGlass", Vector3.new(2.9, height, 2.9), centre, C.glass, Enum.Material.Glass, { Transparency = 0.84 })
		for _, px in ipairs({ -1, 1 }) do
			for _, pz in ipairs({ -1, 1 }) do
				part(cases, "CasePost", Vector3.new(0.12, height, 0.12), centre * CFrame.new(px * 1.45, 0, pz * 1.45), C.brass, Enum.Material.Metal)
			end
		end
		part(cases, "CaseLid", Vector3.new(3.1, 0.14, 3.1), centre * CFrame.new(0, height / 2 + 0.07, 0), C.brass, Enum.Material.Metal)
	end
end

-- Where the cases stand in a gallery, in the order they are filled.
-- Gallery space: x grows toward the outer side wall, z toward the outer end
-- wall. face is the direction each case looks.
local function gallerySpots(count)
	local spots = {}
	local function add(x, z, faceX, faceZ)
		table.insert(spots, { x = x, z = z, faceX = faceX, faceZ = faceZ })
	end
	if count > 12 then
		local wallX, wallZ = GHALF_X - 2.9, GHALF_Z - 2.9
		local innerX, innerZ = GHALF_X - WALL_T / 2 - 2.6, GHALF_Z - WALL_T / 2 - 2.6
		-- The long end wall, the side wall, then either side of each arch
		for index = 1, 8 do
			add((index - 4.5) * 5.6, wallZ, 0, -1)
		end
		for index = 1, 6 do
			add(wallX, (index - 3.5) * 5.6, -1, 0)
		end
		for _, x in ipairs({ -16.5, -11.2, 11.2, 16.5 }) do
			add(x, -innerZ, 0, 1)
		end
		for _, z in ipairs({ -9.5, 10, 15.3 }) do
			add(-innerX, z, 1, 0)
		end
		-- Four cases at the corners of the rug, turned to face people walking round
		for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
			add(corner[1] * 13.2, corner[2] * 10.4, corner[1] * 0.7, corner[2] * 0.7)
		end
		while #spots > count do
			table.remove(spots)
		end
	end
	-- The last pieces in the list (the rarest) ring the centrepiece, facing out
	local ringCount = math.max(count - #spots, 0)
	-- The ring is a little wider than it is deep, to suit the rug
	local radiusX = ringCount > 9 and 11 or 8
	local radiusZ = ringCount > 9 and 8.8 or 7
	for index = 1, ringCount do
		local angle = (index - 0.5) / ringCount * math.pi * 2
		add(math.sin(angle) * radiusX, math.cos(angle) * radiusZ, math.sin(angle), math.cos(angle))
	end
	return spots
end

for _, wing in ipairs(wingLayout) do
	local sx, sz = wing.sx, wing.sz
	local centre = floorCF * CFrame.new(sx * GX, 0, sz * GZ)
	local wingFolder = interior:FindFirstChild(wing.id)

	-- Carpet: a large rug with a brass border, and a strip through each arch to the hall carpet
	part(galleries, "RugBorder", Vector3.new(31.6, 0.1, 25.6), centre * CFrame.new(0, 0.05, 0), C.brass, Enum.Material.Metal)
	part(galleries, "Rug", Vector3.new(31, 0.12, 25), centre * CFrame.new(0, 0.06, 0), C.maroon, Enum.Material.SmoothPlastic)
	local stripX = (GX - CARPET) - 15.8
	part(galleries, "RugStrip", Vector3.new(stripX, 0.1, 6), centre * CFrame.new(-sx * (15.8 + stripX / 2), 0.05, 0), C.maroon, Enum.Material.SmoothPlastic)
	local stripZ = (GZ - CARPET) - 12.8
	part(galleries, "RugStrip", Vector3.new(6, 0.1, stripZ), centre * CFrame.new(0, 0.05, -sz * (12.8 + stripZ / 2)), C.maroon, Enum.Material.SmoothPlastic)

	-- Centrepiece on a round stone plinth
	disc(galleries, "CentreStep", 6.4, 0.5, centre * CFrame.new(0, 0.37, 0), C.mahoganyDark, Enum.Material.Wood, SOLID)
	disc(galleries, "CentrePlinth", 5.2, 1.2, centre * CFrame.new(0, 1.2, 0), C.stone, Enum.Material.Marble, SOLID)
	disc(galleries, "CentreBrass", 5.4, 0.14, centre * CFrame.new(0, 1.85, 0), C.brass, Enum.Material.Metal)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild(wing.centrepiece)
	if template and template:IsA("Model") then
		local piece = template:Clone()
		piece.Name = "Centrepiece"
		for _, item in ipairs(piece:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanQuery = false
				item.CastShadow = false
			end
		end
		local size = piece:GetExtentsSize()
		piece:ScaleTo(piece:GetScale() * math.min(8 / math.max(size.Y, 0.01), 5 / math.max(size.X, size.Z, 0.01)))
		piece:PivotTo(centre)
		local boxCFrame, boxSize = piece:GetBoundingBox()
		piece:PivotTo(piece:GetPivot() + ((centre * CFrame.new(0, 1.9 + boxSize.Y / 2, 0)).Position - boxCFrame.Position))
		piece.Parent = galleries
	end

	-- A bench by the outer wall, and topiary in the far corner
	bench(centre * CFrame.new(sx * 18.6, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	topiary((centre * CFrame.new(sx * (GHALF_X - 2.6), 0, sz * (GHALF_Z - 2.6))).Position, 1.2, 3)

	-- Lamps over the room
	for _, offset in ipairs({ -15, 15 }) do
		pendant((centre * CFrame.new(offset, ih - 7, 0)).Position, 6, 40)
	end

	-- The wing's sign hangs over the arch that opens onto the north or south hall
	local sign = wingFolder and wingFolder:FindFirstChild("WingSign")
	if sign then
		sign.Size = Vector3.new(ARCH_W + 4, 2.6, 0.5)
		sign.CFrame = floorCF * CFrame.new(sx * (HALL - WALL_T / 2 - 0.6), ARCH_SPRING + ARCH_W / 2 + 3.4, sz * GZ)
			* CFrame.Angles(0, sx * math.rad(-90), 0)
	end

	-- Move the pedestals to their places and dress them. They keep the order
	-- they were made in, which runs from the common pieces to the rarest.
	local pedestals = {}
	for _, item in ipairs(wingFolder and wingFolder:GetChildren() or {}) do
		if item:IsA("BasePart") and string.sub(item.Name, 1, 9) == "Pedestal_" then
			table.insert(pedestals, item)
		end
	end
	local spots = gallerySpots(#pedestals)
	for index, pedestal in ipairs(pedestals) do
		local spot = spots[index]
		if spot then
			pedestal.CFrame = centre * CFrame.new(spot.x * sx, pedestal.Size.Y / 2, spot.z * sz)
				* CFrame.Angles(0, math.atan2(spot.faceX * sx, spot.faceZ * sz), 0)
			dressPedestal(pedestal, wing.id)
		end
		if index % 12 == 0 then
			task.wait()
		end
	end
end

-- Topiary flanking the exit
for _, side in ipairs({ -1, 1 }) do
	topiary((floorCF * CFrame.new(side * 6.9, 0, OUT_Z - 2.6)).Position, 1.1, 2)
end

detail.Parent = interior

-- Lock every part of the room so it cannot be dragged by accident in Studio.
-- (A stray drag once moved the whole museum away from its doors.)
for _, item in ipairs(interior:GetDescendants()) do
	if item:IsA("BasePart") then
		item.Locked = true
	end
end

return "Museum rebuilt: " .. made .. " parts added, " .. pedestalCount .. " cases placed."
