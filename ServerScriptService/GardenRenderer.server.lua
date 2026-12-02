-- GardenRenderer.server.lua (ServerScriptService)
-- Draws each player's garden on their lot so everyone on the street can see it.
--
-- FlowerGrowthEngine calls _G.OnGardenStateChanged(player, state) whenever a
-- garden changes (and every few seconds while flowers grow). For each plot this
-- script:
--   * writes the plot's state onto the plot part as attributes
--     (FlowerId, FlowerName, Stage, CanHarvest, CanWater), which the client
--     reads to show the right prompt, and
--   * builds the visual: a seed mound, a sprout, a bud, then the flower.
--
-- The bloom uses the generated mesh named in FlowerDatabase (meshName) when it
-- exists in ServerStorage. Until then a simple placeholder in the flower's own
-- colors is used, so the game is playable before the meshes are made.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))

local VIEW_NAME = "FlowerView"
local STEM_COLOR = Color3.fromRGB(96, 160, 90)
local SOIL_COLOR = Color3.fromRGB(70, 48, 32)
-- Rarity presentation lives in one shared module. It is polish, so a missing
-- copy must not stop a garden from drawing.
local RarityLook
do
	local module = game:GetService("ReplicatedStorage"):WaitForChild("RarityLook", 10)
	if module then
		RarityLook = require(module)
	else
		warn("[GardenRenderer] RarityLook is missing, so flowers will draw without their tier treatment")
	end
end

local lotByUserId = {}  -- remembered so a lot can be cleared after its owner has left

------------------------------------------------------------------------
-- Building blocks
------------------------------------------------------------------------

local function makePart(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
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

local function makeStem(parent, base, height, color)
	return makePart(parent, "Stem", Vector3.new(height, 0.35, 0.35),
		base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color or STEM_COLOR, Enum.Material.Grass, Enum.PartType.Cylinder)
end

local function makeLeaf(parent, base, height, side, color)
	return makePart(parent, "Leaf", Vector3.new(0.9, 0.15, 0.45),
		base * CFrame.new(side * 0.45, height, 0) * CFrame.Angles(0, 0, math.rad(side * 25)), color or STEM_COLOR, Enum.Material.Grass)
end

local TIER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }
local function tierOf(rarity)
	return TIER[rarity] or 1
end

-- A small light on a lit tip, so a Legendary sprout glows in a bed of Commons
local function addTierGlow(part, color, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness or 0.5
	light.Range = 5
	light.Parent = part
end

-- Clone of the generated mesh, anchored and non-solid, standing on the plot
local function placeMesh(parent, flower, base, scale)
	-- Generated meshes live in ReplicatedStorage.Assets so the museum displays can use them too
	local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
	local template = flower.meshName
		and ((assets and assets:FindFirstChild(flower.meshName)) or ServerStorage:FindFirstChild(flower.meshName))
	if not template then
		return false
	end
	local clone = template:Clone()
	clone.Name = "Mesh"

	local parts = {}
	if clone:IsA("BasePart") then
		table.insert(parts, clone)
	end
	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end
	if #parts == 0 then
		clone:Destroy()
		return false
	end
	for _, part in ipairs(parts) do
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end

	if clone:IsA("Model") then
		if scale ~= 1 then
			clone:ScaleTo(clone:GetScale() * scale)
		end
		local height = clone:GetExtentsSize().Y
		clone:PivotTo(base * CFrame.new(0, height / 2, 0))
	elseif clone:IsA("BasePart") then
		clone.Size = clone.Size * scale
		clone.CFrame = base * CFrame.new(0, clone.Size.Y / 2, 0)
	else
		clone:Destroy()
		return false
	end
	clone.Parent = parent
	return true
end

local function placePlaceholderBloom(parent, flower, base, scale)
	local stemHeight = 2.2 * scale
	makeStem(parent, base, stemHeight)
	makeLeaf(parent, base, stemHeight * 0.4, -1)
	makeLeaf(parent, base, stemHeight * 0.6, 1)
	local top = base * CFrame.new(0, stemHeight, 0)
	local petal = flower.color or Color3.fromRGB(255, 200, 220)
	local center = flower.secondaryColor or Color3.fromRGB(255, 240, 200)
	-- Five petals around a center
	for index = 0, 4 do
		local angle = math.rad(index * 72)
		makePart(parent, "Petal", Vector3.new(0.9, 0.9, 0.9) * scale,
			top * CFrame.new(math.cos(angle) * 0.6 * scale, 0, math.sin(angle) * 0.6 * scale), petal, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	makePart(parent, "Center", Vector3.new(0.75, 0.75, 0.75) * scale, top * CFrame.new(0, 0.15 * scale, 0), center,
		Enum.Material.SmoothPlastic, Enum.PartType.Ball)
end

-- The whole rarity treatment, handed to ReplicatedStorage.RarityLook so a
-- Legendary flower, a Legendary cat and a Gold trophy all read the same way.
-- This used to be a PointLight and nothing else, which is why a Legendary in a
-- bed of Commons looked like a yellow Common.
--
-- `soilY` is where the ground is, for the ring of light a Legendary stands in.
local function addGlow(view, flower, anchorPart, soilY)
	if not anchorPart or not RarityLook then
		return
	end
	RarityLook.Apply(view, flower.rarity, anchorPart, flower.color or Color3.new(1, 1, 1), soilY)
end

-- A ready flower can be seen from the gate: a soft column of its own colour
-- standing up out of the bloom, which the client pulses, and more sparkle.
local function addReadyBeacon(view, flower, base)
	local beacon = makePart(view, "ReadyBeacon", Vector3.new(0.5, 7, 0.5), base * CFrame.new(0, 3.5 + 1.2, 0),
		flower.color or Color3.fromRGB(255, 220, 240), Enum.Material.Neon, Enum.PartType.Cylinder)
	beacon.CFrame = base * CFrame.new(0, 3.9, 0) * CFrame.Angles(0, 0, math.rad(90))
	beacon.Size = Vector3.new(5.2, 0.45, 0.45)
	beacon.Transparency = 0.74
	beacon.CastShadow = false
	return beacon
end

local function addReadySparkle(anchorPart, flower)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "ReadySparkle"
	emitter.Rate = 7
	emitter.Lifetime = NumberRange.new(1, 1.6)
	emitter.Speed = NumberRange.new(0.6, 1.2)
	emitter.SpreadAngle = Vector2.new(40, 40)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	emitter.Color = ColorSequence.new(flower.secondaryColor or Color3.fromRGB(255, 240, 180))
	emitter.LightEmission = 0.8
	emitter.Parent = anchorPart
end

------------------------------------------------------------------------
-- One plot
------------------------------------------------------------------------

local function clearPlot(plotPart)
	local view = plotPart:FindFirstChild(VIEW_NAME)
	if view then
		view:Destroy()
	end
	plotPart:SetAttribute("ViewKey", nil)
	plotPart:SetAttribute("FlowerId", nil)
	plotPart:SetAttribute("FlowerName", nil)
	plotPart:SetAttribute("Rarity", nil)
	plotPart:SetAttribute("Stage", nil)
	plotPart:SetAttribute("CanHarvest", nil)
	plotPart:SetAttribute("CanWater", nil)
end

local function buildView(plotPart, entry)
	local flower = FlowerDatabase.GetById(entry.flowerId)
	if not flower then
		return
	end
	local view = Instance.new("Model")
	view.Name = VIEW_NAME

	-- Top center of the soil
	local base = plotPart.CFrame * CFrame.new(0, plotPart.Size.Y / 2, 0)
	local stage = entry.stage

	-- Every stage carries a hint of the flower to come: the seed is its colour,
	-- the sprout's leaves pick up its second colour, and the bud is the bloom
	-- closed up. A player can tell what is growing without checking the plot.
	local bloomColor = flower.color or STEM_COLOR
	local leafColor = flower.secondaryColor and STEM_COLOR:Lerp(flower.secondaryColor, 0.3) or STEM_COLOR

	if stage == "Seed" then
		makePart(view, "Mound", Vector3.new(1.4, 0.7, 1.4), base * CFrame.new(0, 0.1, 0), SOIL_COLOR, Enum.Material.Ground, Enum.PartType.Ball)
		-- A seed resting in the mound, the colour of the flower it holds
		makePart(view, "Seed", Vector3.new(0.42, 0.5, 0.42), base * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(14)),
			bloomColor, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	elseif stage == "Sprout" then
		-- A sprout's build says its tier at a glance: two leaves for a Common
		-- or Uncommon, three for a Rare or Epic, four and a glowing tip for a
		-- Legendary or Mythic. The tip is the first speck of the bloom's colour.
		local tier = tierOf(flower.rarity)
		local height = 0.9 + 0.12 * (tier - 1)
		makeStem(view, base, height, leafColor)
		makeLeaf(view, base, height * 0.85, -1, leafColor)
		makeLeaf(view, base, height * 0.85, 1, leafColor)
		if tier >= 3 then
			local back = makeLeaf(view, base, height * 0.55, 1, leafColor)
			back.CFrame = base * CFrame.new(0, height * 0.55, 0.45) * CFrame.Angles(math.rad(-25), math.rad(90), 0)
		end
		if tier >= 5 then
			local front = makeLeaf(view, base, height * 0.55, -1, leafColor)
			front.CFrame = base * CFrame.new(0, height * 0.55, -0.45) * CFrame.Angles(math.rad(25), math.rad(90), 0)
		end
		local tip = makePart(view, "Tip", Vector3.new(0.3, 0.3, 0.3), base * CFrame.new(0, height + 0.12, 0), bloomColor,
			tier >= 5 and Enum.Material.Neon or Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		if tier >= 5 then
			addTierGlow(tip, bloomColor, 0.45)
		end
	elseif stage == "Budding" then
		-- A bud grows up the tiers too: a plain round bud, then one cupped in
		-- sepals, then a tall teardrop with a lit tip for a Legendary or Mythic
		local tier = tierOf(flower.rarity)
		local height = 1.7 + 0.15 * (tier - 1)
		makeStem(view, base, height, leafColor)
		makeLeaf(view, base, 0.8, -1, leafColor)
		makeLeaf(view, base, 1.1, 1, leafColor)
		if tier >= 5 then
			-- Teardrop: a wide ball low and a narrower one above it
			makePart(view, "Bud", Vector3.new(0.8, 0.8, 0.8), base * CFrame.new(0, height + 0.15, 0), bloomColor,
				Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			makePart(view, "BudTop", Vector3.new(0.52, 0.52, 0.52), base * CFrame.new(0, height + 0.62, 0), bloomColor,
				Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			local tip = makePart(view, "BudTip", Vector3.new(0.3, 0.3, 0.3), base * CFrame.new(0, height + 0.95, 0),
				flower.secondaryColor or bloomColor, Enum.Material.Neon, Enum.PartType.Ball)
			addTierGlow(tip, flower.secondaryColor or bloomColor, 0.6)
		else
			makePart(view, "Bud", Vector3.new(0.8, 1, 0.8), base * CFrame.new(0, height + 0.2, 0), bloomColor,
				Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			-- A sliver of the second colour peeking out of the top of the bud
			if flower.secondaryColor then
				makePart(view, "BudTip", Vector3.new(0.46, 0.4, 0.46), base * CFrame.new(0, height + 0.58, 0), flower.secondaryColor,
					Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			end
		end
		if tier >= 3 then
			-- Sepals cupping the bud, three of them, in the leaf colour
			for index = 0, 2 do
				local angle = math.rad(index * 120)
				makePart(view, "Sepal", Vector3.new(0.3, 0.6, 0.14),
					base * CFrame.new(math.cos(angle) * 0.36, height + 0.05, math.sin(angle) * 0.36)
						* CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, math.rad(-28)),
					leafColor, Enum.Material.Grass)
			end
		end
	else
		-- Blooming or Harvestable
		local scale = stage == "Harvestable" and 1 or 0.8
		if not placeMesh(view, flower, base, scale) then
			placePlaceholderBloom(view, flower, base, scale)
		end
		local anchorPart = view:FindFirstChildWhichIsA("BasePart", true)
		-- base is the soil the flower stands in, which is where the ring goes
		addGlow(view, flower, anchorPart, base.Position.Y)
		if entry.canHarvest and anchorPart then
			addReadySparkle(anchorPart, flower)
			addReadyBeacon(view, flower, base)
		end
	end

	view.Parent = plotPart
end

local function renderPlot(plotPart, entry)
	if not entry or not entry.flowerId then
		if plotPart:GetAttribute("ViewKey") ~= nil or plotPart:GetAttribute("FlowerId") ~= nil then
			clearPlot(plotPart)
		end
		return
	end

	-- Rebuild the visual only when what it shows has changed
	local viewKey = entry.flowerId .. "|" .. tostring(entry.stage) .. "|" .. tostring(entry.canHarvest)
	if plotPart:GetAttribute("ViewKey") ~= viewKey then
		local old = plotPart:FindFirstChild(VIEW_NAME)
		if old then
			old:Destroy()
		end
		buildView(plotPart, entry)
		plotPart:SetAttribute("ViewKey", viewKey)
	end

	plotPart:SetAttribute("FlowerId", entry.flowerId)
	plotPart:SetAttribute("FlowerName", entry.flowerName)
	plotPart:SetAttribute("Rarity", entry.rarity or (FlowerDatabase.GetById(entry.flowerId) or {}).rarity or "Common")
	plotPart:SetAttribute("Stage", entry.stage)
	plotPart:SetAttribute("CanHarvest", entry.canHarvest == true)
	plotPart:SetAttribute("CanWater", entry.canWater == true)
end

------------------------------------------------------------------------
-- Whole lot
------------------------------------------------------------------------

local function clearLot(lot)
	local plots = lot and lot:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, plotPart in ipairs(plots:GetChildren()) do
		if plotPart:IsA("BasePart") then
			clearPlot(plotPart)
		end
	end
end

_G.OnGardenStateChanged = function(player, state)
	local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
	if not lot then
		return
	end
	if lotByUserId[player.UserId] ~= lot then
		lotByUserId[player.UserId] = lot
		clearLot(lot)
	end
	local plots = lot:FindFirstChild("Plots")
	if not plots or not state or not state.plots then
		return
	end
	for slotIndex = 1, WorldConfig.Lot.ExpandedPlots do
		local plotPart = plots:FindFirstChild("Plot_" .. slotIndex)
		if plotPart then
			-- Plot keys are strings in saved data
			renderPlot(plotPart, state.plots[tostring(slotIndex)] or state.plots[slotIndex])
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	local lot = lotByUserId[player.UserId]
	lotByUserId[player.UserId] = nil
	if lot then
		clearLot(lot)
	end
end)

print("[GardenRenderer] Ready")
