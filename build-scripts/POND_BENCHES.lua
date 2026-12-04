-- POND_BENCHES.lua
-- A bench beside every pond, so that sitting by the water is something a
-- player can actually do.
--
-- WHY THIS EXISTS. SitRewards tilts the butterfly roll toward the rare tail
-- for anybody seated within 26 studs of a pond. Measured against the shipped
-- world, the closest seat to any pond was 44.1 studs away and not one of the
-- 38 seats qualified, so the reward could never once have fired. The feature
-- was finished and unreachable.
--
-- WHY IT IS NOT IN COUNTRYSIDE.lua. That script destroys the whole Scenery
-- folder and rebuilds it from a seeded random, which would move all seven
-- ponds and every one of the 90 forage anchors with them. A player's forage
-- list for the day is derived from those anchors. So this is additive: it
-- reads where the ponds already are and only ever writes its own folder.
--
-- The backrest goes on the side away from the water, because Seating.lua
-- faces a sitter away from the tallest thing behind the seat. That is what
-- puts them looking at the pond.
--
-- HOW TO RUN: Roblox Studio, Edit mode, through the MCP run-code tool.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.WorldConfig:Clone())
local World = Workspace:FindFirstChild(Config.WorldFolderName)
assert(World, "CatBloomWorld is missing")

ChangeHistoryService:SetWaypoint("Before pond benches")

local WOOD = Color3.fromRGB(186, 148, 112)
local WOOD_DARK = Color3.fromRGB(166, 128, 96)
local STREET_CLEAR = 16
local SIT_RANGE = 26

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = {}

local function groundAt(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), rayParams)
	if not hit then
		return nil
	end
	local inst = hit.Instance
	if not (inst:IsA("Terrain") or inst.Name == "WorldBase" or inst.Name == "Ground") then
		return nil
	end
	if hit.Normal.Y < 0.86 then
		return nil
	end
	return hit.Position.Y
end

local function usable(x, z)
	if math.abs(z) < STREET_CLEAR then
		return nil
	end
	if Config.InsideAnyLot(Vector3.new(x, 0, z)) then
		return nil
	end
	return groundAt(x, z)
end

local function part(parent, name, size, cframe, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.WoodPlanks
	p.Anchored = true
	-- A bench you sit on is solid and queryable, unlike the scenery helpers
	p.CanCollide = true
	p.CanQuery = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

------------------------------------------------------------------------
-- Where the ponds are
------------------------------------------------------------------------

local ponds = {}
for _, item in ipairs(World:GetDescendants()) do
	if item:IsA("Model") and item.Name == "Pond" then
		local waterPart = item:FindFirstChild("PondWater", true)
		local pivot = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
		if pivot then
			-- PondWater is a cylinder sized (thickness, diameter, diameter)
			local radius = waterPart and waterPart.Size.Y / 2 or 12
			table.insert(ponds, { at = pivot.Position, radius = radius, model = item })
		end
	end
end

------------------------------------------------------------------------
-- Build
------------------------------------------------------------------------

local old = World:FindFirstChild("PondSeats")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "PondSeats"
folder.Parent = World

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local function bench(pond, at, facing)
	local m = Instance.new("Model")
	m.Name = "PondBench"
	m.Parent = folder

	-- Turned so it looks at the water.
	--
	-- A CFrame's LookVector is its own NEGATIVE Z, so local -Z is forward and
	-- local +Z is behind. The first version of this put the backrest at
	-- -0.62, meaning 0.62 studs toward the pond, and Seating then quite
	-- correctly turned the sitter away from the backrest and so away from the
	-- water. Measured: toBack agreed with toPond at +1.00 and the sitter came
	-- out at -1.00. Behind is PLUS Z.
	local base = CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z))

	local seat = part(m, "BenchSeat", Vector3.new(4.4, 0.32, 1.5),
		base * CFrame.new(0, 1.42, 0), WOOD)
	m.PrimaryPart = seat
	-- Behind the sitter, which is away from the water
	part(m, "BenchBack", Vector3.new(4.4, 1.25, 0.28),
		base * CFrame.new(0, 2.1, 0.62), WOOD_DARK)
	for _, side in ipairs({ -1.75, 1.75 }) do
		part(m, "BenchLeg", Vector3.new(0.3, 1.42, 1.4),
			base * CFrame.new(side, 0.71, 0), WOOD_DARK)
	end
	-- A front rail, on the water side, well below the seat so the backrest
	-- search never mistakes it for a back
	part(m, "BenchRail", Vector3.new(4.4, 0.22, 0.22),
		base * CFrame.new(0, 0.5, -0.6), WOOD_DARK)
	return m, seat
end

local placed, tried, rejected = 0, 0, 0
for _, pond in ipairs(ponds) do
	local standOff = pond.radius * 1.15 + 3.4
	local done = false
	for step = 0, 23 do
		if done then
			break
		end
		tried = tried + 1
		local angle = (step / 24) * math.pi * 2
		local x = pond.at.X + math.cos(angle) * standOff
		local z = pond.at.Z + math.sin(angle) * standOff
		local y = usable(x, z)
		if y then
			local at = Vector3.new(x, y, z)
			local m, seat = bench(pond, at, pond.at)
			-- A footprint test is not a keep-out test: ask what is actually
			-- standing in the space the bench now occupies.
			overlapParams.FilterDescendantsInstances = { m, folder }
			local hits = Workspace:GetPartsInPart(seat, overlapParams)
			local blocked = false
			for _, hit in ipairs(hits) do
				if hit.Name ~= "WorldBase" and hit.Name ~= "Ground" and not hit:IsA("Terrain") then
					blocked = true
					break
				end
			end
			-- And it has to be close enough for SitRewards to count it
			local flat = Vector3.new(pond.at.X - x, 0, pond.at.Z - z).Magnitude
			if blocked or flat > SIT_RANGE - 1 then
				rejected = rejected + 1
				m:Destroy()
			else
				placed = placed + 1
				done = true
			end
		end
	end
end

ChangeHistoryService:SetWaypoint("Pond benches")

return string.format("ponds %d, benches placed %d, spots tried %d, rejected %d",
	#ponds, placed, tried, rejected)
