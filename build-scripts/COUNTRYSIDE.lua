-- COUNTRYSIDE.lua
-- Swaps the saturated oak meshes for pastel trees and builds the countryside
-- out with water, signs of people, rock and wildflowers.
--
-- WHY THE OAKS GO. Scene_oak_tree is one MeshPart carrying a baked texture,
-- so its kelly green and orange trunk cannot be recoloured: tinting the mesh
-- only washes the texture out and the tree reads as diseased. A trial row of
-- four, one pastel, one tinted, two untouched, made that plain. So they are
-- replaced rather than retinted.
--
-- NOTHING IS DELETED. The 62 world copies are MOVED to ServerStorage, and the
-- Scene_oak_tree asset in ReplicatedStorage.Assets is never touched, so the
-- swap is reversible and the generated mesh survives either way.
--
-- WHERE THINGS MAY STAND. A candidate point is only used when the ray
-- straight down from it lands on terrain or on the world's own grass base.
-- That one test rules out every building, path, plaza and lot pad at once,
-- without this script needing a list of them. The lot test runs as well,
-- because a lot's grass pad would otherwise pass.
--
-- HOW TO RUN: Roblox Studio, Edit mode, through the MCP run-code tool.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.WorldConfig:Clone())
local World = Workspace:FindFirstChild(Config.WorldFolderName)
assert(World, "CatBloomWorld is missing")
local Assets = ReplicatedStorage:FindFirstChild("Assets")
assert(Assets, "ReplicatedStorage.Assets is missing")

ChangeHistoryService:SetWaypoint("Before countryside build")

local rng = Random.new(20261203)

------------------------------------------------------------------------
-- Palette
------------------------------------------------------------------------

local LEAF = {
	Color3.fromRGB(168, 222, 156), Color3.fromRGB(144, 206, 150),
	Color3.fromRGB(186, 228, 182), Color3.fromRGB(196, 231, 183),
	Color3.fromRGB(158, 214, 172),
}
-- One tree in nine is in blossom, which is what stops a green field reading
-- as wallpaper
local BLOSSOM = {
	Color3.fromRGB(250, 200, 216), Color3.fromRGB(236, 206, 240),
	Color3.fromRGB(246, 218, 198),
}
local TRUNK = Color3.fromRGB(168, 128, 98)
local STONE = Color3.fromRGB(186, 179, 169)
local STONE_PALE = Color3.fromRGB(198, 192, 182)
local WATER = Color3.fromRGB(150, 202, 224)
local BANK = Color3.fromRGB(150, 132, 104)
local REED = Color3.fromRGB(122, 174, 124)
local BLOOMS = {
	Color3.fromRGB(252, 194, 210), Color3.fromRGB(206, 192, 240),
	Color3.fromRGB(252, 230, 160), Color3.fromRGB(184, 222, 240),
	Color3.fromRGB(246, 182, 164), Color3.fromRGB(226, 240, 198),
}

------------------------------------------------------------------------
-- Primitives
------------------------------------------------------------------------

local function newPart(parent, name, shape, size, cframe, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	for k, v in pairs(extra or {}) do p[k] = v end
	return p
end

local BALL, CYL, BLOCK = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

------------------------------------------------------------------------
-- Where a thing may stand
------------------------------------------------------------------------

local scenery = World:FindFirstChild("CountrysideExtra")
if scenery then scenery:Destroy() end
scenery = Instance.new("Folder")
scenery.Name = "CountrysideExtra"
scenery.Parent = World

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { scenery }

-- Only bare ground counts: terrain, or the world's own grass base.
local function groundAt(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), rayParams)
	if not hit then
		return nil
	end
	local inst = hit.Instance
	local isTerrain = inst:IsA("Terrain")
	local isBase = inst.Name == "WorldBase" or inst.Name == "Ground"
	if not (isTerrain or isBase) then
		return nil
	end
	-- A steep hillside is no place for a wall or a pond
	if hit.Normal.Y < 0.86 then
		return nil, hit.Position.Y
	end
	return hit.Position.Y
end

local STREET_CLEAR = 16
local function usable(x, z)
	if math.abs(z) < STREET_CLEAR then return nil end
	if Config.InsideAnyLot(Vector3.new(x, 0, z)) then return nil end
	return groundAt(x, z)
end

-- Spread things out without them landing on each other
local taken = {}
local function freeAt(x, z, clearance)
	for _, t in ipairs(taken) do
		local dx, dz = x - t[1], z - t[2]
		if dx * dx + dz * dz < (clearance + t[3]) ^ 2 then
			return false
		end
	end
	return true
end
local function claim(x, z, r)
	table.insert(taken, { x, z, r })
end

-- Finds somewhere a thing of this size can stand, or gives up
local function findSpot(clearance, tries, minDepth)
	for _ = 1, tries or 60 do
		local x = rng:NextNumber(-255, 255)
		local z = rng:NextNumber(minDepth or 24, 250) * (rng:NextInteger(0, 1) == 0 and 1 or -1)
		local y = usable(x, z)
		if y and freeAt(x, z, clearance) then
			claim(x, z, clearance)
			return Vector3.new(x, y, z)
		end
	end
	return nil
end

------------------------------------------------------------------------
-- Pastel trees, in place of the oaks
------------------------------------------------------------------------

local function pastelTree(parent, pos, scale, leaf)
	local m = Instance.new("Model")
	m.Name = "PastelTree"
	m.Parent = parent
	local s = scale
	local base = CFrame.new(pos)
	local light = leaf:Lerp(Color3.new(1, 1, 1), 0.28)
	local trunk = newPart(m, "Trunk", CYL, Vector3.new(8 * s, 1.5 * s, 1.5 * s),
		base * CFrame.new(0, 4 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), TRUNK)
	trunk.CanCollide = true
	m.PrimaryPart = trunk
	for i, puff in ipairs({
		{ Vector3.new(0, 9.5, 0), 9.5, leaf }, { Vector3.new(3.2, 9, 1.2), 6.5, leaf },
		{ Vector3.new(-3.2, 9.2, -1), 6.8, leaf }, { Vector3.new(0.8, 9, -3.2), 6, leaf },
		{ Vector3.new(-1, 12, 0.6), 6.5, light }, { Vector3.new(1.6, 12.6, -0.8), 4.6, light },
	}) do
		newPart(m, "Leaves" .. i, BALL, Vector3.new(puff[2] * s, puff[2] * s, puff[2] * s),
			base * CFrame.new(puff[1] * s), puff[3])
	end
	return m
end

-- Archive rather than delete, so the generated mesh is never lost
local archive = ServerStorage:FindFirstChild("ArchivedScenery")
if not archive then
	archive = Instance.new("Folder")
	archive.Name = "ArchivedScenery"
	archive.Parent = ServerStorage
end

local swapped = 0
local oaks = {}
for _, d in ipairs(World:GetDescendants()) do
	if d.Name == "Scene_oak_tree" then
		table.insert(oaks, d)
	end
end
for _, oak in ipairs(oaks) do
	local pivot = oak:GetPivot()
	local _, size = oak:GetBoundingBox()
	-- The mesh is about 20 tall; the pastel tree is about 15 at scale 1
	local scale = math.clamp(size.Y / 15, 0.75, 1.9)
	local ground = groundAt(pivot.Position.X, pivot.Position.Z) or (pivot.Position.Y - size.Y / 2)
	local leaf = rng:NextNumber() < 0.11 and pick(BLOSSOM) or pick(LEAF)
	local tree = pastelTree(scenery, Vector3.new(pivot.Position.X, ground, pivot.Position.Z), scale, leaf)
	-- Spin each one so they are not all facing the same way, but build the
	-- CFrame from world up rather than multiplying the pivot.
	--
	-- The pivot is the trunk, and a cylinder's axis is its local X, so the
	-- trunk carries a quarter turn about Z to stand upright. That means its
	-- local Y points along world X, and `pivot * CFrame.Angles(0, t, 0)`
	-- spins the tree about a horizontal axis. It tipped 60 of these 62 over
	-- before this line was written the other way round.
	local trunk = tree.PrimaryPart
	tree:PivotTo(CFrame.new(trunk.Position)
		* CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
		* CFrame.Angles(0, 0, math.rad(90)))
	-- Tipping or spinning moves the lowest point, so seat it afterwards
	do
		local low = math.huge
		for _, d in ipairs(tree:GetDescendants()) do
			if d:IsA("BasePart") then
				local half = (math.abs(d.CFrame.UpVector.Y) * d.Size.Y
					+ math.abs(d.CFrame.RightVector.Y) * d.Size.X
					+ math.abs(d.CFrame.LookVector.Y) * d.Size.Z) / 2
				low = math.min(low, d.Position.Y - half)
			end
		end
		tree:PivotTo(tree:GetPivot() + Vector3.new(0, ground - low, 0))
	end
	claim(pivot.Position.X, pivot.Position.Z, 8)
	oak.Parent = archive
	swapped = swapped + 1
end

------------------------------------------------------------------------
-- Water and wetland
------------------------------------------------------------------------

local water = Instance.new("Folder")
water.Name = "Wetland"
water.Parent = scenery

local pondsMade = 0
for _ = 1, 7 do
	local at = findSpot(26, 90)
	if at then
		pondsMade = pondsMade + 1
		local m = Instance.new("Model")
		m.Name = "Pond"
		m.Parent = water
		local r = rng:NextNumber(9, 16)
		-- Bank first, water sunk into it, so there is no hard rim
		newPart(m, "PondBank", CYL, Vector3.new(1.1, r * 2.3, r * 2.3),
			CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), BANK, Enum.Material.Ground)
		newPart(m, "PondWater", CYL, Vector3.new(0.6, r * 2, r * 2),
			CFrame.new(at + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), WATER,
			Enum.Material.Glass, { Transparency = 0.32, Reflectance = 0.22 })
		-- Lily pads and a bloom or two
		for _ = 1, rng:NextInteger(4, 9) do
			local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(1, r * 0.78)
			local lp = at + Vector3.new(math.cos(a) * d, 0.75, math.sin(a) * d)
			newPart(m, "LilyPad", CYL, Vector3.new(0.18, rng:NextNumber(1.4, 2.6), rng:NextNumber(1.4, 2.6)),
				CFrame.new(lp) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(132, 194, 140), Enum.Material.Grass)
			if rng:NextNumber() < 0.4 then
				newPart(m, "PondBloom", BALL, Vector3.new(0.8, 0.8, 0.8), CFrame.new(lp + Vector3.new(0, 0.5, 0)), pick(BLOOMS))
			end
		end
		-- Reeds around the edge
		for _ = 1, rng:NextInteger(10, 20) do
			local a = rng:NextNumber() * math.pi * 2
			local d = r * rng:NextNumber(0.9, 1.15)
			local h = rng:NextNumber(2.2, 4.4)
			newPart(m, "Reed", CYL, Vector3.new(h, 0.26, 0.26),
				CFrame.new(at + Vector3.new(math.cos(a) * d, h / 2, math.sin(a) * d))
					* CFrame.Angles(0, 0, math.rad(90))
					* CFrame.Angles(0, 0, rng:NextNumber(-0.22, 0.22)), REED, Enum.Material.Grass)
		end
	end
end

-- A bridge or a run of stepping stones over two of them
local bridgeAsset = Assets:FindFirstChild("Decor_stream_bridge")
local bridgesMade = 0
if bridgeAsset then
	for _, pond in ipairs(water:GetChildren()) do
		if bridgesMade < 2 then
			local b = bridgeAsset:Clone()
			b.Name = "Footbridge"
			b.Parent = water
			local c = pond:GetPivot().Position
			local _, bs = b:GetBoundingBox()
			b:PivotTo(CFrame.new(c + Vector3.new(0, bs.Y / 2 + 0.3, 0))
				* CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0))
			bridgesMade = bridgesMade + 1
		end
	end
end

------------------------------------------------------------------------
-- Signs of people
------------------------------------------------------------------------

local people = Instance.new("Folder")
people.Name = "SignsOfPeople"
people.Parent = scenery

-- Dry stone walls, following the ground rather than cutting through it
local wallsMade = 0
for _ = 1, 9 do
	local start = findSpot(30, 70)
	if start then
		local m = Instance.new("Model")
		m.Name = "DryStoneWall"
		m.Parent = people
		local heading = rng:NextNumber() * math.pi * 2
		local step, laid = 2.4, 0
		for i = 0, rng:NextInteger(10, 26) do
			local x = start.X + math.cos(heading) * step * i
			local z = start.Z + math.sin(heading) * step * i
			local y = usable(x, z)
			if not y then break end
			local h = rng:NextNumber(1.5, 2.1)
			newPart(m, "WallStone", BLOCK, Vector3.new(step + 0.06, h, rng:NextNumber(1.1, 1.5)),
				CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, -heading + rng:NextNumber(-0.04, 0.04), 0),
				STONE:Lerp(STONE_PALE, rng:NextNumber()), Enum.Material.Cobblestone, { CanCollide = true })
			laid = laid + 1
		end
		if laid < 5 then
			m:Destroy()
		else
			wallsMade = wallsMade + 1
			claim(start.X, start.Z, 30)
		end
	end
end

-- A gate in a wall, a scarecrow, and hay left out
local placedProps = {}
local function placeAsset(name, label, count, clearance, yNudge)
	local asset = Assets:FindFirstChild(name)
	if not asset then return 0 end
	local made = 0
	for _ = 1, count do
		local at = findSpot(clearance, 60)
		if at then
			local c = asset:Clone()
			c.Name = label
			c.Parent = people
			local _, s = c:GetBoundingBox()
			c:PivotTo(CFrame.new(at + Vector3.new(0, s.Y / 2 + (yNudge or 0), 0))
				* CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0))
			made = made + 1
		end
	end
	placedProps[label] = made
	return made
end

placeAsset("Decor_garden_gate", "FieldGate", 4, 14)
placeAsset("Decor_wishing_well", "OldWell", 2, 16)
placeAsset("Decor_wooden_bench", "RestBench", 5, 12)
placeAsset("Decor_garden_lantern", "PathLantern", 8, 10)
placeAsset("Decor_mushroom_stool", "MushroomStool", 10, 8)

-- Scarecrows, built rather than cloned: nothing in the library is one
local scarecrows = 0
for _ = 1, 4 do
	local at = findSpot(18, 60)
	if at then
		scarecrows = scarecrows + 1
		local m = Instance.new("Model")
		m.Name = "Scarecrow"
		m.Parent = people
		newPart(m, "Post", CYL, Vector3.new(7, 0.5, 0.5),
			CFrame.new(at + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), TRUNK, Enum.Material.Wood)
		newPart(m, "Arms", CYL, Vector3.new(5.4, 0.4, 0.4),
			CFrame.new(at + Vector3.new(0, 5, 0)), TRUNK, Enum.Material.Wood)
		newPart(m, "Body", BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(at + Vector3.new(0, 4.4, 0)),
			Color3.fromRGB(226, 198, 150), Enum.Material.Fabric)
		newPart(m, "Head", BALL, Vector3.new(1.7, 1.7, 1.7), CFrame.new(at + Vector3.new(0, 6.3, 0)),
			Color3.fromRGB(240, 220, 170), Enum.Material.Fabric)
		newPart(m, "HatBrim", CYL, Vector3.new(0.2, 3, 3),
			CFrame.new(at + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(198, 164, 110), Enum.Material.Fabric)
		newPart(m, "HatCrown", CYL, Vector3.new(1.1, 1.7, 1.7),
			CFrame.new(at + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(198, 164, 110), Enum.Material.Fabric)
	end
end

------------------------------------------------------------------------
-- Rock and height
------------------------------------------------------------------------

local rock = Instance.new("Folder")
rock.Name = "RockAndHeight"
rock.Parent = scenery

local outcrops = 0
for _ = 1, 11 do
	local at = findSpot(20, 60)
	if at then
		outcrops = outcrops + 1
		local m = Instance.new("Model")
		m.Name = "Outcrop"
		m.Parent = rock
		local big = rng:NextNumber(4, 9)
		newPart(m, "Boulder", BALL, Vector3.new(big, big * rng:NextNumber(0.6, 0.85), big * rng:NextNumber(0.8, 1.1)),
			CFrame.new(at + Vector3.new(0, big * 0.3, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber() * 6, 0),
			STONE:Lerp(STONE_PALE, rng:NextNumber()), Enum.Material.Slate, { CanCollide = true })
		for _ = 1, rng:NextInteger(2, 5) do
			local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(big * 0.5, big * 1.3)
			local s = rng:NextNumber(1.2, 3.2)
			newPart(m, "BoulderChip", BALL, Vector3.new(s, s * 0.7, s * 0.9),
				CFrame.new(at + Vector3.new(math.cos(a) * d, s * 0.3, math.sin(a) * d))
					* CFrame.Angles(0, rng:NextNumber() * 6, 0),
				STONE:Lerp(STONE_PALE, rng:NextNumber()), Enum.Material.Slate)
		end
		-- Moss on the shaded side, so a rock is not a grey ball
		for _ = 1, rng:NextInteger(1, 3) do
			local a = rng:NextNumber() * math.pi * 2
			local s = rng:NextNumber(1.4, 2.6)
			newPart(m, "Moss", BALL, Vector3.new(s, s * 0.4, s),
				CFrame.new(at + Vector3.new(math.cos(a) * big * 0.32, big * 0.5, math.sin(a) * big * 0.32)),
				Color3.fromRGB(122, 176, 128), Enum.Material.Grass)
		end
	end
end

-- A cairn on the highest ground this script can find
local cairns = 0
do
	local best, bestY = nil, -math.huge
	for _ = 1, 160 do
		local x = rng:NextNumber(-250, 250)
		local z = rng:NextNumber(60, 250) * (rng:NextInteger(0, 1) == 0 and 1 or -1)
		local y = usable(x, z)
		if y and y > bestY and freeAt(x, z, 20) then
			best, bestY = Vector3.new(x, y, z), y
		end
	end
	if best then
		cairns = 1
		claim(best.X, best.Z, 20)
		local m = Instance.new("Model")
		m.Name = "Cairn"
		m.Parent = rock
		local y = 0
		for i = 1, 7 do
			local w = 4.2 * (1 - (i - 1) * 0.1)
			local h = rng:NextNumber(0.7, 1.2)
			newPart(m, "CairnStone", BLOCK, Vector3.new(w, h, w * rng:NextNumber(0.8, 1.0)),
				CFrame.new(best + Vector3.new(rng:NextNumber(-0.2, 0.2), y + h / 2, rng:NextNumber(-0.2, 0.2)))
					* CFrame.Angles(0, rng:NextNumber() * 6, 0),
				STONE:Lerp(STONE_PALE, rng:NextNumber()), Enum.Material.Slate, { CanCollide = true })
			y = y + h
		end
	end
end

------------------------------------------------------------------------
-- Wildflower colour
------------------------------------------------------------------------

local blooms = Instance.new("Folder")
blooms.Name = "Wildflowers"
blooms.Parent = scenery

local drifts, spires = 0, 0
for _ = 1, 26 do
	local at = findSpot(13, 60)
	if at then
		drifts = drifts + 1
		local m = Instance.new("Model")
		m.Name = "WildflowerDrift"
		m.Parent = blooms
		local tone = pick(BLOOMS)
		local spread = rng:NextNumber(5, 11)
		for _ = 1, rng:NextInteger(14, 34) do
			local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(0, spread)
			local x, z = at.X + math.cos(a) * d, at.Z + math.sin(a) * d
			local y = groundAt(x, z)
			if y then
				local stem = rng:NextNumber(0.7, 1.6)
				newPart(m, "Stem", CYL, Vector3.new(stem, 0.14, 0.14),
					CFrame.new(x, y + stem / 2, z) * CFrame.Angles(0, 0, math.rad(90)), REED, Enum.Material.Grass)
				newPart(m, "Bloom", BALL, Vector3.new(0.6, 0.6, 0.6), CFrame.new(x, y + stem, z),
					tone:Lerp(Color3.new(1, 1, 1), rng:NextNumber() * 0.25))
			end
		end
		-- A few tall spires in a drift, for height in the grass
		if rng:NextNumber() < 0.55 then
			spires = spires + 1
			for _ = 1, rng:NextInteger(2, 5) do
				local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(0, spread * 0.7)
				local x, z = at.X + math.cos(a) * d, at.Z + math.sin(a) * d
				local y = groundAt(x, z)
				if y then
					local h = rng:NextNumber(2.6, 4.2)
					newPart(m, "SpireStem", CYL, Vector3.new(h, 0.18, 0.18),
						CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), REED, Enum.Material.Grass)
					for b = 1, 5 do
						local bs = 0.74 - b * 0.08
						newPart(m, "SpireBell", BALL, Vector3.new(bs, bs, bs),
							CFrame.new(x + rng:NextNumber(-0.15, 0.15), y + h * (0.42 + b * 0.11), z + rng:NextNumber(-0.15, 0.15)),
							tone)
					end
				end
			end
		end
	end
end

-- Clover, low and everywhere, so the grass is not one flat colour
local clover = 0
for _ = 1, 34 do
	local at = findSpot(6, 40)
	if at then
		clover = clover + 1
		local m = Instance.new("Model")
		m.Name = "CloverPatch"
		m.Parent = blooms
		for _ = 1, rng:NextInteger(8, 18) do
			local a, d = rng:NextNumber() * math.pi * 2, rng:NextNumber(0, 4)
			local x, z = at.X + math.cos(a) * d, at.Z + math.sin(a) * d
			local y = groundAt(x, z)
			if y then
				local s = rng:NextNumber(0.5, 0.95)
				newPart(m, "Clover", BALL, Vector3.new(s, s * 0.45, s), CFrame.new(x, y + 0.1, z),
					Color3.fromRGB(140, 200, 146), Enum.Material.Grass)
			end
		end
	end
end

------------------------------------------------------------------------

ChangeHistoryService:SetWaypoint("Countryside built")
local report = ("[Countryside] %d oaks swapped for pastel (originals in ServerStorage.ArchivedScenery). "
	.. "%d ponds, %d bridges, %d walls, %d scarecrows, %d outcrops, %d cairn, %d drifts, %d clover patches. "
	.. "Props: ")
	:format(swapped, pondsMade, bridgesMade, wallsMade, scarecrows, outcrops, cairns, drifts, clover)
local props = {}
for k, v in pairs(placedProps) do table.insert(props, k .. " " .. v) end
table.sort(props)
print(report .. table.concat(props, ", "))
return report .. table.concat(props, ", ")
