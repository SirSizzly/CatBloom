-- WORLD_ATMOSPHERE.lua
-- Run in Studio (Edit mode) AFTER BUILD_WORLD_STREET.lua. Safe to rerun.
-- Adds the outdoors: a real grass meadow with blades, mown lawn where people
-- walk, rolling hills and trees around the edge, soft sky and clouds, and
-- invisible walls that keep players on the street and inside the lots.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local World = Workspace:FindFirstChild("CatBloomWorld")
assert(World, "Run BUILD_WORLD_STREET.lua first")
local Config = require(ReplicatedStorage.WorldConfig:Clone())
local Terrain = Workspace.Terrain
local lotCfg = Config.Lot
local rng = Random.new(2026)

for _, name in ipairs({ "Scenery", "Barriers" }) do
	local old = World:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local scenery = Instance.new("Folder")
scenery.Name = "Scenery"
local barriers = Instance.new("Folder")
barriers.Name = "Barriers"

local GRASS = Color3.fromRGB(146, 208, 136)
local LAWN = Color3.fromRGB(162, 216, 148)

------------------------------------------------------------------------
-- 1. Meadow: tall grass everywhere, mown lawn where people walk
------------------------------------------------------------------------
Terrain:Clear()
local ground = Config.Ground.Size
-- Terrain draws its surface 2 studs above the block that was filled, so everything sits 2 lower
Terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(ground.X + 320, 8, ground.Z + 320), Enum.Material.Grass)
Terrain.Decoration = true
Terrain:SetMaterialColor(Enum.Material.Grass, GRASS)
Terrain:SetMaterialColor(Enum.Material.LeafyGrass, LAWN)

local function lawn(cframe, sizeX, sizeZ)
	Terrain:FillBlock(cframe * CFrame.new(0, -4, 0), Vector3.new(sizeX, 4, sizeZ), Enum.Material.LeafyGrass)
end

local street = Config.Street
local corridorZ = (lotCfg.FrontSetback + 2) * 2
lawn(CFrame.new((street.StartX + street.EndX) / 2, 0, 0), street.EndX - street.StartX + 20, corridorZ)
lawn(CFrame.new(Config.Spawn.Position), Config.Spawn.PlazaSize + 16, Config.Spawn.PlazaSize + 16)
lawn(CFrame.new(Config.Shop.Position), 52, 56)
lawn(CFrame.new(Config.Park.Position), 52, 56)
lawn(CFrame.new(Config.Museum.FrontX + Config.Museum.Depth / 2 - 6, 0, 0), Config.Museum.Depth + 44, Config.Museum.Width + 44)
for lotIndex = 1, lotCfg.Count do
	local base = Config.GetLotCFrame(lotIndex)
	local backZ = Config.GetGardenBackZ(lotCfg.BasePlots) + 2
	lawn(base * CFrame.new(0, 0, backZ / 2), lotCfg.Width, backZ)
end

-- The flat base stays for collisions but the meadow is what you see
local ground_folder = World:FindFirstChild("Ground")
local worldBase = ground_folder and ground_folder:FindFirstChild("WorldBase")
if worldBase then
	worldBase.Transparency = 1
end
local lots = World:FindFirstChild("GardenLots")
for _, lot in ipairs(lots and lots:GetChildren() or {}) do
	local pad = lot:FindFirstChild("Pad")
	if pad then
		pad.Transparency = 1
	end
end

------------------------------------------------------------------------
-- 2. Rolling hills around the edge of the world
------------------------------------------------------------------------
local halfX, halfZ = ground.X / 2, ground.Z / 2
for step = 0, 43 do
	local angle = step / 44 * math.pi * 2
	local radius = rng:NextNumber(38, 70)
	local x = math.cos(angle) * (halfX + 60 + rng:NextNumber(-10, 30))
	local z = math.sin(angle) * (halfZ + 60 + rng:NextNumber(-10, 30))
	Terrain:FillBall(Vector3.new(x, -radius * 0.45 - 2, z), radius, Enum.Material.Grass)
end

------------------------------------------------------------------------
-- 3. Trees, bushes and wildflowers in the meadow beyond the gardens
------------------------------------------------------------------------
local LEAF = { Color3.fromRGB(124, 196, 134), Color3.fromRGB(150, 210, 150), Color3.fromRGB(252, 200, 218), Color3.fromRGB(206, 190, 236) }
local BLOOM = { Color3.fromRGB(252, 200, 218), Color3.fromRGB(250, 226, 150), Color3.fromRGB(206, 190, 236), Color3.fromRGB(255, 255, 255) }

local function puff(parent, diameter, position, color)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(diameter, diameter, diameter)
	p.Position = position
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function tree(position, scale, color)
	local m = Instance.new("Model")
	m.Name = "MeadowTree"
	local trunk = Instance.new("Part")
	trunk.Shape = Enum.PartType.Cylinder
	trunk.Size = Vector3.new(8 * scale, 1.5 * scale, 1.5 * scale)
	trunk.CFrame = CFrame.new(position + Vector3.new(0, 4 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	trunk.Color = Color3.fromRGB(168, 128, 98)
	trunk.Material = Enum.Material.SmoothPlastic
	trunk.Anchored = true
	trunk.Parent = m
	local light = color:Lerp(Color3.new(1, 1, 1), 0.28)
	puff(m, 9.5 * scale, position + Vector3.new(0, 9.5, 0) * scale, color)
	puff(m, 6.6 * scale, position + Vector3.new(3.2, 9, 1.2) * scale, color)
	puff(m, 6.8 * scale, position + Vector3.new(-3.2, 9.2, -1) * scale, color)
	puff(m, 6.2 * scale, position + Vector3.new(-0.6, 12.2, 0.4) * scale, light)
	m.Parent = scenery
end

-- Is this spot inside the street corridor, a lot, the shop, the park or the museum?
local function isBuiltArea(x, z)
	if math.abs(z) < lotCfg.FrontSetback + lotCfg.Depth + 10 and math.abs(x) < 132 then
		return true
	end
	if x < -150 and math.abs(z) < 40 then
		return true
	end
	if x > 120 and math.abs(z) < 75 then
		return true
	end
	return false
end

local placed = 0
for _ = 1, 600 do
	if placed >= 90 then
		break
	end
	local x = rng:NextNumber(-halfX + 8, halfX - 8)
	local z = rng:NextNumber(-halfZ + 8, halfZ - 8)
	if not isBuiltArea(x, z) then
		placed = placed + 1
		local roll = rng:NextNumber()
		if roll < 0.45 then
			tree(Vector3.new(x, 0, z), rng:NextNumber(0.8, 1.5), LEAF[rng:NextInteger(1, #LEAF)])
		elseif roll < 0.75 then
			local bush = Instance.new("Model")
			bush.Name = "Bush"
			local color = LEAF[rng:NextInteger(1, 2)]
			puff(bush, 4.5, Vector3.new(x, 1.6, z), color)
			puff(bush, 3.4, Vector3.new(x + 2, 1.2, z + 0.8), color)
			puff(bush, 3, Vector3.new(x - 1.8, 1.1, z - 0.6), color:Lerp(Color3.new(1, 1, 1), 0.2))
			bush.Parent = scenery
		else
			local patch = Instance.new("Model")
			patch.Name = "FlowerPatch"
			local color = BLOOM[rng:NextInteger(1, #BLOOM)]
			for _ = 1, 7 do
				puff(patch, 0.9, Vector3.new(x + rng:NextNumber(-4, 4), 1.7, z + rng:NextNumber(-4, 4)), color)
			end
			patch.Parent = scenery
		end
	end
end
scenery.Parent = World

------------------------------------------------------------------------
-- 4. Invisible walls: stay on the street, in the plaza, shop, park and lots
------------------------------------------------------------------------
local function wall(name, cframe, sizeX, sizeZ)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(sizeX, 40, sizeZ)
	p.CFrame = cframe * CFrame.new(0, 20, 0)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = barriers
	return p
end

local w, d = lotCfg.Width, lotCfg.Depth
for lotIndex = 1, lotCfg.Count do
	local base = Config.GetLotCFrame(lotIndex)
	wall("LotBack", base * CFrame.new(0, 0, d + 1), w + 4, 1)
	wall("LotSide", base * CFrame.new(-(w / 2 + 1), 0, d / 2), 1, d + 2)
	wall("LotSide", base * CFrame.new(w / 2 + 1, 0, d / 2), 1, d + 2)
end
local setback = lotCfg.FrontSetback
for _, side in ipairs({ -1, 1 }) do
	local z = side * (setback + 1.5)
	-- Gaps between neighbouring lots, and the stretch of street past the last lot
	wall("StreetGap", CFrame.new(-74, 0, z), 8, 1)
	wall("StreetGap", CFrame.new(74, 0, z), 8, 1)
	wall("StreetEnd", CFrame.new(-145, 0, side * 24), 46, 1)
	wall("StreetEnd", CFrame.new(140, 0, z), 36, 1)
	-- Around the shop (north) and the park (south)
	wall("MiddleBack", CFrame.new(0, 0, side * 68), 54, 1)
	-- Around the museum
	wall("MuseumSide", CFrame.new(198, 0, side * 62), 82, 1)
	-- Closes the corner between the street end and the museum grounds
	wall("MuseumWest", CFrame.new(157.5, 0, side * 38), 1, 49)
end
wall("PlazaWest", CFrame.new(-210, 0, 0), 1, 50)
wall("PlazaNorth", CFrame.new(-188, 0, 24), 44, 1)
wall("PlazaSouth", CFrame.new(-188, 0, -24), 44, 1)
wall("MuseumEast", CFrame.new(238, 0, 0), 1, 126)
barriers.Parent = World

------------------------------------------------------------------------
-- 5. Sky, clouds and light
------------------------------------------------------------------------
for _, child in ipairs(Lighting:GetChildren()) do
	if child:IsA("Sky") or child:IsA("ColorCorrectionEffect") then
		child:Destroy()
	end
end
for _, child in ipairs(Terrain:GetChildren()) do
	if child:IsA("Clouds") then
		child:Destroy()
	end
end

local sky = Instance.new("Sky")
sky.StarCount = 3000
sky.SunAngularSize = 16
sky.MoonAngularSize = 12
sky.Parent = Lighting

local clouds = Instance.new("Clouds")
clouds.Cover = 0.58
clouds.Density = 0.55
clouds.Color = Color3.fromRGB(255, 244, 248)
clouds.Parent = Terrain

local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.12
grade.Contrast = 0.04
grade.TintColor = Color3.fromRGB(255, 250, 244)
grade.Parent = Lighting

Lighting.ColorShift_Top = Color3.fromRGB(255, 240, 224)
Lighting.ColorShift_Bottom = Color3.fromRGB(214, 226, 255)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.3
Lighting.ShadowSoftness = 0.6
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if atmosphere then
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(214, 230, 246)
	atmosphere.Decay = Color3.fromRGB(246, 214, 226)
	atmosphere.Glare = 0.15
	atmosphere.Haze = 1.2
end

print("[WorldAtmosphere] Meadow, " .. placed .. " scenery pieces, " .. #barriers:GetChildren() .. " walls, sky and clouds done")
