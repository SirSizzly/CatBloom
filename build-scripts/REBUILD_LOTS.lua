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
	plaster = Color3.fromRGB(252, 243, 226),
	plasterLower = Color3.fromRGB(228, 212, 188),
	trim = Color3.fromRGB(150, 176, 148),
	shutter = Color3.fromRGB(164, 150, 196),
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

	-- Border: one low cobble wall the whole way round.
	--
	-- This used to be flat green slabs down the sides and the back with a
	-- stone wall only on the street frontage, and the two halves read as two
	-- different gardens. Worse, the green went muddy against the ground, so
	-- the lot looked like grass walled in by more grass. One material now,
	-- all four sides, and the garden sits inside something built.
	--
	-- A run is stacked blocks with the capstones offset by half a block, so
	-- the joins never line up and it does not read as one long extruded
	-- shape. Each block is nudged a few hundredths off true, enough for the
	-- eye to catch that it was stacked rather than printed.
	local fence = folder(lot, "Fence")
	local backZ = Config.GetGardenBackZ(lotCfg.BasePlots)
	local gateX, gateHalf = -9, 3
	local stoneH, capH = 1.9, 0.42
	local blockLen = 2.6
	local edgeX = w / 2 - 0.8

	local function wallRun(fromLocal, toLocal)
		local delta = toLocal - fromLocal
		local span = delta.Magnitude
		if span <= 0.4 then
			return
		end
		-- Blocks are built long on their own Z and then turned onto the run,
		-- so the same function lays the front, the back and both sides
		local dir = delta.Unit
		local yaw = math.atan2(dir.X, dir.Z)
		local count = math.max(1, math.floor(span / blockLen + 0.5))
		local len = span / count
		for i = 0, count - 1 do
			local p = fromLocal + dir * (len * (i + 0.5))
			local lean = (rng:NextNumber() - 0.5) * 0.05
			part(fence, "WallStone", Vector3.new(1.5, stoneH, len + 0.04),
				base * CFrame.new(p.X, stoneH / 2, p.Z) * CFrame.Angles(0, yaw + lean, 0),
				Enum.Material.Cobblestone, C.stone)
		end
		local capCount = count + 1
		local capLen = span / capCount
		for i = 0, capCount - 1 do
			local p = fromLocal + dir * (capLen * (i + 0.5))
			part(fence, "WallCap", Vector3.new(1.9, capH, capLen + 0.05),
				base * CFrame.new(p.X, stoneH + capH / 2, p.Z) * CFrame.Angles(0, yaw, 0),
				Enum.Material.Sandstone, C.cream, soft)
		end
	end

	-- Street frontage only, broken for the gate. The frontage never moves.
	-- The back and the two sides do move, every time the owner buys another
	-- square, so GardenLotManager.shapeLot lays those and relays them on
	-- every change. Building them here as well would leave a second wall
	-- standing where the garden used to end.
	wallRun(Vector3.new(-w / 2, 0, 0), Vector3.new(gateX - gateHalf, 0, 0))
	wallRun(Vector3.new(gateX + gateHalf, 0, 0), Vector3.new(w / 2, 0, 0))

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
	local HOUSE_SCALE = 1.4
	local hw, hd, wallH, roofH = 18, 12, 9, 5.5
	local hc = base * CFrame.new(gateX, 0, 13)
	local frontZ = -hd / 2
	part(house, "Foundation", Vector3.new(hw + 1, 0.8, hd + 1), hc * CFrame.new(0, 0.4, 0), Enum.Material.Cobblestone, C.stone)
	part(house, "Walls", Vector3.new(hw, wallH, hd), hc * CFrame.new(0, wallH / 2 + 0.4, 0), Enum.Material.SmoothPlastic, C.plaster)

	-- A flat cream box with a red lid read as a shed with a hat on. What a
	-- cottage needs is somewhere for the eye to stop: a painted band round
	-- the bottom, a timber beam under the eaves, and corner posts that look
	-- structural rather than decorative. All of it sits a hair proud of the
	-- wall so it catches its own shadow.
	part(house, "WallBase", Vector3.new(hw + 0.14, 2.6, hd + 0.14), hc * CFrame.new(0, 1.7, 0),
		Enum.Material.SmoothPlastic, C.plasterLower, soft)
	part(house, "WallBaseCap", Vector3.new(hw + 0.3, 0.26, hd + 0.3), hc * CFrame.new(0, 3.05, 0),
		Enum.Material.SmoothPlastic, C.cream, soft)
	part(house, "EavesBeam", Vector3.new(hw + 0.3, 0.55, hd + 0.3), hc * CFrame.new(0, wallH + 0.1, 0),
		Enum.Material.Wood, C.trim, soft)
	for _, x in ipairs({ -hw / 2, hw / 2 }) do
		part(house, "CornerBeam", Vector3.new(0.9, wallH, 0.9), hc * CFrame.new(x, wallH / 2 + 0.4, frontZ), Enum.Material.Wood, C.trim, soft)
		part(house, "CornerBeamBack", Vector3.new(0.9, wallH, 0.9), hc * CFrame.new(x, wallH / 2 + 0.4, -frontZ), Enum.Material.Wood, C.trim, soft)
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
		-- Shutters. Two small boards either side do more for a facade than
		-- any amount of extra trim, because they say somebody lives here.
		for _, side in ipairs({ -1, 1 }) do
			part(house, "Shutter", Vector3.new(1.1, 3.9, 0.22), hc * CFrame.new(x + side * 2.5, 5.4, frontZ - 0.16),
				Enum.Material.WoodPlanks, C.shutter, soft)
		end
		part(house, "WindowSill", Vector3.new(4.6, 0.3, 0.6), hc * CFrame.new(x, 3.5, frontZ - 0.35),
			Enum.Material.SmoothPlastic, C.cream, soft)
		part(house, "FlowerBox", Vector3.new(3.8, 0.8, 1), hc * CFrame.new(x, 3.2, frontZ - 0.6), Enum.Material.WoodPlanks, C.wood, soft)
		for k = -1, 1 do
			ball(house, "BoxBloom", 0.9, hc * CFrame.new(x + k * 1.1, 3.9, frontZ - 0.6), Enum.Material.SmoothPlastic, blooms[k + 2], soft)
		end
	end

	-- Front door. It leads into the owner's home (see HOME_INTERIOR.lua). The museum door is inside.
	--
	-- Built at HUMAN size and deliberately not scaled with the house. When
	-- the cottage went up forty percent the door went with it, which left a
	-- doorway nine and a half studs tall next to a character who is five. A
	-- door is the one thing in a building that has to stay the size of the
	-- person walking through it, because it is what the eye measures the
	-- whole house against. The house keeps its new bulk; the door tells you
	-- how big that bulk actually is.
	--
	-- Positions are pushed out to the scaled front wall by hand, since the
	-- wall moved when the house grew.
	local doorZ = frontZ * HOUSE_SCALE
	local door = model(lot, "MuseumDoor")
	part(door, "Frame", Vector3.new(4.0, 6.6, 0.4), hc * CFrame.new(0, 3.3, doorZ - 0.1), Enum.Material.Wood, C.darkWood, soft)
	part(door, "Door", Vector3.new(3.2, 6.0, 0.3), hc * CFrame.new(0, 3.0, doorZ - 0.25), Enum.Material.WoodPlanks, C.lavender, soft)
	ball(door, "Knob", 0.42, hc * CFrame.new(1.1, 3.0, doorZ - 0.5), Enum.Material.Metal, C.sunny, soft)
	local plaque = part(door, "Plaque", Vector3.new(4.2, 1.1, 0.25), hc * CFrame.new(0, 7.1, doorZ - 0.2), Enum.Material.WoodPlanks, C.cream, soft)
	label(plaque, Enum.NormalId.Front, "Home")
	part(door, "Step", Vector3.new(4.8, 0.45, 2.2), hc * CFrame.new(0, 0.22, doorZ - 1.5), Enum.Material.Cobblestone, C.stone)
	part(door, "Doormat", Vector3.new(3.0, 0.1, 1.4), hc * CFrame.new(0, 0.5, doorZ - 1.4), Enum.Material.SmoothPlastic, C.blossom, soft)
	-- A little porch roof. The door was a rectangle in a flat wall with a
	-- lamp next to it; a canopy gives it a shadow and somewhere to stand.
	part(door, "PorchBeam", Vector3.new(6.2, 0.4, 0.5), hc * CFrame.new(0, 7.0, doorZ - 0.5), Enum.Material.Wood, C.trim, soft)
	wedge(door, "PorchRoofLeft", Vector3.new(3.2, 1.1, 1.9), hc * CFrame.new(-1.6, 7.6, doorZ - 1.2),
		Enum.Material.Slate, C.roofTile, soft)
	wedge(door, "PorchRoofRight", Vector3.new(3.2, 1.1, 1.9), hc * CFrame.new(1.6, 7.6, doorZ - 1.2) * CFrame.Angles(0, math.pi, 0),
		Enum.Material.Slate, C.roofTile, soft)
	for _, side in ipairs({ -1, 1 }) do
		part(door, "PorchPost", Vector3.new(0.4, 6.8, 0.4), hc * CFrame.new(side * 2.9, 3.4, doorZ - 1.9), Enum.Material.Wood, C.trim, soft)
	end
	local lantern = ball(door, "Lantern", 0.8, hc * CFrame.new(-2.9, 6.0, doorZ - 0.6), Enum.Material.Neon, C.lamp, soft)
	local lanternLight = Instance.new("PointLight")
	lanternLight.Range = 14
	lanternLight.Brightness = 0.8
	lanternLight.Color = C.lamp
	lanternLight.Parent = lantern
	local portal = part(door, "Portal", Vector3.new(3.0, 5.8, 0.8), hc * CFrame.new(0, 3.0, doorZ - 0.8), Enum.Material.SmoothPlastic,
		C.lavender, { Transparency = 1, CanCollide = false })
	portal:SetAttribute("PortalType", "LotHome")
	doorPrompt(portal, "Go inside", "Home")
	CollectionService:AddTag(portal, Config.Tags.Portal)

	-- The cottage was 18 by 12 with a 9 high wall, which on a lot this size
	-- read as a shed. Forty percent up, about its own ground point so it
	-- grows up and out rather than sinking. The door is NOT scaled with it:
	-- see the note above the door.
	scaleAbout(house, hc, HOUSE_SCALE)

	-- Paths: flagstones from the gate to the door, stepping stones around to the garden
	local paths = folder(lot, "Path")
	part(paths, "FrontWalk", Vector3.new(4, 0.3, 5), base * CFrame.new(gateX, 0.15, 2.5), Enum.Material.Cobblestone, C.cobble)
	local stones = { { -5, 3.2 }, { -2, 4.4 }, { 1.2, 4 }, { 4, 5.4 }, { 6, 8 }, { 6.8, 11 }, { 6.4, 14 }, { 7, 17 }, { 6, 20 } }
	for _, point in ipairs(stones) do
		pillar(paths, "SteppingStone", rng:NextNumber(2.2, 3), 0.3,
			base * CFrame.new(point[1] + rng:NextNumber(-0.3, 0.3), 0.2, point[2]), Enum.Material.Slate, C.stone)
	end

	-- Yard details
	-- Clear of the cottage. At (16, 9) with the house forty percent bigger the
	-- canopy was inside the wall on six of the eight lots: the trunk was clear,
	-- the puffs that hang off it were not, which a footprint test centred on
	-- the model's pivot never saw. Moved out to the side and back.
	tree(lot, (base * CFrame.new(23, 0, 30)).Position, 0.8, lotIndex % 2 == 0 and C.blossom or C.leafLight)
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

	-- Garden plots: soil beds edged with logs, one group per square.
	--
	-- This used to be built a row at a time, with a bed row and a wild row
	-- for each, and the whole forty were laid out whether you owned them or
	-- not. From any height the garden read as a crop field and told you
	-- exactly how much land there was left to buy, which is the opposite of
	-- the thing being a reward. A square you do not own now has nothing on
	-- it at all: no bed, no meadow props, just lawn. It gets dug the moment
	-- you clear it.
	local plots = folder(lot, "Plots")
	local decor = folder(lot, "PlotDecor")
	local size = lotCfg.PlotSize
	for slotIndex = 1, lotCfg.ExpandedPlots do
		local locked = slotIndex > lotCfg.BasePlots
		local center = base * CFrame.new(Config.GetPlotLocalPosition(slotIndex))
		local plot = part(plots, "Plot_" .. slotIndex, Vector3.new(size - 0.6, 0.6, size - 0.6), center * CFrame.new(0, 0.3, 0),
			Enum.Material.SmoothPlastic, C.bedSoil, { Transparency = locked and 1 or 0, CanCollide = not locked })
		plot:SetAttribute("SlotIndex", slotIndex)
		plot:SetAttribute("Locked", locked)

		-- Log edging and two furrows, in their own group so one square can
		-- be shown or hidden without touching its neighbours
		local bed = model(decor, "Bed_" .. slotIndex)
		local half = size / 2 - 0.25
		logPiece(bed, size, 0.7, center * CFrame.new(0, 0.35, -half), false)
		logPiece(bed, size, 0.7, center * CFrame.new(0, 0.35, half), false)
		logPiece(bed, size, 0.7, center * CFrame.new(-half, 0.35, 0), true)
		logPiece(bed, size, 0.7, center * CFrame.new(half, 0.35, 0), true)
		for _, fz in ipairs({ -1.1, 1.1 }) do
			part(bed, "Furrow", Vector3.new(size - 1.6, 0.14, 0.5), center * CFrame.new(0, 0.64, fz), Enum.Material.SmoothPlastic, C.furrow, soft)
		end
		if locked then
			for _, item in ipairs(bed:GetDescendants()) do
				if item:IsA("BasePart") then
					item.Transparency = 1
				end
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
