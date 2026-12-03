-- CatBloom World Builder Plugin
-- Install: place this file in your Roblox Studio Plugins folder
-- Usage: click the "Build CatBloom World" button in the Plugins tab

local toolbar = plugin:CreateToolbar("CatBloom")
local buildButton = toolbar:CreateButton("Build World", "Build the CatBloom game world", "rbxassetid://6031075938")

local function makePart(parent, name, size, position, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(size[1], size[2], size[3])
	p.Position = Vector3.new(position[1], position[2], position[3])
	p.Color = Color3.fromRGB(color[1], color[2], color[3])
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Locked = true
	if transparency and transparency > 0 then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

local function makeFolder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function buildWorld()
	-- Check if already built
	if workspace:FindFirstChild("Ground") then
		warn("CatBloom world already exists! Delete the Ground part first if you want to rebuild.")
		return
	end

	print("Building CatBloom world...")

	-- ========== LIGHTING ==========
	local lighting = game:GetService("Lighting")
	lighting.Ambient = Color3.fromRGB(180, 200, 180)
	lighting.OutdoorAmbient = Color3.fromRGB(170, 190, 170)
	lighting.Brightness = 2
	lighting.ClockTime = 10.5
	lighting.GeographicLatitude = 35
	lighting.Technology = Enum.Technology.Future

	-- Remove existing effects to avoid duplicates
	for _, child in pairs(lighting:GetChildren()) do
		if child:IsA("Atmosphere") or child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") or child:IsA("SunRaysEffect") then
			child:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.3
	atmo.Offset = 0.5
	atmo.Color = Color3.fromRGB(220, 230, 240)
	atmo.Decay = Color3.fromRGB(180, 200, 220)
	atmo.Glare = 0.2
	atmo.Haze = 2
	atmo.Parent = lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.3
	bloom.Size = 24
	bloom.Threshold = 1.5
	bloom.Parent = lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.03
	cc.Contrast = 0.05
	cc.Saturation = 0.15
	cc.TintColor = Color3.fromRGB(255, 250, 240)
	cc.Parent = lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Spread = 0.5
	rays.Parent = lighting

	print("  Lighting done")

	-- ========== GROUND ==========
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then baseplate:Destroy() end

	makePart(workspace, "Ground", {600, 4, 600}, {0, -2, 0}, {120, 180, 100}, Enum.Material.Grass)

	-- Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Color = Color3.fromRGB(180, 220, 160)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Locked = true
	spawn.Parent = workspace

	print("  Ground and spawn done")

	-- ========== PATHS ==========
	local pathFolder = makeFolder(workspace, "Paths")

	-- Path to garden (south)
	for i = 0, 12 do
		makePart(pathFolder, "GardenPath_"..i, {4, 0.2, 4}, {0, 0.1, -8 - i*5}, {200, 190, 170}, Enum.Material.Cobblestone)
	end

	-- Path to museum (east)
	for i = 0, 14 do
		makePart(pathFolder, "MuseumPath_"..i, {4, 0.2, 4}, {5 + i*3, 0.1, 0}, {200, 190, 170}, Enum.Material.Cobblestone)
	end

	-- Path to shop (west)
	for i = 0, 7 do
		makePart(pathFolder, "ShopPath_"..i, {4, 0.2, 4}, {-5 - i*4, 0.1, 3}, {200, 190, 170}, Enum.Material.Cobblestone)
	end

	print("  Paths done")

	-- ========== GARDEN AREA ==========
	local garden = makeFolder(workspace, "GardenArea")

	-- Fence posts (left side)
	for i = 0, 10 do
		makePart(garden, "FenceL_"..i, {1, 3, 1}, {-22, 1.5, -15 - i*5}, {160, 120, 80}, Enum.Material.Wood)
	end
	-- Fence posts (right side)
	for i = 0, 10 do
		makePart(garden, "FenceR_"..i, {1, 3, 1}, {22, 1.5, -15 - i*5}, {160, 120, 80}, Enum.Material.Wood)
	end
	-- Fence posts (back)
	for i = 0, 8 do
		makePart(garden, "FenceB_"..i, {1, 3, 1}, {-18 + i*5, 1.5, -67}, {160, 120, 80}, Enum.Material.Wood)
	end

	-- Fence rails
	makePart(garden, "RailLeft", {0.4, 0.4, 55}, {-22, 2.5, -40}, {140, 100, 60}, Enum.Material.Wood)
	makePart(garden, "RailRight", {0.4, 0.4, 55}, {22, 2.5, -40}, {140, 100, 60}, Enum.Material.Wood)
	makePart(garden, "RailBack", {44, 0.4, 0.4}, {0, 2.5, -67}, {140, 100, 60}, Enum.Material.Wood)

	-- Garden sign
	makePart(garden, "SignPost", {1, 6, 1}, {0, 3, -12}, {140, 100, 60}, Enum.Material.Wood)
	local signBoard = makePart(garden, "SignBoard", {10, 3, 0.5}, {0, 6.5, -12}, {240, 230, 210}, Enum.Material.SmoothPlastic)
	-- Add text to sign
	local signGui = Instance.new("SurfaceGui")
	signGui.Face = Enum.NormalId.Front
	signGui.Parent = signBoard
	local signText = Instance.new("TextLabel")
	signText.Size = UDim2.new(1, 0, 1, 0)
	signText.BackgroundTransparency = 1
	signText.Text = "CatBloom Garden"
	signText.TextColor3 = Color3.fromRGB(100, 80, 60)
	signText.TextScaled = true
	signText.Font = Enum.Font.GothamBold
	signText.Parent = signGui

	-- Garden plots (4x4 grid)
	local plotFolder = makeFolder(garden, "Plots")
	local plotId = 0
	for row = 0, 3 do
		for col = 0, 3 do
			local x = -13.5 + col * 9
			local z = -22 - row * 11
			-- Raised bed border
			makePart(plotFolder, "PlotBorder_"..plotId, {8.5, 1.2, 8.5}, {x, 0.6, z}, {160, 120, 80}, Enum.Material.Wood)
			-- Soil inside
			makePart(plotFolder, "Soil_"..plotId, {7.5, 0.5, 7.5}, {x, 1.2, z}, {100, 70, 40}, Enum.Material.Sand)
			plotId = plotId + 1
		end
	end

	-- Watering station
	makePart(garden, "WaterTrough", {4, 2, 3}, {26, 1, -30}, {120, 160, 200}, Enum.Material.SmoothPlastic)
	makePart(garden, "WaterSurface", {3.5, 0.1, 2.5}, {26, 2, -30}, {80, 140, 220}, Enum.Material.Glass, 0.3)

	print("  Garden done (16 plots)")

	-- ========== MUSEUM ==========
	local museum = makeFolder(workspace, "MuseumBuilding")

	-- Museum floor
	makePart(museum, "Floor", {60, 1, 50}, {70, 0, -30}, {235, 225, 215}, Enum.Material.Marble)

	-- Walls
	makePart(museum, "WallNorth", {60, 16, 1.5}, {70, 8, -5}, {245, 240, 230}, Enum.Material.SmoothPlastic)
	makePart(museum, "WallSouth", {60, 16, 1.5}, {70, 8, -55}, {245, 240, 230}, Enum.Material.SmoothPlastic)
	makePart(museum, "WallEast", {1.5, 16, 50}, {100, 8, -30}, {245, 240, 230}, Enum.Material.SmoothPlastic)

	-- West wall with entrance
	makePart(museum, "WallWestTop", {1.5, 5, 50}, {40, 13.5, -30}, {245, 240, 230}, Enum.Material.SmoothPlastic)
	makePart(museum, "WallWestL", {1.5, 11, 18}, {40, 5.5, -46}, {245, 240, 230}, Enum.Material.SmoothPlastic)
	makePart(museum, "WallWestR", {1.5, 11, 18}, {40, 5.5, -14}, {245, 240, 230}, Enum.Material.SmoothPlastic)

	-- Roof
	makePart(museum, "Roof", {62, 1.5, 52}, {70, 16, -30}, {225, 220, 210}, Enum.Material.SmoothPlastic)

	-- Museum entrance sign
	local museumSign = makePart(museum, "MuseumSign", {12, 3, 0.5}, {40, 12, -30}, {180, 160, 220}, Enum.Material.Neon)
	local msGui = Instance.new("SurfaceGui")
	msGui.Face = Enum.NormalId.Back
	msGui.Parent = museumSign
	local msText = Instance.new("TextLabel")
	msText.Size = UDim2.new(1, 0, 1, 0)
	msText.BackgroundTransparency = 1
	msText.Text = "CatBloom Museum"
	msText.TextColor3 = Color3.fromRGB(255, 255, 255)
	msText.TextScaled = true
	msText.Font = Enum.Font.GothamBold
	msText.Parent = msGui

	-- Interior dividers
	makePart(museum, "DividerNS", {0.8, 13, 48}, {70, 6.5, -30}, {230, 225, 215}, Enum.Material.SmoothPlastic)
	makePart(museum, "DividerEW", {58, 13, 0.8}, {70, 6.5, -30}, {230, 225, 215}, Enum.Material.SmoothPlastic)

	-- Wing floors (colored)
	makePart(museum, "BotanicalFloor", {28, 0.2, 23}, {55, 0.6, -18}, {180, 220, 160}, Enum.Material.SmoothPlastic)
	makePart(museum, "CatLoungeFloor", {28, 0.2, 23}, {85, 0.6, -18}, {230, 210, 190}, Enum.Material.SmoothPlastic)
	makePart(museum, "ButterflyFloor", {28, 0.2, 23}, {55, 0.6, -42}, {210, 190, 240}, Enum.Material.SmoothPlastic)
	makePart(museum, "SeasonalFloor", {28, 0.2, 23}, {85, 0.6, -42}, {240, 210, 190}, Enum.Material.SmoothPlastic)

	-- Wing labels on walls
	local wingLabels = {
		{name = "Botanical Hall", pos = {55, 10, -5.5}, color = {140, 190, 120}},
		{name = "Cat Lounge", pos = {85, 10, -5.5}, color = {200, 170, 140}},
		{name = "Butterfly Conservatory", pos = {55, 10, -54.5}, color = {170, 140, 210}},
		{name = "Seasonal Gallery", pos = {85, 10, -54.5}, color = {210, 170, 140}},
	}
	for _, wl in ipairs(wingLabels) do
		local labelPart = makePart(museum, "Label_"..wl.name, {12, 2, 0.3}, wl.pos, wl.color, Enum.Material.Neon)
		local lg = Instance.new("SurfaceGui")
		lg.Face = Enum.NormalId.Back
		lg.Parent = labelPart
		local lt = Instance.new("TextLabel")
		lt.Size = UDim2.new(1, 0, 1, 0)
		lt.BackgroundTransparency = 1
		lt.Text = wl.name
		lt.TextColor3 = Color3.fromRGB(255, 255, 255)
		lt.TextScaled = true
		lt.Font = Enum.Font.GothamBold
		lt.Parent = lg
	end

	-- Display pedestals with glass cases in each wing
	local wingPedestals = {
		{prefix = "Botanical", cx = 55, cz = -18, color = {160, 200, 140}},
		{prefix = "CatLounge", cx = 85, cz = -18, color = {200, 180, 160}},
		{prefix = "Butterfly", cx = 55, cz = -42, color = {180, 160, 210}},
		{prefix = "Seasonal", cx = 85, cz = -42, color = {210, 180, 160}},
	}
	for _, wing in ipairs(wingPedestals) do
		for i = 0, 5 do
			local px = wing.cx - 10 + (i % 3) * 10
			local pz = wing.cz - 5 + math.floor(i / 3) * 10
			makePart(museum, "Pedestal_"..wing.prefix.."_"..i, {3, 2.5, 3}, {px, 2.25, pz}, wing.color, Enum.Material.Marble)
			makePart(museum, "GlassCase_"..wing.prefix.."_"..i, {2.8, 3.5, 2.8}, {px, 5, pz}, {200, 220, 240}, Enum.Material.Glass, 0.7)
		end
	end

	-- Curator NPC spawn marker
	local curatorSpawn = makePart(museum, "CuratorSpawn", {3, 0.2, 3}, {42, 0.6, -30}, {255, 220, 180}, Enum.Material.Neon)
	local csGui = Instance.new("SurfaceGui")
	csGui.Face = Enum.NormalId.Top
	csGui.Parent = curatorSpawn
	local csText = Instance.new("TextLabel")
	csText.Size = UDim2.new(1, 0, 1, 0)
	csText.BackgroundTransparency = 1
	csText.Text = "Curator"
	csText.TextColor3 = Color3.fromRGB(100, 80, 60)
	csText.TextScaled = true
	csText.Font = Enum.Font.GothamBold
	csText.Parent = csGui

	print("  Museum done (4 wings, 24 display cases)")

	-- ========== SHOP ==========
	local shop = makeFolder(workspace, "ShopArea")

	-- Shop floor
	makePart(shop, "ShopFloor", {20, 1, 16}, {-35, 0, 5}, {200, 180, 150}, Enum.Material.WoodPlanks)

	-- Walls
	makePart(shop, "ShopWallBack", {20, 12, 1.5}, {-35, 6, -3}, {180, 160, 130}, Enum.Material.Wood)
	makePart(shop, "ShopWallLeft", {1.5, 12, 16}, {-45, 6, 5}, {180, 160, 130}, Enum.Material.Wood)
	makePart(shop, "ShopWallRight", {1.5, 12, 16}, {-25, 6, 5}, {180, 160, 130}, Enum.Material.Wood)
	makePart(shop, "ShopRoof", {22, 1, 18}, {-35, 12, 5}, {160, 130, 100}, Enum.Material.Wood)

	-- Counter
	makePart(shop, "Counter", {14, 3.5, 2.5}, {-35, 1.75, 1}, {160, 140, 110}, Enum.Material.Wood)
	makePart(shop, "CounterTop", {14.5, 0.3, 3}, {-35, 3.5, 1}, {180, 160, 130}, Enum.Material.Wood)

	-- Shelves
	for i = 0, 2 do
		makePart(shop, "Shelf_"..i, {5, 0.3, 2}, {-41 + i*6, 5, -2}, {140, 120, 90}, Enum.Material.Wood)
		makePart(shop, "Shelf2_"..i, {5, 0.3, 2}, {-41 + i*6, 7.5, -2}, {140, 120, 90}, Enum.Material.Wood)
	end

	-- Shop sign
	local shopSign = makePart(shop, "ShopSign", {10, 3, 0.5}, {-35, 10, -3}, {220, 180, 140}, Enum.Material.Neon)
	local ssGui = Instance.new("SurfaceGui")
	ssGui.Face = Enum.NormalId.Front
	ssGui.Parent = shopSign
	local ssText = Instance.new("TextLabel")
	ssText.Size = UDim2.new(1, 0, 1, 0)
	ssText.BackgroundTransparency = 1
	ssText.Text = "Seed Shop"
	ssText.TextColor3 = Color3.fromRGB(255, 255, 255)
	ssText.TextScaled = true
	ssText.Font = Enum.Font.GothamBold
	ssText.Parent = ssGui

	-- Shopkeeper spawn
	local shopSpawn = makePart(shop, "ShopkeeperSpawn", {3, 0.2, 3}, {-35, 0.6, -1}, {255, 220, 180}, Enum.Material.Neon)
	local skGui = Instance.new("SurfaceGui")
	skGui.Face = Enum.NormalId.Top
	skGui.Parent = shopSpawn
	local skText = Instance.new("TextLabel")
	skText.Size = UDim2.new(1, 0, 1, 0)
	skText.BackgroundTransparency = 1
	skText.Text = "Shopkeeper"
	skText.TextColor3 = Color3.fromRGB(100, 80, 60)
	skText.TextScaled = true
	skText.Font = Enum.Font.GothamBold
	skText.Parent = skGui

	print("  Shop done")

	-- ========== DECORATIONS ==========
	local deco = makeFolder(workspace, "Decorations")

	-- Trees
	local treePositions = {
		{-60, 20}, {-70, -30}, {-50, -60}, {80, 30}, {110, -10},
		{120, -50}, {-80, 10}, {-30, 30}, {30, 25}, {50, 20},
		{-60, -70}, {110, -70}, {-80, -50}, {100, 30}, {-40, 40},
	}
	for i, pos in ipairs(treePositions) do
		local tx, tz = pos[1], pos[2]
		-- Skip if too close to buildings
		local skip = false
		if tx > -50 and tx < 30 and tz > -72 and tz < 15 then skip = true end
		if tx > 35 and tx < 105 and tz > -60 and tz < 0 then skip = true end

		if not skip then
			local trunkHeight = 6 + math.random() * 4
			makePart(deco, "Trunk_"..i, {2, trunkHeight, 2}, {tx, trunkHeight/2, tz}, {120, 85, 55}, Enum.Material.Wood)
			local canopySize = 7 + math.random() * 4
			local g = 150 + math.random(50)
			makePart(deco, "Canopy_"..i, {canopySize, canopySize*0.7, canopySize}, {tx, trunkHeight + canopySize*0.3, tz}, {80 + math.random(30), g, 80 + math.random(20)}, Enum.Material.Grass)
		end
	end

	-- Flower beds around spawn
	local flowerColors = {
		{220, 150, 180}, {180, 200, 220}, {240, 220, 160},
		{200, 180, 220}, {220, 200, 180}, {180, 220, 200},
	}
	for i = 1, 6 do
		local angle = (i - 1) * 60
		local fx = 14 * math.cos(math.rad(angle))
		local fz = 14 * math.sin(math.rad(angle))
		local c = flowerColors[i]
		makePart(deco, "FlowerBed_"..i, {4, 0.6, 4}, {fx, 0.3, fz}, c, Enum.Material.Grass)
	end

	-- Pond
	makePart(deco, "PondBed", {12, 0.5, 10}, {-12, -0.5, -78}, {80, 110, 80}, Enum.Material.Sand)
	makePart(deco, "PondWater", {11, 0.3, 9}, {-12, 0.0, -78}, {80, 150, 210}, Enum.Material.Glass, 0.3)

	-- Benches
	local benchSpots = {{15, 5}, {-15, -10}, {30, -68}}
	for _, bs in ipairs(benchSpots) do
		makePart(deco, "BenchSeat_"..bs[1], {6, 1.2, 2.5}, {bs[1], 1.1, bs[2]}, {150, 110, 70}, Enum.Material.Wood)
		makePart(deco, "BenchBack_"..bs[1], {6, 2.5, 0.5}, {bs[1], 2.5, bs[2]-1.25}, {150, 110, 70}, Enum.Material.Wood)
		-- Bench legs
		makePart(deco, "BenchLegL_"..bs[1], {0.4, 1.2, 2.5}, {bs[1]-2.5, 0.5, bs[2]}, {100, 80, 50}, Enum.Material.Wood)
		makePart(deco, "BenchLegR_"..bs[1], {0.4, 1.2, 2.5}, {bs[1]+2.5, 0.5, bs[2]}, {100, 80, 50}, Enum.Material.Wood)
	end

	-- Lanterns along paths
	for i = 0, 4 do
		for _, side in ipairs({-3, 3}) do
			-- Garden path lanterns
			makePart(deco, "LanternPost_G"..i.."_"..side, {0.4, 4, 0.4}, {side, 2, -15 - i*12}, {60, 60, 60}, Enum.Material.SmoothPlastic)
			makePart(deco, "LanternLight_G"..i.."_"..side, {1.2, 1.2, 1.2}, {side, 4.5, -15 - i*12}, {255, 240, 200}, Enum.Material.Neon)
		end
	end

	-- Museum path lanterns
	for i = 0, 4 do
		makePart(deco, "LanternPost_M"..i, {0.4, 4, 0.4}, {10 + i*8, 2, -3}, {60, 60, 60}, Enum.Material.SmoothPlastic)
		makePart(deco, "LanternLight_M"..i, {1.2, 1.2, 1.2}, {10 + i*8, 4.5, -3}, {255, 240, 200}, Enum.Material.Neon)
	end

	print("  Decorations done")
	print("")
	print("CatBloom world build complete!")
	print("  16 garden plots")
	print("  Museum with 4 wings and 24 display cases")
	print("  Seed Shop with counter and shelves")
	print("  Trees, flower beds, pond, benches, lanterns")
	print("  Cozy pastel lighting with atmosphere")
end

buildButton.Click:Connect(function()
	buildWorld()
end)
