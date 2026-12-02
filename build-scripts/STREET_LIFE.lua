-- STREET_LIFE.lua
-- Dresses the outdoors so the street feels lived in: a flowered welcome
-- arch, a proper fountain in the park, flower carts, benches and lanterns,
-- bunting over the street, flower baskets on the lamp posts, flower beds,
-- a wishing well, big oak trees, windmills on the horizon, hot air balloons
-- in the sky and smoke from the cottage chimneys.
--
-- Run it after BUILD_WORLD_STREET.lua and WORLD_ATMOSPHERE.lua. Everything
-- it adds lives in CatBloomWorld.StreetLife, so it is safe to run again.
-- It uses the Scene_ and Decor_ meshes in ReplicatedStorage.Assets and
-- quietly skips any that are missing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("WorldConfig"):Clone())
local World = Workspace:FindFirstChild(Config.WorldFolderName)
if not World then
	return "World folder not found. Run BUILD_WORLD_STREET.lua first."
end
local Assets = ReplicatedStorage:FindFirstChild("Assets")

local old = World:FindFirstChild("StreetLife")
if old then
	old:Destroy()
end
local life = Instance.new("Folder")
life.Name = "StreetLife"
life.Parent = World

local C = {
	wood = Color3.fromRGB(150, 110, 80),
	darkWood = Color3.fromRGB(110, 80, 60),
	cream = Color3.fromRGB(255, 248, 235),
	leaf = Color3.fromRGB(96, 168, 108),
	leafDark = Color3.fromRGB(78, 146, 94),
	hedge = Color3.fromRGB(108, 172, 114),
	blossom = Color3.fromRGB(255, 183, 197),
	lavender = Color3.fromRGB(200, 182, 232),
	sunny = Color3.fromRGB(255, 224, 130),
	sky = Color3.fromRGB(170, 214, 240),
	mint = Color3.fromRGB(178, 230, 200),
	rope = Color3.fromRGB(150, 130, 110),
	soil = Color3.fromRGB(120, 88, 66),
	stone = Color3.fromRGB(196, 188, 178),
}
local PASTELS = { C.blossom, C.lavender, C.sunny, C.sky, C.mint }
local rng = Random.new(2026)

local made, placed, missing = 0, 0, {}

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or life
	return f
end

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

local function ball(parent, name, diameter, position, color, material)
	return part(parent, name, Vector3.new(diameter, diameter, diameter), CFrame.new(position), color, material, { Shape = Enum.PartType.Ball })
end

local function pole(parent, name, diameter, height, position, color, material)
	return part(parent, name, Vector3.new(height, diameter, diameter), CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color, material, { Shape = Enum.PartType.Cylinder })
end

-- Height of the ground at a spot, so things sit on the hills properly
local function groundY(x, z)
	local params = RaycastParams.new()
	-- Only the land counts. The invisible walls and the treetops are in the way otherwise.
	params.FilterDescendantsInstances = { Workspace.Terrain, World:FindFirstChild("Ground") }
	params.FilterType = Enum.RaycastFilterType.Include
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -600, 0), params)
	return hit and hit.Position.Y or 0
end

-- Puts a mesh from Assets in the world, standing on `position`.
--   options.height / options.width  the size to scale it to (one of them)
--   options.yaw                     turn in degrees
--   options.wideAlong               "X" or "Z": turn the mesh so its long side runs that way
--   options.solid                   add an invisible block so players cannot walk through it
local function place(parent, assetName, position, options)
	options = options or {}
	local template = Assets and Assets:FindFirstChild(assetName)
	if not (template and template:IsA("Model")) then
		missing[assetName] = true
		return nil
	end
	local model = template:Clone()
	model.Name = options.name or assetName
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = options.shadow == true
			item.Locked = true
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	local size = model:GetExtentsSize()
	local scale = 1
	if options.height then
		scale = options.height / math.max(size.Y, 0.01)
	elseif options.width then
		scale = options.width / math.max(size.X, size.Z, 0.01)
	end
	model:ScaleTo(model:GetScale() * scale)
	local yaw = math.rad(options.yaw or 0)
	if options.wideAlong then
		local alongX = size.X >= size.Z
		if (options.wideAlong == "Z") == alongX then
			yaw = yaw + math.rad(90)
		end
	end
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, yaw, 0))
	local boxCFrame, boxSize = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + (position + Vector3.new(0, boxSize.Y / 2, 0) - boxCFrame.Position))
	model.Parent = parent
	if options.solid then
		local box = model:GetBoundingBox()
		local _, finalSize = model:GetBoundingBox()
		part(parent, assetName .. "_Block", Vector3.new(finalSize.X * 0.8, finalSize.Y, finalSize.Z * 0.8), CFrame.new(box.Position), C.stone, nil,
			{ Transparency = 1, CanCollide = true })
	end
	placed = placed + 1
	return model
end

local street = Config.Street
local half = street.Width / 2
local lot = Config.Lot

------------------------------------------------------------------------
-- 1. Welcome arch where the plaza meets the street
------------------------------------------------------------------------
local gateway = folder("Gateway")
place(gateway, "Scene_welcome_arch", Vector3.new(street.StartX + 2, 0, 0), { width = street.Width + 8, wideAlong = "Z" })
for _, side in ipairs({ -1, 1 }) do
	place(gateway, "Decor_terracotta_pot", Vector3.new(street.StartX + 2, 0, side * (half + 6.5)), { height = 4.5 })
end

------------------------------------------------------------------------
-- 2. Spawn plaza: planters at the corners, lanterns and a flower cart
------------------------------------------------------------------------
local plaza = folder("Plaza")
local spawnPos = Config.Spawn.Position
local reach = Config.Spawn.PlazaSize / 2 - 3
for _, cx in ipairs({ -1, 1 }) do
	for _, cz in ipairs({ -1, 1 }) do
		local at = Vector3.new(spawnPos.X + cx * reach, 0.3, cz * reach)
		place(plaza, "Decor_raised_bed", at, { width = 6 })
		place(plaza, "Decor_garden_lantern", at + Vector3.new(-cx * 4.5, 0, 0), { height = 7 })
	end
end
place(plaza, "Scene_flower_cart", Vector3.new(spawnPos.X + 9, 0.3, -11), { width = 8, yaw = 20, solid = true })
place(plaza, "Decor_wooden_bench", Vector3.new(spawnPos.X - 2, 0.3, reach), { width = 6, wideAlong = "X" })
place(plaza, "Decor_wooden_bench", Vector3.new(spawnPos.X - 2, 0.3, -reach), { width = 6, wideAlong = "X" })

------------------------------------------------------------------------
-- 3. Park: a real fountain in place of the plain one
------------------------------------------------------------------------
local parkLife = folder("Park")
local parkPos = Config.Park.Position
local parkFolder = World:FindFirstChild("Park")
local oldFountain = parkFolder and parkFolder:FindFirstChild("Fountain")
local fountain = place(parkLife, "Scene_plaza_fountain", Vector3.new(parkPos.X, 0.25, parkPos.Z), { width = 16 })
if fountain and oldFountain then
	-- Keep the old basin for its collision, but let the new fountain be what you see
	for _, item in ipairs(oldFountain:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Transparency = 1
			item.CastShadow = false
		end
	end
end
if fountain then
	local _, size = fountain:GetBoundingBox()
	local spout = part(parkLife, "FountainSpray", Vector3.new(1, 1, 1), CFrame.new(parkPos.X, size.Y + 0.2, parkPos.Z), C.sky, nil, { Transparency = 1 })
	local spray = Instance.new("ParticleEmitter")
	spray.Name = "Spray"
	spray.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spray.Color = ColorSequence.new(Color3.fromRGB(220, 242, 255))
	spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.1) })
	spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	spray.Lifetime = NumberRange.new(1.2, 1.8)
	spray.Speed = NumberRange.new(7, 10)
	spray.SpreadAngle = Vector2.new(24, 24)
	spray.Acceleration = Vector3.new(0, -22, 0)
	spray.Rate = 26
	spray.LightEmission = 0.4
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = spout
end
for _, corner in ipairs({ { -15, -15 }, { 15, -15 }, { -15, 15 }, { 15, 15 } }) do
	place(parkLife, "Decor_garden_lantern", Vector3.new(parkPos.X + corner[1], 0.25, parkPos.Z + corner[2]), { height = 7 })
end
place(parkLife, "Scene_flower_cart", Vector3.new(parkPos.X, 0.25, parkPos.Z - 16.5), { width = 8, yaw = 180, solid = true })
place(parkLife, "Decor_picnic_blanket", Vector3.new(parkPos.X + 12, 0.25, parkPos.Z - 13), { width = 7 })
place(parkLife, "Decor_birdbath", Vector3.new(parkPos.X + 15, 0.25, parkPos.Z + 2), { height = 4.5 })

------------------------------------------------------------------------
-- 4. Along the street: carts, benches, a wishing well and flower beds
------------------------------------------------------------------------
local roadside = folder("Roadside")
local verge = lot.FrontSetback + 2   -- Just beyond the pavement, level with the garden fences

local function flowerBed(x0, x1, z)
	local length = x1 - x0
	part(roadside, "BedSoil", Vector3.new(length, 0.5, 2.6), CFrame.new((x0 + x1) / 2, 0.25, z), C.soil, Enum.Material.Ground)
	part(roadside, "BedEdge", Vector3.new(length + 0.6, 0.35, 3.2), CFrame.new((x0 + x1) / 2, 0.17, z), C.stone, Enum.Material.Cobblestone)
	for x = x0 + 1.2, x1 - 1.2, 2.3 do
		local size = rng:NextNumber(1.5, 2.1)
		ball(roadside, "BedLeaf", size, Vector3.new(x, 0.5 + size * 0.38, z + rng:NextNumber(-0.3, 0.3)), rng:NextInteger(0, 1) == 0 and C.leaf or C.leafDark,
			Enum.Material.Grass)
		for _ = 1, 3 do
			ball(roadside, "BedBloom", rng:NextNumber(0.5, 0.75),
				Vector3.new(x + rng:NextNumber(-0.7, 0.7), 0.6 + size * 0.75 + rng:NextNumber(0, 0.3), z + rng:NextNumber(-0.7, 0.7)), PASTELS[rng:NextInteger(1, #PASTELS)])
		end
	end
end

-- The open stretches of street: the walk in from the plaza, the middle by the
-- shop and park, and the approach to the museum
local westEnd = lot.CentersX[1] - lot.Width / 2 - 4
local eastStart = lot.CentersX[#lot.CentersX] + lot.Width / 2 + 4
for _, side in ipairs({ -1, 1 }) do
	flowerBed(street.StartX + 8, westEnd, side * verge)
	flowerBed(eastStart, street.EndX - 6, side * verge)
end
place(roadside, "Scene_flower_cart", Vector3.new(-150, 0, verge + 5), { width = 8, yaw = 10, solid = true })
place(roadside, "Decor_wooden_bench", Vector3.new(-140, 0, -(verge + 4)), { width = 6, wideAlong = "X" })
place(roadside, "Decor_garden_lantern", Vector3.new(-135, 0, -(verge + 4)), { height = 7 })
place(roadside, "Decor_wishing_well", Vector3.new(-146, 0, -(verge + 16)), { height = 9, solid = true })
place(roadside, "Decor_stepping_stones", Vector3.new(-146, 0.05, -(verge + 9)), { width = 5, wideAlong = "Z" })
place(roadside, "Scene_flower_cart", Vector3.new(140, 0, -(verge + 5)), { width = 8, yaw = 170, solid = true })
place(roadside, "Decor_wooden_bench", Vector3.new(134, 0, verge + 4), { width = 6, wideAlong = "X" })
place(roadside, "Decor_garden_lantern", Vector3.new(139, 0, verge + 4), { height = 7 })
place(roadside, "Decor_rose_arch", Vector3.new(128, 0, verge + 12), { height = 9, wideAlong = "X" })
place(roadside, "Scene_flower_cart", Vector3.new(15, 0, verge + 3), { width = 8, yaw = 200, solid = true })
place(roadside, "Decor_museum_signpost", Vector3.new(street.EndX - 10, 0, half + 3), { height = 6 })

------------------------------------------------------------------------
-- 5. Bunting across the street
------------------------------------------------------------------------
local bunting = folder("Bunting")
local POLE_Z = half + 2.6
local function flag(cframe, color)
	-- Two wedges back to back make a pennant that points down
	for _, side in ipairs({ 1, -1 }) do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Flag"
		wedge.Size = Vector3.new(0.08, 1.3, 0.5)
		wedge.CFrame = cframe * CFrame.new(0, -0.65, side * 0.25) * CFrame.Angles(0, side == 1 and 0 or math.pi, 0) * CFrame.Angles(math.pi, 0, 0)
		wedge.Color = color
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanQuery = false
		wedge.CanTouch = false
		wedge.CastShadow = false
		wedge.Locked = true
		wedge.Parent = bunting
		made = made + 1
	end
end
local buntingX = { street.StartX + 14, -124, -74, -24, 24, 74, 124, street.EndX - 14 }
for lineIndex, x in ipairs(buntingX) do
	for _, side in ipairs({ -1, 1 }) do
		pole(bunting, "BuntingPole", 0.4, 11.5, Vector3.new(x, 0, side * POLE_Z), C.cream)
		ball(bunting, "BuntingPoleCap", 0.8, Vector3.new(x, 11.7, side * POLE_Z), PASTELS[(lineIndex + side) % #PASTELS + 1])
	end
	local count = 11
	local previous
	for index = 0, count do
		local t = index / count * 2 - 1                 -- -1 to 1 across the street
		local point = Vector3.new(x, 11.2 - 1.8 * (1 - t * t), t * POLE_Z)
		if previous then
			local middle = (previous + point) / 2
			part(bunting, "BuntingRope", Vector3.new(0.08, 0.08, (point - previous).Magnitude + 0.05), CFrame.lookAt(middle, point), C.rope)
			flag(CFrame.new(middle), PASTELS[(index + lineIndex) % #PASTELS + 1])
		end
		previous = point
	end
end

------------------------------------------------------------------------
-- 6. Flower baskets on the lamp posts
------------------------------------------------------------------------
local baskets = folder("LampBaskets")
local details = World:FindFirstChild("StreetDetails")
for _, lamp in ipairs(details and details:GetChildren() or {}) do
	local lampPole = lamp:IsA("Model") and lamp.Name == "LampPost" and lamp:FindFirstChild("Pole")
	if lampPole then
		local base = Vector3.new(lampPole.Position.X, 0, lampPole.Position.Z)
		local toward = base.Z > 0 and -1 or 1   -- Hang on the street side
		local hang = base + Vector3.new(0, 6.4, toward * 1.3)
		part(baskets, "BasketArm", Vector3.new(0.16, 0.16, 1.5), CFrame.new(base + Vector3.new(0, 7.6, toward * 0.7)), C.darkWood, Enum.Material.Metal)
		part(baskets, "BasketChain", Vector3.new(0.08, 0.8, 0.08), CFrame.new(hang + Vector3.new(0, 0.85, 0)), C.darkWood, Enum.Material.Metal)
		ball(baskets, "BasketLeaf", 1.5, hang, C.leaf, Enum.Material.Grass)
		for index = 1, 4 do
			local angle = index / 4 * math.pi * 2 + rng:NextNumber(0, 1)
			ball(baskets, "BasketBloom", 0.55, hang + Vector3.new(math.cos(angle) * 0.6, 0.25, math.sin(angle) * 0.6), PASTELS[rng:NextInteger(1, #PASTELS)])
		end
	end
end

------------------------------------------------------------------------
-- 7. Hedges: a leafy green instead of flat mint
------------------------------------------------------------------------
local lots = World:FindFirstChild("GardenLots")
local hedges = 0
for _, lotModel in ipairs(lots and lots:GetChildren() or {}) do
	local fence = lotModel:FindFirstChild("Fence")
	for _, piece in ipairs(fence and fence:GetChildren() or {}) do
		if piece:IsA("BasePart") and string.sub(piece.Name, 1, 5) == "Hedge" then
			piece.Color = C.hedge
			piece.Material = Enum.Material.Grass
			hedges = hedges + 1
		end
	end
	-- A thread of smoke from the chimney
	local cottage = lotModel:FindFirstChild("Cottage")
	local cap = cottage and cottage:FindFirstChild("ChimneyCap")
	if cap and not cap:FindFirstChild("Smoke") then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Smoke"
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(246, 242, 238))
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.2) })
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		smoke.Lifetime = NumberRange.new(5, 7)
		smoke.Speed = NumberRange.new(1.6, 2.2)
		smoke.SpreadAngle = Vector2.new(8, 8)
		smoke.Acceleration = Vector3.new(0.5, 0.2, 0.2)
		smoke.RotSpeed = NumberRange.new(-20, 20)
		smoke.Rate = 1.6
		smoke.EmissionDirection = Enum.NormalId.Top
		smoke.Parent = cap
	end
end

------------------------------------------------------------------------
-- 8. Oak trees, windmills and balloons
------------------------------------------------------------------------
local nature = folder("Landmarks")
local oaks = {
	{ -214, -24, 26 }, { -216, 26, 23 }, { -158, 34, 20 }, { -152, -44, 24 },
	{ -22, 70, 24 }, { 24, 72, 21 }, { -26, -66, 22 }, { 24, -68, 25 },
	{ 142, 36, 22 }, { 148, -36, 24 },
	{ -60, 126, 30 }, { 70, 130, 27 }, { -84, -128, 28 }, { 58, -134, 31 },
	{ -196, 92, 27 }, { -204, -84, 29 }, { 196, 104, 28 }, { 204, -96, 30 },
}
for index, oak in ipairs(oaks) do
	place(nature, "Scene_oak_tree", Vector3.new(oak[1], groundY(oak[1], oak[2]) - 0.3, oak[2]), { height = oak[3], yaw = index * 47, shadow = true })
	if index % 6 == 0 then
		task.wait()
	end
end
-- Windmills stand on the hilltops. A hill is rarely level, so each one looks
-- for the highest, flattest spot near where it was asked to go, sits on the
-- lowest ground under its tower so no side floats, and gets a stone base that
-- fills the gap on the downhill side. The result is checked and reported.
local TOWER_RADIUS = 8     -- Half the width of the tower at the ground, before scaling notes below
local landmarkReport = {}

local function footing(x, z, radius)
	local low, high = math.huge, -math.huge
	for _, offset in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }) do
		local y = groundY(x + offset[1] * radius, z + offset[2] * radius)
		low, high = math.min(low, y), math.max(high, y)
	end
	return low, high
end

local function bestHilltop(x, z, radius, reach)
	local best, bestScore = { x = x, z = z }, -math.huge
	for dx = -reach, reach, 6 do
		for dz = -reach, reach, 6 do
			local px, pz = x + dx, z + dz
			-- Stay well away from the street and the gardens
			if math.abs(pz) > 130 or math.abs(px) > 200 then
				local low, high = footing(px, pz, radius)
				-- High ground is good, a steep footing is bad, wandering far is slightly bad
				local score = low - (high - low) * 3 - (math.abs(dx) + math.abs(dz)) * 0.05
				if score > bestScore then
					best, bestScore = { x = px, z = pz }, score
				end
			end
		end
	end
	return best
end

local windmills = { { -150, 168, 52, 30 }, { 156, -172, 48, 200 }, { -30, -196, 44, 120 } }
for index, mill in ipairs(windmills) do
	local spot = bestHilltop(mill[1], mill[2], TOWER_RADIUS, 42)
	local low, high = footing(spot.x, spot.z, TOWER_RADIUS)
	local model = place(nature, "Scene_windmill", Vector3.new(spot.x, low - 0.4, spot.z), { height = mill[3], yaw = mill[4], shadow = true })
	if model then
		-- A round stone base from below the lowest ground up to the tower's foot
		local baseTop = low + 0.6
		local baseBottom = low - 3
		part(nature, "WindmillBase", Vector3.new(baseTop - baseBottom, TOWER_RADIUS * 2.5, TOWER_RADIUS * 2.5),
			CFrame.new(spot.x, (baseTop + baseBottom) / 2, spot.z) * CFrame.Angles(0, 0, math.rad(90)), C.stone, Enum.Material.Cobblestone,
			{ Shape = Enum.PartType.Cylinder })
		local boxCFrame, boxSize = model:GetBoundingBox()
		local foot = boxCFrame.Position.Y - boxSize.Y / 2
		local upright = model:GetPivot().UpVector.Y
		local seated = foot <= low + 0.01 and upright > 0.999
		model:SetAttribute("GroundLow", low)
		model:SetAttribute("GroundHigh", high)
		model:SetAttribute("Seated", seated)
		table.insert(landmarkReport, string.format("windmill %d at (%d, %d): slope under tower %.1f studs, foot %.1f below lowest ground, %s",
			index, spot.x, spot.z, high - low, low - foot, seated and "seated" or "NOT SEATED"))
	end
	task.wait()
end
-- AmbientLife on each player's device drifts anything in this folder slowly across the sky
local sky = folder("Balloons")
local balloons = { { -120, 96, 96, 34 }, { 64, 124, -116, 40 }, { 196, 88, 60, 30 } }
for index, balloon in ipairs(balloons) do
	local model = place(sky, "Scene_hot_air_balloon", Vector3.new(balloon[1], balloon[2], balloon[3]), { height = balloon[4], yaw = index * 70 })
	if model then
		model:SetAttribute("Home", model:GetPivot())
	end
end

------------------------------------------------------------------------
-- 9. Blossom trees shed petals
------------------------------------------------------------------------
local petalTrees = 0
local function isBlossom(color)
	-- Pink or lilac canopies: more red and blue than green
	return color.R > color.G + 0.06 and color.B > color.G
end
for _, folderName in ipairs({ "SpawnPlaza", "StreetDetails", "Park", "GardenLots", "Scenery" }) do
	local container = World:FindFirstChild(folderName)
	for _, tree in ipairs(container and container:GetDescendants() or {}) do
		if tree:IsA("Model") and string.find(tree.Name, "Tree") then
			-- The widest puff of the canopy sheds the petals
			local canopy = nil
			for _, puff in ipairs(tree:GetChildren()) do
				if puff:IsA("BasePart") and isBlossom(puff.Color) and (not canopy or puff.Size.X > canopy.Size.X) then
					canopy = puff
				end
			end
			local old = canopy and canopy:FindFirstChild("FallingPetals")
			if old then
				old:Destroy()
			end
			-- Only trees near where people walk, to keep the particle count sensible
			if canopy and math.abs(canopy.Position.Z) < 150 and math.abs(canopy.Position.X) < 235 then
				local petals = Instance.new("ParticleEmitter")
				petals.Name = "FallingPetals"
				petals.Texture = "rbxasset://textures/particles/smoke_main.dds"
				petals.Color = ColorSequence.new(canopy.Color:Lerp(Color3.new(1, 1, 1), 0.35))
				petals.Size = NumberSequence.new(0.38)
				petals.Squash = NumberSequence.new(-0.45)
				petals.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.1),
					NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 1),
				})
				petals.Lifetime = NumberRange.new(5, 8)
				petals.Speed = NumberRange.new(0.6, 1.4)
				petals.SpreadAngle = Vector2.new(60, 60)
				petals.Acceleration = Vector3.new(0.9, -1.1, 0.5)
				petals.Rotation = NumberRange.new(0, 360)
				petals.RotSpeed = NumberRange.new(-80, 80)
				petals.Rate = 1.6
				petals.LightEmission = 0
				petals.EmissionDirection = Enum.NormalId.Bottom
				petals.Shape = Enum.ParticleEmitterShape.Sphere
				petals.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
				petals.Parent = canopy
				petalTrees = petalTrees + 1
			end
		end
	end
end

------------------------------------------------------------------------
-- 10. Keep the indoor rooms out of sight
-- The museum and home interiors are separate buildings far from the street.
-- They sit below the horizon so they never show as a box in the distance.
------------------------------------------------------------------------
local moved = {}
local function sink(modelName, anchorPath, wantedPosition, destinationName)
	local model = World:FindFirstChild(modelName)
	local anchor = model
	for _, name in ipairs(anchorPath) do
		anchor = anchor and anchor:FindFirstChild(name)
	end
	if not (model and anchor and anchor:IsA("BasePart")) then
		return
	end
	local delta = wantedPosition - anchor.Position
	if delta.Magnitude < 0.05 then
		return
	end
	model:PivotTo(model:GetPivot() + delta)
	local destinations = World:FindFirstChild("PortalDestinations")
	local arrive = destinations and destinations:FindFirstChild(destinationName)
	if arrive then
		arrive.CFrame = arrive.CFrame + delta
	end
	table.insert(moved, modelName)
end
local HomeConfig = require(ReplicatedStorage:WaitForChild("HomeConfig"):Clone())
sink("MuseumInterior", { "Floor" }, Config.MuseumInterior.Origin + Vector3.new(0, 0.5, 0), "MuseumInteriorEntrance")
sink("HomeInterior", { "Shell", "LivingFloor" }, HomeConfig.Origin + Vector3.new(0, 0.5, 0), "HomeInteriorEntrance")

local skipped = {}
for name in pairs(missing) do
	table.insert(skipped, name)
end
return "Street dressed: " .. placed .. " meshes placed, " .. made .. " parts added, " .. hedges .. " hedges recoloured, "
	.. petalTrees .. " blossom trees shedding petals."
	.. (#moved > 0 and (" Moved below the horizon: " .. table.concat(moved, ", ") .. ".") or "")
	.. (#skipped > 0 and (" Missing meshes: " .. table.concat(skipped, ", ") .. ".") or "")
	.. "\n" .. table.concat(landmarkReport, "\n")
