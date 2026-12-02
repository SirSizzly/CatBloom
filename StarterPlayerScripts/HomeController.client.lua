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
		Enum.Material.Fabric)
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
	piece(h, Vector3.new(1.02, 0.3, 1.02) * s, cf * CFrame.new(0, 0.5 * s, 0), accent, Enum.Material.Fabric)
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			sphere(h, 0.26 * s, cf * CFrame.new(x * 0.44 * s, 0.5 * s, z * 0.44 * s), accent,
				Enum.Material.Fabric)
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
			cf * CFrame.new(0, y * s, 0) * CFrame.Angles(0, turn, 0), color, Enum.Material.Fabric)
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

	local shape = SHAPES[trophy.category] or SHAPES.Garden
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
leaveButton.Size = UDim2.new(0, 96, 0, 30)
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
task.spawn(function()
	local world = Workspace:WaitForChild("CatBloomWorld", 60)
	local interior = world and world:WaitForChild("HomeInterior", 60)
	if interior then
		hookPlans(interior)
	end
end)

refresh()
