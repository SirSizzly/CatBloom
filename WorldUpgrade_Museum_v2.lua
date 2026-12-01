-- CatBloom Museum v2: Classical Temple with Full Exterior (AC inspired)
-- Tears down existing museum, rebuilds with columns, pediment, steps,
-- plus walkway, hedges, lamp posts, bollards, and seating area

local mb = workspace:FindFirstChild("MuseumBuilding")
if not mb then warn("MuseumBuilding not found") return end

local cx, cz = 30, 0
local baseY = 1

-- Clear ALL existing children to start fresh
for _, child in pairs(mb:GetChildren()) do
    child:Destroy()
end

if mb:IsA("BasePart") then
    mb.Size = Vector3.new(90, 1, 60)
    mb.Position = Vector3.new(cx, baseY, cz)
    mb.Color = Color3.fromRGB(220, 210, 195)
    mb.Material = Enum.Material.Marble
    mb.Anchored = true
end

local function mkPart(name, size, pos, color, mat, parent, transparency)
    local p = Instance.new("Part", parent or mb)
    p.Name = name
    p.Size = size
    p.Position = pos
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Anchored = true
    if transparency then p.Transparency = transparency end
    return p
end

local cream = Color3.fromRGB(235, 225, 210)
local stone = Color3.fromRGB(200, 190, 175)
local darkStone = Color3.fromRGB(160, 150, 135)
local marble = Color3.fromRGB(240, 235, 225)
local roofTile = Color3.fromRGB(140, 170, 160)
local warmWood = Color3.fromRGB(160, 120, 80)
local doorDark = Color3.fromRGB(50, 40, 35)
local hedge = Color3.fromRGB(60, 120, 50)
local grass = Color3.fromRGB(100, 160, 70)
local iron = Color3.fromRGB(55, 55, 55)

-- FOUNDATION
mkPart("Foundation", Vector3.new(92, 2, 62), Vector3.new(cx, baseY + 1, cz), stone, Enum.Material.Cobblestone)

-- MAIN BUILDING BODY
mkPart("MainBody", Vector3.new(80, 20, 50), Vector3.new(cx, baseY + 12, cz), cream, Enum.Material.SmoothPlastic)

-- FRONT STEPS (5 tiers for a grand approach)
for step = 0, 4 do
    mkPart("Step" .. step, Vector3.new(30 - (step * 2), 1.2, 3), Vector3.new(cx, baseY + 2 + (step * 1.2), cz - 31 + (step * 2)), stone, Enum.Material.Cobblestone)
end

-- PORTICO FLOOR
mkPart("PorticoFloor", Vector3.new(26, 1, 10), Vector3.new(cx, baseY + 8, cz - 22), marble, Enum.Material.Marble)

-- COLUMNS (6 across the front)
local columnPositions = {-11, -6.5, -2, 2, 6.5, 11}
for i, offset in ipairs(columnPositions) do
    mkPart("ColBase_" .. i, Vector3.new(2.5, 1.5, 2.5), Vector3.new(cx + offset, baseY + 9.25, cz - 25), darkStone, Enum.Material.Cobblestone)
    mkPart("Column_" .. i, Vector3.new(1.8, 12, 1.8), Vector3.new(cx + offset, baseY + 16, cz - 25), marble, Enum.Material.Marble)
    mkPart("ColCap_" .. i, Vector3.new(2.8, 1.5, 2.8), Vector3.new(cx + offset, baseY + 22.75, cz - 25), marble, Enum.Material.Marble)
end

-- ENTABLATURE
mkPart("Entablature", Vector3.new(28, 2, 3), Vector3.new(cx, baseY + 24.5, cz - 25), cream, Enum.Material.SmoothPlastic)

-- PEDIMENT
local pedL = Instance.new("WedgePart", mb)
pedL.Name = "PedimentLeft"
pedL.Size = Vector3.new(3, 6, 14)
pedL.Position = Vector3.new(cx - 7, baseY + 28.5, cz - 25)
pedL.Color = cream
pedL.Material = Enum.Material.SmoothPlastic
pedL.Anchored = true

local pedR = Instance.new("WedgePart", mb)
pedR.Name = "PedimentRight"
pedR.Size = Vector3.new(3, 6, 14)
pedR.Position = Vector3.new(cx + 7, baseY + 28.5, cz - 25)
pedR.Orientation = Vector3.new(0, 180, 0)
pedR.Color = cream
pedR.Material = Enum.Material.SmoothPlastic
pedR.Anchored = true

-- MAIN ROOF
local roofL = Instance.new("WedgePart", mb)
roofL.Name = "RoofLeft"
roofL.Size = Vector3.new(50, 6, 40)
roofL.Position = Vector3.new(cx - 20, baseY + 25, cz)
roofL.Color = roofTile
roofL.Material = Enum.Material.Slate
roofL.Anchored = true

local roofR = Instance.new("WedgePart", mb)
roofR.Name = "RoofRight"
roofR.Size = Vector3.new(50, 6, 40)
roofR.Position = Vector3.new(cx + 20, baseY + 25, cz)
roofR.Orientation = Vector3.new(0, 180, 0)
roofR.Color = roofTile
roofR.Material = Enum.Material.Slate
roofR.Anchored = true

-- ENTRANCE
mkPart("DoorFrame", Vector3.new(2, 14, 10), Vector3.new(cx, baseY + 15, cz - 25), stone, Enum.Material.SmoothPlastic)
mkPart("DoorOpening", Vector3.new(1, 12, 7), Vector3.new(cx, baseY + 14, cz - 25), doorDark, Enum.Material.SmoothPlastic)

-- FRONT WALL SECTIONS
mkPart("FrontWallL", Vector3.new(2, 16, 7), Vector3.new(cx - 9, baseY + 16, cz - 25), cream, Enum.Material.SmoothPlastic)
mkPart("FrontWallR", Vector3.new(2, 16, 7), Vector3.new(cx + 9, baseY + 16, cz - 25), cream, Enum.Material.SmoothPlastic)

-- WINDOWS
for i = 0, 3 do
    for _, side in ipairs({-25, 25}) do
        mkPart("WinFrame_" .. (side > 0 and "N" or "S") .. i, Vector3.new(1.8, 8, 7), Vector3.new(cx - 30 + (i * 20), baseY + 13, cz + side), darkStone, Enum.Material.Cobblestone)
        mkPart("Window_" .. (side > 0 and "N" or "S") .. i, Vector3.new(1.5, 7, 6), Vector3.new(cx - 30 + (i * 20), baseY + 13, cz + side), Color3.fromRGB(180, 200, 220), Enum.Material.Glass, nil, 0.4)
    end
end

-- WING DIVIDERS (interior color accents)
mkPart("WingBotanical", Vector3.new(1, 18, 48), Vector3.new(cx - 20, baseY + 11, cz), Color3.fromRGB(140, 180, 140), Enum.Material.SmoothPlastic)
mkPart("WingCats", Vector3.new(1, 18, 48), Vector3.new(cx + 20, baseY + 11, cz), Color3.fromRGB(200, 170, 130), Enum.Material.SmoothPlastic)

-- MEDALLION
mkPart("Medallion", Vector3.new(0.5, 4, 4), Vector3.new(cx, baseY + 21, cz - 25.5), Color3.fromRGB(180, 160, 120), Enum.Material.Marble)

-- ============================================================
-- EXTERIOR LANDSCAPING (the walk-up experience)
-- ============================================================

-- COBBLESTONE WALKWAY leading to museum entrance
for w = 0, 6 do
    mkPart("Walkway_" .. w, Vector3.new(10, 0.3, 8), Vector3.new(cx, baseY + 0.15, cz - 35 - (w * 8)), darkStone, Enum.Material.Cobblestone)
end

-- WALKWAY BORDER STONES
for w = 0, 6 do
    for _, xOff in ipairs({-5.5, 5.5}) do
        mkPart("WalkBorder_" .. w .. "_" .. (xOff > 0 and "R" or "L"), Vector3.new(1, 0.6, 8), Vector3.new(cx + xOff, baseY + 0.3, cz - 35 - (w * 8)), stone, Enum.Material.Cobblestone)
    end
end

-- HEDGE ROWS along the walkway (green bush spheres)
for h = 0, 5 do
    for _, xOff in ipairs({-10, 10}) do
        local bush = mkPart("Hedge_" .. h .. "_" .. (xOff > 0 and "R" or "L"), Vector3.new(5, 4, 5), Vector3.new(cx + xOff, baseY + 2.5, cz - 38 - (h * 10)), hedge, Enum.Material.Grass)
        -- Make them rounder looking with a mesh would be ideal but Part works
    end
end

-- IRON BOLLARDS along the walkway
for b = 0, 5 do
    for _, xOff in ipairs({-7.5, 7.5}) do
        mkPart("Bollard_" .. b .. "_" .. (xOff > 0 and "R" or "L"), Vector3.new(0.6, 4, 0.6), Vector3.new(cx + xOff, baseY + 2.5, cz - 38 - (b * 10)), iron, Enum.Material.Metal)
        -- Bollard top
        mkPart("BollardTop_" .. b .. "_" .. (xOff > 0 and "R" or "L"), Vector3.new(1.2, 0.5, 1.2), Vector3.new(cx + xOff, baseY + 4.75, cz - 38 - (b * 10)), iron, Enum.Material.Metal)
    end
end

-- LAMP POSTS (4 along the walkway, plus 2 at the entrance)
local lampPositions = {
    {cx - 18, cz - 28},
    {cx + 18, cz - 28},
    {cx - 12, cz - 50},
    {cx + 12, cz - 50},
    {cx - 12, cz - 72},
    {cx + 12, cz - 72},
}
for li, lp in ipairs(lampPositions) do
    mkPart("LampPost_" .. li, Vector3.new(0.8, 14, 0.8), Vector3.new(lp[1], baseY + 8, lp[2]), iron, Enum.Material.Metal)
    mkPart("LampArm_" .. li, Vector3.new(2, 0.4, 0.4), Vector3.new(lp[1], baseY + 15, lp[2]), iron, Enum.Material.Metal)
    mkPart("LampGlow_" .. li, Vector3.new(1.5, 2, 1.5), Vector3.new(lp[1], baseY + 16.5, lp[2]), Color3.fromRGB(255, 240, 180), Enum.Material.Neon)
end

-- ENTRANCE PLANTERS (flower boxes flanking the steps)
for _, xOff in ipairs({-16, 16}) do
    mkPart("ExtPlanter_" .. (xOff > 0 and "R" or "L"), Vector3.new(5, 3, 5), Vector3.new(cx + xOff, baseY + 2.5, cz - 32), warmWood, Enum.Material.Wood)
    mkPart("ExtSoil_" .. (xOff > 0 and "R" or "L"), Vector3.new(4.5, 1, 4.5), Vector3.new(cx + xOff, baseY + 4.2, cz - 32), Color3.fromRGB(80, 55, 35), Enum.Material.Ground)
    -- Flower accent
    mkPart("ExtFlower_" .. (xOff > 0 and "R" or "L"), Vector3.new(2, 2, 2), Vector3.new(cx + xOff, baseY + 5.5, cz - 32), Color3.fromRGB(240, 180, 200), Enum.Material.SmoothPlastic)
end

-- BENCH (seating area near the entrance)
mkPart("BenchSeat", Vector3.new(8, 0.5, 2), Vector3.new(cx - 22, baseY + 2.5, cz - 36), warmWood, Enum.Material.Wood)
mkPart("BenchBack", Vector3.new(8, 2, 0.5), Vector3.new(cx - 22, baseY + 4, cz - 37), warmWood, Enum.Material.Wood)
mkPart("BenchLegL", Vector3.new(0.5, 2, 2), Vector3.new(cx - 25.5, baseY + 1.5, cz - 36), iron, Enum.Material.Metal)
mkPart("BenchLegR", Vector3.new(0.5, 2, 2), Vector3.new(cx - 18.5, baseY + 1.5, cz - 36), iron, Enum.Material.Metal)

-- Second bench on the other side
mkPart("BenchSeat2", Vector3.new(8, 0.5, 2), Vector3.new(cx + 22, baseY + 2.5, cz - 36), warmWood, Enum.Material.Wood)
mkPart("BenchBack2", Vector3.new(8, 2, 0.5), Vector3.new(cx + 22, baseY + 4, cz - 37), warmWood, Enum.Material.Wood)
mkPart("BenchLeg2L", Vector3.new(0.5, 2, 2), Vector3.new(cx + 18.5, baseY + 1.5, cz - 36), iron, Enum.Material.Metal)
mkPart("BenchLeg2R", Vector3.new(0.5, 2, 2), Vector3.new(cx + 25.5, baseY + 1.5, cz - 36), iron, Enum.Material.Metal)

-- GRASS PATCHES around the museum
for _, pos in ipairs({
    {cx - 30, cz - 40, 20, 20},
    {cx + 30, cz - 40, 20, 20},
    {cx - 35, cz - 60, 15, 15},
    {cx + 35, cz - 60, 15, 15},
}) do
    mkPart("GrassPatch", Vector3.new(pos[3], 0.2, pos[4]), Vector3.new(pos[1], baseY + 0.1, pos[2]), grass, Enum.Material.Grass)
end

-- DECORATIVE TREES flanking the approach
for _, treePos in ipairs({
    {cx - 25, cz - 45},
    {cx + 25, cz - 45},
    {cx - 20, cz - 70},
    {cx + 20, cz - 70},
}) do
    -- Trunk
    mkPart("TreeTrunk", Vector3.new(1.5, 10, 1.5), Vector3.new(treePos[1], baseY + 6, treePos[2]), Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
    -- Canopy (rounded look with a sphere-like part)
    mkPart("TreeCanopy", Vector3.new(8, 8, 8), Vector3.new(treePos[1], baseY + 13, treePos[2]), Color3.fromRGB(70, 130, 55), Enum.Material.Grass)
end

-- MUSEUM SIGN
local signBoard = mkPart("MuseumSign", Vector3.new(0.5, 3, 20), Vector3.new(cx, baseY + 23.5, cz - 25.5), marble, Enum.Material.SmoothPlastic)
local sg = Instance.new("SurfaceGui", signBoard)
sg.Face = Enum.NormalId.Front
sg.Name = "SignGui"
local tl = Instance.new("TextLabel", sg)
tl.Size = UDim2.new(1, 0, 1, 0)
tl.BackgroundTransparency = 1
tl.Text = "CatBloom Museum"
tl.TextColor3 = Color3.fromRGB(100, 80, 60)
tl.TextScaled = true
tl.Font = Enum.Font.GothamBold

-- ENTRANCE SIGN on a freestanding board near the walkway
local infoSign = mkPart("InfoSign", Vector3.new(0.3, 4, 6), Vector3.new(cx, baseY + 3, cz - 90), cream, Enum.Material.SmoothPlastic)
local isg = Instance.new("SurfaceGui", infoSign)
isg.Face = Enum.NormalId.Front
local itl = Instance.new("TextLabel", isg)
itl.Size = UDim2.new(1, 0, 1, 0)
itl.BackgroundTransparency = 1
itl.Text = "Welcome to\nCatBloom Museum"
itl.TextColor3 = Color3.fromRGB(80, 100, 60)
itl.TextScaled = true
itl.Font = Enum.Font.GothamBold

print("Museum v2 complete: classical temple + full exterior landscaping")
