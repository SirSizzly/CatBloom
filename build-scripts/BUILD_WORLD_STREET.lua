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
local Config = require(configModule)

ChangeHistoryService:SetWaypoint("Before CatBloom world build")

------------------------------------------------------------------------
-- Palette (cozy pastel)
------------------------------------------------------------------------
local C = {
	grass = Color3.fromRGB(126, 190, 110),
	lotGrass = Color3.fromRGB(150, 205, 125),
	cobble = Color3.fromRGB(196, 186, 170),
	sidewalk = Color3.fromRGB(226, 218, 200),
	soil = Color3.fromRGB(96, 68, 46),
	wood = Color3.fromRGB(176, 140, 100),
	darkWood = Color3.fromRGB(110, 80, 56),
	cream = Color3.fromRGB(245, 238, 222),
	marble = Color3.fromRGB(236, 230, 216),
	slate = Color3.fromRGB(120, 132, 140),
	copper = Color3.fromRGB(120, 178, 160),
	leaf = Color3.fromRGB(88, 160, 92),
	leafLight = Color3.fromRGB(128, 190, 110),
	blossom = Color3.fromRGB(246, 190, 210),
	trunk = Color3.fromRGB(120, 88, 62),
	lavender = Color3.fromRGB(200, 180, 235),
	lamp = Color3.fromRGB(255, 232, 176),
	water = Color3.fromRGB(140, 200, 228),
	window = Color3.fromRGB(170, 205, 235),
	metal = Color3.fromRGB(70, 72, 78),
	text = Color3.fromRGB(80, 60, 46),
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
	pillar(m, "Trunk", 1.6 * s, 9 * s, base * CFrame.new(0, 4.5 * s, 0), Enum.Material.Wood, C.trunk)
	local clusters = {
		{ Vector3.new(0, 11, 0), 9 }, { Vector3.new(3, 9.5, 1), 7 }, { Vector3.new(-3, 9.8, -1), 7.5 },
		{ Vector3.new(1, 10, -3), 6.5 }, { Vector3.new(-1, 9.4, 3), 6.5 }, { Vector3.new(0, 13.5, 0), 6 },
	}
	for index, cluster in ipairs(clusters) do
		ball(m, "Leaves" .. index, cluster[2] * s, base * CFrame.new(cluster[1] * s),
			Enum.Material.Grass, index % 2 == 0 and C.leafLight or (leafColor or C.leaf))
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

local function buildLot(lotIndex)
	local lot = model(lotsFolder, "Lot_" .. lotIndex)
	lot:SetAttribute("LotIndex", lotIndex)
	lot:SetAttribute("OwnerUserId", 0)
	local base = Config.GetLotCFrame(lotIndex)
	local w, d = lotCfg.Width, lotCfg.Depth

	local pad = part(lot, "Pad", Vector3.new(w, 0.2, d), base * CFrame.new(0, 0.1, d / 2), Enum.Material.Grass, C.lotGrass)
	lot.PrimaryPart = pad

	-- Garden path from the gate to the plots
	part(lot, "Path", Vector3.new(4, 0.25, lotCfg.FirstRowOffset - 4), base * CFrame.new(0, 0.125, (lotCfg.FirstRowOffset - 4) / 2),
		Enum.Material.Cobblestone, C.cobble)

	-- Fence: back, two sides, and a front with a gate gap in the middle
	local fence = folder(lot, "Fence")
	local railHeight, gate = 2.6, 10
	part(fence, "Back", Vector3.new(w, railHeight, 0.5), base * CFrame.new(0, railHeight / 2, d), Enum.Material.WoodPlanks, C.wood)
	for _, side in ipairs({ -1, 1 }) do
		part(fence, side == -1 and "Left" or "Right", Vector3.new(0.5, railHeight, d),
			base * CFrame.new(side * w / 2, railHeight / 2, d / 2), Enum.Material.WoodPlanks, C.wood)
		local frontLength = (w - gate) / 2
		part(fence, side == -1 and "FrontLeft" or "FrontRight", Vector3.new(frontLength, railHeight, 0.5),
			base * CFrame.new(side * (gate / 2 + frontLength / 2), railHeight / 2, 0), Enum.Material.WoodPlanks, C.wood)
		pillar(fence, "GatePost", 1, railHeight + 1.4, base * CFrame.new(side * gate / 2, (railHeight + 1.4) / 2, 0),
			Enum.Material.Wood, C.darkWood)
	end

	-- Name sign, faces the street. GardenLotManager writes the owner's name on it.
	pillar(lot, "SignPost", 0.7, 5, base * CFrame.new(-11, 2.5, 3.6), Enum.Material.Wood, C.darkWood)
	local sign = part(lot, "Sign", Vector3.new(9, 3, 0.4), base * CFrame.new(-11, 5.5, 3), Enum.Material.WoodPlanks, C.cream)
	label(sign, Enum.NormalId.Front, "Open Garden Lot")

	-- Little museum door: a portal into the owner's museum
	local door = model(lot, "MuseumDoor")
	local doorBase = base * CFrame.new(13, 0, 5)
	part(door, "PostL", Vector3.new(1, 9, 1), doorBase * CFrame.new(-3.2, 4.5, 0), Enum.Material.Marble, C.marble)
	part(door, "PostR", Vector3.new(1, 9, 1), doorBase * CFrame.new(3.2, 4.5, 0), Enum.Material.Marble, C.marble)
	local lintel = part(door, "Lintel", Vector3.new(8.4, 1.6, 1.2), doorBase * CFrame.new(0, 9.6, 0), Enum.Material.Marble, C.marble)
	label(lintel, Enum.NormalId.Front, "Museum")
	part(door, "Backing", Vector3.new(5.4, 8.6, 0.3), doorBase * CFrame.new(0, 4.5, 0.5), Enum.Material.SmoothPlastic,
		Color3.fromRGB(60, 50, 80))
	local portal = part(door, "Portal", Vector3.new(5.4, 8.6, 0.6), doorBase * CFrame.new(0, 4.5, 0), Enum.Material.Neon,
		C.lavender, { Transparency = 0.55, CanCollide = false })
	portal:SetAttribute("PortalType", "LotMuseum")
	CollectionService:AddTag(portal, Config.Tags.Portal)

	-- Plots. Slots above BasePlots start locked (Expanded Garden pass).
	local plots = folder(lot, "Plots")
	for slotIndex = 1, lotCfg.ExpandedPlots do
		local locked = slotIndex > lotCfg.BasePlots
		local plot = part(plots, "Plot_" .. slotIndex, Vector3.new(lotCfg.PlotSize, 0.8, lotCfg.PlotSize),
			base * CFrame.new(Config.GetPlotLocalPosition(slotIndex)) * CFrame.new(0, 0.4, 0),
			Enum.Material.Ground, C.soil, { Transparency = locked and 0.7 or 0 })
		plot:SetAttribute("SlotIndex", slotIndex)
		plot:SetAttribute("Locked", locked)
	end

	return lot
end

for lotIndex = 1, lotCfg.Count do
	buildLot(lotIndex)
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
CollectionService:AddTag(museumPortal, Config.Tags.Portal)

for _, side in ipairs({ -1, 1 }) do
	part(museum, "Hedge", Vector3.new(26, 4, 4), museumCF * CFrame.new(side * 38, 2, 4), Enum.Material.Grass, C.leaf)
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
