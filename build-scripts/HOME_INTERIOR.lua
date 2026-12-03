-- HOME_INTERIOR.lua
-- Builds the inside of the player's cottage: a living room and three rooms
-- that open as the home is expanded (see ReplicatedStorage/HomeConfig.lua).
--
--   Living Room   (level 1)  mantel and sideboard, 8 trophy spots
--   Trophy Room   (level 2)  east of the living room, 12 spots on sideboards
--   Sunroom       (level 3)  west of the living room, 8 plinths under glass
--   Hall of Fame  (level 4)  north of the living room, 12 plinths and
--                             four gallery shelves, 32 spots in all
--
-- Every display spot is a part named TrophySlot_<n>. HomeController on each
-- player's device stands trophies on them. Doorways to rooms the owner has
-- not built are closed by RoomLock_<level> models, which HomeController
-- hides for homes that have that room.
--
-- It also points every cottage door at the home instead of the museum.
-- Run it after BUILD_WORLD_STREET.lua. Safe to run again.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"):Clone())
local HomeConfig = require(ReplicatedStorage:WaitForChild("HomeConfig"):Clone())
local World = Workspace:FindFirstChild(WorldConfig.WorldFolderName)
if not World then
	return "World folder not found. Run BUILD_WORLD_STREET.lua first."
end

local old = World:FindFirstChild("HomeInterior")
if old then
	old:Destroy()
end
local home = Instance.new("Model")
home.Name = "HomeInterior"

local floorCF = CFrame.new(HomeConfig.Origin) * CFrame.new(0, 1, 0)
local H = 12          -- Ceiling height
local WALL_T = 1

-- The street is lit bright, so these draw lighter in game than they read here
local C = {
	plaster = Color3.fromRGB(130, 120, 102),
	sage = Color3.fromRGB(84, 106, 86),
	wood = Color3.fromRGB(76, 54, 40),
	woodDark = Color3.fromRGB(52, 37, 28),
	floor = Color3.fromRGB(100, 76, 56),
	tile = Color3.fromRGB(150, 146, 136),
	ceiling = Color3.fromRGB(120, 112, 98),
	lavender = Color3.fromRGB(112, 98, 146),
	rose = Color3.fromRGB(150, 92, 104),
	cream = Color3.fromRGB(176, 166, 146),
	stone = Color3.fromRGB(122, 118, 112),
	hearth = Color3.fromRGB(40, 36, 36),
	brass = Color3.fromRGB(182, 146, 86),
	lamp = Color3.fromRGB(255, 214, 160),
	fire = Color3.fromRGB(255, 150, 70),
	glass = Color3.fromRGB(206, 232, 226),
	leafA = Color3.fromRGB(70, 120, 78),
	leafB = Color3.fromRGB(92, 140, 92),
	pot = Color3.fromRGB(150, 96, 72),
	blossom = Color3.fromRGB(214, 140, 156),
	sunny = Color3.fromRGB(220, 186, 96),
	text = Color3.fromRGB(92, 72, 60),
	paper = Color3.fromRGB(240, 230, 208),
}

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
	p.Locked = true
	for key, value in pairs(props or {}) do
		p[key] = value
	end
	p.Parent = parent
	made = made + 1
	return p
end
local SOLID = { CanCollide = true }

-- An upright cylinder
local function disc(parent, name, diameter, height, cframe, color, material, props)
	local merged = { Shape = Enum.PartType.Cylinder }
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return part(parent, name, Vector3.new(height, diameter, diameter), cframe * CFrame.Angles(0, 0, math.rad(90)), color, material, merged)
end

local function ball(parent, name, diameter, cframe, color, material, props)
	local merged = { Shape = Enum.PartType.Ball }
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return part(parent, name, Vector3.new(diameter, diameter, diameter), cframe, color, material, merged)
end

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = home
	return f
end

local function label(onPart, face, text, color, pixels)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LabelGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels or 40
	gui.LightInfluence = 0.4
	gui.Parent = onPart
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Label"
	textLabel.Size = UDim2.new(1, -12, 1, -8)
	textLabel.Position = UDim2.new(0, 6, 0, 4)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextColor3 = color or C.text
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.FredokaOne
	textLabel.Parent = gui
	return textLabel
end

-- Facing helpers: a piece of furniture's front is its +Z side
local function facing(x, z, direction)
	local yaw = ({ south = 0, north = math.pi, west = -math.pi / 2, east = math.pi / 2 })[direction]
	return floorCF * CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
end

------------------------------------------------------------------------
-- Shell: floors, ceilings and walls
------------------------------------------------------------------------
local shell = folder("Shell")

local rooms = {
	Living = { x0 = -17, x1 = 17, z0 = -13, z1 = 13, floor = C.floor, floorMaterial = Enum.Material.WoodPlanks },
	Trophy = { x0 = 17, x1 = 41, z0 = -11, z1 = 11, floor = C.floor, floorMaterial = Enum.Material.WoodPlanks },
	Sun = { x0 = -41, x1 = -17, z0 = -11, z1 = 11, floor = C.tile, floorMaterial = Enum.Material.Cobblestone, glassRoof = true },
	Hall = { x0 = -18, x1 = 18, z0 = -43, z1 = -13, floor = C.floor, floorMaterial = Enum.Material.WoodPlanks },
}
for name, room in pairs(rooms) do
	local cx, cz = (room.x0 + room.x1) / 2, (room.z0 + room.z1) / 2
	local sx, sz = room.x1 - room.x0, room.z1 - room.z0
	part(shell, name .. "Floor", Vector3.new(sx + 1, 1, sz + 1), floorCF * CFrame.new(cx, -0.5, cz), room.floor, room.floorMaterial,
		{ CanCollide = true, CanQuery = true })
	if room.glassRoof then
		part(shell, name .. "Ceiling", Vector3.new(sx + 1, 0.6, sz + 1), floorCF * CFrame.new(cx, H + 0.3, cz), Color3.fromRGB(170, 200, 206),
			Enum.Material.Glass, { CanCollide = true, Transparency = 0.45 })
		for x = room.x0 + 6, room.x1 - 6, 6 do
			part(shell, "RoofBar", Vector3.new(0.5, 0.6, sz), floorCF * CFrame.new(x, H - 0.3, cz), C.paper, Enum.Material.SmoothPlastic)
		end
	else
		part(shell, name .. "Ceiling", Vector3.new(sx + 1, 1, sz + 1), floorCF * CFrame.new(cx, H + 0.5, cz), C.ceiling, Enum.Material.SmoothPlastic,
			{ CanCollide = true, CastShadow = true })
		for x = room.x0 + 6, room.x1 - 6, 6 do
			part(shell, "CeilingBeam", Vector3.new(0.9, 0.9, sz), floorCF * CFrame.new(x, H - 0.45, cz), C.woodDark, Enum.Material.Wood)
		end
	end
end

-- A wall from (x0, z0) to (x1, z1). door = { at, width, height } cuts a
-- framed doorway, with `at` measured along the wall from the first point.
local function wall(x0, z0, x1, z1, door, trim)
	local dx, dz = x1 - x0, z1 - z0
	local length = math.sqrt(dx * dx + dz * dz)
	local base = floorCF * CFrame.new(x0, 0, z0) * CFrame.Angles(0, math.atan2(-dz, dx), 0)
	trim = trim or C.sage
	local function block(name, from, to, bottom, top, color, material, thickness, solid)
		if to - from < 0.05 or top - bottom < 0.05 then
			return
		end
		part(shell, name, Vector3.new(to - from, top - bottom, thickness), base * CFrame.new((from + to) / 2, (bottom + top) / 2, 0),
			color, material, solid and { CanCollide = true, CastShadow = true } or nil)
	end
	local function dressed(from, to)
		block("Wall", from, to, 0, H, C.plaster, Enum.Material.Plaster, WALL_T, true)
		block("Wainscot", from, to, 0, 3.6, trim, Enum.Material.Wood, WALL_T + 0.3)
		block("Skirting", from, to, 0, 0.6, C.woodDark, Enum.Material.Wood, WALL_T + 0.6)
		block("Rail", from, to, 3.6, 3.85, C.woodDark, Enum.Material.Wood, WALL_T + 0.6)
		block("Crown", from, to, H - 0.7, H, C.woodDark, Enum.Material.Wood, WALL_T + 0.8)
	end
	if not door then
		dressed(0, length)
		return
	end
	local left, right = door.at - door.width / 2, door.at + door.width / 2
	dressed(0, left)
	dressed(right, length)
	block("Wall", left, right, door.height, H, C.plaster, Enum.Material.Plaster, WALL_T, true)
	block("Crown", left, right, H - 0.7, H, C.woodDark, Enum.Material.Wood, WALL_T + 0.8)
	block("DoorHead", left - 0.5, right + 0.5, door.height, door.height + 0.6, C.woodDark, Enum.Material.Wood, WALL_T + 0.7)
	block("DoorJamb", left - 0.5, left, 0, door.height, C.woodDark, Enum.Material.Wood, WALL_T + 0.7)
	block("DoorJamb", right, right + 0.5, 0, door.height, C.woodDark, Enum.Material.Wood, WALL_T + 0.7)
end

local SIDE_DOOR = { at = 13, width = 6, height = 8 }
local HALL_DOOR = { at = 18, width = 6, height = 9 }
-- Living room
wall(-17, 13, 17, 13)
wall(-18, -13, 18, -13, HALL_DOOR)
wall(17, -13, 17, 13, SIDE_DOOR)
wall(-17, -13, -17, 13, SIDE_DOOR)
-- Trophy Room
wall(17, -11, 41, -11)
wall(17, 11, 41, 11)
wall(41, -11, 41, 11)
-- Sunroom
wall(-41, -11, -17, -11, nil, C.cream)
wall(-41, 11, -17, 11, nil, C.cream)
wall(-41, -11, -41, 11, nil, C.cream)
-- Hall of Fame
wall(-18, -43, -18, -13)
wall(18, -43, 18, -13)
wall(-18, -43, 18, -43)

------------------------------------------------------------------------
-- Shared furniture
------------------------------------------------------------------------
local furniture = folder("Furniture")
local slots = folder("TrophySlots")

local function slot(slotId, cframe, scale)
	local marker = part(slots, "TrophySlot_" .. slotId, Vector3.new(1.4, 0.1, 1.4), cframe, C.brass, Enum.Material.Metal, { Transparency = 1 })
	marker:SetAttribute("SlotId", slotId)
	marker:SetAttribute("HomeLevel", HomeConfig.GetSlotLevel(slotId))
	marker:SetAttribute("Scale", scale or 1)
end

local function pendant(x, z, drop, range)
	local position = floorCF * CFrame.new(x, H - drop, z)
	local globe = ball(furniture, "PendantGlobe", 1.8, position, C.lamp, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = C.lamp
	light.Brightness = 1.3
	light.Range = range or 36
	light.Parent = globe
	part(furniture, "PendantRod", Vector3.new(0.18, drop - 0.9, 0.18), position * CFrame.new(0, (drop - 0.9) / 2 + 0.9, 0), C.brass, Enum.Material.Metal)
	part(furniture, "PendantCap", Vector3.new(1.2, 0.3, 1.2), position * CFrame.new(0, 1, 0), C.brass, Enum.Material.Metal)
end

local function rug(x, z, sizeX, sizeZ, color)
	part(furniture, "RugEdge", Vector3.new(sizeX + 0.8, 0.08, sizeZ + 0.8), floorCF * CFrame.new(x, 0.04, z), C.cream, Enum.Material.SmoothPlastic)
	part(furniture, "Rug", Vector3.new(sizeX, 0.12, sizeZ), floorCF * CFrame.new(x, 0.06, z), color, Enum.Material.SmoothPlastic)
end

local function plant(x, z, scale)
	local base = floorCF * CFrame.new(x, 0, z)
	disc(furniture, "Pot", 1.6 * scale, 1.5 * scale, base * CFrame.new(0, 0.75 * scale, 0), C.pot, Enum.Material.Slate, SOLID)
	ball(furniture, "Leaves", 2.4 * scale, base * CFrame.new(0, 2.5 * scale, 0), C.leafA, Enum.Material.Grass)
	ball(furniture, "Leaves", 1.7 * scale, base * CFrame.new(0.5 * scale, 3.6 * scale, 0.2 * scale), C.leafB, Enum.Material.Grass)
	ball(furniture, "Bloom", 0.6 * scale, base * CFrame.new(-0.7 * scale, 3.2 * scale, 0.7 * scale), C.blossom)
	ball(furniture, "Bloom", 0.6 * scale, base * CFrame.new(0.9 * scale, 2.6 * scale, 0.8 * scale), C.sunny)
end

-- A sideboard against a wall with a row of trophy spots on top
local SPACING = 2.4
local function sideboard(cframe, count, firstSlot)
	local length = count * SPACING + 0.8
	local back = cframe * CFrame.new(0, 0, 1.4)   -- Middle of the cabinet, clear of the wall
	part(furniture, "SideboardBody", Vector3.new(length, 2.5, 1.8), back * CFrame.new(0, 1.55, 0), C.wood, Enum.Material.Wood, SOLID)
	part(furniture, "SideboardTop", Vector3.new(length + 0.4, 0.25, 2.2), back * CFrame.new(0, 2.925, 0), C.woodDark, Enum.Material.Wood)
	part(furniture, "SideboardFoot", Vector3.new(length - 0.4, 0.3, 1.5), back * CFrame.new(0, 0.15, 0), C.woodDark, Enum.Material.Wood)
	for index = 1, count do
		local x = (index - (count + 1) / 2) * SPACING
		part(furniture, "SideboardDoor", Vector3.new(SPACING - 0.4, 1.9, 0.1), back * CFrame.new(x, 1.55, 0.93), C.woodDark, Enum.Material.Wood)
		ball(furniture, "SideboardKnob", 0.22, back * CFrame.new(x + SPACING / 2 - 0.5, 1.6, 1.02), C.brass, Enum.Material.Metal)
		slot(firstSlot + index - 1, back * CFrame.new(x, 3.05, 0))
	end
end

-- A free standing plinth with one trophy spot
local function plinth(cframe, slotId, scale)
	scale = scale or 1
	local wide = 1.9 * scale
	local tall = 2.5 + (scale - 1) * 1.5
	part(furniture, "PlinthFoot", Vector3.new(wide + 0.5, 0.4, wide + 0.5), cframe * CFrame.new(0, 0.2, 0), C.woodDark, Enum.Material.Wood, SOLID)
	part(furniture, "PlinthBody", Vector3.new(wide, tall, wide), cframe * CFrame.new(0, tall / 2 + 0.4, 0), C.wood, Enum.Material.Wood, SOLID)
	part(furniture, "PlinthPanel", Vector3.new(wide - 0.5, tall - 0.7, 0.1), cframe * CFrame.new(0, tall / 2 + 0.4, wide / 2 + 0.02), C.woodDark, Enum.Material.Wood)
	part(furniture, "PlinthCap", Vector3.new(wide + 0.4, 0.3, wide + 0.4), cframe * CFrame.new(0, tall + 0.55, 0), C.stone, Enum.Material.Marble)
	slot(slotId, cframe * CFrame.new(0, tall + 0.7, 0), scale)
end

-- A shelf on brackets against a wall, with one trophy spot per bay. Built
-- facing out of the wall, the same way the sideboards are.
local function shelf(cframe, count, firstSlot, height)
	height = height or 6.2
	local length = count * SPACING + 0.8
	local back = cframe * CFrame.new(0, height, 0.5)
	part(furniture, "ShelfPlank", Vector3.new(length, 0.3, 1.6), back, C.woodDark, Enum.Material.Wood)
	part(furniture, "ShelfLip", Vector3.new(length, 0.5, 0.2), back * CFrame.new(0, 0.1, 0.8), C.wood, Enum.Material.Wood)
	-- Brackets sit back against the wall and are the same wood as the plank.
	-- Brass ones hanging in the middle of the shelf read as pegs dangling off
	-- the front rather than as something holding it up.
	local function bracket(x)
		part(furniture, "ShelfBracket", Vector3.new(0.3, 1, 0.9),
			back * CFrame.new(x, -0.62, -0.45), C.woodDark, Enum.Material.Wood)
	end
	for index = 1, count do
		local x = (index - (count + 1) / 2) * SPACING
		if index % 2 == 1 then
			bracket(x - SPACING / 2)
		end
		slot(firstSlot + index - 1, back * CFrame.new(x, 0.3, 0))
	end
	bracket(length / 2 - 0.4)
end

local function window(cframe, wide, tall, sill)
	part(furniture, "WindowFrame", Vector3.new(wide + 0.8, tall + 0.8, 0.3), cframe * CFrame.new(0, sill + tall / 2, 0.2), C.paper, Enum.Material.SmoothPlastic)
	local pane = part(furniture, "WindowPane", Vector3.new(wide, tall, 0.35), cframe * CFrame.new(0, sill + tall / 2, 0.22), C.glass, Enum.Material.Glass,
		{ Transparency = 0.15 })
	part(furniture, "WindowBar", Vector3.new(0.25, tall, 0.45), cframe * CFrame.new(0, sill + tall / 2, 0.24), C.paper, Enum.Material.SmoothPlastic)
	part(furniture, "WindowBar", Vector3.new(wide, 0.25, 0.45), cframe * CFrame.new(0, sill + tall * 0.62, 0.24), C.paper, Enum.Material.SmoothPlastic)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Back
	light.Color = C.glass
	light.Brightness = 0.5
	light.Range = 18
	light.Angle = 120
	light.Parent = pane
end

local function banner(cframe, text, wide)
	local board = part(furniture, "Banner", Vector3.new(wide, 2, 0.3), cframe * CFrame.new(0, 9.4, 0.3), C.woodDark, Enum.Material.Wood)
	label(board, Enum.NormalId.Back, text, C.paper)
end

-- A door set into a wall. Returns the portal part in front of it.
local function wallDoor(cframe, doorColor, plaqueText, portalType, actionText, objectText)
	part(furniture, "DoorFrame", Vector3.new(5, 7.6, 0.4), cframe * CFrame.new(0, 3.8, 0.35), C.woodDark, Enum.Material.Wood)
	part(furniture, "Door", Vector3.new(4.2, 7.1, 0.3), cframe * CFrame.new(0, 3.55, 0.5), doorColor, Enum.Material.WoodPlanks)
	ball(furniture, "DoorKnob", 0.45, cframe * CFrame.new(1.5, 3.6, 0.78), C.brass, Enum.Material.Metal)
	part(furniture, "Doormat", Vector3.new(4, 0.1, 1.8), cframe * CFrame.new(0, 0.05, 2), C.rose, Enum.Material.SmoothPlastic)
	local plaque = part(furniture, "DoorPlaque", Vector3.new(5, 1.2, 0.25), cframe * CFrame.new(0, 8.5, 0.4), C.paper, Enum.Material.WoodPlanks)
	label(plaque, Enum.NormalId.Back, plaqueText)
	local portal = part(home, "Portal_" .. portalType, Vector3.new(4, 7, 1), cframe * CFrame.new(0, 3.5, 1.3), C.lavender, Enum.Material.SmoothPlastic,
		{ Transparency = 1 })
	portal:SetAttribute("PortalType", portalType)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DoorPrompt"
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = portal
	CollectionService:AddTag(portal, WorldConfig.Tags.Portal)
	return portal
end

------------------------------------------------------------------------
-- Living Room (level 1): slots 1 to 8
------------------------------------------------------------------------
rug(-2, -1.5, 22, 13, C.lavender)
pendant(-8, 0, 3.4, 34)
pendant(8, 0, 3.4, 34)

-- Fireplace on the north wall. Three spots on the mantel.
do
	local fp = facing(-10, -12.5, "south")
	part(furniture, "ChimneyBreast", Vector3.new(7, H, 1.3), fp * CFrame.new(0, H / 2, 0.65), C.stone, Enum.Material.Cobblestone, SOLID)
	part(furniture, "Firebox", Vector3.new(4, 3.6, 0.3), fp * CFrame.new(0, 1.8, 1.32), C.hearth, Enum.Material.Slate)
	part(furniture, "Hearth", Vector3.new(8, 0.4, 3), fp * CFrame.new(0, 0.2, 1.6), C.stone, Enum.Material.Slate, SOLID)
	part(furniture, "Mantel", Vector3.new(8.6, 0.45, 2.3), fp * CFrame.new(0, 5.4, 1.2), C.woodDark, Enum.Material.Wood)
	for _, x in ipairs({ -3.6, 3.6 }) do
		part(furniture, "MantelBracket", Vector3.new(0.6, 1, 1.4), fp * CFrame.new(x, 4.7, 1.1), C.woodDark, Enum.Material.Wood)
	end
	for index, x in ipairs({ -0.9, 0, 0.9 }) do
		part(furniture, "Log", Vector3.new(0.5, 0.5, 1.6), fp * CFrame.new(x, 0.65, 1.5) * CFrame.Angles(0, math.rad(index * 20 - 40), 0), C.woodDark, Enum.Material.Wood)
	end
	local flame = ball(furniture, "Fire", 1.2, fp * CFrame.new(0, 1.3, 1.5), C.fire, Enum.Material.Neon, { Transparency = 0.2 })
	ball(furniture, "Fire", 0.8, fp * CFrame.new(0.3, 1.9, 1.5), C.sunny, Enum.Material.Neon, { Transparency = 0.25 })
	local glow = Instance.new("PointLight")
	glow.Color = C.fire
	glow.Brightness = 1.2
	glow.Range = 20
	glow.Parent = flame
	for index, x in ipairs({ -2.7, 0, 2.7 }) do
		slot(index, fp * CFrame.new(x, 5.625, 1.25))
	end
	-- Sofa and table facing the fire
	local sofa = facing(-10, -2.5, "north")
	part(furniture, "SofaSeat", Vector3.new(7, 1.1, 2.6), sofa * CFrame.new(0, 1.05, 0), C.rose, Enum.Material.SmoothPlastic, SOLID)
	part(furniture, "SofaBack", Vector3.new(7, 2.4, 0.8), sofa * CFrame.new(0, 2.2, -1.2), C.rose, Enum.Material.SmoothPlastic, SOLID)
	for _, x in ipairs({ -3.9, 3.9 }) do
		part(furniture, "SofaArm", Vector3.new(0.9, 1.9, 2.8), sofa * CFrame.new(x, 1.45, 0), C.rose, Enum.Material.SmoothPlastic, SOLID)
	end
	part(furniture, "SofaBase", Vector3.new(7.6, 0.5, 2.6), sofa * CFrame.new(0, 0.25, 0), C.woodDark, Enum.Material.Wood)
	part(furniture, "Cushion", Vector3.new(1.5, 1.3, 0.6), sofa * CFrame.new(-2.3, 2.1, -0.6) * CFrame.Angles(math.rad(-12), 0, 0), C.cream, Enum.Material.SmoothPlastic)
	part(furniture, "Cushion", Vector3.new(1.5, 1.3, 0.6), sofa * CFrame.new(2.3, 2.1, -0.6) * CFrame.Angles(math.rad(-12), 0, 0), C.lavender, Enum.Material.SmoothPlastic)
	part(furniture, "CoffeeTable", Vector3.new(4, 0.3, 2), floorCF * CFrame.new(-10, 1.35, -6.6), C.woodDark, Enum.Material.Wood, SOLID)
	for _, corner in ipairs({ { -1.7, -0.7 }, { 1.7, -0.7 }, { -1.7, 0.7 }, { 1.7, 0.7 } }) do
		part(furniture, "TableLeg", Vector3.new(0.25, 1.2, 0.25), floorCF * CFrame.new(-10 + corner[1], 0.6, -6.6 + corner[2]), C.woodDark, Enum.Material.Wood)
	end
	disc(furniture, "Vase", 0.6, 0.8, floorCF * CFrame.new(-10, 1.9, -6.6), C.cream, Enum.Material.SmoothPlastic)
	ball(furniture, "VaseBloom", 0.7, floorCF * CFrame.new(-10, 2.6, -6.6), C.blossom)
end

-- The companion's bed, beside the sofa arm and facing the fire. The cat that
-- walks with the owner curls up here while they are home, and the owner taps
-- it to choose which cat that is. One shared piece of furniture: it carries
-- no player state, and CompanionCat on the server works out where to lay a
-- cat from the cushion's own bounding box, so moving it here is enough.
do
	local at = facing(-4.8, -5.5, "north")
	local bed = Instance.new("Model")
	bed.Name = "CompanionBed"
	bed:SetAttribute("CompanionBed", true)
	bed.Parent = furniture
	-- A wicker ring of short staves around a padded base
	disc(bed, "BedBase", 2.9, 0.3, at * CFrame.new(0, 0.15, 0), C.wood, Enum.Material.Wood, SOLID)
	for i = 1, 16 do
		local angle = (i / 16) * math.pi * 2
		local stave = part(bed, "BedRim", Vector3.new(0.62, 0.72, 0.28),
			at * CFrame.new(math.cos(angle) * 1.35, 0.5, math.sin(angle) * 1.35) * CFrame.Angles(0, -angle + math.pi / 2, 0),
			C.wood, Enum.Material.Wood)
		stave.CastShadow = true
	end
	local cushion = disc(bed, "BedCushion", 2.4, 0.5, at * CFrame.new(0, 0.5, 0), C.rose, Enum.Material.SmoothPlastic, { CanQuery = true })
	bed.PrimaryPart = cushion
	part(bed, "BedPillow", Vector3.new(1.3, 0.34, 0.7), at * CFrame.new(0, 0.85, -0.75) * CFrame.Angles(math.rad(-8), 0, 0), C.cream, Enum.Material.SmoothPlastic)
	-- A pawprint stitched into the cushion so the empty bed still reads as a cat's
	ball(bed, "BedStitch", 0.42, at * CFrame.new(0, 0.74, 0.1), C.cream, Enum.Material.SmoothPlastic)
	for _, toe in ipairs({ { -0.36, -0.3 }, { -0.13, -0.42 }, { 0.13, -0.42 }, { 0.36, -0.3 } }) do
		ball(bed, "BedStitch", 0.2, at * CFrame.new(toe[1], 0.74, toe[2] + 0.1), C.cream, Enum.Material.SmoothPlastic)
	end
end

-- Sideboard on the north wall, right of the hall door. Five spots.
sideboard(facing(10.2, -12.5, "south"), 5, 4)
plant(15, 11, 1)
plant(-15, 11, 1)

-- The guest book, on a lectern between the home plans and the garden door,
-- where a visitor passes it on the way in. It carries no prompt here: the
-- shared interior belongs to everybody inside, so the owner's device makes a
-- "Read" prompt and a visitor's device a "Sign" prompt, the way the bed does.
-- GuestBook on the server keeps the signatures.
do
	-- Facing south, into the room. It was built facing north, which put its
	-- reading face 1.6 studs from the back wall: you walked up to a lectern
	-- showing you its back and had to read the page through the wall.
	local at = facing(-4.8, 11.4, "south")
	local book = Instance.new("Model")
	book.Name = "GuestBook"
	book:SetAttribute("GuestBook", true)
	book.Parent = furniture
	part(book, "LecternPost", Vector3.new(0.5, 2.6, 0.5), at * CFrame.new(0, 1.3, 0), C.woodDark, Enum.Material.Wood, SOLID)
	disc(book, "LecternFoot", 1.6, 0.2, at * CFrame.new(0, 0.1, 0), C.woodDark, Enum.Material.Wood, SOLID)
	-- The slanted top, leaning toward the room
	local top = part(book, "LecternTop", Vector3.new(2.2, 0.16, 1.7), at * CFrame.new(0, 2.75, -0.1) * CFrame.Angles(math.rad(-22), 0, 0), C.wood, Enum.Material.Wood, SOLID)
	top.CastShadow = true
	part(book, "LecternLip", Vector3.new(2.2, 0.22, 0.14), at * CFrame.new(0, 2.45, -0.88) * CFrame.Angles(math.rad(-22), 0, 0), C.woodDark, Enum.Material.Wood)
	-- An open book: two pages and a spine
	local page = part(book, "GuestBookPage", Vector3.new(1.9, 0.12, 1.36), at * CFrame.new(0, 2.89, -0.08) * CFrame.Angles(math.rad(-22), 0, 0), C.paper, Enum.Material.SmoothPlastic, { CanQuery = true })
	book.PrimaryPart = page
	part(book, "GuestBookSpine", Vector3.new(0.08, 0.16, 1.36), at * CFrame.new(0, 2.9, -0.08) * CFrame.Angles(math.rad(-22), 0, 0), C.woodDark, Enum.Material.SmoothPlastic)
	-- Lines of writing, as thin dark strips
	for _, x in ipairs({ -0.5, 0.5 }) do
		for row = 1, 4 do
			part(book, "GuestBookLine", Vector3.new(0.6, 0.02, 0.05), at * CFrame.new(x, 2.96, -0.08) * CFrame.Angles(math.rad(-22), 0, 0) * CFrame.new(0, 0, -0.45 + row * 0.22), Color3.fromRGB(140, 120, 110), Enum.Material.SmoothPlastic)
		end
	end
	-- A quill in a pot on the lip
	part(book, "InkPot", Vector3.new(0.3, 0.3, 0.3), at * CFrame.new(0.95, 2.62, -0.6), C.woodDark, Enum.Material.Glass)
	part(book, "Quill", Vector3.new(0.06, 1.0, 0.18), at * CFrame.new(0.95, 3.1, -0.6) * CFrame.Angles(math.rad(10), 0, math.rad(-20)), C.cream, Enum.Material.SmoothPlastic)
end

-- South wall: the way out, the museum door and the home plans board
wallDoor(facing(0, 12.5, "north"), C.lavender, "Garden", "HomeExit", "Go outside", "Your garden")
wallDoor(facing(10, 12.5, "north"), C.sage, "Museum", "HomeToMuseum", "Go inside", "Museum")
do
	local at = facing(-10, 12.5, "north")
	part(furniture, "PlansFrame", Vector3.new(7.6, 5, 0.3), at * CFrame.new(0, 5.6, 0.35), C.woodDark, Enum.Material.Wood)
	local board = part(home, "HomePlans", Vector3.new(7, 4.4, 0.3), at * CFrame.new(0, 5.6, 0.45), C.paper, Enum.Material.SmoothPlastic, { CanQuery = true })
	label(board, Enum.NormalId.Back, "Home Plans\nGrow your cottage room by room")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlansPrompt"
	prompt.ActionText = "Look"
	prompt.ObjectText = "Home plans"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	part(furniture, "PlansTable", Vector3.new(5, 0.3, 1.8), at * CFrame.new(0, 2.6, 1.5), C.wood, Enum.Material.Wood, SOLID)
	for _, x in ipairs({ -2.2, 2.2 }) do
		part(furniture, "PlansTableLeg", Vector3.new(0.3, 2.45, 1.5), at * CFrame.new(x, 1.225, 1.5), C.woodDark, Enum.Material.Wood)
	end
	part(furniture, "Blueprint", Vector3.new(2.6, 0.06, 1.3), at * CFrame.new(-0.6, 2.78, 1.5) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(120, 150, 190),
		Enum.Material.SmoothPlastic)
end

-- Arrival point just inside the front door, facing into the room
local destinations = World:FindFirstChild("PortalDestinations")
if destinations then
	local previous = destinations:FindFirstChild("HomeInteriorEntrance")
	if previous then
		previous:Destroy()
	end
	local arrive = part(destinations, "HomeInteriorEntrance", Vector3.new(4, 1, 4), floorCF * CFrame.new(0, 0.5, 7), C.lavender, Enum.Material.SmoothPlastic,
		{ Transparency = 1 })
	arrive.Locked = true
end

------------------------------------------------------------------------
-- Trophy Room (level 2): slots 9 to 20
------------------------------------------------------------------------
rug(29, 0, 13, 11, C.rose)
pendant(29, 0, 3.4, 36)
sideboard(facing(29, -10.5, "south"), 4, 9)
sideboard(facing(40.5, 0, "west"), 4, 13)
sideboard(facing(29, 10.5, "north"), 4, 17)
banner(facing(40.5, 0, "west"), "Trophy Room", 9)
disc(furniture, "RoundTable", 4, 0.3, floorCF * CFrame.new(29, 2.4, 0), C.woodDark, Enum.Material.Wood, SOLID)
disc(furniture, "RoundTableStem", 0.7, 2.25, floorCF * CFrame.new(29, 1.125, 0), C.wood, Enum.Material.Wood)
disc(furniture, "Vase", 0.8, 1, floorCF * CFrame.new(29, 3.05, 0), C.cream, Enum.Material.SmoothPlastic)
ball(furniture, "VaseBloom", 0.8, floorCF * CFrame.new(28.7, 3.9, 0), C.lavender)
ball(furniture, "VaseBloom", 0.8, floorCF * CFrame.new(29.4, 4.1, 0.2), C.blossom)
plant(19.5, -8.8, 0.9)
plant(19.5, 8.8, 0.9)

------------------------------------------------------------------------
-- Sunroom (level 3): slots 21 to 28
------------------------------------------------------------------------
rug(-29, 0, 10, 8, C.sage)
pendant(-29, 0, 3.4, 36)
for index, x in ipairs({ -35, -29, -23 }) do
	plinth(facing(x, -8.4, "south"), 20 + index)
	plinth(facing(x, 8.4, "north"), 23 + index)
end
plinth(facing(-38.4, -3.2, "east"), 27)
plinth(facing(-38.4, 3.2, "east"), 28)
for _, x in ipairs({ -32, -26 }) do
	window(facing(x, -10.5, "south"), 4, 5, 5.6)
	window(facing(x, 10.5, "north"), 4, 5, 5.6)
end
window(facing(-40.5, 0, "east"), 4, 5, 5.6)
plant(-39, -9, 1.2)
plant(-39, 9, 1.2)
plant(-19.3, -9, 0.9)
plant(-19.3, 9, 0.9)
-- A garden bench in the middle
do
	local bench = facing(-29, 0, "east")
	part(furniture, "BenchSeat", Vector3.new(5, 0.4, 1.8), bench * CFrame.new(0, 1.5, 0), C.paper, Enum.Material.Wood, SOLID)
	part(furniture, "BenchBack", Vector3.new(5, 1.6, 0.3), bench * CFrame.new(0, 2.5, -0.8), C.paper, Enum.Material.Wood)
	for _, x in ipairs({ -2.2, 2.2 }) do
		part(furniture, "BenchLeg", Vector3.new(0.4, 1.3, 1.6), bench * CFrame.new(x, 0.65, 0), C.paper, Enum.Material.Wood)
	end
end

------------------------------------------------------------------------
-- Hall of Fame (level 4): slots 29 to 40
------------------------------------------------------------------------
rug(0, -28, 7, 26, C.lavender)
for _, z in ipairs({ -19, -28, -37 }) do
	pendant(0, z, 3, 36)
end
for index, z in ipairs({ -18, -23, -28, -33, -38 }) do
	plinth(facing(-14.6, z, "east"), 28 + index)
	plinth(facing(14.6, z, "west"), 33 + index)
end
plinth(facing(-6.5, -40.4, "south"), 39, 1.4)
plinth(facing(6.5, -40.4, "south"), 40, 1.4)

-- Slots 41 to 60: four gallery shelves along the side walls, above the
-- plinths. Added December 3 because 40 spots had to hold 76 achievements.
-- They all belong to the Hall of Fame on purpose: appending them to the top
-- room is the one place new spots can go without renumbering slots 1 to 40
-- and shuffling every trophy anybody has already placed. It also makes the
-- 200,000 Petal room the real payoff its name promises.
for index, z in ipairs({ -20.5, -34.5 }) do
	shelf(facing(-17.3, z, "east"), 5, 41 + (index - 1) * 5)
	shelf(facing(17.3, z, "west"), 5, 51 + (index - 1) * 5)
end

banner(facing(0, -42.5, "south"), "Hall of Fame", 9)
for _, x in ipairs({ -11.5, 11.5 }) do
	for _, z in ipairs({ -15.5, -40.5 }) do
		local base = floorCF * CFrame.new(x, 0, z)
		part(furniture, "ColumnBase", Vector3.new(2, 0.8, 2), base * CFrame.new(0, 0.4, 0), C.woodDark, Enum.Material.Wood, SOLID)
		disc(furniture, "Column", 1.3, H - 1.6, base * CFrame.new(0, 0.8 + (H - 1.6) / 2, 0), C.cream, Enum.Material.Marble, SOLID)
		part(furniture, "ColumnCap", Vector3.new(2, 0.8, 2), base * CFrame.new(0, H - 0.4, 0), C.brass, Enum.Material.Metal)
	end
end

------------------------------------------------------------------------
-- Closed doorways for rooms the owner has not built yet
------------------------------------------------------------------------
local locks = {
	{ level = 2, x = 17, z = 0, width = 6, height = 8 },
	{ level = 3, x = -17, z = 0, width = 6, height = 8 },
	{ level = 4, x = 0, z = -13, width = 6, height = 9 },
}
for _, lock in ipairs(locks) do
	local info = HomeConfig.Levels[lock.level]
	local model = Instance.new("Model")
	model.Name = "RoomLock_" .. lock.level
	model:SetAttribute("HomeLevel", lock.level)
	-- The front of the lock (-Z) looks into the living room
	local at = CFrame.lookAt((floorCF * CFrame.new(lock.x, 0, lock.z)).Position, (floorCF * CFrame.new(lock.x * 0.5, 0, lock.z * 0.5)).Position)
	part(model, "Boards", Vector3.new(lock.width, lock.height, 0.7), at * CFrame.new(0, lock.height / 2, 0), C.wood, Enum.Material.WoodPlanks,
		{ CanCollide = true, CastShadow = true })
	for _, y in ipairs({ 1.6, lock.height - 1.6 }) do
		part(model, "Brace", Vector3.new(lock.width, 0.7, 0.9), at * CFrame.new(0, y, 0), C.woodDark, Enum.Material.Wood)
	end
	local sign = part(model, "Sign", Vector3.new(4.8, 2.6, 0.2), at * CFrame.new(0, lock.height / 2, -0.55), C.paper, Enum.Material.SmoothPlastic)
	label(sign, Enum.NormalId.Front, info.room .. "\nAdd it at the Home Plans board")
	model.Parent = home
end

home.Parent = World

------------------------------------------------------------------------
-- Cottage doors on the street now lead home
------------------------------------------------------------------------
local doors = 0
local lots = World:FindFirstChild("GardenLots")
for _, lot in ipairs(lots and lots:GetChildren() or {}) do
	local door = lot:FindFirstChild("MuseumDoor")
	local portal = door and door:FindFirstChild("Portal")
	if portal then
		portal:SetAttribute("PortalType", "LotHome")
		local prompt = portal:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.ActionText = "Go inside"
			prompt.ObjectText = "Home"
		end
		local plaque = door:FindFirstChild("Plaque")
		local text = plaque and plaque:FindFirstChild("Label", true)
		if text then
			text.Text = "Home"
		end
		doors = doors + 1
	end
end

return "Home built: " .. made .. " parts, " .. HomeConfig.TotalSlots .. " trophy spots, " .. doors .. " cottage doors now lead home."
