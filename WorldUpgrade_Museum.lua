-- CatBloom World Upgrade: Museum Exterior
-- Paste this entire script into the Roblox Studio command bar and click Run.
-- It adds a pitched roof, windows, a proper doorway arch, exterior planters,
-- and a "CatBloom Museum" sign to the existing MuseumBuilding.

local mb = workspace:FindFirstChild("MuseumBuilding")
if not mb then warn("MuseumBuilding not found") return end

-- Get the existing roof and remove the flat one
local oldRoof = mb:FindFirstChild("Roof")
local roofY = 20
local roofZ = 0
local roofX = 30
if oldRoof then
    roofY = oldRoof.Position.Y
    roofZ = oldRoof.Position.Z
    roofX = oldRoof.Position.X
    oldRoof:Destroy()
end

-- Pitched roof (two angled slabs using WedgeParts)
local function makeRoofSide(name, posX, posY, posZ, sizeX, sizeY, sizeZ, rotY)
    local w = Instance.new("WedgePart", mb)
    w.Name = name
    w.Size = Vector3.new(sizeX, sizeY, sizeZ)
    w.Position = Vector3.new(posX, posY, posZ)
    w.Orientation = Vector3.new(0, rotY, 0)
    w.Color = Color3.fromRGB(180, 140, 120)
    w.Material = Enum.Material.Wood
    w.Anchored = true
    return w
end

-- Left roof slope
makeRoofSide("RoofLeft", roofX - 15, roofY + 4, roofZ, 52, 8, 32, 0)
-- Right roof slope
makeRoofSide("RoofRight", roofX + 15, roofY + 4, roofZ, 52, 8, 32, 180)

-- Ridge beam along the top
local ridge = Instance.new("Part", mb)
ridge.Name = "RoofRidge"
ridge.Size = Vector3.new(54, 1.5, 2)
ridge.Position = Vector3.new(roofX, roofY + 8, roofZ)
ridge.Color = Color3.fromRGB(160, 120, 100)
ridge.Material = Enum.Material.Wood
ridge.Anchored = true

-- Windows (4 on each long wall)
local wallY = 10
for i = 0, 3 do
    for _, side in ipairs({-26, 26}) do
        local frame = Instance.new("Part", mb)
        frame.Name = "Window_" .. (side > 0 and "N" or "S") .. i
        frame.Size = Vector3.new(1.5, 6, 8)
        frame.Position = Vector3.new(roofX - 20 + (i * 14), wallY, roofZ + side)
        frame.Color = Color3.fromRGB(200, 220, 240)
        frame.Material = Enum.Material.Glass
        frame.Transparency = 0.5
        frame.Anchored = true
    end
end

-- Doorway arch (replace part of the west wall)
local arch = Instance.new("Part", mb)
arch.Name = "DoorFrame"
arch.Size = Vector3.new(2.5, 14, 12)
arch.Position = Vector3.new(roofX - 31, 8, roofZ)
arch.Color = Color3.fromRGB(220, 200, 180)
arch.Material = Enum.Material.SmoothPlastic
arch.Anchored = true

-- Door opening (cut visual with a dark recessed part)
local doorOpen = Instance.new("Part", mb)
doorOpen.Name = "DoorOpening"
doorOpen.Size = Vector3.new(1, 10, 8)
doorOpen.Position = Vector3.new(roofX - 31, 6, roofZ)
doorOpen.Color = Color3.fromRGB(40, 35, 30)
doorOpen.Material = Enum.Material.SmoothPlastic
doorOpen.Anchored = true

-- Exterior planters (flower boxes along the south wall)
for i = 0, 3 do
    local planter = Instance.new("Part", mb)
    planter.Name = "Planter_" .. i
    planter.Size = Vector3.new(3, 3, 10)
    planter.Position = Vector3.new(roofX - 20 + (i * 14), 2.5, roofZ - 27)
    planter.Color = Color3.fromRGB(160, 100, 70)
    planter.Material = Enum.Material.Wood
    planter.Anchored = true

    -- Soil in planter
    local soil = Instance.new("Part", mb)
    soil.Name = "PlanterSoil_" .. i
    soil.Size = Vector3.new(2.5, 1, 9.5)
    soil.Position = Vector3.new(roofX - 20 + (i * 14), 4.2, roofZ - 27)
    soil.Color = Color3.fromRGB(90, 60, 40)
    soil.Material = Enum.Material.Ground
    soil.Anchored = true
end

-- Museum sign above entrance
local signBoard = Instance.new("Part", mb)
signBoard.Name = "MuseumEntranceSign"
signBoard.Size = Vector3.new(1, 4, 16)
signBoard.Position = Vector3.new(roofX - 32, 16, roofZ)
signBoard.Color = Color3.fromRGB(255, 250, 240)
signBoard.Material = Enum.Material.SmoothPlastic
signBoard.Anchored = true

local sg = Instance.new("SurfaceGui", signBoard)
sg.Face = Enum.NormalId.Left
sg.Name = "SignGui"
local tl = Instance.new("TextLabel", sg)
tl.Size = UDim2.new(1, 0, 1, 0)
tl.BackgroundTransparency = 1
tl.Text = "CatBloom Museum"
tl.TextColor3 = Color3.fromRGB(120, 90, 70)
tl.TextScaled = true
tl.Font = Enum.Font.GothamBold

print("Museum exterior upgraded: pitched roof, windows, doorway, planters, sign")
