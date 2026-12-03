-- WateringWell.server.lua (ServerScriptService)
-- Watering takes water. Every player carries a watering can that holds a few
-- pours, and fills it at a well. Each garden has its own well where the rain
-- barrel used to stand, and the wishing well by the street works too.
--
--   _G.UseWater(player)   takes one pour. Returns false if the can is empty.
--
-- The can's level is kept in two player attributes, WaterCan and WaterCanMax,
-- so the player's own screen can show it (WateringCanUI).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local CAN_SIZE = 6          -- Pours in a full can before any upgrade

-- A player's own can size, which the Watering Can upgrade raises. Reading it
-- through the global rather than the constant means a tier bought mid session
-- takes effect on the next fill without a rejoin. The fallback is the base
-- size, so a missing global is a normal can and never a can of zero.
local function canSize(player)
	if _G.GetToolValue then
		return _G.GetToolValue(player, "can") or CAN_SIZE
	end
	return CAN_SIZE
end
local WELL_HEIGHT = 7.5     -- Studs tall for the well on each lot

------------------------------------------------------------------------
-- The can
------------------------------------------------------------------------

local function fill(player)
	local size = canSize(player)
	player:SetAttribute("WaterCanMax", size)
	player:SetAttribute("WaterCan", size)
end

-- Buying a bigger can tops it up on the spot, so the upgrade is visible
-- without a walk to the well
_G.RefillWateringCan = fill

_G.UseWater = function(player)
	local left = player:GetAttribute("WaterCan")
	if type(left) ~= "number" then
		-- A player who joined before this script was ready starts with a full can
		fill(player)
		left = canSize(player)
	end
	if left <= 0 then
		return false
	end
	player:SetAttribute("WaterCan", left - 1)
	return true
end

Players.PlayerAdded:Connect(fill)
for _, player in ipairs(Players:GetPlayers()) do
	fill(player)
end

------------------------------------------------------------------------
-- Wells
------------------------------------------------------------------------

local function addPrompt(parent, position, objectText)
	local spot = Instance.new("Part")
	spot.Name = "WellSpot"
	spot.Size = Vector3.new(1, 1, 1)
	spot.CFrame = CFrame.new(position)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Locked = true
	spot.Parent = parent

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "FillPrompt"
	prompt.ActionText = "Fill watering can"
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		local size = canSize(player)
		local already = (player:GetAttribute("WaterCan") or 0) >= size
		fill(player)
		if _G.Notify then
			_G.Notify(player, {
				type = "Info", title = already and "Already full" or "Watering can filled",
				message = already and "Your can is brimming. Off you go." or ("Good for " .. size .. " thirsty flowers."),
				priority = "Normal",
			})
		end
		-- A little splash
		local splash = Instance.new("ParticleEmitter")
		splash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		splash.Color = ColorSequence.new(Color3.fromRGB(190, 228, 255))
		splash.Size = NumberSequence.new(0.35, 0)
		splash.Lifetime = NumberRange.new(0.5, 0.9)
		splash.Speed = NumberRange.new(5, 8)
		splash.SpreadAngle = Vector2.new(50, 50)
		splash.Acceleration = Vector3.new(0, -24, 0)
		splash.Rate = 0
		splash.Parent = spot
		splash:Emit(18)
		task.delay(1.5, function()
			splash:Destroy()
		end)
	end)
	return spot
end

-- A well made of parts, for when the well mesh is not in Assets
local function plainWell(parent, base)
	local function piece(name, size, cframe, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cframe
		p.Color = color
		p.Material = material
		p.Shape = shape or Enum.PartType.Block
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Locked = true
		p.Parent = parent
		return p
	end
	local stone = Color3.fromRGB(196, 188, 178)
	local wood = Color3.fromRGB(150, 110, 80)
	piece("WellWall", Vector3.new(2.6, 4, 4), base * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), stone, Enum.Material.Cobblestone, Enum.PartType.Cylinder)
	piece("WellWater", Vector3.new(0.2, 3.2, 3.2), base * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 205, 235), Enum.Material.Glass, Enum.PartType.Cylinder)
	for _, side in ipairs({ -1, 1 }) do
		piece("WellPost", Vector3.new(0.4, 4.4, 0.4), base * CFrame.new(side * 1.8, 4.6, 0), wood, Enum.Material.Wood)
	end
	piece("WellRoof", Vector3.new(5, 0.4, 3.4), base * CFrame.new(0, 7, 0), Color3.fromRGB(214, 120, 110), Enum.Material.Slate)
end

local function buildLotWell(lot)
	if lot:FindFirstChild("GardenWell") then
		return
	end
	local barrel = lot:FindFirstChild("RainBarrel")
	if not barrel then
		return
	end
	local at = barrel:GetPivot().Position
	local ground = lot.PrimaryPart and (lot.PrimaryPart.Position.Y + lot.PrimaryPart.Size.Y / 2) or 0.2
	local base = CFrame.new(at.X, ground, at.Z)

	local well = Instance.new("Model")
	well.Name = "GardenWell"
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Decor_wishing_well")
	if template and template:IsA("Model") then
		local mesh = template:Clone()
		mesh.Name = "WellMesh"
		for _, item in ipairs(mesh:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanTouch = false
				item.Locked = true
			elseif item:IsA("Script") or item:IsA("LocalScript") then
				item:Destroy()
			end
		end
		local size = mesh:GetExtentsSize()
		mesh:ScaleTo(mesh:GetScale() * WELL_HEIGHT / math.max(size.Y, 0.01))
		mesh:PivotTo(base)
		local boxCFrame, boxSize = mesh:GetBoundingBox()
		mesh:PivotTo(mesh:GetPivot() + (base.Position + Vector3.new(0, boxSize.Y / 2, 0) - boxCFrame.Position))
		mesh.Parent = well
		-- Something solid to bump into
		local block = Instance.new("Part")
		block.Name = "WellBlock"
		block.Size = Vector3.new(boxSize.X * 0.7, 3, boxSize.Z * 0.7)
		block.CFrame = base * CFrame.new(0, 1.5, 0)
		block.Transparency = 1
		block.Anchored = true
		block.Locked = true
		block.Parent = well
	else
		plainWell(well, base)
	end
	addPrompt(well, base.Position + Vector3.new(0, 3, 0), "Garden well")
	well.Parent = lot

	-- The well takes the rain barrel's place
	for _, item in ipairs(barrel:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Transparency = 1
			item.CanCollide = false
			item.CanQuery = false
		end
	end
end

task.spawn(function()
	local world = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
	local lots = world and world:WaitForChild("GardenLots", 30)
	if lots then
		for _, lot in ipairs(lots:GetChildren()) do
			buildLotWell(lot)
		end
		lots.ChildAdded:Connect(buildLotWell)
	end
	-- The wishing well beside the street fills cans too
	local life = world and world:FindFirstChild("StreetLife")
	local roadside = life and life:FindFirstChild("Roadside")
	local wishing = roadside and roadside:FindFirstChild("Decor_wishing_well")
	if wishing and not wishing:FindFirstChild("WellSpot") then
		local boxCFrame = wishing:GetBoundingBox()
		addPrompt(wishing, boxCFrame.Position, "Wishing well")
	end
end)

print("[WateringWell] Ready")
