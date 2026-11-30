-- CatBloom Museum v3: Stylish Classical Temple
-- Cylinders for columns, spheres for foliage, architectural trim, better proportions
-- Fixes overlapping geometry

local mb = workspace:FindFirstChild("MuseumBuilding")
if not mb then warn("MuseumBuilding not found") return end

local cx, cz = 30, 0
local baseY = 1

for _, child in pairs(mb:GetChildren()) do child:Destroy() end

if mb:IsA("BasePart") then
    mb.Size = Vector3.new(90, 1, 60)
    mb.Position = Vector3.new(cx, baseY, cz)
    mb.Color = Color3.fromRGB(220, 210, 195)
    mb.Material = Enum.Material.Marble
    mb.Anchored = true
end

local function mkPart(name, size, pos, color, mat, trans)
    local p = Instance.new("Part", mb)
    p.Name = name
    p.Size = size
    p.Position = pos
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Anchored = true
    if trans then p.Transparency = trans end
    return p
end

local function mkCylinder(name, height, diameter, pos, orient, color, mat)
    local p = Instance.new("Part", mb)
    p.Name = name
    p.Shape = Enum.PartType.Cylinder
    p.Size = Vector3.new(height, diameter, diameter)
    p.Position = pos
    p.Orientation = orient or Vector3.new(0, 0, 0)
    p.Color = color
    p.Material = mat or Enum.Material.Marble
    p.Anchored = true
    return p
end

local function mkBall(name, diameter, pos, color, mat)
    local p = Instance.new("Part", mb)
    p.Name = name
    p.Shape = Enum.PartType.Ball
    p.Size = Vector3.new(diameter, diameter, diameter)
    p.Position = pos
    p.Color = color
    p.Material = mat or Enum.Material.Grass
    p.Anchored = true
    return p
end

-- Colors
local cream = Color3.fromRGB(240, 232, 218)
local stone = Color3.fromRGB(195, 185, 170)
local darkStone = Color3.fromRGB(155, 145, 130)
local marble = Color3.fromRGB(245, 240, 232)
local roofCol = Color3.fromRGB(120, 150, 140)
local trim = Color3.fromRGB(210, 200, 185)
local warmWood = Color3.fromRGB(150, 110, 70)
local doorDark = Color3.fromRGB(45, 38, 32)
local leafGreen = Color3.fromRGB(55, 110, 45)
local lightLeaf = Color3.fromRGB(75, 135, 60)
local hedgeGreen = Color3.fromRGB(50, 95, 40)
local iron = Color3.fromRGB(50, 50, 50)
local gold = Color3.fromRGB(200, 175, 100)
local grassCol = Color3.fromRGB(90, 150, 65)

-- ============== BUILDING ==============

-- Foundation (wider than building, stepped)
mkPart("FoundationBase", Vector3.new(96, 1.5, 66), Vector3.new(cx, baseY + 0.75, cz), stone, Enum.Material.Cobblestone)
mkPart("FoundationStep", Vector3.new(92, 1, 62), Vector3.new(cx, baseY + 2, cz), darkStone, Enum.Material.Cobblestone)

-- Main building body
mkPart("MainBody", Vector3.new(80, 22, 48), Vector3.new(cx, baseY + 13, cz), cream, Enum.Material.SmoothPlastic)

-- Base molding strip (runs along bottom of building)
mkPart("BaseMoldingF", Vector3.new(82, 1.5, 1), Vector3.new(cx, baseY + 3.25, cz - 24.5), trim, Enum.Material.SmoothPlastic)
mkPart("BaseMoldingB", Vector3.new(82, 1.5, 1), Vector3.new(cx, baseY + 3.25, cz + 24.5), trim, Enum.Material.SmoothPlastic)
mkPart("BaseMoldingL", Vector3.new(1, 1.5, 50), Vector3.new(cx - 40.5, baseY + 3.25, cz), trim, Enum.Material.SmoothPlastic)
mkPart("BaseMoldingR", Vector3.new(1, 1.5, 50), Vector3.new(cx + 40.5, baseY + 3.25, cz), trim, Enum.Material.SmoothPlastic)

-- Upper cornice strip
mkPart("CorniceF", Vector3.new(84, 1, 1.5), Vector3.new(cx, baseY + 23, cz - 24.5), trim, Enum.Material.SmoothPlastic)
mkPart("CorniceB", Vector3.new(84, 1, 1.5), Vector3.new(cx, baseY + 23, cz + 24.5), trim, Enum.Material.SmoothPlastic)
mkPart("CorniceL", Vector3.new(1.5, 1, 52), Vector3.new(cx - 41, baseY + 23, cz), trim, Enum.Material.SmoothPlastic)
mkPart("CorniceR", Vector3.new(1.5, 1, 52), Vector3.new(cx + 41, baseY + 23, cz), trim, Enum.Material.SmoothPlastic)

-- ============== FRONT STEPS (5 tiers, gradually wider) ==============
for step = 0, 4 do
    mkPart("Step" .. step, Vector3.new(28 - (step * 1.5), 1.2, 3), Vector3.new(cx, baseY + 2.5 + (step * 1.2), cz - 28 + (step * 1.5)), stone, Enum.Material.Cobblestone)
end

-- ============== PORTICO ==============
mkPart("PorticoFloor", Vector3.new(24, 0.5, 8), Vector3.new(cx, baseY + 8.75, cz - 21.5), marble, Enum.Material.Marble)

-- ============== CYLINDRICAL COLUMNS (6 across front) ==============
local colOffsets = {-10, -6, -2, 2, 6, 10}
for i, offset in ipairs(colOffsets) do
    -- Column base (square plinth)
    mkPart("ColPlinth_" .. i, Vector3.new(2.8, 1.5, 2.8), Vector3.new(cx + offset, baseY + 9.75, cz - 24.5), darkStone, Enum.Material.Marble)
    -- Column shaft (cylinder, vertical = rotated 90 on Z)
    mkCylinder("Column_" .. i, 11, 1.6, Vector3.new(cx + offset, baseY + 16, cz - 24.5), Vector3.new(0, 0, 90), marble, Enum.Material.Marble)
    -- Column capital (wider top piece)
    mkPart("ColCap_" .. i, Vector3.new(3, 1.2, 3), Vector3.new(cx + offset, baseY + 22.1, cz - 24.5), marble, Enum.Material.Marble)
end

-- Entablature (beam above columns)
mkPart("Entablature", Vector3.new(26, 1.5, 2.5), Vector3.new(cx, baseY + 23.5, cz - 24.5), cream, Enum.Material.SmoothPlastic)
-- Frieze strip (decorative band below entablature)
mkPart("Frieze", Vector3.new(26, 0.8, 2.8), Vector3.new(cx, baseY + 24.65, cz - 24.5), gold, Enum.Material.SmoothPlastic)

-- ============== PEDIMENT ==============
local pedL = Instance.new("WedgePart", mb)
pedL.Name = "PedimentLeft"
pedL.Size = Vector3.new(2.5, 5, 13)
pedL.Position = Vector3.new(cx - 6.5, baseY + 27.5, cz - 24.5)
pedL.Color = cream
pedL.Material = Enum.Material.SmoothPlastic
pedL.Anchored = true

local pedR = Instance.new("WedgePart", mb)
pedR.Name = "PedimentRight"
pedR.Size = Vector3.new(2.5, 5, 13)
pedR.Position = Vector3.new(cx + 6.5, baseY + 27.5, cz - 24.5)
pedR.Orientation = Vector3.new(0, 180, 0)
pedR.Color = cream
pedR.Material = Enum.Material.SmoothPlastic
pedR.Anchored = true

-- Pediment trim strip along bottom
mkPart("PedTrim", Vector3.new(26, 0.4, 0.5), Vector3.new(cx, baseY + 25.2, cz - 24.8), gold, Enum.Material.SmoothPlastic)

-- ============== ROOF ==============
local roofL = Instance.new("WedgePart", mb)
roofL.Name = "RoofLeft"
roofL.Size = Vector3.new(48, 5, 40)
roofL.Position = Vector3.new(cx - 20, baseY + 26, cz)
roofL.Color = roofCol
roofL.Material = Enum.Material.Slate
roofL.Anchored = true

local roofR = Instance.new("WedgePart", mb)
roofR.Name = "RoofRight"
roofR.Size = Vector3.new(48, 5, 40)
roofR.Position = Vector3.new(cx + 20, baseY + 26, cz)
roofR.Orientation = Vector3.new(0, 180, 0)
roofR.Color = roofCol
roofR.Material = Enum.Material.Slate
roofR.Anchored = true

-- Roof ridge cap
mkPart("RoofRidge", Vector3.new(50, 0.8, 1.5), Vector3.new(cx, baseY + 28.5, cz), darkStone, Enum.Material.Cobblestone)

-- ============== ENTRANCE ==============
mkPart("DoorFrame", Vector3.new(1.5, 13, 9), Vector3.new(cx, baseY + 15.5, cz - 24.5), stone, Enum.Material.SmoothPlastic)
mkPart("DoorOpening", Vector3.new(0.5, 11, 6.5), Vector3.new(cx, baseY + 14.5, cz - 24.5), doorDark, Enum.Material.SmoothPlastic)
-- Door arch (semicircle at top using a cylinder)
mkCylinder("DoorArch", 1.5, 7, Vector3.new(cx, baseY + 20.5, cz - 24.5), Vector3.new(0, 0, 0), stone, Enum.Material.SmoothPlastic)

-- Front wall panels flanking the door
mkPart("FrontPanelL", Vector3.new(1.5, 14, 6), Vector3.new(cx - 8, baseY + 16, cz - 24.5), cream, Enum.Material.SmoothPlastic)
mkPart("FrontPanelR", Vector3.new(1.5, 14, 6), Vector3.new(cx + 8, baseY + 16, cz - 24.5), cream, Enum.Material.SmoothPlastic)

-- ============== WINDOWS (arched top using cylinders) ==============
for i = 0, 3 do
    for _, side in ipairs({-24, 24}) do
        local wx = cx - 30 + (i * 20)
        -- Window frame
        mkPart("WinFrame_" .. (side > 0 and "N" or "S") .. i, Vector3.new(1.5, 7, 5.5), Vector3.new(wx, baseY + 13, cz + side), darkStone, Enum.Material.Cobblestone)
        -- Glass
        mkPart("Window_" .. (side > 0 and "N" or "S") .. i, Vector3.new(1, 6, 4.5), Vector3.new(wx, baseY + 13, cz + side), Color3.fromRGB(170, 195, 220), Enum.Material.Glass, 0.4)
        -- Window arch (small cylinder at top)
        mkCylinder("WinArch_" .. (side > 0 and "N" or "S") .. i, 1.5, 5, Vector3.new(wx, baseY + 16.5, cz + side), Vector3.new(0, 0, 0), darkStone, Enum.Material.Cobblestone)
        -- Window sill
        mkPart("WinSill_" .. (side > 0 and "N" or "S") .. i, Vector3.new(1.8, 0.4, 6), Vector3.new(wx, baseY + 9.5, cz + side), stone, Enum.Material.Cobblestone)
    end
end

-- Interior wing color accents
mkPart("WingBotanical", Vector3.new(0.5, 20, 46), Vector3.new(cx - 20, baseY + 12, cz), Color3.fromRGB(140, 175, 140), Enum.Material.SmoothPlastic)
mkPart("WingCats", Vector3.new(0.5, 20, 46), Vector3.new(cx + 20, baseY + 12, cz), Color3.fromRGB(195, 165, 125), Enum.Material.SmoothPlastic)

-- Gold medallion above entrance (ball shape)
mkBall("Medallion", 3, Vector3.new(cx, baseY + 26.5, cz - 25), gold, Enum.Material.SmoothPlastic)

-- ============== WALKWAY ==============
for w = 0, 7 do
    mkPart("Walk_" .. w, Vector3.new(8, 0.3, 6), Vector3.new(cx, baseY + 0.65, cz - 33 - (w * 7)), darkStone, Enum.Material.Cobblestone)
    -- Border stones
    mkPart("WalkBordL_" .. w, Vector3.new(0.6, 0.5, 6), Vector3.new(cx - 4.5, baseY + 0.75, cz - 33 - (w * 7)), stone, Enum.Material.Cobblestone)
    mkPart("WalkBordR_" .. w, Vector3.new(0.6, 0.5, 6), Vector3.new(cx + 4.5, baseY + 0.75, cz - 33 - (w * 7)), stone, Enum.Material.Cobblestone)
end

-- ============== SPHERICAL HEDGES (not blocky!) ==============
for h = 0, 5 do
    mkBall("HedgeL_" .. h, 4, Vector3.new(cx - 9, baseY + 2.5, cz - 36 - (h * 10)), hedgeGreen, Enum.Material.Grass)
    mkBall("HedgeR_" .. h, 4, Vector3.new(cx + 9, baseY + 2.5, cz - 36 - (h * 10)), hedgeGreen, Enum.Material.Grass)
end

-- ============== BOLLARDS (cylindrical, not square) ==============
for b = 0, 5 do
    -- Position between hedges, not overlapping
    mkCylinder("BollardL_" .. b, 3.5, 0.5, Vector3.new(cx - 6.5, baseY + 2.75, cz - 41 - (b * 10)), Vector3.new(0, 0, 90), iron, Enum.Material.Metal)
    mkCylinder("BollardR_" .. b, 3.5, 0.5, Vector3.new(cx + 6.5, baseY + 2.75, cz - 41 - (b * 10)), Vector3.new(0, 0, 90), iron, Enum.Material.Metal)
    -- Bollard cap (small ball)
    mkBall("BollCapL_" .. b, 1, Vector3.new(cx - 6.5, baseY + 4.75, cz - 41 - (b * 10)), iron, Enum.Material.Metal)
    mkBall("BollCapR_" .. b, 1, Vector3.new(cx + 6.5, baseY + 4.75, cz - 41 - (b * 10)), iron, Enum.Material.Metal)
end

-- ============== LAMP POSTS (carefully positioned, no overlap with trees) ==============
local lampSpots = {
    {cx - 15, cz - 32},
    {cx + 15, cz - 32},
    {cx - 14, cz - 55},
    {cx + 14, cz - 55},
    {cx - 14, cz - 78},
    {cx + 14, cz - 78},
}
for li, lp in ipairs(lampSpots) do
    -- Post (cylinder)
    mkCylinder("LampPost_" .. li, 12, 0.6, Vector3.new(lp[1], baseY + 7, lp[2]), Vector3.new(0, 0, 90), iron, Enum.Material.Metal)
    -- Lamp globe (ball, glowing)
    mkBall("LampGlobe_" .. li, 2, Vector3.new(lp[1], baseY + 13.5, lp[2]), Color3.fromRGB(255, 240, 180), Enum.Material.Neon)
    -- Lamp base
    mkPart("LampBase_" .. li, Vector3.new(1.5, 0.5, 1.5), Vector3.new(lp[1], baseY + 1.25, lp[2]), iron, Enum.Material.Metal)
end

-- ============== ENTRANCE PLANTERS ==============
for _, xOff in ipairs({-13, 13}) do
    mkPart("Planter_" .. (xOff > 0 and "R" or "L"), Vector3.new(4, 2.5, 4), Vector3.new(cx + xOff, baseY + 2.75, cz - 30), warmWood, Enum.Material.Wood)
    -- Flower ball on top
    mkBall("Flower_" .. (xOff > 0 and "R" or "L"), 3.5, Vector3.new(cx + xOff, baseY + 5.5, cz - 30), Color3.fromRGB(230, 170, 190), Enum.Material.Grass)
end

-- ============== BENCHES (sleeker design) ==============
for _, xOff in ipairs({-20, 20}) do
    local bz = cz - 40
    mkPart("BenchSeat_" .. (xOff > 0 and "R" or "L"), Vector3.new(6, 0.4, 1.8), Vector3.new(cx + xOff, baseY + 2.7, bz), warmWood, Enum.Material.Wood)
    mkPart("BenchBack_" .. (xOff > 0 and "R" or "L"), Vector3.new(6, 1.5, 0.4), Vector3.new(cx + xOff, baseY + 3.85, bz - 0.9), warmWood, Enum.Material.Wood)
    -- Legs (cylinders)
    mkCylinder("BenchLeg1_" .. (xOff > 0 and "R" or "L"), 2, 0.4, Vector3.new(cx + xOff - 2.5, baseY + 1.5, bz), Vector3.new(0, 0, 90), iron, Enum.Material.Metal)
    mkCylinder("BenchLeg2_" .. (xOff > 0 and "R" or "L"), 2, 0.4, Vector3.new(cx + xOff + 2.5, baseY + 1.5, bz), Vector3.new(0, 0, 90), iron, Enum.Material.Metal)
end

-- ============== TREES (spherical canopy, cylindrical trunk) ==============
local treeSpots = {
    {cx - 22, cz - 44},
    {cx + 22, cz - 44},
    {cx - 20, cz - 68},
    {cx + 20, cz - 68},
}
for ti, tp in ipairs(treeSpots) do
    mkCylinder("Trunk_" .. ti, 8, 1.2, Vector3.new(tp[1], baseY + 5, tp[2]), Vector3.new(0, 0, 90), Color3.fromRGB(95, 65, 40), Enum.Material.Wood)
    mkBall("Canopy_" .. ti, 9, Vector3.new(tp[1], baseY + 11, tp[2]), leafGreen, Enum.Material.Grass)
    -- Second smaller canopy ball for fullness
    mkBall("Canopy2_" .. ti, 6, Vector3.new(tp[1] + 2, baseY + 13, tp[2] - 1), lightLeaf, Enum.Material.Grass)
end

-- ============== GRASS AREAS ==============
for _, gp in ipairs({
    {cx - 28, cz - 42, 14, 18},
    {cx + 28, cz - 42, 14, 18},
    {cx - 26, cz - 65, 12, 14},
    {cx + 26, cz - 65, 12, 14},
}) do
    mkPart("Grass", Vector3.new(gp[3], 0.2, gp[4]), Vector3.new(gp[1], baseY + 0.6, gp[2]), grassCol, Enum.Material.Grass)
end

-- ============== SIGNS ==============
local signBoard = mkPart("MuseumSign", Vector3.new(0.3, 2.5, 18), Vector3.new(cx, baseY + 25.5, cz - 25), marble, Enum.Material.SmoothPlastic)
local sg = Instance.new("SurfaceGui", signBoard)
sg.Face = Enum.NormalId.Front
sg.Name = "SignGui"
local tl = Instance.new("TextLabel", sg)
tl.Size = UDim2.new(1, 0, 1, 0)
tl.BackgroundTransparency = 1
tl.Text = "CatBloom Museum"
tl.TextColor3 = Color3.fromRGB(90, 70, 50)
tl.TextScaled = true
tl.Font = Enum.Font.GothamBold

-- Welcome sign at walkway start
local wSign = mkPart("WelcomeSign", Vector3.new(0.3, 3, 5), Vector3.new(cx, baseY + 2.5, cz - 88), cream, Enum.Material.SmoothPlastic)
local wsg = Instance.new("SurfaceGui", wSign)
wsg.Face = Enum.NormalId.Front
local wtl = Instance.new("TextLabel", wsg)
wtl.Size = UDim2.new(1, 0, 1, 0)
wtl.BackgroundTransparency = 1
wtl.Text = "CatBloom Museum"
wtl.TextColor3 = Color3.fromRGB(80, 100, 55)
wtl.TextScaled = true
wtl.Font = Enum.Font.GothamBold

-- Move camera for a good view
workspace.CurrentCamera.CFrame = CFrame.new(Vector3.new(50, 18, -50), Vector3.new(25, 12, 0))

print("Museum v3: styled with cylinders, spheres, trim, arched windows")
