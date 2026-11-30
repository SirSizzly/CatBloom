-- 04_BATCH_GENERATE: Programmatic mesh generation via GenerationService
-- Paste this into the command bar and click Run
-- This generates all museum meshes automatically using the AI mesh generation API
-- Note: Requires mesh generation to be available (it's GA as of 2026)

local GenService = game:GetService("GenerationService")

-- Museum area container
local museumFolder = Instance.new("Folder", workspace)
museumFolder.Name = "CatBloom_GeneratedMeshes"

local function generateAndPlace(prompt, name, position, scale)
    local success, result = pcall(function()
        return GenService:GenerateModelAsync(prompt)
    end)
    if success and result then
        result.Name = name
        result.Parent = museumFolder
        -- Try to position the model
        if result:IsA("Model") then
            if result.PrimaryPart then
                result:SetPrimaryPartCFrame(CFrame.new(position))
            else
                -- Find the first BasePart and use it as anchor
                for _, part in pairs(result:GetDescendants()) do
                    if part:IsA("BasePart") then
                        result.PrimaryPart = part
                        result:SetPrimaryPartCFrame(CFrame.new(position))
                        break
                    end
                end
            end
        elseif result:IsA("BasePart") then
            result.Position = position
            result.Anchored = true
        end
        -- Anchor all parts
        for _, part in pairs(result:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Anchored = true
            end
        end
        print("Generated: " .. name .. " at " .. tostring(position))
        return result
    else
        warn("Failed to generate: " .. name .. " (" .. tostring(result) .. ")")
        return nil
    end
end

-- ==========================================
-- MUSEUM BUILDING AND ARCHITECTURE
-- ==========================================

print("Starting CatBloom mesh generation...")
print("This will take several minutes. Each mesh takes 10-30 seconds.")
print("")

generateAndPlace(
    "cute pastel classical museum building with columns across the front, arched entrance, triangular pediment, cream stone walls, cozy cartoon low poly style",
    "Museum_Building",
    Vector3.new(30, 1, 0),
    nil
)

generateAndPlace(
    "wide stone staircase with five ascending steps, cobblestone, grey and cream tones, low poly cartoon",
    "Museum_Steps",
    Vector3.new(30, 1, -28),
    nil
)

-- Six columns across the front
for i = 1, 6 do
    local xOffset = -12.5 + (i * 5)
    generateAndPlace(
        "classical fluted stone column with square base and decorative capital, cream marble, low poly cartoon",
        "Column_" .. i,
        Vector3.new(30 + xOffset, 1, -25),
        nil
    )
end

-- ==========================================
-- WALKWAY
-- ==========================================

for i = 0, 7 do
    generateAndPlace(
        "flat rectangular cobblestone pathway section, grey and tan stones, low poly",
        "Walkway_" .. i,
        Vector3.new(30, 0.5, -33 - (i * 7)),
        nil
    )
end

-- ==========================================
-- TREES (4 flanking the walkway)
-- ==========================================

local treePositions = {
    Vector3.new(8, 1, -44),
    Vector3.new(52, 1, -44),
    Vector3.new(10, 1, -68),
    Vector3.new(50, 1, -68),
}

for i, pos in ipairs(treePositions) do
    generateAndPlace(
        "cute cartoon tree with thick brown trunk and large round green canopy, low poly pastel cozy garden style",
        "Tree_" .. i,
        pos,
        nil
    )
end

-- ==========================================
-- HEDGES (along walkway, both sides)
-- ==========================================

for i = 0, 5 do
    generateAndPlace(
        "round trimmed topiary hedge bush, dark green, spherical, garden decoration, low poly cartoon",
        "Hedge_L_" .. i,
        Vector3.new(21, 1, -36 - (i * 10)),
        nil
    )
    generateAndPlace(
        "round trimmed topiary hedge bush, dark green, spherical, garden decoration, low poly cartoon",
        "Hedge_R_" .. i,
        Vector3.new(39, 1, -36 - (i * 10)),
        nil
    )
end

-- ==========================================
-- LAMP POSTS
-- ==========================================

local lampPositions = {
    Vector3.new(15, 1, -32),
    Vector3.new(45, 1, -32),
    Vector3.new(16, 1, -55),
    Vector3.new(44, 1, -55),
    Vector3.new(16, 1, -78),
    Vector3.new(44, 1, -78),
}

for i, pos in ipairs(lampPositions) do
    generateAndPlace(
        "cute vintage street lamp with round glass globe, dark iron post with decorative base, cozy cartoon style",
        "Lamp_" .. i,
        pos,
        nil
    )
end

-- ==========================================
-- BENCHES
-- ==========================================

generateAndPlace(
    "cute wooden park bench with iron legs, warm brown wood, cozy cartoon style",
    "Bench_L",
    Vector3.new(10, 1, -40),
    nil
)

generateAndPlace(
    "cute wooden park bench with iron legs, warm brown wood, cozy cartoon style",
    "Bench_R",
    Vector3.new(50, 1, -40),
    nil
)

-- ==========================================
-- ENTRANCE PLANTERS
-- ==========================================

generateAndPlace(
    "wooden flower planter box with colorful flowers, warm brown wood with pink and purple flowers, cute cartoon",
    "Planter_L",
    Vector3.new(17, 1, -30),
    nil
)

generateAndPlace(
    "wooden flower planter box with colorful flowers, warm brown wood with pink and purple flowers, cute cartoon",
    "Planter_R",
    Vector3.new(43, 1, -30),
    nil
)

-- ==========================================
-- DECORATIVE DETAILS
-- ==========================================

generateAndPlace(
    "classical stone garden urn with trailing ivy, cream stone, elegant garden decoration",
    "Urn_L",
    Vector3.new(14, 1, -28),
    nil
)

generateAndPlace(
    "classical stone garden urn with trailing ivy, cream stone, elegant garden decoration",
    "Urn_R",
    Vector3.new(46, 1, -28),
    nil
)

generateAndPlace(
    "freestanding stone welcome sign with engraved text area, cream stone, low poly cartoon museum entrance",
    "Welcome_Sign",
    Vector3.new(30, 1, -92),
    nil
)

-- ==========================================
-- GARDEN AREA
-- ==========================================

generateAndPlace(
    "wooden garden arch with climbing roses, white painted trellis with pink flowers, cottage garden entrance",
    "Garden_Arch",
    Vector3.new(-90, 1, 10),
    nil
)

for i = 1, 4 do
    generateAndPlace(
        "raised wooden garden bed planter with dark soil inside, wood plank sides, cute farm garden style",
        "GardenBed_" .. i,
        Vector3.new(-90 + ((i-1) * 10), 1, 30),
        nil
    )
end

generateAndPlace(
    "cute low wooden picket fence section, white painted wood, cottage garden style",
    "Garden_Fence",
    Vector3.new(-90, 1, 20),
    nil
)

-- ==========================================
-- SHOP AREA
-- ==========================================

generateAndPlace(
    "cute small pastel shop building with awning, display window, warm colors, cozy cartoon market stall",
    "Shop_Building",
    Vector3.new(150, 1, 30),
    nil
)

generateAndPlace(
    "wooden shop counter with items on display, warm brown wood, cute market stall",
    "Shop_Counter",
    Vector3.new(150, 1, 22),
    nil
)

-- ==========================================
-- FINISHING
-- ==========================================

-- Set the camera to a good view of the museum
workspace.CurrentCamera.CFrame = CFrame.new(
    Vector3.new(50, 18, -55),
    Vector3.new(25, 8, 0)
)

print("")
print("============================================")
print("CatBloom mesh generation complete!")
print("All meshes are in the 'CatBloom_GeneratedMeshes' folder")
print("Use Move (T), Scale (R), Rotate (E) to adjust positions")
print("Remember to Ctrl+S to save!")
print("============================================")
