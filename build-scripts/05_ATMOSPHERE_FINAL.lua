-- 05_ATMOSPHERE_FINAL: Clean cozy lighting with zero fog
-- Paste into command bar and Run after mesh generation is done

local L = game:GetService("Lighting")

-- Core lighting
L.Ambient = Color3.fromRGB(140, 140, 140)
L.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
L.Brightness = 2
L.ClockTime = 10 -- Morning sun
L.GeographicLatitude = 35
L.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
L.ColorShift_Top = Color3.fromRGB(0, 0, 0)

-- Atmosphere: minimal, clean
local atm = L:FindFirstChildOfClass("Atmosphere")
if atm then
    atm.Density = 0.05
    atm.Offset = 0
    atm.Haze = 0
    atm.Glare = 0
    atm.Color = Color3.fromRGB(200, 210, 220)
    atm.Decay = Color3.fromRGB(180, 190, 200)
end

-- Bloom: subtle glow
local bloom = L:FindFirstChildOfClass("BloomEffect")
if bloom then
    bloom.Intensity = 0.15
    bloom.Size = 20
    bloom.Threshold = 1.5
end

-- Color correction: very light warmth
local cc = L:FindFirstChildOfClass("ColorCorrectionEffect")
if cc then
    cc.Brightness = 0.03
    cc.Contrast = 0.08
    cc.Saturation = 0.12
    cc.TintColor = Color3.fromRGB(255, 252, 248)
end

-- Depth of field: off (keeps everything sharp)
local dof = L:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then
    dof.Enabled = false
end

-- Sun rays: very subtle
local sr = L:FindFirstChildOfClass("SunRaysEffect")
if sr then
    sr.Intensity = 0.03
    sr.Spread = 0.5
end

print("Atmosphere set: clean, bright, cozy, no fog")
