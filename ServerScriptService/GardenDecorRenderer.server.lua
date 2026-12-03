-- GardenDecorRenderer.server.lua (ServerScriptService)
-- Draws each player's placed decorations in their front yard, where everyone
-- walking down the street can see them.
--
-- GardenDecorationSystem calls _G.OnDecorationsChanged(player) after every
-- place, move, rotate or pick up. The yard is redrawn from the saved layout.
--
-- A decoration uses the generated mesh ReplicatedStorage.Assets.Decor_<id>
-- when it exists. Until then a simple stand-in is built from parts, so every
-- item in the shop shows up in the world.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local DecorationDatabase = require(ServerStorage:WaitForChild("DecorationDatabase"))

local FOLDER_NAME = "Decorations"
local TILE = WorldConfig.Decor.Tile
local DecorLayout = require(ReplicatedStorage:WaitForChild("DecorLayout"))

local PALETTE = {
	wood = Color3.fromRGB(160, 118, 84),
	darkWood = Color3.fromRGB(112, 82, 60),
	stone = Color3.fromRGB(196, 190, 178),
	cream = Color3.fromRGB(255, 246, 228),
	leaf = Color3.fromRGB(122, 190, 128),
	water = Color3.fromRGB(140, 200, 228),
	lamp = Color3.fromRGB(255, 232, 170),
	blossom = Color3.fromRGB(255, 190, 210),
	lavender = Color3.fromRGB(200, 180, 240),
	clay = Color3.fromRGB(214, 140, 104),
	iron = Color3.fromRGB(86, 86, 96),
	crystal = Color3.fromRGB(170, 215, 245),
	autumn = Color3.fromRGB(232, 150, 84),
}

local RARITY_ACCENT = {
	Common = PALETTE.cream, Uncommon = PALETTE.leaf, Rare = PALETTE.crystal,
	Epic = PALETTE.lavender, Legendary = PALETTE.lamp, Mythic = PALETTE.blossom,
}

local lotByUserId = {}

------------------------------------------------------------------------
-- Building blocks
------------------------------------------------------------------------

local function makePart(parent, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = parent
	return part
end

local function disc(parent, diameter, height, cframe, color, material)
	return makePart(parent, Vector3.new(height, diameter, diameter), cframe * CFrame.Angles(0, 0, math.rad(90)),
		color, material, Enum.PartType.Cylinder)
end

local function glow(part, range)
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = range or 10
	light.Brightness = 0.8
	light.Parent = part
end

-- Stand-ins by category. base sits on the ground at the centre of the footprint;
-- fw and fd are the footprint in studs.
local STAND_INS = {}

STAND_INS.Fences = function(model, base, fw, fd, deco)
	local color = deco.id == "wrought_iron_fence" and PALETTE.iron
		or deco.id == "stone_wall" and PALETTE.stone
		or deco.id == "hedge_wall" and PALETTE.leaf
		or deco.id == "bamboo_fence" and PALETTE.wood or PALETTE.cream
	if deco.id == "stone_wall" or deco.id == "hedge_wall" then
		makePart(model, Vector3.new(fw - 0.2, 2, 0.9), base * CFrame.new(0, 1, 0), color,
			deco.id == "stone_wall" and Enum.Material.Cobblestone or Enum.Material.Grass)
		return
	end
	for x = -fw / 2 + 0.3, fw / 2 - 0.3, 0.6 do
		makePart(model, Vector3.new(0.35, 2.2, 0.2), base * CFrame.new(x, 1.1, 0), color)
	end
	makePart(model, Vector3.new(fw - 0.2, 0.25, 0.15), base * CFrame.new(0, 1.5, 0.1), color)
	if deco.id == "rose_trellis_fence" then
		for x = -fw / 2 + 0.5, fw / 2 - 0.5, 0.9 do
			makePart(model, Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(x, 1.9, -0.15), PALETTE.blossom, nil, Enum.PartType.Ball)
		end
	end
end

STAND_INS.Paths = function(model, base, fw, fd, deco)
	local color = deco.id == "crystal_path" and PALETTE.crystal
		or deco.id == "brick_path" and PALETTE.clay
		or deco.id == "dirt_path" and PALETTE.wood
		or deco.id == "autumn_leaf_path" and PALETTE.autumn or PALETTE.stone
	local material = deco.id == "brick_path" and Enum.Material.Brick
		or deco.id == "cobblestone_path" and Enum.Material.Cobblestone
		or deco.id == "crystal_path" and Enum.Material.Glass or Enum.Material.Slate
	if deco.id == "stepping_stones" then
		disc(model, 1.1, 0.16, base * CFrame.new(-0.25, 0.12, -0.3), color, material)
		disc(model, 0.8, 0.16, base * CFrame.new(0.35, 0.12, 0.4), color, material)
	else
		makePart(model, Vector3.new(fw - 0.1, 0.16, fd - 0.1), base * CFrame.new(0, 0.12, 0), color, material)
	end
end

STAND_INS.Seating = function(model, base, fw, fd, deco)
	if deco.id == "picnic_blanket" then
		makePart(model, Vector3.new(fw - 0.3, 0.1, fd - 0.3), base * CFrame.new(0, 0.1, 0), PALETTE.blossom, Enum.Material.SmoothPlastic)
		makePart(model, Vector3.new(0.8, 0.6, 0.6), base * CFrame.new(0.5, 0.4, 0.3), PALETTE.wood, Enum.Material.WoodPlanks)
		return
	end
	if deco.id == "mushroom_stool" then
		disc(model, 0.6, 0.8, base * CFrame.new(0, 0.4, 0), PALETTE.cream)
		makePart(model, Vector3.new(1.4, 0.7, 1.4), base * CFrame.new(0, 0.95, 0), PALETTE.blossom, nil, Enum.PartType.Ball)
		return
	end
	local seat = math.max(fw, fd) - 0.3
	local color = string.find(deco.id, "hammock") and PALETTE.lavender or PALETTE.wood
	makePart(model, Vector3.new(seat, 0.25, 1), base * CFrame.new(0, 1, 0), color, Enum.Material.WoodPlanks)
	makePart(model, Vector3.new(seat, 1, 0.2), base * CFrame.new(0, 1.6, 0.45), color, Enum.Material.WoodPlanks)
	for _, x in ipairs({ -seat / 2 + 0.2, seat / 2 - 0.2 }) do
		makePart(model, Vector3.new(0.25, 1, 0.9), base * CFrame.new(x, 0.5, 0), PALETTE.cream)
	end
end

STAND_INS.Lighting = function(model, base, fw, fd, deco)
	local color = deco.id == "aurora_lamp" and PALETTE.crystal
		or deco.id == "firefly_jar" and PALETTE.leaf
		or deco.id == "snow_globe_lamp" and PALETTE.crystal or PALETTE.lamp
	if deco.id == "fairy_lights" then
		for _, x in ipairs({ -fw / 2 + 0.2, fw / 2 - 0.2 }) do
			makePart(model, Vector3.new(0.2, 3, 0.2), base * CFrame.new(x, 1.5, 0), PALETTE.darkWood, Enum.Material.Wood)
		end
		for step = 0, 4 do
			local bulb = makePart(model, Vector3.new(0.35, 0.35, 0.35),
				base * CFrame.new(-fw / 2 + 0.4 + step * (fw - 0.8) / 4, 2.8 - math.sin(step / 4 * math.pi) * 0.5, 0),
				color, Enum.Material.Neon, Enum.PartType.Ball)
			if step == 2 then
				glow(bulb, 10)
			end
		end
		return
	end
	local tall = deco.id == "candle_cluster" or deco.id == "firefly_jar"
	local height = tall and 0.6 or 2.6
	makePart(model, Vector3.new(0.25, height, 0.25), base * CFrame.new(0, height / 2, 0), PALETTE.darkWood, Enum.Material.Wood)
	local bulb = makePart(model, Vector3.new(0.8, 0.8, 0.8), base * CFrame.new(0, height + 0.3, 0), color, Enum.Material.Neon, Enum.PartType.Ball)
	glow(bulb, 12)
end

STAND_INS.WaterFeatures = function(model, base, fw, fd, deco)
	local span = math.min(fw, fd) - 0.3
	if deco.id == "stream_bridge" then
		makePart(model, Vector3.new(fw - 0.2, 0.2, fd - 0.2), base * CFrame.new(0, 0.12, 0), PALETTE.water, Enum.Material.Glass)
		makePart(model, Vector3.new(fw - 0.4, 0.3, 1.6), base * CFrame.new(0, 0.7, 0), PALETTE.wood, Enum.Material.WoodPlanks)
		return
	end
	disc(model, span, 0.5, base * CFrame.new(0, 0.25, 0), PALETTE.stone, Enum.Material.Slate)
	disc(model, span - 0.5, 0.52, base * CFrame.new(0, 0.26, 0), PALETTE.water, Enum.Material.Glass)
	if deco.id == "small_fountain" or deco.id == "birdbath" then
		disc(model, 0.5, 1.6, base * CFrame.new(0, 1, 0), PALETTE.stone, Enum.Material.Slate)
		disc(model, span * 0.55, 0.25, base * CFrame.new(0, 1.85, 0), PALETTE.water, Enum.Material.Glass)
	elseif deco.id == "wishing_well" then
		for _, x in ipairs({ -span / 2 + 0.2, span / 2 - 0.2 }) do
			makePart(model, Vector3.new(0.25, 3, 0.25), base * CFrame.new(x, 1.5, 0), PALETTE.darkWood, Enum.Material.Wood)
		end
		makePart(model, Vector3.new(span + 0.4, 0.3, 1.6), base * CFrame.new(0, 3.1, 0), PALETTE.clay, Enum.Material.Slate)
	else
		disc(model, 0.9, 0.06, base * CFrame.new(0.5, 0.55, -0.3), PALETTE.leaf)
		disc(model, 0.7, 0.06, base * CFrame.new(-0.6, 0.55, 0.4), PALETTE.leaf)
	end
end

STAND_INS.Statues = function(model, base, fw, fd, deco)
	if deco.id == "cherry_blossom_tree" then
		disc(model, 0.7, 3.4, base * CFrame.new(0, 1.7, 0), PALETTE.darkWood, Enum.Material.Wood)
		for _, puff in ipairs({ { 0, 4.2, 0, 3.2 }, { -1, 3.6, 0.4, 2.2 }, { 1, 3.7, -0.3, 2.3 } }) do
			makePart(model, Vector3.new(puff[4], puff[4], puff[4]), base * CFrame.new(puff[1], puff[2], puff[3]),
				PALETTE.blossom, nil, Enum.PartType.Ball)
		end
		return
	end
	local color = (deco.id == "crystal_obelisk" or deco.id == "ice_sculpture") and PALETTE.crystal or PALETTE.stone
	local material = color == PALETTE.crystal and Enum.Material.Glass or Enum.Material.Slate
	disc(model, 1.3, 0.3, base * CFrame.new(0, 0.15, 0), PALETTE.stone, Enum.Material.Slate)
	makePart(model, Vector3.new(0.8, 1.6, 0.8), base * CFrame.new(0, 1.1, 0), color, material)
	makePart(model, Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(0, 2.3, 0), color, material, Enum.PartType.Ball)
end

STAND_INS.Planters = function(model, base, fw, fd, deco)
	if deco.id == "raised_bed" or deco.id == "pumpkin_patch" then
		makePart(model, Vector3.new(fw - 0.2, 0.6, fd - 0.2), base * CFrame.new(0, 0.3, 0), PALETTE.wood, Enum.Material.WoodPlanks)
		local color = deco.id == "pumpkin_patch" and PALETTE.autumn or PALETTE.blossom
		for x = -fw / 2 + 0.6, fw / 2 - 0.6, 0.9 do
			makePart(model, Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(x, 0.85, 0), color, nil, Enum.PartType.Ball)
		end
		return
	end
	local lift = (deco.id == "hanging_basket" or deco.id == "floating_planter") and 2 or 0
	if deco.id == "hanging_basket" or deco.id == "vine_trellis" then
		makePart(model, Vector3.new(0.2, 3, 0.2), base * CFrame.new(0.5, 1.5, 0), PALETTE.darkWood, Enum.Material.Wood)
	end
	disc(model, 1, 0.8, base * CFrame.new(0, 0.4 + lift, 0), PALETTE.clay)
	makePart(model, Vector3.new(1.2, 0.9, 1.2), base * CFrame.new(0, 1 + lift, 0), PALETTE.leaf, nil, Enum.PartType.Ball)
	makePart(model, Vector3.new(0.45, 0.45, 0.45), base * CFrame.new(0.2, 1.45 + lift, 0.1), PALETTE.blossom, nil, Enum.PartType.Ball)
end

STAND_INS.Arches = function(model, base, fw, fd, deco)
	local color = deco.id == "moongate" and PALETTE.stone or deco.id == "garden_gate" and PALETTE.cream or PALETTE.wood
	for _, x in ipairs({ -fw / 2 + 0.25, fw / 2 - 0.25 }) do
		makePart(model, Vector3.new(0.35, 3.6, 0.35), base * CFrame.new(x, 1.8, 0), color, Enum.Material.Wood)
	end
	makePart(model, Vector3.new(fw, 0.35, 0.5), base * CFrame.new(0, 3.75, 0), color, Enum.Material.Wood)
	if deco.id == "rose_arch" or deco.id == "wooden_arbor" then
		for x = -fw / 2 + 0.4, fw / 2 - 0.4, 0.8 do
			makePart(model, Vector3.new(0.55, 0.55, 0.55), base * CFrame.new(x, 4.05, 0),
				deco.id == "rose_arch" and PALETTE.blossom or PALETTE.leaf, nil, Enum.PartType.Ball)
		end
	end
end

STAND_INS.Signs = function(model, base, fw, fd, deco)
	makePart(model, Vector3.new(0.25, 2.2, 0.25), base * CFrame.new(0, 1.1, 0), PALETTE.darkWood, Enum.Material.Wood)
	makePart(model, Vector3.new(1.5, 0.9, 0.15), base * CFrame.new(0, 2, -0.12), PALETTE.cream, Enum.Material.WoodPlanks)
end

------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------

-- A clone of the generated mesh, sized to its footprint
local function placeMesh(model, deco, base, fw, fd)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Decor_" .. deco.id)
	if not template or not template:IsA("Model") then
		return false
	end
	local clone = template:Clone()
	local parts = 0
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			parts = parts + 1
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end
	if parts == 0 then
		clone:Destroy()
		return false
	end
	-- Meshes come out facing any which way. Turn a long piece so its long side
	-- runs along the long side of its footprint.
	local size = clone:GetExtentsSize()
	local turn = 0
	if math.abs(fw - fd) > 0.1 and math.abs(size.X - size.Z) > 0.3 and ((size.X > size.Z) ~= (fw > fd)) then
		turn = 90
	end
	local sizeX, sizeZ = math.max(size.X, 0.01), math.max(size.Z, 0.01)
	if turn == 90 then
		sizeX, sizeZ = sizeZ, sizeX
	end
	-- Generated meshes come in all sizes, so each one is scaled to fill its
	-- footprint. Tall thin pieces are capped so a lamp does not become a tower.
	local isPath = deco.category == "Paths"
	local fill = isPath and 1 or DecorLayout.Fill
	local scale = math.min(fw * fill / sizeX, fd * fill / sizeZ)
	-- Height is capped from the footprint in studs: a one-unit piece may stand
	-- about as tall as a character, a bigger one taller
	local maxHeight = isPath and 0.5 or (2.0 + 1.1 * math.max(fw, fd))
	scale = math.clamp(math.min(scale, maxHeight / math.max(size.Y, 0.01)), 0.2, 12)
	clone:ScaleTo(clone:GetScale() * scale)
	clone:PivotTo(base * CFrame.Angles(0, math.rad(turn), 0))
	-- Stand it on the ground, centred on its footprint
	local boxCFrame, boxSize = clone:GetBoundingBox()
	local wanted = Vector3.new(base.Position.X, base.Position.Y + boxSize.Y / 2, base.Position.Z)
	clone:PivotTo(clone:GetPivot() + (wanted - boxCFrame.Position))
	clone.Name = "Mesh"
	clone.Parent = model
	-- Lamps and lanterns light the yard at night
	if deco.category == "Lighting" then
		local holder = clone:FindFirstChildWhichIsA("BasePart", true)
		if holder then
			local light = Instance.new("PointLight")
			light.Color = PALETTE.lamp
			light.Range = 12
			light.Brightness = 0.8
			light.Parent = holder
		end
	end
	return true
end

local function drawYard(player)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return
	end
	lotByUserId[player.UserId] = lot
	local old = lot:FindFirstChild(FOLDER_NAME)
	if old then
		old:Destroy()
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local placed = data and data.decorations and data.decorations.placed
	if not placed or #placed == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	local lotBase = WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))
	for _, placement in ipairs(placed) do
		local deco = DecorationDatabase.GetById(placement.decoId)
		if deco then
			-- Free placement: x and z in studs in lot space, any rotation. A
			-- placement from the old grid carries gridX and gridZ and no x,
			-- and is read as the centre of its old tiles.
			local rotation = placement.rotation or 0
			local x, z = placement.x, placement.z
			if type(x) ~= "number" or type(z) ~= "number" then
				x, z = DecorLayout.FromGrid(WorldConfig.Decor, placement.gridX or 0, placement.gridZ or 0, deco.gridSize, rotation)
			end
			local fw, fd = DecorLayout.Footprint(deco)
			local base = lotBase * CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-rotation), 0)
			local model = Instance.new("Model")
			model.Name = placement.id
			model:SetAttribute("DecoId", deco.id)
			if not placeMesh(model, deco, base, fw, fd) then
				local build = STAND_INS[deco.category] or STAND_INS.Statues
				build(model, base, fw, fd, deco)
			end
			-- Rare pieces get a soft ring so they read as special
			if deco.rarity ~= "Common" and deco.rarity ~= "Uncommon" and deco.category ~= "Paths" then
				local ring = disc(model, math.min(fw, fd) * 0.9, 0.05, base * CFrame.new(0, 0.06, 0),
					RARITY_ACCENT[deco.rarity] or PALETTE.cream, Enum.Material.Neon)
				ring.Transparency = 0.6
			end
			model.Parent = folder
		end
	end
	folder.Parent = lot
end

_G.OnDecorationsChanged = drawYard

local function onPlayerAdded(player)
	task.spawn(function()
		for _ = 1, 60 do
			local ready = _G.PlayerData and _G.PlayerData.GetData(player)
			if ready and _G.GetPlayerLot and _G.GetPlayerLot(player) then
				break
			end
			task.wait(0.5)
		end
		if player.Parent then
			drawYard(player)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	local lot = lotByUserId[player.UserId]
	lotByUserId[player.UserId] = nil
	local folder = lot and lot:FindFirstChild(FOLDER_NAME)
	if folder then
		folder:Destroy()
	end
end)

print("[GardenDecorRenderer] Ready")
