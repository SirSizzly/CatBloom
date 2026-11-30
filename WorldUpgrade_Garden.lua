-- CatBloom World Upgrade: Garden Beds
-- Paste this into the command bar and click Run.
-- It adds raised wooden borders, corner posts, and stone path strips
-- to each garden plot, making them look like proper raised garden beds.

local ga = workspace:FindFirstChild("GardenArea")
if not ga then warn("GardenArea not found") return end

-- Add raised wooden borders to each plot
for _, child in pairs(ga:GetChildren()) do
    if child:IsA("BasePart") and string.match(child.Name, "^Plot_%d+$") then
        local pos = child.Position
        local sz = child.Size
        local plotNum = child.Name

        -- Raise the plot slightly
        child.Size = Vector3.new(sz.X, sz.Y + 0.5, sz.Z)
        child.Position = Vector3.new(pos.X, pos.Y + 0.25, pos.Z)
        child.Material = Enum.Material.Wood
        child.Color = Color3.fromRGB(140, 90, 55)

        -- Four border rails (raised wooden edges)
        local borders = {
            {name = "BorderN", size = Vector3.new(sz.X + 1, 1.5, 0.5), offset = Vector3.new(0, 1.2, sz.Z/2 + 0.25)},
            {name = "BorderS", size = Vector3.new(sz.X + 1, 1.5, 0.5), offset = Vector3.new(0, 1.2, -sz.Z/2 - 0.25)},
            {name = "BorderE", size = Vector3.new(0.5, 1.5, sz.Z + 1), offset = Vector3.new(sz.X/2 + 0.25, 1.2, 0)},
            {name = "BorderW", size = Vector3.new(0.5, 1.5, sz.Z + 1), offset = Vector3.new(-sz.X/2 - 0.25, 1.2, 0)},
        }

        for _, b in ipairs(borders) do
            local border = Instance.new("Part", ga)
            border.Name = plotNum .. "_" .. b.name
            border.Size = b.size
            border.Position = pos + b.offset + Vector3.new(0, 0.25, 0)
            border.Color = Color3.fromRGB(120, 75, 45)
            border.Material = Enum.Material.WoodPlanks
            border.Anchored = true
        end

        -- Four corner posts
        local corners = {
            Vector3.new(sz.X/2 + 0.25, 1.5, sz.Z/2 + 0.25),
            Vector3.new(-sz.X/2 - 0.25, 1.5, sz.Z/2 + 0.25),
            Vector3.new(sz.X/2 + 0.25, 1.5, -sz.Z/2 - 0.25),
            Vector3.new(-sz.X/2 - 0.25, 1.5, -sz.Z/2 - 0.25),
        }

        for ci, corner in ipairs(corners) do
            local post = Instance.new("Part", ga)
            post.Name = plotNum .. "_Post" .. ci
            post.Size = Vector3.new(1, 3, 1)
            post.Position = pos + corner
            post.Color = Color3.fromRGB(100, 65, 35)
            post.Material = Enum.Material.Wood
            post.Anchored = true
        end
    end
end

-- Upgrade the soil layers
for _, child in pairs(ga:GetChildren()) do
    if child:IsA("BasePart") and string.match(child.Name, "^Soil_%d+$") then
        child.Material = Enum.Material.Ground
        child.Color = Color3.fromRGB(80, 50, 30)
        child.Position = child.Position + Vector3.new(0, 0.5, 0)
    end
end

-- Upgrade the fence to WoodPlanks material
for _, child in pairs(ga:GetChildren()) do
    if child:IsA("BasePart") and child.Name == "Part" then
        if child.BrickColor.Name == "Reddish brown" or child.BrickColor.Name == "Brown" then
            child.Material = Enum.Material.WoodPlanks
            child.Color = Color3.fromRGB(150, 100, 60)
        end
    end
end

-- Add a garden entrance arch
local archLeft = Instance.new("Part", ga)
archLeft.Name = "GardenArchL"
archLeft.Size = Vector3.new(1.5, 10, 1.5)
archLeft.Position = Vector3.new(-15, 6, -20)
archLeft.Color = Color3.fromRGB(180, 160, 140)
archLeft.Material = Enum.Material.Cobblestone
archLeft.Anchored = true

local archRight = Instance.new("Part", ga)
archRight.Name = "GardenArchR"
archRight.Size = Vector3.new(1.5, 10, 1.5)
archRight.Position = Vector3.new(-5, 6, -20)
archRight.Color = Color3.fromRGB(180, 160, 140)
archRight.Material = Enum.Material.Cobblestone
archRight.Anchored = true

local archTop = Instance.new("Part", ga)
archTop.Name = "GardenArchTop"
archTop.Size = Vector3.new(12, 1.5, 2)
archTop.Position = Vector3.new(-10, 11.5, -20)
archTop.Color = Color3.fromRGB(180, 160, 140)
archTop.Material = Enum.Material.Cobblestone
archTop.Anchored = true

-- Garden arch sign
local gardenSign = Instance.new("Part", ga)
gardenSign.Name = "GardenArchSign"
gardenSign.Size = Vector3.new(10, 3, 0.5)
gardenSign.Position = Vector3.new(-10, 13.5, -20)
gardenSign.Color = Color3.fromRGB(255, 250, 240)
gardenSign.Material = Enum.Material.SmoothPlastic
gardenSign.Anchored = true

local gsg = Instance.new("SurfaceGui", gardenSign)
gsg.Face = Enum.NormalId.Front
local gtl = Instance.new("TextLabel", gsg)
gtl.Size = UDim2.new(1, 0, 1, 0)
gtl.BackgroundTransparency = 1
gtl.Text = "Your Garden"
gtl.TextColor3 = Color3.fromRGB(100, 160, 80)
gtl.TextScaled = true
gtl.Font = Enum.Font.GothamBold

print("Garden upgraded: raised beds, borders, posts, arch entrance")
