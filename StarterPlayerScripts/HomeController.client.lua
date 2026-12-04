-- HomeController.client.lua (StarterPlayerScripts)
-- Draws the home the player is standing in: the owner's trophies on their
-- display spots, and open doorways for the rooms that home has. Owners
-- choose which trophy stands where and expand the home at the Home Plans
-- board. Everything drawn here is local, so two players in the shared
-- rooms each see the home they walked into.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
-- The rarity treatment is polish, so it must never be able to take the home
-- down with it. If ReplicatedStorage was not synced alongside the scripts, a
-- bare WaitForChild here would block for ever and no trophy would ever draw.
local RarityLook
do
	local module = game:GetService("ReplicatedStorage"):WaitForChild("RarityLook", 10)
	if module then
		RarityLook = require(module)
	else
		warn("[Home] RarityLook is missing, so trophies will draw without their tier treatment")
		RarityLook = { Apply = function() end, Bob = function() return function() end end,
			Clear = function() end }
	end
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local HomeConfig = require(ReplicatedStorage:WaitForChild("HomeConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetHomeState = Remotes:WaitForChild("GetHomeState", 30)
local SetHomeTrophy = Remotes:WaitForChild("SetHomeTrophy", 30)
local UpgradeHome = Remotes:WaitForChild("UpgradeHome", 30)
local HomeUpdated = Remotes:WaitForChild("HomeUpdated", 30)
local LeaveHome = Remotes:WaitForChild("LeaveHome", 30)
if not (GetHomeState and SetHomeTrophy and UpgradeHome and HomeUpdated and LeaveHome) then
	warn("[HomeController] Home remotes are missing")
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local LAVENDER = Color3.fromRGB(200, 182, 232)
local GREEN = Color3.fromRGB(168, 214, 170)
local ROSE = Color3.fromRGB(240, 170, 170)
local ROW = Color3.fromRGB(246, 236, 220)
local BRASS = Color3.fromRGB(182, 146, 86)
local WOOD = Color3.fromRGB(62, 43, 32)

local METALS = {
	BRONZE = Color3.fromRGB(150, 92, 58),
	SILVER = Color3.fromRGB(150, 154, 170),
	GOLD = Color3.fromRGB(204, 156, 52),
	KEEPSAKE = Color3.fromRGB(172, 112, 100),   -- Rose gold, for achievements without a tier
	SECRET = Color3.fromRGB(132, 112, 186),
}
local TIER_NAMES = { BRONZE = "Bronze", SILVER = "Silver", GOLD = "Gold" }
-- The accent is the one bright colour in each trophy: the flower's petals, the
-- butterfly's wings, the pennant, the heart, the cushion, the sprig.
local ACCENTS = {
	Garden = Color3.fromRGB(242, 170, 196),
	Collection = Color3.fromRGB(176, 158, 232),
	Museum = Color3.fromRGB(232, 194, 128),
	Social = Color3.fromRGB(246, 150, 172),
	Mastery = Color3.fromRGB(198, 160, 220),
	Dedication = Color3.fromRGB(148, 192, 224),
}

local displayFolder = Instance.new("Folder")
displayFolder.Name = "HomeDisplays_Local"
displayFolder.Parent = Workspace

local state = nil

local function commas(number)
	local text = tostring(math.floor(number or 0))
	while true do
		local replaced, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = replaced
		if count == 0 then
			break
		end
	end
	return text
end

------------------------------------------------------------------------
-- Trophies, built from parts. One shape per achievement category, in the
-- metal of the achievement's tier.
------------------------------------------------------------------------

local function piece(holder, size, cframe, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = holder
	return p
end

-- An upright cylinder
local function round(holder, diameter, height, cframe, color, material)
	return piece(holder, Vector3.new(height, diameter, diameter), cframe * CFrame.Angles(0, 0, math.rad(90)), color, material, Enum.PartType.Cylinder)
end

local function sphere(holder, diameter, cframe, color, material)
	return piece(holder, Vector3.new(diameter, diameter, diameter), cframe, color, material, Enum.PartType.Ball)
end

-- Colours the trophies share. The old set was a metal plus one accent per
-- category, which read as six award cups in different paints. These are warmer
-- and the shapes below are little scenes rather than awards.
local POT = Color3.fromRGB(198, 118, 86)        -- terracotta
local LEAF = Color3.fromRGB(126, 176, 112)
local CAT_FUR = Color3.fromRGB(242, 212, 178)
local CAT_DARK = Color3.fromRGB(196, 148, 108)
local GLASS = Color3.fromRGB(226, 240, 240)
local BOOK_A = Color3.fromRGB(180, 126, 142)
local BOOK_B = Color3.fromRGB(132, 158, 190)
local BOOK_C = Color3.fromRGB(214, 180, 120)
local ROOF = Color3.fromRGB(190, 126, 120)

local SHAPES = {}

-- A little ear, used by both cat trophies
local function ear(h, cf, s, color)
	piece(h, Vector3.new(0.17, 0.17, 0.08) * s, cf * CFrame.Angles(0, 0, math.rad(45)), color,
		Enum.Material.SmoothPlastic)
end

-- A plump pot with a flower leaning out of it. Garden achievements.
SHAPES.Garden = function(h, cf, s, metal, accent)
	-- the pot, wider at the lip
	round(h, 0.78 * s, 0.62 * s, cf * CFrame.new(0, 0.46 * s, 0), POT, Enum.Material.Slate)
	round(h, 0.92 * s, 0.14 * s, cf * CFrame.new(0, 0.82 * s, 0), POT, Enum.Material.Slate)
	round(h, 0.84 * s, 0.08 * s, cf * CFrame.new(0, 0.88 * s, 0), Color3.fromRGB(86, 62, 44),
		Enum.Material.Ground)
	-- a stem that leans, because a straight one reads as a pipe
	local lean = cf * CFrame.new(0.06 * s, 1.18 * s, 0) * CFrame.Angles(0, 0, math.rad(-7))
	round(h, 0.1 * s, 0.56 * s, lean, LEAF, Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.26, 0.1, 0.16) * s,
			lean * CFrame.new(side * 0.17 * s, -0.06 * s, 0) * CFrame.Angles(0, 0, math.rad(side * 22)),
			LEAF, Enum.Material.SmoothPlastic)
	end
	-- five fat petals and a middle
	local head = lean * CFrame.new(0, 0.36 * s, 0)
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2
		sphere(h, 0.3 * s, head * CFrame.new(math.sin(angle) * 0.17 * s, 0, math.cos(angle) * 0.17 * s),
			accent, Enum.Material.SmoothPlastic)
	end
	sphere(h, 0.26 * s, head, Color3.fromRGB(248, 226, 150), Enum.Material.SmoothPlastic)
	-- a trowel leaning on the pot
	piece(h, Vector3.new(0.07, 0.5, 0.07) * s,
		cf * CFrame.new(-0.46 * s, 0.72 * s, 0.2 * s) * CFrame.Angles(math.rad(12), 0, math.rad(16)),
		Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
	piece(h, Vector3.new(0.18, 0.22, 0.05) * s,
		cf * CFrame.new(-0.56 * s, 0.4 * s, 0.24 * s) * CFrame.Angles(math.rad(12), 0, math.rad(16)),
		metal, Enum.Material.Metal)
end

-- A butterfly under a bell jar. Collection achievements.
SHAPES.Collection = function(h, cf, s, metal, accent)
	round(h, 1.02 * s, 0.1 * s, cf * CFrame.new(0, 0.4 * s, 0), Color3.fromRGB(150, 110, 78),
		Enum.Material.Wood)
	-- the butterfly, two wings and a body, tilted as if mid beat
	local body = cf * CFrame.new(0, 0.92 * s, 0)
	round(h, 0.09 * s, 0.34 * s, body, Color3.fromRGB(92, 72, 60), Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.34, 0.26, 0.04) * s,
			body * CFrame.new(side * 0.19 * s, 0.07 * s, 0) * CFrame.Angles(0, 0, math.rad(side * -18)),
			accent, Enum.Material.SmoothPlastic)
		piece(h, Vector3.new(0.24, 0.2, 0.04) * s,
			body * CFrame.new(side * 0.15 * s, -0.12 * s, 0) * CFrame.Angles(0, 0, math.rad(side * -10)),
			accent, Enum.Material.SmoothPlastic)
	end
	-- the jar last, so it sits over everything
	local jar = round(h, 0.86 * s, 0.9 * s, cf * CFrame.new(0, 0.92 * s, 0), GLASS, Enum.Material.Glass)
	jar.Transparency = 0.74
	local dome = sphere(h, 0.86 * s, cf * CFrame.new(0, 1.37 * s, 0), GLASS, Enum.Material.Glass)
	dome.Transparency = 0.74
	sphere(h, 0.16 * s, cf * CFrame.new(0, 1.78 * s, 0), metal, Enum.Material.Metal)
end

-- A little museum with a pennant. Museum achievements.
SHAPES.Museum = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(1.06, 0.16, 0.86) * s, cf * CFrame.new(0, 0.43 * s, 0), Color3.fromRGB(228, 216, 196),
		Enum.Material.Sandstone)
	-- four rounded columns, shorter and fatter than the old ones
	for _, x in ipairs({ -0.34, -0.11, 0.11, 0.34 }) do
		round(h, 0.17 * s, 0.6 * s, cf * CFrame.new(x * s, 0.81 * s, 0.22 * s), Color3.fromRGB(240, 232, 216),
			Enum.Material.Marble)
		sphere(h, 0.19 * s, cf * CFrame.new(x * s, 1.12 * s, 0.22 * s), Color3.fromRGB(240, 232, 216),
			Enum.Material.Marble)
	end
	piece(h, Vector3.new(1.02, 0.12, 0.82) * s, cf * CFrame.new(0, 1.2 * s, 0), Color3.fromRGB(228, 216, 196),
		Enum.Material.Sandstone)
	-- a pitched roof rather than a stack of slabs
	piece(h, Vector3.new(0.78, 0.14, 0.86) * s,
		cf * CFrame.new(-0.2 * s, 1.36 * s, 0) * CFrame.Angles(0, 0, math.rad(26)), ROOF, Enum.Material.Slate)
	piece(h, Vector3.new(0.78, 0.14, 0.86) * s,
		cf * CFrame.new(0.2 * s, 1.36 * s, 0) * CFrame.Angles(0, 0, math.rad(-26)), ROOF, Enum.Material.Slate)
	-- and a flag on top, which is the bit that makes it read as a place
	round(h, 0.05 * s, 0.4 * s, cf * CFrame.new(0, 1.72 * s, 0), metal, Enum.Material.Metal)
	piece(h, Vector3.new(0.3, 0.18, 0.03) * s, cf * CFrame.new(0.16 * s, 1.84 * s, 0), accent,
		Enum.Material.SmoothPlastic)
end

-- Two cats sitting shoulder to shoulder. Social achievements.
SHAPES.Social = function(h, cf, s, metal, accent)
	round(h, 1.04 * s, 0.1 * s, cf * CFrame.new(0, 0.4 * s, 0), Color3.fromRGB(150, 110, 78),
		Enum.Material.Wood)
	for _, side in ipairs({ -1, 1 }) do
		local fur = side == -1 and CAT_FUR or CAT_DARK
		local seat = cf * CFrame.new(side * 0.26 * s, 0, 0) * CFrame.Angles(0, math.rad(side * -16), 0)
		-- a body that is mostly head, which is the whole trick of cuteness
		sphere(h, 0.52 * s, seat * CFrame.new(0, 0.7 * s, 0), fur, Enum.Material.SmoothPlastic)
		sphere(h, 0.46 * s, seat * CFrame.new(0, 1.08 * s, 0), fur, Enum.Material.SmoothPlastic)
		ear(h, seat * CFrame.new(-0.14 * s, 1.3 * s, 0), s, fur)
		ear(h, seat * CFrame.new(0.14 * s, 1.3 * s, 0), s, fur)
		-- eyes, two dots, set wide and low
		for _, eye in ipairs({ -1, 1 }) do
			sphere(h, 0.07 * s, seat * CFrame.new(eye * 0.11 * s, 1.08 * s, 0.21 * s),
				Color3.fromRGB(70, 56, 48), Enum.Material.SmoothPlastic)
		end
		-- tails curling towards each other
		for step = 1, 4 do
			sphere(h, (0.13 - step * 0.012) * s,
				seat * CFrame.new(side * (0.2 + step * 0.07) * s, (0.52 + step * 0.09) * s, -0.16 * s),
				fur, Enum.Material.SmoothPlastic)
		end
	end
	-- a small heart floating between them
	for _, lobe in ipairs({ -1, 1 }) do
		sphere(h, 0.17 * s, cf * CFrame.new(lobe * 0.06 * s, 1.52 * s, 0), accent, Enum.Material.Neon)
	end
	piece(h, Vector3.new(0.17, 0.17, 0.1) * s, cf * CFrame.new(0, 1.42 * s, 0) * CFrame.Angles(0, 0, math.rad(45)),
		accent, Enum.Material.Neon)
end

-- A cat asleep on a cushion in a crown. Mastery achievements.
SHAPES.Mastery = function(h, cf, s, metal, accent)
	-- a cushion with dented corners
	piece(h, Vector3.new(1.02, 0.3, 1.02) * s, cf * CFrame.new(0, 0.5 * s, 0), accent, Enum.Material.SmoothPlastic)
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			sphere(h, 0.26 * s, cf * CFrame.new(x * 0.44 * s, 0.5 * s, z * 0.44 * s), accent,
				Enum.Material.SmoothPlastic)
		end
	end
	-- the cat, curled into a comma
	local curl = cf * CFrame.new(0, 0.86 * s, 0)
	sphere(h, 0.72 * s, curl, CAT_FUR, Enum.Material.SmoothPlastic)
	sphere(h, 0.44 * s, curl * CFrame.new(0.22 * s, 0.1 * s, 0.2 * s), CAT_FUR, Enum.Material.SmoothPlastic)
	ear(h, curl * CFrame.new(0.12 * s, 0.32 * s, 0.2 * s), s, CAT_FUR)
	ear(h, curl * CFrame.new(0.34 * s, 0.3 * s, 0.14 * s), s, CAT_FUR)
	-- shut eyes, which is what makes it read as asleep rather than dead
	for _, eye in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.09, 0.025, 0.03) * s,
			curl * CFrame.new(0.3 * s + eye * 0.02 * s, 0.1 * s, 0.38 * s), Color3.fromRGB(70, 56, 48),
			Enum.Material.SmoothPlastic)
	end
	-- tail wrapped round the front
	for step = 1, 6 do
		local angle = math.rad(-40 + step * 26)
		sphere(h, (0.15 - step * 0.008) * s,
			curl * CFrame.new(math.sin(angle) * 0.38 * s, -0.22 * s, math.cos(angle) * 0.38 * s),
			CAT_FUR, Enum.Material.SmoothPlastic)
	end
	-- and the crown, small and slightly askew
	local crown = curl * CFrame.new(0.2 * s, 0.44 * s, 0.18 * s) * CFrame.Angles(0, 0, math.rad(-12))
	round(h, 0.34 * s, 0.1 * s, crown, metal, Enum.Material.Metal)
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2
		piece(h, Vector3.new(0.07, 0.14, 0.07) * s,
			crown * CFrame.new(math.sin(angle) * 0.13 * s, 0.11 * s, math.cos(angle) * 0.13 * s), metal,
			Enum.Material.Metal)
	end
end

-- A stack of books with a mug on top. Dedication achievements.
SHAPES.Dedication = function(h, cf, s, metal, accent)
	local covers = { BOOK_A, BOOK_B, BOOK_C }
	local y = 0.46
	for index, color in ipairs(covers) do
		local turn = math.rad((index % 2 == 0) and 9 or -6)
		local w = 0.98 - index * 0.06
		piece(h, Vector3.new(w, 0.17, w * 0.78) * s,
			cf * CFrame.new(0, y * s, 0) * CFrame.Angles(0, turn, 0), color, Enum.Material.SmoothPlastic)
		-- pages, a sliver lighter and set in
		piece(h, Vector3.new(w * 0.94, 0.1, w * 0.72) * s,
			cf * CFrame.new(0, y * s, 0.01 * s) * CFrame.Angles(0, turn, 0),
			Color3.fromRGB(246, 240, 226), Enum.Material.SmoothPlastic)
		y = y + 0.19
	end
	-- a mug, body and handle
	local mug = cf * CFrame.new(-0.12 * s, (y + 0.16) * s, 0)
	round(h, 0.38 * s, 0.34 * s, mug, Color3.fromRGB(240, 232, 216), Enum.Material.Sandstone)
	round(h, 0.3 * s, 0.05 * s, mug * CFrame.new(0, 0.16 * s, 0), Color3.fromRGB(150, 104, 72),
		Enum.Material.SmoothPlastic)
	piece(h, Vector3.new(0.05, 0.18, 0.05) * s, mug * CFrame.new(0.22 * s, 0, 0),
		Color3.fromRGB(240, 232, 216), Enum.Material.Sandstone)
	-- a sprig tucked behind, so it is a reading nook and not just homework
	round(h, 0.05 * s, 0.3 * s, cf * CFrame.new(0.3 * s, (y + 0.2) * s, -0.06 * s) * CFrame.Angles(0, 0, math.rad(10)),
		LEAF, Enum.Material.SmoothPlastic)
	sphere(h, 0.2 * s, cf * CFrame.new(0.33 * s, (y + 0.38) * s, -0.06 * s), accent, Enum.Material.SmoothPlastic)
end

------------------------------------------------------------------------
-- One trophy per achievement
--
-- There are 57 achievements and 40 spots on the mantel, so a full hall drawn
-- from the six category shapes alone is the same half dozen objects over and
-- over. Each achievement carries a `trophy` token instead, and these are the
-- little scenes those tokens draw: a watering can for watering, a basket for
-- harvesting, shears for hybridising. The category shapes above stay as the
-- fallback for anything without a token.
--
-- Each one is built the same way as the six: a few parts standing on the plinth
-- whose top sits around 0.37 of the scale, in the warm palette, with `accent`
-- as the one bright colour so a Garden trophy and a Museum one still read as
-- belonging to their wing.
------------------------------------------------------------------------

local PAPER = Color3.fromRGB(246, 240, 226)
local WATER = Color3.fromRGB(158, 206, 226)
local SOIL = Color3.fromRGB(86, 62, 44)
local CLOUD = Color3.fromRGB(238, 240, 246)
local RIBBON = Color3.fromRGB(216, 126, 140)

-- A small bloom on a stem, which half of these want
local function bloom(h, cf, s, accent, size)
	size = size or 1
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2
		sphere(h, 0.22 * size * s,
			cf * CFrame.new(math.sin(angle) * 0.12 * size * s, 0, math.cos(angle) * 0.12 * size * s),
			accent, Enum.Material.SmoothPlastic)
	end
	sphere(h, 0.18 * size * s, cf, Color3.fromRGB(248, 226, 150), Enum.Material.SmoothPlastic)
end

-- A cat's head, used by the two cat trophies
local function catHead(h, cf, s, size)
	size = size or 1
	sphere(h, 0.52 * size * s, cf, CAT_FUR, Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.16, 0.16, 0.07) * size * s,
			cf * CFrame.new(side * 0.17 * size * s, 0.2 * size * s, 0) * CFrame.Angles(0, 0, math.rad(45)),
			CAT_DARK, Enum.Material.SmoothPlastic)
		sphere(h, 0.07 * size * s, cf * CFrame.new(side * 0.11 * size * s, 0.03 * size * s, -0.22 * size * s),
			Color3.fromRGB(70, 60, 58), Enum.Material.SmoothPlastic)
	end
	sphere(h, 0.08 * size * s, cf * CFrame.new(0, -0.06 * size * s, -0.24 * size * s),
		Color3.fromRGB(226, 158, 166), Enum.Material.SmoothPlastic)
end

-- A seed just sprouting in a pot. Planting.
SHAPES.seed = function(h, cf, s, metal, accent)
	round(h, 0.8 * s, 0.5 * s, cf * CFrame.new(0, 0.44 * s, 0), POT, Enum.Material.Slate)
	round(h, 0.9 * s, 0.12 * s, cf * CFrame.new(0, 0.72 * s, 0), POT, Enum.Material.Slate)
	round(h, 0.82 * s, 0.08 * s, cf * CFrame.new(0, 0.78 * s, 0), SOIL, Enum.Material.Ground)
	-- two first leaves, still folded together
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.3, 0.1, 0.18) * s,
			cf * CFrame.new(side * 0.14 * s, 0.94 * s, 0) * CFrame.Angles(0, 0, math.rad(side * 34)),
			LEAF, Enum.Material.SmoothPlastic)
	end
	round(h, 0.08 * s, 0.22 * s, cf * CFrame.new(0, 0.9 * s, 0), LEAF, Enum.Material.SmoothPlastic)
	-- the seed itself, set on the soil beside it
	sphere(h, 0.16 * s, cf * CFrame.new(0.26 * s, 0.86 * s, 0.14 * s), BOOK_C, Enum.Material.SmoothPlastic)
end

-- A watering can with the water still coming out. Watering.
SHAPES.wateringcan = function(h, cf, s, metal, accent)
	local body = cf * CFrame.new(-0.08 * s, 0.68 * s, 0)
	round(h, 0.72 * s, 0.56 * s, body, metal, Enum.Material.Metal)
	round(h, 0.64 * s, 0.06 * s, body * CFrame.new(0, 0.3 * s, 0), metal, Enum.Material.Metal)
	-- handle over the top
	piece(h, Vector3.new(0.06, 0.3, 0.06) * s, body * CFrame.new(0, 0.34 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
		metal, Enum.Material.Metal)
	-- spout, out and down
	local spout = body * CFrame.new(0.42 * s, 0.1 * s, 0) * CFrame.Angles(0, 0, math.rad(-34))
	round(h, 0.14 * s, 0.56 * s, spout * CFrame.Angles(0, 0, math.rad(90)), metal, Enum.Material.Metal)
	round(h, 0.26 * s, 0.08 * s, spout * CFrame.new(0.3 * s, -0.08 * s, 0), metal, Enum.Material.Metal)
	-- three drops falling from it
	for index = 1, 3 do
		local drop = sphere(h, (0.12 - index * 0.015) * s,
			cf * CFrame.new((0.5 + index * 0.04) * s, (0.58 - index * 0.14) * s, 0), WATER,
			Enum.Material.SmoothPlastic)
		drop.Transparency = 0.25
	end
end

-- A trug with the morning's flowers in it. Harvesting.
SHAPES.basket = function(h, cf, s, metal, accent)
	round(h, 0.92 * s, 0.4 * s, cf * CFrame.new(0, 0.58 * s, 0), Color3.fromRGB(190, 150, 100),
		Enum.Material.SmoothPlastic)
	round(h, 0.98 * s, 0.08 * s, cf * CFrame.new(0, 0.8 * s, 0), Color3.fromRGB(168, 128, 82),
		Enum.Material.SmoothPlastic)
	piece(h, Vector3.new(0.06, 0.34, 0.06) * s, cf * CFrame.new(0, 0.86 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(168, 128, 82), Enum.Material.SmoothPlastic)
	-- three stems leaning out of it at different angles
	for index, lean in ipairs({ -18, 4, 20 }) do
		local stem = cf * CFrame.new((index - 2) * 0.2 * s, 1.0 * s, 0.06 * s)
			* CFrame.Angles(0, 0, math.rad(lean))
		round(h, 0.06 * s, 0.34 * s, stem, LEAF, Enum.Material.SmoothPlastic)
		bloom(h, stem * CFrame.new(0, 0.22 * s, 0), s, accent, 0.8)
	end
end

-- A stack of coins with one stood on its edge. Earning and selling.
SHAPES.coin = function(h, cf, s, metal, accent)
	for index = 1, 4 do
		round(h, (0.62 - index * 0.02) * s, 0.1 * s,
			cf * CFrame.new(0, (0.44 + index * 0.1) * s, 0) * CFrame.Angles(0, math.rad(index * 14), 0),
			BRASS, Enum.Material.Metal)
	end
	-- one on its edge, leaning on the stack. A Cylinder part runs along its own
	-- X axis, so the thin measurement goes first or it comes out an ellipse.
	piece(h, Vector3.new(0.09, 0.58, 0.58) * s,
		cf * CFrame.new(0.42 * s, 0.72 * s, 0.1 * s) * CFrame.Angles(0, math.rad(20), math.rad(-12)),
		BRASS, Enum.Material.Metal, Enum.PartType.Cylinder)
	-- a petal mark on the face of it, so it is Petals and not money
	bloom(h, cf * CFrame.new(0.42 * s, 0.72 * s, 0.16 * s), s, accent, 0.5)
end

-- A pressed flower between two boards. Flower discovery.
SHAPES.flowerpress = function(h, cf, s, metal, accent)
	for index, y in ipairs({ 0.44, 0.78 }) do
		piece(h, Vector3.new(0.92, 0.12, 0.76) * s, cf * CFrame.new(0, y * s, 0),
			Color3.fromRGB(176, 134, 92), Enum.Material.Wood)
		if index == 1 then
			piece(h, Vector3.new(0.84, 0.16, 0.68) * s, cf * CFrame.new(0, (y + 0.13) * s, 0), PAPER,
				Enum.Material.SmoothPlastic)
		end
	end
	-- a bolt at each corner holding it shut
	for _, x in ipairs({ -0.38, 0.38 }) do
		for _, z in ipairs({ -0.3, 0.3 }) do
			round(h, 0.08 * s, 0.5 * s, cf * CFrame.new(x * s, 0.61 * s, z * s), metal, Enum.Material.Metal)
		end
	end
	-- the flower itself, laid on top under glass
	bloom(h, cf * CFrame.new(0, 0.9 * s, 0), s, accent, 0.9)
end

-- A cat's head on a small pedestal, carved rather than alive. Cat discovery.
SHAPES.catbust = function(h, cf, s, metal, accent)
	round(h, 0.56 * s, 0.26 * s, cf * CFrame.new(0, 0.5 * s, 0), Color3.fromRGB(228, 220, 206),
		Enum.Material.Marble)
	round(h, 0.34 * s, 0.3 * s, cf * CFrame.new(0, 0.76 * s, 0), Color3.fromRGB(228, 220, 206),
		Enum.Material.Marble)
	catHead(h, cf * CFrame.new(0, 1.12 * s, 0), s, 1)
	-- a collar in the wing's colour
	round(h, 0.4 * s, 0.07 * s, cf * CFrame.new(0, 0.9 * s, 0), accent, Enum.Material.SmoothPlastic)
end

-- A butterfly pinned in a glass fronted case. Butterfly discovery.
SHAPES.butterflycase = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(0.96, 1.02, 0.14) * s, cf * CFrame.new(0, 0.9 * s, 0.05 * s),
		Color3.fromRGB(176, 134, 92), Enum.Material.Wood)
	piece(h, Vector3.new(0.8, 0.86, 0.04) * s, cf * CFrame.new(0, 0.9 * s, -0.02 * s), PAPER,
		Enum.Material.SmoothPlastic)
	-- the butterfly, wings open flat as a mounted one is
	local body = cf * CFrame.new(0, 0.94 * s, -0.08 * s)
	round(h, 0.07 * s, 0.3 * s, body, Color3.fromRGB(92, 72, 60), Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.3, 0.24, 0.03) * s, body * CFrame.new(side * 0.17 * s, 0.06 * s, 0),
			accent, Enum.Material.SmoothPlastic)
		piece(h, Vector3.new(0.22, 0.18, 0.03) * s, body * CFrame.new(side * 0.13 * s, -0.12 * s, 0),
			accent, Enum.Material.SmoothPlastic)
	end
	local glass = piece(h, Vector3.new(0.82, 0.88, 0.03) * s, cf * CFrame.new(0, 0.9 * s, -0.12 * s),
		GLASS, Enum.Material.Glass)
	glass.Transparency = 0.72
end

-- A ring of blooms with none missing. Completing a set.
SHAPES.setring = function(h, cf, s, metal, accent)
	round(h, 0.86 * s, 0.08 * s, cf * CFrame.new(0, 0.44 * s, 0), metal, Enum.Material.Metal)
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		local at = cf * CFrame.new(math.sin(angle) * 0.34 * s, 0.56 * s, math.cos(angle) * 0.34 * s)
		round(h, 0.06 * s, 0.16 * s, at, LEAF, Enum.Material.SmoothPlastic)
		bloom(h, at * CFrame.new(0, 0.12 * s, 0), s, accent, 0.6)
	end
	-- the one in the middle stands taller, because the set is finished
	round(h, 0.08 * s, 0.4 * s, cf * CFrame.new(0, 0.66 * s, 0), LEAF, Enum.Material.SmoothPlastic)
	bloom(h, cf * CFrame.new(0, 0.94 * s, 0), s, accent, 1)
end

-- A cut stone on a cushion. First Legendary, first Mythic.
SHAPES.gem = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(0.84, 0.22, 0.84) * s, cf * CFrame.new(0, 0.48 * s, 0), RIBBON, Enum.Material.SmoothPlastic)
	for _, corner in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
		sphere(h, 0.16 * s, cf * CFrame.new(corner[1] * 0.36 * s, 0.5 * s, corner[2] * 0.36 * s), RIBBON,
			Enum.Material.SmoothPlastic)
	end
	-- the stone, a wide bottom half and a point on top
	local stone = piece(h, Vector3.new(0.46, 0.3, 0.46) * s, cf * CFrame.new(0, 0.74 * s, 0) * CFrame.Angles(0, math.rad(45), 0),
		accent, Enum.Material.Glass)
	stone.Transparency = 0.12
	local top = piece(h, Vector3.new(0.3, 0.34, 0.3) * s,
		cf * CFrame.new(0, 1.0 * s, 0) * CFrame.Angles(0, math.rad(45), 0), accent, Enum.Material.Glass)
	top.Transparency = 0.12
	sphere(h, 0.12 * s, cf * CFrame.new(0, 1.2 * s, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
end

-- A fluted column, finished. A museum wing.
SHAPES.column = function(h, cf, s, metal, accent)
	local marble = Color3.fromRGB(232, 226, 212)
	round(h, 0.88 * s, 0.14 * s, cf * CFrame.new(0, 0.45 * s, 0), marble, Enum.Material.Marble)
	round(h, 0.62 * s, 0.92 * s, cf * CFrame.new(0, 0.98 * s, 0), marble, Enum.Material.Marble)
	-- flutes, so it is a column and not a tube
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		piece(h, Vector3.new(0.07, 0.88, 0.07) * s,
			cf * CFrame.new(math.sin(angle) * 0.29 * s, 0.98 * s, math.cos(angle) * 0.29 * s),
			Color3.fromRGB(214, 208, 194), Enum.Material.Marble)
	end
	round(h, 0.8 * s, 0.1 * s, cf * CFrame.new(0, 1.49 * s, 0), marble, Enum.Material.Marble)
	piece(h, Vector3.new(0.9, 0.12, 0.9) * s, cf * CFrame.new(0, 1.6 * s, 0), marble, Enum.Material.Marble)
	-- a swag of the wing's colour over the capital
	round(h, 0.84 * s, 0.06 * s, cf * CFrame.new(0, 1.42 * s, 0), accent, Enum.Material.SmoothPlastic)
end

-- A glass case with one thing in it, waiting for the next. Donations.
SHAPES.displaycase = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(0.96, 0.12, 0.8) * s, cf * CFrame.new(0, 0.43 * s, 0),
		Color3.fromRGB(176, 134, 92), Enum.Material.Wood)
	-- the thing on show, on its own little stand
	round(h, 0.3 * s, 0.1 * s, cf * CFrame.new(0, 0.54 * s, 0), metal, Enum.Material.Metal)
	round(h, 0.07 * s, 0.34 * s, cf * CFrame.new(0, 0.74 * s, 0), LEAF, Enum.Material.SmoothPlastic)
	bloom(h, cf * CFrame.new(0, 0.96 * s, 0), s, accent, 0.85)
	-- and the case over it, on four posts
	for _, x in ipairs({ -0.42, 0.42 }) do
		for _, z in ipairs({ -0.34, 0.34 }) do
			piece(h, Vector3.new(0.05, 0.82, 0.05) * s, cf * CFrame.new(x * s, 0.9 * s, z * s), metal,
				Enum.Material.Metal)
		end
	end
	local glass = piece(h, Vector3.new(0.84, 0.78, 0.68) * s, cf * CFrame.new(0, 0.9 * s, 0), GLASS,
		Enum.Material.Glass)
	glass.Transparency = 0.78
	piece(h, Vector3.new(0.96, 0.08, 0.8) * s, cf * CFrame.new(0, 1.33 * s, 0),
		Color3.fromRGB(176, 134, 92), Enum.Material.Wood)
end

-- A rosette with its ribbons. The whole museum.
SHAPES.rosette = function(h, cf, s, metal, accent)
	-- the ribbon tails first, so the rosette sits over them
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.18, 0.56, 0.05) * s,
			cf * CFrame.new(side * 0.14 * s, 0.68 * s, 0.02 * s) * CFrame.Angles(0, 0, math.rad(side * 10)),
			RIBBON, Enum.Material.SmoothPlastic)
	end
	-- a round of pleats
	local middle = cf * CFrame.new(0, 1.12 * s, 0)
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		piece(h, Vector3.new(0.2, 0.3, 0.04) * s,
			middle * CFrame.new(math.sin(angle) * 0.26 * s, math.cos(angle) * 0.26 * s, 0)
				* CFrame.Angles(0, 0, -angle),
			accent, Enum.Material.SmoothPlastic)
	end
	round(h, 0.44 * s, 0.08 * s, middle * CFrame.Angles(math.rad(90), 0, 0), PAPER, Enum.Material.SmoothPlastic)
	round(h, 0.3 * s, 0.1 * s, middle * CFrame.new(0, 0, -0.04 * s) * CFrame.Angles(math.rad(90), 0, 0),
		BRASS, Enum.Material.Metal)
end

-- Two paws meeting over a parcel. Trading.
SHAPES.handshake = function(h, cf, s, metal, accent)
	-- the parcel being handed over
	piece(h, Vector3.new(0.5, 0.42, 0.5) * s, cf * CFrame.new(0, 0.6 * s, 0), BOOK_C, Enum.Material.SmoothPlastic)
	round(h, 0.52 * s, 0.07 * s, cf * CFrame.new(0, 0.82 * s, 0) * CFrame.Angles(math.rad(90), 0, 0),
		accent, Enum.Material.SmoothPlastic)
	round(h, 0.07 * s, 0.52 * s, cf * CFrame.new(0, 0.82 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
		accent, Enum.Material.SmoothPlastic)
	-- a paw reaching in from each side
	for _, side in ipairs({ -1, 1 }) do
		local arm = cf * CFrame.new(side * 0.52 * s, 0.68 * s, 0) * CFrame.Angles(0, 0, math.rad(side * -16))
		round(h, 0.2 * s, 0.34 * s, arm * CFrame.Angles(0, 0, math.rad(90)), CAT_FUR,
			Enum.Material.SmoothPlastic)
		sphere(h, 0.26 * s, arm * CFrame.new(side * -0.2 * s, 0, 0), CAT_FUR, Enum.Material.SmoothPlastic)
		for toe = -1, 1 do
			sphere(h, 0.09 * s, arm * CFrame.new(side * -0.3 * s, 0.04 * s, toe * 0.08 * s), CAT_DARK,
				Enum.Material.SmoothPlastic)
		end
	end
end

-- A door standing open. Visiting somebody else's museum.
SHAPES.door = function(h, cf, s, metal, accent)
	-- the frame
	for _, x in ipairs({ -0.38, 0.38 }) do
		piece(h, Vector3.new(0.1, 1.1, 0.14) * s, cf * CFrame.new(x * s, 0.95 * s, 0),
			Color3.fromRGB(228, 220, 206), Enum.Material.Marble)
	end
	piece(h, Vector3.new(0.86, 0.12, 0.14) * s, cf * CFrame.new(0, 1.56 * s, 0),
		Color3.fromRGB(228, 220, 206), Enum.Material.Marble)
	-- the dark of the room beyond
	piece(h, Vector3.new(0.68, 1.08, 0.04) * s, cf * CFrame.new(0, 0.94 * s, 0.03 * s),
		Color3.fromRGB(74, 64, 72), Enum.Material.SmoothPlastic)
	-- the door itself, swung in
	local leaf = cf * CFrame.new(-0.3 * s, 0.94 * s, -0.04 * s) * CFrame.Angles(0, math.rad(46), 0)
	piece(h, Vector3.new(0.64, 1.04, 0.07) * s, leaf * CFrame.new(0.28 * s, 0, 0), ROOF, Enum.Material.Wood)
	sphere(h, 0.1 * s, leaf * CFrame.new(0.52 * s, 0, -0.07 * s), BRASS, Enum.Material.Metal)
	-- a welcome mat in the wing's colour
	piece(h, Vector3.new(0.6, 0.04, 0.3) * s, cf * CFrame.new(0, 0.42 * s, -0.3 * s), accent,
		Enum.Material.SmoothPlastic)
end

-- A pot of tea poured for two. Hosting visitors.
SHAPES.teapot = function(h, cf, s, metal, accent)
	local body = cf * CFrame.new(-0.1 * s, 0.68 * s, 0)
	sphere(h, 0.66 * s, body, PAPER, Enum.Material.Sandstone)
	round(h, 0.3 * s, 0.1 * s, body * CFrame.new(0, 0.3 * s, 0), PAPER, Enum.Material.Sandstone)
	sphere(h, 0.14 * s, body * CFrame.new(0, 0.4 * s, 0), accent, Enum.Material.Sandstone)
	-- spout and handle
	round(h, 0.14 * s, 0.4 * s,
		body * CFrame.new(0.34 * s, 0.1 * s, 0) * CFrame.Angles(0, 0, math.rad(50)), PAPER,
		Enum.Material.Sandstone)
	piece(h, Vector3.new(0.07, 0.3, 0.07) * s, body * CFrame.new(-0.36 * s, 0.04 * s, 0), PAPER,
		Enum.Material.Sandstone)
	-- a band of the wing's colour round the middle
	round(h, 0.68 * s, 0.08 * s, body * CFrame.new(0, -0.02 * s, 0), accent, Enum.Material.Sandstone)
	-- and a cup set out beside it
	local cup = cf * CFrame.new(0.46 * s, 0.5 * s, 0.16 * s)
	round(h, 0.32 * s, 0.22 * s, cup, PAPER, Enum.Material.Sandstone)
	round(h, 0.26 * s, 0.04 * s, cup * CFrame.new(0, 0.1 * s, 0), Color3.fromRGB(196, 150, 104),
		Enum.Material.SmoothPlastic)
	round(h, 0.4 * s, 0.04 * s, cup * CFrame.new(0, -0.12 * s, 0), PAPER, Enum.Material.Sandstone)
end

-- Crossed shears. Hybridising.
SHAPES.shears = function(h, cf, s, metal, accent)
	for _, side in ipairs({ -1, 1 }) do
		local arm = cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0, 0, math.rad(side * 16))
		-- blade
		piece(h, Vector3.new(0.1, 0.72, 0.04) * s, arm * CFrame.new(0, 0.3 * s, side * 0.03 * s), metal,
			Enum.Material.Metal)
		-- handle and its ring
		piece(h, Vector3.new(0.08, 0.34, 0.07) * s, arm * CFrame.new(0, -0.3 * s, side * 0.03 * s),
			Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
		round(h, 0.26 * s, 0.07 * s,
			arm * CFrame.new(0, -0.52 * s, side * 0.03 * s) * CFrame.Angles(math.rad(90), 0, 0),
			Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
	end
	-- the pin they turn on
	round(h, 0.14 * s, 0.14 * s, cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(math.rad(90), 0, 0), BRASS,
		Enum.Material.Metal)
	-- a cutting lying at the foot of them
	round(h, 0.06 * s, 0.34 * s,
		cf * CFrame.new(0.34 * s, 0.44 * s, 0.2 * s) * CFrame.Angles(0, math.rad(24), math.rad(84)), LEAF,
		Enum.Material.SmoothPlastic)
	bloom(h, cf * CFrame.new(0.5 * s, 0.46 * s, 0.26 * s), s, accent, 0.6)
end

-- A net with something in it. Catching butterflies.
SHAPES.net = function(h, cf, s, metal, accent)
	local hoop = cf * CFrame.new(0.06 * s, 1.1 * s, 0) * CFrame.Angles(math.rad(18), 0, math.rad(14))
	-- the handle, down to the plinth
	round(h, 0.08 * s, 0.76 * s,
		cf * CFrame.new(-0.2 * s, 0.7 * s, 0) * CFrame.Angles(0, 0, math.rad(14)),
		Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
	-- the hoop
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		piece(h, Vector3.new(0.09, 0.09, 0.14) * s,
			hoop * CFrame.new(math.sin(angle) * 0.34 * s, math.cos(angle) * 0.34 * s, 0)
				* CFrame.Angles(0, 0, -angle), metal, Enum.Material.Metal)
	end
	-- the bag of it, see through
	local bag = sphere(h, 0.62 * s, hoop * CFrame.new(0, 0, 0.26 * s), PAPER, Enum.Material.Glass)
	bag.Transparency = 0.6
	-- and the butterfly inside
	local body = hoop * CFrame.new(0, 0, 0.2 * s)
	round(h, 0.05 * s, 0.2 * s, body, Color3.fromRGB(92, 72, 60), Enum.Material.SmoothPlastic)
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(0.2, 0.16, 0.03) * s,
			body * CFrame.new(side * 0.12 * s, 0.03 * s, 0) * CFrame.Angles(0, 0, math.rad(side * -16)),
			accent, Enum.Material.SmoothPlastic)
	end
end

-- A heart with a bell on a ribbon. Cat friendship.
SHAPES.heart = function(h, cf, s, metal, accent)
	local middle = cf * CFrame.new(0, 1.0 * s, 0)
	for _, side in ipairs({ -1, 1 }) do
		sphere(h, 0.42 * s, middle * CFrame.new(side * 0.17 * s, 0.14 * s, 0), accent,
			Enum.Material.SmoothPlastic)
	end
	piece(h, Vector3.new(0.5, 0.5, 0.34) * s, middle * CFrame.new(0, -0.1 * s, 0) * CFrame.Angles(0, 0, math.rad(45)),
		accent, Enum.Material.SmoothPlastic)
	-- the collar it hangs from
	round(h, 0.66 * s, 0.07 * s, cf * CFrame.new(0, 0.5 * s, 0), CAT_DARK, Enum.Material.SmoothPlastic)
	round(h, 0.16 * s, 0.4 * s, cf * CFrame.new(0, 0.66 * s, 0), CAT_DARK, Enum.Material.SmoothPlastic)
	sphere(h, 0.2 * s, cf * CFrame.new(0, 0.46 * s, 0.2 * s), BRASS, Enum.Material.Metal)
end

-- A calendar with the days ticked off. Daily streaks.
SHAPES.calendar = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(0.9, 0.96, 0.1) * s, cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(math.rad(-8), 0, 0),
		PAPER, Enum.Material.SmoothPlastic)
	local face = cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(math.rad(-8), 0, 0)
	-- a band across the top in the wing's colour
	piece(h, Vector3.new(0.9, 0.2, 0.11) * s, face * CFrame.new(0, 0.38 * s, 0), accent,
		Enum.Material.SmoothPlastic)
	-- the rings it hangs on
	for _, x in ipairs({ -0.22, 0, 0.22 }) do
		round(h, 0.12 * s, 0.1 * s, face * CFrame.new(x * s, 0.5 * s, 0) * CFrame.Angles(0, math.rad(90), 0),
			metal, Enum.Material.Metal)
	end
	-- days, ticked off in rows with today still open
	for row = 0, 2 do
		for col = 0, 3 do
			local filled = not (row == 2 and col == 3)
			piece(h, Vector3.new(0.14, 0.14, 0.03) * s,
				face * CFrame.new((col - 1.5) * 0.19 * s, (0.14 - row * 0.19) * s, -0.06 * s),
				filled and LEAF or Color3.fromRGB(222, 214, 200), Enum.Material.SmoothPlastic)
		end
	end
end

-- A shoot coiling back on itself. Rebirth.
SHAPES.spiral = function(h, cf, s, metal, accent)
	local turns = 14
	for index = 1, turns do
		local t = index / turns
		local angle = t * math.pi * 3.4
		local radius = (0.42 - t * 0.3) * s
		round(h, (0.16 - t * 0.07) * s, 0.14 * s,
			cf * CFrame.new(math.sin(angle) * radius, (0.46 + t * 0.78) * s, math.cos(angle) * radius),
			LEAF, Enum.Material.SmoothPlastic)
	end
	-- the bud at the top of the coil, not open yet
	sphere(h, 0.26 * s, cf * CFrame.new(0, 1.3 * s, 0), accent, Enum.Material.SmoothPlastic)
	piece(h, Vector3.new(0.2, 0.16, 0.1) * s, cf * CFrame.new(0, 1.18 * s, 0), LEAF,
		Enum.Material.SmoothPlastic)
	-- and a leaf low down where it started
	piece(h, Vector3.new(0.3, 0.1, 0.18) * s,
		cf * CFrame.new(0.3 * s, 0.5 * s, 0) * CFrame.Angles(0, 0, math.rad(24)), LEAF,
		Enum.Material.SmoothPlastic)
end

-- A clock, late in the evening. Time played.
SHAPES.clock = function(h, cf, s, metal, accent)
	round(h, 0.52 * s, 0.16 * s, cf * CFrame.new(0, 0.46 * s, 0), Color3.fromRGB(150, 110, 78),
		Enum.Material.Wood)
	local face = cf * CFrame.new(0, 1.0 * s, 0) * CFrame.Angles(math.rad(90), 0, 0)
	round(h, 0.94 * s, 0.16 * s, face, Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
	round(h, 0.8 * s, 0.05 * s, face * CFrame.new(0, 0, -0.1 * s), PAPER, Enum.Material.SmoothPlastic)
	-- four marks instead of twelve numbers
	for index = 1, 4 do
		local angle = index / 4 * math.pi * 2
		piece(h, Vector3.new(0.05, 0.12, 0.03) * s,
			cf * CFrame.new(math.sin(angle) * 0.3 * s, (1.0 + math.cos(angle) * 0.3) * s, -0.12 * s)
				* CFrame.Angles(0, 0, -angle), Color3.fromRGB(120, 108, 98), Enum.Material.SmoothPlastic)
	end
	-- hands, set a little past the hour
	piece(h, Vector3.new(0.04, 0.26, 0.03) * s,
		cf * CFrame.new(0.05 * s, 1.1 * s, -0.14 * s) * CFrame.Angles(0, 0, math.rad(-20)), accent,
		Enum.Material.SmoothPlastic)
	piece(h, Vector3.new(0.04, 0.34, 0.03) * s,
		cf * CFrame.new(-0.1 * s, 1.06 * s, -0.14 * s) * CFrame.Angles(0, 0, math.rad(42)),
		Color3.fromRGB(120, 108, 98), Enum.Material.SmoothPlastic)
	sphere(h, 0.1 * s, cf * CFrame.new(0, 1.0 * s, -0.14 * s), BRASS, Enum.Material.Metal)
end

-- A crescent and two stars. The night bloom.
SHAPES.moon = function(h, cf, s, metal, accent)
	local middle = cf * CFrame.new(0, 1.04 * s, 0)
	-- a disc with a smaller one cut out of it, done by colour rather than by
	-- geometry: the second sphere is the night behind it
	sphere(h, 0.82 * s, middle, Color3.fromRGB(248, 236, 190), Enum.Material.Neon)
	sphere(h, 0.68 * s, middle * CFrame.new(0.26 * s, 0.1 * s, 0.01 * s), Color3.fromRGB(86, 80, 116),
		Enum.Material.SmoothPlastic)
	for _, at in ipairs({ { -0.42, 0.52, 4 }, { 0.44, 1.56, 3 } }) do
		for index = 1, at[3] do
			local angle = index / at[3] * math.pi * 2
			piece(h, Vector3.new(0.07, 0.2, 0.07) * s,
				cf * CFrame.new(at[1] * s, at[2] * s, 0) * CFrame.Angles(0, 0, angle),
				Color3.fromRGB(252, 246, 214), Enum.Material.Neon)
		end
	end
	-- a bloom open underneath it, which is the point
	round(h, 0.06 * s, 0.3 * s, cf * CFrame.new(0.04 * s, 0.56 * s, 0.2 * s), LEAF,
		Enum.Material.SmoothPlastic)
	bloom(h, cf * CFrame.new(0.04 * s, 0.74 * s, 0.2 * s), s, accent, 0.8)
end

-- A cloud with the rain still coming down. Harvesting in the rain.
SHAPES.raincloud = function(h, cf, s, metal, accent)
	local sky = cf * CFrame.new(0, 1.28 * s, 0)
	for _, at in ipairs({ { 0, 0, 0.64 }, { -0.3, -0.06, 0.48 }, { 0.3, -0.04, 0.52 }, { 0.08, 0.16, 0.44 } }) do
		sphere(h, at[3] * s, sky * CFrame.new(at[1] * s, at[2] * s, 0), CLOUD, Enum.Material.SmoothPlastic)
	end
	-- drops at three heights, as if falling. A Ball ignores an uneven size, so
	-- these vary by diameter rather than being stretched into teardrops.
	for index, at in ipairs({ { -0.26, 0.42 }, { 0.02, 0.6 }, { 0.3, 0.3 } }) do
		local drop = sphere(h, (0.1 + index * 0.02) * s,
			cf * CFrame.new(at[1] * s, (0.5 + at[2]) * s, 0), WATER, Enum.Material.SmoothPlastic)
		drop.Transparency = 0.25
	end
	-- and a bloom underneath, drinking it in
	round(h, 0.07 * s, 0.26 * s, cf * CFrame.new(0, 0.5 * s, 0), LEAF, Enum.Material.SmoothPlastic)
	bloom(h, cf * CFrame.new(0, 0.68 * s, 0), s, accent, 0.9)
end

-- Three cats sat in a row. Five at once, in short.
SHAPES.catparty = function(h, cf, s, metal, accent)
	for index, at in ipairs({ { -0.32, 0.9, CAT_FUR }, { 0, 1.0, Color3.fromRGB(220, 180, 150) },
		{ 0.32, 0.86, Color3.fromRGB(198, 206, 216) } }) do
		local body = cf * CFrame.new(at[1] * s, (at[2] - 0.3) * s, (index == 2) and -0.1 * s or 0.06 * s)
		-- a sat cat is a fat teardrop with a head on it
		sphere(h, 0.44 * s, body, at[3], Enum.Material.SmoothPlastic)
		piece(h, Vector3.new(0.4, 0.3, 0.4) * s, body * CFrame.new(0, -0.14 * s, 0), at[3],
			Enum.Material.SmoothPlastic)
		local head = body * CFrame.new(0, 0.32 * s, 0)
		sphere(h, 0.34 * s, head, at[3], Enum.Material.SmoothPlastic)
		for _, side in ipairs({ -1, 1 }) do
			piece(h, Vector3.new(0.12, 0.12, 0.05) * s,
				head * CFrame.new(side * 0.12 * s, 0.14 * s, 0) * CFrame.Angles(0, 0, math.rad(45)),
				at[3], Enum.Material.SmoothPlastic)
		end
		-- a tail curled round the front
		round(h, 0.1 * s, 0.3 * s,
			body * CFrame.new(0.18 * s, -0.2 * s, -0.16 * s) * CFrame.Angles(0, 0, math.rad(80)), at[3],
			Enum.Material.SmoothPlastic)
	end
	-- a bit of bunting over them, since it is a party
	for index = 1, 5 do
		piece(h, Vector3.new(0.12, 0.14, 0.03) * s,
			cf * CFrame.new((index - 3) * 0.2 * s, (1.5 - math.abs(index - 3) * 0.04) * s, -0.2 * s)
				* CFrame.Angles(0, 0, math.rad(180)),
			index % 2 == 0 and accent or BOOK_C, Enum.Material.SmoothPlastic)
	end
end

-- Every square planted. The full garden.
SHAPES.fullplot = function(h, cf, s, metal, accent)
	piece(h, Vector3.new(1.0, 0.1, 1.0) * s, cf * CFrame.new(0, 0.42 * s, 0),
		Color3.fromRGB(150, 110, 78), Enum.Material.Wood)
	for row = -1, 1 do
		for col = -1, 1 do
			local at = cf * CFrame.new(col * 0.3 * s, 0.5 * s, row * 0.3 * s)
			piece(h, Vector3.new(0.26, 0.08, 0.26) * s, at, SOIL, Enum.Material.Ground)
			round(h, 0.04 * s, 0.16 * s, at * CFrame.new(0, 0.11 * s, 0), LEAF, Enum.Material.SmoothPlastic)
			bloom(h, at * CFrame.new(0, 0.2 * s, 0), s, accent, 0.42)
		end
	end
	-- a low fence round two sides, so it reads as a plot
	for _, side in ipairs({ -1, 1 }) do
		piece(h, Vector3.new(1.04, 0.14, 0.05) * s, cf * CFrame.new(0, 0.54 * s, side * 0.5 * s), PAPER,
			Enum.Material.Wood)
	end
end

-- A tier used to be a metal colour and nothing else, so a Gold achievement and
-- a Bronze one were the same object in different paint. Each tier now gets
-- something you can see across the room, and Gold borrows the Legendary
-- treatment from RarityLook so the best trophies and the rarest flowers read as
-- the same game.
local TIER_LOOK = {
	BRONZE = { rarity = "Common" },
	SILVER = { rarity = "Rare", plate = true },
	GOLD = { rarity = "Legendary", plate = true, wreath = true },
	SECRET = { rarity = "Epic", plate = true },
	KEEPSAKE = { rarity = "Uncommon" },
}

local function buildTrophy(holder, cframe, scale, trophy)
	local tierKey = trophy.tier or (trophy.hidden and "SECRET") or "KEEPSAKE"
	local metal = METALS[tierKey] or METALS.KEEPSAKE
	local accent = ACCENTS[trophy.category] or ACCENTS.Museum
	local tier = TIER_LOOK[tierKey] or TIER_LOOK.KEEPSAKE

	-- the plinth
	piece(holder, Vector3.new(1.3, 0.35, 1.3) * scale, cframe * CFrame.new(0, 0.175 * scale, 0), WOOD,
		Enum.Material.Wood)
	piece(holder, Vector3.new(0.9, 0.2, 0.04) * scale, cframe * CFrame.new(0, 0.175 * scale, 0.66 * scale), BRASS)

	-- Silver and up get a rim round the plinth, which is most of what separates
	-- them at a glance
	if tier.plate then
		piece(holder, Vector3.new(1.38, 0.05, 1.38) * scale, cframe * CFrame.new(0, 0.37 * scale, 0), metal,
			Enum.Material.Metal)
	end

	-- Gold gets a few leaves round the foot, the one bit of ceremony allowed
	if tier.wreath then
		for index = 1, 10 do
			local angle = index / 10 * math.pi * 2
			piece(holder, Vector3.new(0.17, 0.06, 0.1) * scale,
				cframe * CFrame.new(math.sin(angle) * 0.56 * scale, 0.42 * scale, math.cos(angle) * 0.56 * scale)
					* CFrame.Angles(0, -angle, math.rad(18)),
				metal, Enum.Material.Metal)
		end
	end

	-- The achievement's own token first, then its category as the fallback, so
	-- an achievement added without a token still gets a trophy rather than none
	local shape = SHAPES[trophy.trophy] or SHAPES[trophy.category] or SHAPES.Garden
	shape(holder, cframe, scale, metal, accent)

	-- and the shared rarity treatment on top, anchored to the tallest piece so
	-- the light sits in the trophy rather than under it
	local tallest, tallestY = nil, -math.huge
	for _, part in ipairs(holder:GetChildren()) do
		if part:IsA("BasePart") and part.Position.Y > tallestY then
			tallest, tallestY = part, part.Position.Y
		end
	end
	if tallest then
		RarityLook.Apply(holder, tier.rarity, tallest, accent, cframe.Position.Y + 0.36 * scale)
	end
end

------------------------------------------------------------------------
-- Interface
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "HomeGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.IgnoreGuiInset = false
gui.Enabled = true
gui.Parent = playerGui

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

local function text(parent, value, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Text = value
	l.TextSize = size
	l.TextColor3 = color or TEXT
	l.Font = font or Enum.Font.Gotham
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function button(parent, value, color, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 44)
	b.BackgroundColor3 = color
	b.AutoButtonColor = true
	b.Text = value
	b.TextSize = 16
	b.TextColor3 = TEXT
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	b.Parent = parent
	corner(b, 10)
	b.Activated:Connect(onClick)
	return b
end

-- The bar across the top while indoors
local bar = Instance.new("Frame")
bar.Name = "HomeBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 58)
bar.Size = UDim2.new(0, 330, 0, 40)
bar.BackgroundColor3 = CREAM
bar.Visible = false
bar.Parent = gui
corner(bar, 14)
local barText = Instance.new("TextLabel")
barText.BackgroundTransparency = 1
barText.Position = UDim2.new(0, 14, 0, 0)
barText.Size = UDim2.new(1, -120, 1, 0)
barText.Font = Enum.Font.FredokaOne
barText.TextSize = 15
barText.TextColor3 = TEXT
barText.TextXAlignment = Enum.TextXAlignment.Left
barText.TextTruncate = Enum.TextTruncate.AtEnd
barText.Text = "Home"
barText.Parent = bar
local leaveButton = Instance.new("TextButton")
leaveButton.Name = "LeaveButton"
leaveButton.AnchorPoint = Vector2.new(1, 0.5)
leaveButton.Position = UDim2.new(1, -6, 0.5, 0)
leaveButton.Size = UDim2.new(0, 96, 0, 44)
leaveButton.BackgroundColor3 = ROSE
leaveButton.Text = "Go outside"
leaveButton.TextSize = 14
leaveButton.TextColor3 = TEXT
leaveButton.Font = Enum.Font.GothamBold
leaveButton.Parent = bar
corner(leaveButton, 10)
leaveButton.Activated:Connect(function()
	LeaveHome:FireServer()
end)

-- One panel, refilled for the trophy picker, a trophy's card and the plans
local panel = Instance.new("Frame")
panel.Name = "HomePanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.5, 0)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = CREAM
panel.Visible = false
panel.Parent = gui
corner(panel, 18)
local panelTitle = Instance.new("TextLabel")
panelTitle.Name = "Title"
panelTitle.BackgroundTransparency = 1
panelTitle.Position = UDim2.new(0, 18, 0, 10)
panelTitle.Size = UDim2.new(1, -80, 0, 34)
panelTitle.Font = Enum.Font.FredokaOne
panelTitle.TextSize = 22
panelTitle.TextColor3 = TEXT
panelTitle.TextXAlignment = Enum.TextXAlignment.Left
panelTitle.TextTruncate = Enum.TextTruncate.AtEnd
panelTitle.Parent = panel
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 10)
closeButton.Size = UDim2.new(0, 40, 0, 34)
closeButton.BackgroundColor3 = ROSE
closeButton.Text = "X"
closeButton.TextSize = 16
closeButton.TextColor3 = TEXT
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = panel
corner(closeButton, 10)
local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.Position = UDim2.new(0, 16, 0, 54)
body.Size = UDim2.new(1, -32, 1, -68)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 6
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.Parent = panel
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 8)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = body
local bodyPad = Instance.new("UIPadding")
bodyPad.PaddingRight = UDim.new(0, 10)
bodyPad.Parent = body

local function closePanel()
	panel.Visible = false
end
closeButton.Activated:Connect(closePanel)

local order = 0
local function openPanel(title)
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	order = 0
	panelTitle.Text = title
	body.CanvasPosition = Vector2.new(0, 0)
	panel.Visible = true
end
local function add(object)
	order = order + 1
	object.LayoutOrder = order
	return object
end

local function toast(message)
	local note = Instance.new("TextLabel")
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = UDim2.new(0.5, 0, 0, 106)
	note.Size = UDim2.new(0, 330, 0, 0)
	note.AutomaticSize = Enum.AutomaticSize.Y
	note.BackgroundColor3 = CREAM
	note.Text = message
	note.TextSize = 15
	note.TextColor3 = TEXT
	note.Font = Enum.Font.GothamBold
	note.TextWrapped = true
	note.Parent = gui
	corner(note, 12)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = note
	task.delay(3.5, function()
		note:Destroy()
	end)
end

local refresh   -- Defined below

local function trophyLine(trophy)
	local tier = TIER_NAMES[trophy.tier]
	return trophy.category .. (tier and ("  " .. tier) or "") .. (trophy.hidden and "  Secret" or "")
end

local function setTrophy(slotId, achievementId)
	local ok, result = pcall(function()
		return SetHomeTrophy:InvokeServer(slotId, achievementId)
	end)
	if not ok or type(result) ~= "table" or not result.success then
		toast(type(result) == "table" and result.message or "That did not work. Try again.")
	end
	closePanel()
end

-- The list of trophies the owner can stand on a spot
local function openPicker(slotId)
	if not state or not state.isOwner then
		return
	end
	openPanel("Choose a trophy")
	local placed = {}
	for slotKey, trophy in pairs(state.trophies) do
		placed[trophy.id] = tonumber(slotKey)
	end
	if state.trophies[tostring(slotId)] then
		add(button(body, "Put this trophy away", ROSE, function()
			setTrophy(slotId, nil)
		end))
	end
	local unlocked = state.unlocked or {}
	if #unlocked == 0 then
		add(text(body, "No trophies yet. Every achievement you earn becomes a trophy for your home. Open Achievements to see what to aim for.", 15, SOFT_TEXT))
		return
	end
	add(text(body, "You have earned " .. #unlocked .. " of " .. state.totalAchievements .. " trophies.", 14, SOFT_TEXT))
	table.sort(unlocked, function(a, b)
		if a.category ~= b.category then
			return a.category < b.category
		end
		return a.title < b.title
	end)
	for _, trophy in ipairs(unlocked) do
		if placed[trophy.id] ~= slotId then
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, 0, 0, 54)
			row.BackgroundColor3 = ROW
			row.Text = ""
			row.AutoButtonColor = true
			row.Parent = body
			corner(row, 10)
			local swatch = Instance.new("Frame")
			swatch.Position = UDim2.new(0, 10, 0.5, -15)
			swatch.Size = UDim2.new(0, 30, 0, 30)
			swatch.BackgroundColor3 = METALS[trophy.tier] or (trophy.hidden and METALS.SECRET) or METALS.KEEPSAKE
			swatch.Parent = row
			corner(swatch, 15)
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.new(0, 50, 0, 6)
			name.Size = UDim2.new(1, -60, 0, 22)
			name.Text = trophy.title
			name.TextSize = 16
			name.Font = Enum.Font.GothamBold
			name.TextColor3 = TEXT
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.TextTruncate = Enum.TextTruncate.AtEnd
			name.Parent = row
			local detail = name:Clone()
			detail.Position = UDim2.new(0, 50, 0, 28)
			detail.Text = trophyLine(trophy) .. (placed[trophy.id] and "  (on display, will move here)" or "")
			detail.TextSize = 12
			detail.Font = Enum.Font.Gotham
			detail.TextColor3 = SOFT_TEXT
			detail.Parent = row
			row.Activated:Connect(function()
				setTrophy(slotId, trophy.id)
			end)
			add(row)
		end
	end
end

-- What a trophy was won for
local function openCard(slotId)
	local trophy = state and state.trophies[tostring(slotId)]
	if not trophy then
		return
	end
	openPanel(trophy.title)
	add(text(body, trophyLine(trophy), 14, SOFT_TEXT, Enum.Font.GothamBold))
	add(text(body, trophy.description or "", 18))
	add(text(body, "Won by " .. (state.ownerName or "the owner") .. ".", 13, SOFT_TEXT))
	if state.isOwner then
		add(button(body, "Swap for another trophy", LAVENDER, function()
			openPicker(slotId)
		end))
		add(button(body, "Put it away", ROSE, function()
			setTrophy(slotId, nil)
		end))
	end
end

local function openPlans()
	if not state then
		return
	end
	openPanel(state.isOwner and "Home Plans" or ((state.ownerName or "Their") .. "'s home"))
	for level, info in ipairs(HomeConfig.Levels) do
		local built = level <= state.level
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = built and Color3.fromRGB(226, 240, 222) or ROW
		card.Parent = body
		corner(card, 10)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = card
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 2)
		layout.Parent = card
		text(card, info.name .. (built and "  (built)" or ("  " .. commas(info.cost) .. " petals")), 16, TEXT, Enum.Font.GothamBold)
		text(card, info.blurb, 13, SOFT_TEXT)
		add(card)
	end
	local nextLevel = HomeConfig.Levels[state.level + 1]
	if not state.isOwner then
		return
	end
	if not nextLevel then
		add(text(body, "Your home is as grand as it gets.", 15, SOFT_TEXT))
		return
	end
	local canAfford = (state.petals or 0) >= nextLevel.cost
	add(button(body, "Build the " .. nextLevel.name .. " for " .. commas(nextLevel.cost) .. " petals", canAfford and GREEN or ROW, function()
		local ok, result = pcall(function()
			return UpgradeHome:InvokeServer()
		end)
		if ok and type(result) == "table" then
			toast(result.message or (result.success and "Built!" or "That did not work."))
			if result.success then
				closePanel()
				if _G.CatBloomSound then
					pcall(_G.CatBloomSound.Play, "reward")
				end
			end
		else
			toast("That did not work. Try again.")
		end
	end))
	if not canAfford then
		add(text(body, "You have " .. commas(state.petals) .. " petals. Keep gardening and it will be yours.", 13, SOFT_TEXT))
	end
end

------------------------------------------------------------------------
-- Drawing the home
------------------------------------------------------------------------

local function getInterior()
	local world = Workspace:FindFirstChild("CatBloomWorld")
	return world and world:FindFirstChild("HomeInterior")
end

-- Doorways open for the rooms this home has
local function applyLocks(interior, level)
	for _, lock in ipairs(interior:GetChildren()) do
		local lockLevel = lock:IsA("Model") and lock:GetAttribute("HomeLevel")
		if lockLevel then
			local open = level >= lockLevel
			for _, item in ipairs(lock:GetDescendants()) do
				if item:IsA("BasePart") then
					item.LocalTransparencyModifier = open and 1 or 0
					item.CanCollide = (not open) and item.Name == "Boards"
				elseif item:IsA("SurfaceGui") then
					item.Enabled = not open
				end
			end
		end
	end
end

local function drawSlot(marker)
	local slotId = marker:GetAttribute("SlotId")
	local scale = (marker:GetAttribute("Scale") or 1) * 1.25
	local trophy = state.trophies[tostring(slotId)]
	if not trophy and not state.isOwner then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "Trophy_" .. slotId
	holder.Parent = displayFolder
	local base = marker.CFrame * CFrame.new(0, -marker.Size.Y / 2, 0)
	if trophy then
		buildTrophy(holder, base, scale, trophy)
	else
		-- A brass ring marks a free spot for the owner
		local ring = round(holder, 1.15 * scale, 0.05, base * CFrame.new(0, 0.03, 0), BRASS)
		ring.Transparency = 0.45
	end
	local box = piece(holder, Vector3.new(1.5, 2.3, 1.5) * scale, base * CFrame.new(0, 1.15 * scale, 0), CREAM)
	box.Name = "ClickBox"
	box.Transparency = 1
	box.CanQuery = true
	local function activate()
		if state.trophies[tostring(slotId)] then
			openCard(slotId)
		else
			openPicker(slotId)
		end
	end
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.Parent = box
	click.MouseClick:Connect(activate)
	local outline = Instance.new("SelectionBox")
	outline.Adornee = box
	outline.LineThickness = 0.03
	outline.Color3 = BRASS
	outline.SurfaceTransparency = 1
	outline.Visible = false
	outline.Parent = box
	click.MouseHoverEnter:Connect(function()
		outline.Visible = true
	end)
	click.MouseHoverLeave:Connect(function()
		outline.Visible = false
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = trophy and "Look" or "Place a trophy"
	prompt.ObjectText = trophy and trophy.title or "Empty spot"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt.Parent = box
	prompt.Triggered:Connect(activate)
end

local refreshToken = 0
refresh = function()
	refreshToken = refreshToken + 1
	local token = refreshToken
	local viewing = player:GetAttribute("ViewingHomeOf") or 0
	if viewing == 0 then
		displayFolder:ClearAllChildren()
		state = nil
		bar.Visible = false
		closePanel()
		return
	end
	local ok, result = pcall(function()
		return GetHomeState:InvokeServer()
	end)
	if token ~= refreshToken or not ok or type(result) ~= "table" then
		return
	end
	-- The rooms may still be arriving on this device
	local interior
	for _ = 1, 40 do
		interior = getInterior()
		local slotFolder = interior and interior:FindFirstChild("TrophySlots")
		if slotFolder and #slotFolder:GetChildren() >= result.slots then
			break
		end
		task.wait(0.1)
	end
	if token ~= refreshToken or not interior then
		return
	end
	state = result
	displayFolder:ClearAllChildren()
	applyLocks(interior, state.level)
	local slotFolder = interior:FindFirstChild("TrophySlots")
	local shown = 0
	for _, marker in ipairs(slotFolder and slotFolder:GetChildren() or {}) do
		if (marker:GetAttribute("HomeLevel") or 1) <= state.level then
			drawSlot(marker)
			if state.trophies[tostring(marker:GetAttribute("SlotId"))] then
				shown = shown + 1
			end
		end
	end
	local levelName = HomeConfig.Levels[state.level].name
	barText.Text = (state.isOwner and "Your home" or (state.ownerName .. "'s home")) .. "  " .. levelName .. "  " .. shown .. "/" .. state.slots
	bar.Visible = true
end

------------------------------------------------------------------------
-- Coming and going
------------------------------------------------------------------------

-- A label, not a frame, so the theme does not dress it up as a menu
local fade = Instance.new("TextLabel")
fade.Text = ""
fade.BorderSizePixel = 0
fade.Name = "Fade"
fade.Size = UDim2.new(1, 0, 1, 100)
fade.Position = UDim2.new(0, 0, 0, -60)
fade.BackgroundColor3 = CREAM
fade.BackgroundTransparency = 1
fade.ZIndex = 50
fade.Active = false
fade.Parent = gui

local function playFade()
	fade.BackgroundTransparency = 0
	TweenService:Create(fade, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
end

-- Indoors the bright street lighting is eased so the room feels warm
local mood = Instance.new("ColorCorrectionEffect")
mood.Name = "HomeMood"
mood.Enabled = false
mood.TintColor = Color3.fromRGB(255, 240, 226)
mood.Parent = Lighting

local function updateMood()
	local inside = (player:GetAttribute("ViewingHomeOf") or 0) ~= 0
	mood.Enabled = inside
	if inside then
		local daylight = math.clamp(1 - math.abs(Lighting.ClockTime - 12.5) / 7.5, 0, 1)
		-- Darker by day, lifted at night when only the lamps light the rooms
		mood.Brightness = 0.07 - 0.15 * daylight
		mood.Contrast = 0.04
		mood.Saturation = 0.04
	end
end
task.spawn(function()
	while true do
		updateMood()
		task.wait(1)
	end
end)

player:GetAttributeChangedSignal("ViewingHomeOf"):Connect(function()
	playFade()
	updateMood()
	refresh()
end)

HomeUpdated.OnClientEvent:Connect(function(ownerId)
	if (player:GetAttribute("ViewingHomeOf") or 0) == ownerId then
		local reopenPlans = panel.Visible and panelTitle.Text == "Home Plans"
		refresh()
		if reopenPlans then
			openPlans()
		end
	end
end)

-- The Home Plans board on the living room wall
local function hookPlans(interior)
	local board = interior:WaitForChild("HomePlans", 30)
	local prompt = board and board:WaitForChild("PlansPrompt", 10)
	if prompt then
		prompt.Triggered:Connect(function()
			if state then
				-- Petals may have changed since the home was drawn
				local ok, result = pcall(function()
					return GetHomeState:InvokeServer()
				end)
				if ok and type(result) == "table" then
					state.petals = result.petals
					state.level = result.level
				end
				openPlans()
			end
		end)
	end
end
-- The companion's bed beside the sofa. The prompt is made here on the
-- device rather than in the shared interior, so only the owner ever sees
-- one, and it opens the same My cats panel the dock does: who follows you
-- home and who is on the team live on one card.
local bedPrompt = nil
local GetCompanion = Remotes:FindFirstChild("GetCompanion")

local bedHasCompanion = false

local function updateBedPrompt()
	if not bedPrompt then
		return
	end
	-- The attribute is the real test. The home state can be stale for a moment
	-- after walking into somebody else's house, and it must never leave the
	-- owner's prompt lit in a guest's hands.
	local owner = (player:GetAttribute("ViewingHomeOf") or 0) == player.UserId
		and state ~= nil and state.isOwner == true
	bedPrompt.Enabled = owner
	if not owner then
		return
	end
	local hasCompanion = false
	if GetCompanion then
		local ok, result = pcall(function()
			return GetCompanion:InvokeServer()
		end)
		hasCompanion = ok and type(result) == "table" and result.companion ~= nil
	end
	bedHasCompanion = hasCompanion
	bedPrompt.ActionText = hasCompanion and "Dress up or change cat" or "Choose a cat"
	bedPrompt.ObjectText = hasCompanion and "Your cat's bed" or "An empty cat bed"
end

local function hookBed(interior)
	local furniture = interior:WaitForChild("Furniture", 30)
	local bed = furniture and furniture:WaitForChild("CompanionBed", 30)
	local cushion = bed and (bed.PrimaryPart or bed:FindFirstChild("BedCushion"))
	if not cushion then
		return
	end
	local function activate()
		if (player:GetAttribute("ViewingHomeOf") or 0) == player.UserId
			and state and state.isOwner and _G.CatBloomDock then
			-- With a cat on the bed the card is its wardrobe, which also has
			-- the change button. With no cat yet, straight to the picker.
			if bedHasCompanion and _G.CatBloomDock.DressUp then
				_G.CatBloomDock.DressUp()
			elseif _G.CatBloomDock.Cats then
				_G.CatBloomDock.Cats()
			end
		end
	end
	bedPrompt = Instance.new("ProximityPrompt")
	bedPrompt.Name = "BedPrompt"
	bedPrompt.ActionText = "Choose a cat"
	bedPrompt.ObjectText = "Cat bed"
	bedPrompt.HoldDuration = 0
	bedPrompt.MaxActivationDistance = 7
	bedPrompt.RequiresLineOfSight = false
	bedPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	bedPrompt.Enabled = false
	bedPrompt.Parent = cushion
	bedPrompt.Triggered:Connect(activate)
	local click = Instance.new("ClickDetector")
	click.Name = "BedClick"
	click.MaxActivationDistance = 24
	click.Parent = cushion
	click.MouseClick:Connect(function()
		if bedPrompt.Enabled then
			activate()
		end
	end)
	updateBedPrompt()
end

-- The guest book on the lectern. The owner reads it, a guest signs it, and
-- the prompt on each device says which. Like the bed, the shared model
-- carries no prompt of its own.
local bookPrompt = nil

local function updateBookPrompt()
	if not bookPrompt then
		return
	end
	local inside = (player:GetAttribute("ViewingHomeOf") or 0)
	if inside == 0 then
		bookPrompt.Enabled = false
		return
	end
	local owner = inside == player.UserId
	bookPrompt.Enabled = true
	bookPrompt.ActionText = owner and "Read" or "Sign"
	bookPrompt.ObjectText = owner and "Your guest book" or "Guest book"
end

local function hookBook(interior)
	local furniture = interior:WaitForChild("Furniture", 30)
	local book = furniture and furniture:WaitForChild("GuestBook", 30)
	local page = book and (book.PrimaryPart or book:FindFirstChild("GuestBookPage"))
	if not page then
		return
	end
	local function activate()
		if (player:GetAttribute("ViewingHomeOf") or 0) ~= 0 and _G.CatBloomDock and _G.CatBloomDock.GuestBook then
			_G.CatBloomDock.GuestBook()
		end
	end
	bookPrompt = Instance.new("ProximityPrompt")
	bookPrompt.Name = "GuestBookPrompt"
	bookPrompt.ActionText = "Read"
	bookPrompt.ObjectText = "Guest book"
	bookPrompt.HoldDuration = 0
	bookPrompt.MaxActivationDistance = 7
	bookPrompt.RequiresLineOfSight = false
	-- The garden door and the plans board are both within reach of the lectern
	bookPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	bookPrompt.Enabled = false
	bookPrompt.Parent = page
	bookPrompt.Triggered:Connect(activate)
	local click = Instance.new("ClickDetector")
	click.Name = "BookClick"
	click.MaxActivationDistance = 24
	click.Parent = page
	click.MouseClick:Connect(function()
		if bookPrompt.Enabled then
			activate()
		end
	end)
	updateBookPrompt()
end

task.spawn(function()
	local world = Workspace:WaitForChild("CatBloomWorld", 60)
	local interior = world and world:WaitForChild("HomeInterior", 60)
	if interior then
		hookPlans(interior)
		hookBed(interior)
		hookBook(interior)
	end
end)

-- The bed's prompt follows the home state: on for the owner, off for a guest.
-- The book's follows who is inside.
local baseRefresh = refresh
refresh = function()
	baseRefresh()
	updateBedPrompt()
	updateBookPrompt()
end
player:GetAttributeChangedSignal("ViewingHomeOf"):Connect(updateBookPrompt)

refresh()
