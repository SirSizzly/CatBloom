-- RENDER_RIG.lua (run from execute_luau in the Edit datamodel)
--
-- Builds the rig that the store icon and the page thumbnails are shot in, and
-- puts the game's own lighting back afterwards. Proved on December 2: the
-- Peach Munchkin icon came out of this and survived the 150 pixel test.
--
-- Why a rig rather than a screenshot of the garden: Roblox ranks a picture
-- that does not match the game lower, so every subject here is a real mesh out
-- of ReplicatedStorage.Assets. What the rig adds is control of the framing and
-- the light, which the garden cannot give.
--
-- What the research says the pictures have to do, so the numbers are not lost:
--   Icon       512 by 512 square, readable at 150. One subject, a face, no
--              text. 64 percent of icons in a 907 game study show a face.
--   Thumbnail  1920 by 1080, never the icon stretched. Up to ten, two to five
--              active so Roblox can personalise. Nothing that matters in the
--              bottom 15 percent, where the player count sits.
--   Both       Blue and orange are the main pair in 60 percent of top
--              thumbnails, which is why a warm cat is shot on a cool ground.
--
-- Usage:
--   local Rig = require(...)   -- or paste the body into execute_luau
--   Rig.Build()               takes the lighting snapshot and builds the rig
--   Rig.Icon(catName)         one cat and two blooms, framed square
--   Rig.Scene()              the wide shot: girl centre, cat left, fairy right
--   Rig.Restore()            puts the lighting back and removes the rig
--
-- Always call Restore before leaving. The lighting is the game's, not the
-- rig's, and leaving it changed would quietly alter every room in the game.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rig = {}

local RIG_NAME = "IconRig"
local SAVED_NAME = "IconRigSavedLighting"
local ORIGIN = Vector3.new(0, 5000, 0)   -- Far above the world, so nothing of the game is in shot

-- The four fairies, as FairySystem names them
Rig.Fairies = { "Fairy_PetalFemale", "Fairy_DewFemale", "Fairy_MossMale", "Fairy_SunMale" }

local LIGHTING_KEYS = {
	"Brightness", "ExposureCompensation", "EnvironmentDiffuseScale",
	"EnvironmentSpecularScale", "GlobalShadows", "ClockTime", "GeographicLatitude",
	"Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom",
}

local function rigFolder()
	return Workspace:FindFirstChild(RIG_NAME)
end

local function part(parent, size, cframe, color, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Drops a mesh in at a given height, anchored and shadowless
function Rig.Place(name, height, cframe)
	local folder = rigFolder()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild(name)
	if not (folder and template) then
		return nil
	end
	local model = template:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CastShadow = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	model.Parent = folder
	local extents = model:GetExtentsSize()
	if height and extents.Y > 0 then
		model:ScaleTo(model:GetScale() * (height / extents.Y))
	end
	model:PivotTo(cframe)
	return model
end

-- Snapshot the game's lighting, then set it flat and neutral so the meshes keep
-- their own colours. Two point lights blew the first attempt out completely and
-- took the cat's blush and its orange markings with it, so this is deliberately
-- dim: one soft key, no shadows, no colour shift.
function Rig.Build(backdropColor)
	Rig.Restore()

	local saved = Instance.new("Folder")
	saved.Name = SAVED_NAME
	saved.Parent = Workspace
	for _, key in ipairs(LIGHTING_KEYS) do
		saved:SetAttribute(key, Lighting[key])
	end

	Lighting.Brightness = 1.6
	Lighting.ExposureCompensation = 0
	Lighting.Ambient = Color3.fromRGB(138, 138, 142)
	Lighting.OutdoorAmbient = Color3.fromRGB(138, 138, 142)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.1
	Lighting.GlobalShadows = false
	Lighting.ColorShift_Top = Color3.new(0, 0, 0)
	Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
	Lighting.ClockTime = 13

	local folder = Instance.new("Folder")
	folder.Name = RIG_NAME
	folder.Parent = Workspace

	-- Big enough that no sky shows at any crop, square or wide
	part(folder, Vector3.new(400, 260, 2), CFrame.new(ORIGIN + Vector3.new(0, 0, -40)),
		backdropColor or Color3.fromRGB(168, 214, 240))

	local key = Instance.new("PointLight")
	key.Brightness = 1.1
	key.Range = 70
	key.Color = Color3.fromRGB(255, 250, 242)
	key.Shadows = false
	key.Parent = part(folder, Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(ORIGIN + Vector3.new(-6, 9, 20)), Color3.new(1, 1, 1))

	return folder
end

-- The store icon: one cat filling the frame with a bloom at each bottom corner.
-- Shoot it with camera_position {0.2, 5000.3, 15} and look_at {0.2, 5000.3, 0},
-- level so there is no keystone, then crop the middle square of the capture.
function Rig.Icon(catName)
	Rig.Place(catName or "Cat_PeachMunchkin", 15,
		CFrame.new(ORIGIN + Vector3.new(-0.3, 0.6, 0)) * CFrame.Angles(0, math.rad(198), math.rad(-4)))
	Rig.Place("Flower_Petalune", 7,
		CFrame.new(ORIGIN + Vector3.new(5.6, -4.2, 3.5)) * CFrame.Angles(0, math.rad(205), math.rad(11)))
	Rig.Place("Flower_Starwisp", 5.5,
		CFrame.new(ORIGIN + Vector3.new(-5.9, -5, 3)) * CFrame.Angles(0, math.rad(155), math.rad(-13)))
end

-- The wide shot James asked for: a girl in the middle of the garden, a cat on
-- her left and a fairy on her right. The girl is a generated avatar rather than
-- a mesh, so she is parented in by name after generate_avatar finishes.
--
-- Spread for 16:9 rather than square: the three subjects sit across the frame
-- and the blooms fill the lower corners, with the bottom strip kept clear
-- because Roblox prints the player count over it.
function Rig.Scene(girlName, catName, fairyName)
	local girl = Workspace:FindFirstChild(girlName or "Garden Girl")
	if girl then
		girl.Parent = rigFolder()
		for _, d in ipairs(girl:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CastShadow = false
			end
		end
		girl:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, 0, 0)) * CFrame.Angles(0, math.rad(180), 0))
	end
	Rig.Place(catName or "Cat_PeachMunchkin", 7,
		CFrame.new(ORIGIN + Vector3.new(-9, -3.5, 2)) * CFrame.Angles(0, math.rad(205), 0))
	Rig.Place(fairyName or "Fairy_PetalFemale", 6,
		CFrame.new(ORIGIN + Vector3.new(9, 2, 2)) * CFrame.Angles(0, math.rad(160), math.rad(8)))
	Rig.Place("Flower_Petalune", 5,
		CFrame.new(ORIGIN + Vector3.new(13, -5, 5)) * CFrame.Angles(0, math.rad(200), math.rad(10)))
	Rig.Place("Flower_Starwisp", 4.5,
		CFrame.new(ORIGIN + Vector3.new(-14, -5.5, 5)) * CFrame.Angles(0, math.rad(160), math.rad(-9)))
	return girl ~= nil
end

-- Puts the game's lighting back exactly as it was and takes the rig away.
function Rig.Restore()
	local saved = Workspace:FindFirstChild(SAVED_NAME)
	if saved then
		for _, key in ipairs(LIGHTING_KEYS) do
			local value = saved:GetAttribute(key)
			if value ~= nil then
				Lighting[key] = value
			end
		end
		saved:Destroy()
	end
	local folder = rigFolder()
	if folder then
		folder:Destroy()
	end
end

return Rig
