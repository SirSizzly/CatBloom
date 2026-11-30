-- 02_CLEANUP: Remove all old Part-based placeholder geometry
-- Paste this into the command bar and click Run
-- This clears the blocky Part-based museum so we can replace with real meshes

-- Clean out MuseumBuilding children (our old Part-based temple)
local mb = workspace:FindFirstChild("MuseumBuilding")
if mb then
    for _, child in pairs(mb:GetChildren()) do
        child:Destroy()
    end
    -- Reset the base part if it is one
    if mb:IsA("BasePart") then
        mb.Size = Vector3.new(4, 1, 4)
        mb.Position = Vector3.new(30, 0.5, 0)
        mb.Transparency = 1
        mb.Anchored = true
    end
    print("Museum cleaned: all old Parts removed")
end

-- Clean out old GardenArea upgrade parts (borders, posts, arch)
local ga = workspace:FindFirstChild("GardenArea")
if ga then
    local toRemove = {}
    for _, child in pairs(ga:GetChildren()) do
        -- Remove our added borders, posts, and arch pieces
        if string.match(child.Name, "_Border") or
           string.match(child.Name, "_Post") or
           string.match(child.Name, "GardenArch") or
           string.match(child.Name, "GardenArchSign") then
            table.insert(toRemove, child)
        end
    end
    for _, obj in ipairs(toRemove) do
        obj:Destroy()
    end
    print("Garden cleaned: removed " .. #toRemove .. " upgrade parts")
end

print("Cleanup done. Ready for mesh generation.")
