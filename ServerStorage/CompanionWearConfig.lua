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

Config.SLOTS = { "head", "neck" }

-- `tier` orders the shop rows and sets how proud the cat looks in it.
Config.ITEMS = {
	-- Neck
	{ id = "RedCollar", slot = "neck", name = "Red Collar", dewdrops = 15, tier = 1,
		line = "A classic. The bell jingles when it trots." },
	{ id = "SkyBandana", slot = "neck", name = "Sky Bandana", dewdrops = 20, tier = 1,
		line = "Knotted at the side, a little rakish." },
	{ id = "LeafGarland", slot = "neck", name = "Leaf Garland", dewdrops = 25, tier = 2,
		line = "Fresh from the garden, never wilts." },
	{ id = "PearlCollar", slot = "neck", name = "Pearl Collar", dewdrops = 45, tier = 3,
		line = "For a cat with standards." },
	-- Head
	{ id = "PinkBow", slot = "head", name = "Pink Bow", dewdrops = 20, tier = 1,
		line = "Sits between the ears, slightly crooked." },
	{ id = "SunHat", slot = "head", name = "Sun Hat", dewdrops = 35, tier = 2,
		line = "Straw brim, ribbon band, cat underneath." },
	{ id = "Beanie", slot = "head", name = "Cozy Beanie", dewdrops = 30, tier = 2,
		line = "Knitted, with a pom. Ears poke through." },
	{ id = "FlowerCrown", slot = "head", name = "Flower Crown", dewdrops = 45, tier = 3,
		line = "Petals from your own garden, braided together." },
	{ id = "TinyCrown", slot = "head", name = "Tiny Crown", dewdrops = 60, tier = 3,
		line = "Gold, three points, zero humility." },
}

local byId = {}
for _, item in ipairs(Config.ITEMS) do
	byId[item.id] = item
end

function Config.Get(id)
	return byId[id]
end

-- Validates and normalises a saved wardrobe table, filling what is missing
-- and dropping anything that is not an item any more.
function Config.Normalise(wear)
	wear = type(wear) == "table" and wear or {}
	wear.owned = type(wear.owned) == "table" and wear.owned or {}
	wear.equipped = type(wear.equipped) == "table" and wear.equipped or {}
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
	return CFrame.new(0, frame.top - frame.size.Y * 0.04, -frame.size.Z * 0.28)
end
-- Neck items ring the body just behind the head, a bit below the top.
local function neckCF(frame)
	return CFrame.new(0, frame.top - frame.size.Y * 0.36, -frame.size.Z * 0.12)
end
local function neckRadius(frame)
	return math.max(frame.size.X, 0.6) * 0.42
end

builders.RedCollar = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local band = part(parent, "Collar", Enum.PartType.Cylinder, Vector3.new(0.14, r * 2.1, r * 2.1),
		Color3.fromRGB(214, 62, 70), Enum.Material.Fabric, cf * CFrame.Angles(0, 0, math.rad(90)))
	band.Transparency = 0
	part(parent, "Bell", Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3),
		Color3.fromRGB(246, 206, 110), Enum.Material.Metal, cf * CFrame.new(0, -r * 0.5, -r * 0.85))
end

builders.SkyBandana = function(parent, frame)
	local cf = neckCF(frame)
	local r = neckRadius(frame)
	local blue = Color3.fromRGB(140, 190, 236)
	part(parent, "Band", Enum.PartType.Cylinder, Vector3.new(0.12, r * 2.1, r * 2.1),
		blue, Enum.Material.Fabric, cf * CFrame.Angles(0, 0, math.rad(90)))
	-- The knotted triangle hanging at the right side of the chest
	local tri = part(parent, "Tail", Enum.PartType.Block, Vector3.new(r * 0.9, r * 1.0, 0.1),
		blue, Enum.Material.Fabric, cf * CFrame.new(r * 0.55, -r * 0.55, -r * 0.6) * CFrame.Angles(math.rad(10), math.rad(-20), math.rad(35)))
	tri.Name = "Tail"
	part(parent, "Knot", Enum.PartType.Ball, Vector3.new(0.22, 0.22, 0.22),
		blue, Enum.Material.Fabric, cf * CFrame.new(r * 0.75, 0, -r * 0.5))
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
	part(parent, "Loop", Enum.PartType.Ball, Vector3.new(0.42, 0.3, 0.26), pink, Enum.Material.Fabric, cf * CFrame.new(-0.22, 0, 0) * CFrame.Angles(0, 0, math.rad(20)))
	part(parent, "Loop", Enum.PartType.Ball, Vector3.new(0.42, 0.3, 0.26), pink, Enum.Material.Fabric, cf * CFrame.new(0.22, 0, 0) * CFrame.Angles(0, 0, math.rad(-20)))
	part(parent, "Knot", Enum.PartType.Ball, Vector3.new(0.18, 0.18, 0.18), Color3.fromRGB(226, 120, 160), Enum.Material.Fabric, cf)
end

builders.SunHat = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.1, 0)
	local straw = Color3.fromRGB(236, 206, 140)
	local w = math.max(frame.size.X, 0.8)
	part(parent, "Brim", Enum.PartType.Cylinder, Vector3.new(0.08, w * 1.5, w * 1.5), straw, Enum.Material.Fabric, cf * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Crown", Enum.PartType.Cylinder, Vector3.new(0.38, w * 0.8, w * 0.8), straw, Enum.Material.Fabric, cf * CFrame.new(0, 0.22, 0) * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Ribbon", Enum.PartType.Cylinder, Vector3.new(0.12, w * 0.84, w * 0.84), Color3.fromRGB(200, 170, 226), Enum.Material.Fabric, cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)))
end

builders.Beanie = function(parent, frame)
	local cf = headCF(frame) * CFrame.new(0, 0.12, 0)
	local wool = Color3.fromRGB(178, 160, 220)
	local w = math.max(frame.size.X, 0.8)
	local dome = part(parent, "Dome", Enum.PartType.Ball, Vector3.new(w * 0.95, w * 0.7, w * 0.95), wool, Enum.Material.Fabric, cf * CFrame.new(0, 0.1, 0))
	dome.Name = "Dome"
	part(parent, "Cuff", Enum.PartType.Cylinder, Vector3.new(0.18, w * 0.98, w * 0.98), Color3.fromRGB(246, 236, 220), Enum.Material.Fabric, cf * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
	part(parent, "Pom", Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(246, 236, 220), Enum.Material.Fabric, cf * CFrame.new(0, w * 0.42, 0))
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
