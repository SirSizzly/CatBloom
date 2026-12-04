-- REBUILD_LOTS.lua
-- Rebuilds ONLY Workspace.CatBloomWorld.GardenLots, in place.
--
-- WHY THIS EXISTS. BUILD_WORLD_STREET.lua is the script that knows how to
-- build a lot, but it opens by destroying the whole CatBloomWorld folder and
-- then puts back seven of its fourteen parts. The seven it does not put back
-- are MuseumInterior, StreetLife, HomeInterior, Scenery, MuseumBuilding,
-- Barriers and ShopBuilding: about 5,400 objects, including the entire museum
-- and every one of the 90 foraging anchors. Running it to resize a lot would
-- have taken all of that with it.
--
-- So this is the lot building code from that script and nothing else. It
-- touches one folder. Everything outside GardenLots is left exactly alone.
--
-- HOW TO RUN: Roblox Studio, Edit mode, through the MCP run-code tool.
-- REQUIRES: ReplicatedStorage.WorldConfig, and an existing CatBloomWorld.
--
-- WHAT SURVIVES A RERUN: player data is untouched. Plantings and decorations
-- are saved against the player, not against these parts, and decorations are
-- stored in lot space so they follow their lot wherever it moves.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local configModule = ReplicatedStorage:FindFirstChild("WorldConfig")
assert(configModule, "WorldConfig is missing from ReplicatedStorage.")
-- A copy, so an edit made this session is picked up past Studio's module cache
local Config = require(configModule:Clone())

local World = Workspace:FindFirstChild(Config.WorldFolderName)
assert(World, "CatBloomWorld is not in Workspace. Run the full world build first.")

ChangeHistoryService:SetWaypoint("Before CatBloom lot rebuild")

local lotCfg = Config.Lot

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
-- Garden lots
------------------------------------------------------------------------
local existing = World:FindFirstChild("GardenLots")
if existing then
	existing:Destroy()
end
local lotsFolder = Instance.new("Folder")
lotsFolder.Name = "GardenLots"
lotsFolder.Parent = World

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

ChangeHistoryService:SetWaypoint("CatBloom lots rebuilt")
print(("[RebuildLots] %d lots, %d by %d, rebuilt. Nothing outside GardenLots was touched.")
	:format(#lotsFolder:GetChildren(), lotCfg.Width, lotCfg.Depth))
return ("rebuilt %d lots"):format(#lotsFolder:GetChildren())
