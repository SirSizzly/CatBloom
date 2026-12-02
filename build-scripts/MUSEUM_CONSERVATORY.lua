-- MUSEUM_CONSERVATORY.lua
-- Turns the museum interior into a calm conservatory gallery: mahogany floor
-- and panelling, deep grey walls, deep red carpet, a glass roof on mahogany
-- beams, tall garden windows, brass lamps and potted greenery.
--
-- Every pedestal becomes a mahogany plinth with a dark stone top. Flowers,
-- cats and seasonal pieces stand under glass cases. Butterflies hang in
-- framed specimen cases lined with dark green felt.
--
-- Run it after BUILD_WORLD_STREET.lua. It restyles what is there and puts
-- everything it adds in MuseumInterior.ConservatoryDetail, so it is safe to
-- run again. Pedestals keep their names and positions.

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

local C = {
	mahogany = Color3.fromRGB(66, 34, 26),
	mahoganyDark = Color3.fromRGB(52, 26, 20),
	mahoganyLight = Color3.fromRGB(110, 54, 40),
	carpet = Color3.fromRGB(84, 10, 18),
	carpetDeep = Color3.fromRGB(60, 7, 13),
	wall = Color3.fromRGB(72, 74, 82),
	wallDeep = Color3.fromRGB(54, 56, 64),
	brass = Color3.fromRGB(182, 146, 86),
	stone = Color3.fromRGB(42, 42, 48),
	glass = Color3.fromRGB(206, 232, 236),
	window = Color3.fromRGB(196, 228, 212),
	felt = Color3.fromRGB(30, 48, 42),
	floorWood = Color3.fromRGB(96, 62, 42),
	standWood = Color3.fromRGB(62, 36, 26),
	standPanel = Color3.fromRGB(78, 46, 32),
	maroon = Color3.fromRGB(128, 20, 42),   -- Fabric draws dark, so this reads as deep maroon
	lamp = Color3.fromRGB(255, 206, 150),
	clay = Color3.fromRGB(196, 124, 92),
	leafA = Color3.fromRGB(64, 128, 78),
	leafB = Color3.fromRGB(92, 156, 96),
	leafC = Color3.fromRGB(48, 104, 70),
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

local function restyle(name, color, material, props)
	for _, item in ipairs(interior:GetDescendants()) do
		if item:IsA("BasePart") and item.Name == name and not item:IsDescendantOf(detail) then
			item.Color = color
			item.Material = material
			for key, value in pairs(props or {}) do
				item[key] = value
			end
		end
	end
end

------------------------------------------------------------------------
-- Room shell
------------------------------------------------------------------------
-- Warm wood planks across the whole room. The old wing floors are hidden so
-- the planks show, and maroon carpet runs only along the walkways.
restyle("Floor", C.floorWood, Enum.Material.WoodPlanks)
restyle("WingFloor", C.floorWood, Enum.Material.WoodPlanks, { Transparency = 1 })
restyle("CenterAisle", C.maroon, Enum.Material.Fabric)
restyle("CrossAisle", C.maroon, Enum.Material.Fabric)
for _, wallName in ipairs({ "WallNorth", "WallSouth", "WallWest", "WallEast" }) do
	restyle(wallName, C.wall, Enum.Material.Concrete)
end
-- The roof becomes glass, so daylight and the evening sky show through
restyle("Ceiling", Color3.fromRGB(150, 176, 186), Enum.Material.Glass, { Transparency = 0.45, CastShadow = true })
restyle("CuratorDesk", C.mahogany, Enum.Material.Wood)
restyle("ExitFrameL", C.mahogany, Enum.Material.Wood)
restyle("ExitFrameR", C.mahogany, Enum.Material.Wood)
restyle("ExitLintel", C.mahogany, Enum.Material.Wood)
restyle("WingSign", C.mahoganyDark, Enum.Material.Wood)
-- Signs on the north wall sat inside it. Bring them out in front of the panelling.
for _, sign in ipairs(interior:GetDescendants()) do
	if sign:IsA("BasePart") and sign.Name == "WingSign" and sign.Position.Z < I.Origin.Z - id / 2 + 1.6 then
		sign.CFrame = sign.CFrame + Vector3.new(0, 0, (I.Origin.Z - id / 2 + 2.2) - sign.Position.Z)
	end
end

local shell = Instance.new("Folder")
shell.Name = "Shell"
shell.Parent = detail

-- Maroon runners between the rows of stands in every wing, edged in brass
for _, floor in ipairs(interior:GetDescendants()) do
	if floor:IsA("BasePart") and floor.Name == "WingFloor" then
		local sx = floor.Size.X
		local base = floor.CFrame
		for _, z in ipairs({ -16, -8, 0, 8, 16 }) do
			part(shell, "Runner", Vector3.new(sx - 2, 0.1, 3.6), base * CFrame.new(0, 0, z), C.maroon, Enum.Material.Fabric)
			for _, side in ipairs({ -1, 1 }) do
				part(shell, "RunnerTrim", Vector3.new(sx - 2, 0.11, 0.14), base * CFrame.new(0, 0.01, z + side * 1.87), C.brass, Enum.Material.Metal)
			end
		end
	end
end
for _, aisle in ipairs(interior:GetChildren()) do
	if aisle:IsA("BasePart") and (aisle.Name == "CenterAisle" or aisle.Name == "CrossAisle") then
		local alongX = aisle.Size.X > aisle.Size.Z
		for _, side in ipairs({ -1, 1 }) do
			if alongX then
				part(shell, "RunnerTrim", Vector3.new(aisle.Size.X, 0.11, 0.16), aisle.CFrame * CFrame.new(0, 0.01, side * (aisle.Size.Z / 2 - 0.08)), C.brass, Enum.Material.Metal)
			else
				part(shell, "RunnerTrim", Vector3.new(0.16, 0.11, aisle.Size.Z), aisle.CFrame * CFrame.new(side * (aisle.Size.X / 2 - 0.08), 0.01, 0), C.brass, Enum.Material.Metal)
			end
		end
	end
end

-- Mahogany panelling: wainscot, chair rail, crown and pilasters on every wall
local walls = {
	{ cf = iCF * CFrame.new(0, FLOOR_Y, -id / 2 + 1), length = iw, name = "North" },
	{ cf = iCF * CFrame.new(0, FLOOR_Y, id / 2 - 1) * CFrame.Angles(0, math.pi, 0), length = iw, name = "South" },
	{ cf = iCF * CFrame.new(-iw / 2 + 1, FLOOR_Y, 0) * CFrame.Angles(0, math.pi / 2, 0), length = id, name = "West" },
	{ cf = iCF * CFrame.new(iw / 2 - 1, FLOOR_Y, 0) * CFrame.Angles(0, -math.pi / 2, 0), length = id, name = "East" },
}
-- In wall space: X runs along the wall, +Z points into the room
for _, wall in ipairs(walls) do
	part(shell, "Wainscot", Vector3.new(wall.length - 2, 6, 0.5), wall.cf * CFrame.new(0, 3, 0.25), C.mahogany, Enum.Material.Wood)
	part(shell, "Skirting", Vector3.new(wall.length - 2, 0.9, 0.8), wall.cf * CFrame.new(0, 0.45, 0.4), C.mahoganyDark, Enum.Material.Wood)
	part(shell, "ChairRail", Vector3.new(wall.length - 2, 0.35, 0.8), wall.cf * CFrame.new(0, 6.15, 0.4), C.brass, Enum.Material.Metal)
	part(shell, "Crown", Vector3.new(wall.length - 2, 1.4, 1.2), wall.cf * CFrame.new(0, ih - 0.7, 0.6), C.mahoganyDark, Enum.Material.Wood)
	local bays = math.floor(wall.length / 13)
	local bayWidth = wall.length / bays
	for index = 0, bays do
		local x = -wall.length / 2 + index * bayWidth
		-- No pilaster in front of the exit door on the south wall
		local clearOfDoor = wall.name ~= "South" or math.abs(x) > 8
		if math.abs(x) < wall.length / 2 - 1 and clearOfDoor then
			part(shell, "Pilaster", Vector3.new(1.6, ih, 0.9), wall.cf * CFrame.new(x, ih / 2, 0.45), C.mahogany, Enum.Material.Wood)
			part(shell, "PilasterCap", Vector3.new(2.2, 0.8, 1.2), wall.cf * CFrame.new(x, ih - 1.9, 0.6), C.brass, Enum.Material.Metal)
			-- A warm brass sconce on every other pilaster keeps the room gentle at night
			if index % 2 == 1 then
				part(shell, "SconceArm", Vector3.new(0.5, 0.3, 1), wall.cf * CFrame.new(x, 9.6, 1.2), C.brass, Enum.Material.Metal)
				local bulb = part(shell, "Sconce", Vector3.new(1.1, 1.1, 1.1), wall.cf * CFrame.new(x, 10.2, 1.7), C.lamp, Enum.Material.Neon,
					{ Shape = Enum.PartType.Ball })
				local glow = Instance.new("PointLight")
				glow.Color = C.lamp
				glow.Brightness = 0.7
				glow.Range = 20
				glow.Parent = bulb
			end
		end
	end
	-- Tall garden windows on the side walls, glowing with soft daylight
	if wall.name == "West" or wall.name == "East" then
		for index = 0, bays - 1 do
			local x = -wall.length / 2 + (index + 0.5) * bayWidth
			part(shell, "WindowFrame", Vector3.new(8.6, 13.6, 0.5), wall.cf * CFrame.new(x, 14.2, 0.2), C.mahoganyDark, Enum.Material.Wood)
			local pane = part(shell, "WindowPane", Vector3.new(7.6, 12.6, 0.55), wall.cf * CFrame.new(x, 14.2, 0.24), C.window, Enum.Material.Glass,
				{ Transparency = 0.2 })
			part(shell, "WindowBar", Vector3.new(0.3, 12.6, 0.7), wall.cf * CFrame.new(x, 14.2, 0.26), C.mahoganyDark, Enum.Material.Wood)
			part(shell, "WindowBar", Vector3.new(7.6, 0.3, 0.7), wall.cf * CFrame.new(x, 16.6, 0.26), C.mahoganyDark, Enum.Material.Wood)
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

-- Mahogany beams under the glass roof
for x = -iw / 2 + 13, iw / 2 - 13, 13 do
	part(shell, "RoofBeam", Vector3.new(1.2, 1.4, id - 2), iCF * CFrame.new(x, FLOOR_Y + ih - 0.7, 0), C.mahoganyDark, Enum.Material.Wood)
end
for z = -id / 2 + 12.5, id / 2 - 12.5, 12.5 do
	part(shell, "RoofBeam", Vector3.new(iw - 2, 1, 1), iCF * CFrame.new(0, FLOOR_Y + ih - 0.5, z), C.mahoganyDark, Enum.Material.Wood)
end

-- The old bright ceiling panels become warm brass pendant lamps
for _, panel in ipairs(interior:GetChildren()) do
	if panel:IsA("BasePart") and panel.Name == "LightPanel" then
		local spot = Vector3.new(panel.Position.X, I.Origin.Y + FLOOR_Y + ih - 6, panel.Position.Z)
		panel.Shape = Enum.PartType.Ball
		panel.Size = Vector3.new(2.6, 2.6, 2.6)
		panel.Position = spot
		panel.Material = Enum.Material.Neon
		panel.Color = C.lamp
		panel.CanCollide = false
		panel.CastShadow = false
		local light = panel:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = C.lamp
			light.Brightness = 1
			light.Range = 46
		end
		part(shell, "LampRod", Vector3.new(0.2, 4.6, 0.2), CFrame.new(spot + Vector3.new(0, 3.5, 0)), C.brass, Enum.Material.Metal)
		part(shell, "LampCap", Vector3.new(1.6, 0.4, 1.6), CFrame.new(spot + Vector3.new(0, 1.3, 0)), C.brass, Enum.Material.Metal)
	end
end

------------------------------------------------------------------------
-- Greenery
------------------------------------------------------------------------
local greenery = Instance.new("Folder")
greenery.Name = "Greenery"
greenery.Parent = detail
local rng = Random.new(77)

local function pottedPalm(position, scale)
	local base = CFrame.new(position)
	local pot = part(greenery, "Pot", Vector3.new(2.2 * scale, 2.6 * scale, 2.6 * scale), base * CFrame.new(0, 1.1 * scale, 0) * CFrame.Angles(0, 0, math.rad(90)),
		C.clay, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	pot.CanCollide = true
	part(greenery, "Trunk", Vector3.new(4 * scale, 0.5 * scale, 0.5 * scale), base * CFrame.new(0, 4 * scale, 0) * CFrame.Angles(0, 0, math.rad(90)),
		C.mahoganyLight, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	local leaves = { C.leafA, C.leafB, C.leafC }
	for index = 1, 7 do
		local angle = CFrame.Angles(0, math.rad(index * 51 + rng:NextInteger(-10, 10)), 0)
		part(greenery, "Frond", Vector3.new(0.5 * scale, 0.25 * scale, 4.4 * scale),
			base * CFrame.new(0, 6 * scale, 0) * angle * CFrame.Angles(math.rad(-24), 0, 0) * CFrame.new(0, 0, -2 * scale),
			leaves[index % 3 + 1], Enum.Material.SmoothPlastic)
	end
	part(greenery, "Crown", Vector3.new(1.6 * scale, 1.2 * scale, 1.6 * scale), base * CFrame.new(0, 6.1 * scale, 0), C.leafB,
		Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
end

local function fern(position, scale)
	local base = CFrame.new(position)
	part(greenery, "Pot", Vector3.new(1.4 * scale, 1.8 * scale, 1.8 * scale), base * CFrame.new(0, 0.7 * scale, 0) * CFrame.Angles(0, 0, math.rad(90)),
		C.clay, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
	local leaves = { C.leafA, C.leafB, C.leafC }
	for index = 1, 5 do
		local size = rng:NextNumber(1.3, 1.9) * scale
		part(greenery, "Leaves", Vector3.new(size, size * 0.8, size),
			base * CFrame.new(rng:NextNumber(-0.5, 0.5) * scale, (1.6 + rng:NextNumber(0, 0.7)) * scale, rng:NextNumber(-0.5, 0.5) * scale),
			leaves[index % 3 + 1], Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
	end
end

local origin = I.Origin + Vector3.new(0, FLOOR_Y, 0)
-- Palms in the four corners and where the aisles cross
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		pottedPalm(origin + Vector3.new(sx * (iw / 2 - 5), 0, sz * (id / 2 - 5)), 1.5)
		pottedPalm(origin + Vector3.new(sx * 8, 0, sz * 8), 1.1)
	end
end
-- Ferns between the windows and along the end walls
for _, sx in ipairs({ -1, 1 }) do
	for z = -id / 2 + 12.5, id / 2 - 12.5, 12.5 do
		fern(origin + Vector3.new(sx * (iw / 2 - 3.2), 0, z), 1.2)
	end
end
for x = -iw / 2 + 19.5, iw / 2 - 19.5, 13 do
	if math.abs(x) > 9 then
		fern(origin + Vector3.new(x, 0, -id / 2 + 3.2), 1.2)
		fern(origin + Vector3.new(x, 0, id / 2 - 3.2), 1.2)
	end
end
-- Leafy garlands hanging from the long beams
for x = -iw / 2 + 13, iw / 2 - 13, 13 do
	for z = -id / 2 + 9, id / 2 - 9, 6 do
		if rng:NextNumber() < 0.55 then
			local drop = rng:NextNumber(1.2, 2.6)
			part(greenery, "Garland", Vector3.new(1.3, drop, 1.3), CFrame.new(origin + Vector3.new(x, ih - 1.4 - drop / 2, z)),
				({ C.leafA, C.leafB, C.leafC })[rng:NextInteger(1, 3)], Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
		end
	end
end

------------------------------------------------------------------------
-- Plinths and cases
------------------------------------------------------------------------
local cases = Instance.new("Folder")
cases.Name = "Cases"
cases.Parent = detail

local pedestalCount = 0
for _, pedestal in ipairs(interior:GetDescendants()) do
	if pedestal:IsA("BasePart") and string.sub(pedestal.Name, 1, 9) == "Pedestal_" then
		pedestalCount = pedestalCount + 1
		-- A dark wood stand with visible grain and a raised panel on three sides
		pedestal.Material = Enum.Material.Wood
		pedestal.Color = C.standWood
		local half = pedestal.Size.X / 2
		for _, face in ipairs({ CFrame.Angles(0, 0, 0), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, -math.pi / 2, 0) }) do
			part(cases, "StandPanel", Vector3.new(2.2, 1.9, 0.12), pedestal.CFrame * face * CFrame.new(0, 0, -(half + 0.04)),
				C.standPanel, Enum.Material.Wood)
		end
		part(cases, "StandCornice", Vector3.new(3.5, 0.3, 3.5), pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2 - 0.15, 0),
			C.standWood, Enum.Material.Wood)
		local wingId = pedestal.Parent and pedestal.Parent.Name or ""
		local top = CFrame.new(pedestal.Position + Vector3.new(0, pedestal.Size.Y / 2, 0))
		part(cases, "PlinthFoot", Vector3.new(3.4, 0.5, 3.4), CFrame.new(pedestal.Position - Vector3.new(0, pedestal.Size.Y / 2 - 0.25, 0)),
			C.standWood, Enum.Material.Wood)
		part(cases, "PlinthTop", Vector3.new(3.3, 0.3, 3.3), top * CFrame.new(0, 0.15, 0), C.stone, Enum.Material.Marble)
		if wingId == "ButterflyConservatory" then
			-- A framed specimen case: dark felt lining, dark wood frame, glass front.
			-- The board stands at the back and the case opens toward the entrance (+Z).
			pedestal:SetAttribute("CaseStyle", "specimen")
			local centre = top * CFrame.new(0, 0.3 + 1.5, 0)
			part(cases, "CaseBoard", Vector3.new(2.7, 2.7, 0.14), centre * CFrame.new(0, 0, -0.45), C.felt, Enum.Material.Fabric)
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
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					part(cases, "CasePost", Vector3.new(0.12, height, 0.12), centre * CFrame.new(sx * 1.45, 0, sz * 1.45), C.brass, Enum.Material.Metal)
				end
			end
			part(cases, "CaseLid", Vector3.new(3.1, 0.14, 3.1), centre * CFrame.new(0, height / 2 + 0.07, 0), C.brass, Enum.Material.Metal)
		end
		if pedestalCount % 20 == 0 then
			task.wait()
		end
	end
end

-- Brass edge on the curator's desk
for _, desk in ipairs(interior:GetChildren()) do
	if desk:IsA("BasePart") and desk.Name == "CuratorDesk" then
		part(shell, "DeskTop", Vector3.new(desk.Size.X + 0.4, 0.25, desk.Size.Z + 0.4), desk.CFrame * CFrame.new(0, desk.Size.Y / 2 + 0.12, 0),
			C.mahoganyDark, Enum.Material.Wood)
		part(shell, "DeskTrim", Vector3.new(desk.Size.X + 0.5, 0.12, desk.Size.Z + 0.5), desk.CFrame * CFrame.new(0, desk.Size.Y / 2 - 0.1, 0),
			C.brass, Enum.Material.Metal)
	end
end

detail.Parent = interior
return "Conservatory restyle done: " .. made .. " parts added, " .. pedestalCount .. " plinths cased."
