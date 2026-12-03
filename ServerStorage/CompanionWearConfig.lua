-- CompanionWearConfig.lua (ServerStorage)
-- The companion's wardrobe: little things worn on the head or around the
-- neck, bought with Dewdrops at the cat bed and kept forever. Purely
-- cosmetic, no bonuses, so they never touch the economy. Each item is
-- built from parts in the cat's own frame of reference so it fits every
-- species, which are all one mesh of a different shape.
--
-- Prices are in Dewdrops, which players also earn free, so the wardrobe
-- is a goal for everyone and a quick treat for anyone who buys a pack.

local Config = {}

Config.SLOTS = { "head", "neck", "back" }

-- `tier` orders the shop rows and sets how proud the cat looks in it.
Config.ITEMS = {
	-- Neck
	{ id = "RedCollar", slot = "neck", name = "Red Collar", dewdrops = 60, tier = 1,
		line = "A classic. The bell jingles when it trots." },
	{ id = "SkyBandana", slot = "neck", name = "Sky Bandana", dewdrops = 80, tier = 1,
		line = "Knotted at the side, a little rakish." },
	{ id = "LeafGarland", slot = "neck", name = "Leaf Garland", dewdrops = 100, tier = 2,
		line = "Fresh from the garden, never wilts." },
	{ id = "PearlCollar", slot = "neck", name = "Pearl Collar", dewdrops = 180, tier = 3,
		line = "For a cat with standards." },
	-- Head
	{ id = "PinkBow", slot = "head", name = "Pink Bow", dewdrops = 80, tier = 1,
		line = "Sits between the ears, slightly crooked." },
	{ id = "SunHat", slot = "head", name = "Sun Hat", dewdrops = 140, tier = 2,
		line = "Straw brim, ribbon band, cat underneath." },
	{ id = "Beanie", slot = "head", name = "Cozy Beanie", dewdrops = 120, tier = 2,
		line = "Knitted, with a pom. Ears poke through." },
	{ id = "FlowerCrown", slot = "head", name = "Flower Crown", dewdrops = 180, tier = 3,
		line = "Petals from your own garden, braided together." },
	{ id = "TinyCrown", slot = "head", name = "Tiny Crown", dewdrops = 240, tier = 3,
		line = "Gold, three points, zero humility." },
	-- Museum wing rewards. Not for sale: `reward.cosmetic` is the cosmetic id
	-- the wing milestone grants, and owning that is owning this.
	{ id = "BotanistApron", slot = "neck", name = "Botanist Apron", tier = 4,
		reward = { cosmetic = "BotanistApron", from = "Botanical Hall 25%" },
		line = "A little green apron with a pocket for seeds." },
	{ id = "BotanicalLens", slot = "head", name = "Botanical Lens", tier = 4,
		reward = { cosmetic = "BotanicalLens", from = "Botanical Hall 75%" },
		line = "A brass monocle for inspecting petals." },
	{ id = "PawBandana", slot = "neck", name = "Paw Print Bandana", tier = 4,
		reward = { cosmetic = "CatPawSlippers", from = "Cat Lounge 25%" },
		line = "Cream cotton, stamped with tiny paws." },
	{ id = "CatEarHeadband", slot = "head", name = "Cat Ear Headband", tier = 4,
		reward = { cosmetic = "CatEarHeadband", from = "Cat Lounge 50%" },
		line = "A second pair of ears. Nobody questions it." },
	{ id = "ButterflyHairpin", slot = "head", name = "Butterfly Hairpin", tier = 4,
		reward = { cosmetic = "ButterflyHairpin", from = "Conservatory 50%" },
		line = "A blue morpho that never flies off." },
	{ id = "ButterflyWings", slot = "back", name = "Butterfly Wings", tier = 5,
		reward = { cosmetic = "ButterflyWings", from = "Conservatory 75%" },
		line = "Two great painted wings. The cat does not fly. Yet." },
}

-- The wing cosmetic FloralCrown is the shop's Flower Crown; owning the one
-- is owning the other
Config.GRANTS = { FloralCrown = "FlowerCrown" }

local byId = {}
for _, item in ipairs(Config.ITEMS) do
	byId[item.id] = item
end

function Config.Get(id)
	return byId[id]
end

-- Validates and normalises a saved wardrobe table, filling what is missing
-- and dropping anything that is not an item any more. `cosmetics` is the
-- player's inventory.cosmetics list; reward items it names count as owned.
function Config.Normalise(wear, cosmetics)
	wear = type(wear) == "table" and wear or {}
	wear.owned = type(wear.owned) == "table" and wear.owned or {}
	wear.equipped = type(wear.equipped) == "table" and wear.equipped or {}
	if type(cosmetics) == "table" then
		local has = {}
		for _, c in ipairs(cosmetics) do
			if type(c) == "string" then
				has[c] = true
			elseif type(c) == "table" and type(c.id) == "string" then
				has[c.id] = true
			end
		end
		for _, item in ipairs(Config.ITEMS) do
			if item.reward and has[item.reward.cosmetic] then
				wear.owned[item.id] = true
			end
		end
		for cosmetic, id in pairs(Config.GRANTS) do
			if has[cosmetic] then
				wear.owned[id] = true
			end
		end
	end
	for id in pairs(wear.owned) do
		if not byId[id] then
			wear.owned[id] = nil
		end
	end
	for slot, id in pairs(wear.equipped) do
		local item = byId[id]
		if not item or item.slot ~= slot or not wear.owned[id] then
			wear.equipped[slot] = nil
		end
	end
	return wear
end

-- Buying: returns ok, reason. Does not touch currency; the caller does.
function Config.CanBuy(wear, id, dewdrops)
	local item = byId[id]
	if not item then
		return false, "That is not in the wardrobe."
	end
	if wear.owned[id] then
		return false, "Already yours."
	end
	if item.reward then
		return false, "Earned at " .. item.reward.from .. ", not sold."
	end
	if (dewdrops or 0) < item.dewdrops then
		return false, "Not enough Dewdrops."
	end
	return true, item
end

-- Equipping: id nil takes the slot off. Returns ok, reason.
function Config.Equip(wear, slot, id)
	if not table.find(Config.SLOTS, slot) then
		return false, "No such slot."
	end
	if id == nil then
		wear.equipped[slot] = nil
		return true
	end
	local item = byId[id]
	if not item or item.slot ~= slot then
		return false, "That does not go there."
	end
	if not wear.owned[id] then
		return false, "Not yours yet."
	end
	wear.equipped[slot] = id
	return true
end

------------------------------------------------------------------------
-- Building the items on a cat
-- `frame` describes the cat in root space: size (Vector3 of the scaled
-- body), top (Y of the top of the head above root), front (negative Z of
-- the nose). Items are placed from those so they fit each species.
------------------------------------------------------------------------

local function part(parent, name, shape, size, color, material, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- A ring made of short beads, lying flat around a centre
local function ring(parent, name, centerCF, radius, count, beadSize, color, material)
	for i = 1, count do
		local angle = (i / count) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		part(parent, name, Enum.PartType.Ball, beadSize, color, material, centerCF * CFrame.new(offset))
	end
end

local builders = {}

-- Head items sit on top, a little toward the front where the head is.
local function headCF(frame)
	return CFrame.new(0, frame.top - frame.size.Y * 0.16, -frame.size.Z * 0.2)
end
-- Neck items ring the body just behind the head, a bit below the top.
local function neckCF(frame)
	return CFrame.new(0, frame.top - frame.size.Y * 0.54, -frame.size.Z * 0.04)
end
local function neckRadius(frame)
	return math.max(frame.size.X, 0.6) * 0.4
end

builders.RedCollar = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local band = part(parent, "Collar", Enum.PartType.Cylinder, Vector3.new(0.14, r * 2.1, r * 2.1),
		Color3.fromRGB(214, 62, 70), Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	band.Transparency = 0
	part(parent, "Bell", Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3),
		Color3.fromRGB(246, 206, 110), Enum.Material.Metal, cf * CFrame.new(0, -r * 0.5, -r * 0.85))
end

builders.SkyBandana = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local blue = Color3.fromRGB(140, 190, 236)
	part(parent, "Band", Enum.PartType.Cylinder, Vector3.new(0.12, r * 2.1, r * 2.1),
		blue, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	-- The knotted triangle hanging at the right side of the chest
	local tri = part(parent, "Tail", Enum.PartType.Block, Vector3.new(r * 0.9, r * 1.0, 0.1),
		blue, Enum.Material.SmoothPlastic, cf * CFrame.new(r * 0.55, -r * 0.55, -r * 0.6) * CFrame.Angles(math.rad(10), math.rad(-20), math.rad(35)))
	tri.Name = "Tail"
	part(parent, "Knot", Enum.PartType.Ball, Vector3.new(0.22, 0.22, 0.22),
		blue, Enum.Material.SmoothPlastic, cf * CFrame.new(r * 0.75, 0, -r * 0.5))
end

builders.LeafGarland = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	ring(parent, "Leaf", cf, r * 1.02, 10, Vector3.new(0.28, 0.16, 0.36), Color3.fromRGB(126, 186, 120), Enum.Material.Grass)
	ring(parent, "Bud", cf * CFrame.Angles(0, math.rad(18), 0), r * 1.05, 5, Vector3.new(0.16, 0.16, 0.16), Color3.fromRGB(246, 180, 200), Enum.Material.SmoothPlastic)
end

builders.PearlCollar = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	ring(parent, "Pearl", cf, r * 1.02, 14, Vector3.new(0.2, 0.2, 0.2), Color3.fromRGB(250, 246, 238), Enum.Material.Glass)
	part(parent, "Clasp", Enum.PartType.Ball, Vector3.new(0.26, 0.26, 0.26),
		Color3.fromRGB(246, 206, 110), Enum.Material.Metal, cf * CFrame.new(0, -r * 0.1, -r * 1.02))
end

builders.PinkBow = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(frame.size.X * 0.22, 0.05, 0)
	local pink = Color3.fromRGB(246, 160, 190)
	part(parent, "Loop", Enum.PartType.Cylinder, Vector3.new(0.42, 0.3, 0.3), pink, Enum.Material.SmoothPlastic, cf * CFrame.new(-0.22, 0, 0) * CFrame.Angles(0, 0, math.rad(20)))
	part(parent, "Loop", Enum.PartType.Cylinder, Vector3.new(0.42, 0.3, 0.3), pink, Enum.Material.SmoothPlastic, cf * CFrame.new(0.22, 0, 0) * CFrame.Angles(0, 0, math.rad(-20)))
	part(parent, "Knot", Enum.PartType.Ball, Vector3.new(0.18, 0.18, 0.18), Color3.fromRGB(226, 120, 160), Enum.Material.SmoothPlastic, cf)
end

builders.SunHat = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.1, 0)
	local straw = Color3.fromRGB(236, 206, 140)
	local w = math.max(frame.size.X, 0.8)
	part(parent, "Brim", Enum.PartType.Cylinder, Vector3.new(0.08, w * 1.5, w * 1.5), straw, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Crown", Enum.PartType.Cylinder, Vector3.new(0.38, w * 0.8, w * 0.8), straw, Enum.Material.SmoothPlastic, cf * CFrame.new(0, 0.22, 0) * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Ribbon", Enum.PartType.Cylinder, Vector3.new(0.12, w * 0.84, w * 0.84), Color3.fromRGB(200, 170, 226), Enum.Material.SmoothPlastic, cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)))
end

builders.Beanie = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.12, 0)
	local wool = Color3.fromRGB(178, 160, 220)
	local w = math.max(frame.size.X, 0.8)
	local dome = part(parent, "Dome", Enum.PartType.Ball, Vector3.new(w * 0.95, w * 0.7, w * 0.95), wool, Enum.Material.SmoothPlastic, cf * CFrame.new(0, 0.1, 0))
	dome.Name = "Dome"
	part(parent, "Cuff", Enum.PartType.Cylinder, Vector3.new(0.18, w * 0.98, w * 0.98), Color3.fromRGB(246, 236, 220), Enum.Material.SmoothPlastic, cf * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Pom", Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(246, 236, 220), Enum.Material.SmoothPlastic, cf * CFrame.new(0, w * 0.42, 0))
end

builders.FlowerCrown = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.06, 0)
	local r = math.max(frame.size.X, 0.8) * 0.42
	ring(parent, "Vine", cf, r, 10, Vector3.new(0.18, 0.12, 0.26), Color3.fromRGB(126, 186, 120), Enum.Material.Grass)
	local petals = {
		Color3.fromRGB(246, 180, 200), Color3.fromRGB(250, 226, 140), Color3.fromRGB(200, 170, 226),
		Color3.fromRGB(246, 160, 150), Color3.fromRGB(176, 220, 236),
	}
	for i = 1, 5 do
		local angle = (i / 5) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * r, 0.1, math.sin(angle) * r)
		part(parent, "Bloom", Enum.PartType.Ball, Vector3.new(0.26, 0.2, 0.26), petals[i], Enum.Material.SmoothPlastic, cf * CFrame.new(offset))
		part(parent, "Centre", Enum.PartType.Ball, Vector3.new(0.1, 0.1, 0.1), Color3.fromRGB(250, 226, 140), Enum.Material.Neon, cf * CFrame.new(offset + Vector3.new(0, 0.1, 0)))
	end
end

-- Back items sit on the shoulders, behind the neck
local function backCF(frame)
	-- Out past the back surface, leaning back so the tops clear the shoulders
	return CFrame.new(0, frame.top - frame.size.Y * 0.28, frame.size.Z * 0.44) * CFrame.Angles(math.rad(-28), 0, 0)
end

builders.BotanistApron = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local green = Color3.fromRGB(150, 196, 140)
	part(parent, "Strap", Enum.PartType.Cylinder, Vector3.new(0.1, r * 2.1, r * 2.1), green, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	local bib = part(parent, "Bib", Enum.PartType.Block, Vector3.new(r * 1.3, r * 1.5, 0.08), green, Enum.Material.SmoothPlastic, cf * CFrame.new(0, -r * 0.85, -r * 0.78) * CFrame.Angles(math.rad(12), 0, 0))
	bib.Name = "Bib"
	part(parent, "Pocket", Enum.PartType.Block, Vector3.new(r * 0.6, r * 0.45, 0.06), Color3.fromRGB(120, 166, 112), Enum.Material.SmoothPlastic, cf * CFrame.new(0, -r * 1.1, -r * 0.84) * CFrame.Angles(math.rad(12), 0, 0))
	part(parent, "Seed", Enum.PartType.Ball, Vector3.new(0.1, 0.1, 0.1), Color3.fromRGB(246, 206, 110), Enum.Material.SmoothPlastic, cf * CFrame.new(r * 0.12, -r * 0.92, -r * 0.9))
end

builders.BotanicalLens = function(parent, frame)
	-- Over the right eye, which is on the cat's right, our left when it faces us
	local cf = CFrame.new(frame.size.X * 0.2, frame.top - frame.size.Y * 0.3, -frame.size.Z * 0.5)
	local brass = Color3.fromRGB(200, 160, 90)
	part(parent, "Rim", Enum.PartType.Cylinder, Vector3.new(0.06, 0.42, 0.42), brass, Enum.Material.Metal, cf * CFrame.Angles(0, math.rad(90), 0))
	local glass = part(parent, "Glass", Enum.PartType.Cylinder, Vector3.new(0.03, 0.34, 0.34), Color3.fromRGB(220, 240, 250), Enum.Material.Glass, cf * CFrame.Angles(0, math.rad(90), 0))
	glass.Transparency = 0.5
	part(parent, "Chain", Enum.PartType.Block, Vector3.new(0.04, 0.5, 0.04), brass, Enum.Material.Metal, cf * CFrame.new(0.2, -0.28, 0.05) * CFrame.Angles(0, 0, math.rad(-15)))
end

builders.PawBandana = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local cream = Color3.fromRGB(250, 240, 220)
	part(parent, "Band", Enum.PartType.Cylinder, Vector3.new(0.12, r * 2.1, r * 2.1), cream, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	local tri = part(parent, "Tail", Enum.PartType.Block, Vector3.new(r * 1.0, r * 1.0, 0.1), cream, Enum.Material.SmoothPlastic, cf * CFrame.new(0, -r * 0.6, -r * 0.7) * CFrame.Angles(math.rad(10), 0, math.rad(45)))
	tri.Name = "Tail"
	local brown = Color3.fromRGB(150, 110, 90)
	part(parent, "Paw", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.06), brown, Enum.Material.SmoothPlastic, cf * CFrame.new(0, -r * 0.75, -r * 0.78))
	for i = -1, 1 do
		part(parent, "Toe", Enum.PartType.Ball, Vector3.new(0.07, 0.07, 0.05), brown, Enum.Material.SmoothPlastic, cf * CFrame.new(i * 0.07, -r * 0.75 + 0.1, -r * 0.8))
	end
end

builders.CatEarHeadband = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.04, 0)
	local w = math.max(frame.size.X, 0.8)
	local pink = Color3.fromRGB(246, 170, 190)
	local dark = Color3.fromRGB(110, 80, 70)
	part(parent, "Band", Enum.PartType.Cylinder, Vector3.new(0.08, w * 0.95, w * 0.95), dark, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
	for _, side in ipairs({ -1, 1 }) do
		part(parent, "Ear", Enum.PartType.Block, Vector3.new(0.3, 0.46, 0.1), dark, Enum.Material.SmoothPlastic, cf * CFrame.new(side * w * 0.3, 0.52, 0) * CFrame.Angles(0, 0, math.rad(side * -12)))
		part(parent, "Inner", Enum.PartType.Block, Vector3.new(0.16, 0.2, 0.11), pink, Enum.Material.SmoothPlastic, cf * CFrame.new(side * w * 0.3, 0.49, 0) * CFrame.Angles(0, 0, math.rad(side * -12)))
	end
end

builders.ButterflyHairpin = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(-frame.size.X * 0.24, 0.06, 0)
	local blue = Color3.fromRGB(110, 170, 240)
	-- Thin cylinders standing on end read as flat wings; a thin Ball would be a dot
	part(parent, "Wing", Enum.PartType.Cylinder, Vector3.new(0.06, 0.26, 0.34), blue, Enum.Material.Neon, cf * CFrame.new(-0.14, 0.04, 0) * CFrame.Angles(0, 0, math.rad(25 + 90)))
	part(parent, "Wing", Enum.PartType.Cylinder, Vector3.new(0.06, 0.26, 0.34), blue, Enum.Material.Neon, cf * CFrame.new(0.14, 0.04, 0) * CFrame.Angles(0, 0, math.rad(-25 + 90)))
	part(parent, "Body", Enum.PartType.Ball, Vector3.new(0.08, 0.08, 0.22), Color3.fromRGB(60, 50, 60), Enum.Material.SmoothPlastic, cf)
end

builders.ButterflyWings = function(parent, frame)
	-- Flat ellipses are cylinders seen end on: Ball parts collapse to their
	-- smallest side, so a thin Ball would render as a dot.
	local cf = backCF(frame)
	local s = math.max(frame.size.Y, 1.2)
	local orange = Color3.fromRGB(246, 160, 90)
	local dark = Color3.fromRGB(80, 50, 50)
	local flat = CFrame.Angles(0, math.rad(90), 0)   -- cylinder axis along the back-to-front line
	for _, side in ipairs({ -1, 1 }) do
		local tilt = CFrame.Angles(0, 0, math.rad(side * 20))
		-- Dark rim sits a hair closer to the body, so the orange is what shows
		part(parent, "Rim", Enum.PartType.Cylinder, Vector3.new(0.07, s * 0.48, s * 0.48), dark, Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.26, s * 0.1, -0.03) * tilt * flat)
		local upper = part(parent, "Upper", Enum.PartType.Cylinder, Vector3.new(0.08, s * 0.42, s * 0.42), orange, Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.26, s * 0.1, 0.02) * tilt * flat)
		upper.Name = "Upper"
		part(parent, "Rim", Enum.PartType.Cylinder, Vector3.new(0.07, s * 0.34, s * 0.34), dark, Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.2, -s * 0.16, -0.03) * flat)
		part(parent, "Lower", Enum.PartType.Cylinder, Vector3.new(0.08, s * 0.3, s * 0.3), orange, Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.2, -s * 0.16, 0.02) * flat)
		part(parent, "Spot", Enum.PartType.Cylinder, Vector3.new(0.09, s * 0.1, s * 0.1), dark, Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.33, s * 0.14, 0.07) * flat)
		part(parent, "Spot", Enum.PartType.Cylinder, Vector3.new(0.09, s * 0.06, s * 0.06), Color3.fromRGB(250, 240, 220), Enum.Material.SmoothPlastic,
			cf * CFrame.new(side * s * 0.33, s * 0.14, 0.12) * flat)
	end
	part(parent, "Spine", Enum.PartType.Cylinder, Vector3.new(s * 0.5, 0.14, 0.14), dark, Enum.Material.SmoothPlastic, cf * CFrame.Angles(0, 0, math.rad(90)))
end

builders.TinyCrown = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.12, 0)
	local gold = Color3.fromRGB(246, 206, 110)
	local r = 0.3
	part(parent, "Band", Enum.PartType.Cylinder, Vector3.new(0.16, r * 2, r * 2), gold, Enum.Material.Metal, cf * CFrame.Angles(0, 0, math.rad(90)))
	for i = 1, 3 do
		local angle = (i / 3) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * r * 0.8, 0.2, math.sin(angle) * r * 0.8)
		part(parent, "Point", Enum.PartType.Block, Vector3.new(0.12, 0.24, 0.12), gold, Enum.Material.Metal, cf * CFrame.new(offset))
		part(parent, "Jewel", Enum.PartType.Ball, Vector3.new(0.1, 0.1, 0.1), Color3.fromRGB(240, 120, 150), Enum.Material.Neon, cf * CFrame.new(offset + Vector3.new(0, 0.14, 0)))
	end
end

-- Builds one item into a Model and returns it, or nil if the id is unknown.
-- Parts are left in root space; the caller welds them to the root.
function Config.Build(id, frame)
	local builder = builders[id]
	if not builder then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Wear_" .. id
	builder(model, frame)
	return model
end

return Config
