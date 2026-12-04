-- BUILD_WORLD_STREET.lua
-- Builds the CatBloom world: one main street, 8 garden lots, shop, park,
-- grand museum exterior and the museum interior. Parts only, no mesh generation.
--
-- HOW TO RUN: in Roblox Studio (Edit mode, not Play), through the MCP
-- "run code" tool or pasted into the command bar.
-- REQUIRES: ReplicatedStorage.WorldConfig must already be in the place.
--
-- SAFE TO RERUN:
--   * Everything it creates lives in Workspace.CatBloomWorld. A rerun replaces
--     only that folder.
--   * Anything else loose in Workspace (the old world) is MOVED to a folder in
--     ServerStorage, never deleted. Set ARCHIVE_OLD_WORLD = false to leave it alone.
--   * ServerStorage, scripts and meshes are never touched.
--   * Undo points are recorded, so Ctrl+Z reverses the whole build.

local ARCHIVE_OLD_WORLD = true

local CollectionService = game:GetService("CollectionService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local configModule = ReplicatedStorage:FindFirstChild("WorldConfig")
assert(configModule, "WorldConfig is missing from ReplicatedStorage. Import the scripts first.")
-- Require a copy so an edit to WorldConfig made this session is picked up (Studio caches modules)
local Config = require(configModule:Clone())

ChangeHistoryService:SetWaypoint("Before CatBloom world build")

------------------------------------------------------------------------
-- Palette (cozy pastel)
------------------------------------------------------------------------
local C = {
	grass = Color3.fromRGB(158, 212, 144),
	lotGrass = Color3.fromRGB(158, 212, 144),
	cobble = Color3.fromRGB(196, 186, 170),
	sidewalk = Color3.fromRGB(226, 218, 200),
	soil = Color3.fromRGB(96, 68, 46),
	wood = Color3.fromRGB(176, 140, 100),
	darkWood = Color3.fromRGB(110, 80, 56),
	cream = Color3.fromRGB(245, 238, 222),
	marble = Color3.fromRGB(236, 230, 216),
	slate = Color3.fromRGB(120, 132, 140),
	copper = Color3.fromRGB(120, 178, 160),
	leaf = Color3.fromRGB(124, 196, 134),
	leafLight = Color3.fromRGB(168, 222, 156),
	blossom = Color3.fromRGB(252, 200, 218),
	trunk = Color3.fromRGB(168, 128, 98),
	lavender = Color3.fromRGB(200, 180, 235),
	lamp = Color3.fromRGB(255, 232, 176),
	water = Color3.fromRGB(140, 200, 228),
	window = Color3.fromRGB(170, 205, 235),
	metal = Color3.fromRGB(70, 72, 78),
	text = Color3.fromRGB(80, 60, 46),
	plaster = Color3.fromRGB(250, 240, 220),
	roofTile = Color3.fromRGB(204, 104, 90),
	picket = Color3.fromRGB(250, 248, 240),
	hedge = Color3.fromRGB(108, 172, 114),
	bedSoil = Color3.fromRGB(160, 120, 92),
	furrow = Color3.fromRGB(138, 100, 76),
	stone = Color3.fromRGB(188, 182, 170),
	brick = Color3.fromRGB(178, 112, 92),
	mushroom = Color3.fromRGB(226, 98, 98),
	wildGrass = Color3.fromRGB(134, 200, 128),
	sunny = Color3.fromRGB(250, 214, 110),
}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function part(parent, name, size, cframe, material, color, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.Material = material
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for key, value in pairs(props) do
			p[key] = value
		end
	end
	p.Parent = parent
	return p
end

-- Upright cylinder. cframe is the center of the cylinder.
local function pillar(parent, name, diameter, height, cframe, material, color)
	return part(parent, name, Vector3.new(height, diameter, diameter),
		cframe * CFrame.Angles(0, 0, math.rad(90)), material, color, { Shape = Enum.PartType.Cylinder })
end

local function ball(parent, name, diameter, cframe, material, color, props)
	local merged = { Shape = Enum.PartType.Ball }
	if props then
		for key, value in pairs(props) do
			merged[key] = value
		end
	end
	return part(parent, name, Vector3.new(diameter, diameter, diameter), cframe, material, color, merged)
end

local function label(onPart, face, text, textColor)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LabelGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = onPart
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Label"
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextColor3 = textColor or C.text
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.Parent = gui
	return textLabel
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- A tree with several overlapping leaf clusters (never a single ball on a stick)
local function tree(parent, basePosition, scale, leafColor)
	local m = model(parent, "Tree")
	local s = scale or 1
	local base = CFrame.new(basePosition)
	local main = leafColor or C.leaf
	local light = main:Lerp(Color3.new(1, 1, 1), 0.28)
	pillar(m, "Trunk", 1.5 * s, 8 * s, base * CFrame.new(0, 4 * s, 0), Enum.Material.SmoothPlastic, C.trunk)
	-- Big soft puffs: darker below, lighter on top, like a storybook tree
	local puffs = {
		{ Vector3.new(0, 9.5, 0), 9.5, main }, { Vector3.new(3.2, 9, 1.2), 6.5, main }, { Vector3.new(-3.2, 9.2, -1), 6.8, main },
		{ Vector3.new(0.8, 9, -3.2), 6, main }, { Vector3.new(-1, 12, 0.6), 6.5, light }, { Vector3.new(1.6, 12.6, -0.8), 4.6, light },
	}
	for index, puff in ipairs(puffs) do
		ball(m, "Leaves" .. index, puff[2] * s, base * CFrame.new(puff[1] * s), Enum.Material.SmoothPlastic, puff[3], { CanCollide = false })
	end
	return m
end

local function lampPost(parent, basePosition)
	local m = model(parent, "LampPost")
	local base = CFrame.new(basePosition)
	pillar(m, "Pole", 0.6, 9, base * CFrame.new(0, 4.5, 0), Enum.Material.Metal, C.metal)
	local bulb = ball(m, "Bulb", 1.8, base * CFrame.new(0, 9.6, 0), Enum.Material.Neon, C.lamp)
	local light = Instance.new("PointLight")
	light.Brightness = 1.2
	light.Range = 28
	light.Color = C.lamp
	light.Parent = bulb
	return m
end

local function bench(parent, cframe)
	local m = model(parent, "Bench")
	part(m, "Seat", Vector3.new(6, 0.5, 2), cframe * CFrame.new(0, 1.6, 0), Enum.Material.WoodPlanks, C.wood)
	part(m, "Back", Vector3.new(6, 2, 0.4), cframe * CFrame.new(0, 2.8, 0.8), Enum.Material.WoodPlanks, C.wood)
	part(m, "LegL", Vector3.new(0.5, 1.4, 1.8), cframe * CFrame.new(-2.5, 0.7, 0), Enum.Material.Metal, C.metal)
	part(m, "LegR", Vector3.new(0.5, 1.4, 1.8), cframe * CFrame.new(2.5, 0.7, 0), Enum.Material.Metal, C.metal)
	return m
end

------------------------------------------------------------------------
-- Clear the previous build and archive the old loose world
------------------------------------------------------------------------
local previous = Workspace:FindFirstChild(Config.WorldFolderName)
if previous then
	previous:Destroy()
end

if ARCHIVE_OLD_WORLD then
	local archive = nil
	for _, child in ipairs(Workspace:GetChildren()) do
		local keep = child:IsA("Terrain") or child:IsA("Camera")
		if not keep and (child:IsA("BasePart") or child:IsA("Model") or child:IsA("Folder")) then
			if not archive then
				archive = folder(ServerStorage, "OldWorld_Archive_" .. os.time())
			end
			child.Parent = archive
		end
	end
	if archive then
		print("[WorldBuild] Old world moved to ServerStorage." .. archive.Name .. " (" .. #archive:GetChildren() .. " objects)")
	end
end

local World = folder(Workspace, Config.WorldFolderName)
local destinations = folder(World, "PortalDestinations")

------------------------------------------------------------------------
-- Ground, street, sidewalks
------------------------------------------------------------------------
local groundFolder = folder(World, "Ground")
local street = Config.Street
local streetLength = street.EndX - street.StartX
local streetCenterX = (street.StartX + street.EndX) / 2
local lotCfg = Config.Lot

part(groundFolder, "WorldBase", Config.Ground.Size, CFrame.new(0, -1, 0), Enum.Material.Grass, C.grass)
part(groundFolder, "MainStreet", Vector3.new(streetLength, 0.3, street.Width),
	CFrame.new(streetCenterX, 0.15, 0), Enum.Material.Cobblestone, C.cobble)

local sidewalkWidth = lotCfg.FrontSetback - street.Width / 2
for _, side in ipairs({ 1, -1 }) do
	part(groundFolder, side == 1 and "SidewalkNorth" or "SidewalkSouth",
		Vector3.new(streetLength, 0.25, sidewalkWidth),
		CFrame.new(streetCenterX, 0.125, side * (street.Width / 2 + sidewalkWidth / 2)),
		Enum.Material.Limestone, C.sidewalk)
end

-- Invisible walls at the edge of the map
local half = Config.Ground.Size / 2
for name, info in pairs({
	BorderNorth = { Vector3.new(Config.Ground.Size.X, 40, 2), Vector3.new(0, 19, half.Z) },
	BorderSouth = { Vector3.new(Config.Ground.Size.X, 40, 2), Vector3.new(0, 19, -half.Z) },
	BorderEast = { Vector3.new(2, 40, Config.Ground.Size.Z), Vector3.new(half.X, 19, 0) },
	BorderWest = { Vector3.new(2, 40, Config.Ground.Size.Z), Vector3.new(-half.X, 19, 0) },
}) do
	part(groundFolder, name, info[1], CFrame.new(info[2]), Enum.Material.SmoothPlastic, C.grass, { Transparency = 1 })
end

------------------------------------------------------------------------
-- Spawn plaza (west end)
------------------------------------------------------------------------
local spawnFolder = folder(World, "SpawnPlaza")
local spawnPos = Config.Spawn.Position
local plazaSize = Config.Spawn.PlazaSize
part(spawnFolder, "Plaza", Vector3.new(plazaSize, 0.3, plazaSize), CFrame.new(spawnPos + Vector3.new(0, 0.15, 0)),
	Enum.Material.Marble, C.marble)

local spawnLocation = Instance.new("SpawnLocation")
spawnLocation.Name = "MainSpawn"
spawnLocation.Size = Vector3.new(10, 1, 10)
-- Face east, down the street toward the museum
spawnLocation.CFrame = CFrame.new(spawnPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, math.rad(-90), 0)
spawnLocation.Anchored = true
spawnLocation.Material = Enum.Material.Marble
spawnLocation.Color = C.cream
spawnLocation.TopSurface = Enum.SurfaceType.Smooth
spawnLocation.Neutral = true
spawnLocation.Parent = spawnFolder

local welcome = part(spawnFolder, "WelcomeSign", Vector3.new(0.5, 5, 14),
	CFrame.new(spawnPos + Vector3.new(-plazaSize / 2 + 1, 6, 0)), Enum.Material.WoodPlanks, C.darkWood)
label(welcome, Enum.NormalId.Right, "Welcome to CatBloom", C.cream)
for _, z in ipairs({ -6, 6 }) do
	pillar(spawnFolder, "SignPost", 0.8, 4, CFrame.new(spawnPos + Vector3.new(-plazaSize / 2 + 1, 2, z)),
		Enum.Material.Wood, C.darkWood)
end
for _, offset in ipairs({ Vector3.new(-12, 0, -13), Vector3.new(-12, 0, 13), Vector3.new(10, 0, -14), Vector3.new(10, 0, 14) }) do
	tree(spawnFolder, spawnPos + offset, 1, C.blossom)
end

------------------------------------------------------------------------
-- Street furniture: lamps and trees between the lots
------------------------------------------------------------------------
local streetFolder = folder(World, "StreetDetails")
for x = street.StartX + 20, street.EndX - 10, 40 do
	for _, side in ipairs({ 1, -1 }) do
		lampPost(streetFolder, Vector3.new(x, 0, side * (street.Width / 2 + 2)))
	end
end
for _, x in ipairs({ -74, 74, -126, 126 }) do
	for _, side in ipairs({ 1, -1 }) do
		tree(streetFolder, Vector3.new(x, 0, side * (lotCfg.FrontSetback + 6)), 0.9)
	end
end

------------------------------------------------------------------------
-- Garden lots
------------------------------------------------------------------------
local lotsFolder = folder(World, "GardenLots")

-- Grows everything under `inst` about a fixed point in the world, keeping each
-- piece's rotation and its distance from that point in proportion.
--
-- Used for the cottage, which is sized by a dozen hardcoded numbers with the
-- windows, chimney and door placed off them. Multiplying each of those by hand
-- is a dozen chances to mistype one. The front door is a sibling of the
-- Cottage model rather than a child, so it is scaled in the same call about
-- the same point, which is the only way the two stay lined up.
--
-- The pivot sits on the ground, so a scaled building grows upward and outward
-- and never ends up buried or hovering.
local function scaleAbout(inst, pivot, factor)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			d.Size = d.Size * factor
			d.CFrame = pivot * (rel - rel.Position + rel.Position * factor)
		end
	end
end

local function wedge(parent, name, size, cframe, material, color)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.Material = material
	p.Color = color
	p.Parent = parent
	return p
end

-- Doors open with a prompt so nobody is whisked away by brushing against one
local function doorPrompt(portal, actionText, objectText)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DoorPrompt"
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = portal
	return prompt
end

-- A log lying on the ground. Runs along X unless alongZ is set.
local function logPiece(parent, length, diameter, cframe, alongZ)
	local turn = alongZ and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()
	return part(parent, "Log", Vector3.new(length, diameter, diameter), cframe * turn, Enum.Material.SmoothPlastic, Color3.fromRGB(230, 208, 176),
		{ Shape = Enum.PartType.Cylinder, CanCollide = false })
end

-- Each lot is a little homestead: a cottage by the street whose front door leads
-- to the owner's museum, and a garden behind it. Rows the owner has not unlocked
-- stay as wild meadow (GardenLotManager shows and hides them).
local function buildLot(lotIndex)
	local lot = model(lotsFolder, "Lot_" .. lotIndex)
	lot:SetAttribute("LotIndex", lotIndex)
	lot:SetAttribute("OwnerUserId", 0)
	local base = Config.GetLotCFrame(lotIndex)
	local w, d = lotCfg.Width, lotCfg.Depth
	local rng = Random.new(lotIndex * 97)
	local soft = { CanCollide = false }

	local pad = part(lot, "Pad", Vector3.new(w, 0.2, d), base * CFrame.new(0, 0.1, d / 2), Enum.Material.Grass, C.lotGrass)
	lot.PrimaryPart = pad

	-- Border: hedges on three sides, a white picket fence along the street
	local fence = folder(lot, "Fence")
	local hedgeH = 2.6
	local backZ = Config.GetGardenBackZ(lotCfg.BasePlots)
	part(fence, "HedgeBack", Vector3.new(w, hedgeH, 1.6), base * CFrame.new(0, hedgeH / 2, backZ + 0.8), Enum.Material.SmoothPlastic, C.hedge)
	for _, side in ipairs({ -1, 1 }) do
		part(fence, "HedgeSide", Vector3.new(1.6, hedgeH, backZ + 1.6), base * CFrame.new(side * (w / 2 - 0.8), hedgeH / 2, (backZ + 1.6) / 2),
			Enum.Material.SmoothPlastic, C.hedge)
	end
	-- The street frontage. This was nineteen flat blocks standing in a line
	-- with a thin rail across them, which is the cheapest thing a fence can
	-- be and looked it. It is a low stone wall with a hedge growing behind
	-- now, which reads as a garden somebody has had for years.
	--
	-- The wall is built as a run of blocks with the capstones offset by half
	-- a block, so the joins do not line up and it does not read as one long
	-- extruded shape. Each block is nudged by a few hundredths off true,
	-- enough for the eye to catch that it was stacked rather than printed.
	local gateX, gateHalf = -9, 3
	local stoneH, capH = 1.9, 0.42
	local blockLen = 2.6

	local function wallRun(fromX, toX)
		local span = toX - fromX
		if span <= 0.4 then
			return
		end
		local count = math.max(1, math.floor(span / blockLen + 0.5))
		local len = span / count
		for i = 0, count - 1 do
			local cx = fromX + len * (i + 0.5)
			local lean = (rng:NextNumber() - 0.5) * 0.05
			part(fence, "WallStone", Vector3.new(len + 0.04, stoneH, 1.5),
				base * CFrame.new(cx, stoneH / 2, 0) * CFrame.Angles(0, lean, 0),
				Enum.Material.Cobblestone, C.stone)
		end
		-- Capstones, offset half a block so the seams never stack
		local capCount = count + 1
		local capLen = span / capCount
		for i = 0, capCount - 1 do
			local cx = fromX + capLen * (i + 0.5)
			part(fence, "WallCap", Vector3.new(capLen + 0.05, capH, 1.9),
				base * CFrame.new(cx, stoneH + capH / 2, 0),
				Enum.Material.Sandstone, C.cream, soft)
		end
	end

	wallRun(-w / 2, gateX - gateHalf)
	wallRun(gateX + gateHalf, w / 2)

	-- Hedge behind the wall, taller than it, so the two read as layers
	local frontHedgeH = 3.1
	for _, run in ipairs({ { -w / 2, gateX - gateHalf }, { gateX + gateHalf, w / 2 } }) do
		local span = run[2] - run[1]
		if span > 0.4 then
			part(fence, "HedgeFront", Vector3.new(span, frontHedgeH, 1.5),
				base * CFrame.new(run[1] + span / 2, frontHedgeH / 2, 1.5),
				Enum.Material.Grass, C.hedge)
			-- A few lumps along the top so it is not a flat green brick
			local lumps = math.max(2, math.floor(span / 3.4))
			for i = 0, lumps - 1 do
				local lx = run[1] + span * ((i + 0.5) / lumps)
				ball(fence, "HedgeTuft", 1.5 + rng:NextNumber() * 0.7,
					base * CFrame.new(lx + (rng:NextNumber() - 0.5) * 0.6,
						frontHedgeH - 0.2 + rng:NextNumber() * 0.2, 1.5),
					Enum.Material.Grass, C.hedge, soft)
			end
		end
	end

	-- Gate piers, squared off to match the wall rather than the old round posts
	for _, side in ipairs({ -1, 1 }) do
		local px = gateX + side * gateHalf
		part(fence, "GatePier", Vector3.new(1.7, 3.1, 1.7), base * CFrame.new(px, 1.55, 0),
			Enum.Material.Cobblestone, C.stone)
		part(fence, "GatePierCap", Vector3.new(2.1, 0.4, 2.1), base * CFrame.new(px, 3.3, 0),
			Enum.Material.Sandstone, C.cream, soft)
		ball(fence, "GatePierFinial", 0.85, base * CFrame.new(px, 3.85, 0),
			Enum.Material.Sandstone, C.cream, soft)
	end

	-- Name sign by the gate, faces the street. GardenLotManager writes the owner's name on it.
	pillar(lot, "SignPost", 0.5, 3.4, base * CFrame.new(-2.5, 1.7, 2.5), Enum.Material.Wood, C.darkWood)
	local sign = part(lot, "Sign", Vector3.new(7, 2.2, 0.35), base * CFrame.new(-2.5, 3.9, 2.2), Enum.Material.WoodPlanks, C.cream, soft)
	label(sign, Enum.NormalId.Front, "Open Garden Lot")

	-- Cottage
	local house = model(lot, "Cottage")
	local hw, hd, wallH, roofH = 18, 12, 9, 5.5
	local hc = base * CFrame.new(gateX, 0, 13)
	local frontZ = -hd / 2
	part(house, "Foundation", Vector3.new(hw + 1, 0.8, hd + 1), hc * CFrame.new(0, 0.4, 0), Enum.Material.Cobblestone, C.stone)
	part(house, "Walls", Vector3.new(hw, wallH, hd), hc * CFrame.new(0, wallH / 2 + 0.4, 0), Enum.Material.SmoothPlastic, C.plaster)
	for _, x in ipairs({ -hw / 2, hw / 2 }) do
		part(house, "CornerBeam", Vector3.new(0.8, wallH, 0.8), hc * CFrame.new(x, wallH / 2 + 0.4, frontZ), Enum.Material.Wood, C.darkWood, soft)
	end
	local roofY = wallH + 0.4 + roofH / 2
	wedge(house, "RoofFront", Vector3.new(hw + 2.4, roofH, hd / 2 + 1.4), hc * CFrame.new(0, roofY, -(hd / 4 + 0.7)),
		Enum.Material.Slate, C.roofTile)
	wedge(house, "RoofBack", Vector3.new(hw + 2.4, roofH, hd / 2 + 1.4), hc * CFrame.new(0, roofY, hd / 4 + 0.7) * CFrame.Angles(0, math.pi, 0),
		Enum.Material.Slate, C.roofTile)
	part(house, "Chimney", Vector3.new(2.2, 6, 2.2), hc * CFrame.new(5.5, wallH + 3.2, 2.5), Enum.Material.Brick, C.brick)
	part(house, "ChimneyCap", Vector3.new(2.8, 0.5, 2.8), hc * CFrame.new(5.5, wallH + 6.4, 2.5), Enum.Material.Cobblestone, C.stone, soft)

	-- Windows with flower boxes
	local blooms = { C.blossom, C.lavender, C.sunny }
	for _, x in ipairs({ -5.6, 5.6 }) do
		part(house, "WindowFrame", Vector3.new(3.8, 3.8, 0.3), hc * CFrame.new(x, 5.4, frontZ - 0.1), Enum.Material.Wood, C.darkWood, soft)
		local glass = part(house, "Window", Vector3.new(3, 3, 0.2), hc * CFrame.new(x, 5.4, frontZ - 0.25), Enum.Material.Neon, C.lamp, soft)
		glass.Transparency = 0.15
		part(house, "WindowBar", Vector3.new(0.25, 3, 0.1), hc * CFrame.new(x, 5.4, frontZ - 0.38), Enum.Material.Wood, C.darkWood, soft)
		part(house, "FlowerBox", Vector3.new(3.8, 0.8, 1), hc * CFrame.new(x, 3.2, frontZ - 0.6), Enum.Material.WoodPlanks, C.wood, soft)
		for k = -1, 1 do
			ball(house, "BoxBloom", 0.9, hc * CFrame.new(x + k * 1.1, 3.9, frontZ - 0.6), Enum.Material.SmoothPlastic, blooms[k + 2], soft)
		end
	end

	-- Front door. It leads into the owner's home (see HOME_INTERIOR.lua). The museum door is inside.
	-- Built at the old size and scaled with the house below, since it is a
	-- sibling of the Cottage model rather than part of it.
	local door = model(lot, "MuseumDoor")
	part(door, "Frame", Vector3.new(4.6, 7.4, 0.4), hc * CFrame.new(0, 4.1, frontZ - 0.1), Enum.Material.Wood, C.darkWood, soft)
	part(door, "Door", Vector3.new(3.8, 6.8, 0.3), hc * CFrame.new(0, 3.8, frontZ - 0.25), Enum.Material.WoodPlanks, C.lavender, soft)
	ball(door, "Knob", 0.5, hc * CFrame.new(1.3, 3.8, frontZ - 0.5), Enum.Material.Metal, C.sunny, soft)
	local plaque = part(door, "Plaque", Vector3.new(5, 1.3, 0.25), hc * CFrame.new(0, 8.4, frontZ - 0.2), Enum.Material.WoodPlanks, C.cream, soft)
	label(plaque, Enum.NormalId.Front, "Home")
	part(door, "Step", Vector3.new(5.6, 0.5, 2.4), hc * CFrame.new(0, 0.25, frontZ - 1.6), Enum.Material.Cobblestone, C.stone)
	part(door, "Doormat", Vector3.new(3.6, 0.1, 1.6), hc * CFrame.new(0, 0.55, frontZ - 1.5), Enum.Material.SmoothPlastic, C.blossom, soft)
	local lantern = ball(door, "Lantern", 0.9, hc * CFrame.new(-3, 6.6, frontZ - 0.6), Enum.Material.Neon, C.lamp, soft)
	local lanternLight = Instance.new("PointLight")
	lanternLight.Range = 14
	lanternLight.Brightness = 0.8
	lanternLight.Color = C.lamp
	lanternLight.Parent = lantern
	local portal = part(door, "Portal", Vector3.new(3.4, 6.6, 0.8), hc * CFrame.new(0, 3.9, frontZ - 0.8), Enum.Material.SmoothPlastic,
		C.lavender, { Transparency = 1, CanCollide = false })
	portal:SetAttribute("PortalType", "LotHome")
	doorPrompt(portal, "Go inside", "Home")
	CollectionService:AddTag(portal, Config.Tags.Portal)

	-- The cottage was 18 by 12 with a 9 high wall, which on a lot this size
	-- read as a shed. Forty percent up, about its own ground point so it
	-- grows up and out rather than sinking, and the door goes with it.
	local HOUSE_SCALE = 1.4
	scaleAbout(house, hc, HOUSE_SCALE)
	scaleAbout(door, hc, HOUSE_SCALE)

	-- Paths: flagstones from the gate to the door, stepping stones around to the garden
	local paths = folder(lot, "Path")
	part(paths, "FrontWalk", Vector3.new(4, 0.3, 5), base * CFrame.new(gateX, 0.15, 2.5), Enum.Material.Cobblestone, C.cobble)
	local stones = { { -5, 3.2 }, { -2, 4.4 }, { 1.2, 4 }, { 4, 5.4 }, { 6, 8 }, { 6.8, 11 }, { 6.4, 14 }, { 7, 17 }, { 6, 20 } }
	for _, point in ipairs(stones) do
		pillar(paths, "SteppingStone", rng:NextNumber(2.2, 3), 0.3,
			base * CFrame.new(point[1] + rng:NextNumber(-0.3, 0.3), 0.2, point[2]), Enum.Material.Slate, C.stone)
	end

	-- Yard details
	tree(lot, (base * CFrame.new(16, 0, 9)).Position, 0.8, lotIndex % 2 == 0 and C.blossom or C.leafLight)
	local barrel = model(lot, "RainBarrel")
	pillar(barrel, "Barrel", 3, 2.6, base * CFrame.new(15.5, 1.3, 20), Enum.Material.WoodPlanks, C.wood)
	pillar(barrel, "Water", 2.5, 0.2, base * CFrame.new(15.5, 2.62, 20), Enum.Material.SmoothPlastic, C.water)

	-- The garden fairy will live here
	local fairyHome = model(lot, "FairyHome")
	pillar(fairyHome, "Stem", 1.8, 2.4, base * CFrame.new(-17, 1.2, 21.5), Enum.Material.SmoothPlastic, C.cream)
	ball(fairyHome, "Cap", 4.4, base * CFrame.new(-17, 2.9, 21.5), Enum.Material.SmoothPlastic, C.mushroom, soft)
	for _, spot in ipairs({ { 1.2, 1.4, 0.6 }, { -1.3, 1.2, -0.4 }, { 0.2, 2.1, -0.9 } }) do
		ball(fairyHome, "Spot", 0.8, base * CFrame.new(-17 + spot[1], 2.9 + spot[2], 21.5 + spot[3]), Enum.Material.SmoothPlastic, C.picket, soft)
	end
	part(fairyHome, "TinyDoor", Vector3.new(0.7, 1.2, 0.15), base * CFrame.new(-17, 0.7, 20.6), Enum.Material.Wood, C.darkWood, soft)

	-- Garden plots: soil beds edged with logs. All 24 are built; the owner's
	-- allowance decides which rows show as beds and which stay wild.
	local plots = folder(lot, "Plots")
	local decor = folder(lot, "PlotDecor")
	local size = lotCfg.PlotSize
	local rows = lotCfg.ExpandedPlots / lotCfg.GridColumns
	for row = 1, rows do
		local bedRow = model(decor, "BedRow_" .. row)
		local wildRow = model(decor, "WildRow_" .. row)
		for column = 1, lotCfg.GridColumns do
			local slotIndex = (row - 1) * lotCfg.GridColumns + column
			local locked = slotIndex > lotCfg.BasePlots
			local center = base * CFrame.new(Config.GetPlotLocalPosition(slotIndex))
			local plot = part(plots, "Plot_" .. slotIndex, Vector3.new(size - 0.6, 0.6, size - 0.6), center * CFrame.new(0, 0.3, 0),
				Enum.Material.SmoothPlastic, C.bedSoil, { Transparency = locked and 1 or 0, CanCollide = not locked })
			plot:SetAttribute("SlotIndex", slotIndex)
			plot:SetAttribute("Locked", locked)

			-- Log edging and two furrows
			local half = size / 2 - 0.25
			logPiece(bedRow, size, 0.7, center * CFrame.new(0, 0.35, -half), false)
			logPiece(bedRow, size, 0.7, center * CFrame.new(0, 0.35, half), false)
			logPiece(bedRow, size, 0.7, center * CFrame.new(-half, 0.35, 0), true)
			logPiece(bedRow, size, 0.7, center * CFrame.new(half, 0.35, 0), true)
			for _, fz in ipairs({ -1.1, 1.1 }) do
				part(bedRow, "Furrow", Vector3.new(size - 1.6, 0.14, 0.5), center * CFrame.new(0, 0.64, fz), Enum.Material.SmoothPlastic, C.furrow, soft)
			end

			-- Wild meadow for rows not cleared yet
			for _ = 1, 3 do
				local h = rng:NextNumber(1.2, 2.4)
				part(wildRow, "Tuft", Vector3.new(0.5, h, 0.5),
					center * CFrame.new(rng:NextNumber(-2.2, 2.2), h / 2, rng:NextNumber(-2.2, 2.2))
						* CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)),
					Enum.Material.SmoothPlastic, C.wildGrass, soft)
			end
			if rng:NextNumber() < 0.6 then
				ball(wildRow, "Rock", rng:NextNumber(1, 1.8), center * CFrame.new(rng:NextNumber(-2, 2), 0.3, rng:NextNumber(-2, 2)),
					Enum.Material.Slate, C.stone, soft)
			end
			local fx, fz = rng:NextNumber(-2, 2), rng:NextNumber(-2, 2)
			part(wildRow, "WildStem", Vector3.new(0.15, 1.4, 0.15), center * CFrame.new(fx, 0.7, fz), Enum.Material.SmoothPlastic, C.leaf, soft)
			ball(wildRow, "WildBloom", 0.7, center * CFrame.new(fx, 1.5, fz), Enum.Material.SmoothPlastic, blooms[rng:NextInteger(1, 3)], soft)
		end
		if row * lotCfg.GridColumns <= lotCfg.BasePlots then
			for _, item in ipairs(wildRow:GetChildren()) do
				item.Transparency = 1
			end
		else
			for _, item in ipairs(bedRow:GetChildren()) do
				item.Transparency = 1
			end
		end
	end

	-- "Clear this land" sign. GardenLotManager moves it beside the next row for sale.
	local landZ = Config.GetPlotLocalPosition(lotCfg.BasePlots + 1).Z
	pillar(lot, "LandSignPost", 0.45, 3, base * CFrame.new(-17.5, 1.5, landZ - 1.6), Enum.Material.Wood, C.darkWood).Transparency = 1
	local landSign = part(lot, "LandSign", Vector3.new(6, 2.4, 0.3), base * CFrame.new(-16.5, 3.4, landZ - 2), Enum.Material.WoodPlanks, C.cream,
		{ CanCollide = false, Transparency = 1 })
	local landLabel = label(landSign, Enum.NormalId.Front, "Clear this land")
	landLabel.Visible = false
	local landPrompt = Instance.new("ProximityPrompt")
	landPrompt.ObjectText = "Wild land"
	landPrompt.ActionText = "Clear"
	landPrompt.HoldDuration = 0.6
	landPrompt.MaxActivationDistance = 10
	landPrompt.RequiresLineOfSight = false
	landPrompt.Enabled = false
	landPrompt.Parent = landSign

	return lot
end

for lotIndex = 1, lotCfg.Count do
	buildLot(lotIndex)
	task.wait()
end

------------------------------------------------------------------------
-- Shop (north side of the middle gap). Local +Z faces the street.
------------------------------------------------------------------------
local shop = model(World, "ShopBuilding")
local shopCF = CFrame.new(Config.Shop.Position) * CFrame.Angles(0, math.pi, 0)
local shopW, shopD, shopH = 26, 20, 13

part(shop, "Floor", Vector3.new(shopW, 1, shopD), shopCF * CFrame.new(0, 0.5, 0), Enum.Material.WoodPlanks, C.wood)
part(shop, "BackWall", Vector3.new(shopW, shopH, 1.5), shopCF * CFrame.new(0, 1 + shopH / 2, -shopD / 2), Enum.Material.WoodPlanks, C.cream)
for _, side in ipairs({ -1, 1 }) do
	part(shop, "SideWall", Vector3.new(1.5, shopH, shopD), shopCF * CFrame.new(side * shopW / 2, 1 + shopH / 2, 0),
		Enum.Material.WoodPlanks, C.cream)
	part(shop, "FrontWall", Vector3.new(9, shopH, 1.5), shopCF * CFrame.new(side * 8.5, 1 + shopH / 2, shopD / 2),
		Enum.Material.WoodPlanks, C.cream)
	part(shop, "Window", Vector3.new(5, 5, 0.3), shopCF * CFrame.new(side * 8.5, 7, shopD / 2 + 0.8), Enum.Material.Glass,
		C.window, { Transparency = 0.3 })
	-- Pitched roof, ridge runs front to back
	part(shop, "Roof", Vector3.new(15, 1, shopD + 4),
		shopCF * CFrame.new(side * 6.8, 1 + shopH + 2.2, 0) * CFrame.Angles(0, 0, math.rad(-side * 18)),
		Enum.Material.Slate, Color3.fromRGB(206, 150, 150))
end
part(shop, "DoorHeader", Vector3.new(8, shopH - 9, 1.5), shopCF * CFrame.new(0, 1 + 9 + (shopH - 9) / 2, shopD / 2),
	Enum.Material.WoodPlanks, C.cream)
part(shop, "Gable", Vector3.new(shopW, 3, 1.5), shopCF * CFrame.new(0, 1 + shopH + 1, shopD / 2), Enum.Material.WoodPlanks, C.cream)
part(shop, "GableBack", Vector3.new(shopW, 3, 1.5), shopCF * CFrame.new(0, 1 + shopH + 1, -shopD / 2), Enum.Material.WoodPlanks, C.cream)
part(shop, "Step", Vector3.new(10, 0.5, 3), shopCF * CFrame.new(0, 0.25, shopD / 2 + 1.5), Enum.Material.WoodPlanks, C.darkWood)
local shopFrontZ = Config.Shop.Position.Z - shopD / 2
part(shop, "Path", Vector3.new(6, 0.25, shopFrontZ - lotCfg.FrontSetback), CFrame.new(Config.Shop.Position.X, 0.125,
	(shopFrontZ + lotCfg.FrontSetback) / 2), Enum.Material.Cobblestone, C.cobble)

local shopDoor = part(shop, "Door", Vector3.new(8, 9, 0.7), shopCF * CFrame.new(0, 1 + 4.5, shopD / 2),
	Enum.Material.WoodPlanks, C.darkWood)
shopDoor:SetAttribute("OpenOffset", Vector3.new(8, 0, 0))
CollectionService:AddTag(shopDoor, Config.Tags.AutoDoor)

local shopSign = part(shop, "Sign", Vector3.new(14, 3, 0.5), shopCF * CFrame.new(0, 1 + shopH + 1, shopD / 2 + 1.1),
	Enum.Material.WoodPlanks, C.darkWood)
label(shopSign, Enum.NormalId.Back, "Whiskers' Seed Shop", C.cream)

local counter = part(shop, "Counter", Vector3.new(14, 3.5, 2.5), shopCF * CFrame.new(0, 1 + 1.75, -4), Enum.Material.WoodPlanks, C.darkWood)
local shopPrompt = Instance.new("ProximityPrompt")
shopPrompt.Name = "ShopPrompt"        -- GardenInteraction opens the shop screen for this name
shopPrompt.ActionText = "Browse"
shopPrompt.ObjectText = "Seed Shop"
shopPrompt.HoldDuration = 0.2
shopPrompt.MaxActivationDistance = 12
shopPrompt.RequiresLineOfSight = false
shopPrompt.Parent = counter
part(shop, "Shelf", Vector3.new(20, 8, 1.5), shopCF * CFrame.new(0, 1 + 4, -shopD / 2 + 1.6), Enum.Material.WoodPlanks, C.wood)
local shopLamp = ball(shop, "CeilingLamp", 2, shopCF * CFrame.new(0, shopH - 1, 0), Enum.Material.Neon, C.lamp)
local shopLight = Instance.new("PointLight")
shopLight.Range = 30
shopLight.Brightness = 1.5
shopLight.Color = C.lamp
shopLight.Parent = shopLamp
-- Where the shopkeeper NPC stands
part(shop, "ShopkeeperSpot", Vector3.new(2, 0.2, 2), shopCF * CFrame.new(0, 1.1, -6.5), Enum.Material.SmoothPlastic, C.lavender,
	{ Transparency = 1, CanCollide = false })

------------------------------------------------------------------------
-- Park (south side of the middle gap)
------------------------------------------------------------------------
local park = folder(World, "Park")
local parkPos = Config.Park.Position
part(park, "ParkPlaza", Vector3.new(40, 0.25, 40), CFrame.new(parkPos + Vector3.new(0, 0.125, 0)), Enum.Material.Cobblestone, C.sidewalk)
local fountain = model(park, "Fountain")
local fountainCF = CFrame.new(parkPos)
pillar(fountain, "Basin", 14, 1.6, fountainCF * CFrame.new(0, 0.8, 0), Enum.Material.Marble, C.marble)
pillar(fountain, "Water", 12.5, 0.4, fountainCF * CFrame.new(0, 1.5, 0), Enum.Material.Glass, C.water, nil).Transparency = 0.35
pillar(fountain, "Column", 2, 5, fountainCF * CFrame.new(0, 3.5, 0), Enum.Material.Marble, C.marble)
pillar(fountain, "Bowl", 6, 0.9, fountainCF * CFrame.new(0, 6.2, 0), Enum.Material.Marble, C.marble)
ball(fountain, "Finial", 1.8, fountainCF * CFrame.new(0, 7.4, 0), Enum.Material.Marble, C.cream)
for index, angle in ipairs({ 45, 135, 225, 315 }) do
	local rad = math.rad(angle)
	local spot = parkPos + Vector3.new(math.cos(rad) * 13, 0, math.sin(rad) * 13)
	bench(park, CFrame.lookAt(spot, parkPos))
	tree(park, parkPos + Vector3.new(math.cos(rad) * 22, 0, math.sin(rad) * 22), 1, index % 2 == 0 and C.blossom or C.leaf)
end

------------------------------------------------------------------------
-- Grand museum (east end). Local +Z faces west, back down the street.
------------------------------------------------------------------------
local museum = model(World, "MuseumBuilding")
local M = Config.Museum
local museumCF = CFrame.new(M.FrontX, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
local W, D, H = M.Width, M.Depth, M.Height
local podium = 3
local wallZ = -12                      -- Front wall. The portico sits between here and the steps.
local bodyCenterZ = wallZ - D / 2

-- Forecourt between the end of the street and the steps
part(museum, "Forecourt", Vector3.new(60, 0.3, M.FrontX - street.EndX + 2),
	museumCF * CFrame.new(0, 0.15, (M.FrontX - street.EndX) / 2), Enum.Material.Marble, C.marble)

for step = 1, 3 do
	part(museum, "Step" .. step, Vector3.new(46, step, 2), museumCF * CFrame.new(0, step / 2, 2 - 2 * step), Enum.Material.Marble, C.marble)
end
part(museum, "Podium", Vector3.new(W + 8, podium, D + 10), museumCF * CFrame.new(0, podium / 2, -4 - (D + 10) / 2), Enum.Material.Marble, C.marble)

-- Walls
local wallY = podium + H / 2
for _, side in ipairs({ -1, 1 }) do
	part(museum, "FrontWall", Vector3.new((W - 20) / 2, H, 2), museumCF * CFrame.new(side * (10 + (W - 20) / 4), wallY, wallZ),
		Enum.Material.Limestone, C.cream)
	part(museum, "SideWall", Vector3.new(2, H, D), museumCF * CFrame.new(side * (W / 2 - 1), wallY, bodyCenterZ),
		Enum.Material.Limestone, C.cream)
	for _, windowX in ipairs({ 20, 34 }) do
		part(museum, "Window", Vector3.new(6, 12, 0.4), museumCF * CFrame.new(side * windowX, podium + 12, wallZ + 1.1),
			Enum.Material.Glass, C.window, { Transparency = 0.25 })
	end
end
local doorHeight = 15
local header = part(museum, "EntranceHeader", Vector3.new(20, H - doorHeight, 2),
	museumCF * CFrame.new(0, podium + doorHeight + (H - doorHeight) / 2, wallZ), Enum.Material.Limestone, C.cream)
-- The sign sits on the front of the pediment, above the columns, so nothing hides it
local museumSign = part(museum, "Sign", Vector3.new(46, 4.4, 0.4), museumCF * CFrame.new(0, podium + H + 5.4, -0.8),
	Enum.Material.Marble, C.marble)
label(museumSign, Enum.NormalId.Back, "CATBLOOM MUSEUM")
part(museum, "BackWall", Vector3.new(W, H, 2), museumCF * CFrame.new(0, wallY, wallZ - D), Enum.Material.Limestone, C.cream)

-- Roof slab reaches forward over the columns so the columns visibly carry it
local roofY = podium + H + 1
part(museum, "Roof", Vector3.new(W + 6, 2, D + 14), museumCF * CFrame.new(0, roofY, wallZ - D / 2 + 6), Enum.Material.Slate, C.slate)

-- Six grand columns from the podium to the underside of the roof
for index = 0, 5 do
	local x = -37.5 + index * 15
	pillar(museum, "Column", 3.4, H - 3, museumCF * CFrame.new(x, podium + 1.5 + (H - 3) / 2, -6), Enum.Material.Marble, C.marble)
	part(museum, "ColumnBase", Vector3.new(4.6, 1.5, 4.6), museumCF * CFrame.new(x, podium + 0.75, -6), Enum.Material.Marble, C.marble)
	part(museum, "ColumnCapital", Vector3.new(4.8, 1.5, 4.8), museumCF * CFrame.new(x, podium + H - 0.75, -6), Enum.Material.Marble, C.marble)
end

-- Stepped pediment above the entrance
for layer = 0, 5 do
	part(museum, "Pediment" .. layer, Vector3.new(W + 6 - layer * 16, 2, 4),
		museumCF * CFrame.new(0, roofY + 2 + layer * 2, -3), Enum.Material.Limestone, C.cream)
end

-- Copper dome
pillar(museum, "DomeDrum", 30, 4, museumCF * CFrame.new(0, roofY + 3, bodyCenterZ), Enum.Material.Limestone, C.cream)
ball(museum, "Dome", 28, museumCF * CFrame.new(0, roofY + 5, bodyCenterZ), Enum.Material.Metal, C.copper)
ball(museum, "DomeFinial", 2.4, museumCF * CFrame.new(0, roofY + 19.6, bodyCenterZ), Enum.Material.Metal, C.copper)

-- Entrance: a portal into the player's own museum
part(museum, "DoorBacking", Vector3.new(20, doorHeight, 0.5), museumCF * CFrame.new(0, podium + doorHeight / 2, wallZ - 0.6),
	Enum.Material.SmoothPlastic, Color3.fromRGB(60, 50, 80))
local museumPortal = part(museum, "EntrancePortal", Vector3.new(19, doorHeight - 0.4, 1), museumCF * CFrame.new(0, podium + doorHeight / 2, wallZ),
	Enum.Material.Neon, C.lavender, { Transparency = 0.55, CanCollide = false })
museumPortal:SetAttribute("PortalType", "MuseumEntrance")
museumPortal.Transparency = 0.8
doorPrompt(museumPortal, "Go inside", "Your Museum").MaxActivationDistance = 16
CollectionService:AddTag(museumPortal, Config.Tags.Portal)

for _, side in ipairs({ -1, 1 }) do
	part(museum, "Hedge", Vector3.new(26, 4, 4), museumCF * CFrame.new(side * 38, 2, 4), Enum.Material.SmoothPlastic, C.leaf)
	tree(museum, (museumCF * CFrame.new(side * 56, 0, 10)).Position, 1.2, C.blossom)
	lampPost(museum, (museumCF * CFrame.new(side * 26, 0, 8)).Position)
end

-- Where players land if they leave the museum without a remembered return point
part(destinations, "MuseumExitFallback", Vector3.new(4, 1, 4), museumCF * CFrame.new(0, 0.5, 12) * CFrame.Angles(0, math.pi, 0),
	Enum.Material.SmoothPlastic, C.lavender, { Transparency = 1, CanCollide = false })

------------------------------------------------------------------------
-- Museum interior (far from the street, reached only by portal)
------------------------------------------------------------------------
local interior = model(World, "MuseumInterior")
local I = Config.MuseumInterior
local iCF = CFrame.new(I.Origin)
local iw, ih, id = I.Size.X, I.Size.Y, I.Size.Z

part(interior, "Floor", Vector3.new(iw, 1, id), iCF * CFrame.new(0, 0.5, 0), Enum.Material.Marble, C.marble)
part(interior, "Ceiling", Vector3.new(iw, 1, id), iCF * CFrame.new(0, 1 + ih + 0.5, 0), Enum.Material.SmoothPlastic, Color3.fromRGB(214, 206, 190))
part(interior, "WallNorth", Vector3.new(iw, ih, 2), iCF * CFrame.new(0, 1 + ih / 2, -id / 2), Enum.Material.Limestone, C.cream)
part(interior, "WallSouth", Vector3.new(iw, ih, 2), iCF * CFrame.new(0, 1 + ih / 2, id / 2), Enum.Material.Limestone, C.cream)
part(interior, "WallWest", Vector3.new(2, ih, id), iCF * CFrame.new(-iw / 2, 1 + ih / 2, 0), Enum.Material.Limestone, C.cream)
part(interior, "WallEast", Vector3.new(2, ih, id), iCF * CFrame.new(iw / 2, 1 + ih / 2, 0), Enum.Material.Limestone, C.cream)
part(interior, "CenterAisle", Vector3.new(8, 0.1, id - 4), iCF * CFrame.new(0, 1.05, 0), Enum.Material.Carpet, Color3.fromRGB(190, 150, 170))
part(interior, "CrossAisle", Vector3.new(iw - 4, 0.1, 8), iCF * CFrame.new(0, 1.05, 0), Enum.Material.Carpet, Color3.fromRGB(190, 150, 170))

for x = -iw / 2 + 20, iw / 2 - 20, 30 do
	for z = -id / 2 + 20, id / 2 - 20, 30 do
		local panel = part(interior, "LightPanel", Vector3.new(8, 0.4, 8), iCF * CFrame.new(x, 1 + ih - 0.2, z), Enum.Material.SmoothPlastic,
			Color3.fromRGB(255, 244, 214))
		local light = Instance.new("PointLight")
		light.Range = 34
		light.Brightness = 0.45
		light.Color = C.lamp
		light.Parent = panel
	end
end

-- Four wings, one per quadrant. Pedestals are named after MuseumConfig slot IDs
-- so a later script can place each donated item on the right pedestal.
local wingLayout = {
	{ id = "BotanicalHall", title = "Botanical Hall", sx = -1, sz = -1, tint = Color3.fromRGB(214, 236, 208) },
	{ id = "CatLounge", title = "Cat Lounge", sx = 1, sz = -1, tint = Color3.fromRGB(246, 226, 204) },
	{ id = "ButterflyConservatory", title = "Butterfly Conservatory", sx = -1, sz = 1, tint = Color3.fromRGB(208, 226, 244) },
	{ id = "SeasonalGallery", title = "Seasonal Gallery", sx = 1, sz = 1, tint = Color3.fromRGB(232, 214, 240) },
}

local museumConfig = nil
local museumConfigModule = ServerStorage:FindFirstChild("MuseumConfig")
if museumConfigModule then
	local ok, result = pcall(require, museumConfigModule)
	if ok then
		museumConfig = result
	end
end

local quadW, quadD = iw / 2 - 6, id / 2 - 6
for _, wing in ipairs(wingLayout) do
	local wingFolder = folder(interior, wing.id)
	local center = iCF * CFrame.new(wing.sx * (4 + quadW / 2), 0, wing.sz * (4 + quadD / 2))
	part(wingFolder, "WingFloor", Vector3.new(quadW, 0.1, quadD), center * CFrame.new(0, 1.05, 0), Enum.Material.Marble, wing.tint)
	-- North wings: sign on the far wall. South wings: sign hanging over the far edge of the wing.
	-- Both face the entrance, at different heights so neither hides the other.
	local signOffset = wing.sz == -1 and CFrame.new(0, 17, -(quadD / 2 + 2.4)) or CFrame.new(0, 11, -(quadD / 2 - 1))
	local sign = part(wingFolder, "WingSign", Vector3.new(22, 3.5, 0.5), center * signOffset,
		Enum.Material.WoodPlanks, C.darkWood)
	label(sign, Enum.NormalId.Back, wing.title, C.cream)

	local slotIds = {}
	local wingData = museumConfig and museumConfig.GetWing and museumConfig.GetWing(wing.id)
	if wingData then
		for _, section in ipairs(wingData.sections) do
			for _, slot in ipairs(section.displaySlots) do
				table.insert(slotIds, slot.slotId)
			end
		end
	end
	local columns = 8
	for index, slotId in ipairs(slotIds) do
		local column = (index - 1) % columns
		local row = math.floor((index - 1) / columns)
		local px = (column - (columns - 1) / 2) * 6.2
		local pz = (row - 1.5) * 8
		local pedestal = part(wingFolder, "Pedestal_" .. slotId, Vector3.new(3, 3, 3), center * CFrame.new(px, 2.5, pz),
			Enum.Material.Marble, C.cream)
		pedestal:SetAttribute("SlotId", slotId)
	end
end
if not museumConfig then
	warn("[WorldBuild] MuseumConfig not found in ServerStorage. Museum pedestals were skipped. Import the scripts and rerun.")
end

-- Curator desk at the center of the room: opens the museum collection screen
local desk = part(interior, "CuratorDesk", Vector3.new(10, 3.5, 4), iCF * CFrame.new(0, 1 + 1.75, 0), Enum.Material.WoodPlanks, C.darkWood)
local deskPrompt = Instance.new("ProximityPrompt")
deskPrompt.Name = "MuseumPrompt"      -- GardenInteraction opens the museum screen for this name
deskPrompt.ActionText = "View Collection"
deskPrompt.ObjectText = "Curator's Desk"
deskPrompt.HoldDuration = 0.2
deskPrompt.MaxActivationDistance = 14
deskPrompt.RequiresLineOfSight = false
deskPrompt.Parent = desk
part(interior, "CuratorSpot", Vector3.new(2, 0.2, 2), iCF * CFrame.new(0, 1.1, -3.5), Enum.Material.SmoothPlastic, C.lavender,
	{ Transparency = 1, CanCollide = false })

-- Arrival point just inside the south wall, facing into the room
part(destinations, "MuseumInteriorEntrance", Vector3.new(4, 1, 4), iCF * CFrame.new(0, 1.5, id / 2 - 14),
	Enum.Material.SmoothPlastic, C.lavender, { Transparency = 1, CanCollide = false })

-- Exit door on the south wall
local exitCF = iCF * CFrame.new(0, 1, id / 2 - 1.6)
part(interior, "ExitFrameL", Vector3.new(1.2, 13, 1.2), exitCF * CFrame.new(-6, 6.5, 0), Enum.Material.Marble, C.marble)
part(interior, "ExitFrameR", Vector3.new(1.2, 13, 1.2), exitCF * CFrame.new(6, 6.5, 0), Enum.Material.Marble, C.marble)
local exitLintel = part(interior, "ExitLintel", Vector3.new(13.2, 2, 1.2), exitCF * CFrame.new(0, 14, 0), Enum.Material.Marble, C.marble)
label(exitLintel, Enum.NormalId.Front, "Exit to Garden Street")
local exitPortal = part(interior, "ExitPortal", Vector3.new(10.8, 13, 0.8), exitCF * CFrame.new(0, 6.5, 0), Enum.Material.Neon,
	C.lavender, { Transparency = 0.55, CanCollide = false })
exitPortal:SetAttribute("PortalType", "MuseumExit")
exitPortal.Transparency = 0.8
doorPrompt(exitPortal, "Leave", "Garden Street").MaxActivationDistance = 14
CollectionService:AddTag(exitPortal, Config.Tags.Portal)

------------------------------------------------------------------------
-- Lighting: one of each effect, cozy and never dark
------------------------------------------------------------------------
for _, child in ipairs(Lighting:GetChildren()) do
	if child:IsA("Atmosphere") or child:IsA("BloomEffect") or child:IsA("SunRaysEffect") or child:IsA("ColorCorrectionEffect") then
		child:Destroy()
	end
end
Lighting.ClockTime = 10
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(150, 150, 155)
Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 165)
Lighting.GeographicLatitude = 35

local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.28
atmosphere.Offset = 0.25
atmosphere.Color = Color3.fromRGB(205, 222, 240)
atmosphere.Decay = Color3.fromRGB(190, 170, 205)
atmosphere.Glare = 0.2
atmosphere.Haze = 1.5
atmosphere.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.4
bloom.Size = 24
bloom.Threshold = 1
bloom.Parent = Lighting

local sunRays = Instance.new("SunRaysEffect")
sunRays.Intensity = 0.08
sunRays.Spread = 0.5
sunRays.Parent = Lighting

local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Brightness = 0.03
colorCorrection.Contrast = 0.05
colorCorrection.Saturation = 0.1
colorCorrection.TintColor = Color3.fromRGB(255, 247, 238)
colorCorrection.Parent = Lighting

------------------------------------------------------------------------
-- NPCs: the Curator greets new players and runs the museum, the Shopkeeper
-- stands at the shop counter. Each faces along the -Z of the CFrame given.
------------------------------------------------------------------------
local npcFolder = folder(World, "NPCs")
local DARK = Color3.fromRGB(60, 48, 44)

-- A part drawn as an ellipsoid, for round bodies that are not perfect spheres
local function egg(parent, name, size, cframe, color)
	local p = part(parent, name, size, cframe, Enum.Material.SmoothPlastic, color, { CanCollide = false })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function nameTag(head, displayName)
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 30)
	tag.StudsOffset = Vector3.new(0, 3, 0)
	tag.MaxDistance = 60
	tag.Parent = head
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = displayName
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = tag
end

-- The Curator is a round, bespectacled owl in a little bow tie
local function buildOwl(name, displayName, cf)
	local m = model(npcFolder, name)
	local soft = { CanCollide = false }
	local plastic = Enum.Material.SmoothPlastic
	local feather = Color3.fromRGB(156, 118, 90)
	local featherDark = Color3.fromRGB(120, 88, 66)
	local face = Color3.fromRGB(222, 190, 152)
	local belly = Color3.fromRGB(248, 236, 212)
	local beak = Color3.fromRGB(242, 172, 84)
	local gold = Color3.fromRGB(232, 190, 92)
	-- A flat disc facing forward (cylinders lie along X, so turn them to face -Z)
	local function disc(discName, diameter, thickness, at, color, material)
		return part(m, discName, Vector3.new(thickness, diameter, diameter), at * CFrame.Angles(0, math.rad(90), 0),
			material or plastic, color, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	end

	-- Unseen block so players cannot walk through her
	part(m, "Collider", Vector3.new(3, 5.6, 2.6), cf * CFrame.new(0, 2.8, 0), plastic, feather, { Transparency = 1 })
	egg(m, "Body", Vector3.new(3.6, 4, 3.2), cf * CFrame.new(0, 2.2, 0), feather)
	egg(m, "Belly", Vector3.new(2.6, 3, 1.2), cf * CFrame.new(0, 2, -1.15), belly)
	egg(m, "Tail", Vector3.new(1.5, 0.5, 1.7), cf * CFrame.new(0, 0.7, 1.5), featherDark)
	-- Little feather marks down the chest
	for _, mark in ipairs({ { -0.5, 2.7 }, { 0.5, 2.7 }, { 0, 2.2 }, { -0.5, 1.7 }, { 0.5, 1.7 } }) do
		egg(m, "ChestMark", Vector3.new(0.5, 0.3, 0.16), cf * CFrame.new(mark[1], mark[2], -1.72 + math.abs(mark[2] - 2.2) * 0.1), face)
	end
	for _, side in ipairs({ -1, 1 }) do
		egg(m, "Wing", Vector3.new(1, 2.8, 2.2), cf * CFrame.new(side * 1.75, 2.3, 0.1) * CFrame.Angles(0, 0, math.rad(side * 10)), featherDark)
		egg(m, "Foot", Vector3.new(1, 0.5, 1.4), cf * CFrame.new(side * 0.7, 0.25, -0.7), beak)
		-- Feathered ear tufts sweeping up and out
		egg(m, "Tuft", Vector3.new(0.6, 1.5, 0.6), cf * CFrame.new(side * 1.1, 6.25, 0) * CFrame.Angles(0, 0, math.rad(side * -28)), featherDark)
		-- Pale face discs, then round gold spectacles around big bright eyes
		egg(m, "FaceDisc", Vector3.new(1.9, 1.9, 0.5), cf * CFrame.new(side * 0.72, 5.02, -1.14), face)
		disc("GlassesRim", 1.56, 0.12, cf * CFrame.new(side * 0.72, 5.05, -1.44), gold, Enum.Material.Metal)
		disc("EyeWhite", 1.3, 0.14, cf * CFrame.new(side * 0.72, 5.05, -1.47), Color3.fromRGB(255, 252, 244))
		disc("Iris", 0.78, 0.1, cf * CFrame.new(side * 0.72, 5.05, -1.54), Color3.fromRGB(226, 160, 70))
		disc("Pupil", 0.46, 0.1, cf * CFrame.new(side * 0.72, 5.05, -1.58), DARK)
		ball(m, "Shine", 0.18, cf * CFrame.new(side * 0.72 - 0.14, 5.2, -1.64), plastic, Color3.new(1, 1, 1), soft)
		-- Spectacle arms reaching back over the ears
		part(m, "GlassesArm", Vector3.new(0.08, 0.08, 1.5), cf * CFrame.new(side * 1.5, 5.1, -0.72), Enum.Material.Metal, gold, soft)
		-- Bow tie halves
		egg(m, "BowTie", Vector3.new(0.9, 0.7, 0.4), cf * CFrame.new(side * 0.5, 3.75, -1.5), C.lavender)
	end
	part(m, "GlassesBridge", Vector3.new(0.36, 0.1, 0.1), cf * CFrame.new(0, 5.2, -1.5), Enum.Material.Metal, gold, soft)
	ball(m, "BowKnot", 0.4, cf * CFrame.new(0, 3.75, -1.6), plastic, Color3.fromRGB(170, 148, 210), soft)
	egg(m, "Beak", Vector3.new(0.46, 0.66, 0.6), cf * CFrame.new(0, 4.5, -1.5), beak)
	-- She always has a book tucked under one wing
	part(m, "BookPages", Vector3.new(0.3, 1.1, 0.9), cf * CFrame.new(1.72, 1.9, -0.95), plastic, C.cream, soft)
	part(m, "BookCover", Vector3.new(0.4, 1.2, 0.86), cf * CFrame.new(1.72, 1.9, -0.9), plastic, C.lavender, soft)
	local head = ball(m, "Head", 3, cf * CFrame.new(0, 5, 0), plastic, feather, soft)
	m.PrimaryPart = head
	nameTag(head, displayName)
	return m
end

-- Poppy the shopkeeper: a marmalade cat in a straw sun hat and a seed apron
local function buildCatKeeper(name, displayName, cf)
	local m = model(npcFolder, name)
	local soft = { CanCollide = false }
	local plastic = Enum.Material.SmoothPlastic
	local fur = Color3.fromRGB(240, 170, 96)
	local stripe = Color3.fromRGB(214, 132, 66)
	local cream = Color3.fromRGB(252, 240, 220)

	part(m, "Collider", Vector3.new(3, 5.6, 2.6), cf * CFrame.new(0, 2.8, 0), plastic, fur, { Transparency = 1 })
	egg(m, "Body", Vector3.new(3, 3.6, 2.6), cf * CFrame.new(0, 2, 0), fur)
	egg(m, "Chest", Vector3.new(1.8, 2, 0.8), cf * CFrame.new(0, 2.6, -1.05), cream)
	part(m, "Apron", Vector3.new(2.2, 1.9, 0.25), cf * CFrame.new(0, 1.5, -1.3), Enum.Material.SmoothPlastic, C.leafLight, soft)
	part(m, "ApronPocket", Vector3.new(1.1, 0.7, 0.15), cf * CFrame.new(0, 1.3, -1.46), Enum.Material.SmoothPlastic, C.cream, soft)
	egg(m, "Tail", Vector3.new(0.7, 2.6, 0.7), cf * CFrame.new(1.2, 1.9, 1.5) * CFrame.Angles(math.rad(-30), 0, math.rad(-20)), stripe)
	for _, side in ipairs({ -1, 1 }) do
		egg(m, "Paw", Vector3.new(0.9, 1.6, 0.9), cf * CFrame.new(side * 1.45, 2.4, -0.5) * CFrame.Angles(math.rad(25), 0, 0), fur)
		egg(m, "Foot", Vector3.new(1.1, 0.6, 1.4), cf * CFrame.new(side * 0.75, 0.3, -0.6), cream)
		-- Pointed ears poking through the hat brim
		wedge(m, "Ear", Vector3.new(0.5, 1.1, 0.9), cf * CFrame.new(side * 0.95, 6.35, 0) * CFrame.Angles(0, math.rad(side * 90), 0),
			plastic, stripe).CanCollide = false
		ball(m, "Eye", 0.42, cf * CFrame.new(side * 0.6, 5, -1.28), plastic, Color3.fromRGB(70, 110, 70), soft)
		ball(m, "Shine", 0.15, cf * CFrame.new(side * 0.6 - 0.1, 5.1, -1.46), plastic, Color3.new(1, 1, 1), soft)
		egg(m, "Cheek", Vector3.new(1, 0.8, 0.6), cf * CFrame.new(side * 0.45, 4.45, -1.25), cream)
		for k = -1, 1, 2 do
			part(m, "Whisker", Vector3.new(1.1, 0.05, 0.05), cf * CFrame.new(side * 1.25, 4.5 + k * 0.12, -1.2) * CFrame.Angles(0, 0, math.rad(side * k * 8)),
				plastic, cream, soft)
		end
	end
	ball(m, "Nose", 0.26, cf * CFrame.new(0, 4.66, -1.5), plastic, C.blossom, soft)
	for _, sx in ipairs({ -0.5, 0, 0.5 }) do
		part(m, "Stripe", Vector3.new(0.22, 0.12, 0.9), cf * CFrame.new(sx, 6.02 - math.abs(sx) * 0.2, -0.5), plastic, stripe, soft)
	end
	pillar(m, "HatBrim", 4.2, 0.2, cf * CFrame.new(0, 6.15, 0.2), plastic, C.sunny)
	pillar(m, "HatCrown", 2.2, 0.9, cf * CFrame.new(0, 6.6, 0.2), plastic, C.sunny)
	pillar(m, "HatBand", 2.3, 0.3, cf * CFrame.new(0, 6.4, 0.2), plastic, C.blossom)
	local head = ball(m, "Head", 2.9, cf * CFrame.new(0, 4.9, 0), plastic, fur, soft)
	m.PrimaryPart = head
	nameTag(head, displayName)
	return m
end

local function buildNpc(name, displayName, cf, style)
	if style.look == "owl" then
		return buildOwl(name, displayName, cf)
	end
	return buildCatKeeper(name, displayName, cf)
end

local curatorStyle = { look = "owl" }
local shopStyle = { look = "cat" }
local turnAround = CFrame.Angles(0, math.pi, 0)
-- Beside the path out of the spawn plaza, looking back at new arrivals
local curator = buildNpc("Curator", "Curator Bloom", CFrame.new(Config.Spawn.Position + Vector3.new(11, 0.2, 7)) * CFrame.Angles(0, math.rad(90), 0),
	curatorStyle)
buildNpc("CuratorAtDesk", "Curator Bloom", iCF * CFrame.new(0, 1, -3.5) * turnAround, curatorStyle)
buildNpc("CuratorAtMuseum", "Curator Bloom", museumCF * CFrame.new(13, podium, wallZ + 5) * turnAround, curatorStyle)
local shopkeeper = buildNpc("Shopkeeper", "Poppy the Shopkeeper", shopCF * CFrame.new(0, 1, -6.5) * turnAround, shopStyle)

-- Copies for dialogue portraits, kept in ReplicatedStorage so every client has them
local oldPortraits = ReplicatedStorage:FindFirstChild("NPCPortraits")
if oldPortraits then
	oldPortraits:Destroy()
end
local portraits = Instance.new("Folder")
portraits.Name = "NPCPortraits"
for _, source in ipairs({ curator, shopkeeper }) do
	local copy = source:Clone()
	copy:PivotTo(CFrame.new())
	copy.Parent = portraits
end
portraits.Parent = ReplicatedStorage

------------------------------------------------------------------------
-- Report
------------------------------------------------------------------------
local partCount = 0
for _, descendant in ipairs(World:GetDescendants()) do
	if descendant:IsA("BasePart") then
		partCount = partCount + 1
	end
end

ChangeHistoryService:SetWaypoint("After CatBloom world build")

print("[WorldBuild] Done. " .. partCount .. " parts in Workspace." .. Config.WorldFolderName)
print("[WorldBuild] Lots: " .. #lotsFolder:GetChildren()
	.. " | Portals: " .. #CollectionService:GetTagged(Config.Tags.Portal)
	.. " | Auto doors: " .. #CollectionService:GetTagged(Config.Tags.AutoDoor))
print("[WorldBuild] The place is NOT saved yet. Look it over, then save with File > Save.")
